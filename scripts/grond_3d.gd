class_name Grond3D
extends Node3D
## De 3D-grond, opgedeeld in chunks van 64 x 64 m.
## Alleen chunks binnen de kijkafstand bestaan. Dichtbij is het raster fijn (2 m), ver weg grof (8 m).
## Een "rok" (strook naar beneden) langs de randen verbergt kieren tussen chunks met een ander raster.
##
## Het rekenwerk (hoogtes, punten, kleuren) gebeurt in achtergrond-threads, zodat het spel
## niet hapert. Alleen het maken van de mesh zelf gebeurt op de hoofdthread (dat is snel).

const MAX_TAKEN := 2              ## zoveel chunks tegelijk in de achtergrond
const LOD_MARGE := 20.0           ## voorkomt heen-en-weer wisselen van raster op de grens
const DIRECT_BINNEN := 160.0      ## bij laad_alles(): zo dichtbij meteen bouwen, de rest in de achtergrond
const ROK := 4.0

var terrein: Terrein
var focus := Vector2.ZERO       ## rond dit punt (de speler) worden chunks geladen
var _chunks := {}               ## Vector2i -> {"node": MeshInstance3D, "stap": int}
var _bezig := {}                ## Vector2i -> taak-id van chunks die nu in de achtergrond worden berekend
var _klaar := []                ## [Vector2i, stap, arrays] die klaar zijn om een mesh van te maken
var _slot := Mutex.new()
var _materiaal: StandardMaterial3D


func start(t: Terrein) -> void:
	terrein = t
	_materiaal = StandardMaterial3D.new()
	_materiaal.vertex_color_use_as_albedo = true
	_materiaal.roughness = 0.95
	_materiaal.cull_mode = BaseMaterial3D.CULL_DISABLED
	_maak_water()
	Instellingen.veranderd.connect(_pas_schaduw_toe)


## Bouw meteen wat dichtbij is (bij het starten of wisselen naar 3D); de rest komt in de achtergrond.
func laad_alles() -> void:
	for c in _nodig():
		var midden := Vector2((c.x + 0.5) * Terrein.CHUNK, (c.y + 0.5) * Terrein.CHUNK)
		if focus.distance_to(midden) < DIRECT_BINNEN and not _chunks.has(c):
			var stap := _stap_voor(focus.distance_to(midden), 0)
			_plaats_chunk(c, stap, _bouw_arrays(c, stap))


func _process(_dt: float) -> void:
	_werk_bij()


func _exit_tree() -> void:
	for id in _bezig.values():
		WorkerThreadPool.wait_for_task_completion(id)


## Rasterstap op basis van de afstand tot de speler. Met marge rond de grens, zodat een chunk
## niet steeds opnieuw gebouwd wordt als je er net op de grens langs rijdt.
func _stap_voor(afstand: float, huidig: int) -> int:
	for g in [[110.0, 2], [240.0, 4]]:
		var grens: float = g[0]
		if huidig != 0:
			grens += LOD_MARGE if huidig <= g[1] else -LOD_MARGE
		if afstand < grens:
			return g[1]
	return 8


## Welke chunks moeten er zijn, en met welke rasterstap.
func _nodig() -> Dictionary:
	var bereik := Instellingen.kijkafstand + Terrein.CHUNK
	var nodig := {}
	var c0 := Vector2i(int(focus.x) / Terrein.CHUNK, int(focus.y) / Terrein.CHUNK)
	var r := int(ceil(bereik / Terrein.CHUNK))
	for cy in range(maxi(0, c0.y - r), mini(Terrein.CHUNKS, c0.y + r + 1)):
		for cx in range(maxi(0, c0.x - r), mini(Terrein.CHUNKS, c0.x + r + 1)):
			var midden := Vector2((cx + 0.5) * Terrein.CHUNK, (cy + 0.5) * Terrein.CHUNK)
			var afstand := maxf(0.0, focus.distance_to(midden) - Terrein.CHUNK * 0.7)
			if afstand <= bereik:
				var c := Vector2i(cx, cy)
				nodig[c] = _stap_voor(afstand, _chunks[c].stap if _chunks.has(c) else 0)
	return nodig


func _werk_bij() -> void:
	var nodig := _nodig()

	# Weg met chunks die te ver weg zijn.
	for c in _chunks.keys():
		if not nodig.has(c):
			_chunks[c].node.queue_free()
			_chunks.erase(c)

	# Klaar in de achtergrond? Dan de mesh maken (als hij nog nodig is).
	_slot.lock()
	var klaar := _klaar
	_klaar = []
	_slot.unlock()
	for k in klaar:
		WorkerThreadPool.wait_for_task_completion(_bezig[k[0]])
		_bezig.erase(k[0])
		if nodig.get(k[0], -1) == k[1]:
			_plaats_chunk(k[0], k[1], k[2])

	# Nieuwe taken starten, dichtstbijzijnde eerst.
	if _bezig.size() >= MAX_TAKEN:
		return
	var c0 := Vector2(focus / Terrein.CHUNK)
	var te_doen := []
	for c in nodig:
		if not _bezig.has(c) and (not _chunks.has(c) or _chunks[c].stap != nodig[c]):
			te_doen.append(c)
	te_doen.sort_custom(func(a, b): return Vector2(a).distance_squared_to(c0) < Vector2(b).distance_squared_to(c0))
	for c: Vector2i in te_doen.slice(0, MAX_TAKEN - _bezig.size()):
		var stap: int = nodig[c]
		_bezig[c] = WorkerThreadPool.add_task(_bereken_in_achtergrond.bind(c, stap), false, "grond-chunk")


## Draait in een achtergrond-thread: geen nodes aanraken!
func _bereken_in_achtergrond(c: Vector2i, stap: int) -> void:
	var arrays := _bouw_arrays(c, stap)
	_slot.lock()
	_klaar.append([c, stap, arrays])
	_slot.unlock()


func _plaats_chunk(c: Vector2i, stap: int, arrays: Array) -> void:
	if _chunks.has(c):
		_chunks[c].node.queue_free()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _materiaal)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.name = "Chunk_%d_%d" % [c.x, c.y]
	node.cast_shadow = _schaduw_stand()
	add_child(node)
	_chunks[c] = {"node": node, "stap": stap}


## De grond werpt alleen op Hoog zelf schaduw (heuvels op elkaar); dat is duur.
func _schaduw_stand() -> GeometryInstance3D.ShadowCastingSetting:
	if Instellingen.kwaliteit == Instellingen.Kwaliteit.HOOG:
		return GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _pas_schaduw_toe() -> void:
	for c in _chunks:
		_chunks[c].node.cast_shadow = _schaduw_stand()


## Rekent de punten, normalen, kleuren en driehoeken van een chunk uit. Veilig in een thread.
func _bouw_arrays(c: Vector2i, stap: int) -> Array:
	var h := terrein.chunk_hoogtes(c)
	var n := Terrein.CHUNK + 1
	var x0 := float(c.x * Terrein.CHUNK)
	var y0 := float(c.y * Terrein.CHUNK)
	var k := Terrein.CHUNK / stap + 1      # punten per rij

	var punten := PackedVector3Array()
	var normalen := PackedVector3Array()
	var kleuren := PackedColorArray()
	var indices := PackedInt32Array()

	# Voor de normalen kijken we een stap opzij; aan de rand van de chunk vragen we het Terrein.
	for jj in k:
		for ii in k:
			var i := ii * stap
			var j := jj * stap
			var y: float = h[j * n + i]
			var hr: float = h[j * n + i + stap] if i + stap < n else terrein.hoogte(Vector2(x0 + i + stap, y0 + j))
			var hl: float = h[j * n + i - stap] if i >= stap else terrein.hoogte(Vector2(x0 + i - stap, y0 + j))
			var ho: float = h[(j + stap) * n + i] if j + stap < n else terrein.hoogte(Vector2(x0 + i, y0 + j + stap))
			var hb: float = h[(j - stap) * n + i] if j >= stap else terrein.hoogte(Vector2(x0 + i, y0 + j - stap))
			var dx := hr - hl
			var dy := ho - hb
			punten.append(Vector3(x0 + i, y, y0 + j))
			normalen.append(Vector3(-dx, 2.0 * stap, -dy).normalized())
			kleuren.append(Terrein.kleur(y, Vector2(dx, dy).length() / (2.0 * stap)))

	for jj in k - 1:
		for ii in k - 1:
			var a := jj * k + ii
			indices.append_array([a, a + 1, a + k, a + 1, a + k + 1, a + k])

	# Rok langs de vier randen.
	var randen := [[], [], [], []]
	for t in k:
		randen[0].append(t)                    # boven
		randen[1].append((k - 1) * k + t)      # onder
		randen[2].append(t * k)                # links
		randen[3].append(t * k + k - 1)        # rechts
	for rand in randen:
		var begin := punten.size()
		for idx in rand:
			punten.append(punten[idx] - Vector3(0, ROK, 0))
			normalen.append(normalen[idx])
			kleuren.append(kleuren[idx])
		for t in rand.size() - 1:
			indices.append_array([rand[t], rand[t + 1], begin + t, rand[t + 1], begin + t + 1, begin + t])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = punten
	arrays[Mesh.ARRAY_NORMAL] = normalen
	arrays[Mesh.ARRAY_COLOR] = kleuren
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## Eén groot watervlak op hoogte 0 (zee en meer), een beetje doorzichtig.
func _maak_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(Terrein.GROOTTE * 3.0, Terrein.GROOTTE * 3.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.4, 0.6, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.15
	mat.metallic_specular = 0.8
	plane.material = mat
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.name = "Water"
	water.position = Vector3(Terrein.GROOTTE * 0.5, Terrein.WATER, Terrein.GROOTTE * 0.5)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
