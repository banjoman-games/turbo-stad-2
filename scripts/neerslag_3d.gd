class_name Neerslag3D
extends MeshInstance3D
## Regen en sneeuw in 3D: één mesh met losse streepjes in een doos rond de camera. De shader laat ze
## vallen en zet ze aan de andere kant terug, dus de processor hoeft niets te doen.

const AANTAL := 900
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
// VERTEX = vaste plek in de doos (0..1), UV = hoek van het streepje, UV2.x = toeval
uniform float regen = 0.0;
uniform float sneeuw = 0.0;
uniform float licht = 1.0;
const vec3 DOOS = vec3(26.0, 14.0, 26.0);

void vertex() {
	float vlok = step(regen, sneeuw);
	float t = TIME;
	vec3 val = mix(vec3(1.5, -17.0, 0.6), vec3(0.4, -1.5, 0.3), vlok) * t;
	val.xz += vlok * vec2(sin(t * 0.9 + UV2.x * 40.0), cos(t * 0.7 + UV2.x * 60.0)) * 0.5;
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 p = (fract(VERTEX + (val - cam) / DOOS) - 0.5) * DOOS;
	p = (VIEW_MATRIX * vec4(p, 0.0)).xyz;
	vec3 omhoog = (VIEW_MATRIX * vec4(normalize(vec3(-0.09, 1.0, -0.035)), 0.0)).xyz;
	vec2 maat = mix(vec2(0.016, 0.5), vec2(0.05, 0.05), vlok);
	maat *= step(UV2.x, max(regen, sneeuw));          // bij weinig neerslag zijn er minder
	maat *= smoothstep(1.0, 4.0, -p.z);               // vlak voor de camera klein houden
	p += mix(omhoog, vec3(0.0, 1.0, 0.0), vlok) * UV.y * maat.y + vec3(1.0, 0.0, 0.0) * UV.x * maat.x;
	VERTEX = p;
	COLOR = mix(vec4(0.75, 0.82, 0.95, 0.42), vec4(1.0, 1.0, 1.0, 0.9), vlok);
	COLOR.rgb *= licht;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a;
}
"""

var spel: Spel
var _mat := ShaderMaterial.new()


func start(s: Spel) -> void:
	spel = s
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	material_override = _mat
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(0, -50, 0), Vector3(Terrein.GROOTTE, 400, Terrein.GROOTTE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in AANTAL:
		var plek := Vector3(rng.randf(), rng.randf(), rng.randf())
		var toeval := Vector2(rng.randf() * 0.98 + 0.01, 0)
		for h: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(plek)
			uv.append(h * 0.5)
			uv2.append(toeval)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh = m


func _process(_dt: float) -> void:
	if spel == null:
		return
	var k := spel.klimaat
	visible = maxf(k.regen, k.sneeuw) > 0.02
	if visible:
		_mat.set_shader_parameter("regen", k.regen)
		_mat.set_shader_parameter("sneeuw", k.sneeuw)
		_mat.set_shader_parameter("licht", 1.0 - 0.55 * k.nacht())
