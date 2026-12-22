class_name Gebieden
extends RefCounted
## De gebieden van Turbo Stad met hun namen.

## [naam, plek op de grote kaart]
const LIJST := [
	["Hoogbouwhausen", Vector2(620, 790)],
	["Rijtjesdorp", Vector2(400, 700)],
	["Villa Vervelingen", Vector2(840, 900)],
	["Mount Puf", Vector2(1030, 330)],
	["Meer van Minder", Vector2(1165, 620)],
	["Boskop-Bibber", Vector2(400, 360)],
	["Verstopwoud", Vector2(560, 1260)],
	["Niksveld", Vector2(1190, 1010)],
	["Containerdam", Vector2(1760, 1090)],
	["Havermouthaven", Vector2(2210, 720)],
	["Palmpje", Eilanden.PALMPJE],
	["Hete Hoed", Vector2(1640, 2220)],
]


## In welk gebied ligt p?
static func naam(p: Vector2) -> String:
	if VerreLanden.van(p) != VerreLanden.Land.THUIS:
		return VerreLanden.naam(p)
	var stad := p.distance_to(Terrein.STAD_MIDDEN)
	if stad < Gebouwen.FLATS:
		return "Hoogbouwhausen"
	if stad < Terrein.STAD_STRAAL:
		return "Rijtjesdorp" if p.x < Terrein.STAD_MIDDEN.x else "Villa Vervelingen"
	if p.distance_to(Terrein.MEER_MIDDEN) < 150.0:
		return "Meer van Minder"
	if p.distance_to(Terrein.BERG_MIDDEN) < 330.0:
		return "Mount Puf"
	if p.y > Terrein.EILAND:
		var eiland := Eilanden.naam(p)
		return eiland if eiland else "Grote Plas"
	if p.x > 1480.0:
		return "Havermouthaven" if p.x > 2080.0 else "Containerdam"
	var r := p - Vector2(768, 768)
	if r.x > 180.0 and r.y > -200.0:
		return "Niksveld"
	return "Verstopwoud" if r.y > 0.0 else "Boskop-Bibber"
