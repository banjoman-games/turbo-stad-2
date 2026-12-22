class_name ChunkLader
extends RefCounted
## Rekent chunks uit in achtergrond-threads. `reken` krijgt een Vector2i en geeft de gegevens terug
## (geen nodes aanraken!). Roep elk beeldje werk_bij() aan: die geeft wat er klaar is.

const MAX_TAKEN := 2

var _reken: Callable
var _naam: String
var _bezig := {}              ## Vector2i -> taak-id
var _klaar := []              ## [Vector2i, gegevens]
var _slot := Mutex.new()


func _init(reken: Callable, naam: String) -> void:
	_reken = reken
	_naam = naam


## `te_doen`: chunks die nog nodig zijn, belangrijkste eerst. Geeft een lijst [chunk, gegevens].
func werk_bij(te_doen: Array) -> Array:
	_slot.lock()
	var klaar := _klaar
	_klaar = []
	_slot.unlock()
	for k in klaar:
		WorkerThreadPool.wait_for_task_completion(_bezig[k[0]])
		_bezig.erase(k[0])
	for c: Vector2i in te_doen:
		if _bezig.size() >= MAX_TAKEN:
			break
		if not _bezig.has(c) and not klaar.any(func(k): return k[0] == c):
			_bezig[c] = WorkerThreadPool.add_task(_taak.bind(c), false, _naam)
	return klaar


func _taak(c: Vector2i) -> void:
	var gegevens: Variant = _reken.call(c)
	_slot.lock()
	_klaar.append([c, gegevens])
	_slot.unlock()


## Aanroepen in _exit_tree.
func stop() -> void:
	for id in _bezig.values():
		WorkerThreadPool.wait_for_task_completion(id)
	_bezig.clear()


## De chunks binnen `straal` meter van p, dichtstbij eerst.
static func rond(p: Vector2, straal: float) -> Array[Vector2i]:
	var uit: Array[Vector2i] = []
	var r := ceili(straal / Terrein.CHUNK)
	var c0 := Vector2i(floori(p.x / Terrein.CHUNK), floori(p.y / Terrein.CHUNK))
	for cy in range(maxi(0, c0.y - r), mini(Terrein.CHUNKS, c0.y + r + 1)):
		for cx in range(maxi(0, c0.x - r), mini(Terrein.CHUNKS_X, c0.x + r + 1)):
			if afstand(Vector2i(cx, cy), p) < straal:
				uit.append(Vector2i(cx, cy))
	uit.sort_custom(func(a, b): return afstand(a, p) < afstand(b, p))
	return uit


## Afstand van p tot de rand van een chunk (0 = erin).
static func afstand(c: Vector2i, p: Vector2) -> float:
	var hoek := Vector2(c * Terrein.CHUNK)
	return p.distance_to(p.clamp(hoek, hoek + Vector2.ONE * Terrein.CHUNK))
