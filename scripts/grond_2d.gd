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
global uniform float sneeuw_dek;
global uniform float nat;

uniform vec2 haven;          // midden van de havenstad (m)
uniform float haven_straal;
uniform float px;             // pixels per meter
uniform vec4 kade;            // van de haven (m)
uniform vec4 terras;          // de grot op Hete Hoed (Kraak.TERRAS)
uniform vec3 vulkaan;         // midden en straal van Hete Hoed (m)
uniform vec4 platform;        // van het vliegveld: links, boven, rechts, onder (m)
uniform vec2 brrr;             // midden van Brrrland en Zandbak (m); zie VerreLanden.kleur()
uniform vec2 zand;
uniform vec4 ver_platform;     // lokaal
uniform vec2 meer;             // lokaal
uniform float ijs_straal;
varying vec2 plek;

void vertex() {
	plek = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy / px;
}

vec3 ver_kleur(float h, float steil, out float ijs) {
	bool koud = plek.y < 1280.0;
	vec2 q = plek - (koud ? brrr : zand);
	if (!koud) q.y = -q.y;
	vec3 c;
	ijs = 0.0;
	if (koud) {
		c = mix(vec3(0.8, 0.85, 0.92), vec3(0.42, 0.45, 0.52), clamp((steil - 0.65) * 2.5, 0.0, 1.0));
		ijs = 1.0 - smoothstep(ijs_straal, ijs_straal + 1.5, distance(q, meer));
		c = mix(c, vec3(0.58, 0.79, 0.9) + 0.05 * step(0.93, fract((q.x + sin(q.y * 0.35) * 2.0) * 0.11)), ijs);
	} else {
		c = mix(vec3(0.88, 0.75, 0.49), vec3(0.8, 0.61, 0.36), clamp((h - 4.0) / 14.0, 0.0, 1.0));
		c = mix(c, vec3(0.4, 0.6, 0.27), (1.0 - smoothstep(75.0, 105.0, distance(q, meer))) * smoothstep(0.6, 1.4, h));
		c = mix(c, vec3(0.68, 0.48, 0.3), clamp((steil - 0.65) * 2.5, 0.0, 1.0));
	}
	vec2 buiten = max(max(ver_platform.xy - q, q - ver_platform.zw), vec2(0.0));
	return mix(c, vec3(0.55, 0.55, 0.53), 1.0 - clamp(length(buiten) / 3.0, 0.0, 1.0));
}

vec3 grond_kleur(float h, float steil) {
	vec3 c;
	if (h < 1.8) {
		c = vec3(0.86, 0.8, 0.58);
	} else {
		c = mix(vec3(0.36, 0.58, 0.26), vec3(0.24, 0.42, 0.2), clamp((h - 10.0) / 50.0, 0.0, 1.0));
	}
	float beton = 1.0 - smoothstep(haven_straal - 20.0, haven_straal + 5.0, distance(plek, haven));
	vec2 buiten = max(max(platform.xy - plek, plek - platform.zw), vec2(0.0));
	beton = max(beton, 1.0 - clamp(length(buiten) / 3.0, 0.0, 1.0));
	buiten = max(max(kade.xy - plek, plek - kade.zw), vec2(0.0));
	beton = max(beton, 1.0 - clamp(length(buiten) / 3.0, 0.0, 1.0));
	c = mix(c, vec3(0.55, 0.55, 0.53), beton * smoothstep(1.6, 2.2, h));
	c = mix(c, vec3(0.5, 0.47, 0.42), clamp((steil - 0.75) * 2.5, 0.0, 1.0));
	c = mix(c, vec3(0.62, 0.62, 0.6), clamp((h - 70.0) / 15.0, 0.0, 1.0));
	buiten = max(max(terras.xy - plek, plek - terras.zw), vec2(0.0));
	c = mix(c, vec3(0.23, 0.2, 0.2), 1.0 - min(smoothstep(vulkaan.z * 0.45, vulkaan.z * 0.75, distance(plek, vulkaan.xy)), smoothstep(0.0, 9.0, length(buiten))));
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
		float steil = length(vec2(hx, hy)) * 0.5;
		float ijs = 0.0;
		if (plek.x > 2880.0) {
			c = ver_kleur(h, steil, ijs);
		} else {
			c = grond_kleur(h, steil);
		}
		c *= 1.0 - 0.22 * nat;
		c = mix(c, vec3(0.9, 0.93, 0.98), (1.0 - ijs) * sneeuw_dek * 0.92 * (1.0 - smoothstep(0.7, 1.3, steil)) * smoothstep(0.0, 0.8, h));
		vec3 n = normalize(vec3(-hx, -hy, 2.0));
		float licht = dot(n, normalize(vec3(-0.55, -0.6, 0.75)));   // zon linksboven
		c *= 0.45 + 0.65 * licht;
		// hoogtelijnen: altijd ongeveer 1 pixel dik, ongeacht hoe steil het is
		float f = h / lijn_afstand;
		float d = abs(fract(f + 0.5) - 0.5) / max(fwidth(f), 0.0001);
		c = mix(c, c * 0.7, (1.0 - smoothstep(0.5, 1.5, d)) * step(2.0, h) * step(0.00002, fwidth(f)));      // helemaal vlak = geen lijn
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
var _kruis_laag := Node2D.new()     ## ...dan de kruispunten, die de strepen afdekken...
var _schaduw_laag := Node2D.new()   ## ...de schaduwen van de gebouwen...
var _dak_laag := Node2D.new()       ## ...en als laatste de daken
var gebouwen: Gebouwen
var _materiaal: ShaderMaterial
var _bezig := {}                   ## Vector2i -> taak-id
var _klaar := []                   ## [Vector2i, PackedFloat32Array met 67x67 hoogtes]
var _slot := Mutex.new()


## Nat wegdek wordt donkerder; sneeuw maakt wegen en daken lichter.
func zet_weer(nat: float, sneeuw: float) -> void:
	var weg := 1.0 - 0.3 * nat + 1.3 * sneeuw
	_wegen_laag.modulate = Color(weg, weg, weg)
	_kruis_laag.modulate = _wegen_laag.modulate
	var dak := 1.0 - 0.15 * nat + 0.75 * sneeuw
	_dak_laag.modulate = Color(dak, dak, dak)


func start(t: Terrein, g: Gebouwen) -> void:
	terrein = t
	gebouwen = g
	var sh := Shader.new()
	sh.code = SHADER
	_materiaal = ShaderMaterial.new()
	_materiaal.shader = sh
	_materiaal.set_shader_parameter("haven", Terrein.HAVENSTAD)
	_materiaal.set_shader_parameter("haven_straal", Terrein.HAVENSTAD_STRAAL)
	_materiaal.set_shader_parameter("terras", Vector4(Kraak.TERRAS.position.x, Kraak.TERRAS.position.y, Kraak.TERRAS.end.x, Kraak.TERRAS.end.y))
	_materiaal.set_shader_parameter("vulkaan", Vector3(Eilanden.HOED.x, Eilanden.HOED.y, Eilanden.HOED_STRAAL))
	_materiaal.set_shader_parameter("kade", Vector4(Haven.KADE.position.x, Haven.KADE.position.y, Haven.KADE.end.x, Haven.KADE.end.y))
	_materiaal.set_shader_parameter("brrr", VerreLanden.midden(VerreLanden.Land.BRRRLAND))
	_materiaal.set_shader_parameter("zand", VerreLanden.midden(VerreLanden.Land.ZANDBAK))
	_materiaal.set_shader_parameter("meer", VerreLanden.MEER)
	_materiaal.set_shader_parameter("ijs_straal", VerreLanden.IJS_STRAAL)
	var vp := VerreLanden.PLATFORM
	_materiaal.set_shader_parameter("ver_platform", Vector4(vp.position.x, vp.position.y, vp.end.x, vp.end.y))
	var pl := Vliegveld.PLATFORM
	_materiaal.set_shader_parameter("platform", Vector4(pl.position.x, pl.position.y, pl.end.x, pl.end.y))
	_materiaal.set_shader_parameter("px", float(Wereld2D.PX))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_grond_laag.name = "GrondLaag"
	_wegen_laag.name = "WegenLaag"
	add_child(_grond_laag)
	add_child(_wegen_laag)
	_kruis_laag.name = "KruispuntenLaag"
	add_child(_kruis_laag)
	_schaduw_laag.name = "SchaduwLaag"
	add_child(_schaduw_laag)
	_dak_laag.name = "DakenLaag"
	add_child(_dak_laag)


## Bouw meteen alles wat in beeld is (bij het wisselen naar 2D).
func laad_alles() -> void:
	for c in _nodig():
		if not _chunks.has(c) and ChunkLader.afstand(c, focus) <= bereik:      # de rest komt in de achtergrond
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
		for cx in range(maxi(0, c0.x - r), mini(Terrein.CHUNKS_X, c0.x + r + 1)):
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
	var weg_arrays := _wegen_arrays(c) + _gebouw_arrays(c)
	_slot.lock()
	_klaar.append([c, data, weg_arrays])
	_slot.unlock()


func _plaats_chunk(c: Vector2i, data: PackedFloat32Array, weg_arrays: Array = []) -> void:
	var grond := _bouw_chunk(c, data)
	if weg_arrays.is_empty():
		weg_arrays = _wegen_arrays(c) + _gebouw_arrays(c)
	var nodes: Array[Node2D] = [grond]
	var lagen := [_wegen_laag, _kruis_laag, _schaduw_laag, _dak_laag]
	_grond_laag.add_child(grond)
	for i in lagen.size():
		var n := _bouw_wegen(c, weg_arrays[i])
		lagen[i].add_child(n)
		nodes.append(n)
	_chunks[c] = nodes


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


# ---------------------------------------------------------------- gebouwen

const ZON := Vector2(0.55, 0.65)     ## schaduwen vallen naar rechtsonder (zon linksboven, zoals de heuvels)
const DAK_RAND := 0.35               ## zo breed is de donkere rand rond een plat dak (m)


## Schaduwen en daken van de gebouwen in een chunk: [schaduw-arrays, dak-arrays]. Veilig in een thread.
func _gebouw_arrays(c: Vector2i) -> Array:
	var s_punten := PackedVector2Array()
	var s_kleuren := PackedColorArray()
	var d_punten := PackedVector2Array()
	var d_kleuren := PackedColorArray()
	var schaduw := Color(0, 0, 0, 0.28)
	for g: Gebouwen.Gebouw in gebouwen.in_chunk(c):
		var getrapt := g.vorm == Gebouwen.Vorm.TRAP
		for l in g.lagen:
			if l.bak or l.bodem > g.basis + 0.01:
				continue                        # staat op een ander dak
			var hoog := (g.lagen[-1].top if getrapt else l.top) - g.basis
			_veelhoek(s_punten, s_kleuren, Geometry2D.convex_hull(_omtrek(l, 0.0) + _omtrek(l, 0.0, ZON * minf(hoog * 0.3, 14.0))), schaduw)
		if g.deur:                              # van bovenaf zie je alleen de mat voor de deur
			var mat := Gebouwen.Laag.new()
			mat.hoek = g.deur.naar.angle()
			mat.maat = Vector2(1.5, g.deur.maat.x + 0.3)
			mat.pos = g.deur.pos + g.deur.naar * 0.75
			_veelhoek(d_punten, d_kleuren, _omtrek(mat, 0.0), Color(0.68, 0.68, 0.66))
			mat.maat = Vector2(0.55, g.deur.maat.x - 0.1)
			_veelhoek(d_punten, d_kleuren, _omtrek(mat, 0.0), Color(0.5, 0.22, 0.14))
		if g.vorm == Gebouwen.Vorm.HUIS:
			_puntdak_2d(d_punten, d_kleuren, g)
			continue
		for k in g.lagen.size():
			var l := g.lagen[k]
			if l.bak or l.afdak:            # de eerste tekent Magneet2D; onder een afdak kijk je naar binnen
				continue
			if l.bodem > g.basis + 0.01:   # een hogere laag werpt schaduw op het dak eronder
				var verschil := l.top - l.bodem
				_veelhoek(d_punten, d_kleuren, Geometry2D.convex_hull(_omtrek(l, 0.0) + _omtrek(l, 0.0, ZON * verschil * 0.3)), schaduw)
			var licht := 0.08 * k if l.kleur.a == 0.0 else 0.0
			var kleur := g.dak_kleur if l.kleur.a == 0.0 else l.kleur
			_veelhoek(d_punten, d_kleuren, _omtrek(l, 0.0), kleur.darkened(0.3))
			_veelhoek(d_punten, d_kleuren, _omtrek(l, DAK_RAND), kleur.lightened(licht))
		if g.soort == Gebouwen.Soort.WINKELCENTRUM:
			# Lichtstraten van glas op het dak
			var l := g.lagen[0]
			for i in 3:
				var strook := Gebouwen.Laag.new()
				strook.pos = l.pos + Vector2((i - 1) * l.maat.x * 0.28, 0.0).rotated(l.hoek)
				strook.hoek = l.hoek
				strook.maat = Vector2(3.0, l.maat.y * 0.7)
				_veelhoek(d_punten, d_kleuren, _omtrek(strook, 0.0), Color(0.55, 0.7, 0.85))
	return [_mesh_arrays(s_punten, s_kleuren), _mesh_arrays(d_punten, d_kleuren)]


## Puntdak van bovenaf: twee helften, de kant naar de zon lichter.
func _puntdak_2d(punten: PackedVector2Array, kleuren: PackedColorArray, g: Gebouwen.Gebouw) -> void:
	var l := g.lagen[0]
	var lx := Vector2.from_angle(l.hoek)
	var ly := lx.orthogonal()
	var hx := l.maat.x * 0.5 + Gebouwen3D.OVERSTEEK
	var hy := l.maat.y * 0.5 + Gebouwen3D.OVERSTEEK
	var licht := g.dak_kleur.lightened(0.12)
	var donker := g.dak_kleur.darkened(0.15)
	var zon_kant := 1.0 if ly.dot(-ZON) > 0.0 else -1.0
	for kant in [1.0, -1.0]:
		var k: float = kant
		var poly := PackedVector2Array([
			(l.pos - lx * hx) * Wereld2D.PX, (l.pos + lx * hx) * Wereld2D.PX,
			(l.pos + lx * hx + ly * hy * k) * Wereld2D.PX, (l.pos - lx * hx + ly * hy * k) * Wereld2D.PX])
		var helft := licht if k == zon_kant else donker
		_veelhoek(punten, kleuren, poly, helft)
		for rij: float in [0.25, 0.5, 0.75, 0.97]:      # rijen dakpannen, en de goot
			var streep := Gebouwen.Laag.new()
			streep.pos = l.pos + ly * hy * k * rij
			streep.hoek = l.hoek
			streep.maat = Vector2(hx * 2.0, 0.09 if rij < 0.9 else 0.2)
			_veelhoek(punten, kleuren, _omtrek(streep, 0.0), helft.darkened(0.12) if rij < 0.9 else Color(0.9, 0.89, 0.85))
	# nok
	var nok := Gebouwen.Laag.new()
	nok.pos = l.pos
	nok.hoek = l.hoek
	nok.maat = Vector2(hx * 2.0, 0.25)
	_veelhoek(punten, kleuren, _omtrek(nok, 0.0), g.dak_kleur.darkened(0.35))
	var blokje := func(langs: float, opzij: float, maat: Vector2, kleur: Color) -> void:
		var b := Gebouwen.Laag.new()
		b.pos = l.pos + lx * langs + ly * opzij
		b.hoek = l.hoek
		b.maat = maat
		_veelhoek(punten, kleuren, _omtrek(b, 0.0), kleur)
	var voor := Gebouwen.voorkant(g)
	for langs in Gebouwen.kapellen(g):
		var y := voor * l.maat.y * 0.5 * 0.62
		blokje.call(langs + 0.3, y - voor * 0.1, Vector2(2.3, 2.3), Color(0, 0, 0, 0.2))
		blokje.call(langs, y - voor * 0.42, Vector2(2.25, 2.3), g.dak_kleur.darkened(0.2))
		blokje.call(langs, y + voor * 0.72, Vector2(1.9, 0.16), Color(0.93, 0.92, 0.88))
	var s := Gebouwen.schoorsteen(g)
	if s != Vector2.INF:
		blokje.call(s.x + 0.35, s.y + 0.35, Vector2(0.95, 0.95), Color(0, 0, 0, 0.25))
		blokje.call(s.x, s.y, Vector2(0.95, 0.95), Color(0.55, 0.3, 0.24))
		blokje.call(s.x, s.y, Vector2(0.45, 0.45), Color(0.12, 0.1, 0.1))


## De omtrek van een laag in pixels (ingekrompen met "in" meter, verschoven met "schuif").
static func _omtrek(l: Gebouwen.Laag, in_m: float, schuif := Vector2.ZERO) -> PackedVector2Array:
	var uit := PackedVector2Array()
	if l.rond:
		var r := l.maat.x * 0.5 - in_m
		for i in 20:
			uit.append((l.pos + schuif + Vector2.from_angle(i * TAU / 20.0) * r) * Wereld2D.PX)
	else:
		var h := l.maat * 0.5 - Vector2(in_m, in_m)
		for o in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
			uit.append((l.pos + schuif + (o as Vector2).rotated(l.hoek)) * Wereld2D.PX)
	return uit


## Een bolle veelhoek als driehoekjes (waaier vanuit het eerste punt).
static func _veelhoek(punten: PackedVector2Array, kleuren: PackedColorArray, poly: PackedVector2Array, kleur: Color) -> void:
	for i in range(1, poly.size() - 1):
		punten.append_array([poly[0], poly[i], poly[i + 1]])
		for t in 3:
			kleuren.append(kleur)
