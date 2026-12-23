class_name Eilanden
extends RefCounted
## De eilanden in de zuidelijke zee: Palmpje (tropisch), Hete Hoed (vulkaan) en een geheim eiland.
## Hier staan de plekken en de vorm; Terrein, Natuur, Gebouwen en de weergaven gebruiken ze.

const PALMPJE := Vector2(640, 2010)
const PALMPJE_STRAAL := 230.0
const HOED := Vector2(1640, 2090)
const HOED_STRAAL := 330.0
const KRATER := 34.0                 ## van het midden tot de kraterrand (m)
const LAVA_STRAAL := 19.0
const LAVA_HOOGTE := 63.5
const GEHEIM := Vector2(2370, 2300)
const GEHEIM_STRAAL := 95.0
const GEHEIM_NAAM := "Nergenshuizen"


## De hoogte van de eilanden op p; ruis en detail zijn -1..1.
static func hoogte(p: Vector2, ruis: float, detail: float) -> float:
	var h := Terrein.ZEEBODEM
	var r := p.distance_to(PALMPJE)
	if r < PALMPJE_STRAAL * 1.4:
		h = maxf(h, _laag(r / PALMPJE_STRAAL + ruis * 0.3, 9.0, detail))
	r = p.distance_to(GEHEIM)
	if r < GEHEIM_STRAAL * 1.4:
		h = maxf(h, _laag(r / GEHEIM_STRAAL + ruis * 0.25, 7.0, detail))
	r = p.distance_to(HOED)
	if r < HOED_STRAAL * 1.4:
		var land := 1.0 - smoothstep(0.82, 0.98, r / HOED_STRAAL + ruis * 0.2)
		var berg := 1.6 + 92.0 * pow(maxf(0.0, 1.0 - r / 285.0), 1.25) + detail * 2.5 * smoothstep(40.0, 90.0, r) * (1.0 - smoothstep(200.0, 270.0, r))
		if r < KRATER:
			berg = lerpf(LAVA_HOOGTE - 1.5, berg, smoothstep(LAVA_STRAAL * 0.8, KRATER, r))
		h = maxf(h, Kraak.vlak(p, lerpf(Terrein.ZEEBODEM, berg, land)))
	return h


## Een laag eiland: breed strand met een groene bult in het midden.
static func _laag(d: float, top: float, detail: float) -> float:
	var land := 1.0 - smoothstep(0.8, 0.97, d)
	return lerpf(Terrein.ZEEBODEM, 1.25 + top * pow(maxf(0.0, 1.0 - d * 1.25), 1.3) + detail * 0.3, land)


## 1 = zwart vulkaangesteente. (Staat ook in de shader van Grond2D.)
static func gesteente(p: Vector2) -> float:
	return maxf(1.0 - smoothstep(HOED_STRAAL * 0.45, HOED_STRAAL * 0.75, p.distance_to(HOED)), 1.0 - smoothstep(0.0, 9.0, Vliegveld.buiten(Kraak.TERRAS, p)))


## Is hier lava? (h = hoe hoog je bent)
static func is_lava(p: Vector2, h: float) -> bool:
	return h < LAVA_HOOGTE + 0.3 and p.distance_squared_to(HOED) < LAVA_STRAAL * LAVA_STRAAL


## De naam van het eiland bij p, of "".
static func naam(p: Vector2) -> String:
	if p.distance_to(PALMPJE) < PALMPJE_STRAAL * 1.1:
		return "Palmpje"
	if p.distance_to(HOED) < HOED_STRAAL * 1.1:
		return "Hete Hoed"
	if p.distance_to(GEHEIM) < GEHEIM_STRAAL * 1.1:
		return GEHEIM_NAAM
	return ""
