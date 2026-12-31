class_name Dierentuin
extends RefCounted
## Dierentuin De Beestenboel in Verstopwoud: wat waar staat (Gebouwen.dierentuin). Plekken staan in "eigen" meters:
## het midden is (0, 0) en de weg ligt aan de +y-kant. De dieren en bezoekers: Verblijven. Ontsnapte dieren vangen:
## Dierendienst. Tekenen: dierentuin_3d.gd en dierentuin_2d.gd.

const MIDDEN := Vector2(524.2, 1256.9)
const HOEK := -0.2632
const VLOER := 5.6
const TERREIN := Rect2(-46.0, -33.0, 92.0, 66.0)
const PAD := Rect2(-4.0, 32.5, 8.0, 12.0)            ## van de weg naar de poort
const POORT := 31.5                                  ## y van de boog met de naam erop
const POORT_IN := Vector2(0.0, 27.0)
const HEK := 1.3                                     ## zo hoog zijn de hekken (m)

const HOUT := Color(0.5, 0.34, 0.2)
const TEGELS := Color(0.74, 0.68, 0.56)
const ZAND := Color(0.82, 0.72, 0.48)
const GRAS := Color(0.42, 0.62, 0.28)
const IJS := Color(0.86, 0.93, 0.97)
const WATER := Color(0.25, 0.55, 0.8)
const ROTS := Color(0.55, 0.52, 0.48)
const BLAD := Color(0.25, 0.5, 0.2)
const LETTER := Color(0.6, 0.33, 0.08)                ## de O op de kaart

## Elk verblijf: naam, soort, plek, aantal dieren, grond, waar je ze voert (`voer`) en wat er dan kan gebeuren.
const HOKKEN := [
	{"naam": "olifanten", "bord": "OLIFANTEN", "soort": Dieren.Soort.OLIFANT, "plek": Rect2(-44, -31, 30, 26), "aantal": 3, "grond": ZAND, "voer": Vector2(-29, -3.2),
		"grap": ["De olifant pakt de pinda. En je broodje. En je tas", "SPROEI! Nu ben je nat. De olifant lacht met zijn oren", "Hij onthoudt je gezicht. Voor altijd"]},
	{"naam": "giraffen", "bord": "GIRAFFEN", "soort": Dieren.Soort.GIRAF, "plek": Rect2(-12, -31, 24, 22), "aantal": 2, "grond": GRAS, "voer": Vector2(0, -7.2),
		"grap": ["De giraf eet het blaadje. En daarna je kapsel", "Een tong van een halve meter. In je oor", "Hoe is het weer daarboven? De giraf knikt: goed"]},
	{"naam": "leeuwen", "bord": "LEEUWEN", "soort": Dieren.Soort.LEEUW, "plek": Rect2(14, -31, 30, 26), "aantal": 3, "grond": ZAND, "voer": Vector2(29, -3.2),
		"grap": ["De leeuw eet een biefstuk. Van tofu, zegt het bord", "Hij gaapt. Je kunt zijn ontbijt nog zien", "Hij spint als een kat. Een kat van tweehonderd kilo"]},
	{"naam": "pinguïns", "bord": "PINGUÏNS", "soort": Dieren.Soort.PINGUIN, "plek": Rect2(-44, 8, 20, 16), "aantal": 6, "grond": IJS, "voer": Vector2(-34, 6.2),
		"grap": ["Eén visje, zes pinguïns. Dat wordt ruzie", "Ze staan netjes in de rij. Netter dan bij Shitea", "Een pinguïn buigt. Heel deftig, in zijn nette pak"]},
	{"naam": "apen", "bord": "APEN", "soort": Dieren.Soort.AAP, "plek": Rect2(24, 8, 20, 16), "aantal": 4, "grond": GRAS, "voer": Vector2(34, 6.2),
		"grap": ["De aap geeft jou een banaan. Wie voert hier wie?", "Hij doet precies na wat jij doet. Hou op! Hou op!", "BONK! Een bananenschil op je hoofd. Raak"]}]
const ROTSEN := [[Rect2(33, -29, 7, 5), 1.3], [Rect2(35, -28, 3.5, 3), 2.1], [Rect2(-43, 19, 5, 4), 1.0], [Rect2(-42, -30, 5, 3.5), 1.5]]
const VIJVERS := [Rect2(-36, 13, 10, 9), Rect2(-24, -29, 8, 6)]
const BOMEN := [Vector2(-7, -26), Vector2(7, -27), Vector2(18, -10), Vector2(-40, -9), Vector2(-18, 27), Vector2(18, 27), Vector2(-14, 14), Vector2(14, 14)]
const KLIMREK := Rect2(29, 13, 10, 6)                ## van de apen


func _init(g: Gebouwen) -> void:
	for h: Array in hekken():
		g._in_rooster(g._laag(plek((h[0] + h[1]) * 0.5), HOEK + (h[1] - h[0]).angle(), Vector2(h[0].distance_to(h[1]), 0.3), false, VLOER - 0.8, VLOER + HEK))
	for r: Array in ROTSEN:
		g._in_rooster(g._laag(plek(r[0].get_center()), HOEK, r[0].size, false, VLOER - 0.8, VLOER + r[1]))
	for b in BOMEN:
		g._in_rooster(g._laag(plek(b), HOEK, Vector2(0.7, 0.7), false, VLOER - 0.8, VLOER + 5.0))
	for x: float in [-5.0, 5.0]:
		g._in_rooster(g._laag(plek(Vector2(x, POORT)), HOEK, Vector2(0.9, 0.9), false, VLOER - 0.8, VLOER + 5.0))


## Alle hekken: [van, naar].
static func hekken() -> Array:
	var uit := []
	for h: Dictionary in HOKKEN:
		var r: Rect2 = h.plek
		var o := r.position
		var e := r.end
		uit.append_array([[o, Vector2(e.x, o.y)], [Vector2(e.x, o.y), e], [e, Vector2(o.x, e.y)], [Vector2(o.x, e.y), o]])
	uit.append_array([[Vector2(-45, POORT), Vector2(-5.4, POORT)], [Vector2(5.4, POORT), Vector2(45, POORT)]])
	return uit


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	if p.distance_squared_to(MIDDEN) > 4900.0:
		return false
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or PAD.grow(marge).has_point(q)


## De grond is vlak en loopt eromheen vloeiend over in het landschap (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 4900.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, 9.0, Vliegveld.buiten(TERREIN, eigen(p))))


## p (wereld) blijft binnen dit verblijf.
static func klem(p: Vector2, hok: int) -> Vector2:
	var r: Rect2 = (HOKKEN[hok].plek as Rect2).grow(-1.2)
	return plek(eigen(p).clamp(r.position, r.end))


## Tegels, zand, ijs en water, zoals Vliegveld.vlakken(): [Rect2, kleur, laag].
static func vlakken() -> Array:
	var uit := [[Rect2(-45, -5, 90, 13), TEGELS, 0], [Rect2(-12, -9, 24, 4), TEGELS, 0], [Rect2(-6, 8, 12, 24.5), TEGELS, 0]]
	for h: Dictionary in HOKKEN:
		uit.append([h.plek, h.grond, 1])
		uit.append([Rect2(h.voer - Vector2(2.0, 0.8), Vector2(4.0, 1.6)), Color(0.95, 0.8, 0.3), 1])
	for v: Rect2 in VIJVERS:
		uit.append([v.grow(0.5), ROTS, 2])
		uit.append([v, WATER, 3])
	return uit
