class_name Zwembad
extends RefCounted
## Zwembad Lekker Nat, op het haveneiland tussen Containerdam en het vliegveld: wat waar staat (Gebouwen.zwembad).
## Plekken staan in "eigen" meters: (0, 0) is ongeveer het midden, de weg ligt aan de -y-kant, hoogtes tellen vanaf de tegels.
## De baden zijn echt diep: onder het hele terrein is de grond weggegraven (vlak()), en daar liggen tegels overheen (tegels()).
## Glijden, duiken en de badmeester zitten in Zwempret (Spel.zwempret). Tekenen: zwembad_3d.gd en zwembad_2d.gd.

const MIDDEN := Vector2(2116.6, 1312.1)
const HOEK := 0.0786
const VLOER := 4.2
const TERREIN := Rect2(-47.0, -36.0, 94.0, 70.0)
const PAD := Rect2(4.0, -50.0, 8.0, 14.5)            ## van de weg naar de poort
const POORT := Vector2(4.0, 12.0)                    ## van x tot x, in het hek langs de weg
const KUIL := 4.1                                    ## zo diep is het weggegraven
const WATER := -0.25                                 ## het water staat iets lager dan de tegels

enum Bad {GROOT, ONDIEP, DUIK, PLONS, PIEREN, GOOT}
## Per bad: [plek, diepte]
const BADEN := [[Rect2(0.0, -12.0, 20.0, 16.0), 2.4], [Rect2(-10.0, -12.0, 10.0, 16.0), 1.2], [Rect2(-38.0, -16.0, 16.0, 18.0), 3.8],
	[Rect2(-32.0, 17.0, 16.0, 10.0), 1.2], [Rect2(4.0, 9.5, 14.0, 6.5), 0.5], [Rect2(36.7, -4.0, 3.6, 24.0), 0.6]]

# De toren met de twee grote glijbanen
const TOREN := Rect2(31.0, -31.0, 9.0, 7.5)
const TOREN_HOOG := 11.0
const TRAP := Rect2(33.0, -23.5, 2.6, 20.0)          ## loopt omhoog naar -y

# De duikplanken: [platform, plank, hoogte]
const PLANKEN := [[Rect2(-43.6, -11.2, 3.6, 2.4), Rect2(-40.0, -10.6, 5.6, 1.2), 3.0], [Rect2(-43.6, -4.2, 3.6, 2.4), Rect2(-40.0, -3.8, 5.0, 1.6), 10.0]]

const KLEEDHOK := Rect2(-24.0, -34.0, 20.0, 5.0)
const KLEED_IN := Vector2(-14.0, -27.8)
const KRAAM := Rect2(16.0, -34.0, 8.0, 4.0)
const KRAAM_IN := Vector2(20.0, -28.8)
const STOEL := Vector2(-16.0, -4.0)                  ## de hoge stoel van de badmeester
const STOEL_HOOG := 2.0
const BANK := Vector2(-16.0, -12.0)                  ## het strafbankje
const OLIFANT := Rect2(18.8, 11.6, 2.4, 2.2)
const BEDDEN: Array[Vector2] = [Vector2(-8, 7), Vector2(-5.5, 7), Vector2(-3, 7), Vector2(-0.5, 7), Vector2(-14, 8), Vector2(-14, 10.5)]
const PALMEN: Array[Vector2] = [Vector2(-19, 6), Vector2(-28, -21), Vector2(-19.5, -20), Vector2(26, -18), Vector2(-40, 8), Vector2(-41, 24), Vector2(10, 6.6), Vector2(20, 24), Vector2(43, 26), Vector2(-26, 9)]

enum Baan {WILD, KAMIKAZE, OLIFANT}
const NAMEN := ["De Kronkeldarm", "De Broekverliezer", "De Snotterslurf"]
const BREED: Array[float] = [1.0, 1.0, 0.7]          ## straal van de goot
const IN: Array[Vector3] = [Vector3(32.0, 11.0, -27.0), Vector3(38.5, 11.0, -24.6), Vector3(22.6, 0.0, 12.7)]      ## hier stap je in (x, hoogte, y)
## De banen als punten (x, hoogte, y); de bochten ertussen worden vanzelf rond.
const PUNTEN := [
	[Vector3(30.6, 11.0, -27), Vector3(26, 10.2, -27), Vector3(22.5, 9.6, -21), Vector3(27.5, 9.0, -15), Vector3(29.5, 8.2, -8), Vector3(25, 7.4, -2), Vector3(23.5, 6.6, 5), Vector3(29, 5.9, 10),
		Vector3(32, 5.0, 17), Vector3(28, 4.2, 25), Vector3(19, 3.5, 28.5), Vector3(11, 2.9, 23.5), Vector3(3, 2.2, 20), Vector3(-4, 1.5, 26), Vector3(-11, 0.8, 26), Vector3(-17.5, 0.1, 22)],
	[Vector3(38.5, 11.0, -23.4), Vector3(38.5, 10.7, -21.5), Vector3(38.5, 6.2, -15.5), Vector3(38.5, 1.7, -9), Vector3(38.5, 0.1, -4), Vector3(38.5, -0.15, 0), Vector3(38.5, -0.15, 18.4)],
	[Vector3(19.6, 2.4, 12.7), Vector3(18.4, 2.1, 12.7), Vector3(15.6, 0.4, 12.7), Vector3(14, -0.1, 12.7), Vector3(10, -0.15, 12.7)]]
const BOGEN := Vector2(50.0, 68.0)                   ## van s tot s staan er regenboogbogen over De Kronkeldarm
const EENDEN := 12

const TEGEL := Color(0.9, 0.86, 0.76)
const RAND := Color(0.2, 0.55, 0.85)
const BODEM := Color(0.55, 0.82, 0.92)
const ROOD := Color(0.9, 0.25, 0.2)
const GEEL := Color(1.0, 0.82, 0.2)
const ORANJE := Color(1.0, 0.5, 0.12)
const WIT := Color(0.96, 0.96, 0.95)
const BLAUW := Color(0.12, 0.35, 0.75)
const LETTER := Color(0.1, 0.6, 0.85)                ## de L op de kaart
const KLEUREN: Array[Color] = [Color(0.2, 0.7, 0.85), ORANJE, Color(0.95, 0.5, 0.7)]

static var _krommes: Array[Curve3D] = []


func _init(g: Gebouwen) -> void:
	for r in tegels():
		_zet(g, r, -KUIL - 1.0, 0.0)
	for b: Array in BADEN:                                   # de bodem
		if b[1] < KUIL:
			_zet(g, b[0], -KUIL - 1.0, -b[1])
	for m in muren():
		_zet(g, m[0], m[1], m[2])
	for h in hek():
		_zet(g, h, -1.0, 1.5).klim = true
	for p: Array in PLANKEN:
		var r: Rect2 = p[0]
		_zet(g, r, p[2] - 0.25, p[2])
		_zet(g, p[1], p[2] - 0.15, p[2])
		var l := g._laag(plek(Vector2(r.position.x - 0.15, r.get_center().y)), HOEK + PI * 0.5, Vector2(1.0, 0.2), false, VLOER, VLOER + p[2])
		l.klim = true                                        # de ladder
		g._in_rooster(l)
	_zet(g, TOREN, TOREN_HOOG - 0.3, TOREN_HOOG)
	var t := _zet(g, TRAP, -0.3, 0.0)
	t.schuin = TOREN_HOOG
	t.vloer = true


func _zet(g: Gebouwen, r: Rect2, onder: float, boven: float) -> Gebouwen.Laag:
	var l := g._laag(plek(r.get_center()), HOEK, r.size, false, VLOER + onder, VLOER + boven)
	g._in_rooster(l)
	return l


# ---------------------------------------------------------------- plekken

static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	if p.distance_squared_to(MIDDEN) > 7000.0:
		return false
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or PAD.grow(marge).has_point(q)


## In welk bad is deze plek? -1 = op het droge.
static func bad(p: Vector2) -> int:
	if p.distance_squared_to(MIDDEN) > 3600.0:
		return -1
	var q := eigen(p)
	for i in BADEN.size():
		if BADEN[i][0].has_point(q):
			return i
	return -1


## Zo hoog staat het water hier: in het zwembad hoger dan in zee.
static func peil(p: Vector2) -> float:
	return VLOER + WATER if bad(p) >= 0 else Terrein.WATER


## De grond loopt eromheen vloeiend over in het landschap; onder de tegels is een kuil (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 7000.0:
		return h
	var q := eigen(p)
	if not TERREIN.has_point(q):
		return lerpf(VLOER, h, smoothstep(0.0, 9.0, Vliegveld.buiten(TERREIN, q)))
	var rand := minf(minf(q.x - TERREIN.position.x, TERREIN.end.x - q.x), minf(q.y - TERREIN.position.y, TERREIN.end.y - q.y))
	return VLOER - KUIL * smoothstep(4.0, 6.0, rand)


# ---------------------------------------------------------------- wat er staat

## Alle tegels: het terrein met de baden eruit geknipt, in stukken van hoogstens 12 m.
static func tegels() -> Array[Rect2]:
	var over: Array[Rect2] = [TERREIN]
	for b: Array in BADEN:
		var gat: Rect2 = b[0]
		var nieuw: Array[Rect2] = []
		for r in over:
			var g := r.intersection(gat)
			if g.get_area() <= 0.0:
				nieuw.append(r)
				continue
			for k in [Rect2(r.position, Vector2(r.size.x, g.position.y - r.position.y)), Rect2(r.position.x, g.end.y, r.size.x, r.end.y - g.end.y),
					Rect2(r.position.x, g.position.y, g.position.x - r.position.x, g.size.y), Rect2(g.end.x, g.position.y, r.end.x - g.end.x, g.size.y)]:
				if k.size.x > 0.01 and k.size.y > 0.01:
					nieuw.append(k)
		over = nieuw
	var uit: Array[Rect2] = []
	for r in over:
		var n := Vector2i((r.size / 12.0).ceil())
		var maat := r.size / Vector2(n)
		for i in n.x:
			for j in n.y:
				uit.append(Rect2(r.position + Vector2(i, j) * maat, maat))
	return uit


## Waar je tegenaan botst: [Rect2, onder, boven].
static func muren() -> Array:
	var uit := [[KLEEDHOK, 0.0, 3.0], [KRAAM, 0.0, 3.0], [OLIFANT, 0.0, 2.3], [Rect2(STOEL - Vector2(0.6, 0.6), Vector2(1.2, 1.2)), 0.0, STOEL_HOOG]]
	for x: float in [6.0, 8.0, 10.0]:                        # paaltjes: hier komt geen auto door
		uit.append([Rect2(x - 0.15, TERREIN.position.y, 0.3, 0.3), 0.0, 1.0])
	for p in PALMEN:
		uit.append([Rect2(p - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), 0.0, 5.0])
	for b in BEDDEN:
		uit.append([Rect2(b - Vector2(0.4, 1.0), Vector2(0.8, 2.0)), 0.0, 0.4])
	for v in leuningen():
		uit.append(v)
	for q: Vector2 in [TOREN.position + Vector2(0.3, 0.3), Vector2(TOREN.end.x - 0.3, TOREN.position.y + 0.3), Vector2(TOREN.position.x + 0.3, TOREN.end.y - 0.3), TOREN.end - Vector2(0.3, 0.3)]:
		uit.append([Rect2(q - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), 0.0, TOREN_HOOG - 0.4])
	# Waar een glijbaan laag hangt, kun je er niet doorheen lopen.
	for b in PUNTEN.size():
		var s := 0.8
		while s < lang(b):
			var p := kromme(b).sample_baked(s, true)
			if p.y < 2.4 and bad(plek(Vector2(p.x, p.z))) < 0:
				uit.append([Rect2(p.x - 0.8, p.z - 0.8, 1.6, 1.6), p.y - 0.2, p.y + 0.8])
			s += 1.4
	return uit


## Leuningen: om de toren, langs de trap en om de duikplatforms. [Rect2, onder, boven]
static func leuningen() -> Array:
	var t := TOREN
	var h := TOREN_HOOG
	var uit := [[Rect2(t.position, Vector2(t.size.x, 0.12)), h, h + 1.1], [Rect2(t.position, Vector2(0.12, t.size.y)), h, h + 1.1],
		[Rect2(t.end.x - 0.12, t.position.y, 0.12, t.size.y), h, h + 1.1], [Rect2(t.position.x, t.end.y - 0.12, TRAP.position.x - t.position.x, 0.12), h, h + 1.1],
		[Rect2(TRAP.end.x, t.end.y - 0.12, t.end.x - TRAP.end.x, 0.12), h, h + 1.1]]
	for i in 10:
		var y := TRAP.end.y - (i + 1) * 2.0
		for x: float in [TRAP.position.x, TRAP.end.x - 0.1]:
			uit.append([Rect2(x, y, 0.1, 2.0), i * 1.1, i * 1.1 + 2.2])
	for p: Array in PLANKEN:
		var r: Rect2 = p[0]
		for q: Rect2 in [Rect2(r.position, Vector2(0.06, r.size.y)), Rect2(r.position, Vector2(r.size.x, 0.1)), Rect2(r.position.x, r.end.y - 0.1, r.size.x, 0.1)]:
			uit.append([q, p[2], p[2] + 1.0])
	return uit


## Het hek eromheen, in stukken van hoogstens 8 m.
static func hek() -> Array[Rect2]:
	var uit: Array[Rect2] = []
	var t := TERREIN
	for lijn: Array in [[t.position, Vector2(POORT.x, t.position.y)], [Vector2(POORT.y, t.position.y), Vector2(t.end.x, t.position.y)], [Vector2(t.position.x, t.end.y - 0.2), Vector2(t.end.x, t.end.y - 0.2)],
			[t.position, Vector2(t.position.x, t.end.y)], [Vector2(t.end.x - 0.2, t.position.y), Vector2(t.end.x - 0.2, t.end.y)]]:
		var a: Vector2 = lijn[0]
		var b: Vector2 = lijn[1]
		var n := ceili(a.distance_to(b) / 8.0)
		for i in n:
			uit.append(Rect2(a + (b - a) * i / n, (b - a) / n + (Vector2(0.0, 0.2) if a.y == b.y else Vector2(0.2, 0.0))))
	return uit


## Strepen en kleuren op de tegels, zoals Vliegveld.vlakken(): [Rect2, kleur, laag].
static func vlakken() -> Array:
	var uit := []
	for r in tegels():
		uit.append([r, TEGEL, 0])
	for i in BADEN.size():                                   # een blauwe rand om elk bad
		var r: Rect2 = BADEN[i][0]
		var d := 0.45
		for k: Rect2 in [Rect2(r.position - Vector2(d, d), Vector2(r.size.x + d * 2, d)), Rect2(r.position.x - d, r.end.y, r.size.x + d * 2, d),
				Rect2(r.position.x - d, r.position.y, d, r.size.y), Rect2(r.end.x, r.position.y, d, r.size.y)]:
			if not (i == Bad.GROOT and k.position.x < 0.0 and k.size.x < 1.0) and not (i == Bad.ONDIEP and k.end.x > 0.1 and k.size.x < 1.0):
				uit.append([k, RAND, 1])
	for i in 6:                                              # voetstappen van de poort naar het water
		uit.append([Rect2(6.0, -34.0 + i * 3.4, 4.0, 1.4), Color(0.62, 0.83, 0.9), 1])
	uit.append([Rect2(KLEED_IN - Vector2(2.0, 0.9), Vector2(4.0, 1.8)), GEEL, 1])
	uit.append([Rect2(KRAAM_IN - Vector2(2.0, 0.9), Vector2(4.0, 1.8)), GEEL, 1])
	uit.append([Rect2(IN[2].x - 0.8, IN[2].z - 0.8, 1.6, 1.6), GEEL, 1])
	uit.append([Rect2(TRAP.position.x, TRAP.end.y, TRAP.size.x, 1.5), GEEL, 1])
	for p: Array in PLANKEN:
		uit.append([Rect2(p[0].position.x - 1.8, p[0].get_center().y - 0.8, 1.6, 1.6), GEEL, 1])
	return uit


# ---------------------------------------------------------------- de glijbanen

static func kromme(b: int) -> Curve3D:
	if _krommes.is_empty():
		for lijst: Array in PUNTEN:
			var c := Curve3D.new()
			c.bake_interval = 0.3
			for i in lijst.size():
				var naar: Vector3 = (lijst[mini(i + 1, lijst.size() - 1)] - lijst[maxi(i - 1, 0)]) * 0.5
				var in_: float = lijst[i].distance_to(lijst[maxi(i - 1, 0)]) / 3.0
				var uit: float = lijst[i].distance_to(lijst[mini(i + 1, lijst.size() - 1)]) / 3.0
				c.add_point(lijst[i], -naar.normalized() * in_, naar.normalized() * uit)
			_krommes.append(c)
	return _krommes[b]


static func lang(b: int) -> float:
	return kromme(b).get_baked_length()


## Midden onderin de goot: x = vooruit, y = omhoog, z = naar rechts (eigen meters: x, hoogte, y).
static func goot(b: int, s: float) -> Transform3D:
	var c := kromme(b)
	var l := c.get_baked_length()
	var p := c.sample_baked(clampf(s, 0.0, l), true)
	var voor := (c.sample_baked(clampf(s + 0.4, 0.0, l), true) - c.sample_baked(clampf(s - 0.4, 0.0, l), true)).normalized()
	var rechts := voor.cross(Vector3.UP).normalized()
	return Transform3D(Basis(voor, rechts.cross(voor), rechts), p)


## Een plek in de goot; kant = -1 .. 1: hoe ver tegen de linker- of rechterwand op.
static func in_goot(b: int, s: float, kant: float) -> Transform3D:
	var t := goot(b, s)
	var r := BREED[b]
	var a := kant * 1.25
	return t * Transform3D(Basis(Vector3.RIGHT, -a), Vector3(0.0, (1.0 - cos(a)) * r, sin(a) * r))


## Bocht naar rechts (positief) of links, in 1/meter.
static func bocht(b: int, s: float) -> float:
	var a := goot(b, s - 1.0).basis.x
	var c := goot(b, s + 1.0).basis.x
	return wrapf(atan2(c.z, c.x) - atan2(a.z, a.x), -PI, PI) * 0.5


## De badeendjes in De Kronkeldarm: (s, kant).
static func eendje(i: int) -> Vector2:
	return Vector2(9.0 + i * (lang(Baan.WILD) - 16.0) / (EENDEN - 1), sin(i * 2.4 + 0.6) * 0.55)
