class_name Erven
extends RefCounted
## De erven van de boerderijen: bij elke boerderij met genoeg ruimte een schuur met silo en hooibalen,
## een wei met een houten hek en een akker. Gebouwen maakt dit helemaal achteraan, met eigen toeval.
## Wie er rondloopt staat in Boeren.

const SCHUUR := Vector2(13, 9)
const WEI := Vector2(26, 20)
const AKKER := Vector2(20, 12)
const HEK := 1.15                    ## zo hoog is het hek om de wei (m)
const OPENING := 8.0
const BAAN_HOEK := -3.75
const MAX_ERVEN := 16
const NAMEN := ["De Volle Emmer", "Modderlust", "Het Scheve Dak", "Koe & Co", "De Late Haan", "Boerenkoolzicht", "De Stille Mestvork", "Klompenlust",
	"De Dikke Uier", "Hooi Hooi", "Het Verdwaalde Schaap", "De Gouden Gier", "Tractorrust", "De Laatste Wortel", "Nooit Vakantie", "Bietenberg"]
enum Gewas {MAIS, KOOL, ZONNEBLOEM}

## Een rechthoek op het land die mee kan draaien.
class Vlak:
	var pos: Vector2
	var maat: Vector2
	var hoek: float

	func plek(p: Vector2) -> Vector2:                  # van eigen meters naar de wereld
		return pos + p.rotated(hoek)

	func heeft(p: Vector2, marge := 0.0) -> bool:
		var q := (p - pos).rotated(-hoek)
		return absf(q.x) < maat.x * 0.5 + marge and absf(q.y) < maat.y * 0.5 + marge

class Erf:
	var naam: String
	var huis: Gebouwen.Gebouw
	var schuur: Vlak
	var wei: Vlak
	var akker: Vlak
	var gewas: int
	var hek: Array = []             ## [van, naar] in wereldmeters, stukken van hoogstens 4 m
	var midden: Vector2
	var straal: float
	var trekker: Vector2            ## hier staat de tractor geparkeerd, met de neus langs de akker
	var punten: Array[Vector2] = [] ## hier is altijd wel wat te doen

var lijst: Array[Erf] = []
var _g: Gebouwen
var _t: Terrein
var _w: Wegen
var _rng := RandomNumberGenerator.new()


func _init(gebouwen: Gebouwen, terrein: Terrein, wegen: Wegen) -> void:
	_g = gebouwen
	_t = terrein
	_w = wegen
	_rng.seed = 35
	var huizen := gebouwen.gebouwen.filter(func(g): return g.soort == Gebouwen.Soort.BOERDERIJ and VerreLanden.van(g.pos) == VerreLanden.Land.THUIS)
	for huis: Gebouwen.Gebouw in huizen:
		if lijst.size() < MAX_ERVEN:
			_probeer(huis)


func _probeer(huis: Gebouwen.Gebouw) -> void:
	var bezet: Array[Vlak] = []
	for wat: Array in [[SCHUUR, 1.8], [WEI, 4.5], [AKKER, 3.5]]:
		var v := _zoek(huis, wat[0], wat[1], bezet)
		if v == null:
			return
		bezet.append(v)
	var e := Erf.new()
	e.naam = NAMEN[lijst.size() % NAMEN.size()]
	e.huis = huis
	e.schuur = bezet[0]
	e.wei = bezet[1]
	e.akker = bezet[2]
	e.gewas = lijst.size() % Gewas.size()
	e.midden = (huis.pos + e.schuur.pos + e.wei.pos + e.akker.pos) * 0.25
	for v in bezet:
		e.straal = maxf(e.straal, v.pos.distance_to(e.midden) + v.maat.length() * 0.5)
	lijst.append(e)
	_bouw_schuur(e)
	_bouw_hek(e)
	e.punten = [e.schuur.plek(Vector2(SCHUUR.x * 0.5 + 1.6, 0)), e.wei.plek(Vector2(-6, 3)), e.wei.plek(Vector2(6, -3)), e.wei.plek(Vector2(0, WEI.y * 0.5 + 1.5)),
		e.akker.plek(Vector2(-AKKER.x * 0.5, 0)), e.akker.plek(Vector2(0, 2.4)), e.akker.plek(Vector2(AKKER.x * 0.5, -3))]
	e.trekker = _trekker_plek(e)
	if huis.deur:
		e.punten.append(huis.deur.pos + huis.deur.naar * 2.0)


## De dichtstbijzijnde vrije plek bij het huis waar de grond vlak genoeg is.
func _zoek(huis: Gebouwen.Gebouw, maat: Vector2, scheef: float, bezet: Array[Vlak]) -> Vlak:
	var v := Vlak.new()
	v.maat = maat
	v.hoek = huis.hoek
	for ring in 9:
		for i in 20:
			v.pos = huis.pos + Vector2.from_angle(huis.hoek + i * TAU / 20.0) * (10.0 + ring * 5.0)
			if _past(v, scheef, bezet, huis):
				return v
	return null


func _past(v: Vlak, scheef: float, bezet: Array[Vlak], huis: Gebouwen.Gebouw) -> bool:
	var plekken: Array[Vector2] = []
	var nx := ceili(v.maat.x / 3.0)
	var ny := ceili(v.maat.y / 3.0)
	for i in nx + 1:
		for j in ny + 1:
			var p := v.plek(Vector2((float(i) / nx - 0.5) * v.maat.x, (float(j) / ny - 0.5) * v.maat.y))
			if not _g.vrij(p, 1.6) or _w.afstand_tot_weg(p) < 3.0 or Vliegveld.VLAK.has_point(p) or Gevangenis.TERREIN.grow(6.0).has_point(p) or Terrein.in_stad(p, 4.0):
				return false
			if huis.deur and p.distance_to(huis.deur.pos) < 4.0:
				return false
			for b in bezet:
				if b.heeft(p, 2.5):
					return false
			for e in lijst:
				if e.midden.distance_to(p) < e.straal + 3.0:
					return false
			plekken.append(p)
	for b in bezet:                                    # een klein vlak kan ook tussen de meetpunten van een groot liggen
		if v.heeft(b.pos, 2.5):
			return false
	var laag := INF
	var hoog := -INF
	for p in plekken:
		var h := _t.bereken(p.x, p.y)
		laag = minf(laag, h)
		hoog = maxf(hoog, h)
		if laag < 1.0 or hoog - laag > scheef:
			return false
	return true


func _bouw_schuur(e: Erf) -> void:
	var v := e.schuur
	var g := _g._vast(v.pos, Gebouwen.Ramen.GEEN, Color(0.62, 0.17, 0.13), Color(0.36, 0.3, 0.28))
	g.soort = Gebouwen.Soort.SCHUUR
	g.vorm = Gebouwen.Vorm.HUIS
	g.hoek = v.hoek
	g.nok = 3.4
	var laag := INF
	var hoog := -INF
	for x: float in [-0.5, 0.5]:
		for y: float in [-0.5, 0.5]:
			var p := v.plek(v.maat * Vector2(x, y))
			laag = minf(laag, _t.bereken(p.x, p.y))
			hoog = maxf(hoog, _t.bereken(p.x, p.y))
	g.basis = laag - 0.5
	g.lagen.append(_g._laag(v.pos, v.hoek, v.maat, false, g.basis, hoog + 3.8 + g.nok))
	_g._zet_erbij(g)
	# Silo en hooibalen: samen nog een "gebouw".
	var silo: Gebouwen.Gebouw
	for kant: float in [1.0, -1.0]:
		var p := v.plek(Vector2(-2.5, kant * (v.maat.y * 0.5 + 2.6)))
		if silo == null and _g.vrij(p, 1.9) and _w.afstand_tot_weg(p) > 2.5 and not e.wei.heeft(p, 2.2) and not e.akker.heeft(p, 2.2):
			var h := _t.bereken(p.x, p.y)
			silo = _g._vast(p, Gebouwen.Ramen.GEEN, Color(0.74, 0.77, 0.8), Color(0.5, 0.54, 0.58))
			silo.soort = Gebouwen.Soort.SCHUUR
			silo.basis = h - 0.8
			silo.lagen.append(_g._laag(p, 0.0, Vector2(3.6, 3.6), true, h - 0.8, h + 8.5))
			silo.lagen.append(_g._laag(p, 0.0, Vector2(2.4, 2.4), true, h + 8.5, h + 9.3))
			for q: Vector2 in [Vector2(2.6, 0.2), Vector2(4.4, 0.0), Vector2(3.5, 1.5 * kant)]:
				var b := p + q.rotated(v.hoek)
				if _g.vrij(b, 0.9) and not e.wei.heeft(b, 1.2) and not e.akker.heeft(b, 1.2):
					var hb := _t.bereken(b.x, b.y)
					var baal := _g._laag(b, 0.0, Vector2(1.5, 1.5), true, hb - 0.4, hb + 1.25)
					baal.kleur = Color(0.86, 0.72, 0.32)
					silo.lagen.append(baal)
			_g._zet_erbij(silo)


## Naast de akker, en als daar geen ruimte is op de hoek van de akker zelf.
func _trekker_plek(e: Erf) -> Vector2:
	var h := AKKER * 0.5
	for q: Vector2 in [Vector2(-5, -h.y - 2.4), Vector2(-5, h.y + 2.4), Vector2(4, -h.y - 2.4), Vector2(4, h.y + 2.4), Vector2(-h.x - 3.2, 0), Vector2(h.x + 3.2, 0)]:
		var p := e.akker.plek(q)
		if e.wei.heeft(p, 2.4) or e.schuur.heeft(p, 2.6) or absf(_t.bereken(p.x, p.y) - _t.bereken(e.akker.pos.x, e.akker.pos.y)) > 2.5:
			continue
		if [Vector2.ZERO, Vector2(1.6, 0), Vector2(-1.6, 0)].all(func(d):
				var r := e.akker.plek(q + d)
				return _g.vrij(r, 1.4) and _w.afstand_tot_weg(r) > 2.5 and _g.botsing(r, 1.3, _t.bereken(r.x, r.y)) == Vector2.ZERO):
			return p
	return e.akker.plek(Vector2(-6.5, BAAN_HOEK))


## Een houten hek langs de helling, met een opening aan de kant van het huis.
func _bouw_hek(e: Erf) -> void:
	var h := e.wei.maat * 0.5
	var hoeken: Array[Vector2] = [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]
	var open := 0
	for i in 4:
		var m := (hoeken[i] + hoeken[(i + 1) % 4]) * 0.5
		var beste := (hoeken[open] + hoeken[(open + 1) % 4]) * 0.5
		if e.wei.plek(m).distance_to(e.huis.pos) < e.wei.plek(beste).distance_to(e.huis.pos):
			open = i
	for i in 4:
		var a := hoeken[i]
		var b := hoeken[(i + 1) % 4]
		var stukken := [[a, b]]
		if i == open:
			var d := (b - a).normalized() * OPENING * 0.5
			stukken = [[a, (a + b) * 0.5 - d], [(a + b) * 0.5 + d, b]]
		for s: Array in stukken:
			var n := ceili(s[0].distance_to(s[1]) / 4.0)
			for k in n:
				var p := e.wei.plek(s[0].lerp(s[1], float(k) / n))
				var q := e.wei.plek(s[0].lerp(s[1], float(k + 1) / n))
				var grond := (_t.bereken(p.x, p.y) + _t.bereken(q.x, q.y)) * 0.5
				_g.hekken.maak(p, q, grond, grond + HEK, 9.0)
				e.hek.append([p, q])


## Hier groeien geen bomen (Natuur) en lopen de koeien.
func op_erf(p: Vector2) -> bool:
	for e in lijst:
		if e.midden.distance_squared_to(p) < e.straal * e.straal and (e.wei.heeft(p, 1.5) or e.akker.heeft(p, 1.5) or e.trekker.distance_squared_to(p) < 12.0 or e.schuur.heeft(p, 4.0)):
			return true
	return false
