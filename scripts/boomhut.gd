class_name Boomhut
extends RefCounted
## Je eigen boomhut in het bos van Verstopwoud (Spel.boomhut), die je zelf bouwt. Opa Spijker staat bij de boom: zoek planken
## in het bos en timmer het volgende deel (`gebouwd` = hoeveel delen er af zijn). Daarna: touwladder, hangmat, glijbaan, verrekijker.
## Plekken staan in meters vanaf MIDDEN (niet gedraaid, de weg ligt aan +y); hoogtes vanaf VLOER. Tekenen: boomhut_3d.gd / boomhut_2d.gd.

enum Doet {NIETS, TIMMER, GLIJ, KIJK, SLAAP}

const MIDDEN := Vector2(844.0, 1336.0)
const VLOER := 8.1
const TERREIN := Rect2(-9.5, -8.5, 19.0, 17.0)
const LETTER := Color(0.1, 0.42, 0.12)
const HOOG := 4.6                           ## de vloer van de hut
const NEST := 7.9                           ## en die van de uitkijkpost
const STAM := Vector3(1.9, -1.9, 0.7)       ## x, y, straal
const DEK := Rect2(-3.4, -3.0, 6.8, 6.4)
const HUT := Rect2(-3.2, -2.8, 3.9, 3.9)
const DEUR := -0.6                          ## x van de deuropening in de voorkant (0,9 breed)
const LADDER := Vector2(2.4, 3.46)
const NEST_DEK := Rect2(0.5, -3.3, 2.9, 2.5)
const NEST_LADDER := Vector2(2.9, -0.74)
const KIJKER := Vector2(1.5, -2.9)
const HANGMAT := Vector2(-2.3, -0.9)
const WERKBANK := Vector2(-3.6, 5.6)
const OPA := Vector2(-5.6, 5.4)
const GLIJ_IN := Vector2(2.9, 1.2)
const BLADEREN := Vector2(-7.0, -5.6)       ## hier eindigt de glijbaan
## De glijbaan: x, hoogte, y.
const GLIJBAAN: Array[Vector3] = [Vector3(3.3, 4.62, 1.2), Vector3(4.6, 4.45, 1.2), Vector3(6.6, 3.85, 0.5), Vector3(7.7, 3.2, -1.6), Vector3(7.0, 2.6, -3.9),
	Vector3(4.6, 2.05, -5.3), Vector3(1.6, 1.5, -5.6), Vector3(-1.4, 0.95, -5.6), Vector3(-4.0, 0.55, -5.6), Vector3(-5.8, 0.45, -5.6)]
const DELEN := [
	{"naam": "de vloer met de touwladder", "planken": 4, "spijkers": 4, "klaar": "De touwladder hangt! Loop ertegenaan om te klimmen"},
	{"naam": "de hut met een dak", "planken": 5, "spijkers": 5, "klaar": "Je hebt een dak boven je hoofd! Er hangt ook een hangmat in"},
	{"naam": "de glijbaan", "planken": 5, "spijkers": 5, "klaar": "Een glijbaan uit een boom! Hij eindigt in een berg bladeren"},
	{"naam": "de uitkijkpost", "planken": 4, "spijkers": 6, "klaar": "De uitkijkpost is af! Klim nog hoger en kijk door de verrekijker"}]
const ZONE := 0.3                           ## zo breed is het groene stuk bij het timmeren (-1..1)
const PRAAT := ["Opa Spijker: \"Vroeger woonde ik ook in een boom. Tot de eekhoorn de huur verhoogde.\"", "Opa Spijker: \"Meten is weten. Maar gokken gaat sneller.\"",
	"Opa Spijker: \"Ik heb tien vingers. Meestal.\"", "Opa Spijker: \"Hout is net koek. Alleen niet eten.\""]
const AU := ["AU! Dat was je duim", "TOK! Mis. De boom kijkt je boos aan", "AU! Weer je duim. Hij wordt al lekker plat", "De spijker vliegt weg. Ergens roept een mol: au!"]
const PLOF := ["PLOF! Overal bladeren. Ook in je broek", "PLOF! Een egel zegt: kun je niet kloppen?", "PLOF! Er zit een eikel in je neus", "PLOF! Nog een keer?"]
## Wat je door de verrekijker kunt vinden.
const ZIEN := [["de kermis", Kermis.MIDDEN], ["de Hete Hoed", Eilanden.HOED], ["Palmpje", Eilanden.PALMPJE], ["de dierentuin", Dierentuin.MIDDEN], ["Mount Puf", Terrein.BERG_MIDDEN],
	["de stad", Terrein.STAD_MIDDEN], ["het circuit", Circuit.MIDDEN], ["de haven", Haven.SCHIP]]

var gebouwd := 0                            ## bewaard
var zoekt := false                          ## er liggen planken in het bos, bewaard
var in_hand := 0                            ## zoveel planken draag je, bewaard
var planken: Array[Vector3] = []            ## x, y, hoogte: wat er nog ligt
var ritten := 0                             ## zo vaak gegleden, bewaard
var doet := Doet.NIETS
var naald := 0.0                            ## de hamer zwaait van -1 naar 1
var spijkers := 0
var duim := 0.0                             ## > 0: even niet, je duim doet zeer
var s := 0.0
var v := 0.0
var plof := 0                               ## telt op bij elke landing in de bladeren
var kantel := 0.0                           ## omhoog of omlaag kijken door de verrekijker
var donker := 0.0
var baas: Baas
var _per_deel: Array = [[], [], [], []]     ## de botsblokken van elk deel
var _tijd := 0.0
var _geslapen := false
var _hallo := false
var _laatst := Vector2.INF
var _spel: Spel
var _rng := RandomNumberGenerator.new()
static var _kromme: Curve3D


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	baas = Baas.new(spel, plek(OPA), Color(0.7, 0.3, 0.15), PRAAT, [plek(OPA) + Vector2(0, 5.0), 0.0])
	_bouw(spel.gebouwen)
	_zet_blokken()


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	return TERREIN.grow(marge).has_point(p - MIDDEN)


static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 700.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, 8.0, Vliegveld.buiten(TERREIN, p - MIDDEN)))


static func kromme() -> Curve3D:
	if _kromme == null:
		_kromme = Curve3D.new()
		for i in GLIJBAAN.size():
			var d := (GLIJBAAN[mini(i + 1, GLIJBAAN.size() - 1)] - GLIJBAAN[maxi(i - 1, 0)]) / 6.0
			_kromme.add_point(GLIJBAAN[i], -d, d)
	return _kromme


## Plek en stand op de glijbaan, in eigen meters (x = vooruit).
static func goot(m: float) -> Transform3D:
	var k := kromme()
	var lang := k.get_baked_length()
	var a := k.sample_baked(clampf(m - 0.1, 0.0, lang - 0.2), true)
	var b := k.sample_baked(clampf(m + 0.1, 0.2, lang), true)
	var x := (b - a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Transform3D(Basis(x, z.cross(x), z), k.sample_baked(clampf(m, 0.0, lang), true))


# ---------------------------------------------------------------- de blokken om tegenaan te lopen

func _bouw(g: Gebouwen) -> void:
	var st := g._laag(plek(Vector2(STAM.x, STAM.y)), 0.0, Vector2(STAM.z, STAM.z) * 2.0, true, VLOER - 1.0, VLOER + NEST - 0.3)
	g._in_rooster(st)
	g._in_rooster(g._laag(plek(WERKBANK), 0.0, Vector2(1.8, 0.8), false, VLOER - 0.5, VLOER + 0.9))
	var d := DEK
	var e := d.end
	_blok(g, 0, d, HOOG - 0.25, HOOG)
	_klim(g, 0, LADDER, 0.0, HOOG)
	for r: Rect2 in hekken():
		_blok(g, 0, r, HOOG, HOOG + 0.95)
	_dicht_gat = g._laag(plek(Vector2(e.x - 0.05, GLIJ_IN.y)), 0.0, Vector2(0.1, 1.2), false, VLOER + HOOG, VLOER + HOOG + 0.95)      # zolang er geen glijbaan is
	g._in_rooster(_dicht_gat)
	for r: Rect2 in muren():
		_blok(g, 1, r, HOOG, HOOG + 1.6)           # lager dan je ziet: dan kan de camera erin kijken
	for p: Vector3 in [Vector3(6.6, 3.85, 0.5), Vector3(7.0, 2.6, -3.9), Vector3(1.6, 1.5, -5.6)]:      # palen onder de glijbaan
		_blok(g, 2, Rect2(p.x - 0.1, p.z - 0.1, 0.2, 0.2), -0.5, p.y - 0.3)
	_blok(g, 2, Rect2(-5.6, -6.1, 5.6, 1.0), -0.5, 0.5)
	_blok(g, 3, NEST_DEK, NEST - 0.2, NEST)
	_klim(g, 3, NEST_LADDER, HOOG, NEST)
	for r: Rect2 in nest_hekken():
		_blok(g, 3, r, NEST, NEST + 0.95)

var _dicht_gat: Gebouwen.Laag


func _blok(g: Gebouwen, deel: int, r: Rect2, onder: float, boven: float) -> void:
	var l := g._laag(plek(r.get_center()), 0.0, r.size, false, VLOER + onder, VLOER + boven)
	g._in_rooster(l)
	_per_deel[deel].append(l)


func _klim(g: Gebouwen, deel: int, p: Vector2, onder: float, boven: float) -> void:
	var l := g._laag(plek(p), 0.0, Vector2(0.9, 0.12), false, VLOER + onder, VLOER + boven)
	l.klim = true
	g._in_rooster(l)
	_per_deel[deel].append(l)


## Het hek rond de vloer, met een gat bij de ladder en bij de glijbaan.
static func hekken() -> Array[Rect2]:
	var a := DEK.position
	var b := DEK.end
	return [Rect2(a.x, a.y, DEK.size.x, 0.1), Rect2(a.x, a.y, 0.1, DEK.size.y), Rect2(a.x, b.y - 0.1, LADDER.x - 0.5 - a.x, 0.1), Rect2(LADDER.x + 0.5, b.y - 0.1, b.x - LADDER.x - 0.5, 0.1),
		Rect2(b.x - 0.1, a.y, 0.1, GLIJ_IN.y - 0.6 - a.y), Rect2(b.x - 0.1, GLIJ_IN.y + 0.6, 0.1, b.y - GLIJ_IN.y - 0.6)]


static func nest_hekken() -> Array[Rect2]:
	var a := NEST_DEK.position
	var b := NEST_DEK.end
	return [Rect2(a.x, a.y, NEST_DEK.size.x, 0.1), Rect2(a.x, a.y, 0.1, NEST_DEK.size.y), Rect2(b.x - 0.1, a.y, 0.1, NEST_DEK.size.y), Rect2(a.x, b.y - 0.1, NEST_LADDER.x - 0.45 - a.x, 0.1)]


static func muren() -> Array[Rect2]:
	var a := HUT.position
	var b := HUT.end
	return [Rect2(a.x, a.y, HUT.size.x, 0.12), Rect2(a.x, a.y, 0.12, HUT.size.y), Rect2(b.x - 0.12, a.y, 0.12, HUT.size.y), Rect2(a.x, b.y - 0.12, DEUR - 0.5 - a.x, 0.12), Rect2(DEUR + 0.5, b.y - 0.12, b.x - DEUR - 0.5, 0.12)]


func _zet_blokken() -> void:
	for i in _per_deel.size():
		for l: Gebouwen.Laag in _per_deel[i]:
			l.weg = i >= gebouwd
	_dicht_gat.weg = gebouwd < 1 or gebouwd > 2


# ---------------------------------------------------------------- opslag

func bewaar() -> Dictionary:
	return {"gebouwd": gebouwd, "zoekt": zoekt, "in_hand": in_hand, "ritten": ritten}


func begin(d: Dictionary) -> void:
	_los()
	gebouwd = clampi(int(d.get("gebouwd", 0)), 0, DELEN.size())
	ritten = maxi(0, int(d.get("ritten", 0)))
	zoekt = bool(d.get("zoekt", false)) and gebouwd < DELEN.size()
	in_hand = clampi(int(d.get("in_hand", 0)), 0, DELEN[gebouwd].planken) if zoekt else 0
	planken.clear()
	_zet_blokken()
	if zoekt:
		_leg_planken(DELEN[gebouwd].planken - in_hand)


## Opslaan op de glijbaan: dan begin je beneden.
func veilig() -> Vector3:
	var p := plek(Vector2(0.0, 6.5))
	return Vector3(p.x, p.y, VLOER)


# ---------------------------------------------------------------- spelen

func vast() -> bool:
	return doet == Doet.TIMMER or doet == Doet.KIJK or doet == Doet.SLAAP


func glijdt() -> bool:
	return doet == Doet.GLIJ


func _vrij() -> bool:
	return _spel.te_voet and not _spel.reist() and _spel.binnen.kamer == null and _spel.missies.actief == null and not _spel.speler.in_lucht \
			and not _spel.speler.rolt and _spel.speler.klimt == null


## Staat de speler bij p, op deze verdieping?
func _bij(p: Vector2, r: float, h: float) -> bool:
	return _spel.speler.pos.distance_to(plek(p)) < r and absf(_spel.speler.hoogte - VLOER - h) < 1.0


func _plank_bij() -> int:
	for i in planken.size():
		if _spel.speler.pos.distance_to(Vector2(planken[i].x, planken[i].y)) < 1.9 and absf(_spel.speler.hoogte - planken[i].z) < 1.5:
			return i
	return -1


func kompleet() -> bool:
	return zoekt and in_hand >= DELEN[gebouwd].planken


func in_de_hut() -> bool:
	return gebouwd > 1 and _spel.te_voet and HUT.has_point(_spel.speler.pos - MIDDEN) and absf(_spel.speler.hoogte - VLOER - HOOG) < 1.6


func hint() -> String:
	match doet:
		Doet.TIMMER: return "Au, au, au..." if duim > 0.0 else "E = TIMMEREN als de balk groen is!   (%d van %d)" % [spijkers, DELEN[gebouwd].spijkers]
		Doet.GLIJ: return "WIEEEEE!"
		Doet.SLAAP: return ""
		Doet.KIJK:
			var q := wat_zie_ik()
			return "Die kant op: %s   E = stoppen" % q if q != "" else "Links en rechts = draaien   E = stoppen"
	if _spel.speler_pos().distance_squared_to(MIDDEN) > 5000.0 or not _vrij():
		return ""
	if _plank_bij() >= 0:
		return "E = plank oprapen"
	if kompleet() and _bij(WERKBANK, 2.3, 0.0):
		return "E = %s timmeren" % DELEN[gebouwd].naam
	if gebouwd > 2 and _bij(GLIJ_IN, 0.9, HOOG):
		return "E = glijden!"
	if gebouwd > 1 and _bij(HANGMAT, 1.3, HOOG):
		return "E = slapen in je hangmat (tot %s)" % ("de avond" if _overdag() else "de ochtend")
	if gebouwd > 3 and _bij(KIJKER, 1.3, NEST):
		return "E = door de verrekijker kijken"
	if baas.naast():
		return "E = praten met Opa Spijker"
	return ""


func doe() -> bool:
	match doet:
		Doet.TIMMER:
			_sla()
			return true
		Doet.GLIJ, Doet.SLAAP:
			return true
		Doet.KIJK:
			_los()
			return true
	if _spel.speler_pos().distance_squared_to(MIDDEN) > 5000.0 or not _vrij():
		return false
	var i := _plank_bij()
	if i >= 0:
		planken.remove_at(i)
		in_hand += 1
		_spel.geluid.emit("krak", _spel.speler.pos, 0.5)
		_spel.melding.emit("Alle %d planken! Breng ze naar de werkbank bij de boom" % in_hand if kompleet() else "Plank %d van de %d" % [in_hand, DELEN[gebouwd].planken], true)
	elif kompleet() and _bij(WERKBANK, 2.3, 0.0):
		_ga(Doet.TIMMER)
		spijkers = 0
		duim = 0.0
		_spel.speler.hoek = (plek(WERKBANK) - _spel.speler.pos).angle()
	elif gebouwd > 2 and _bij(GLIJ_IN, 0.9, HOOG):
		_begin_glij()
	elif gebouwd > 1 and _bij(HANGMAT, 1.3, HOOG):
		if _spel.politie.sterren() > 0:
			_spel.melding.emit("Met de politie onder je boom slaap je niet zo lekker", true)
		else:
			_ga(Doet.SLAAP)
			_geslapen = false
			_spel.speler.pos = plek(HANGMAT)
			_spel.speler.hoek = PI * 0.5
			_spel.speler.slaapt = true
			_laatst = _spel.speler.pos
	elif gebouwd > 3 and _bij(KIJKER, 1.3, NEST):
		_ga(Doet.KIJK)
		kantel = 0.0
		_spel.kijk = 0.0
	elif baas.naast():
		_praat()
	else:
		return false
	return true


func _begin_glij() -> void:
	_ga(Doet.GLIJ)
	s = 0.2
	v = 1.5
	_zet_in_goot()


func _ga(d: Doet) -> void:
	doet = d
	_tijd = 0.0
	_spel.speler.snelheid = 0.0
	_laatst = _spel.speler.pos


## Overal mee stoppen.
func _los() -> void:
	var sp := _spel.speler
	if doet == Doet.GLIJ:
		sp.in_stoel = false
		sp.zit = false
		sp.juicht = false
	elif doet == Doet.SLAAP:
		sp.slaapt = false
	doet = Doet.NIETS
	donker = 0.0


func _praat() -> void:
	if gebouwd >= DELEN.size():
		_spel.melding.emit(["Opa Spijker: \"De mooiste boomhut van het land! En ik heb er al twee gezien.\"", "Opa Spijker: \"Ga jij maar spelen. Ik hou de boom vast.\""][_rng.randi() % 2], true)
		return
	var deel: Dictionary = DELEN[gebouwd]
	if zoekt:
		_spel.melding.emit("Opa Spijker: \"%s\"" % ("Hup, naar de werkbank! Niet op je duim slaan!" if kompleet() else "Nog %d planken, maatje! Kijk op je kaartje linksonder." % planken.size()), true)
		return
	if gebouwd == 0:
		_spel.melding.emit("Opa Spijker: \"Zie je deze boom? Die wil een hut. Dat zei hij net.\"", true)
	zoekt = true
	in_hand = 0
	_leg_planken(deel.planken)
	_spel.melding.emit("Opa Spijker: \"We gaan %s maken! Zoek %d planken in het bos.\"" % [deel.naam, deel.planken], gebouwd > 0)


## Planken op plekken in het bos waar je bij kunt.
func _leg_planken(aantal: int) -> void:
	planken.clear()
	for i in 800:
		if planken.size() >= aantal:
			return
		var p := MIDDEN + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(17.0, 48.0)
		if _spel.wegen.afstand_tot_weg(p) < 4.0 or planken.any(func(q): return Vector2(q.x, q.y).distance_to(p) < 12.0) or not _spel.gebouwen.vrij(p, 1.5):
			continue
		var h := _spel.terrein.bereken(p.x, p.y)
		if h < 1.0 or _spel.natuur.botsing(p, 1.2, h) != Vector2.ZERO:
			continue
		planken.append(Vector3(p.x, p.y, h))


func _sla() -> void:
	if duim > 0.0:
		return
	_spel.speler.gooit = 1.0
	if absf(naald) > ZONE:
		duim = 0.9
		_spel.geluid.emit("oef", _spel.speler.pos, 0.6)
		_spel.melding.emit(AU[_rng.randi() % AU.size()], true)
		return
	spijkers += 1
	_spel.geluid.emit("klap", _spel.speler.pos, 0.5)
	if spijkers < DELEN[gebouwd].spijkers:
		return
	_los()
	var deel: Dictionary = DELEN[gebouwd]
	zoekt = false
	in_hand = 0
	gebouwd += 1
	_zet_blokken()
	_spel.geluid.emit("fanfare", _spel.speler.pos, 0.6)
	_spel.missies.uitslag.emit("JE BOOMHUT IS AF!" if gebouwd == DELEN.size() else "GELUKT!", deel.klaar, true)
	_spel.melding.emit("Opa Spijker hangt er nog lampjes en een vlag aan. \"Van mij, voor jou!\"" if gebouwd == DELEN.size() else "Opa Spijker: \"Netjes! Praat met mij voor het volgende stuk.\"")


## Bij een touwladder van de rand gestapt: rustig omlaag klimmen in plaats van vallen (vanuit Spel, zoals de paal van de kazerne).
func ladder_af(sp: Poppetje, dt: float) -> bool:
	if sp.vz > 0.5 or sp.pos.distance_squared_to(MIDDEN) > 60.0:
		return false
	var q := sp.pos - MIDDEN
	var h := sp.hoogte - VLOER
	for l: Array in [[LADDER, 0.0, HOOG, 0], [NEST_LADDER, HOOG, NEST, 3]]:
		var p: Vector2 = l[0]
		if gebouwd > int(l[3]) and h > float(l[1]) and h < float(l[2]) + 0.3 and absf(q.x - p.x) < 0.75 and q.y > p.y - 0.3 and q.y < p.y + 1.0:
			sp.pos = sp.pos.lerp(plek(p + Vector2(0, 0.45)), minf(1.0, dt * 8.0))
			sp.snelheid = 0.0
			sp.vz = -2.6
			sp.stap += dt * 2.5
			return true
	return false


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	baas.tik(dt, false)
	if baas.v and baas.v.naam != "Opa Spijker":
		baas.v.naam = "Opa Spijker"
	if doet == Doet.NIETS:
		var q := _spel.speler.pos - MIDDEN
		if gebouwd > 2 and q.x > 3.35 and q.x < 4.2 and absf(q.y - GLIJ_IN.y) < 0.7 and absf(_spel.speler.hoogte - VLOER - HOOG) < 0.6 and _spel.te_voet and not _spel.reist() and _spel.missies.actief == null:
			_spel.speler.in_lucht = false             # over de rand gestapt: daar ga je
			_begin_glij()
		if not _hallo and gebouwd == 0 and not zoekt and _spel.te_voet and baas.v and _spel.speler.pos.distance_to(baas.sta) < 12.0:
			_hallo = true
			baas.v.zeg("Hé jij daar! Kun jij timmeren?")
		return
	_tijd += dt
	var sp := _spel.speler
	if not _spel.te_voet or _spel.missies.actief or sp.pos != _laatst or sp.in_lucht:      # iets anders heeft de speler neergezet
		_los()
		return
	match doet:
		Doet.TIMMER: _tik_timmer(dt)
		Doet.GLIJ: _tik_glij(dt)
		Doet.KIJK: _tik_kijk(dt)
		Doet.SLAAP: _tik_slaap()


func _tik_timmer(dt: float) -> void:
	_spel.speler.gooit = maxf(0.0, _spel.speler.gooit - dt * 3.5)
	if duim > 0.0:
		duim -= dt
		return
	naald = sin(_tijd * (2.6 + 0.35 * spijkers + 0.25 * gebouwd))
	if _spel.mag_sturen() and Input.get_axis("loop_achteruit", "loop_vooruit") < -0.5:      # achteruit = weglopen
		_los()


func _tik_glij(dt: float) -> void:
	var t := goot(s)
	v = clampf(v + (-9.8 * t.basis.x.y - 0.09 * v * v - 0.5) * dt, 2.2, 9.0)
	s += v * dt
	_spel.speler.juicht = s > 2.0
	if s < kromme().get_baked_length() - 0.1:
		_zet_in_goot()
		return
	_los()
	ritten += 1
	plof += 1
	var sp := _spel.speler
	sp.pos = plek(BLADEREN)
	sp.hoogte = VLOER
	sp.hoek = PI
	sp.snelheid = 1.0
	_spel.geluid.emit("plof", sp.pos, 0.8)
	_spel.melding.emit(PLOF[_rng.randi() % PLOF.size()], true)


func _zet_in_goot() -> void:
	var sp := _spel.speler
	var t := goot(s)
	sp.pos = plek(Vector2(t.origin.x, t.origin.z))
	sp.hoogte = VLOER + t.origin.y
	sp.hoek = atan2(t.basis.x.z, t.basis.x.x)
	sp.vz = 0.0
	sp.zit = true
	sp.in_stoel = true
	sp.stoel = Transform3D(Basis.IDENTITY, Vector3(MIDDEN.x, VLOER + 0.3, MIDDEN.y)) * t
	_laatst = sp.pos


func _tik_kijk(dt: float) -> void:
	var sp := _spel.speler
	if not _spel.mag_sturen():
		return
	sp.hoek = wrapf(sp.hoek + _spel.kijk + Input.get_axis("links", "rechts") * 0.7 * dt, -PI, PI)
	_spel.kijk = 0.0
	kantel = clampf(kantel + Input.get_axis("loop_achteruit", "loop_vooruit") * 0.35 * dt, -0.35, 0.35)


## Waar wijst de verrekijker naar? "" = niets bijzonders.
func wat_zie_ik() -> String:
	var beste := 0.07
	var uit := ""
	for q: Array in ZIEN:
		var d: float = absf(angle_difference(_spel.speler.hoek, ((q[1] as Vector2) - MIDDEN).angle()))
		if d < beste:
			beste = d
			uit = "%s (%d meter)" % [q[0], roundi((q[1] as Vector2).distance_to(MIDDEN) / 10.0) * 10]
	return uit


func _overdag() -> bool:
	return _spel.klimaat.uur > 7.0 and _spel.klimaat.uur < 20.5


func _tik_slaap() -> void:
	const LANG := 4.0
	donker = clampf(minf(_tijd * 0.9, (LANG - _tijd) * 1.2), 0.0, 1.0)
	if _tijd > LANG * 0.5 and not _geslapen:
		_geslapen = true
		var k := _spel.klimaat
		if _overdag():
			k.uur = 21.0
		else:
			if k.uur > 12.0:
				k.dag += 1
			k.uur = 7.5
		_spel.gezond.leven = Gezondheid.MAX
	if _tijd < LANG:
		return
	_los()
	_spel.melding.emit(["Lekker geslapen! Er zit een eekhoorn op je buik", "Je droomde dat je een eikel was", "De hangmat zit nu in je gezicht gedrukt. Mooi ruitjespatroon!"][_rng.randi() % 3], true)


# ---------------------------------------------------------------- in beeld

func tekst() -> String:
	if doet == Doet.TIMMER:
		return "Timmeren: %s" % DELEN[gebouwd].naam
	if zoekt and _spel.speler_pos().distance_to(MIDDEN) < 90.0:
		return "Breng de planken naar de werkbank bij de boom" if kompleet() else "Planken: %d van de %d" % [in_hand, DELEN[gebouwd].planken]
	return ""


func balk() -> Array:
	if doet != Doet.TIMMER:
		return []
	return [(naald + 1.0) * 0.5, Color(0.25, 0.85, 0.3) if absf(naald) < ZONE and duim <= 0.0 else Color(0.95, 0.55, 0.15), "Hamer"]
