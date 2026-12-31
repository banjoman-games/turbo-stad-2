class_name Achtbaan
extends RefCounted
## Achtbaan De Maagomkeerder: vanaf de kustweg de Mount Puf op, van de rotswand af, over de kop boven zee en terug.
## Dit is de vorm (Gebouwen.achtbaan). Het rijden en de foto: Achtbaanrit (Spel.achtrit). Tekenen: achtbaan_3d/2d.gd.
## Het station staat in "eigen" meters (MIDDEN = (0, 0), de weg aan -y, niet gedraaid). De baan zelf staat in wereldmeters:
## `s` = meters langs de baan, `stand(s)` = plek en stand (x = vooruit, y = omhoog, z = naar rechts).

const MIDDEN := Vector2(1186.0, 497.0)
const VLOER := 11.0
const TERREIN := Rect2(-26.0, -13.0, 52.0, 26.0)
const PAD := Rect2(-9.0, -27.0, 8.0, 14.5)           ## van de weg naar het station
const PERRON := Rect2(-12.0, -2.4, 22.0, 4.0)
const PERRON_HOOG := 1.2
const HELLING := Rect2(-8.0, -7.4, 4.0, 5.0)         ## het schuine stuk naar het perron
const IN := Vector2(3.0, 0.4)                        ## hier stap je in
const FOTOHOK := Rect2(11.0, -11.0, 7.0, 3.0)
const FOTO_IN := Vector2(14.5, -6.4)
const LOES := Vector2(-1.5, -0.6)                    ## Looping Loes, bij de rode knop

const WAGENS := 4
const WAGEN := 3.0                                   ## zo lang is een wagen met koppeling
const STOP := 22.0                                   ## hier staat de voorste wagen stil in het station
const LIFT_V := 8.5                                  ## m/s, aan de ketting
const REM_V := 7.0
const WRIJF := 0.0024
const STAP := 0.5

const LUS := Vector3(1186.0, 6.5, 336.0)             ## onderkant van de looping (x, hoogte, y)
const LUS_R := 11.0
const LUS_OPZIJ := 6.0
## De baan, als (x, hoogte, y) in de wereld. De looping wordt er bij LUS tussen gezet.
const VOOR := [Vector3(1202, 12.2, 500), Vector3(1190, 12.2, 500), Vector3(1178, 12.2, 500), Vector3(1167, 16, 498), Vector3(1152, 32, 489), Vector3(1136, 52, 463), Vector3(1118, 72, 433), Vector3(1100, 93, 403),
	Vector3(1082, 108, 373), Vector3(1068, 113, 348), Vector3(1062, 109, 331), Vector3(1064, 84, 316), Vector3(1069, 48, 302), Vector3(1076, 18, 287), Vector3(1086, 6.5, 268), Vector3(1104, 10, 250),
	Vector3(1130, 22, 243), Vector3(1156, 27, 254), Vector3(1174, 20, 274), Vector3(1184, 9, 298), Vector3(1186, 6.5, 320)]
const NA := [Vector3(1193, 6.5, 352), Vector3(1197, 14, 374), Vector3(1203, 18, 394), Vector3(1209, 12, 414), Vector3(1214, 10.5, 434), Vector3(1218, 14.5, 456), Vector3(1217, 14.5, 476), Vector3(1212, 13, 491)]
const TOP := 9                                       ## VOOR[TOP] = het hoogste punt: daar laat de ketting los

const ROOD := Color(0.85, 0.13, 0.15)
const GEEL := Color(1.0, 0.8, 0.15)
const PAARS := Color(0.42, 0.18, 0.62)
const WIT := Color(0.94, 0.94, 0.92)
const HOUT := Color(0.62, 0.44, 0.27)
const TEGELS := Color(0.66, 0.62, 0.58)
const LETTER := Color(0.42, 0.18, 0.62)              ## de U op de kaart (net een looping op zijn kop)

static var lengte := 0.0
static var top_s := 0.0                              ## hier begint de grote val
static var foto_s := 0.0                             ## hier flitst de camera
static var lus_s := Vector2.ZERO                     ## van s tot s ga je over de kop
static var snel := PackedFloat32Array()              ## snelheid op elk stukje van STAP meter
static var klok := PackedFloat32Array()              ## en na hoeveel seconden je daar bent (vanaf STOP)
static var _plek := PackedVector3Array()
static var _op := PackedVector3Array()
static var _voor := PackedVector3Array()
static var _vakjes := {}                             ## Vector2i (vakje van 4 m) -> laagste hoogte van de baan daar

var palen: Array = []                                ## [plek, onder, boven] voor de weergaven


func _init(g: Gebouwen, terrein: Terrein, wegen: Wegen) -> void:
	maak_baan()
	_zet(g, PERRON, -0.8, PERRON_HOOG)
	var h := g._laag(plek(HELLING.get_center()), PI, HELLING.size, false, VLOER - 0.3, VLOER)
	h.schuin = PERRON_HOOG
	h.vloer = true
	g._in_rooster(h)
	for m in muren():
		_zet(g, m[0], m[1], m[2])
	# Palen onder de baan, behalve midden op een weg, in de looping en waar de baan zelf onderdoor gaat.
	var s := 32.0
	while s < lengte - 6.0:
		var t := stand(s)
		var p := Vector2(t.origin.x, t.origin.z)
		if t.basis.y.y > 0.45 and wegen.afstand_tot_weg(p) > 1.0 and not _baan_onder(s):
			var grond := terrein.bereken(p.x, p.y)
			if t.origin.y - grond > 1.5:
				palen.append([p, grond - 0.8, t.origin.y - 0.5])
				g._in_rooster(g._laag(p, 0.0, Vector2(0.6, 0.6), false, grond - 0.8, t.origin.y - 0.6))
		s += 9.0
	# Waar de baan laag over het land gaat, loop je er niet doorheen.
	s = 0.0
	while s < lengte:
		var t := stand(s)
		var p := Vector2(t.origin.x, t.origin.z)
		if t.origin.y < 20.0 and t.origin.y - terrein.bereken(p.x, p.y) < 2.6:
			g._in_rooster(g._laag(p, atan2(t.basis.x.z, t.basis.x.x), Vector2(2.0, 1.4), false, t.origin.y - 1.4, t.origin.y + 0.5))
		s += 1.8


func _zet(g: Gebouwen, r: Rect2, onder: float, boven: float) -> void:
	g._in_rooster(g._laag(plek(r.get_center()), 0.0, r.size, false, VLOER + onder, VLOER + boven))


## Waar je bij het station tegenaan botst: [Rect2, onder, boven].
static func muren() -> Array:
	var uit := [[FOTOHOK, 0.0, 3.2], [Rect2(PERRON.position.x, PERRON.end.y - 0.12, PERRON.size.x, 0.12), PERRON_HOOG, PERRON_HOOG + 1.0],
		[Rect2(PERRON.position, Vector2(HELLING.position.x - PERRON.position.x, 0.12)), PERRON_HOOG, PERRON_HOOG + 1.0],
		[Rect2(HELLING.end.x, PERRON.position.y, PERRON.end.x - HELLING.end.x, 0.12), PERRON_HOOG, PERRON_HOOG + 1.0],
		[Rect2(PERRON.position, Vector2(0.12, PERRON.size.y)), PERRON_HOOG, PERRON_HOOG + 1.0], [Rect2(PERRON.end.x - 0.12, PERRON.position.y, 0.12, PERRON.size.y), PERRON_HOOG, PERRON_HOOG + 1.0]]
	for p in dakpalen():
		uit.append([Rect2(p - Vector2(0.2, 0.2), Vector2(0.4, 0.4)), 0.0, 5.0])
	for x: float in [PAD.position.x - 0.4, PAD.end.x + 0.4]:
		uit.append([Rect2(x - 0.4, -12.8, 0.8, 0.8), 0.0, 6.0])
	return uit


static func dakpalen() -> Array[Vector2]:
	var uit: Array[Vector2] = []
	for x: float in [-11.5, -1.0, 9.5]:
		uit.append(Vector2(x, PERRON.position.y + 0.4))
		uit.append(Vector2(x, 5.4))
	return uit


# ---------------------------------------------------------------- het terrein

static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p


static func eigen(p: Vector2) -> Vector2:
	return p - MIDDEN


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or PAD.grow(marge).has_point(q)


## Gaat de baan hier laag over de grond (hoogte h)? Daar groeien geen bomen.
static func bij_baan(p: Vector2, h: float) -> bool:
	return _vakjes.get(Vector2i((p / 4.0).floor()), INF) < h + 15.0


static func vlak(p: Vector2, h: float) -> float:
	var ver := Vliegveld.buiten(TERREIN, eigen(p))
	return h if ver > 9.0 else lerpf(VLOER, h, smoothstep(0.0, 9.0, ver))


static func vlakken() -> Array:
	var uit := [[TERREIN.grow(-0.5), TEGELS, 0], [Rect2(FOTO_IN - Vector2(1.6, 0.9), Vector2(3.2, 1.8)), GEEL, 1]]
	for i in 5:
		uit.append([Rect2(-7.0, -12.0 + i, 2.0, 0.5), GEEL, 1])
	return uit


# ---------------------------------------------------------------- de baan

static func maak_baan() -> void:
	if lengte > 0.0:
		return
	var p: Array = VOOR.duplicate()
	for i in 13:                                     # over de kop, en een stukje opzij zodat hij er langs kan
		var a := i * TAU / 12.0
		p.append(LUS + Vector3(LUS_OPZIJ * i / 12.0, LUS_R * (1.0 - cos(a)), LUS_R * sin(a)))
	p.append_array(NA)
	var c := Curve3D.new()
	c.bake_interval = 0.4
	var n := p.size()
	for i in n + 1:                                  # het eind is weer het begin
		var hier: Vector3 = p[i % n]
		var naar: Vector3 = (p[(i + 1) % n] - p[(i + n - 1) % n]).normalized()
		c.add_point(hier, -naar * hier.distance_to(p[(i + n - 1) % n]) / 3.0, naar * hier.distance_to(p[(i + 1) % n]) / 3.0)
	lengte = c.get_baked_length()
	top_s = c.get_closest_offset(VOOR[TOP])
	foto_s = c.get_closest_offset(VOOR[TOP + 2])
	lus_s = Vector2(c.get_closest_offset(VOOR[-1]) + 8.0, c.get_closest_offset(NA[0]) - 8.0)
	var m := floori(lengte / STAP)
	for i in m:
		_plek.append(c.sample_baked(i * lengte / m, true))
	for i in m:
		_voor.append((_plek[(i + 1) % m] - _plek[(i + m - 1) % m]).normalized())
	_bereken_snelheid(m)
	_bereken_kanteling(m)
	for i in m:
		var k := Vector2i(floori(_plek[i].x / 4.0), floori(_plek[i].z / 4.0))
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var q := k + Vector2i(dx, dy)
				_vakjes[q] = minf(_vakjes.get(q, INF), _plek[i].y)


## Aan de ketting omhoog; daarna alleen zwaartekracht, wrijving en (aan het eind) de remmen.
static func _bereken_snelheid(m: int) -> void:
	snel.resize(m)
	klok.resize(m)
	var v := 3.0
	var t := 0.0
	var ds := lengte / m
	var begin := roundi(STOP / ds)
	for j in m:
		var i := (begin + j) % m
		var s := i * ds
		if j * ds < top_s - STOP:
			v = move_toward(v, LIFT_V, 0.12)
		else:
			v = sqrt(maxf(v * v - 19.6 * _voor[i].y * ds - 2.0 * WRIJF * v * v * ds, 36.0))
			var over := (m - j) * ds                 # nog zoveel meter tot de stopplek
			if over < 70.0:
				v = minf(v, sqrt(REM_V * REM_V + 2.0 * 5.0 * maxf(over - 34.0, 0.0)))
			if over < 12.0:
				v = minf(v, sqrt(0.6 + 2.0 * 1.9 * over))
		snel[i] = v
		klok[i] = t
		t += ds / v


## Leun in de bochten, zoals een echte achtbaan; in de looping wijst "omhoog" naar het midden van de cirkel.
static func _bereken_kanteling(m: int) -> void:
	var ds := lengte / m
	for i in m:
		var bocht := (_voor[(i + 4) % m] - _voor[(i + m - 4) % m]) / (8.0 * ds) * snel[i] * snel[i]
		var s := i * ds
		if s < lus_s.x or s > lus_s.y:
			bocht.y = 0.0
			bocht = bocht.limit_length(16.0) * (0.0 if s < 30.0 else 1.0)
		_op.append((Vector3.UP * 9.8 + bocht).normalized())
	for keer in 4:
		var oud := _op.duplicate()
		for i in m:
			var som := Vector3.ZERO
			for k in range(-6, 7, 2):
				som += oud[(i + k + m) % m]
			_op[i] = som.normalized()


static func stand(s: float) -> Transform3D:
	var m := _plek.size()
	var f := fposmod(s, lengte) / lengte * m
	var i := int(f) % m
	var k := (i + 1) % m
	var d := f - floorf(f)
	var voor := _voor[i].lerp(_voor[k], d).normalized()
	var rechts := voor.cross(_op[i].lerp(_op[k], d)).normalized()
	return Transform3D(Basis(voor, rechts.cross(voor), rechts), _plek[i].lerp(_plek[k], d))


static func v_op(s: float) -> float:
	return snel[int(fposmod(s, lengte) / lengte * snel.size()) % snel.size()]


## Seconden sinds het vertrek uit het station.
static func t_op(s: float) -> float:
	return klok[int(fposmod(s, lengte) / lengte * klok.size()) % klok.size()]


static func duur() -> float:
	var i := (roundi(STOP / lengte * klok.size()) + klok.size() - 1) % klok.size()
	return klok[i]


## Ligt er onder dit stuk baan nog een ander stuk baan? Dan past er geen paal.
static func _baan_onder(s: float) -> bool:
	var p := stand(s).origin
	var x := 0.0
	while x < lengte:
		if absf(x - s) > 14.0 and lengte - absf(x - s) > 14.0:
			var q := stand(x).origin
			if q.y < p.y - 1.0 and Vector2(q.x - p.x, q.z - p.z).length() < 2.2:
				return true
		x += 1.5
	return false
