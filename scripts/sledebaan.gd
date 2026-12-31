class_name Sledebaan
extends RefCounted
## De sledebaan op het Glibbermeer in Brrrland (Spel.gebouwen.sledebaan), in eigen meters vanaf het midden van het ijs.
## Een plek op de baan = s (m vanaf de streep, een rondje is `lengte`) en kant (m naar rechts).

const HALF := 5.5
const LETTER := Color(0.55, 0.3, 0.75)
const HOUT := Color(0.45, 0.3, 0.19)
const HUT := Rect2(-52.5, 22.0, 3.0, 3.0)
const BAAS := Vector2(-48.0, 22.4)
const STAAT := Vector2(-46.4, 26.0)          ## hier staat de slee klaar
const KIJKERS := [Vector2(-42.0, 15.5), Vector2(-40.6, 18.0), Vector2(-43.2, 12.8)]
const BEGIN := 2.7                          ## richting van de streep, gezien vanuit het midden (rad)
## Voor elke ronde weer hetzelfde: (deel van het rondje, kant)
const KOEKJES := [Vector2(0.07, 2.5), Vector2(0.17, -3.0), Vector2(0.29, 0.5), Vector2(0.4, 3.5), Vector2(0.52, -2.0), Vector2(0.63, 3.0), Vector2(0.76, -3.5), Vector2(0.9, 1.0)]
const HOPEN := [Vector2(0.12, -1.5), Vector2(0.24, 3.0), Vector2(0.35, -2.5), Vector2(0.47, 1.5), Vector2(0.58, -3.8), Vector2(0.7, 0.0), Vector2(0.83, 3.0)]
const WAKKEN := [Vector2(0.2, 1.8), Vector2(0.43, -1.2), Vector2(0.66, -2.8), Vector2(0.87, -2.0)]
const WAK := 1.35                           ## straal van een gat in het ijs

static var O := VerreLanden.plek(VerreLanden.Land.BRRRLAND, VerreLanden.MEER)
static var lengte := 0.0
static var _pl: PackedVector2Array = []


static func maak() -> void:
	if not _pl.is_empty():
		return
	var c := Curve2D.new()
	c.bake_interval = 0.4
	for i in 181:
		var h := BEGIN + i * TAU / 180.0
		c.add_point(Vector2.from_angle(h) * (39.0 - 7.0 * cos(3.0 * (h - BEGIN))))
	var n := roundi(c.get_baked_length())
	lengte = n
	var lijst: PackedVector2Array = []
	for i in n:
		lijst.append(c.sample_baked(c.get_baked_length() * i / n))
	_pl = lijst


func _init(g: Gebouwen) -> void:
	maak()
	g._in_rooster(g._laag(plek(HUT.get_center()), 0.0, HUT.size, false, VerreLanden.IJS_HOOGTE - 1.0, VerreLanden.IJS_HOOGTE + 3.0))


static func plek(p: Vector2) -> Vector2:
	return O + p


static func eigen(p: Vector2) -> Vector2:
	return p - O


static func _punt(s: float) -> Vector2:
	s = fposmod(s, lengte)
	var i := int(s) % _pl.size()
	return _pl[i].lerp(_pl[(i + 1) % _pl.size()], s - floorf(s))


static func richting(s: float) -> float:
	return (_punt(s + 1.0) - _punt(s - 1.0)).angle()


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
