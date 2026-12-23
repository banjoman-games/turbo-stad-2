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
var _materiaal: ShaderMaterial
var _verre_grond: Array[MeshInstance3D] = []    ## per land (zie VerreLanden)
var _ver_materiaal := ShaderMaterial.new()
var _geladen_straal := 0.0      ## tot deze afstand zijn alle chunks er; daarbuiten de verre grond tonen

const VER_STAP := 32.0
const SHADER := """
shader_type spatial;
render_mode cull_disabled;
global uniform float sneeuw_dek;
global uniform float nat;
varying float wit;
void vertex() {
	// Sneeuw blijft liggen waar het vlak genoeg is, en niet op het water.
	wit = smoothstep(0.55, 0.85, NORMAL.y) * smoothstep(0.0, 0.8, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y) * COLOR.a;   // alpha 0 = ijs
}
void fragment() {
	ALBEDO = mix(COLOR.rgb * (1.0 - 0.22 * nat), vec3(0.82, 0.87, 0.94), wit * sneeuw_dek * 0.92);
	ROUGHNESS = 0.95;
}
"""
const VER_SHADER := """
shader_type spatial;
// De verre grond: alleen zichtbaar buiten het gebied waar de echte chunks liggen.
uniform vec2 focus;
uniform float straal;
global uniform float sneeuw_dek;
global uniform float nat;
varying vec2 wereld;
varying float wit;
void vertex() {
	wit = smoothstep(0.55, 0.85, NORMAL.y) * smoothstep(0.0, 0.8, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y) * COLOR.a;
	wereld = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	if (distance(wereld, focus) < straal) {
		discard;
	}
	ALBEDO = mix(COLOR.rgb * (1.0 - 0.22 * nat), vec3(0.82, 0.87, 0.94), wit * sneeuw_dek * 0.92);
	ROUGHNESS = 0.95;
}
"""


func start(t: Terrein) -> void:
	terrein = t
	var sh := Shader.new()
	sh.code = SHADER
	_materiaal = ShaderMaterial.new()
	_materiaal.shader = sh
	_maak_water()
	var sh_ver := Shader.new()
	sh_ver.code = VER_SHADER
	_ver_materiaal.shader = sh_ver
	for gebied in VerreLanden.GEBIED:
		_maak_verre_grond(gebied)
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
	_ver_materiaal.set_shader_parameter("focus", focus)
	_ver_materiaal.set_shader_parameter("straal", _geladen_straal)
	for land in _verre_grond.size():
		_verre_grond[land].visible = land == VerreLanden.van(focus)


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


var _weg_in_chunk := {}

func _heeft_weg(c: Vector2i) -> bool:
	if not _weg_in_chunk.has(c):
		_weg_in_chunk[c] = terrein.wegen != null and terrein.wegen.raakt(Rect2(Vector2(c * Terrein.CHUNK), Vector2.ONE * Terrein.CHUNK))
	return _weg_in_chunk[c]


## Welke chunks moeten er zijn, en met welke rasterstap.
func _nodig() -> Dictionary:
	var bereik := Instellingen.detail_afstand
	var nodig := {}
	var c0 := Vector2i(int(focus.x) / Terrein.CHUNK, int(focus.y) / Terrein.CHUNK)
	var r := int(ceil(bereik / Terrein.CHUNK))
	for cy in range(maxi(0, c0.y - r), mini(Terrein.CHUNKS, c0.y + r + 1)):
		for cx in range(maxi(0, c0.x - r), mini(Terrein.CHUNKS_X, c0.x + r + 1)):
			var midden := Vector2((cx + 0.5) * Terrein.CHUNK, (cy + 0.5) * Terrein.CHUNK)
			var afstand := maxf(0.0, focus.distance_to(midden) - Terrein.CHUNK * 0.7)
			if afstand <= bereik:
				var c := Vector2i(cx, cy)
				var stap := _stap_voor(afstand, _chunks[c].stap if _chunks.has(c) else 0)
				# Met een weg erin nooit grover dan 4 m, anders "mist" het landschap de weg.
				if stap > 4 and _heeft_weg(c):
					stap = 4
				nodig[c] = stap
	return nodig


## Alle chunks nalopen kost bijna 2 ms: alleen als je een stukje verder bent of als er iets veranderd is.
var _nodig_nu := {}
var _nodig_bij := Vector2.INF

func _werk_bij() -> void:
	if focus.distance_to(_nodig_bij) > 4.0:
		_nodig_nu = _nodig()
		_nodig_bij = focus
	elif _bezig.is_empty():
		return
	var nodig := _nodig_nu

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

	# Tot waar is alles geladen? Daarbuiten vult de verre grond de gaten.
	_geladen_straal = Instellingen.detail_afstand
	for c in nodig:
		if not _chunks.has(c):
			var midden := Vector2((c.x + 0.5) * Terrein.CHUNK, (c.y + 0.5) * Terrein.CHUNK)
			_geladen_straal = minf(_geladen_straal, focus.distance_to(midden) - Terrein.CHUNK * 0.75)
	_geladen_straal = maxf(_geladen_straal - Terrein.CHUNK * 0.25, 0.0)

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
	_nodig_bij = Vector2.INF


## De grond werpt alleen op Hoog zelf schaduw (heuvels op elkaar); dat is duur.
func _schaduw_stand() -> GeometryInstance3D.ShadowCastingSetting:
	if Instellingen.kwaliteit == Instellingen.Kwaliteit.HOOG:
		return GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _pas_schaduw_toe() -> void:
	_nodig_bij = Vector2.INF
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
			kleuren.append(Terrein.kleur_op(Vector2(x0 + i, y0 + j), y, Vector2(dx, dy).length() / (2.0 * stap)))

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


## Eén grof model van een heel land (een punt per 32 m), iets lager dan de echte grond.
## Daardoor is het eiland altijd heel tot aan de horizon, ook buiten de geladen chunks.
func _maak_verre_grond(gebied: Rect2) -> void:
	var k := int(gebied.size.x / VER_STAP) + 1
	var punten := PackedVector3Array()
	var normalen := PackedVector3Array()
	var kleuren := PackedColorArray()
	var indices := PackedInt32Array()
	var h := PackedFloat32Array()
	h.resize(k * k)
	for j in k:
		for i in k:
			h[j * k + i] = terrein.ruw(gebied.position + Vector2(i, j) * VER_STAP)
	for j in k:
		for i in k:
			var y := h[j * k + i]
			var dx := h[j * k + mini(i + 1, k - 1)] - h[j * k + maxi(i - 1, 0)]
			var dy := h[mini(j + 1, k - 1) * k + i] - h[maxi(j - 1, 0) * k + i]
			punten.append(Vector3(gebied.position.x + i * VER_STAP, y - 1.0, gebied.position.y + j * VER_STAP))
			normalen.append(Vector3(-dx, 2.0 * VER_STAP, -dy).normalized())
			kleuren.append(Terrein.kleur_op(gebied.position + Vector2(i, j) * VER_STAP, y, Vector2(dx, dy).length() / (2.0 * VER_STAP)))
	for j in k - 1:
		for i in k - 1:
			var a := j * k + i
			indices.append_array([a, a + 1, a + k, a + 1, a + k + 1, a + k])
	# Rondom nog een brede rand zeebodem, anders zie je vanuit de lucht waar de kaart ophoudt.
	var begin := punten.size()
	for r in [gebied, gebied.grow(1600.0)]:
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			punten.append(Vector3(p.x, Terrein.ZEEBODEM - 1.0, p.y))
			normalen.append(Vector3.UP)
			kleuren.append(Terrein.kleur(Terrein.ZEEBODEM, 0.0))
	for i in 4:
		var j := (i + 1) % 4
		indices.append_array([begin + i, begin + 4 + i, begin + 4 + j, begin + i, begin + 4 + j, begin + j])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = punten
	arrays[Mesh.ARRAY_NORMAL] = normalen
	arrays[Mesh.ARRAY_COLOR] = kleuren
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = "VerreGrond%d" % _verre_grond.size()
	node.mesh = mesh
	node.material_override = _ver_materiaal
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_verre_grond.append(node)


## Eén groot watervlak op hoogte 0 (zee en meer), een beetje doorzichtig.
func _maak_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(Terrein.GROOTTE * 4.0, Terrein.GROOTTE * 3.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.4, 0.6, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.15
	mat.metallic_specular = 0.8
	plane.material = mat
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.name = "Water"
	water.position = Vector3(Terrein.BREED * 0.5, Terrein.WATER, Terrein.GROOTTE * 0.5)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
