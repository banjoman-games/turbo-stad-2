class_name Treinroof
extends RefCounted
## De treinroof (Spel.treinroof): de Klunsbende overvalt de Hobbelslak. Jij rent over de daken van de wagons naar de goudkist.
## Alles op het dak gaat in treinmeters: `u` = van achter (0) naar voren, `y` = naar rechts, `z` = boven het dak.
## `plaats(u, y, z)` rekent dat om naar de wereld. Het rijden zelf doet Treintje. Tekenen: treinroof_3d.gd / treinroof_2d.gd.

enum Fase {NIETS, IN, DAK, KIST, FEEST, UIT}
enum Staat {STA, GOOI, DUW, DUIZELIG, VALT, WEG}

const DAKEN: Array[Vector2] = [Vector2(0.0, 4.2), Vector2(4.5, 8.7), Vector2(9.0, 13.2)]   ## van u tot u: laatste wagon, middelste, voorste
const MIDDENS: Array[float] = [2.1, 6.6, 11.1, 15.8]      ## midden van elke wagen (de laatste = de locomotief)
const DAKHOOGTE := 2.54
const RAND := 0.75                          ## zo ver kun je naar opzij
const KIST_U := 12.6
const HARTEN := 5
const DOEK := 1.4                           ## zo lang duurt het zwarte beeld (s)
const REN := 3.4
const SPRONG := 4.3
const ZWAAR := 11.0
const DICHTBIJ := 1.75                      ## zo ver reiken armen (m)
const TAART_V := 6.5
const BALK_H := 1.25                        ## zo hoog boven het dak hangt de balk: bukken!
const TIJD := 120.0                         ## dan staat de vluchtauto van de bende klaar (s)
const PRIJS := 5000
const PRIJS_WEER := 2000
const BENDE := [
	{"naam": "Klaas Kluns", "levens": 2, "shirt": Color(0.95, 0.75, 0.1), "broek": Color(0.2, 0.2, 0.25), "haar": Color(0.8, 0.4, 0.15), "kapsel": 2, "vorm": Vector3(1.0, 0.94, 1.0),
		"hoi": "Klaas Kluns: \"Dit is een overval! Geloof ik!\"", "au": ["Mijn veter!", "Niet eerlijk!"], "weg": "Klaas valt in een hooiberg. \"Is dit de eerste klas?\""},
	{"naam": "Loes Losvast", "levens": 2, "shirt": Color(0.75, 0.2, 0.5), "broek": Color(0.15, 0.15, 0.2), "haar": Color(0.12, 0.09, 0.07), "kapsel": 1, "vorm": Vector3(0.92, 1.03, 0.92),
		"hoi": "Loes Losvast: \"Ik heb taart. En ik ga NIET delen. Ik ga GOOIEN!\"", "au": ["Mijn slagroom!", "Hou me losvast!"], "weg": "Loes rolt in een struik. De taart landt op haar hoofd"},
	{"naam": "Baas Bonk", "levens": 3, "shirt": Color(0.16, 0.16, 0.2), "broek": Color(0.3, 0.1, 0.1), "haar": Color(0.1, 0.1, 0.1), "kapsel": 5, "vorm": Vector3(1.28, 1.08, 1.28),
		"hoi": "Baas Bonk: \"Dat goud is van MIJ! Ik heb het zelf gestolen!\"", "au": ["BONK!", "Mijn snor!", "Mama!"], "weg": "Baas Bonk plonst in een modderpoel. \"BONK,\" zegt de modder"}]
const STOOM := ["Er ligt goud in mijn trein!", "Ik hoor voetstappen. Op het DAK.", "Help! De Klunsbende!", "Goud? Welk goud? O ja, DAT goud."]

class Bandiet:
	var nr := 0
	var pop := Poppetje.new()
	var levens := 2
	var staat := Staat.STA
	var tijd := 1.5                         ## zo lang duurt deze staat nog
	var u := 0.0
	var y := 0.0
	var z := 0.0
	var vz := 0.0
	var vu := 0.0

class Taart:
	var u := 0.0
	var y := 0.0
	var z := 1.15

var fase := Fase.NIETS
var bende: Array[Bandiet] = []
var taarten: Array[Taart] = []
var u := 0.6
var y := 0.0
var z := 0.0
var vz := 0.0
var vu := 0.0                               ## weggeduwd (m/s)
var harten := HARTEN
var taart_op := 0.0                         ## er zit taart in je gezicht: je loopt langzamer (s)
var veilig_tijd := 0.0                      ## net geraakt: even niet nog een keer
var balk_u := INF                           ## de hoogtebalk: zoveel treinmeter, komt steeds dichterbij
var balk_plek := Vector3.ZERO               ## ...en waar hij staat in de wereld (x, hoogte, y)
var balk_hoek := 0.0
var donker := 0.0
var klok := 0.0
var keer := 0
var record := 0.0                           ## snelste tijd (s), 0 = nog nooit
var stoom: Voetganger                       ## Machinist Stoom op het perron
var _balk_tijd := 9.0
var _mep := 0.0
var _tijd := 0.0
var _gelukt := false
var _praat := 2.0
var _laatst := Vector2.ZERO
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 102


func bewaar() -> Dictionary:
	return {"keer": keer, "record": record}


func begin(d: Dictionary) -> void:
	_wis()
	fase = Fase.NIETS
	keer = int(d.get("keer", 0))
	record = float(d.get("record", 0.0))


func bezig() -> bool:
	return fase != Fase.NIETS


## Staat de speler op het dak? (Telt mee in Spel.reist().)
func op_dak() -> bool:
	return not bende.is_empty()


func _wis() -> void:
	bende.clear()
	taarten.clear()
	balk_u = INF
	donker = 0.0
	var sp := _spel.speler
	sp.bukt = false
	sp.juicht = false
	sp.gooit = 0.0
	sp.in_lucht = false
	sp.springt = false


## Stoppen mag altijd. Staat de speler nog op het dak, dan komt hij naast de trein terecht.
func stop(waarom := "") -> void:
	var erop := op_dak() and _spel.te_voet and _spel.speler.pos == _laatst
	_wis()
	fase = Fase.NIETS
	if erop:
		_spel.zet_naast(_spel.treintje.wagons[-1])
	if waarom != "":
		_spel.melding.emit(waarom, true)


# ---------------------------------------------------------------- plekken

## Van treinmeters naar de wereld: [plek, hoogte, hoek].
func plaats(pu: float, py: float, pz: float) -> Array:
	var t := _spel.treintje
	var wagens: Array[Auto] = [t.wagons[2], t.wagons[1], t.wagons[0], t.loc]
	var i := 0
	while i < 3 and pu > (MIDDENS[i] + MIDDENS[i + 1]) * 0.5:
		i += 1
	var a := wagens[i]
	var p := a.pos + a.vooruit() * (pu - MIDDENS[i]) + a.rechts() * py
	var n := _spel.terrein.normaal(a.pos)
	var d := p - a.pos
	p += Vector2(n.x, n.z) * DAKHOOGTE                       # de wagon helt mee met de weg
	return [p, a.hoogte - (n.x * d.x + n.z * d.y) / n.y + n.y * DAKHOOGTE + pz, a.hoek]


## Op welk dak is dit? -1 = ertussen.
static func dak(pu: float) -> int:
	for i in DAKEN.size():
		if pu >= DAKEN[i].x and pu <= DAKEN[i].y:
			return i
	return -1


## De boef die nu aan de beurt is, of null.
func nu() -> Bandiet:
	for b in bende:
		if b.staat < Staat.VALT:
			return b
	return null


func stoom_plek() -> Vector2:
	var st := _spel.treintje.stations[0]
	return st.perron + Vector2(3.4, 0.1).rotated(st.hoek)


# ---------------------------------------------------------------- knoppen

func _bij_stoom() -> bool:
	return stoom != null and fase == Fase.NIETS and _spel.te_voet and not _spel.reist() and not _spel.speler.in_lucht and _spel.speler.pos.distance_to(stoom.pos) < 2.3


func hint() -> String:
	if fase == Fase.KIST:
		return "E = de goudkist pakken" if _bij_kist() else "Ren naar de goudkist!"
	if fase == Fase.FEEST or fase == Fase.UIT:
		return "Hoera!" if _gelukt else ""
	if op_dak():
		if balk_u < u + 15.0 and balk_u > u - 0.5:
			return "BUKKEN!  (Shift vasthouden)"
		var b := nu()
		if b and b.staat == Staat.DUIZELIG:
			return "E = DUWEN!  Hij is duizelig"
		if b and b.staat == Staat.DUW:
			return "PAS OP! Stap achteruit of spring (F)"
		return "F = springen   Shift = bukken   E = duwen"
	if _bij_stoom():
		return "E = de goudtrein bewaken (Klunsbende)"
	return ""


func doe() -> bool:
	if op_dak():
		if fase == Fase.KIST and _bij_kist():
			_gewonnen()
		elif fase == Fase.DAK:
			duw()
		return true
	if fase != Fase.NIETS:
		return true
	if not _bij_stoom():
		return false
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Machinist Stoom: \"Jij hebt zelf sterren! Straks pik jij mijn goud nog\"")
	elif _spel.missies.actief or _spel.optocht.bezig() or _spel.optreden.bezig():
		_spel.melding.emit("Machinist Stoom: \"Maak eerst af waar je mee bezig bent!\"")
	else:
		fase = Fase.IN
		_tijd = 0.0
	return true


## De knop om te springen. true = wij hebben hem gebruikt.
func spring() -> bool:
	if not op_dak():
		return bezig()
	if z <= 0.0 and vz == 0.0 and not _spel.speler.bukt:
		vz = SPRONG
		_spel.geluid.emit("stap", _spel.speler.pos, 0.6)
	return true


## Zoveel seconden tot de vluchtauto er is. Hoe vaker je wint, hoe korter.
func nog() -> float:
	return TIJD - 10.0 * mini(keer, 4) - klok


func _bij_kist() -> bool:
	return absf(u - KIST_U) < 1.1


## De knop E: geef de boef een duw. Alleen als hij duizelig is, gaat hij om.
func duw() -> void:
	if _mep > 0.0:
		return
	_mep = 0.45
	_spel.speler.gooit = 1.0
	var b := nu()
	if b == null or b.u - u > DICHTBIJ or absf(b.y - y) > 1.0:
		return
	if b.staat != Staat.DUIZELIG:
		_spel.geluid.emit("boing", _spel.speler.pos, 0.6)
		vu = -3.0
		_spel.melding.emit("%s staat stevig! Wacht tot hij wankelt" % b.pop.naam if b.nr != 1 else "Loes staat stevig! Wacht tot ze wankelt", true)
		return
	b.levens -= 1
	_spel.geluid.emit("klap", _spel.speler.pos, 0.7)
	if b.levens <= 0:
		b.staat = Staat.VALT
		b.tijd = 2.0
		b.vz = 4.5
		_spel.geluid.emit("gil", _spel.speler.pos, 0.6)
		_spel.melding.emit(BENDE[b.nr].weg, true)
		taarten.clear()
		if b.nr < bende.size() - 1:
			bende[b.nr + 1].tijd = 2.5
			_spel.melding.emit(BENDE[b.nr + 1].hoi)
		else:
			fase = Fase.KIST
			_spel.melding.emit("De goudkist is vrij! Pak hem, voor we er zijn!")
		return
	b.vu = 3.0
	b.staat = Staat.STA
	b.tijd = 1.0
	var au: Array = BENDE[b.nr].au
	_spel.melding.emit("%s: \"%s\"" % [b.pop.naam, au[_rng.randi() % au.size()]], true)


# ---------------------------------------------------------------- begin en eind

func _zet_op() -> void:
	var t := _spel.treintje
	t.mee = false
	t._plaats(0, t.stations[0].s)
	t._kom_aan(0)
	t._wacht = 0.6
	for i in BENDE.size():
		var g: Dictionary = BENDE[i]
		var b := Bandiet.new()
		b.nr = i
		b.levens = g.levens + (1 if keer >= 3 else 0)
		b.pop.naam = g.naam
		b.pop.shirt = g.shirt
		b.pop.broek = g.broek
		b.pop.haar = g.haar
		b.pop.kapsel = g.kapsel
		b.pop.vorm = g.vorm
		b.pop.extra = "masker"
		b.u = DAKEN[i].y - 0.7
		b.tijd = 3.5
		bende.append(b)
	u = 0.5
	y = 0.0
	z = 0.0
	vz = 0.0
	vu = 0.0
	harten = HARTEN
	taart_op = 0.0
	veilig_tijd = 0.0
	klok = 0.0
	_mep = 0.0
	_balk_tijd = 11.0
	_gelukt = false
	_spel.speler.rolt = false
	_spel.speler.zwemt = false
	_spel.speler.klimt = null
	_zet_neer(0.0)


func _gewonnen() -> void:
	fase = Fase.FEEST
	_tijd = 0.0
	_gelukt = true
	keer += 1
	var beter := record == 0.0 or klok < record
	if beter:
		record = klok
	_spel.geluid.emit("fanfare", _spel.speler.pos, 0.8)
	_spel.geluid.emit("stoomfluit", _spel.speler.pos, 0.8)
	_spel.missies.uitslag.emit("GOUD GERED!", "De Klunsbende ligt in de modder. Tijd: %s%s" % [_mmss(klok), "   Nieuw record!" if beter and keer > 1 else ""], true)
	_spel.verdien(PRIJS if keer == 1 else PRIJS_WEER, "van Machinist Stoom")
	if keer == 1:
		_spel.meubels.dozen.append("goudkist")
		_spel.melding.emit("Je mag de GOUDKIST houden! Zonder het goud. Hij zit in een doos voor in je huis")


func _verloren(titel: String, tekst_: String) -> void:
	fase = Fase.UIT
	_tijd = 0.0
	_gelukt = false
	taarten.clear()
	_spel.geluid.emit("toet", _spel.speler.pos, 0.8)
	_spel.missies.uitslag.emit(titel, tekst_, false)


static func _mmss(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	_tik_stoom(dt)
	if fase == Fase.NIETS:
		return
	_tijd += dt
	if fase == Fase.IN:
		donker = clampf(minf(_tijd * 2.8, (DOEK - _tijd) * 2.8), 0.0, 1.0)
		if not op_dak():
			if not _spel.te_voet or _spel.reist():
				stop()
				return
			if _tijd > DOEK * 0.5:
				_zet_op()
		if _tijd >= DOEK:
			donker = 0.0
			fase = Fase.DAK
			_spel.melding.emit("De Klunsbende zit op het dak! Red het goud voor hun vluchtauto er is!", true)
			_spel.melding.emit(BENDE[0].hoi)
	if not op_dak():
		if fase == Fase.UIT:                      # al beneden: het beeld komt terug
			donker = clampf((DOEK - _tijd) * 2.8, 0.0, 1.0)
			if _tijd >= DOEK:
				donker = 0.0
				fase = Fase.NIETS
		return
	var t := _spel.treintje
	if not _spel.te_voet or _spel.speler.pos != _laatst:
		stop()                                    # iemand anders heeft de speler neergezet
		return
	if _spel.missies.actief:
		stop()
		return
	if fase == Fase.DAK or fase == Fase.KIST:
		if t.staat == Treintje.Staat.STIL:
			stop("De Hobbelslak staat naast de weg. De Klunsbende is weggerend!")
			return
		if nog() <= 0.0 or t.staat == Treintje.Staat.STATION and t.doel == 1:
			_verloren("TE LAAT!", "De bende springt in de vluchtauto. Met het goud!")
		else:
			klok += dt
			_tik_balk(dt)
			_tik_bende(dt)
			_tik_taarten(dt)
	else:
		for b in bende:
			_tik_val(b, dt)
	if op_dak():
		_tik_speler(dt)
	if fase == Fase.FEEST and _tijd > 5.0:
		fase = Fase.UIT
		_tijd = 0.0
	if fase == Fase.UIT:
		donker = clampf((_tijd - (0.0 if _gelukt else 1.6)) * 2.8, 0.0, 1.0)
		if donker >= 1.0:
			_naar_beneden()


## Achter het zwarte beeld: de trein staat op het station en jij op het perron.
func _naar_beneden() -> void:
	var t := _spel.treintje
	_wis()
	donker = 1.0
	t._plaats(1, t.stations[1].s)
	t._kom_aan(1)
	_spel.zet_neer(t.stations[1].perron, t.stations[1].hoek + PI * 0.5)
	_tijd = DOEK * 0.5


func _tik_speler(dt: float) -> void:
	var sp := _spel.speler
	veilig_tijd = maxf(0.0, veilig_tijd - dt)
	taart_op = maxf(0.0, taart_op - dt)
	_mep = maxf(0.0, _mep - dt)
	sp.gooit = maxf(0.0, sp.gooit - dt * 3.5)
	var wil := Vector2.ZERO                         # x = naar voren, y = naar rechts
	sp.bukt = false
	if fase != Fase.IN and fase != Fase.UIT and _spel.mag_sturen():
		var langs := Input.get_axis("loop_achteruit", "loop_vooruit")
		var opzij := Input.get_axis("links", "rechts")
		wil = Vector2(langs, opzij)
		if _spel.van_boven:                         # van boven: gewoon de kant op die je indrukt
			wil = Vector2(opzij, -langs).rotated(-float(plaats(u, y, z)[2]))
		wil = wil.limit_length(1.0)
		sp.bukt = z <= 0.0 and (Input.is_action_pressed("turbo") or Input.is_action_pressed("dalen"))
	var hard := REN * (0.35 if sp.bukt else 0.55 if taart_op > 0.0 else 1.0)
	vu = move_toward(vu, 0.0, 14.0 * dt)
	var loopt := Vector2(wil.x * hard * (1.0 if wil.x > 0.0 else 0.8), wil.y * hard * 0.7)
	u += (loopt.x + vu) * dt
	y = clampf(y + loopt.y * dt, -RAND, RAND)
	var b := nu()
	u = clampf(u, 0.25, b.u - 0.65 if b and b.u - 0.65 > 0.25 else 12.9)      # je komt niet zomaar langs hem
	sp.snelheid = loopt.x if absf(loopt.x) > 0.1 else absf(loopt.y)
	sp.stap += sp.snelheid * dt
	if z > 0.0 or vz != 0.0:
		z += vz * dt
		vz -= ZWAAR * dt
		if z <= 0.0 and vz < 0.0:
			z = 0.0
			vz = 0.0
			_spel.geluid.emit("stap", sp.pos, 0.5)
	if z <= 0.0 and dak(u) < 0:                     # tussen twee wagons
		_tussen_de_wagons()
	sp.juicht = fase == Fase.FEEST
	_zet_neer(dt)


func _tussen_de_wagons() -> void:
	var k := 0
	for i in DAKEN.size():
		if DAKEN[i].y < u:
			k = i
	u = DAKEN[k].y - 0.9
	vu = 0.0
	_au("Oeps, tussen de wagons! Knip duwt je weer omhoog", 0.0)


## Er gaat een hart af. `terug` = zo hard vlieg je naar achteren.
func _au(tekst_: String, terug: float) -> void:
	if veilig_tijd > 0.0 or fase == Fase.FEEST or fase == Fase.UIT:
		return
	harten -= 1
	veilig_tijd = 1.1
	vu = -terug
	_spel.geluid.emit("oef", _spel.speler.pos, 0.8)
	if harten <= 0:
		_verloren("VAN HET DAK!", "Je landt in een hooiberg. De Klunsbende zwaait je vrolijk uit")
	else:
		_spel.melding.emit(tekst_, true)


func _zet_neer(_dt: float) -> void:
	var sp := _spel.speler
	var w := plaats(u, y, z)
	sp.pos = w[0]
	sp.hoogte = w[1]
	sp.hoek = w[2]
	sp.vz = 0.0
	sp.in_lucht = z > 0.15
	sp.springt = false
	_laatst = sp.pos
	for b in bende:
		var q := plaats(b.u, b.y, b.z)
		b.pop.pos = q[0]
		b.pop.hoogte = q[1]
		b.pop.hoek = q[2] + PI
		b.pop.in_lucht = b.staat == Staat.VALT


# ---------------------------------------------------------------- de bende

func _tempo() -> float:
	return 1.0 + 0.12 * mini(keer, 4)


func _tik_bende(dt: float) -> void:
	for b in bende:
		_tik_val(b, dt)
	var b := nu()
	if b == null or fase != Fase.DAK:
		return
	b.pop.gooit = maxf(0.0, b.pop.gooit - dt * 2.5)
	b.pop.snelheid = 0.0
	var d := DAKEN[b.nr]
	b.vu = move_toward(b.vu, 0.0, 9.0 * dt)
	b.u += b.vu * dt
	b.tijd -= dt
	var ver := b.u - u
	match b.staat:
		Staat.STA:
			if b.tijd < 1.2:                        # naar je toe schuifelen
				var naar := clampf(u + 1.35, d.x + 0.5, d.y - 0.4)
				var stap := clampf(naar - b.u, -dt, dt) * 0.9 * _tempo()
				b.u += stap
				b.y = move_toward(b.y, clampf(y, -RAND, RAND), dt * 0.8)
				b.pop.snelheid = 1.0 if absf(stap) > 0.001 else 0.0
				b.pop.stap += absf(stap) * 1.5
			if b.tijd <= 0.0:
				b.staat = Staat.DUW if ver < DICHTBIJ + 0.2 else Staat.GOOI
				b.tijd = 0.75 / _tempo() if b.staat == Staat.DUW else 0.5
		Staat.GOOI:
			b.pop.gooit = 1.0
			if b.tijd <= 0.0:
				var t := Taart.new()
				t.u = b.u - 0.4
				t.y = b.y
				taarten.append(t)
				_spel.geluid.emit("zoef", b.pop.pos, 0.6)
				b.staat = Staat.STA
				b.tijd = _rng.randf_range(1.3, 2.1) / _tempo() * (0.75 if b.nr == 1 else 1.0)
		Staat.DUW:
			if b.tijd <= 0.0:
				b.pop.gooit = 1.0
				if ver < DICHTBIJ and absf(b.y - y) < 0.85 and z < 0.45:
					b.staat = Staat.STA
					b.tijd = 1.4
					_au("%s geeft je een zet!" % b.pop.naam, 7.0)
				else:                               # mis: hij duwt in de lucht en wankelt
					b.staat = Staat.DUIZELIG
					b.tijd = 1.9 / _tempo()
					_spel.geluid.emit("boing", b.pop.pos, 0.7)
		Staat.DUIZELIG:
			if b.tijd <= 0.0:
				b.staat = Staat.STA
				b.tijd = 1.0
	b.u = clampf(b.u, d.x + 0.5, d.y - 0.4)
	b.pop.juicht = b.staat == Staat.DUW or b.staat == Staat.DUIZELIG


func _tik_val(b: Bandiet, dt: float) -> void:
	if b.staat != Staat.VALT:
		return
	b.tijd -= dt
	b.y += 3.2 * dt
	b.u -= 2.0 * dt
	b.z += b.vz * dt
	b.vz -= ZWAAR * dt
	b.pop.juicht = true
	if b.z < -DAKHOOGTE or b.tijd <= 0.0:
		b.staat = Staat.WEG
		_spel.geluid.emit("plof", b.pop.pos, 0.6)


func _tik_taarten(dt: float) -> void:
	for i in range(taarten.size() - 1, -1, -1):
		var t := taarten[i]
		t.u -= TAART_V * _tempo() * dt
		t.z -= 0.12 * dt
		if t.u < -1.0:
			taarten.remove_at(i)
		elif absf(t.u - u) < 0.3 and absf(t.y - y) < 0.42 and not _spel.speler.bukt and z < 0.75:
			taarten.remove_at(i)
			taart_op = 1.6
			_spel.geluid.emit("plof", _spel.speler.pos, 0.8)
			_au("SPLETS! Taart in je gezicht. Wel lekker", 1.5)


## Een balk met MAX 3 METER staat vast langs de weg: de trein rijdt eronderdoor.
func _tik_balk(dt: float) -> void:
	var t := _spel.treintje
	if balk_u == INF:
		_balk_tijd -= dt
		if _balk_tijd > 0.0 or t._ai == null or t.loc.snelheid < 7.0 or t._nog() < 70.0 or fase == Fase.KIST:
			return
		var voor := 34.0
		var p := t._ai.plek(voor)
		balk_u = MIDDENS[3] + voor
		balk_hoek = (t._ai.plek(voor + 1.0) - t._ai.plek(voor - 1.0)).angle()
		balk_plek = Vector3(p.x, _spel.terrein.hoogte(p), p.y)
		_spel.geluid.emit("stoomfluit", t.loc.pos, 0.7)
		_spel.melding.emit("LAGE BALK! Bukken! (Shift)", true)
		return
	var oud := balk_u
	balk_u -= t.loc.snelheid * dt
	if oud > u and balk_u <= u and not _spel.speler.bukt:
		_spel.geluid.emit("bong", _spel.speler.pos, 0.9)
		_au("KLONK! Dat was je voorhoofd", 4.0)
	var b := nu()
	if b and oud > b.u and balk_u <= b.u and (b.staat == Staat.DUIZELIG or _rng.randf() < 0.6):
		b.staat = Staat.DUIZELIG
		b.tijd = 2.6 / _tempo()
		_spel.geluid.emit("bong", b.pop.pos, 0.9)
		_spel.melding.emit("KLONK! %s vergat te bukken. Duwen, NU!" % b.pop.naam, true)
	if balk_u < -30.0:
		balk_u = INF
		_balk_tijd = _rng.randf_range(7.0, 11.0)


## Machinist Stoom staat op het perron bij de kermis, als je in de buurt bent.
func _tik_stoom(dt: float) -> void:
	var p := stoom_plek()
	var ver := _spel.speler_pos().distance_to(p)
	var vg := _spel.voetgangers
	if stoom == null:
		if ver < 70.0 and _spel.terrein.is_klaar(p):
			stoom = Voetganger.new(_rng)
			stoom.pos = p
			stoom.hoogte = _spel.terrein.hoogte(p)
			stoom.grond = stoom.hoogte
			stoom.hoek = _spel.treintje.stations[0].hoek + PI
			stoom.maat = 1.0
			stoom.shirt = Color(0.1, 0.35, 0.2)
			stoom.broek_nr = 1
			stoom.haar_nr = 4
			stoom.heeft_paraplu = false
			stoom.staat = Voetganger.Staat.WACHT
			vg.op_weg_bij(stoom, _spel.treintje.stations[0].pad.weg)
			vg.mensen.push_front(stoom)
		return
	if ver > 130.0 or not vg.mensen.has(stoom) or stoom.pos.distance_to(p) > 8.0:
		stoom.weg_ermee = true
		stoom = null
		return
	if stoom.staat == Voetganger.Staat.LOOPT:
		stoom.staat = Voetganger.Staat.WACHT
	_praat -= dt
	if _praat <= 0.0:
		_praat = 6.0
		if ver < 14.0 and stoom.staat == Voetganger.Staat.WACHT:
			stoom.zeg(STOOM[_rng.randi() % STOOM.size()])


# ---------------------------------------------------------------- in beeld

func tekst() -> String:
	if fase == Fase.FEEST:
		return "Het goud is gered!"
	if fase == Fase.KIST:
		return "Pak de goudkist voorop!   nog %d s" % ceili(nog())
	var b := nu()
	if b == null:
		return ""
	return "%s: nog %dx duwen   nog %d s" % [b.pop.naam, b.levens, ceili(nog())]


func balk() -> Array:
	if fase != Fase.DAK and fase != Fase.KIST:
		return []
	return [float(harten) / HARTEN, Color(1.0, 0.55, 0.2), "Moed"]


func veilig() -> Vector3:
	var p := _spel.treintje.stations[0].perron
	return Vector3(p.x, p.y, _spel.terrein.hoogte(p))
