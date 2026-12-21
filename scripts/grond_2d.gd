class_name Grond2D
extends Node2D
## De 2D-grond in chunks. Elke chunk is een kleine "hoogteplaat" (65 x 65 hoogtes) die de videokaart
## met een shader inkleurt: kleur naar hoogte, schaduw aan de kant van de heuvel weg van de zon,
## en hoogtelijnen om de 5 meter (zoals op een wandelkaart).

const MAX_TAKEN := 2      ## zoveel chunks tegelijk in de achtergrond (hoogtes uitrekenen)

const SHADER := """
shader_type canvas_item;
// Hoogte zit in het rode kanaal van de textuur (in meters). Houd de kleuren gelijk aan Terrein.kleur().
uniform float lijn_afstand = 5.0;

vec3 grond_kleur(float h, float steil) {
	vec3 c;
	if (h < 1.8) {
		c = vec3(0.86, 0.8, 0.58);
	} else {
		c = mix(vec3(0.36, 0.58, 0.26), vec3(0.24, 0.42, 0.2), clamp((h - 10.0) / 50.0, 0.0, 1.0));
	}
	c = mix(c, vec3(0.5, 0.47, 0.42), clamp((steil - 0.75) * 2.5, 0.0, 1.0));
	c = mix(c, vec3(0.62, 0.62, 0.6), clamp((h - 70.0) / 15.0, 0.0, 1.0));
	return c;
}

void fragment() {
	vec2 t = TEXTURE_PIXEL_SIZE;
	float h = texture(TEXTURE, UV).r;
	float hx = texture(TEXTURE, UV + vec2(t.x, 0.0)).r - texture(TEXTURE, UV - vec2(t.x, 0.0)).r;
	float hy = texture(TEXTURE, UV + vec2(0.0, t.y)).r - texture(TEXTURE, UV - vec2(0.0, t.y)).r;
	vec3 c;
	if (h < 0.0) {
		// water: dieper = donkerder, ondiep bij de kust lichter
		c = mix(vec3(0.3, 0.62, 0.75), vec3(0.1, 0.3, 0.55), clamp(-h / 6.0, 0.0, 1.0));
	} else {
		c = grond_kleur(h, length(vec2(hx, hy)) * 0.5);
		vec3 n = normalize(vec3(-hx, -hy, 2.0));
		float licht = dot(n, normalize(vec3(-0.55, -0.6, 0.75)));   // zon linksboven
		c *= 0.45 + 0.65 * licht;
		// hoogtelijnen: altijd ongeveer 1 pixel dik, ongeacht hoe steil het is
		float f = h / lijn_afstand;
		float d = abs(fract(f + 0.5) - 0.5) / max(fwidth(f), 0.0001);
		c = mix(c, c * 0.7, (1.0 - smoothstep(0.5, 1.5, d)) * step(2.0, h));
	}
	COLOR = vec4(c, 1.0);
}
"""

var terrein: Terrein
var focus := Vector2.ZERO
var bereik := 150.0                ## meters rond de camera die geladen worden
var _chunks := {}                  ## Vector2i -> [grond-node, wegen-node]
var _grond_laag := Node2D.new()     ## eerst alle grond...
var _wegen_laag := Node2D.new()     ## ...daarna alle wegen eroverheen (anders worden ze afgesneden)...
var _kruis_laag := Node2D.new()     ## ...en als laatste de kruispunten, die de strepen afdekken
var _materiaal: ShaderMaterial
var _bezig := {}                   ## Vector2i -> taak-id
var _klaar := []                   ## [Vector2i, PackedFloat32Array met 67x67 hoogtes]
var _slot := Mutex.new()


func start(t: Terrein) -> void:
	terrein = t
	var sh := Shader.new()
	sh.code = SHADER
	_materiaal = ShaderMaterial.new()
	_materiaal.shader = sh
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_grond_laag.name = "GrondLaag"
	_wegen_laag.name = "WegenLaag"
	add_child(_grond_laag)
	add_child(_wegen_laag)
	_kruis_laag.name = "KruispuntenLaag"
	add_child(_kruis_laag)


## Bouw meteen alles wat in beeld is (bij het wisselen naar 2D).
func laad_alles() -> void:
	for c in _nodig():
		if not _chunks.has(c):
			_plaats_chunk(c, _hoogte_data(c))


func _process(_dt: float) -> void:
	_werk_bij()


func _exit_tree() -> void:
	for id in _bezig.values():
		WorkerThreadPool.wait_for_task_completion(id)


func _nodig() -> Dictionary:
	var nodig := {}
	var c0 := Vector2i(int(focus.x) / Terrein.CHUNK, int(focus.y) / Terrein.CHUNK)
	var r := int(ceil(bereik / Terrein.CHUNK)) + 1
	for cy in range(maxi(0, c0.y - r), mini(Terrein.CHUNKS, c0.y + r + 1)):
		for cx in range(maxi(0, c0.x - r), mini(Terrein.CHUNKS, c0.x + r + 1)):
			nodig[Vector2i(cx, cy)] = true
	return nodig


func _werk_bij() -> void:
	var nodig := _nodig()
	for c in _chunks.keys():
		if not nodig.has(c):
			for node in _chunks[c]:
				node.queue_free()
			_chunks.erase(c)

	# Klaar in de achtergrond? Dan de textuur en nodes maken.
	_slot.lock()
	var klaar := _klaar
	_klaar = []
	_slot.unlock()
	for k in klaar:
		WorkerThreadPool.wait_for_task_completion(_bezig[k[0]])
		_bezig.erase(k[0])
		if nodig.has(k[0]) and not _chunks.has(k[0]):
			_plaats_chunk(k[0], k[1], k[2])

	if _bezig.size() >= MAX_TAKEN:
		return
	var c0 := Vector2(focus / Terrein.CHUNK)
	var te_doen := nodig.keys().filter(func(c): return not _chunks.has(c) and not _bezig.has(c))
	te_doen.sort_custom(func(a, b): return Vector2(a).distance_squared_to(c0) < Vector2(b).distance_squared_to(c0))
	for c: Vector2i in te_doen.slice(0, MAX_TAKEN - _bezig.size()):
		_bezig[c] = WorkerThreadPool.add_task(_bereken_in_achtergrond.bind(c), false, "grond2d-chunk")


## Draait in een achtergrond-thread: geen nodes aanraken!
func _bereken_in_achtergrond(c: Vector2i) -> void:
	var data := _hoogte_data(c)
	var weg_arrays := _wegen_arrays(c)
	_slot.lock()
	_klaar.append([c, data, weg_arrays])
	_slot.unlock()


func _plaats_chunk(c: Vector2i, data: PackedFloat32Array, weg_arrays: Array = []) -> void:
	var grond := _bouw_chunk(c, data)
	if weg_arrays.is_empty():
		weg_arrays = _wegen_arrays(c)
	var wegen := _bouw_wegen(c, weg_arrays[0])
	var kruis := _bouw_wegen(c, weg_arrays[1])
	_grond_laag.add_child(grond)
	_wegen_laag.add_child(wegen)
	_kruis_laag.add_child(kruis)
	_chunks[c] = [grond, wegen, kruis]


## 67 x 67 hoogtes: de chunk (65 punten) plus een rand van 1 meter rondom,
## zodat de schaduw-berekening aan de rand doorloopt in de buur-chunk (geen naden). Veilig in een thread.
func _hoogte_data(c: Vector2i) -> PackedFloat32Array:
	var n := Terrein.CHUNK + 3
	var h := terrein.chunk_hoogtes(c)
	var m := Terrein.CHUNK + 1
	var x0 := c.x * Terrein.CHUNK - 1
	var y0 := c.y * Terrein.CHUNK - 1
	var data := PackedFloat32Array()
	data.resize(n * n)
	for j in n:
		for i in n:
			if i >= 1 and j >= 1 and i <= m and j <= m:
				data[j * n + i] = h[(j - 1) * m + (i - 1)]
			else:
				data[j * n + i] = terrein.hoogte(Vector2(x0 + i, y0 + j))
	return data


func _bouw_chunk(c: Vector2i, data: PackedFloat32Array) -> Node2D:
	var n := Terrein.CHUNK + 3
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RF, data.to_byte_array())
	var tex := ImageTexture.create_from_image(img)
	var node := Node2D.new()
	node.name = "Chunk_%d_%d" % [c.x, c.y]
	node.material = _materiaal
	node.position = Vector2(c * Terrein.CHUNK) * Wereld2D.PX
	# Teken 64 x 64 m: van het midden van pixel 1 tot het midden van pixel 65.
	var maat := Vector2(Terrein.CHUNK, Terrein.CHUNK) * Wereld2D.PX
	node.draw.connect(func(): node.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, maat), Rect2(1.5, 1.5, Terrein.CHUNK, Terrein.CHUNK), Color.WHITE, false, false))
	return node


## De wegen in één chunk als één mesh (één tekenopdracht): stoeprand, asfalt, strepen, kruispunten.
func _bouw_wegen(c: Vector2i, arrays: Array) -> Node2D:
	var node := MeshInstance2D.new()
	node.name = "Wegen_%d_%d" % [c.x, c.y]
	if arrays[Mesh.ARRAY_VERTEX].size() > 0:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		node.mesh = mesh
	return node


## Rekent de driehoeken van alle wegen in een chunk uit (in pixels). Veilig in een thread.
## Geeft [wegen, kruispunten]. Volgorde = tekenvolgorde: stoeprand, asfalt, strepen;
## de kruispunten (rand + asfalt) komen in een eigen laag erboven.
func _wegen_arrays(c: Vector2i) -> Array:
	var px := Wereld2D.PX
	var r := Rect2(Vector2(c * Terrein.CHUNK), Vector2.ONE * Terrein.CHUNK)
	var segmenten := terrein.wegen.segmenten_in(r.grow(2.0))
	var kruisingen := terrein.wegen.kruispunten_in(r.grow(2.0))
	var punten := PackedVector2Array()
	var kleuren := PackedColorArray()
	var rand := Color(0.55, 0.55, 0.55)
	var asfalt := Color(0.27, 0.28, 0.3)
	var verf := Color(0.92, 0.92, 0.88)
	var reeksen := []   # [weg, Vector2i reeks]
	for wi in segmenten:
		for reeks in _reeksen(segmenten[wi]):
			reeksen.append([terrein.wegen.wegen[wi], reeks])
	for rk in reeksen:
		_strook(punten, kleuren, rk[0], rk[1], -rk[0].breedte * 0.5 - 0.3, rk[0].breedte * 0.5 + 0.3, rand)
	for rk in reeksen:
		_strook(punten, kleuren, rk[0], rk[1], -rk[0].breedte * 0.5, rk[0].breedte * 0.5, asfalt)
	for rk in reeksen:
		var weg: Wegen.Weg = rk[0]
		var reeks: Vector2i = rk[1]
		if weg.soort == Wegen.Soort.STRAAT:
			continue
		for i in range(reeks.x, reeks.y + 1):         # middenstreep: om de 9 m een streep van 4,5 m
			if fmod(i * Wegen.STAP, 9.0) < 4.5:
				_strook(punten, kleuren, weg, Vector2i(i, i), -0.08, 0.08, verf)
		if weg.soort == Wegen.Soort.HOOFDWEG:          # kantstrepen
			var d := weg.breedte * 0.5 - 0.4
			_strook(punten, kleuren, weg, reeks, -d - 0.1, -d + 0.1, verf)
			_strook(punten, kleuren, weg, reeks, d - 0.1, d + 0.1, verf)
	var k_punten := PackedVector2Array()
	var k_kleuren := PackedColorArray()
	for k in kruisingen:
		_schijf(k_punten, k_kleuren, k.pos * px, k.straal * px, asfalt)
	return [_mesh_arrays(punten, kleuren), _mesh_arrays(k_punten, k_kleuren)]


static func _mesh_arrays(punten: PackedVector2Array, kleuren: PackedColorArray) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = punten
	arrays[Mesh.ARRAY_COLOR] = kleuren
	return arrays


## Een strook langs de weg van punt reeks.x tot reeks.y + 1, van afstand a tot b opzij (meters).
static func _strook(punten: PackedVector2Array, kleuren: PackedColorArray, weg: Wegen.Weg, reeks: Vector2i,
		a: float, b: float, kleur: Color) -> void:
	var n := weg.punten.size()
	var vorige_a := Vector2.ZERO
	var vorige_b := Vector2.ZERO
	for i in range(reeks.x, mini(reeks.y + 2, n)):
		var voor := weg.punten[mini(i + 1, n - 1)] - weg.punten[maxi(i - 1, 0)]
		var opzij := voor.orthogonal().normalized()
		var pa := (weg.punten[i] + opzij * a) * Wereld2D.PX
		var pb := (weg.punten[i] + opzij * b) * Wereld2D.PX
		if i > reeks.x:
			punten.append_array([vorige_a, vorige_b, pa, vorige_b, pb, pa])
			for t in 6:
				kleuren.append(kleur)
		vorige_a = pa
		vorige_b = pb


static func _schijf(punten: PackedVector2Array, kleuren: PackedColorArray, m: Vector2, straal: float, kleur: Color) -> void:
	var stukken := 20
	for i in stukken:
		punten.append_array([m, m + Vector2.from_angle(i * TAU / stukken) * straal, m + Vector2.from_angle((i + 1) * TAU / stukken) * straal])
		for t in 3:
			kleuren.append(kleur)


## Opeenvolgende segmenten samenvoegen tot reeksen [begin, eind], zodat we lange lijnen tekenen.
static func _reeksen(lijst: Array) -> Array[Vector2i]:
	var uit: Array[Vector2i] = []
	for i: int in lijst:
		if uit.size() > 0 and uit[-1].y == i - 1:
			uit[-1].y = i
		else:
			uit.append(Vector2i(i, i))
	return uit
