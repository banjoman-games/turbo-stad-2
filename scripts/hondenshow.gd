class_name Hondenshow
extends RefCounted
## Het showveld van De Gouden Bot in het park van Rijtjesdorp: wat waar staat (Gebouwen.hondenshow). Plekken staan in
## "eigen" meters: het midden is (0, 0) en de weg ligt aan de +y-kant (dat is het oosten). Het spelen zelf: Optreden
## (Spel.optreden). Tekenen: hondenshow_3d.gd en hondenshow_2d.gd.

const MIDDEN := Vector2(337.0, 868.0)
const HOEK := -PI * 0.5
const VLOER := 5.9
const TERREIN := Rect2(-21.0, -17.0, 42.0, 34.0)
const PAD := Rect2(-3.6, 17.0, 3.0, 34.0)            ## van de weg, tussen de huizen door, naar de poort
const POORT := Vector2(-2.1, 16.4)
const POORT_BREED := 4.6
const HEK := 0.95

const GRAS := Color(0.36, 0.62, 0.26)
const GRAS2 := Color(0.41, 0.67, 0.3)                ## strepen van de grasmaaier
const TEGELS := Color(0.78, 0.7, 0.56)
const WIT := Color(0.96, 0.95, 0.92)
const PAARS := Color(0.5, 0.2, 0.62)
const GOUD := Color(1.0, 0.8, 0.2)
const ROOD := Color(0.88, 0.2, 0.22)
const BLAUW := Color(0.2, 0.5, 0.88)
const LETTER := Color(0.5, 0.2, 0.62)                 ## de Y op de kaart

# De baan van het parcours: een S van drie rechte stukken met twee bochten.
const RIJ_1 := 3.0
const RIJ_2 := -4.0
const RIJ_3 := -11.0
const BOCHT := 3.5
const L1 := 30.0                                      ## van x -17 naar 13
const L2 := 26.0                                      ## van x 13 naar -13
const L3 := 29.0                                      ## van x -13 naar 16
const LB := PI * BOCHT
const LENGTE := L1 + LB + L2 + LB + L3

const PODIUM := Rect2(11.0, 8.4, 6.0, 6.4)
const PODIUM_HOOG := 0.45
const JURYTAFEL := Rect2(18.0, 8.4, 0.9, 6.4)
const JURY := [Vector2(19.5, 9.4), Vector2(19.5, 11.6), Vector2(19.5, 13.8)]
const START_IN := Vector2(-18.0, 4.6)                ## hier sta je bij de start
const PODIUM_IN := Vector2(8.8, 14.0)                ## en hier bij het podium
const OMROEPER := Vector2(1.8, 13.4)
const TRIBUNE := Rect2(-19.0, 12.0, 12.0, 4.0)       ## drie treden, kijkt naar het parcours
const BAASJES := [Vector2(-16.5, 9.4), Vector2(-12.8, 9.4), Vector2(-9.1, 9.4)]      ## de tegenstanders met hun dier
const TUNNEL_S := Vector2(45.0, 51.0)
const WIP_S := 20.5
const TAFEL_S := 59.0


func _init(g: Gebouwen) -> void:
	for h: Array in hekken():
		_blok(g, (h[0] + h[1]) * 0.5, Vector2(absf(h[1].x - h[0].x) + 0.2, absf(h[1].y - h[0].y) + 0.2), HEK)
	for kant: float in [-1.0, 1.0]:
		_blok(g, POORT + Vector2(kant * POORT_BREED * 0.5, 0), Vector2(0.5, 0.5), 4.0)
	_blok(g, PODIUM.get_center(), PODIUM.size, PODIUM_HOOG)
	_blok(g, JURYTAFEL.get_center(), JURYTAFEL.size, 0.85)
	for i in 3:
		_blok(g, TRIBUNE.position + Vector2(TRIBUNE.size.x * 0.5, 2.0 + i * 0.65), Vector2(TRIBUNE.size.x, 4.0 - i * 1.3), 0.4 * (i + 1))
	var t := op((TUNNEL_S.x + TUNNEL_S.y) * 0.5)
	_blok(g, t, Vector2(TUNNEL_S.y - TUNNEL_S.x, 1.3), 1.25)
	_blok(g, op(TAFEL_S), Vector2(1.4, 1.2), 0.5)


func _blok(g: Gebouwen, p: Vector2, maat: Vector2, hoog: float) -> void:
	g._in_rooster(g._laag(plek(p), HOEK, maat, false, VLOER - 0.8, VLOER + hoog))


## Het witte hek om het veld, met een gat bij de poort: [van, naar].
static func hekken() -> Array:
	var r := TERREIN.grow(-0.6)
	var o := r.position
	var e := r.end
	return [[o, Vector2(e.x, o.y)], [Vector2(e.x, o.y), e], [o, Vector2(o.x, e.y)], [Vector2(o.x, e.y), Vector2(POORT.x - POORT_BREED * 0.5, e.y)], [Vector2(POORT.x + POORT_BREED * 0.5, e.y), e]]


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	if p.distance_squared_to(MIDDEN) > 3600.0:
		return false
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or PAD.grow(minf(marge, 1.5)).has_point(q)


## De grond is vlak en loopt eromheen vloeiend over in het park (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 1600.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, 9.0, Vliegveld.buiten(TERREIN, eigen(p))))


## Plek op de baan, s meter vanaf de start.
static func op(s: float) -> Vector2:
	if s < L1:
		return Vector2(-17.0 + s, RIJ_1)
	s -= L1
	if s < LB:
		return Vector2(13.0, RIJ_1 - BOCHT) + Vector2.from_angle(PI * 0.5 - s / BOCHT) * BOCHT
	s -= LB
	if s < L2:
		return Vector2(13.0 - s, RIJ_2)
	s -= L2
	if s < LB:
		return Vector2(-13.0, RIJ_2 - BOCHT) + Vector2.from_angle(PI * 0.5 + s / BOCHT) * BOCHT
	return Vector2(-13.0 + s - LB, RIJ_3)


## De kijkrichting daar (eigen hoek).
static func richting(s: float) -> float:
	return (op(s + 0.05) - op(s - 0.05)).angle()


## Gras, tegels en het gele vak, zoals Vliegveld.vlakken(): [Rect2, kleur, laag].
static func vlakken() -> Array:
	var uit := []
	for i in 14:
		uit.append([Rect2(TERREIN.position + Vector2(i * 3.0, 0), Vector2(3.0, TERREIN.size.y)), GRAS if i % 2 == 0 else GRAS2, 0])
	uit.append([Rect2(PAD.position.x, 7.4, PAD.size.x, 9.6), TEGELS, 1])
	uit.append([Rect2(PAD.position.x, 7.4, 13.4, 1.6), TEGELS, 1])
	for p: Vector2 in [START_IN, PODIUM_IN]:
		uit.append([Rect2(p - Vector2(0.9, 0.9), Vector2(1.8, 1.8)), GOUD, 2])
	for s: float in [1.2, LENGTE - 1.6]:            # start en finish: geblokt
		for i in 8:
			for j in 2:
				uit.append([Rect2(op(s) + Vector2(j * 0.4 - 0.4, i * 0.4 - 1.6), Vector2(0.4, 0.4)), WIT if (i + j) % 2 == 0 else Color(0.1, 0.1, 0.12), 2])
	return uit
