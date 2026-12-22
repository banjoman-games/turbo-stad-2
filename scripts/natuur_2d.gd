class_name Natuur2D
extends Node2D
## Bomen, struiken, bloemen en bankjes van bovenaf. Net als in 3D: per chunk en per soort één MultiMesh.
## De kruinen liggen boven de auto en worden doorzichtig als de auto eronder staat.
## De schaduwen zitten in `schaduw_laag`, die onder de auto hoort.

const SHADER := """
shader_type canvas_item;
uniform vec2 auto_pos;          // in pixels
global uniform float sneeuw_dek;
varying vec2 plek;

void vertex() {
	COLOR.rgb *= mix(vec3(1.0), INSTANCE_CUSTOM.rgb, COLOR.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.9, 0.93, 0.98), sneeuw_dek * 0.6);
	COLOR.a = 1.0;
	plek = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR.a = mix(0.3, 1.0, smoothstep(25.0, 55.0, distance(plek, auto_pos)));
}
"""

const BLAD := Color(1, 1, 1, 1)

var natuur: Natuur
var focus := Vector2.ZERO
var bereik := 100.0
var schaduw_laag := Node2D.new()
var _materiaal: ShaderMaterial
var _modellen: Array[Mesh] = []      ## per Soort
var _schaduw_model: Mesh
var _chunks := {}                    ## Vector2i -> Array[Node2D]
var _lader: ChunkLader


func start(n: Natuur) -> void:
	natuur = n
	_lader = ChunkLader.new(_reken, "natuur2d-chunk")
	schaduw_laag.name = "NatuurSchaduw"
	get_parent().add_child(schaduw_laag)
	var sh := Shader.new()
	sh.code = SHADER
	_materiaal = ShaderMaterial.new()
	_materiaal.shader = sh
	_modellen = [
		_kruin([Vector2(2.4, 0.62), Vector2(2.0, 0.85), Vector2(1.2, 1.1)], 9, 0.12),
		_kruin([Vector2(2.0, 0.6), Vector2(1.4, 0.85), Vector2(0.7, 1.2)], 8, 0.35),   # ster = den
		_kruin([Vector2(1.5, 0.65), Vector2(1.1, 0.95)], 7, 0.1),
		_bloemen(), _bank(),
		_kruin([Vector2(3.0, 0.7), Vector2(2.3, 0.95), Vector2(0.8, 0.6)], 8, 0.62),        # palm
		_cactus()]
	_schaduw_model = _vlakken([[_ster(Vector2.ZERO, 1.0, 10, 0.0), Color(0, 0, 0, 0.25)]])


func _exit_tree() -> void:
	if _lader:
		_lader.stop()


func zet_auto(p: Vector2) -> void:
	_materiaal.set_shader_parameter("auto_pos", p * Wereld2D.PX)


func _process(_dt: float) -> void:
	if natuur == null:
		return
	for c in _chunks.keys():
		if ChunkLader.afstand(c, focus) > bereik + 40.0:
			for node in _chunks[c]:
				node.queue_free()
			_chunks.erase(c)
	var te_doen := ChunkLader.rond(focus, bereik + 15.0).filter(func(c): return not _chunks.has(c))
	for k in _lader.werk_bij(te_doen):
		if not _chunks.has(k[0]):
			_plaats(k[0], k[1])


## Meteen alles wat in beeld is (bij het wisselen naar 2D).
func laad_alles() -> void:
	for c in ChunkLader.rond(focus, bereik):
		if not _chunks.has(c):
			_plaats(c, _reken(c))


## Per soort de getallen voor de MultiMesh (8 voor de plek, 4 voor de tint); als laatste de schaduwen.
func _reken(c: Vector2i) -> Array:
	var s := natuur.stuk(c)
	var uit := []
	for i in Natuur.Soort.size() + 1:
		uit.append(PackedFloat32Array())
	var px := Wereld2D.PX
	for i in s.pos.size():
		var soort := s.soort[i]
		var p := s.pos[i] * px
		var m := s.maat[i]
		var co := cos(s.draai[i]) * m
		var si := sin(s.draai[i]) * m
		var t := s.tint[i]
		uit[soort].append_array(PackedFloat32Array([co, -si, 0.0, p.x, si, co, 0.0, p.y, t.r, t.g, t.b, 1.0]))
		var straal: float = [2.3, 1.7, 1.5, 0.0, 0.0, 1.9, 0.6][soort] * m
		if straal > 0.0:
			var q := p + Grond2D.ZON * px * m * (1.0 if soort == Natuur.Soort.STRUIK else 2.6)
			uit[-1].append_array(PackedFloat32Array([straal, 0.0, 0.0, q.x, 0.0, straal, 0.0, q.y, 0.0, 0.0, 0.0, 0.0]))
	return uit


func _plaats(c: Vector2i, buffers: Array) -> void:
	var nodes: Array[Node2D] = []
	for soort in buffers.size():
		var buffer: PackedFloat32Array = buffers[soort]
		if buffer.is_empty():
			continue
		var schaduw := soort == buffers.size() - 1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_custom_data = true
		mm.mesh = _schaduw_model if schaduw else _modellen[soort]
		mm.instance_count = buffer.size() / 12
		mm.buffer = buffer
		var node := MultiMeshInstance2D.new()
		node.name = "Natuur_%d_%d_%d" % [c.x, c.y, soort]
		node.multimesh = mm
		if schaduw:
			schaduw_laag.add_child(node)
		else:
			node.material = _materiaal
			add_child(node)
		nodes.append(node)
	_chunks[c] = nodes


# ---------------------------------------------------------------- modellen (in meters, getekend in pixels)

## Een boomkruin: steeds kleinere, lichtere vlekken op elkaar, een beetje naar de zon geschoven.
## lagen: x = straal, y = helderheid.
func _kruin(lagen: Array, punten: int, deuk: float) -> Mesh:
	var vlakken := []
	for k in lagen.size():
		var f: float = lagen[k].y
		vlakken.append([_ster(Vector2.ZERO, lagen[k].x, punten, deuk, k * 0.4), Color(f, f, f, 1.0)])
	return _vlakken(vlakken)


func _bloemen() -> Mesh:
	var vlakken := [[_ster(Vector2.ZERO, 1.2, 8, 0.1), Color(0.22, 0.45, 0.18, 0.0)]]
	for i in 9:
		vlakken.append([_ster(Vector2.from_angle(i * 2.4) * (0.33 * sqrt(float(i))), 0.17, 5, 0.0), BLAD])
	return _vlakken(vlakken)


func _cactus() -> Mesh:
	var arm := PackedVector2Array([Vector2(-1.1, -0.18), Vector2(1.1, -0.18), Vector2(1.1, 0.18), Vector2(-1.1, 0.18)])
	return _vlakken([[arm, Color(0.7, 0.7, 0.7, 1.0)], [_ster(Vector2.ZERO, 0.45, 8, 0.15), BLAD],
			[_ster(Vector2(0.95, 0), 0.27, 6, 0.1), BLAD], [_ster(Vector2(-0.95, 0), 0.27, 6, 0.1), BLAD]])


func _bank() -> Mesh:
	var zit := PackedVector2Array([Vector2(-0.9, -0.25), Vector2(0.9, -0.25), Vector2(0.9, 0.25), Vector2(-0.9, 0.25)])
	var rug := PackedVector2Array([Vector2(-0.9, -0.35), Vector2(0.9, -0.35), Vector2(0.9, -0.2), Vector2(-0.9, -0.2)])
	return _vlakken([[zit, BLAD], [rug, Color(0.6, 0.6, 0.6, 1.0)]])


## Omtrek met uitstekende punten: deuk 0 = rond.
static func _ster(m: Vector2, straal: float, punten: int, deuk: float, draai := 0.0) -> PackedVector2Array:
	var uit := PackedVector2Array()
	for i in punten * 2:
		uit.append(m + Vector2.from_angle(draai + i * PI / punten) * straal * (1.0 - deuk * (i % 2)))
	return uit


## Een mesh van vlakken [omtrek, kleur], als waaiers vanuit het midden.
static func _vlakken(vlakken: Array) -> Mesh:
	var punten := PackedVector2Array()
	var kleuren := PackedColorArray()
	for v in vlakken:
		var omtrek: PackedVector2Array = v[0]
		var m := Vector2.ZERO
		for p in omtrek:
			m += p / omtrek.size()
		for i in omtrek.size():
			punten.append_array([m * Wereld2D.PX, omtrek[i] * Wereld2D.PX, omtrek[(i + 1) % omtrek.size()] * Wereld2D.PX])
			for t in 3:
				kleuren.append(v[1])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Grond2D._mesh_arrays(punten, kleuren))
	return mesh
