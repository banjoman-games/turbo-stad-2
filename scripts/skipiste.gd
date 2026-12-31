class_name Skipiste
extends RefCounted
## Skipiste De Blauwe Bil op de Snotterhorn in Brrrland (Gebouwen.skipiste): de piste, de skilift, het plein beneden en het
## veld voor het sneeuwballengevecht. "Eigen" meters = vanaf het midden van Brrrland (niet gedraaid). Een plek op de piste is
## `s` (m vanaf de start) + `kant` (m naar rechts). Het spelen: Skien en Sneeuwballen.

const O := Vector2(3712.0, 512.0)                    ## VerreLanden.midden(BRRRLAND)
const VLOER := 5.0
const TERREIN := Rect2(-62.0, -46.0, 68.0, 33.0)
const TOP := Vector3(106.0, 70.0, -129.0)            ## het plateau bovenop (x, hoogte, y)
const TOP_STRAAL := 9.0
## De vorm van de piste: (x, hoogte, y).
const PUNTEN := [Vector3(112, 70, -124), Vector3(128, 61.5, -98), Vector3(110, 52, -72), Vector3(66, 42.5, -82), Vector3(34, 34, -78),
	Vector3(30, 27.5, -55), Vector3(54, 20.5, -37), Vector3(38, 12.5, -20), Vector3(8, 5, -23), Vector3(-6, 5, -24)]
const HALF := 7.0                                    ## halve breedte van de piste
const RAND := 23.0                                   ## zo breed loopt de kant van de piste uit in de berg
const SCHANSEN := [104.0, 176.0]                     ## op s: springen!
const SCHANS_HOOG := 1.7
const SCHANS_LANG := 8.0
const SCHANS_HALF := 3.2
const EINDE := 14.0                                  ## zoveel meter voor het eind van de lijn is de finish

const LIFT_A := Vector3(-6.0, 5.0, -38.0)
const LIFT_B := Vector3(101.0, 70.0, -133.0)
const LIFT_BOL := 14.0                               ## de berg is bol: zoveel hangt de lift halverwege hoger
const LIFT_V := 4.0
const LIFT_OPZIJ := 1.7
const STOELEN := 22
const KABEL := 7.2                                   ## zo hoog hangt de kabel boven de lijn A-B
const STOEL := 5.4                                   ## en zoveel daaronder zit je
const LIFT_IN := Vector2(-4.6, -35.4)
const BOVEN := Vector2(110.0, -127.0)

const HUT := Rect2(-19.0, -19.5, 5.0, 3.6)           ## warme chocolademelk
const HUT_IN := Vector2(-16.5, -20.8)
const PIET := Vector2(-9.2, -34.6)
const VELD := Rect2(-58.0, -44.0, 34.0, 24.0)        ## het sneeuwballengevecht
const STREEP := -32.0                                ## daar mag je niet voorbij
const BIBBER := Vector2(-41.0, -17.6)
const START := Vector2(-41.0, -24.0)
const MUUR_HOOG := 1.05
## Sneeuwmuren: [midden, maat]. De eerste drie zijn van jou, de andere van de IJsbende.
const MUREN := [[Vector2(-50, -27), Vector2(3.4, 0.8)], [Vector2(-41, -27), Vector2(3.4, 0.8)], [Vector2(-32, -27), Vector2(3.4, 0.8)],
	[Vector2(-41, -38.4), Vector2(2.8, 0.8)], [Vector2(-48, -39.6), Vector2(2.8, 0.8)], [Vector2(-34, -39.6), Vector2(2.8, 0.8)], [Vector2(-54, -38.2), Vector2(2.8, 0.8)], [Vector2(-28, -38.2), Vector2(2.8, 0.8)]]

const LETTER := Color(0.15, 0.45, 0.85)              ## de S op de kaart
const SNEEUW := Color(0.93, 0.96, 1.0)
const BLAUW := Color(0.2, 0.45, 0.9)
const ROOD := Color(0.88, 0.2, 0.18)
const HOUT := Color(0.5, 0.33, 0.2)

static var lengte := 0.0
static var _pl: PackedVector3Array = []              ## om de meter een punt (x, hoogte, y)
static var _vakjes := {}                             ## vakje van 8 m -> nummers van punten in de buurt


## Een keer uitrekenen, voordat het landschap gemaakt wordt (Terrein._init): daarna lezen ook de threads eruit.
static func maak() -> void:
	if lengte > 0.0:
		return
	var c := Curve3D.new()
	c.bake_interval = 0.4
	var n := PUNTEN.size()
	for i in n:
		var t: Vector3 = (PUNTEN[mini(i + 1, n - 1)] - PUNTEN[maxi(i - 1, 0)]).normalized()
		c.add_point(PUNTEN[i], -t * PUNTEN[i].distance_to(PUNTEN[maxi(i - 1, 0)]) / 3.0, t * PUNTEN[i].distance_to(PUNTEN[mini(i + 1, n - 1)]) / 3.0)
	var lijst: PackedVector3Array = []
	for i in floori(c.get_baked_length()) + 1:
		lijst.append(c.sample_baked(i, true))
	_pl = lijst
	for i in lijst.size():
		var k := Vector2i(floori(lijst[i].x / 8.0), floori(lijst[i].z / 8.0))
		for dx in range(-4, 5):
			for dy in range(-4, 5):
				var q := k + Vector2i(dx, dy)
				if not _vakjes.has(q):
					_vakjes[q] = PackedInt32Array()
				_vakjes[q].append(i)
	lengte = lijst.size() - 1.0


func _init(g: Gebouwen) -> void:
	maak()
	_blok(g, HUT.get_center(), HUT.size, 3.0, VLOER)
	for m: Array in MUREN:
		_blok(g, m[0], m[1], MUUR_HOOG, VLOER)
	for p in palen():                                  # van diep in de grond tot aan de kabel
		g._in_rooster(g._laag(plek(Vector2(p.x, p.z)), 0.0, Vector2(0.7, 0.7), false, p.y - 14.0, p.y + KABEL))
	_blok(g, Vector2(LIFT_A.x - 2.6, LIFT_A.z + 2.3), Vector2(2.4, 2.4), 3.0, VLOER)
	_blok(g, Vector2(LIFT_B.x + 2.4, LIFT_B.z - 2.6), Vector2(2.4, 2.4), 3.0, TOP.y)


func _blok(g: Gebouwen, p: Vector2, maat: Vector2, hoog: float, vloer: float) -> void:
	g._in_rooster(g._laag(plek(p), 0.0, maat, false, vloer - 1.0, vloer + hoog))


static func plek(p: Vector2) -> Vector2:
	return O + p


static func eigen(p: Vector2) -> Vector2:
	return p - O


# ---------------------------------------------------------------- de piste

static func _punt(s: float) -> Vector3:
	s = clampf(s, 0.0, lengte)
	var i := mini(int(s), _pl.size() - 2)
	return _pl[i].lerp(_pl[i + 1], s - i)


static func richting(s: float) -> float:
	var d := _punt(s + 1.0) - _punt(s - 1.0)
	return atan2(d.z, d.x)


## Eigen meters.
static func op(s: float, kant: float) -> Vector2:
	var p := _punt(s)
	return Vector2(p.x, p.z) + Vector2.from_angle(richting(s) + PI * 0.5) * kant


static func hoog(s: float) -> float:
	return _punt(s).y


## Waar op de piste is q (eigen meters)? Alleen in de buurt van `rond`. Geeft (s, kant).
static func zoek(q: Vector2, rond: float, ver := 14.0) -> Vector2:
	var beste := INF
	var i := clampi(roundi(rond), 0, _pl.size() - 1)
	for k in range(maxi(0, floori(rond - ver)), mini(_pl.size() - 1, ceili(rond + ver)) + 1):
		var d := q.distance_squared_to(Vector2(_pl[k].x, _pl[k].z))
		if d < beste:
			beste = d
			i = k
	return _precies(q, i)


static func _precies(q: Vector2, i: int) -> Vector2:
	var voor := Vector2.from_angle(richting(i))
	var weg := q - Vector2(_pl[i].x, _pl[i].z)
	return Vector2(clampf(i + weg.dot(voor), 0.0, lengte), weg.dot(voor.orthogonal() * -1.0))


## De poortjes: (s, kant). Om en om links en rechts.
static func poortjes() -> Array[Vector2]:
	var uit: Array[Vector2] = []
	var s := 24.0
	while s < lengte - EINDE - 10.0:
		if SCHANSEN.all(func(x): return absf(x - s - 3.0) > 11.0):
			uit.append(Vector2(s, 3.3 if uit.size() % 2 == 0 else -3.3))
		s += 19.0
	return uit


# ---------------------------------------------------------------- de skilift

## Waar is een stoeltje na u meter (0..2 x lengte van de lift)? De eerste helft gaat omhoog. Eigen meters, plek van je billen.
static func stoel(u: float) -> Transform3D:
	var lang := LIFT_A.distance_to(LIFT_B)
	u = fposmod(u, lang * 2.0)
	var heen := u < lang
	var t := u / lang if heen else 2.0 - u / lang
	var voor := Vector2(LIFT_B.x - LIFT_A.x, LIFT_B.z - LIFT_A.z).normalized()
	var opzij := -voor.orthogonal() * LIFT_OPZIJ * (1.0 if heen else -1.0)
	var p := lift_op(t) + Vector3(opzij.x, KABEL - STOEL, opzij.y)
	return Transform3D(Basis(Vector3.UP, -voor.angle() + (0.0 if heen else PI)), p)


## Een punt van de lijn onder de kabel: t = 0 beneden, 1 boven.
static func lift_op(t: float) -> Vector3:
	return LIFT_A.lerp(LIFT_B, t) + Vector3(0, LIFT_BOL * pow(maxf(0.0, sin(PI * t)), 0.65), 0)


static func lift_lang() -> float:
	return LIFT_A.distance_to(LIFT_B)


## Palen onder de kabel (voet), niet op de piste.
static func palen() -> Array[Vector3]:
	var uit: Array[Vector3] = [LIFT_A, LIFT_B]
	for i in range(1, 7):
		var p := lift_op(i / 7.0)
		var q := Vector2(p.x, p.z)
		if _dichtbij(q) > HALF + 2.0:
			uit.append(p)
	return uit


## Afstand tot het midden van de piste (INF = ver weg).
static func _dichtbij(q: Vector2) -> float:
	var i := _dichtste(q)
	return INF if i < 0 else q.distance_to(Vector2(_pl[i].x, _pl[i].z))


static func _dichtste(q: Vector2) -> int:
	var i := -1
	var beste := INF
	for k: int in _vakjes.get(Vector2i(floori(q.x / 8.0), floori(q.y / 8.0)), PackedInt32Array()):
		var d := q.distance_squared_to(Vector2(_pl[k].x, _pl[k].z))
		if d < beste:
			beste = d
			i = k
	return i


# ---------------------------------------------------------------- het landschap

static func _ver_weg(q: Vector2) -> bool:
	return q.x < -90.0 or q.x > 165.0 or q.y < -170.0 or q.y > 10.0


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	var q := p - O
	if _ver_weg(q):
		return false
	return TERREIN.grow(marge).has_point(q) or q.distance_to(Vector2(TOP.x, TOP.z)) < TOP_STRAAL + marge or _dichtbij(q) < HALF + 3.0 + marge or _bij_lift(q) < 3.5


static func _bij_lift(q: Vector2) -> float:
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(LIFT_A.x, LIFT_A.z), Vector2(LIFT_B.x, LIFT_B.z)))


## Naast de piste: de hoogte van alle stukken in de buurt, dichtbij telt het zwaarst. Zo zit er tussen twee bochten geen muur.
static func _gemiddeld(q: Vector2) -> float:
	var som := 0.0
	var gewicht := 0.0
	for k: int in _vakjes.get(Vector2i(floori(q.x / 8.0), floori(q.y / 8.0)), PackedInt32Array()):
		var d := q.distance_to(Vector2(_pl[k].x, _pl[k].z))
		var w := maxf(0.0, 1.0 - d / (HALF + RAND + 1.0)) / maxf(d - HALF + 1.0, 1.0)
		w *= w
		som += _pl[k].y * w
		gewicht += w
	return som / maxf(gewicht, 0.000001)


## Vanuit Terrein.bereken: het plein, het plateau op de top en de piste ertussen.
static func vlak(p: Vector2, h: float) -> float:
	var q := p - O
	if _ver_weg(q):
		return h
	var dorp := maxf(smoothstep(TERREIN.end.y - 20.0, TERREIN.end.y, q.y), 1.0 - smoothstep(TERREIN.position.x, TERREIN.position.x + 20.0, q.x))
	var breed := lerpf(36.0, 9.0, dorp)      # aan de kant van de berg loopt het langzaam op
	h = lerpf(VLOER, h, smoothstep(0.0, breed, Vliegveld.buiten(TERREIN, q)))
	h = lerpf(TOP.y, h, smoothstep(TOP_STRAAL, TOP_STRAAL + 16.0, q.distance_to(Vector2(TOP.x, TOP.z))))
	var i := _dichtste(q)
	if i < 0:
		return h
	var d := q.distance_to(Vector2(_pl[i].x, _pl[i].z))
	if d > HALF + RAND:
		return h
	var sk := _precies(q, i)
	var baan := hoog(sk.x)
	if d > HALF:
		baan = lerpf(baan, _gemiddeld(q), smoothstep(HALF, HALF + 4.0, d))
	h = lerpf(baan, h, smoothstep(HALF, HALF + RAND, d))
	for x: float in SCHANSEN:                          # langzaam omhoog, dan opeens niets meer
		var u := (sk.x - x) / SCHANS_LANG
		if u > 0.0 and u <= 1.0:
			h += SCHANS_HOOG * u * u * (1.0 - smoothstep(SCHANS_HALF, SCHANS_HALF + 0.8, absf(sk.y)))
	return h
