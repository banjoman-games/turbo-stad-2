class_name VerreLanden
extends RefCounted
## De verre landen, waar je met een ticket heen vliegt: Brrrland (sneeuw) en Zandbak (woestijn).
## Ze liggen ver ten oosten van de gewone kaart, met zee ertussen die je niet over kunt.
## Beide hebben dezelfde plattegrond (Zandbak gespiegeld): "lokaal" is in meters vanaf het midden.

enum Land {THUIS, BRRRLAND, ZANDBAK}
const NAMEN := ["Turbo Stad", "Brrrland", "Zandbak"]
const LANDEN: Array[int] = [Land.BRRRLAND, Land.ZANDBAK]

const GEBIED: Array[Rect2] = [Rect2(0, 0, 2560, 2560), Rect2(3200, 0, 1024, 1024), Rect2(3200, 1536, 1024, 1024)]
const STRAAL := 440.0
const TICKET := 349                    ## heen; de terugreis is gratis, dus je kunt nooit vast komen te zitten

# Lokale plekken
const VLAK := Rect2(-346, -125, 140, 250)      ## het vliegveld: helemaal vlak
const PLATFORM := Rect2(-308, -60, 60, 120)
const BAAN := Rect2(-338, -110, 24, 220)
const TERMINAL := Vector2(-244, 0)
const TERMINAL_MAAT := Vector2(14, 36)
const TOREN := Vector2(-244, -34)
const VLIEGTUIG_PLEK := Vector2(-288, 30)
const HELI_PLEK := Vector2(-288, -30)
const DORP := Vector2(-25, 65)
const DORP_STRAAL := 95.0
const BERG := Vector2(110, -130)               ## Brrrland: de berg. Zandbak: de piramides
const MEER := Vector2(165, 70)                 ## Brrrland: bevroren. Zandbak: de oase
const IJS_STRAAL := 60.0
const IJS_HOOGTE := 1.6
const HOOGTE := Vliegveld.HOOGTE


## In welk land ligt p?
static func van(p: Vector2) -> int:
	if p.x < 2880.0:
		return Land.THUIS
	return Land.BRRRLAND if p.y < 1280.0 else Land.ZANDBAK


static func midden(land: int) -> Vector2:
	return GEBIED[land].get_center()


static func plek(land: int, lokaal: Vector2) -> Vector2:
	return midden(land) + (Vector2(lokaal.x, -lokaal.y) if land == Land.ZANDBAK else lokaal)


static func _lokaal(land: int, p: Vector2) -> Vector2:
	var q := p - midden(land)
	return Vector2(q.x, -q.y) if land == Land.ZANDBAK else q


## Een lokale rechthoek op de kaart (ze zijn boven en onder gelijk, dus spiegelen hoeft niet).
static func vlak(land: int, r: Rect2) -> Rect2:
	return Rect2(r.position + midden(land), r.size)


## Hier sta je als je uit het vliegtuig komt, en hier zit de ticketbalie.
static func balie(land: int) -> Vector2:
	if land == Land.THUIS:
		return Vliegveld.TERMINAL + Vector2(10.6, -12)
	return plek(land, TERMINAL + Vector2(TERMINAL_MAAT.x * 0.5 + 1.6, 0))


static func aankomst(land: int) -> Vector2:
	return balie(land) + Vector2(4, 0)


static func in_dorp(p: Vector2, marge := 0.0) -> bool:
	var land := van(p)
	return land != Land.THUIS and p.distance_to(plek(land, DORP)) < DORP_STRAAL + marge


static func op_vliegveld(p: Vector2) -> bool:
	var land := van(p)
	return land != Land.THUIS and vlak(land, VLAK).has_point(p)


## Het bevroren meer: hier heb je bijna geen grip.
static func op_ijs(p: Vector2) -> bool:
	return van(p) == Land.BRRRLAND and p.distance_squared_to(plek(Land.BRRRLAND, MEER)) < IJS_STRAAL * IJS_STRAAL


static func naam(p: Vector2) -> String:
	var land := van(p)
	var brrr := land == Land.BRRRLAND
	if brrr and Skipiste.op_terrein(p, 1.0):
		return "De Blauwe Bil"
	if in_dorp(p, 15.0):
		return "Iglodorp" if brrr else "Schepdorp"
	var q := _lokaal(land, p)
	if VLAK.has_point(q):
		return "Luchthaven Bibberdam" if brrr else "Luchthaven Zandkorrel"
	if q.distance_to(MEER) < 85.0:
		return "Het Glibbermeer" if brrr else "Oase De Natte Voet"
	if q.distance_to(BERG) < 125.0:
		return "De Snotterhorn" if brrr else "De Puntige Drie"
	return NAMEN[land]


## De hoogte op p. kust, heuvel en detail zijn ruis van -1..1 (zie Terrein).
static func hoogte(p: Vector2, kust: float, heuvel: float, detail: float) -> float:
	var land := van(p)
	var q := _lokaal(land, p)
	var d := q.length() / STRAAL + kust * 0.2
	var droog := 1.0 - smoothstep(0.86, 0.99, d)
	var h: float
	var r_berg := q.distance_to(BERG)
	var r_meer := q.distance_to(MEER)
	if land == Land.BRRRLAND:
		var n := (heuvel + 1.0) * 0.5
		h = 3.0 + n * n * 18.0 + detail * 1.2 + 66.0 * pow(maxf(0.0, 1.0 - r_berg / 185.0), 1.25)
	else:
		h = 3.0 + pow(1.0 - absf(heuvel), 3.0) * 13.0 + detail * 0.8      # duinen met een scherpe rug
		h = lerpf(6.0, h, smoothstep(75.0, 125.0, r_berg))
	h = lerpf(4.5, h, smoothstep(DORP_STRAAL * 0.8, DORP_STRAAL * 1.5, q.distance_to(DORP)))
	if land == Land.BRRRLAND:
		h = lerpf(IJS_HOOGTE, maxf(h, 2.4), smoothstep(IJS_STRAAL, IJS_STRAAL + 45.0, r_meer))
	else:
		h = lerpf(-3.0, h, smoothstep(22.0, 90.0, r_meer + kust * 14.0))
	h = lerpf(h, 1.2, smoothstep(0.74, 0.86, d))
	h = lerpf(Terrein.ZEEBODEM, h, droog)
	return lerpf(HOOGTE, h, smoothstep(0.0, 45.0, Vliegveld.buiten(VLAK, q)))


## De kleur van de grond. (Staat ook in de shader van Grond2D.) Alpha 0 = hier blijft geen sneeuw liggen.
static func kleur(p: Vector2, h: float, steil: float) -> Color:
	var land := van(p)
	var q := _lokaal(land, p)
	if h < 0.0:
		return Color(0.76, 0.7, 0.5).lerp(Color(0.45, 0.42, 0.33), clampf(-h / 4.0, 0.0, 1.0))
	var beton := 1.0 - clampf(Vliegveld.buiten(PLATFORM, q) / 3.0, 0.0, 1.0)
	var c: Color
	if land == Land.BRRRLAND:
		if q.distance_to(MEER) < IJS_STRAAL + 1.0:
			return Color(0.58, 0.79, 0.9, 0.0)
		c = Color(0.8, 0.85, 0.92).lerp(Color(0.42, 0.45, 0.52), clampf((steil - 0.65) * 2.5, 0.0, 1.0))
	else:
		c = Color(0.88, 0.75, 0.49).lerp(Color(0.8, 0.61, 0.36), clampf((h - 4.0) / 14.0, 0.0, 1.0))
		c = c.lerp(Color(0.4, 0.6, 0.27), (1.0 - smoothstep(75.0, 105.0, q.distance_to(MEER))) * smoothstep(0.6, 1.4, h))
		c = c.lerp(Color(0.68, 0.48, 0.3), clampf((steil - 0.65) * 2.5, 0.0, 1.0))
	return c.lerp(Terrein.BETON, beton)


## De startbaan en de landingsplek, net als Vliegveld.vlakken().
static func vlakken(land: int) -> Array:
	var b := vlak(land, BAAN)
	var uit := Vliegveld.baan_vlakken(b)
	uit.append([Rect2(b.end.x - 1.0, midden(land).y - 6.0, PLATFORM.position.x - BAAN.end.x + 3.0, 12.0), Vliegveld.ASFALT, 0])
	uit.append_array(Vliegveld.heli_vlakken(plek(land, HELI_PLEK)))
	return uit
