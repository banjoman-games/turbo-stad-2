class_name Hulpdiensten
extends RefCounted
## Ambulance, brandweer en vuilniswagen. Ze rijden mee in het gewone Verkeer, maar doen ook hun werk:
## - een `Inzet` = met sirene (Bestuurder.haast) naar een gewonde voetganger of naar jouw kapotte auto;
## - een `Klus` = iemand van de bemanning (Voetganger.Staat.HULP) loopt een rijtje punten af;
## - de vuilniswagen stopt onderweg steeds bij twee vuilniszakken.

const KANS := 0.09                   ## zo vaak is een nieuwe auto in het verkeer er een van ons
const HAAST := 1.35
const SOORTEN := [Auto.Soort.AMBULANCE, Auto.Soort.BRANDWEER, Auto.Soort.VUILNIS]
const KLEUR := {Auto.Soort.AMBULANCE: Color(0.96, 0.96, 0.97), Auto.Soort.BRANDWEER: Color(0.86, 0.13, 0.08), Auto.Soort.VUILNIS: Color(0.25, 0.6, 0.35)}
const GEBLUST := 55.0                ## schade na het blussen: hij rijdt weer en rookt niet meer
const TUSSEN_STOPS := 35.0           ## vuilniswagen: meters tot de volgende zakken
const BRANDJE := 2500                ## verdien je als je zelf een brandje in de stad blust
const OPGEVEN := 80.0                ## s

class Inzet:
	var soort: int
	var auto: Auto
	var b: Verkeer.Bestuurder
	var doel: Vector2
	var patient: Voetganger
	var klus: Klus
	var erbij: Array[Klus] = []      ## de rest van de ploeg
	var vuur: Noodklus.Vuur          ## null = jouw kapotte auto
	var tijd := 0.0

class Klus:
	var b: Verkeer.Bestuurder        ## null = de maat van de speler (Noodklus)
	var auto: Auto
	var v: Voetganger
	var punten := []                 ## [Vector2, zo lang bezig (s), wat hij daar doet]
	var nr := 0
	var tijd := 0.0                  ## op dit punt
	var onderweg := 0.0
	var klaar := false

class Zak:
	var pos: Vector2
	var hoogte: float
	var drager: Voetganger

class Ronde:                         ## van één vuilniswagen
	var meters := 10.0
	var stop := -1.0
	var pad: Rijbanen.Pad
	var zakken: Array[Zak] = []
	var klus: Klus

var inzetten: Array[Inzet] = []
var zakken: Array[Zak] = []
var dienst: Dienst                   ## de speler doet zelf mee
var ploeg: Ploeg                     ## de brandweermannen van de kazerne
var vuren: Array[Noodklus.Vuur] = [] ## af en toe brandt er zomaar iets in de stad
var _vuur_tijd := 70.0               ## tot het volgende brandje, of tot het vanzelf uitgaat
var water := []                      ## [van, naar] (Vector3: x, hoogte, y) zolang de brandweer spuit
var _rondes := {}                    ## Bestuurder -> Ronde
var _klussen := {}                   ## Voetganger -> Klus
var _passant: Verkeer.Bestuurder     ## rijdt zomaar even met sirene voorbij
var _passant_tijd := 45.0
var _brand_tijd := 0.0
var _water_tijd := 0.0
var _gemeld: Auto                    ## voor deze kapotte auto is de brandweer al geweest
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 112
	ploeg = Ploeg.new(spel)
	dienst = Dienst.new(spel)


func nieuw(soort: int) -> Auto:
	return Auto.new(soort as Auto.Soort, KLEUR[soort])


## Verkeer vraagt dit bij elke nieuwe auto: soms wordt het er een van ons (van elke soort hoogstens een tegelijk).
func misschien(a: Auto) -> Auto:
	if _rng.randf() > KANS:
		return a
	var soort: int = SOORTEN[_rng.randi() % SOORTEN.size()]
	if soort == Auto.Soort.VUILNIS and (_spel.klimaat.uur < 6.0 or _spel.klimaat.uur > 19.0):
		return a
	if _spel.verkeer.bestuurders.any(func(b): return b.auto.soort == soort):
		return a
	return nieuw(soort)


## Alle auto's waarvan nu de sirene loeit (Geluid, en Verkeer gaat ervoor opzij).
func sirenes() -> Array[Auto]:
	var uit: Array[Auto] = []
	for i in inzetten:
		if i.auto.zwaailicht and i.klus == null:
			uit.append(i.auto)
	if _passant:
		uit.append(_passant.auto)
	if _spel.arrest.bus:
		uit.append(_spel.arrest.bus)
	if not _spel.te_voet and _spel.auto.heeft_sirene() and _spel.auto.zwaailicht and not uit.has(_spel.auto):
		uit.append(_spel.auto)
	return uit


## Alle brandweermannen die je kunt zien lopen (voor de helmen).
func met_helm() -> Array[Voetganger]:
	var uit := ploeg.mensen.filter(func(v): return v.staat != Voetganger.Staat.LIGT)
	for v: Voetganger in _klussen:
		if v.helm and not v.weg_ermee and v.staat != Voetganger.Staat.LIGT:
			uit.append(v)
	return uit


func opnieuw() -> void:
	inzetten.clear()
	zakken.clear()
	water = []
	_rondes.clear()
	_klussen.clear()
	_passant = null
	_gemeld = null
	_brand_tijd = 0.0
	vuren.clear()
	_vuur_tijd = 70.0
	ploeg.opnieuw()
	dienst.opnieuw()


func tik(dt: float) -> void:
	_water_tijd -= dt
	if _water_tijd <= 0.0:
		water = []
	_kijk_brand(dt)
	_tik_brandjes(dt)
	dienst.tik(dt)
	ploeg.tik(dt)
	for i in inzetten.duplicate():
		_tik_inzet(i, dt)
	_tik_vuilnis(dt)
	_tik_passant(dt)
	for v: Voetganger in _klussen.keys():
		var k: Klus = _klussen[v]
		# Omver gereden, weggestuurd of zijn auto is gestolen: dan houdt het werk op.
		if v.staat != Voetganger.Staat.HULP or not _spel.voetgangers.mensen.has(v) or (k.b == null and _spel.auto != k.auto) or (k.b and not _spel.verkeer.bestuurders.has(k.b)):
			k.klaar = true
			if v.staat == Voetganger.Staat.HULP:
				v.staat = Voetganger.Staat.LOOPT
		if k.klaar:
			_klussen.erase(v)


# ---------------------------------------------------------------- met sirene

## Laat er een komen. False = lukt nu niet (geen goede weg, of er is er al een onderweg).
func roep(soort: int, doel: Vector2, patient: Voetganger = null, vuur: Noodklus.Vuur = null) -> bool:
	if inzetten.any(func(i): return i.soort == soort) or (soort == Auto.Soort.BRANDWEER and ploeg.rukt_uit()):
		return false
	if soort == Auto.Soort.BRANDWEER and ploeg.alarm(doel, vuur):
		return true                                    # de ploeg van de kazerne rukt uit
	var v := _spel.verkeer
	var bij := v.banen.dichtstbij(doel, Vector2.ZERO)
	if bij.op(bij.dichtstbij(doel)).distance_to(doel) > 40.0:
		return false
	var beste := []                                    # [meters, pad, s, route, doelpad]
	var geprobeerd := 0
	for n in 150:
		if geprobeerd >= 8:
			break
		var plek: Array = v.plekken[_rng.randi() % v.plekken.size()]
		var p: Vector2 = plek[2]
		var d := p.distance_to(_spel.speler_pos())
		if d < 75.0 or d > minf(_spel.auto_afstand + 40.0, 190.0) or p.distance_to(doel) < 55.0 or not _spel.terrein.is_klaar(p) or not _spel.wagenpark.rond(p, 9.0).is_empty():
			continue
		geprobeerd += 1
		for naar: Rijbanen.Pad in [bij, bij.tegen]:
			var tot := naar.dichtstbij(doel)
			var route := []
			var m := tot - float(plek[1])
			if naar != plek[0]:
				route = v.banen.zoek(plek[0], -1, naar, false, true)      # een ander eiland? Dan is er geen weg
				if route.is_empty():
					continue
				m = plek[0].lengte - float(plek[1]) + tot
				for q: Rijbanen.Pad in route.slice(0, -1):
					m += q.lengte + 12.0
			if m > 30.0 and (beste.is_empty() or m < beste[0]):
				beste = [m, plek[0], plek[1], route, naar]
	if beste.is_empty() or beste[0] > 700.0:
		return false
	var b := v.maak(beste[1], beste[2], nieuw(soort), null, 0, beste[3])
	var i := rijd_uit(soort, b, doel, beste[4], clampf(beste[4].dichtstbij(doel) - 8.0, 3.0, beste[4].lengte - 3.0), vuur)
	i.patient = patient
	return true


## Deze bestuurder gaat met sirene op weg naar `doel` en stopt op `pad` bij `eind` meter.
func rijd_uit(soort: int, b: Verkeer.Bestuurder, doel: Vector2, pad: Rijbanen.Pad, eind: float, vuur: Noodklus.Vuur = null) -> Inzet:
	var i := Inzet.new()
	i.soort = soort
	i.doel = doel
	i.vuur = vuur
	i.auto = b.auto
	i.auto.zwaailicht = true
	i.b = b
	b.haast = HAAST
	b.laatste = pad
	b.eind_s = eind
	b.rem_pad = pad
	b.rem_s = eind + 0.5
	inzetten.append(i)
	return i


func _tik_inzet(i: Inzet, dt: float) -> void:
	i.tijd += dt
	if not _spel.verkeer.bestuurders.has(i.b):         # gestolen, of iedereen is ergens anders heen
		if i.auto != _spel.auto:
			i.auto.zwaailicht = false
		_einde(i)
		return
	if i.klus:
		if i.klus.klaar and i.erbij.all(func(k): return k.klaar) and not dienst.houdt_vast(i):
			_klaar(i)
		return
	if i.vuur and not vuren.has(i.vuur):               # jij was ze voor
		_klaar(i)
		return
	if i.b.aangekomen or (i.b.wacht > 1.5 and i.auto.pos.distance_to(i.doel) < 18.0):
		i.b.aangekomen = true
		_begin_werk(i)
	elif i.tijd > OPGEVEN * (3.0 if dienst.houdt_vast(i) else 1.0):
		_klaar(i)


func _klaar(i: Inzet) -> void:
	i.auto.zwaailicht = false
	vuren.erase(i.vuur)                                # ook als jij te ver weg was om de mannen te zien blussen
	rij_door(i.b)
	ploeg.naar_huis(i.b)
	_einde(i)


func _einde(i: Inzet) -> void:
	inzetten.erase(i)
	if i.patient and i.patient.staat == Voetganger.Staat.LIGT:
		i.patient.tijd = minf(i.patient.tijd, 1.0)     # dan maar zelf opstaan


## Klaar: weer gewoon verkeer.
func rij_door(b: Verkeer.Bestuurder) -> void:
	b.haast = 0.0
	b.blijft = false
	b.laatste = null
	b.eind_s = 0.0
	b.route = []
	b.rem_pad = null
	b.aangekomen = false
	b.wacht = 0.0
	b.schrik = 0.4


func _begin_werk(i: Inzet) -> void:
	var kant := i.auto.rechts() * (1.0 if (i.doel - i.auto.pos).dot(i.auto.rechts()) >= 0.0 else -1.0)
	var deur := i.auto.pos + i.auto.vooruit() * i.auto.lengte * 0.25 + kant * (i.auto.breedte * 0.5 + 0.9)
	if i.soort == Auto.Soort.AMBULANCE:
		var p := i.patient.pos if i.patient else i.doel
		i.klus = bemanning(i.auto, i.b, deur, Color(0.96, 0.96, 0.98), [[p + (deur - p).normalized() * 1.1, 3.5, "verband"], [deur, 0.2, ""]])
		i.klus.v.zeg("Aan de kant, pleisters!")
	else:
		var weg := (i.vuur.pos if i.vuur else _spel.auto.pos) - deur
		var p := deur + weg.normalized() * clampf(weg.length() - 6.0, 0.0, 14.0)
		i.klus = bemanning(i.auto, i.b, deur, Ploeg.JAS, [[p, 6.0, "blus"], [deur, 0.2, ""]])
		i.klus.v.zeg("Water marsj!")
		for k: float in [-1.0, 1.0]:                   # de rest houdt de slang vast en kijkt streng
			var q := p + weg.normalized() * -1.6 + weg.normalized().orthogonal() * k * 1.1
			i.erbij.append(bemanning(i.auto, i.b, deur - i.auto.vooruit() * (1.0 + k * 0.6), Ploeg.JAS, [[q, 5.0, "kijk"], [deur, 0.2, ""]]))


func bemanning(a: Auto, b: Verkeer.Bestuurder, p: Vector2, shirt: Color, punten: Array) -> Klus:
	var v := Voetganger.new(_rng)
	v.pos = p
	v.hoogte = _spel.grond_onder(p, a.hoogte + 0.5)
	v.grond = v.hoogte
	v.hoek = a.hoek
	v.shirt = shirt
	v.helm = a.soort == Auto.Soort.BRANDWEER
	v.heeft_paraplu = false
	v.ren_snelheid = 3.2
	v.oplettend = 1.4
	v.staat = Voetganger.Staat.HULP
	_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(p, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(v)
	var k := Klus.new()
	k.b = b
	k.auto = a
	k.v = v
	k.punten = punten
	_klussen[v] = k
	return k


## Aangeroepen door Voetgangers: loop naar het volgende punt, doe daar je werk, en stap aan het eind weer in.
func werk(v: Voetganger, dt: float) -> void:
	var k: Klus = _klussen.get(v)
	if k == null or k.klaar:
		v.tik_richting(dt, Vector2.ZERO, false)
		v.weg_ermee = true
		return
	var punt: Array = k.punten[k.nr]
	var naar: Vector2 = punt[0] - v.pos
	k.onderweg += dt
	if naar.length() > 1.0 and k.tijd == 0.0 and k.onderweg < 12.0:
		_spel.voetgangers._ren_achter(v, naar, dt)
		return
	v.tik_richting(dt, Vector2.ZERO, false)
	k.tijd += dt
	if punt[2] == "blus":
		_spuit(v, k, dt)
	elif punt[2] == "kijk" and _water_tijd > 0.0:
		v.hoek = Vector2(water[1].x - v.pos.x, water[1].z - v.pos.y).angle()
	if k.tijd < punt[1]:
		return
	_gedaan(k, punt[2])
	k.tijd = 0.0
	k.onderweg = 0.0
	k.nr += 1
	if k.nr >= k.punten.size():
		k.klaar = true
		v.weg_ermee = true


## Een waterstraal; elke tik opnieuw aanroepen zolang er gespoten wordt.
func spuit(van: Vector3, naar: Vector3) -> void:
	_water_tijd = 0.1
	water = [van, naar]


func _spuit(v: Voetganger, k: Klus, dt: float) -> void:
	var vuur := _vuur_van(k)
	var a := _spel.auto
	var p := vuur.pos if vuur else a.pos
	v.hoek = (p - v.pos).angle()
	if v.pos.distance_to(p) < 32.0:
		var h := v.hoogte + 1.15
		var hand := v.pos + v.vooruit() * 0.5
		spuit(Vector3(hand.x, h, hand.y), Vector3(p.x, vuur.hoogte + 0.4 if vuur else a.hoogte + 0.8, p.y))
		if vuur:
			vuur.kracht = maxf(0.05, vuur.kracht - dt / 6.0)


## Het brandje waar deze ploeg voor kwam; null = jouw auto.
func _vuur_van(k: Klus) -> Noodklus.Vuur:
	for i in inzetten:
		if i.klus == k:
			return i.vuur
	return null


func _gedaan(k: Klus, wat: String) -> void:
	match wat:
		"haal":
			_spel.missies.nood.haal_patient()
		"verband":
			for i in inzetten:
				if i.klus == k and i.patient and i.patient.staat == Voetganger.Staat.LIGT:
					i.patient.staat = Voetganger.Staat.LOOPT
					i.patient.plat = false
					i.patient.zeg(["Dank je wel, dokter!", "Oh, het was alleen mijn teen.", "Mag ik een dinopleister?"][_rng.randi() % 3])
		"blus":
			var vuur := _vuur_van(k)
			var a := _spel.auto
			if vuur:
				vuren.erase(vuur)
				k.v.zeg("Uit! Wie gooit er nou vuurwerk weg?")
			elif a.is_kapot() and k.v.pos.distance_to(a.pos) < 32.0:
				_spel.melding.emit("Geblust, en met veel plakband rijdt je wrak zelfs weer!" if a.wrak else "Geblust! Hij rijdt weer, maar die deuken zijn voor de werkplaats")
				a.schade = GEBLUST
				k.v.zeg("Niet met vuur spelen, hè?")
		"pak":
			for z in zakken:
				if z.drager == null and z.pos.distance_to(k.v.pos) < 2.0:
					z.drager = k.v
					break
		"gooi":
			zakken.assign(zakken.filter(func(z): return z.drager != k.v))
			_spel.geluid.emit("klik", k.v.pos, 0.4)


## Je hebt iemand omver gereden (Voetgangers). Blijft hij liggen tot de ambulance er is?
func omver(v: Voetganger, hard: float) -> void:
	if hard < 6.0 or v.erf or _spel.missies.is_boef(v) or v.staat != Voetganger.Staat.LIGT:
		return
	if roep(Auto.Soort.AMBULANCE, v.pos + v.worp * 0.4, v):
		v.tijd = OPGEVEN + 20.0
		v.zeg("Au! Mijn grote teen!")
		_spel.melding.emit("De ambulance komt eraan")


## Staat jouw auto kapot te roken? Dan heeft iemand 112 gebeld.
func _kijk_brand(dt: float) -> void:
	var a := _spel.auto
	if not a.is_kapot():
		_brand_tijd = 0.0
		_gemeld = null
		return
	if _gemeld == a or a.vaart or a.vliegt or a.in_lucht or _spel.reist() or _spel.politie.sterren() > 0 or a.pos.distance_to(_spel.speler_pos()) > 60.0:
		return
	_brand_tijd += dt
	if _brand_tijd > 4.0:
		_brand_tijd = 0.0                              # lukt het niet, dan straks nog een keer
		if roep(Auto.Soort.BRANDWEER, a.pos):
			_gemeld = a
			_spel.melding.emit("Iemand heeft 112 gebeld: de brandweer komt eraan!")


## Af en toe vliegt er in de stad een prullenbak in brand. De brandweer komt, maar jij mag het ook doen.
func _tik_brandjes(dt: float) -> void:
	var a := _spel.auto
	for v in vuren.duplicate():
		if _spel.te_voet or a.soort != Auto.Soort.BRANDWEER or absf(a.snelheid) > 5.0 or v.pos.distance_to(a.pos) > Noodklus.BLUS_VER:
			continue
		var p := a.pos + a.vooruit() * 1.2
		spuit(Vector3(p.x, a.hoogte + 3.0, p.y), Vector3(v.pos.x, v.hoogte + 0.4, v.pos.y))
		v.kracht -= dt / Noodklus.BLUS_TIJD
		if v.kracht <= 0.0:
			vuren.erase(v)
			_spel.verdien(BRANDJE, "Zelf geblust!")
	if dienst.bezig() or _spel.optocht.bezig():
		_vuur_tijd = maxf(_vuur_tijd, 30.0)            # nu even geen brandjes erbij
	_vuur_tijd -= dt
	if _vuur_tijd > 0.0:
		return
	if not vuren.is_empty():
		if inzetten.any(func(i): return i.vuur and vuren.has(i.vuur)) or ploeg.rukt_uit():
			_vuur_tijd = 5.0
			return
		vuren.clear()                                  # vanzelf uitgebrand
	_vuur_tijd = _rng.randf_range(150.0, 300.0)
	var ps := _spel.speler_pos()
	if _spel.klimaat.land != VerreLanden.Land.THUIS or not Terrein.in_stad(ps) or _spel.missies.nood.totaal > 0 or _spel.politie.sterren() > 0 \
			or _spel.zit_vast() or _spel.klimaat.regen > 0.3 or inzetten.any(func(i): return i.soort == Auto.Soort.BRANDWEER):
		_vuur_tijd = 15.0
		return
	for n in 60:
		var plek: Array = _spel.verkeer.plekken[_rng.randi() % _spel.verkeer.plekken.size()]
		var d := ps.distance_to(plek[2])
		if d > 35.0 and d < 100.0 and Kazerne.MIDDEN.distance_to(plek[2]) > 40.0 and _spel.terrein.is_klaar(plek[2]):
			var p := MissiesNood._stoepen(_spel.missies, [plek[2]])[0]
			if _spel.wegen.afstand_tot_weg(p) > 0.5 and p.distance_to(ps) > 20.0:
				steek_aan(p)
				return
	_vuur_tijd = 10.0


func steek_aan(p: Vector2) -> void:
	var v := Noodklus.Vuur.new()
	v.pos = p
	v.hoogte = _spel.terrein.hoogte(p)
	vuren.append(v)
	_vuur_tijd = 90.0
	roep(Auto.Soort.BRANDWEER, p, null, v)
	_spel.melding.emit("Er staat een prullenbak in brand! " + ("De ploeg van de kazerne rukt uit" if ploeg.rukt_uit() else "De brandweer is gebeld"))


## Af en toe zet een ambulance of brandweerauto uit het verkeer zomaar de sirene aan.
func _tik_passant(dt: float) -> void:
	_passant_tijd -= dt
	if _passant:
		if _passant_tijd <= 0.0 or not _spel.verkeer.bestuurders.has(_passant):
			if _passant.auto != _spel.auto:
				_passant.auto.zwaailicht = false
			_passant.haast = 0.0
			_passant = null
			_passant_tijd = _rng.randf_range(40.0, 100.0)
	elif _passant_tijd <= 0.0:
		_passant_tijd = 5.0
		for b in _spel.verkeer.bestuurders:
			if b.auto.soort in [Auto.Soort.AMBULANCE, Auto.Soort.BRANDWEER] and b.haast == 0.0 and not b.aangekomen and b.schrik <= 0.0:
				_passant = b
				b.haast = HAAST
				b.auto.zwaailicht = true
				_passant_tijd = 18.0
				return


# ---------------------------------------------------------------- vuilnis

func _tik_vuilnis(dt: float) -> void:
	for b: Verkeer.Bestuurder in _rondes.keys():
		if not _spel.verkeer.bestuurders.has(b):
			_ruim_op(_rondes[b])
			_rondes.erase(b)
	for b in _spel.verkeer.bestuurders:
		if b.auto.soort != Auto.Soort.VUILNIS or b.haast > 0.0:
			continue
		if not _rondes.has(b):
			_rondes[b] = Ronde.new()
		var r: Ronde = _rondes[b]
		if r.klus:
			if r.klus.klaar:
				r.klus = null
				r.meters = 0.0
				r.stop = -1.0
				_ruim_op(r)
				rij_door(b)
			continue
		var pad := b.paden[0]
		r.meters += b.auto.snelheid * dt
		if r.stop < 0.0:
			if r.meters > TUSSEN_STOPS and not pad.is_kruising and pad.lengte - b.s > 40.0:
				_zet_zakken(b, r)
		elif pad != r.pad:                             # voorbij gereden
			r.stop = -1.0
			b.rem_pad = null
			_ruim_op(r)
		elif b.s >= r.stop - 0.5:
			b.aangekomen = true
			var achter := pad.op(r.stop) - b.auto.vooruit() * (b.auto.lengte * 0.5 - 0.3) + b.auto.rechts() * (b.auto.breedte * 0.5 + 0.8)
			var punten := []
			for z in r.zakken:
				punten.append([z.pos, 0.4, "pak"])
				punten.append([achter, 0.3, "gooi"])
			r.klus = bemanning(b.auto, b, achter, Color(1.0, 0.5, 0.1), punten)


func _ruim_op(r: Ronde) -> void:
	for z in r.zakken:
		zakken.erase(z)
	r.zakken.clear()


## Twee zakken aan de stoeprand, een eindje verderop. Staat daar iets, dan een stukje later nog eens proberen.
func _zet_zakken(b: Verkeer.Bestuurder, r: Ronde) -> void:
	var pad := b.paden[0]
	var stop := b.s + 26.0
	var q := stop - b.auto.lengte * 0.5 - 1.0
	var voor := (pad.op(q + 1.0) - pad.op(q - 1.0)).normalized()
	var p := pad.op(q)
	var opzij := 2.0
	while opzij < 8.0 and _spel.wegen.afstand_tot_weg(p + voor.orthogonal() * -opzij) < 0.9:
		opzij += 0.4
	p -= voor.orthogonal() * opzij
	r.meters = TUSSEN_STOPS - 8.0
	if opzij >= 8.0 or not _spel.wagenpark.rond(p, 3.2).is_empty() or _spel._duw_speler(p, _spel.terrein.hoogte(p)).length() > 0.02:
		return
	r.stop = stop
	r.pad = pad
	b.rem_pad = pad
	b.rem_s = stop
	for i in 2:
		var z := Zak.new()
		z.pos = p + voor * i * 0.75
		z.hoogte = _spel.terrein.hoogte(z.pos)
		r.zakken.append(z)
		zakken.append(z)
