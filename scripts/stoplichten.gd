class_name Stoplichten
extends RefCounted
## Stoplichten bij de grote kruispunten in de stad (waar een hoofdweg langs komt).
## De armen van een kruispunt zijn verdeeld in twee groepen, die om de beurt groen hebben.

enum Kleur {GEEN, GROEN, ORANJE, ROOD}

const GROEN_TIJD := 9.0
const ORANJE_TIJD := 2.0
const LEEG_TIJD := 1.5              ## even alles rood, zodat het kruispunt leeg raakt
const HALF := GROEN_TIJD + ORANJE_TIJD + LEEG_TIJD

class Licht:
	## Eén paal: bij het eind van een rijstrook.
	var pad: Rijbanen.Pad
	var kruispunt: int
	var groep: int
	var pos: Vector2                ## van de paal, rechts van de rijstrook
	var hoek: float                 ## rijrichting van de auto's die ervoor wachten
	var streep: Vector2             ## midden van de stopstreep
	var breedte: float              ## van de rijstrook

var lichten: Array[Licht] = []
var tijd := 0.0
var _as := {}                       ## kruispunt -> hoek van groep 0
var _groep := {}                    ## Pad -> groep


func _init(wegen: Wegen, banen: Rijbanen) -> void:
	for k in wegen.kruispunten.size():
		if wegen.kruispunten[k].pos.distance_to(Terrein.STAD_MIDDEN) > Terrein.STAD_STRAAL:
			continue
		var armen := banen.stroken.filter(func(p): return p.naar == k)
		var hoofd := armen.filter(func(p): return wegen.wegen[p.weg].soort == Wegen.Soort.HOOFDWEG)
		if armen.size() < 3 or hoofd.is_empty():
			continue
		_as[k] = _richting(hoofd[0])
		for p: Rijbanen.Pad in armen:
			var l := Licht.new()
			l.pad = p
			l.kruispunt = k
			l.hoek = _richting(p)
			l.groep = _groep_van(k, l.hoek)
			l.breedte = wegen.wegen[p.weg].breedte * 0.5
			var voor := Vector2.from_angle(l.hoek)
			l.streep = p.punten[-1] + voor * 0.3
			l.pos = l.streep - voor.orthogonal() * (l.breedte * 0.5 + 0.7)
			_groep[p] = l.groep
			lichten.append(l)


static func _richting(p: Rijbanen.Pad) -> float:
	return (p.punten[-1] - p.punten[-3]).angle()


func _groep_van(k: int, hoek: float) -> int:
	return 0 if absf(cos(hoek - _as[k])) > 0.7 else 1


func heeft(k: int) -> bool:
	return _as.has(k)


## Welke kleur ziet iemand aan het eind van deze rijstrook?
func kleur(p: Rijbanen.Pad) -> Kleur:
	if not _groep.has(p):
		return Kleur.GEEN
	return _kleur(p.naar, _groep[p])


func _kleur(k: int, groep: int) -> Kleur:
	# Elk kruispunt loopt een beetje anders, anders springt de hele stad tegelijk op groen.
	var t := fposmod(tijd + k * 4.7 - groep * HALF, HALF * 2.0)
	if t < GROEN_TIJD:
		return Kleur.GROEN
	return Kleur.ORANJE if t < GROEN_TIJD + ORANJE_TIJD else Kleur.ROOD


## Mag een voetganger bij dit kruispunt in deze richting oversteken? Hij loopt mee met het verkeer
## dat groen heeft, en begint alleen als er nog genoeg tijd is.
func mag_lopen(k: int, richting: float) -> bool:
	var t := fposmod(tijd + k * 4.7 - _groep_van(k, richting) * HALF, HALF * 2.0)
	return t < GROEN_TIJD - 4.0


## Verandert alleen als er ergens een licht verspringt: dan hoeven de weergaven niet steeds bij te werken.
func stand() -> int:
	var som := 0
	for l in lichten:
		som = som * 3 % 1000003 + _kleur(l.kruispunt, l.groep)
	return som
