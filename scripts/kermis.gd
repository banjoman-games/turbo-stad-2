class_name Kermis
extends RefCounted
## De kermis bij Niksveld, langs de weg tussen de stad en de haven: wat waar staat (Gebouwen.kermis).
## Plekken staan in "eigen" meters: het midden van het terrein is (0, 0) en de weg ligt aan de +y-kant.
## Het spelen zelf zit in Attracties (Spel.attracties). Tekenen: kermis_3d.gd en kermis_2d.gd.

const MIDDEN := Vector2(1103.2, 768.5)
const HOEK := -0.0767
const VLOER := 9.7
const TERREIN := Rect2(-31.0, -23.0, 62.0, 46.0)     ## hier is de grond vlak en groeit niets
const VELD := Rect2(-67.0, -13.0, 36.5, 27.0)         ## en ernaast het veld van de Show Time
const PAD := Rect2(-4.0, 22.5, 8.0, 10.0)            ## van de weg naar de poort
const POORT := 21.0                                  ## y van de boog met KERMIS erop

const RAD := Vector2(-14.0, -12.0)                   ## midden van het reuzenrad
const RAD_STRAAL := 14.0
const RAD_AS := 17.2                                 ## zo hoog zit de as
const BAKJES := 12
const HANGT := 2.2                                   ## de vloer van een bakje, onder het punt waar het hangt
const RAD_IN := Vector2(-14.0, -6.5)                 ## hier stap je in

const BAAN := Rect2(5.0, -20.0, 24.0, 16.0)          ## de botsauto's
const BAAN_IN := Vector2(17.0, -1.8)

const SCHIET := Rect2(-30.0, 5.0, 4.0, 10.0)         ## de schiettent, open naar +x
const SCHIET_IN := Vector2(-24.8, 10.0)
const SPIN := Rect2(24.0, 5.0, 4.0, 6.0)             ## suikerspin, open naar -x
const SPIN_IN := Vector2(22.8, 8.0)

const SPOOK := Rect2(10.0, 13.4, 14.0, 8.6)          ## het spookhuis, de voorkant kijkt naar -x (Spookrit)
const SPOOK_IN := Vector2(7.2, 15.6)
const SPOOK_UIT := Vector2(7.4, 19.8)

const SHOW := Vector2(-49.0, -1.0)                   ## de Show Time: een slinger met een draaiende schijf
const SHOW_AS := 16.5                                ## zo hoog zit de as
const SHOW_ARM := 13.0                               ## van de as tot de schijf
const SHOW_STRAAL := 3.4                             ## van het midden van de schijf tot de stoelen
const SHOW_HEK := Rect2(-57.0, -7.5, 16.0, 13.0)
const SHOW_IN := Vector2(-49.0, 7.4)
const STOELEN := 24                                  ## zes groepjes van vier

const TAFELS: Array[Vector2] = [Vector2(12, 12), Vector2(-10, 9), Vector2(8, 5)]

const ROOD := Color(0.87, 0.16, 0.16)
const GEEL := Color(1.0, 0.8, 0.15)
const BLAUW := Color(0.15, 0.4, 0.85)
const ROZE := Color(0.98, 0.5, 0.75)
const WIT := Color(0.95, 0.94, 0.9)
const TEGELS := Color(0.72, 0.65, 0.52)
const BAANVLOER := Color(0.25, 0.27, 0.32)
const LETTER := Color(0.8, 0.15, 0.45)               ## de R op de kaart
const KLEUREN: Array[Color] = [ROOD, GEEL, BLAUW, Color(0.2, 0.7, 0.35), Color(0.6, 0.3, 0.8), Color(1.0, 0.5, 0.1), ROZE]


func _init(g: Gebouwen) -> void:
	for m in muren():
		var r: Rect2 = m[0]
		g._in_rooster(g._laag(plek(r.get_center()), HOEK, r.size, false, VLOER - 0.6 + m[1], VLOER + m[2]))


## Waar je tegenaan botst: [Rect2, onder, boven].
static func muren() -> Array:
	var b := BAAN
	var uit := [[SPOOK, 0.0, 8.0], [SCHIET, 0.0, 3.2], [SPIN, 0.0, 3.0],
		[Rect2(b.position.x - 0.4, b.position.y - 0.4, b.size.x + 0.8, 0.4), 0.0, 0.7],
		[Rect2(b.position.x - 0.4, b.end.y, b.size.x + 0.8, 0.4), 0.0, 0.7],
		[Rect2(b.position.x - 0.4, b.position.y, 0.4, b.size.y), 0.0, 0.7],
		[Rect2(b.end.x, b.position.y, 0.4, b.size.y), 0.0, 0.7]]
	for v in voeten():
		uit.append([Rect2(v - Vector2(0.4, 0.4), Vector2(0.8, 0.8)), 0.0, 3.0])
	var s := SHOW_HEK
	uit.append_array([[Rect2(s.position, Vector2(s.size.x, 0.3)), 0.0, 1.1], [Rect2(s.position.x, s.end.y - 0.3, s.size.x, 0.3), 0.0, 1.1],
		[Rect2(s.position, Vector2(0.3, s.size.y)), 0.0, 1.1], [Rect2(s.end.x - 0.3, s.position.y, 0.3, s.size.y), 0.0, 1.1],
		[Rect2(SHOW.x - 9.0, -10.2, 18.0, 0.8), 0.0, 9.0]])
	for t in TAFELS:
		uit.append([Rect2(t - Vector2(0.6, 0.6), Vector2(1.2, 1.2)), 0.0, 0.8])
	for x: float in [-5.0, 5.0]:
		uit.append([Rect2(x - 0.3, POORT - 0.3, 0.6, 0.6), 0.0, 6.0])
	return uit


## De vier poten van het reuzenrad.
static func voeten() -> Array[Vector2]:
	return [RAD + Vector2(-6.0, -2.6), RAD + Vector2(6.0, -2.6), RAD + Vector2(-6.0, 2.6), RAD + Vector2(6.0, 2.6)]


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	if p.distance_squared_to(MIDDEN) > 7000.0:
		return false
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or VELD.grow(marge).has_point(q) or PAD.grow(marge).has_point(q)


## De grond is vlak en loopt eromheen vloeiend over in het landschap (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 7000.0:
		return h
	var q := eigen(p)
	return lerpf(VLOER, h, smoothstep(0.0, 9.0, minf(Vliegveld.buiten(TERREIN, q), Vliegveld.buiten(VELD, q))))


## Waar een bakje nu hangt: (x, y in eigen meters, hoogte van zijn vloer boven de grond). hoek 0 = onderaan.
static func bakje(hoek: float) -> Vector3:
	return Vector3(RAD.x + sin(hoek) * RAD_STRAAL, RAD.y, RAD_AS - cos(hoek) * RAD_STRAAL - HANGT)


## Een stoel van de Show Time in eigen meters (x, hoogte boven de grond, y). Je kijkt naar buiten (+x van de stoel).
static func stoel(slinger: float, draai: float, i: int) -> Transform3D:
	var schijf := Transform3D(Basis(Vector3.BACK, slinger), Vector3(SHOW.x, SHOW_AS, SHOW.y)) * Transform3D(Basis(Vector3.UP, draai), Vector3(0, -SHOW_ARM, 0))
	return schijf * Transform3D(Basis(Vector3.UP, stoel_hoek(i)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(SHOW_STRAAL, -1.7, 0))


static func stoel_hoek(i: int) -> float:
	return (i / 4) * TAU / 6.0 + (i % 4 - 1.5) * 0.225


## Tegels en strepen, zoals Vliegveld.vlakken(): [Rect2, kleur, laag].
static func vlakken() -> Array:
	var uit := [[TERREIN.grow(-1.0), TEGELS, 0], [BAAN, BAANVLOER, 1],
		[Rect2(VELD.position + Vector2.ONE, VELD.size - Vector2(0.5, 2.0)), TEGELS, 0], [SHOW_HEK, BAANVLOER, 1], [Rect2(SHOW_IN - Vector2(3.0, 1.0), Vector2(6.0, 2.0)), GEEL, 1]]
	for i in 11:                                             # een gestreepte loper van de poort naar het midden
		uit.append([Rect2(-2.0, 0.0 + i * 2.0, 4.0, 1.0), ROOD if i % 2 else WIT, 1])
	uit.append([Rect2(RAD_IN - Vector2(3.0, 1.0), Vector2(6.0, 2.0)), GEEL, 1])
	uit.append([Rect2(BAAN_IN - Vector2(2.0, 1.0), Vector2(4.0, 2.0)), GEEL, 1])
	uit.append([Rect2(SCHIET_IN - Vector2(0.8, 3.0), Vector2(1.6, 6.0)), GEEL, 1])
	uit.append([Rect2(SPOOK_IN - Vector2(0.8, 1.4), Vector2(1.6, 2.8)), GEEL, 1])
	uit.append([Rect2(SPIN_IN - Vector2(0.8, 2.0), Vector2(1.6, 4.0)), GEEL, 1])
	return uit
