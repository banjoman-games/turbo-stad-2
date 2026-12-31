class_name Camping
extends RefCounted
## Camping De Natte Slaapzak aan het Meer van Minder: wat waar staat (Gebouwen.camping). Plekken staan in "eigen" meters:
## het midden is (0, 0), het meer ligt aan de -y-kant (het westen) en de weg aan de +y-kant. Het spelen zelf: Kamperen
## (Spel.kamperen). Tekenen: camping_3d.gd en camping_2d.gd.

const MIDDEN := Vector2(1243.0, 628.0)
const HOEK := -PI * 0.5
const VLOER := 1.5
const TERREIN := Rect2(-18.0, -12.0, 36.0, 24.0)
const PAD := Rect2(-1.6, 12.0, 3.2, 29.0)            ## door de heuvelrug heen naar de weg
const WEG_HOOG := 6.35                               ## zo hoog ligt de weg daar

const GRAS := Color(0.4, 0.6, 0.28)
const ZAND := Color(0.84, 0.75, 0.52)
const HOUT := Color(0.52, 0.36, 0.21)
const PADKLEUR := Color(0.7, 0.6, 0.42)
const ORANJE := Color(0.95, 0.5, 0.12)
const WIT := Color(0.95, 0.94, 0.9)
const LETTER := Color(0.13, 0.5, 0.25)               ## de Δ op de kaart
const TENTEN := [Color(0.9, 0.3, 0.2), Color(0.2, 0.55, 0.85), Color(0.95, 0.72, 0.15)]

const STEIGER := Rect2(3.0, -30.0, 2.4, 18.6)
const VISPLEK := Vector2(4.2, -28.8)
const DOBBER := Vector2(7.6, -33.2)                   ## schuin rechts, anders sta je er met je rug voor
const VUUR := Vector2(-0.5, -4.0)
const BANKEN := [Vector2(-3.1, -4.0), Vector2(2.1, -4.0), Vector2(-0.5, -1.4)]      ## boomstammen rond het vuur
const PLEKKEN := [Vector2(-12.5, -6.5), Vector2(-12.5, 1.0), Vector2(8.5, 7.6)]      ## hier mag jouw tent
const BUREN := [Vector2(12.5, -7.0), Vector2(-12.5, 8.6)]      ## tenten die er al staan
const CARAVAN := Vector2(13.5, 1.0)
const HUTJE := Rect2(-7.6, 7.6, 4.2, 3.2)             ## van de campingbaas
const BAAS := Vector2(-2.9, 7.4)
const WC := Rect2(14.6, 8.6, 1.6, 1.6)
const WC_IN := Vector2(15.4, 7.7)
const TAFEL := Vector2(6.0, 1.6)
const VISBORD := Vector2(1.9, -11.0)


func _init(g: Gebouwen) -> void:
	var s := g._laag(plek(STEIGER.get_center()), HOEK, STEIGER.size, false, VLOER - 0.35, VLOER + 0.06)
	g._in_rooster(s)
	_blok(g, HUTJE.get_center(), HUTJE.size, 2.9)
	_blok(g, WC.get_center(), WC.size, 2.5)
	_blok(g, CARAVAN, Vector2(2.4, 5.2), 2.5)
	for b: Vector2 in BUREN:
		_blok(g, b, Vector2(2.2, 2.8), 1.5)
	_blok(g, TAFEL, Vector2(2.0, 0.9), 0.75)
	_blok(g, VUUR, Vector2(1.0, 1.0), 0.4)
	for b: Vector2 in BANKEN:
		_blok(g, b, bank_maat(b), 0.42)
	for h: Array in hekken():
		_blok(g, (h[0] + h[1]) * 0.5, Vector2(absf(h[1].x - h[0].x) + 0.15, absf(h[1].y - h[0].y) + 0.15), 0.9)


func _blok(g: Gebouwen, p: Vector2, maat: Vector2, hoog: float) -> void:
	g._in_rooster(g._laag(plek(p), HOEK, maat, false, VLOER - 0.8, VLOER + hoog))


static func bank_maat(b: Vector2) -> Vector2:
	return Vector2(0.45, 2.2) if absf(b.y - VUUR.y) < 0.5 else Vector2(2.2, 0.45)


## Een hekje aan de kant van de weg, met een gat voor het pad.
static func hekken() -> Array:
	return [[Vector2(-17.5, 11.7), Vector2(-2.2, 11.7)], [Vector2(2.2, 11.7), Vector2(17.5, 11.7)]]


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	if p.distance_squared_to(MIDDEN) > 2700.0:
		return false
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or PAD.grow(marge).has_point(q)


## Een vlak stuk bij het water, en een geul door de heuvelrug voor het pad (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 2700.0:
		return h
	var q := eigen(p)
	var breed := lerpf(6.0, 14.0, clampf((q.y + 12.0) / 10.0, 0.0, 1.0))      # bij het water loopt de oever snel af
	h = lerpf(VLOER, h, smoothstep(0.0, breed, Vliegveld.buiten(TERREIN, q)))
	var helling := lerpf(VLOER, WEG_HOOG, smoothstep(0.0, 1.0, clampf((q.y - PAD.position.y) / PAD.size.y, 0.0, 1.0)))
	return lerpf(helling, h, smoothstep(0.5, 7.0, Vliegveld.buiten(PAD, q)))


## Zoals Vliegveld.vlakken(): [Rect2, kleur, laag].
static func vlakken() -> Array:
	var uit := [[TERREIN, GRAS, 0], [Rect2(-18, -12, 36, 2.6), ZAND, 1], [Rect2(-1.6, -1.0, 3.2, 13.0), PADKLEUR, 1], [Rect2(3.0, -9.6, 2.4, 9.2), PADKLEUR, 1], [Rect2(-1.6, -1.0, 7.0, 1.6), PADKLEUR, 1],
		[Rect2(VUUR - Vector2(1.5, 1.5), Vector2(3, 3)), ZAND.darkened(0.12), 2]]
	for p: Vector2 in PLEKKEN:
		uit.append([Rect2(p - Vector2(2.0, 2.2), Vector2(4.0, 4.4)), GRAS.lightened(0.12), 1])
	return uit
