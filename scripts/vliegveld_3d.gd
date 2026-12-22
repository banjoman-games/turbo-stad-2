class_name Vliegveld3D
extends Node3D
## De startbaan met alle strepen als één mesh (één tekenopdracht), en het bord op de terminal.

const SHADER := """
shader_type spatial;
render_mode cull_disabled;
global uniform float sneeuw_dek;
global uniform float nat;
void vertex() {
	// Elke laag een heel klein stukje naar de camera toe: dan flikkeren de strepen nooit,
	// en op het beeld blijft alles op dezelfde plek.
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 0.997 - 0.0015 * UV2.x;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	ALBEDO = mix(COLOR.rgb * (1.0 - 0.3 * nat), vec3(0.82, 0.87, 0.94), sneeuw_dek * 0.6);
	ROUGHNESS = 0.9;
}
"""


func start(spel: Spel) -> void:
	add_child(maak_baan(Vliegveld.vlakken()))
	for land in VerreLanden.LANDEN:
		var baan := maak_baan(VerreLanden.vlakken(land))
		baan.name = "Baan" + VerreLanden.NAMEN[land]
		add_child(baan)
		var toren := VerreLanden.plek(land, VerreLanden.TERMINAL)
		add_child(_bord(VerreLanden.naam(toren), Vector3(toren.x, VerreLanden.HOOGTE + 9.0, toren.y)))
	add_child(_bord("Vliegveld Havermouth", Vector3(Vliegveld.TERMINAL.x, spel.gebouwen.terminal.lagen[0].top + 2.0, Vliegveld.TERMINAL.y)))


## Platte vlakken [Rect2, kleur, laag] als één mesh.
static func maak_baan(vlakken: Array) -> MeshInstance3D:
	var punten := PackedVector3Array()
	var normalen := PackedVector3Array()
	var kleuren := PackedColorArray()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	for v in vlakken:
		var r: Rect2 = v[0]
		var i := punten.size()
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			punten.append(Vector3(p.x, Vliegveld.HOOGTE + 0.05, p.y))
			normalen.append(Vector3.UP)
			kleuren.append(v[1])
			uv2.append(Vector2(v[2], 0))
		indices.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = punten
	arrays[Mesh.ARRAY_NORMAL] = normalen
	arrays[Mesh.ARRAY_COLOR] = kleuren
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mesh.surface_set_material(0, mat)
	var baan := MeshInstance3D.new()
	baan.name = "Baan"
	baan.mesh = mesh
	baan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return baan


static func _bord(tekst: String, plek: Vector3) -> Label3D:
	var bord := Label3D.new()
	bord.text = tekst
	bord.font_size = 130
	bord.outline_size = 24
	bord.pixel_size = 0.018
	bord.modulate = Color(1.0, 0.95, 0.75)
	bord.outline_modulate = Color(0.1, 0.25, 0.45)
	bord.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	bord.position = plek
	bord.visibility_range_end = 220.0
	return bord
