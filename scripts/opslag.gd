class_name Opslag
extends RefCounted
## De drie opslagvakken: user://vak_1.json t/m vak_3.json. Wat erin komt, bepaalt Spel.bewaar().

const AANTAL := 3


static func _pad(vak: int) -> String:
	return "user://vak_%d.json" % vak


## De inhoud van een vak, of {} als het leeg (of kapot) is.
static func lees(vak: int) -> Dictionary:
	if not FileAccess.file_exists(_pad(vak)):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(_pad(vak)))
	return d if d is Dictionary else {}


## Eerst naar een tijdelijk bestand: valt de stroom uit, dan is het oude vak er nog.
static func schrijf(vak: int, gegevens: Dictionary) -> bool:
	var tijdelijk := _pad(vak) + ".nieuw"
	var f := FileAccess.open(tijdelijk, FileAccess.WRITE)
	if f == null:
		return false
	gegevens["bewaard_op"] = Time.get_unix_time_from_system()
	f.store_string(JSON.stringify(gegevens, "\t"))
	f.close()
	return DirAccess.rename_absolute(tijdelijk, _pad(vak)) == OK


## Het vak dat het laatst bewaard is, of 0.
static func laatste() -> int:
	var beste := 0
	var tijd := 0.0
	for vak in range(1, AANTAL + 1):
		var t: float = lees(vak).get("bewaard_op", 0.0)
		if t > tijd:
			tijd = t
			beste = vak
	return beste


static func omschrijving(vak: int) -> String:
	var d := lees(vak)
	if d.is_empty():
		return "Vak %d: leeg" % vak
	var min_totaal := int(d.get("speeltijd", 0.0)) / 60
	return "Vak %d: %s, %d:%02d uur gespeeld" % [vak, d.get("gebied", "?"), min_totaal / 60, min_totaal % 60]
