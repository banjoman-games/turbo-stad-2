class_name Wegen3D
extends Node3D
## De wegen in 3D: stroken asfalt die net boven het (aangepaste) landschap liggen.
## Elke weg wordt in stukken van ~64 m geknipt; stukken verder weg dan de kijkafstand tekent
## Godot vanzelf niet (visibility_range). Eén shader tekent asfalt en strepen voor alle wegen.

const BOVEN_GROND := 0.1      ## zo ver boven de grond ligt het asfalt (tegen flikkeren)
const PUNTEN_PER_STUK := 32

const SHADER := """
shader_type spatial;
render_mode cull_back;   // de onderkant van een weg tekenen we niet
// UV.x = meters langs de weg, UV.y = 0..1 dwars. UV2.x = soort (-1 kruispunt, 0 straat,
// 1 hoofdweg, 2 bergweg), UV2.y = breedte in meters.
uniform vec3 asfalt : source_color = vec3(0.27, 0.28, 0.3);
global uniform float sneeuw_dek;
global uniform float nat;
uniform vec3 verf : source_color = vec3(0.92, 0.92, 0.88);

void fragment() {
	vec3 c = asfalt;
	float soort = UV2.x;
	float breed = UV2.y;
	float dwars = (UV.y - 0.5) * breed;     // meters vanaf het midden
	float lijn = 0.0;
	if (soort > 0.5 && soort < 1.5) {
		lijn = max(lijn, step(abs(abs(dwars) - (breed * 0.5 - 0.4)), 0.1));          // kantstrepen
	}
	if (soort > 0.5) {
		lijn = max(lijn, step(abs(dwars), 0.08) * step(fract(UV.x / 9.0), 0.5));   // middenstreep
	}
	c = mix(c, verf, lijn);
	c *= 1.0 - 0.35 * nat;
	// Sneeuw op de weg, met twee donkere bandensporen per rijstrook.
	float spoor = soort < -0.5 ? 0.5 : smoothstep(0.25, 0.5, abs(abs(abs(dwars) - breed * 0.25) - 0.8));
	c = mix(c, vec3(0.8, 0.85, 0.92), sneeuw_dek * mix(0.35, 0.85, spoor));
	ALBEDO = c;
	ROUGHNESS = mix(0.85, 0.4, nat);
}
"""

var _materiaal: ShaderMaterial
var _stukken: Array[MeshInstance3D] = []


func start(wegen: Wegen) -> void:
	var sh := Shader.new()
	sh.code = SHADER
	_materiaal = ShaderMaterial.new()
	_materiaal.shader = sh
	for weg in wegen.wegen:
		var n := weg.punten.size()
		var i := 0
		while i < n - 1:
			var j := mini(i + PUNTEN_PER_STUK, n - 1)
			_maak_stuk(weg, i, j)
			i = j
	for k in wegen.kruispunten:
		_maak_kruispunt(k)
	Instellingen.veranderd.connect(_pas_kijkafstand_toe)
	_pas_kijkafstand_toe()


func _pas_kijkafstand_toe() -> void:
	for s in _stukken:
		s.visibility_range_end = Instellingen.kijkafstand * 0.9


## Een strook van punt i tot j: twee punten per wegpunt (links en rechts).
func _maak_stuk(weg: Wegen.Weg, i: int, j: int) -> void:
	var punten := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var normalen := PackedVector3Array()
	var indices := PackedInt32Array()
	var half := weg.breedte * 0.5
	var n := weg.punten.size()
	for t in range(i, j + 1):
		var voor := weg.punten[mini(t + 1, n - 1)] - weg.punten[maxi(t - 1, 0)]
		var opzij := voor.orthogonal().normalized() * half
		var p := weg.punten[t]
		var y := weg.hoogtes[t] + BOVEN_GROND
		punten.append(Vector3(p.x - opzij.x, y, p.y - opzij.y))
		punten.append(Vector3(p.x + opzij.x, y, p.y + opzij.y))
		var langs := t * Wegen.STAP
		uv.append(Vector2(langs, 0.0))
		uv.append(Vector2(langs, 1.0))
		uv2.append(Vector2(weg.soort, weg.breedte))
		uv2.append(Vector2(weg.soort, weg.breedte))
		normalen.append(Vector3.UP)
		normalen.append(Vector3.UP)
	for t in j - i:
		var a := t * 2
		indices.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	_voeg_mesh_toe(punten, normalen, uv, uv2, indices)


## Een rond plateau van asfalt, iets boven de wegen zodat het de weg-uiteinden afdekt.
func _maak_kruispunt(k: Wegen.Kruispunt) -> void:
	var punten := PackedVector3Array([Vector3(k.pos.x, k.hoogte + BOVEN_GROND + 0.03, k.pos.y)])
	var uv := PackedVector2Array([Vector2.ZERO])
	var uv2 := PackedVector2Array([Vector2(-1, 0)])
	var normalen := PackedVector3Array([Vector3.UP])
	var indices := PackedInt32Array()
	var rand := 20
	for r in rand:
		var p := k.pos + Vector2.from_angle(r * TAU / rand) * k.straal
		punten.append(Vector3(p.x, k.hoogte + BOVEN_GROND + 0.03, p.y))
		uv.append(Vector2.ZERO)
		uv2.append(Vector2(-1, 0))
		normalen.append(Vector3.UP)
		indices.append_array([0, 1 + r, 1 + (r + 1) % rand])
	_voeg_mesh_toe(punten, normalen, uv, uv2, indices)


func _voeg_mesh_toe(punten: PackedVector3Array, normalen: PackedVector3Array, uv: PackedVector2Array,
		uv2: PackedVector2Array, indices: PackedInt32Array) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = punten
	arrays[Mesh.ARRAY_NORMAL] = normalen
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _materiaal)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_stukken.append(m)
