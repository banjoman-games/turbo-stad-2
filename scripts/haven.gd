class_name Haven
extends RefCounted
## De haven van Containerdam (kade, kranen, vrachtschip) en alle steigers waar bootjes liggen.

const KADE := Rect2(1790, 1330, 220, 72)          ## vlak beton; de zuidkant ligt aan het water
const KADE_HOOGTE := 2.3
const BEKKEN := Rect2(1790, 1406, 220, 60)        ## diep water voor de kade
const DIEPTE := -7.0
const SCHIP := Vector2(1935, 1411.5)
const KRANEN: Array[float] = [1905.0, 1960.0]     ## x van de kranen
const HELI := Vector2(1860, 1384)               ## de helikopter van Havenmeester Hijs
const STEIGER_HOOGTE := 1.2
const STEIGER_BREEDTE := 3.0

class Steiger:
	var naam: String
	var begin: Vector2          ## op het land
	var eind: Vector2           ## in diep water


## Het landschap bij de kade: vlak, met een steile rand naar het water.
static func hoogte(p: Vector2, h: float) -> float:
	var land := lerpf(KADE_HOOGTE, h, smoothstep(0.0, 25.0, Vliegveld.buiten(KADE, p)))
	var zee := lerpf(DIEPTE, h, smoothstep(0.0, 20.0, Vliegveld.buiten(BEKKEN, p)))
	return lerpf(land, zee, clampf((p.y - KADE.end.y) / (BEKKEN.position.y - KADE.end.y), 0.0, 1.0))


static func beton(p: Vector2) -> float:
	return 1.0 - clampf(Vliegveld.buiten(KADE, p) / 3.0, 0.0, 1.0)


## De steigers zoeken zelf de kust op: vanuit een punt op het land lopen we naar zee.
static func maak_steigers(terrein: Terrein) -> Array[Steiger]:
	var uit: Array[Steiger] = []
	var kade := Steiger.new()
	kade.naam = "Haven"
	kade.begin = Vector2(1815, KADE.end.y)
	kade.eind = kade.begin + Vector2(0, 30)
	uit.append(kade)
	for s in [["Verstopwoud", Vector2(880, 1360), Vector2(0.19, 0.98)], ["Palmpje", Eilanden.PALMPJE, Vector2(0.25, -1.0)],
			["Hete Hoed", Eilanden.HOED, Vector2(0.0, -1.0)]]:
		var richting: Vector2 = (s[2] as Vector2).normalized()
		var p: Vector2 = s[1]
		while terrein.ruw(p) > 0.0:                 # tot voorbij de waterkant
			p += richting * 2.0
		var steiger := Steiger.new()
		steiger.naam = s[0]
		steiger.eind = p
		while terrein.ruw(steiger.eind) > -4.0:
			steiger.eind += richting * 2.0
		steiger.eind += richting * 8.0
		while terrein.ruw(p) < 1.05:                # en terug tot op het strand
			p -= richting
		steiger.begin = p
		uit.append(steiger)
	return uit


## Waar liggen de bootjes? Twee per steiger: [plek, hoek].
static func ligplaatsen(s: Steiger) -> Array:
	var langs := (s.eind - s.begin).normalized()
	var p := s.eind - langs * 5.0
	var opzij := langs.orthogonal() * (STEIGER_BREEDTE * 0.5 + 1.8)
	return [[p + opzij, langs.angle()], [p - opzij, langs.angle()]]
