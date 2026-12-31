class_name Team
extends RefCounted
## De poppetjes waarmee je kunt spelen. Je begint met Turbo Tim; de anderen speel je vrij met een missie.
## Wat een talent doet, staat hieronder in de functies: de rest van het spel vraagt het aan Team.

signal gewisseld                    ## de speler is nu iemand anders

const LEDEN := {
	"tim": {"naam": "Turbo Tim", "talent": "Alleskunner en de beste coureur: auto's sturen strakker.", "extra": "",
		"huid": Color(0.93, 0.73, 0.58), "vorm": Vector3(1, 1, 1),
		"uiterlijk": {"haar": "593319", "shirt": "f2bf1a", "broek": "334d99", "kapsel": 0}},
	"pien": {"naam": "Pien Propeller", "talent": "Piloot: vliegtuigen en heli's vliegen sneller en sturen beter.", "extra": "pilotenbril",
		"huid": Color(0.72, 0.5, 0.36), "vorm": Vector3(0.95, 0.98, 0.95),
		"uiterlijk": {"haar": "26180f", "shirt": "6b4226", "broek": "b8a077", "kapsel": 1}},
	"kees": {"naam": "Kapitein Kees Kabeljauw", "talent": "Zeebonk: boten varen veel sneller.", "extra": "baard",
		"huid": Color(0.9, 0.66, 0.52), "vorm": Vector3(1.15, 1.0, 1.15),
		"uiterlijk": {"haar": "d9d9d9", "shirt": "1f3a73", "broek": "e6e6e0", "kapsel": 4}},
	"sanne": {"naam": "Sanne Slot", "talent": "Slotenmaker: geparkeerde auto's stelen merkt niemand, en kluizen gaan twee keer zo snel open.", "extra": "masker",
		"huid": Color(0.96, 0.8, 0.68), "vorm": Vector3(0.92, 0.96, 0.92),
		"uiterlijk": {"haar": "8033b3", "shirt": "1f1f24", "broek": "1f1f24", "kapsel": 1}},
	"bas": {"naam": "Bas Biceps", "talent": "Supersterk: rent harder en duwt auto's gewoon opzij.", "extra": "",
		"huid": Color(0.55, 0.37, 0.25), "vorm": Vector3(1.25, 1.08, 1.35),
		"uiterlijk": {"haar": "14120f", "shirt": "cc2626", "broek": "1a1a1f", "kapsel": 5}},
	"oma": {"naam": "Oma Snelvoet", "talent": "Niemand verdenkt oma: half zoveel sterren. Staat ze even stil, dan is ze overal verstopt.", "extra": "bril",
		"huid": Color(0.95, 0.8, 0.72), "vorm": Vector3(1.05, 0.88, 1.05),
		"uiterlijk": {"haar": "d1d1d9", "shirt": "b366a6", "broek": "7a5c8f", "kapsel": 3}},
}
const VERSTOP_TIJD := 1.5           ## zo lang moet oma stilstaan (s)

var wie := "tim"
var vrij := {"tim": true}
var _uiterlijk := {}                ## id -> wat je in de winkels veranderd hebt
var _spel: Spel
var _stil := 0.0


func _init(spel: Spel) -> void:
	_spel = spel


func naam(id: String) -> String:
	return LEDEN[id].naam


## Een nieuw poppetje met het uiterlijk van dit teamlid.
func maak(id: String) -> Poppetje:
	var d: Dictionary = LEDEN[id]
	var p := Poppetje.new()
	p.naam = d.naam
	p.huid = d.huid
	p.extra = d.extra
	p.vorm = d.vorm
	p.ren_basis = 8.0 if id == "bas" else 6.5
	p.zet_uiterlijk(_uiterlijk.get(id, d.uiterlijk))
	return p


## Wissel ter plekke van poppetje: de nieuwe staat (of zit) precies waar de oude was.
func wissel(id: String) -> bool:
	if not vrij.has(id) or id == wie:
		return false
	_uiterlijk[wie] = _spel.speler.uiterlijk()
	var oud := _spel.speler
	wie = id
	_spel.speler = maak(id)
	for veld in ["pos", "hoogte", "hoek", "zwemt", "in_lucht", "vz", "snelheid", "parachute", "badpak", "peil"]:
		_spel.speler.set(veld, oud.get(veld))
	_stil = 0.0
	gewisseld.emit()
	return true


func speel_vrij(id: String) -> void:
	vrij[id] = true


# ---------------------------------------------------------------- talenten

## Elke tik: de auto van de speler rijdt, vliegt of vaart zoals dit poppetje dat kan.
func tik(dt: float) -> void:
	var a := _spel.auto
	var rijdt := not _spel.te_voet
	a.stuur_talent = 1.12 if rijdt and wie == "tim" else 1.0
	a.vlieg_talent = 1.25 if rijdt and wie == "pien" else 1.0
	a.vaar_talent = 1.3 if rijdt and wie == "kees" else 1.0
	_stil = _stil + dt if _spel.te_voet and absf(_spel.speler.snelheid) < 0.2 else 0.0


## Oma valt overal weg in de menigte.
func onzichtbaar() -> bool:
	return wie == "oma" and _stil > VERSTOP_TIJD


func ster_factor() -> float:
	return 0.5 if wie == "oma" else 1.0


func steelt_stil() -> bool:
	return wie == "sanne"


func kraak_factor() -> float:
	return 2.0 if wie == "sanne" else 1.0


func is_sterk() -> bool:
	return wie == "bas"


# ---------------------------------------------------------------- opslaan

func bewaar() -> Dictionary:
	_uiterlijk[wie] = _spel.speler.uiterlijk()
	return {"wie": wie, "vrij": vrij.keys(), "uiterlijk": _uiterlijk.duplicate(true)}


## Oude vakken hebben alleen het uiterlijk van Tim.
func begin(d: Dictionary, oud_uiterlijk: Dictionary) -> void:
	vrij = {"tim": true}
	for id: String in d.get("vrij", []):
		if LEDEN.has(id):
			vrij[id] = true
	_uiterlijk = {}
	var looks: Dictionary = d.get("uiterlijk", {"tim": oud_uiterlijk} if not oud_uiterlijk.is_empty() else {})
	for id: String in looks:
		_uiterlijk[id] = looks[id]
	wie = str(d.get("wie", "tim"))
	if not vrij.has(wie):
		wie = "tim"
	_stil = 0.0
	_spel.speler = maak(wie)
