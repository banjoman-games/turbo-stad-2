class_name Vliegveld
extends RefCounted
## Het vliegveld van Havermouthaven: waar alles ligt. De grond is hier helemaal vlak (zie Terrein).
## Beide weergaven tekenen dezelfde vlakken (baan, strepen, landingsplekken).

const VLAK := Rect2(2150, 835, 145, 370)          ## vlakke grond
const PLATFORM := Rect2(2200, 876, 92, 264)       ## beton
const BAAN := Rect2(2163, 850, 24, 340)           ## startbaan, van noord naar zuid
const HOOGTE := Terrein.HAVEN_HOOGTE
const TERMINAL := Vector2(2279, 1005)
const TOREN := Vector2(2279, 958)
const HANGARS: Array[Rect2] = [Rect2(2265, 901, 22, 28), Rect2(2256, 1055, 31, 36)]     ## open aan de westkant
const HANGAR_PLEKKEN: Array[Vector2] = [Vector2(2276, 908.5), Vector2(2276, 921.5)]        ## sportvliegtuigjes in de eerste hangar
const PASSAGIER_PLEKKEN: Array[Vector2] = [Vector2(2222, 893), Vector2(2222, 1123), Vector2(2271, 1073)]   ## de laatste staat in de grote hangar
const VLIEGTUIG_PLEKKEN: Array[Vector2] = [Vector2(2226, 975), Vector2(2226, 1000), Vector2(2226, 1025)]
const HELI_PLEKKEN: Array[Vector2] = [Vector2(2222, 920), Vector2(2222, 1085)]

const ASFALT := Color(0.2, 0.2, 0.22)
const WIT := Color(0.92, 0.92, 0.9)
const GEEL := Color(0.95, 0.75, 0.15)


## Alle platte vlakken: [Rect2, kleur, laag]. Een hogere laag ligt bovenop.
static func vlakken() -> Array:
	var uit := []
	for y: float in [880.0, 1000.0, 1140.0]:                      # taxibanen naar het platform
		uit.append([Rect2(BAAN.end.x - 1.0, y - 6.0, PLATFORM.position.x - BAAN.end.x + 3.0, 12.0), ASFALT, 0])
	uit.append([Hekken.OPRIT, ASFALT, 0])      # oprit van de poort
	uit.append_array(baan_vlakken(BAAN))
	for p in HELI_PLEKKEN:
		uit.append_array(heli_vlakken(p))
	return uit


## Een startbaan van noord naar zuid, met alle strepen.
static func baan_vlakken(baan: Rect2) -> Array:
	var uit := [[baan, ASFALT, 1]]
	var midden := baan.get_center().x
	var y := baan.position.y + 40.0
	while y < baan.end.y - 45.0:                                  # middenstreep
		uit.append([Rect2(midden - 0.4, y, 0.8, 12.0), WIT, 2])
		y += 22.0
	for x: float in [baan.position.x + 0.8, baan.end.x - 1.3]:    # randen
		uit.append([Rect2(x, baan.position.y, 0.5, baan.size.y), WIT, 2])
	for i in 8:                                                   # de "zebra" aan beide uiteinden
		var x := baan.position.x + 3.0 + i * 2.4
		for y0: float in [baan.position.y + 5.0, baan.end.y - 21.0]:
			uit.append([Rect2(x, y0, 1.2, 16.0), WIT, 2])
	return uit


## Een landingsplek met een gele rand en een H.
static func heli_vlakken(p: Vector2) -> Array:
	var uit := [[Rect2(p - Vector2(7, 7), Vector2(14, 14)), GEEL, 1]]
	uit.append([Rect2(p - Vector2(6.4, 6.4), Vector2(12.8, 12.8)), ASFALT, 2])
	for r in [Rect2(p + Vector2(-2.6, -3.5), Vector2(1.2, 7.0)), Rect2(p + Vector2(1.4, -3.5), Vector2(1.2, 7.0)),
			Rect2(p + Vector2(-1.6, -0.6), Vector2(3.2, 1.2))]:
		uit.append([r, WIT, 3])
	return uit


## 1 = op het betonnen platform. (Staat ook in de shader van Grond2D.)
static func beton(p: Vector2) -> float:
	return 1.0 - clampf(buiten(PLATFORM, p) / 3.0, 0.0, 1.0)


## Hoe ver ligt p buiten de rechthoek? 0 = erin.
static func buiten(r: Rect2, p: Vector2) -> float:
	return (r.position - p).max(p - r.end).max(Vector2.ZERO).length()
