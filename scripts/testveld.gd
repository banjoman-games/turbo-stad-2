class_name Testveld
extends RefCounted
## Het testveld voor stap 1: een rondweg met een plein in het midden.
## Alleen gegevens; Wereld2D en Wereld3D tekenen het allebei op basis hiervan.
## Vanaf stap 3 komt hier een echte stad voor in de plaats.

const VELD := Rect2(0, 0, 240, 160)          ## binnen dit gebied blijf je (meters)
const WEG_BREEDTE := 12.0
const START_POS := Vector2(60, 26)
const START_HOEK := 0.0

## Asfalt: de rondweg, twee verbindingswegen en het plein.
const ASFALT: Array[Rect2] = [
	Rect2(20, 20, 200, 12),     # boven
	Rect2(20, 128, 200, 12),    # onder
	Rect2(20, 20, 12, 120),     # links
	Rect2(208, 20, 12, 120),    # rechts
	Rect2(32, 74, 38, 12),      # verbinding links
	Rect2(170, 74, 38, 12),     # verbinding rechts
	Rect2(70, 55, 100, 50),     # plein
]

const KLEUR_GRAS := Color(0.36, 0.6, 0.27)
const KLEUR_ASFALT := Color(0.28, 0.29, 0.31)
const KLEUR_LIJN := Color(0.95, 0.95, 0.9)
const KLEUR_PION := Color(1.0, 0.45, 0.05)
const KLEUR_HEK := Color(0.55, 0.55, 0.58)


## Witte streepjes in het midden van de rondweg. Elk streepje is [begin, eind].
static func streepjes() -> Array:
	var uit := []
	var hoeken := [Vector2(26, 26), Vector2(214, 26), Vector2(214, 134), Vector2(26, 134)]
	for i in 4:
		var a: Vector2 = hoeken[i]
		var b: Vector2 = hoeken[(i + 1) % 4]
		var lengte := a.distance_to(b)
		var r := (b - a) / lengte
		var d := 8.0
		while d + 3.0 < lengte - 8.0:
			uit.append([a + r * d, a + r * (d + 3.0)])
			d += 6.0
	return uit


## Pionnen voor een slalom op het plein, plus een rij langs de rand.
static func pionnen() -> Array[Vector2]:
	var uit: Array[Vector2] = []
	for i in 8:
		uit.append(Vector2(82 + i * 11, 80 + (4 if i % 2 == 0 else -4)))
	for i in 10:
		uit.append(Vector2(75 + i * 10, 58))
		uit.append(Vector2(75 + i * 10, 102))
	return uit
