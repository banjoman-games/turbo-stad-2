class_name Optocht
extends RefCounted
## De grote optocht (Spel.optocht, stap 100): alle gekke figuren uit het spel lopen een rondje door de stad.
## Jij staat op de taartwagen en gooit snoep naar mensen met een ballon. Gaat er iets mis in de stoet, dan spring je eraf
## en los je het op. De stoet volgt `lijn` (het midden van de weg, een punt per meter); `voor` = zo ver is de burgemeester.

enum Fase {NIETS, IN, LOOPT, FEEST, UIT}

const KRUISPUNTEN := [34, 35, 28, 21, 20, 27]   ## het rondje, vanaf de straat langs het Knalplein
const TEMPO := 2.5                     ## m/s
const START_UUR := 17.0                ## dan is het donker als het vuurwerk begint
const DOEK := 1.5                      ## zo lang duurt het zwarte beeld (s)
const FEEST := 18.0
const STAAT := Vector2(12.6, -8.4)     ## hier wacht de burgemeester (eigen meters van het Knalplein)
const LETTER := Color(0.95, 0.35, 0.6)
## Zoveel meter achter de burgemeester komt elk onderdeel.
const VOLG := {"baas": 0.0, "taart": 8.0, "fanfare": 17.0, "kanon": 25.0, "oma": 30.0, "mummie": 35.0, "kaas": 43.0, "kameel": 51.0, "monster": 63.0, "team": 75.0, "bezem": 83.0}
const WAGENS := {"taart": Vector2(3.6, 1.25), "monster": Vector2(4.2, 1.3), "team": Vector2(3.6, 1.25)}   ## halve lengte en breedte
const PODIUM := Vector3(-2.5, 1.45, 0.0)   ## hier sta jij op de taartwagen: naar voren, hoogte, opzij
const VLOER := 0.95                    ## hoogte van de vloer van de teamwagen
const OM_DE := 6.0                     ## om de zoveel meter staat er publiek
const GOOI_RUST := 0.3
const VLUCHT := 0.55                   ## zo lang is een snoepje in de lucht (s)
const RAAK := 2.6                      ## zo dichtbij moet het landen (m)
const PECH_OP := [60.0, 150.0, 245.0, 340.0]   ## na zoveel meter gaat er iets mis
const PECH_MAX := 40.0                 ## dan lost de burgemeester het zelf op (s)
const PECH_BLIJ := 5
## [naam, blije mensen, geld]
const PRIJZEN := [["Gezellige optocht", 15, 1000], ["Geweldige optocht", 32, 3000], ["LEGENDARISCHE OPTOCHT", 48, 7500]]
## Wat er mis kan gaan: wat je hoort, wat je doet, hoe vaak drukken, en wat ze zeggen als het lukt.
const PECH := {
	"oma": ["Oma Rollator staat stil: haar raketmotor hapert!", "aanduwen", 6, "FIEEEUW! Oma: \"TE HARD! TE HARD! Joehoe!\""],
	"mummie": ["De mummie hangt met zijn wc-papier vast aan een lantaarnpaal!", "oprollen", 9, "Mummie Moes: \"Dank je. Het begon te tochten.\""],
	"fanfare": ["Er zit een broodje kaas in de tuba!", "trekken", 7, "PLOP! De tubaspeler eet het broodje gewoon op"],
	"kaas": ["DE REUZENKAAS ROLT WEG! Ren erachteraan, helemaal naar voren!", "terugrollen", 5, "De Gouda Nostra huilt van geluk: \"Onze baby!\""],
	"kameel": ["Kameel Gerard is gaan zitten. Hij heeft geen zin meer.", "kriebelen", 7, "Gerard lacht, spuugt op de burgemeester en loopt weer door"],
	"monster": ["Het Monster van Vlog Ness wil eerst een selfie met jou!", "lachen naar de camera", 1, "KLIK! Monster: \"Het hoopje mens is weer terug, jongens!\""]}
const BAAS := ["Honderd keer iets nieuws in deze stad! Dat moet een optocht worden!", "Ik ben burgemeester Bitterbal. Ja, ik rol ook.", "De taartwagen staat klaar. Niet aan likken.", "Ik heb een hoed gekocht. Nu moet er wel een optocht komen."]
const ROEP := ["Kijk, een mummie!", "Is die taart echt?", "Die tuba is vals. Heerlijk!", "ZWAAI! ZWAAI!", "Mam, ik wil ook een monster!", "Ruikt het hier naar kaas?", "Honderd? Je ziet er jonger uit!", "Hup Oma!"]
const WIL := ["Hier! Hier!", "Snoep!", "Naar mij!", "Ik sta hier al sinds gisteren!", "Joehoe!"]
const BLIJ := ["JIPPIE!", "Dropje!", "Lekker!", "Een lolly! Met haar!", "Dank je!", "WAUW!", "Gevangen!"]
const AU := ["Au, mijn neus!", "Ik heb al! Mjam.", "Ik zit op dieet...", "In mijn oor!"]

class Plek:
	var s := 0.0
	var kant := 1.0                    ## 1 = rechts van de stoet
	var p := Vector2.ZERO
	var h := 0.0
	var hoek := 0.0
	var wil := false                   ## heeft een ballon: wil snoep
	var hoed := Color.RED
	var wie: Voetganger

class Loper:
	var pop: Poppetje
	var deel := ""
	var af := Vector2.ZERO             ## naar voren en opzij, vanaf het midden van zijn onderdeel

class Snoepje:
	var van := Vector3.ZERO            ## x, hoogte, y
	var naar := Vector3.ZERO
	var s := 0.0
	var kant := 1.0
	var t := 0.0
	var kleur := Color.WHITE

var fase := Fase.NIETS
var voor := 0.0                        ## meters langs de lijn
var v := 0.0
var gelopen := 0.0
var op_wagen := false
var blij := 0
var opgelost := 0
var pech := ""
var pech_keer := 0
var rol := 0.0                         ## de kaas: 0 = op zijn plek, 1 = helemaal voor de stoet
var stoet: Array[Loper] = []
var dieren: Array[Dieren.Dier] = []    ## 0 = Gerard, daarna de pinguïns
var publiek: Array[Plek] = []
var snoep: Array[Snoepje] = []
var donker := 0.0                      ## 0..1: het beeld wordt zwart (Hud)
var flits := 0.0                       ## de selfie van het Monster
var baas: Voetganger
var keer := 0                          ## zoveel optochten gehad, bewaard
var record := 0                        ## meeste blije mensen, bewaard
var prijs := 0                         ## beste prijs (1..3), bewaard
var lijn := PackedVector2Array()
var _hoog := PackedFloat32Array()
var _half := PackedFloat32Array()      ## halve breedte van de weg; 0 = op een kruispunt
var _weg := PackedInt32Array()
var _begin := 0.0
var _tijd := 0.0
var _pech_tijd := 0.0
var _lijst: Array = []                 ## wat er deze keer misgaat
var _rust := 0.0
var _ik := 0.0                         ## waar de speler is langs de lijn
var _teller := 0
var _praat := 3.0
var _knal := 0
var _laatst := Vector2.ZERO
var _weggezet: Array[Auto] = []
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()


func bewaar() -> Dictionary:
	return {"keer": keer, "record": record, "prijs": prijs}


func begin(d: Dictionary) -> void:
	stop()
	keer = int(d.get("keer", 0))
	record = int(d.get("record", 0))
	prijs = clampi(int(d.get("prijs", 0)), 0, PRIJZEN.size())


func bezig() -> bool:
	return fase != Fase.NIETS


## De stoet is te zien.
func te_zien() -> bool:
	return not stoet.is_empty()


## De lopers die Voetgangers3D en Voetgangers2D tekenen.
func lopers() -> Array[Voetganger]:
	var uit: Array[Voetganger] = []
	for l in stoet:
		if l.pop is Voetganger:
			uit.append(l.pop)
	return uit


# ---------------------------------------------------------------- de route

## Het midden van de weg, met vloeiende bochten over de kruispunten. Eén keer uitrekenen, pas als het nodig is.
func _maak_lijn() -> void:
	if not lijn.is_empty():
		return
	var banen := _spel.verkeer.banen
	var ruw := PackedVector2Array()
	var info := []                     # [halve breedte, weg] per punt
	var pad: Rijbanen.Pad = null
	for p: Rijbanen.Pad in banen.uit[KRUISPUNTEN[-1]]:
		if p.naar == KRUISPUNTEN[0]:
			pad = p
	var stukken := []
	for i in KRUISPUNTEN.size():
		var half := _spel.wegen.wegen[pad.weg].breedte * 0.5
		var midden := PackedVector2Array()
		var s := 3.0
		while s < pad.lengte - 3.0:
			midden.append(pad.op(s) + (pad.op(s + 0.5) - pad.op(s - 0.5)).normalized().orthogonal() * half * 0.5)
			s += 1.0
		stukken.append([midden, half, pad.weg])
		for p: Rijbanen.Pad in banen.uit[pad.naar]:
			if p.naar == KRUISPUNTEN[(i + 1) % KRUISPUNTEN.size()] and p != pad.tegen:
				pad = p
				break
	for i in stukken.size():
		var a: PackedVector2Array = stukken[i][0]
		var b: PackedVector2Array = stukken[(i + 1) % stukken.size()][0]
		for p in a:
			ruw.append(p)
			info.append([stukken[i][1], stukken[i][2]])
		var f := a[-1].distance_to(b[0]) * 0.42
		for k in range(1, 20):
			ruw.append(a[-1].bezier_interpolate(a[-1] + (a[-1] - a[-3]).normalized() * f, b[0] - (b[2] - b[0]).normalized() * f, b[0], k / 20.0))
			info.append([0.0, stukken[i][2]])
	var rest := 0.0                    # opnieuw verdelen: precies een punt per meter
	for i in ruw.size():
		var p := ruw[i]
		var q := ruw[(i + 1) % ruw.size()]
		var d := p.distance_to(q)
		while rest < d:
			var w := p.lerp(q, rest / d)
			lijn.append(w)
			_hoog.append(_spel.terrein.bereken(w.x, w.y))
			_half.append(info[i][0])
			_weg.append(info[i][1])
			rest += 1.0
		rest -= d
	_begin = zoek(Knalplein.plek(Vector2(30.0, -12.5)))


func lengte() -> float:
	return lijn.size()


func op(s: float, kant := 0.0) -> Vector2:
	var i := posmod(floori(s), lijn.size())
	var p := lijn[i].lerp(lijn[(i + 1) % lijn.size()], s - floorf(s))
	return p if kant == 0.0 else p - Vector2.from_angle(richting(s)).orthogonal() * kant


func richting(s: float) -> float:
	return (_los(s + 1.2) - _los(s - 1.2)).angle()


func _los(s: float) -> Vector2:
	var i := posmod(floori(s), lijn.size())
	return lijn[i].lerp(lijn[(i + 1) % lijn.size()], s - floorf(s))


func hoog(s: float) -> float:
	var i := posmod(floori(s), lijn.size())
	return lerpf(_hoog[i], _hoog[(i + 1) % lijn.size()], s - floorf(s))


func zoek(p: Vector2) -> float:
	var beste := 0
	for i in lijn.size():
		if lijn[i].distance_squared_to(p) < lijn[beste].distance_squared_to(p):
			beste = i
	return beste


## Zo ver staat plek `s` voor de burgemeester (negatief = erachter), met het rondje meegerekend.
func _verschil(s: float, van: float) -> float:
	return fposmod(s - van + lengte() * 0.5, lengte()) - lengte() * 0.5


## Waar een onderdeel is, in meters langs de lijn.
func waar(deel: String) -> float:
	var s: float = voor - VOLG[deel]
	return s if deel != "kaas" else lerpf(s, voor + 15.0, smoothstep(0.0, 1.0, rol))


## De kaas rolt langs de andere wagens heen.
func kaas_kant() -> float:
	return 2.45 * smoothstep(0.0, 0.1, rol) * (1.0 - smoothstep(0.88, 1.0, rol))


## Plek en stand van een wagen: hij draait om zijn twee assen.
func wagen(deel: String) -> Array:
	var s := waar(deel)
	var a := _los(s - 2.2)
	var b := _los(s + 2.2)
	return [(a + b) * 0.5, (b - a).angle(), (hoog(s - 2.2) + hoog(s + 2.2)) * 0.5]


func _op_podium() -> Vector2:
	var w := wagen("taart")
	return w[0] + Vector2(PODIUM.x, PODIUM.z).rotated(w[1])


## Hier moet je zijn om de pech op te lossen.
func pechplek() -> Vector2:
	return op(waar(pech), kaas_kant() if pech == "kaas" else 0.0)


# ---------------------------------------------------------------- de knop E

func _bij_baas() -> bool:
	var sp := _spel.speler
	return baas != null and fase == Fase.NIETS and _spel.te_voet and not _spel.reist() and not sp.in_lucht and sp.pos.distance_to(baas.pos) < 2.6


func _bij_pech() -> bool:
	return pech != "" and not op_wagen and _spel.te_voet and not _spel.reist() and _spel.speler.pos.distance_to(pechplek()) < (5.2 if WAGENS.has(pech) else 4.2 if pech == "fanfare" else 3.4)


func _bij_wagen() -> bool:
	if fase != Fase.LOOPT or op_wagen or not _spel.te_voet or _spel.reist() or _spel.speler.in_lucht:
		return false
	var w := wagen("taart")
	var q: Vector2 = (_spel.speler.pos - w[0]).rotated(-w[1])
	return absf(q.x) < WAGENS.taart.x + 1.6 and absf(q.y) < WAGENS.taart.y + 1.8


func hint() -> String:
	if fase == Fase.IN or fase == Fase.UIT:
		return ""
	if op_wagen:
		return "Feest!" if fase == Fase.FEEST else "Links / rechts = snoep gooien   E = eraf springen"
	if _bij_pech():
		return "E = %s   (%d van %d)" % [PECH[pech][1], pech_keer, PECH[pech][2]]
	if _bij_wagen():
		return "E = op de taartwagen klimmen"
	if _bij_baas() and not _spel.missies.actief and _spel.oudjaar.fase == Oudjaar.Fase.NIETS:
		return "E = de grote optocht beginnen!"
	return ""


func doe() -> bool:
	if fase == Fase.IN or fase == Fase.UIT:
		return true
	if hint() == "":
		return false
	if op_wagen:
		if fase == Fase.LOOPT:
			_eraf()
	elif _bij_pech():
		_werk_aan_pech()
	elif _bij_wagen():
		op_wagen = true
		_laatst = _spel.speler.pos
		_spel.geluid.emit("stap", _spel.speler.pos, 0.8)
		_zet_speler()
	elif _spel.politie.sterren() > 0:
		_spel.melding.emit("Burgemeester Bitterbal: \"Met sterren op de wagen? Alleen op de taart!\"")
	else:
		fase = Fase.IN
		_tijd = 0.0
	return true


func _eraf() -> void:
	op_wagen = false
	var w := wagen("taart")
	var sp := _spel.speler
	var opzij := Vector2.from_angle(w[1]).orthogonal()
	sp.pos = w[0] + Vector2.from_angle(w[1]) * PODIUM.x + opzij * (WAGENS.taart.y + 0.75)
	sp.hoogte = _spel.grond_onder(sp.pos, w[2] + 1.0)
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false
	_spel.geluid.emit("stap", sp.pos, 0.8)


# ---------------------------------------------------------------- opzetten en opruimen

## Achter het zwarte beeld: straat leeg, stoet klaar, jij op de wagen.
func _zet_op() -> void:
	_spel.treintje.aan_de_kant()
	_maak_lijn()
	var k := _spel.klimaat
	k.uur = START_UUR
	if k.weer != Klimaat.Weer.ZON:
		k.zet_weer(Klimaat.Weer.ZON)
	for b in _spel.verkeer.bestuurders.duplicate():
		if b.haast == 0.0 and not b.blijft:
			_spel.verkeer.weg_ermee(b)
	for i in range(0, lijn.size(), 3):           # staat er een auto midden op de weg? Weg ermee
		for a in _spel.wagenpark.rond(lijn[i], 6.0):
			if Spel._van_auto_af(a, lijn[i]).length() < 1.9:
				_ruim_auto(a)
	voor = _begin
	v = 0.0
	gelopen = 0.0
	blij = 0
	opgelost = 0
	pech = ""
	rol = 0.0
	_rust = 0.0
	_praat = 2.0
	snoep.clear()
	_lijst = PECH.keys()
	for i in range(_lijst.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var x = _lijst[i]
		_lijst[i] = _lijst[j]
		_lijst[j] = x
	_lijst.resize(PECH_OP.size())
	_maak_stoet()
	_maak_plekken()
	if baas:
		baas.weg_ermee = true
		baas = null
	_spel.speler.badpak = false
	op_wagen = true
	_zet_stoet(0.0)
	_zet_speler()
	_spel.zoek_zichtbare()
	_spel.verplaatst.emit()


## De auto van de speler gaat naar de stoep, een andere verdwijnt.
func _ruim_auto(a: Auto) -> void:
	if a == _spel.auto or _spel.bezit.voertuigen.has(a):
		var p: Array = _spel.stoepplek(a.pos)
		if p[0] == Vector2.INF:
			p = _spel.stoepplek(Knalplein.plek(Vector2(30.0, -12.5)))
		if p[0] != Vector2.INF:
			a.pos = p[0]
			a.hoek = p[1]
			a.snelheid = 0.0
			a.hoogte = _spel.terrein.hoogte(a.pos)
			_spel.wagenpark.verplaatst(a)
			return
	if a != _spel.auto and a != _spel.meerit:
		_weggezet.append(a)                      # na de optocht staat hij er weer
		_spel.wagenpark.verwijder(a)
		_spel.zichtbaar.erase(a)


func _loper(deel: String, af: Vector2, shirt: Color, broek_nr: int, haar_nr: int) -> Voetganger:
	var w := Voetganger.new(_rng)
	w.shirt = shirt
	w.broek_nr = broek_nr
	w.haar_nr = haar_nr
	w.broek = Voetganger.BROEKEN[broek_nr]
	w.haar = Voetganger.HAREN[haar_nr]
	w.maat = 1.0
	w.heeft_paraplu = false
	w.staat = Voetganger.Staat.WACHT
	_bij_stoet(w, deel, af)
	return w


func _bij_stoet(pop: Poppetje, deel: String, af: Vector2) -> void:
	var l := Loper.new()
	l.pop = pop
	l.deel = deel
	l.af = af
	stoet.append(l)


func _maak_stoet() -> void:
	stoet.clear()
	_loper("baas", Vector2.ZERO, Color(0.1, 0.1, 0.13), 1, 4)
	for i in 6:
		_loper("fanfare", Vector2(2.0 - (i / 2) * 2.0, -0.95 if i % 2 == 0 else 0.95), Color(0.75, 0.1, 0.15), 1, i)
	_loper("kanon", Vector2(-1.5, 0.0), Knalplein.LETTER, 1, 1)
	for k: float in [-0.6, 0.6]:
		_loper("kaas", Vector2(-2.0, k), Color(0.07, 0.07, 0.09), 1, 0)
	_loper("kameel", Vector2(1.9, -0.9), Color(0.85, 0.75, 0.55), 2, 0)
	_loper("bezem", Vector2.ZERO, Color(0.95, 0.55, 0.1), 3, 1)
	var oma := Poppetje.new()
	oma.haar = Color(0.85, 0.85, 0.88)
	oma.shirt = Color(0.6, 0.3, 0.7)
	oma.broek = Color(0.45, 0.3, 0.5)
	oma.kapsel = 3
	oma.extra = "bril"
	oma.vorm = Vector3(1.0, 0.9, 1.0)
	oma.houdt = true
	_bij_stoet(oma, "oma", Vector2(-0.5, 0.0))
	var moes := Poppetje.new()
	moes.shirt = Color(0.9, 0.88, 0.78)
	moes.broek = moes.shirt.darkened(0.1)
	moes.huid = moes.shirt.darkened(0.06)
	moes.kapsel = 5
	_bij_stoet(moes, "mummie", Vector2.ZERO)
	var nr := 0
	for id: String in Team.LEDEN:                # jij staat al op de taart
		if id != _spel.team.wie and nr < 5:
			_bij_stoet(_spel.team.maak(id), "team", Vector2(2.2 - nr * 1.1, 0.45 if nr % 2 == 0 else -0.45))
			nr += 1
	dieren.clear()
	for i in 4:
		var d := _spel.dieren.maak(Dieren.Soort.KAMEEL if i == 0 else Dieren.Soort.PINGUIN, op(voor))
		d.blok = true
		d.vast = true
		d.staat = Dieren.Staat.LOOP
		d.maat = 1.0 if i == 0 else 0.9 + i * 0.1
		dieren.append(d)
		_spel.dieren.lijst.append(d)


## Waar publiek kan staan: op de stoep, met een ballon als hij snoep wil.
func _maak_plekken() -> void:
	publiek.clear()
	var s := 3.0
	while s < lengte() - 3.0:
		var half := _half[int(s)]
		for kant: float in [-1.0, 1.0]:
			if half == 0.0:
				continue
			for extra: float in [1.3, 2.2, 0.7]:
				var t := s + _rng.randf_range(-1.4, 1.4)
				var p := op(t, kant * (half + extra))
				var h := _spel.terrein.bereken(p.x, p.y)
				if _spel._duw_speler(p, h) != Vector2.ZERO:
					continue
				var q := Plek.new()
				q.s = t
				q.kant = kant
				q.p = p
				q.h = h
				q.hoek = (op(t) - p).angle()
				q.wil = _rng.randf() < 0.62
				q.hoed = Oudjaar.KLEUREN[_rng.randi() % 6]
				publiek.append(q)
				break
		s += OM_DE


## Mag altijd.
func stop() -> void:
	if op_wagen:
		op_wagen = false
		if _spel.speler.pos.distance_to(_laatst) < 3.0 and not lijn.is_empty():
			_eraf()
	fase = Fase.NIETS
	pech = ""
	rol = 0.0
	donker = 0.0
	flits = 0.0
	stoet.clear()
	snoep.clear()
	for d in dieren:
		_spel.dieren.lijst.erase(d)
	dieren.clear()
	for a in _weggezet:
		if _spel.wagenpark.rond(a.pos, 5.0).is_empty():
			_spel.wagenpark.voeg_toe(a)
	_weggezet.clear()
	for q in publiek:
		if q.wie:
			q.wie.staat = Voetganger.Staat.LOOPT     # het feest is voorbij: naar huis
	publiek.clear()


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	_tik_baas(dt)
	flits = maxf(0.0, flits - dt * 2.0)
	match fase:
		Fase.NIETS:
			return
		Fase.IN:
			_tijd += dt
			donker = clampf(minf(_tijd * 2.4, (DOEK - _tijd) * 2.4), 0.0, 1.0)
			if _tijd > DOEK * 0.5 and stoet.is_empty():
				_zet_op()
			if _tijd >= DOEK:
				donker = 0.0
				fase = Fase.LOOPT
				_spel.geluid.emit("fluit", _spel.speler.pos, 0.7)
				_spel.melding.emit("Gooi snoep naar de mensen met een BALLON: links en rechts!", true)
				_spel.melding.emit("Blijft de stoet staan? Spring eraf en los het op")
		Fase.UIT:
			_tijd += dt
			donker = clampf(minf(_tijd * 2.4, (DOEK - _tijd) * 2.4), 0.0, 1.0)
			if _tijd > DOEK * 0.5 and te_zien():
				var mee := op_wagen
				op_wagen = false
				stop()
				fase = Fase.UIT
				if mee:
					_spel.zet_neer(Knalplein.plek(Vector2(13.0, -12.0)), PI)
			if _tijd >= DOEK:
				donker = 0.0
				fase = Fase.NIETS
			return
	if stoet.is_empty():
		return
	var weg := _waarom_stop()
	if weg != "":
		stop()
		if weg != "-":
			_spel.melding.emit(weg, true)
		return
	_teller += 1
	if fase == Fase.LOOPT:
		_tik_loop(dt)
	elif fase == Fase.FEEST:
		_tik_feest(dt)
	rol = move_toward(rol, 1.0 if pech == "kaas" else 0.0, dt / 4.0)
	_zet_stoet(dt)
	if op_wagen:
		_zet_speler()
		if fase == Fase.LOOPT:
			_kijk_gooien(dt)
	else:
		_duw_weg()
	_tik_snoep(dt)
	_tik_publiek(dt)


func _waarom_stop() -> String:
	if _spel.binnen.kamer or _spel.klimaat.land != 0 or _spel.missies.actief or _spel.zit_vast():
		return "-"
	if op_wagen and (_spel.speler.pos.distance_to(_laatst) > 3.0 or not _spel.te_voet or _spel.trein or _spel.bus or _spel.meerit):
		op_wagen = false                         # iets anders zette de speler neer
	if _spel.politie.sterren() > 0:
		return "Sirenes! De optocht rent alle kanten op. Kom terug zonder sterren"
	if not op_wagen and absf(_verschil(zoek(_spel.speler_pos()), voor - 40.0)) > 0.0 and _spel.speler_pos().distance_to(op(voor - 40.0)) > 170.0:
		return "De optocht gaat zonder jou verder"
	return ""


func _tik_loop(dt: float) -> void:
	v = move_toward(v, TEMPO if pech == "" else 0.0, dt * 2.5)
	voor += v * dt
	gelopen += v * dt
	var n := PECH_OP.size() - _lijst.size()
	if pech != "":
		_pech_tijd += dt
		if _pech_tijd > PECH_MAX:
			_spel.melding.emit("Burgemeester Bitterbal: \"Dan doe ik het zelf wel. In mijn nette pak!\"", true)
			pech = ""
	elif n < PECH_OP.size() and gelopen > PECH_OP[n]:
		pech = _lijst.pop_front()
		pech_keer = 0
		_pech_tijd = 0.0
		_spel.geluid.emit("tetter" if pech == "fanfare" else "boing" if pech == "kaas" else "kameel" if pech == "kameel" else "toet", _spel.speler_pos(), 0.8)
		_spel.melding.emit("PECH! " + PECH[pech][0], true)
	if gelopen >= lengte():
		fase = Fase.FEEST
		_tijd = 0.0
		_knal = 0
		pech = ""
		_finish()


func _werk_aan_pech() -> void:
	pech_keer += 1
	var sp := _spel.speler
	sp.hoek = (pechplek() - sp.pos).angle() if sp.pos.distance_to(pechplek()) > 0.3 else sp.hoek
	_spel.geluid.emit("krak" if pech == "mummie" else "piep" if pech == "fanfare" else "stap", sp.pos, 0.6)
	if pech_keer < PECH[pech][2]:
		return
	if pech == "monster":
		flits = 1.0
	_spel.geluid.emit({"oma": "zoef", "mummie": "zoef", "fanfare": "plof", "kaas": "boing", "kameel": "kameel", "monster": "klik"}[pech], sp.pos, 0.9)
	_spel.geluid.emit("juich", sp.pos, 0.5)
	_spel.melding.emit("%s   (+%d blij)" % [PECH[pech][3], PECH_BLIJ], true)
	pech = ""
	opgelost += 1
	blij += PECH_BLIJ


## De kade is gehaald: uitslag en geld, daarna vuurwerk.
func _finish() -> void:
	keer += 1
	var beter := blij > record
	record = maxi(record, blij)
	var n := 0
	while n < PRIJZEN.size() and blij >= PRIJZEN[n][1]:
		n += 1
	_spel.geluid.emit("fanfare", _spel.speler_pos(), 0.8)
	_spel.geluid.emit("juich", _spel.speler_pos(), 0.9)
	if n == 0:
		_spel.missies.uitslag.emit("DE OPTOCHT IS AF!", "%d blije mensen. Gooi de volgende keer meer snoep!" % blij, true)
		return
	_spel.missies.uitslag.emit(PRIJZEN[n - 1][0].to_upper() + "!", "%d blije mensen%s" % [blij, "   Nieuw record!" if beter and keer > 1 else ""], true)
	_spel.verdien(PRIJZEN[n - 1][2] if n > prijs else PRIJZEN[n - 1][2] / 4, "van burgemeester Bitterbal")
	if n == PRIJZEN.size() and prijs < n:
		_spel.meubels.dozen.append("taart100")
		_spel.melding.emit("Je krijgt de GOUDEN TAART! Hij zit in een doos: zet hem in je huis")
	prijs = maxi(prijs, n)


func _tik_feest(dt: float) -> void:
	_tijd += dt
	v = move_toward(v, 0.0, dt * 2.5)
	voor += v * dt
	var o := _spel.oudjaar
	if _tijd > 5.5 and _knal == 0:                 # als de grote letters weg zijn
		_knal = 1
		o._schiet(op(voor + 38.0), hoog(voor + 38.0), 20.0, Oudjaar.Soort.HONDERD, Oudjaar.KLEUREN[3], 14.0)
	elif _knal > 0 and _tijd > 6.0 + _knal * 0.5 and _tijd < FEEST - 2.5:
		_knal += 1
		var s := voor + 10.0 + (_knal % 4) * 7.0
		o._schiet(op(s, [-1.0, 1.0][_knal % 2] * (5.0 + _knal % 3 * 4.0)), hoog(s), 16.0 + (_knal % 3) * 6.0, [Oudjaar.Soort.HART, Oudjaar.Soort.BOL, Oudjaar.Soort.LACH, Oudjaar.Soort.RING, Oudjaar.Soort.WILG][_knal % 5], Oudjaar.KLEUREN[_knal % 6], 11.0)
	if _tijd > FEEST:
		fase = Fase.UIT
		_tijd = 0.0


# ---------------------------------------------------------------- iedereen op zijn plek

func _zet_stoet(dt: float) -> void:
	var sta := {}
	for deel: String in WAGENS:
		sta[deel] = wagen(deel)
	for l in stoet:
		var p := l.pop
		var oud := p.pos
		if sta.has(l.deel):
			p.pos = sta[l.deel][0] + l.af.rotated(sta[l.deel][1])
			p.hoek = sta[l.deel][1]
			p.hoogte = sta[l.deel][2] + VLOER
			p.snelheid = 0.0
			p.juicht = fase == Fase.FEEST or fposmod(_teller / 60.0 + l.af.x * 1.7, 5.0) < 2.0
		else:
			var s := waar(l.deel) + l.af.x
			p.pos = op(s, l.af.y + (kaas_kant() if l.deel == "kaas" else 0.0))
			p.hoek = richting(s)
			var g := hoog(s)
			p.snelheid = minf(oud.distance_to(p.pos) / dt, 7.0) if dt > 0.0 else 0.0
			p.stap += p.snelheid * dt
			if p.in_lucht:
				p.vz -= 9.8 * dt
				p.hoogte += p.vz * dt
				if p.hoogte <= g:
					p.in_lucht = false
			if not p.in_lucht:
				p.hoogte = g
				if fase == Fase.FEEST and _rng.randf() < dt * 0.9:
					p.in_lucht = true
					p.vz = 3.2
		if p is Voetganger:
			p.roep_tijd -= dt
			if p.roep_tijd <= 0.0:
				p.roep = ""
	for i in dieren.size():
		var d := dieren[i]
		if not _spel.dieren.lijst.has(d):            # Dieren is opnieuw begonnen
			_spel.dieren.lijst.append(d)
		var s := waar("kameel") + (0.0 if i == 0 else -3.0 - i * 1.0)
		d.pos = op(s, 0.0 if i == 0 else (i % 2) * 1.4 - 0.7)
		d.hoek = richting(s)
		d.kantel = move_toward(d.kantel, 0.5 if i == 0 and pech == "kameel" else 0.0, dt * 1.2)
		d.hoogte = hoog(s)
		d.grond = d.hoogte
		d.snelheid = v
		d.stap += v * dt
		d.staat = Dieren.Staat.LOOP


func _zet_speler() -> void:
	var sp := _spel.speler
	var w := wagen("taart")
	_spel.te_voet = true
	sp.pos = _op_podium()
	sp.hoogte = w[2] + PODIUM.y
	sp.hoek = w[1]
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false
	sp.zwemt = false
	sp.rolt = false
	sp.klimt = null
	sp.juicht = fase == Fase.FEEST
	sp.gooit = maxf(0.0, sp.gooit - 1.0 / 20.0)
	_laatst = sp.pos


## Je kunt niet door een wagen of de kaas heen lopen, en met een auto rijd je niet door de stoet.
func _duw_weg() -> void:
	_spel.speler.juicht = false
	var auto := not _spel.te_voet
	if auto and _spel.auto.vliegt and _spel.auto.in_lucht:
		return
	var p := _spel.speler_pos()
	var extra := 1.3 if auto else Poppetje.STRAAL
	var duw := Vector2.ZERO
	for deel: String in WAGENS:
		var w := wagen(deel)
		var q: Vector2 = (p - w[0]).rotated(-w[1])
		var half: Vector2 = WAGENS[deel] + Vector2.ONE * extra
		if absf(q.x) < half.x and absf(q.y) < half.y:
			if half.y - absf(q.y) < half.x - absf(q.x):
				duw = Vector2(0.0, (half.y - absf(q.y)) * (1.0 if q.y >= 0.0 else -1.0)).rotated(w[1])
			else:
				duw = Vector2((half.x - absf(q.x)) * (1.0 if q.x >= 0.0 else -1.0), 0.0).rotated(w[1])
	var k := p - op(waar("kaas"), kaas_kant())
	if k.length() < 1.3 + extra:
		duw = k.normalized() * (1.3 + extra - k.length())
	if auto and duw == Vector2.ZERO:
		for l in stoet:
			var d := p - l.pop.pos
			if d.length() < 2.3 and not WAGENS.has(l.deel):
				duw = (d.normalized() if d.length() > 0.1 else Vector2.RIGHT) * (2.3 - d.length())
	if duw == Vector2.ZERO:
		return
	if auto:
		if absf(_spel.auto.snelheid) > 2.0:
			_spel.geluid.emit("toeter", p, 0.6)
			_spel.melding.emit("Burgemeester Bitterbal: \"HO! Hier loopt een mummie!\"")
		_spel.auto.pos += duw
		_spel.auto.snelheid *= 0.3
		_spel.wagenpark.verplaatst(_spel.auto)
	else:
		_spel.speler.pos += duw


# ---------------------------------------------------------------- snoep

func _kijk_gooien(dt: float) -> void:
	_rust -= dt
	if _rust > 0.0 or not _spel.mag_sturen():
		return
	var kant := 0.0
	if _spel.van_boven:                          # in 2D: de kant die je op het scherm aanwijst
		var wijs := Vector2.ZERO
		for q: Array in [["links", Vector2.LEFT], ["rechts", Vector2.RIGHT], ["loop_vooruit", Vector2.UP], ["loop_achteruit", Vector2.DOWN]]:
			if Input.is_action_just_pressed(q[0]):
				wijs = q[1]
		if wijs != Vector2.ZERO:
			var d := wijs.dot(-Vector2.from_angle(_spel.speler.hoek).orthogonal())
			kant = signf(d) if absf(d) > 0.3 else beste_kant()
	elif Input.is_action_just_pressed("links"):
		kant = -1.0
	elif Input.is_action_just_pressed("rechts"):
		kant = 1.0
	if kant != 0.0:
		gooi(kant)


## Aan deze kant staat de dichtstbijzijnde met een ballon.
func beste_kant() -> float:
	var hier := waar("taart") + PODIUM.x
	var beste := 1.0
	var ver := INF
	for q in publiek:
		var d := absf(_verschil(q.s, hier))
		if q.wil and q.wie and d < ver:
			ver = d
			beste = q.kant
	return beste


func gooi(kant: float) -> void:
	_rust = GOOI_RUST
	var w := wagen("taart")
	var s := waar("taart") + PODIUM.x
	var half := _half[posmod(roundi(s), lijn.size())]
	var q := Snoepje.new()
	var naar := op(s, kant * ((half if half > 0.0 else 4.0) + 1.3))
	var van := _op_podium()
	q.s = s
	q.kant = kant
	q.van = Vector3(van.x, w[2] + PODIUM.y + 1.5, van.y)
	q.naar = Vector3(naar.x, _spel.terrein.hoogte(naar) + 1.1, naar.y)
	q.kleur = Oudjaar.KLEUREN[_rng.randi() % 6]
	snoep.append(q)
	_spel.speler.gooit = 1.0
	_spel.geluid.emit("zoef", _spel.speler.pos, 0.3)


func _tik_snoep(dt: float) -> void:
	for i in range(snoep.size() - 1, -1, -1):
		var q := snoep[i]
		q.t += dt / VLUCHT
		if q.t < 1.0:
			continue
		snoep.remove_at(i)
		var raak: Plek = null
		for p in publiek:                        # wie een ballon heeft, vangt het liefst
			var d := absf(_verschil(p.s, q.s))
			if p.wie and p.kant == q.kant and d < RAAK and (raak == null or p.wil and not raak.wil or p.wil == raak.wil and d < absf(_verschil(raak.s, q.s))):
				raak = p
		if raak == null:
			continue
		if raak.wil:
			raak.wil = false
			blij += 1
			raak.wie.zeg(BLIJ.pick_random())
			raak.wie.in_lucht = true
			raak.wie.vz = 3.8
			_spel.geluid.emit("plof", raak.p, 0.5)
		else:
			raak.wie.zeg(AU.pick_random())


# ---------------------------------------------------------------- publiek

func _tik_publiek(dt: float) -> void:
	var vg := _spel.voetgangers
	if _teller % 15 == 0:
		_ik = waar("taart") if op_wagen else zoek(_spel.speler_pos())
		var ver := minf(44.0, vg.afstand - 8.0)
		for q in publiek:
			var d := _verschil(q.s, _ik)
			if q.wie == null:
				if d > -20.0 and d < ver and _spel.terrein.is_klaar(q.p):
					_zet_publiek(q)
			elif d < -32.0 or d > ver + 12.0:
				q.wie.weg_ermee = true
				q.wie = null
			elif not vg.mensen.has(q.wie):
				q.wie = null
			elif q.wie.staat == Voetganger.Staat.LOOPT:      # even geschrokken, nu weer terug
				if q.wie.pos.distance_to(q.p) < 3.0:
					q.wie.staat = Voetganger.Staat.WACHT
					q.wie.hoek = q.hoek
				else:
					q.wie = null
	for q in publiek:
		if q.wie and q.wie.staat == Voetganger.Staat.WACHT and not q.wie.in_lucht:
			if _rng.randf() < dt * (1.0 if fase == Fase.FEEST else 0.5 if q.wil else 0.08):
				q.wie.in_lucht = true
				q.wie.vz = 2.6
	_praat -= dt
	if _praat > 0.0 or publiek.is_empty():
		return
	_praat = 0.9
	for k in 12:
		var q: Plek = publiek.pick_random()
		if q.wie and q.wie.roep == "" and q.wie.pos.distance_to(_spel.speler_pos()) < 22.0:
			q.wie.zeg((Oudjaar.HOERA if fase == Fase.FEEST else WIL if q.wil and _rng.randf() < 0.6 else ROEP).pick_random())
			return


func _zet_publiek(q: Plek) -> void:
	var w := Voetganger.new(_rng)
	w.pos = q.p
	w.hoogte = q.h
	w.grond = q.h
	w.hoek = q.hoek
	w.heeft_paraplu = false
	w.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(w, _weg[int(q.s)])
	_spel.voetgangers.mensen.push_front(w)
	q.wie = w


## Burgemeester Bitterbal wacht op het Knalplein.
func _tik_baas(dt: float) -> void:
	if fase != Fase.NIETS:
		return
	var p := Knalplein.plek(STAAT)
	var ver := _spel.speler_pos().distance_to(p)
	var vg := _spel.voetgangers
	if baas == null:
		if ver < minf(Oudjaar.ZIET, vg.afstand) and _spel.terrein.is_klaar(p):
			baas = Voetganger.new(_rng)
			baas.pos = p
			baas.hoogte = _spel.terrein.hoogte(p)
			baas.grond = baas.hoogte
			baas.hoek = PI
			baas.maat = 1.0
			baas.shirt = Color(0.1, 0.1, 0.13)
			baas.broek_nr = 1
			baas.haar_nr = 4
			baas.heeft_paraplu = false
			baas.staat = Voetganger.Staat.WACHT
			vg.op_weg_bij(baas, _spel.verkeer.banen.dichtstbij(p, Vector2.ZERO).weg)
			vg.mensen.push_front(baas)
		return
	if ver > Oudjaar.ZIET + 60.0 or not vg.mensen.has(baas) or baas.pos.distance_to(p) > 8.0:
		baas.weg_ermee = true
		baas = null
		return
	if baas.staat == Voetganger.Staat.LOOPT:
		baas.staat = Voetganger.Staat.WACHT
	_praat -= dt
	if _praat <= 0.0:
		_praat = 6.0
		if ver < 12.0 and baas.staat == Voetganger.Staat.WACHT:
			baas.zeg(BAAS.pick_random())


# ---------------------------------------------------------------- in beeld

func tekst() -> String:
	if fase == Fase.FEEST:
		return "HONDERD! %d blije mensen" % blij
	if pech != "":
		if _bij_pech():
			return "PECH! %s" % PECH[pech][0]
		return ("PECH! Spring eraf (E) en ren naar de !   %d m" if op_wagen else "PECH! Ren naar de !   %d m") % roundi(_spel.speler_pos().distance_to(pechplek()))
	return "Optocht: %d blije mensen   nog %d m" % [blij, maxi(0, roundi(lengte() - gelopen))]


## Extra balk voor Balken: hoe ver tot de volgende prijs.
func balk() -> Array:
	if fase != Fase.LOOPT:
		return []
	for i in PRIJZEN.size():
		if blij < PRIJZEN[i][1]:
			var van: int = 0 if i == 0 else PRIJZEN[i - 1][1]
			return [float(blij - van) / (PRIJZEN[i][1] - van), [Color(0.85, 0.5, 0.25), Color(0.8, 0.83, 0.9), Color(1.0, 0.8, 0.2)][i], "Feest"]
	return [1.0, Color(1.0, 0.45, 0.75), "Feest"]


## Bewaren tijdens de optocht: straks sta je op het Knalplein.
func veilig() -> Vector3:
	var p := Knalplein.plek(Vector2(13.0, -12.0))
	return Vector3(p.x, p.y, _spel.terrein.hoogte(p))
