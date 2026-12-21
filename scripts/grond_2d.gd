class_name Grond2D
extends Node2D
## De 2D-grond in chunks. Elke chunk is een kleine "hoogteplaat" (65 x 65 hoogtes) die de videokaart
## met een shader inkleurt: kleur naar hoogte, schaduw aan de kant van de heuvel weg van de zon,
## en hoogtelijnen om de 5 meter (zoals op een wandelkaart).

const BOUW_BUDGET_US := 3000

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
var _chunks := {}                  ## Vector2i -> Node2D
var _materiaal: ShaderMaterial


func start(t: Terrein) -> void:
	terrein = t
	var sh := Shader.new()
	sh.code = SHADER
	_materiaal = ShaderMaterial.new()
	_materiaal.shader = sh
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func laad_alles() -> void:
	_werk_bij(10_000_000)


func _process(_dt: float) -> void:
	_werk_bij(BOUW_BUDGET_US)


func _werk_bij(budget_us: int) -> void:
	var begin := Time.get_ticks_usec()
	var nodig := {}
	var c0 := Vector2i(int(focus.x) / Terrein.CHUNK, int(focus.y) / Terrein.CHUNK)
	var r := int(ceil(bereik / Terrein.CHUNK)) + 1
	for cy in range(maxi(0, c0.y - r), mini(Terrein.CHUNKS, c0.y + r + 1)):
		for cx in range(maxi(0, c0.x - r), mini(Terrein.CHUNKS, c0.x + r + 1)):
			nodig[Vector2i(cx, cy)] = true
	for c in _chunks.keys():
		if not nodig.has(c):
			_chunks[c].queue_free()
			_chunks.erase(c)
	var te_doen := nodig.keys().filter(func(c): return not _chunks.has(c))
	te_doen.sort_custom(func(a, b): return a.distance_squared_to(c0) < b.distance_squared_to(c0))
	for c: Vector2i in te_doen:
		if Time.get_ticks_usec() - begin > budget_us:
			break
		var node := _bouw_chunk(c)
		add_child(node)
		_chunks[c] = node


func _bouw_chunk(c: Vector2i) -> Node2D:
	# 67 x 67 hoogtes: de chunk (65 punten) plus een rand van 1 meter rondom,
	# zodat de schaduw-berekening aan de rand doorloopt in de buur-chunk (geen naden).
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
