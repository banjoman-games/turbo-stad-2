class_name Kamelenbaan
extends RefCounted
## De kamelenbaan om de piramides van Zandbak heen (Spel.gebouwen.kamelenbaan), in eigen meters rond `O` (midden van de
## piramides, assen van de wereld). Een plek op de baan = s (m vanaf de streep, een rondje is `lengte`) en kant (m naar rechts).

const HALF := 5.5
const LETTER := Color(0.85, 0.5, 0.1)
const STEEN := Color(0.87, 0.72, 0.46)
const PUNTEN := [Vector2(-15, -68), Vector2(18, -72), Vector2(50, -70), Vector2(71, -42), Vector2(75, 8), Vector2(60, 52), Vector2(18, 63), Vector2(-18, 52),
	Vector2(-26, 22), Vector2(-42, 6), Vector2(-64, -5), Vector2(-70, -34), Vector2(-50, -60)]
const BAAS := Vector2(-15.0, -79.0)
const STAAT := Vector2(-10.0, -79.5)        ## hier staat de huurkameel
const TENT := Rect2(-23.0, -85.0, 5.0, 4.0)
const KIJKERS := [Vector2(-4.0, -77.2), Vector2(-1.8, -77.6), Vector2(-20.5, -77.0)]
const POORT := Vector2(20.0, -15.0)         ## de ingang van de grote piramide, midden in de muur
## Elke ronde hetzelfde: (deel van het rondje, kant). Bij de muurtjes is de derde waarde de halve breedte.
const MUURTJES := [Vector3(0.09, 0.0, 5.0), Vector3(0.19, -2.5, 2.8), Vector3(0.31, 2.2, 3.0), Vector3(0.41, 0.0, 5.0), Vector3(0.55, -1.5, 3.4), Vector3(0.68, 2.0, 3.2), Vector3(0.8, 0.0, 5.0), Vector3(0.92, -2.2, 3.0)]
const PLASSEN := [Vector2(0.14, 3.2), Vector2(0.26, -3.0), Vector2(0.47, 2.5), Vector2(0.62, -3.2), Vector2(0.86, 3.0)]
const DRIJFZAND := [Vector2(0.24, 1.5), Vector2(0.36, -2.5), Vector2(0.51, -2.8), Vector2(0.74, -1.0), Vector2(0.96, 2.5)]
const PLAS := 1.6                           ## straal
const ZAND := 2.3

static var O := VerreLanden.plek(VerreLanden.Land.ZANDBAK, VerreLanden.BERG)
static var lengte := 0.0
static var _pl: PackedVector2Array = []


static func maak() -> void:
	if not _pl.is_empty():
		return
	var c := Curve2D.new()
	c.bake_interval = 0.4
	var n := PUNTEN.size()
	for i in n + 1:
		var hier: Vector2 = PUNTEN[i % n]
		var vorig: Vector2 = PUNTEN[(i + n - 1) % n]
		var volg: Vector2 = PUNTEN[(i + 1) % n]
		var t := (volg - vorig).normalized()
		c.add_point(hier, -t * hier.distance_to(vorig) / 3.0, t * hier.distance_to(volg) / 3.0)
	var m := roundi(c.get_baked_length())
	lengte = m
	var lijst: PackedVector2Array = []
	for i in m:
		lijst.append(c.sample_baked(c.get_baked_length() * i / m))
	_pl = lijst


func _init(g: Gebouwen) -> void:
	maak()
	var h := g._terrein.bereken(plek(TENT.get_center()).x, plek(TENT.get_center()).y)
	g._in_rooster(g._laag(plek(TENT.get_center()), 0.0, TENT.size, false, h - 1.0, h + 2.6))
	for k: float in [-1.0, 1.0]:                       # de zuilen naast de ingang
		g._in_rooster(g._laag(plek(POORT + Vector2(k * 2.1, -1.0)), 0.0, Vector2(1.0, 1.0), false, h - 3.0, h + 5.0))


static func plek(p: Vector2) -> Vector2:
	return O + p


static func eigen(p: Vector2) -> Vector2:
	return p - O


## Voor de ingang van de piramide.
static func voor_de_poort() -> Vector2:
	return plek(POORT + Vector2(0, -1.6))


static func _punt(s: float) -> Vector2:
	s = fposmod(s, lengte)
	var i := int(s) % _pl.size()
	return _pl[i].lerp(_pl[(i + 1) % _pl.size()], s - floorf(s))


static func richting(s: float) -> float:
	return (_punt(s + 1.5) - _punt(s - 1.5)).angle()


static func op(s: float, kant: float) -> Vector2:
	return _punt(s) + Vector2.from_angle(richting(s) + PI * 0.5) * kant


## Waar op de baan is q? Alleen in de buurt van `rond`, dus afsnijden telt niet.
static func zoek(q: Vector2, rond: float) -> Vector2:
	var beste := INF
	var i := 0
	for k in range(floori(rond) - 9, floori(rond) + 11):
		var d := q.distance_squared_to(_pl[posmod(k, _pl.size())])
		if d < beste:
			beste = d
			i = posmod(k, _pl.size())
	var voor := Vector2.from_angle(richting(i))
	var weg := q - _pl[i]
	return Vector2(fposmod(i + weg.dot(voor), lengte), weg.dot(-voor.orthogonal()))
