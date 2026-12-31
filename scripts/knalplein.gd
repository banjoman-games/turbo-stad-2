class_name Knalplein
extends RefCounted
## Het Knalplein in de stad (Spel.gebouwen.knalplein): hier vier je oud en nieuw. Plekken staan in eigen meters vanaf `MIDDEN`
## (niet gedraaid). Het feest zelf: Oudjaar (Spel.oudjaar). Tekenen: oudjaar_3d.gd en oudjaar_2d.gd.

const MIDDEN := Vector2(430.0, 876.0)
const VLOER := 4.1
const TERREIN := Rect2(-15.0, -20.0, 30.0, 38.0)
const PAD := Rect2(15.0, -15.0, 15.0, 5.0)            ## naar de straat in het oosten
const HEK_Y := 7.0                                   ## daarachter staat het vuurwerk
const GAT := 4.0                                     ## breedte van de opening in het hek
const KLOK := Vector2(0.0, 16.6)
const KRAAM := Rect2(-13.6, -8.0, 2.8, 5.0)
const TAFEL := Rect2(-8.0, -17.0, 6.0, 1.2)
const KOPEN := Vector2(-9.6, -5.5)                   ## hier koop je oliebollen
const ETEN := Vector2(-5.0, -14.6)                   ## en hier begint de wedstrijd
const KAREL := Vector2(3.4, 4.6)
const OLLIE := Vector2(-10.2, -3.2)
const DOZEN := [Vector2(-11.0, 10.0), Vector2(-4.2, 10.5), Vector2(4.2, 10.5), Vector2(11.0, 10.0), Vector2(-9.0, 14.5), Vector2(-3.8, 14.8), Vector2(3.8, 14.8), Vector2(9.0, 14.5)]
const PALEN := [Vector2(-14.2, -19.2), Vector2(14.2, -19.2), Vector2(-14.2, -6.0), Vector2(14.2, -6.0), Vector2(-14.2, 6.6), Vector2(14.2, 6.6)]
const GASTEN := [Vector2(-7.0, 3.0), Vector2(-4.6, 4.6), Vector2(-2.6, 2.2), Vector2(6.4, 3.8), Vector2(8.8, 4.8), Vector2(11.0, 2.8), Vector2(5.0, 0.4), Vector2(8.0, -1.0), Vector2(-6.4, -0.4), Vector2(1.2, -2.2)]
const LETTER := Color(0.45, 0.2, 0.75)


func _init(g: Gebouwen) -> void:
	_blok(g, KRAAM.get_center(), KRAAM.size, 2.9)
	_blok(g, TAFEL.get_center(), TAFEL.size, 0.8)
	_blok(g, KLOK, Vector2(3.0, 1.4), 9.0)
	for d: Vector2 in DOZEN:
		_blok(g, d, Vector2(1.2, 0.9), 0.7)
	for p: Vector2 in PALEN:
		_blok(g, p, Vector2(0.3, 0.3), 5.0)
	for h: Array in hekken():
		_blok(g, (h[0] + h[1]) * 0.5, Vector2(h[1].x - h[0].x, 0.2), 1.0)


func _blok(g: Gebouwen, p: Vector2, maat: Vector2, hoog: float) -> void:
	g._in_rooster(g._laag(plek(p), 0.0, maat, false, VLOER - 0.8, VLOER + hoog))


static func hekken() -> Array:
	return [[Vector2(-14.0, HEK_Y), Vector2(-GAT * 0.5, HEK_Y)], [Vector2(GAT * 0.5, HEK_Y), Vector2(14.0, HEK_Y)]]


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p


static func eigen(p: Vector2) -> Vector2:
	return p - MIDDEN


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	return TERREIN.grow(marge).has_point(p - MIDDEN) or PAD.grow(marge).has_point(p - MIDDEN)


## Vlak onder het plein (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 1200.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, 5.0, Vliegveld.buiten(TERREIN, eigen(p))))
