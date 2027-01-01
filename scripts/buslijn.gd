class_name Buslijn
extends RefCounted
## Lijn 1: een vaste ronde door de stad met haltes. Ver weg bestaat een bus alleen als "afstand langs
## de route"; komt hij in de buurt van de speler, dan wordt hij een echte auto in het Verkeer.

const BUSSEN := 3
const PAPIER_SNELHEID := 5.0        ## gemiddelde snelheid (m/s) als niemand kijkt, met stoppen erbij
const STOP_TIJD := 5.0
const PRIJS := 3
const TE_DICHTBIJ := 50.0
const HAAST := 22.0                ## sta jij te wachten, dan komt de volgende bus op papier zo snel (m/s)
const NAMEN := ["Platzakplein", "Kromme Bocht", "Bibbersteeg", "Hoogbouwhausen Oost", "Vergeten Paraplu",
	"Dropjeslaan", "Eindeloze Straat", "Frikandelplein", "Natte Sokken", "Links-Rechtsweg", "Oma's Hoek", "Halte Halte"]
const KLEUR := Color(0.1, 0.55, 0.75)

class Halte:
	var naam: String
	var pad: Rijbanen.Pad
	var nr: int                     ## plek in de route
	var s: float                    ## meters op het pad: hier staat het midden van de bus
	var pos: Vector2                ## midden van het bushokje
	var hoek: float
	var leeg := 0.0                 ## hoe lang er niemand meer staat

class Bus:
	var afstand := 0.0              ## langs de route, als hij niet echt rijdt
	var chauffeur: Verkeer.Bestuurder

var route: Array[Rijbanen.Pad] = []
var haltes: Array[Halte] = []
var bussen: Array[Bus] = []
var _begin := PackedFloat32Array()  ## afstand langs de route waar elk pad begint
var _lengte := 0.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 55
	_maak_route()
	_maak_haltes()
	for i in BUSSEN:
		var b := Bus.new()
		b.afstand = _lengte * i / BUSSEN
		bussen.append(b)


# ---------------------------------------------------------------- route

func _maak_route() -> void:
	# Zes punten in een kring door de stad; daartussen de kortste weg, zonder te keren.
	var banen := _spel.verkeer.banen
	var via: Array[int] = []
	for i in 6:
		var doel := Terrein.STAD_MIDDEN + Vector2.from_angle(i * TAU / 6.0) * (170.0 if i % 2 == 0 else 95.0)
		var beste := -1
		for k in _spel.wegen.kruispunten.size():
			if (banen.uit.get(k, []) as Array).size() >= 3 and (beste < 0 or
					_spel.wegen.kruispunten[k].pos.distance_to(doel) < _spel.wegen.kruispunten[beste].pos.distance_to(doel)):
				beste = k
		if not via.has(beste):
			via.append(beste)
	var laatste: Rijbanen.Pad = banen.uit[via[0]][0]
	var eerste := laatste
	route = [laatste]
	for i in range(1, via.size() + 1):
		if i == via.size():
			for p in banen.zoek(laatste, -1, eerste):       # terug naar het allereerste pad: rondje rond
				route.append(p)
			route.pop_back()
		else:
			for p in banen.zoek(laatste, via[i], null):
				route.append(p)
			laatste = route[-1]
	for p in route:
		_begin.append(_lengte)
		_lengte += p.lengte + 18.0


func _maak_haltes() -> void:
	var vorige := -200.0
	var gehad := {}
	for i in route.size():
		var p := route[i]
		var s := p.lengte * 0.5
		if p.lengte < 40.0 or _begin[i] + s - vorige < 110.0 or gehad.has(p) or haltes.size() >= NAMEN.size():
			continue
		var voor := (p.op(s + 1.0) - p.op(s - 1.0)).normalized()
		var h := Halte.new()
		h.pad = p
		h.nr = i
		h.s = s
		h.hoek = voor.angle()
		h.pos = p.op(s) - voor.orthogonal() * (_spel.wegen.wegen[p.weg].breedte * 0.25 + 1.5)
		if not _spel.gebouwen.vrij(h.pos, 1.8):
			continue
		h.naam = NAMEN[haltes.size()]
		haltes.append(h)
		gehad[p] = true
		vorige = _begin[i] + s
		# Verboden te parkeren bij de halte.
		for a in _spel.wagenpark.rond(p.op(s), 12.0):
			_spel.wagenpark.verwijder(a)


# ---------------------------------------------------------------- rijden

func tik(dt: float) -> void:
	var p := _spel.speler_pos()
	var hier := halte_bij(p) if _spel.te_voet and not _spel.reist() else null
	var gauw := _eerste_bus(hier) if hier else null
	for b in bussen:
		if b.chauffeur:
			if not _spel.verkeer.bestuurders.has(b.chauffeur):
				# Gestolen, gestrand of ver weg: op papier rijdt lijn 1 gewoon door.
				b.afstand = _begin[b.chauffeur.route_nr % route.size()]
				b.chauffeur = null
			continue
		if _spel.busdienst.bezig() or _spel.optocht.bezig():
			continue                                   # jij rijdt lijn 1 nu zelf
		b.afstand = fposmod(b.afstand + (HAAST if b == gauw else PAPIER_SNELHEID) * dt, _lengte)
		if hier and _nog(b, hier) > _lengte:            # er was net geen plek op de weg: nog eens proberen
			b.afstand = fposmod(b.afstand - 60.0, _lengte)
		var i := _begin.bsearch(b.afstand + 0.001) - 1
		var s := b.afstand - _begin[i]
		if s < 8.0 or s > route[i].lengte - 14.0:
			continue
		var plek := route[i].op(s)
		var d := plek.distance_to(p)
		if d < _spel.auto_afstand * 0.95 and d > 35.0 and _spel.terrein.is_klaar(plek) and _spel.wagenpark.rond(plek, 13.0).all(
				func(a): return _spel.verkeer.van(a) == null and Spel._van_auto_af(a, plek).length() > 1.4):
			b.chauffeur = _spel.verkeer.maak(route[i], s, Auto.new(Auto.Soort.BUS, KLEUR), self, i)
	for h in haltes:
		_wachtenden(h, dt, p)


## Staan er mensen bij de halte? Zo niet, dan komen er na een tijdje nieuwe.
func _wachtenden(h: Halte, dt: float, p: Vector2) -> void:
	if h.pos.distance_squared_to(p) > 8100.0 or not _spel.terrein.is_klaar(h.pos):
		h.leeg = 99.0
		return
	if h.leeg < 0.0:
		return
	h.leeg += dt
	if h.leeg < 12.0:
		return
	h.leeg = -1.0
	for i in _rng.randi_range(1, 4):
		var v := Voetganger.new(_rng)
		var langs := Vector2.from_angle(h.hoek)
		v.pos = h.pos + langs * (i * 0.9 - 1.4) - langs.orthogonal() * _rng.randf_range(-0.3, 0.3)
		v.hoogte = _spel.terrein.hoogte(v.pos)
		v.grond = v.hoogte
		v.hoek = h.hoek - PI * 0.5              # met het gezicht naar de weg
		v.staat = Voetganger.Staat.WACHT
		v.halte = h
		_spel.voetgangers.op_weg_bij(v, h.pad.weg)
		_spel.voetgangers.mensen.push_front(v)


# ---------------------------------------------------------------- meerijden

## De halte waar p bij staat, of null.
func halte_bij(p: Vector2) -> Halte:
	for h in haltes:
		if h.pos.distance_squared_to(p) < 36.0:
			return h
	return null


## Hoe ver is deze bus langs de route?
func _plek_van(b: Bus) -> float:
	if b.chauffeur == null:
		return b.afstand
	var c := b.chauffeur
	var straten := c.paden.filter(func(q): return not q.is_kruising).size()
	var i := posmod(c.route_nr - straten + 1, route.size())
	return _begin[i] + (c.s if not c.paden[0].is_kruising else c.s - 18.0)


## Zoveel meter moet hij nog tot halte h.
func _nog(b: Bus, h: Halte) -> float:
	var beste := INF
	for i in route.size():                       # de route kan twee keer door dezelfde straat gaan
		if route[i] == h.pad:
			beste = minf(beste, fposmod(_begin[i] + h.s - _plek_van(b) + 1.0, _lengte))
	# Op papier al bijna bij de halte: te laat om nog uit het niets te verschijnen.
	return beste + _lengte if b.chauffeur == null and beste < TE_DICHTBIJ else beste


func _eerste_bus(h: Halte) -> Bus:
	var beste := bussen[0]
	for b in bussen:
		if _nog(b, h) < _nog(beste, h):
			beste = b
	return beste


## Ongeveer hoe lang duurt het nog tot er een bus bij halte h is (s)?
func wachttijd(h: Halte) -> float:
	var b := _eerste_bus(h)
	var m := _nog(b, h)
	var dichtbij := minf(m, _spel.auto_afstand)
	return dichtbij / 4.2 + (m - dichtbij) / HAAST


## Waar stopt deze chauffeur hierna?
func volgende_halte(c: Verkeer.Bestuurder) -> Halte:
	var straten := c.paden.filter(func(q): return not q.is_kruising).size()
	var i := posmod(c.route_nr - straten + 1, route.size())
	for stap in route.size() + 1:
		for h in haltes:
			if h.pad == route[(i + stap) % route.size()] and h != c.gestopt and (stap > 0 or c.s < h.s + 0.8):
				return h
	return haltes[0]


## Staat er een bus met open deuren waar p bij is? Dan kun je instappen.
func instap(p: Vector2) -> Verkeer.Bestuurder:
	for b in bussen:
		var c := b.chauffeur
		if c and staat_stil(c) and Spel._van_auto_af(c.auto, p).length() < 3.0 and _spel.verkeer.bestuurders.has(c):
			return c
	return null


## De deuren zijn open bij een halte.
func staat_stil(c: Verkeer.Bestuurder) -> bool:
	return c.gestopt != null and c.schrik > 0.0 and absf(c.auto.snelheid) < 0.3 and absf(c.s - c.gestopt.s) < 3.0 and c.paden[0] == c.gestopt.pad


## De volgende halte op dit pad waar de bus nog moet stoppen, of null.
func halte_op(b: Verkeer.Bestuurder) -> Halte:
	for h in haltes:
		if h.pad == b.paden[0] and h != b.gestopt and b.s < h.s + 0.8:
			return h
	return null


## De bus staat stil bij de halte: iedereen erin, en één of twee mensen eruit.
func stopt(b: Verkeer.Bestuurder, h: Halte) -> void:
	b.gestopt = h
	b.schrik = STOP_TIJD + (3.0 if _spel.bus == b or h.pos.distance_to(_spel.speler_pos()) < 12.0 else 0.0)      # even geduld met jou
	if _spel.bus == b:
		_spel.geluid.emit("dingdong", b.auto.pos, 0.6)
	h.leeg = 0.0
	var a := b.auto
	var deur := a.pos + a.vooruit() * (a.lengte * 0.5 - 1.2) + a.rechts() * (a.breedte * 0.5 + 0.4)
	for v in _spel.voetgangers.mensen:
		if v.halte == h and v.staat == Voetganger.Staat.WACHT:
			v.staat = Voetganger.Staat.INSTAP
			v.vlucht = deur
			v.tijd = STOP_TIJD - 0.5
	for i in _rng.randi_range(1, 2):
		var v := Voetganger.new(_rng)
		v.pos = a.pos + a.rechts() * (a.breedte * 0.5 + 0.6 + i * 0.3) - a.vooruit() * (0.5 + i)
		v.hoogte = a.hoogte
		v.grond = a.hoogte
		v.hoek = a.hoek + PI * 0.5
		_spel.voetgangers.op_weg_bij(v, h.pad.weg)
		_spel.voetgangers.mensen.push_front(v)
