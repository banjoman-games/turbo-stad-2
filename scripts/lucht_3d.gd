class_name Lucht3D
extends MultiMeshInstance3D
## De passagiers die na een botsing aan een parachute naar beneden zweven (Luchtverkeer.springers), in één tekenopdracht.

const MAX := 40
var spel: Spel


func start(s: Spel) -> void:
	spel = s
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wit := Color.WHITE
	for i in 8:                                    # het scherm: om en om lichter
		var a := Vector3(cos(i * TAU / 8.0), 0.0, sin(i * TAU / 8.0))
		var b := Vector3(cos((i + 1) * TAU / 8.0), 0.0, sin((i + 1) * TAU / 8.0))
		st.set_color(wit if i % 2 == 0 else Color(0.72, 0.72, 0.72))
		for q: Vector3 in [a * 1.9 + Vector3(0, 3.6, 0), b * 1.9 + Vector3(0, 3.6, 0), Vector3(0, 4.7, 0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	st.set_color(Color(0.3, 0.3, 0.35))
	for i in 4:                                    # touwen
		var r := Vector3(cos(i * PI * 0.5), 0.0, sin(i * PI * 0.5))
		for q: Vector3 in [Vector3(-0.02, 1.4, 0), Vector3(0.02, 1.4, 0), r * 1.9 + Vector3(0, 3.6, 0)]:
			st.add_vertex(q)
	Autos3D._kist(st, 0.0, 0.75, Vector4(-0.12, 0.12, -0.14, 0.14), 0.2, 0.22, Color(0.25, 0.28, 0.4), wit)
	Autos3D._kist(st, 0.75, 1.4, Vector4(-0.14, 0.14, -0.14, 0.14), 0.24, 0.24, wit, wit)
	Autos3D._kist(st, 1.42, 1.75, Vector4(-0.15, 0.15, -0.15, 0.15), 0.15, 0.15, Color(0.95, 0.78, 0.62), Color(0.35, 0.22, 0.14))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = st.commit()
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _process(_dt: float) -> void:
	if spel == null:
		return
	var n := mini(spel.lucht.springers.size(), MAX)
	visible = n > 0
	if n == 0:
		return
	multimesh.visible_instance_count = n
	for i in n:
		var s := spel.lucht.springers[i]
		var wieg := sin(s.hoogte * 0.35 + i) * 0.18
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 0.9) * Basis(Vector3.RIGHT, wieg), Vector3(s.pos.x, s.hoogte, s.pos.y)))
		multimesh.set_instance_color(i, s.kleur)
	custom_aabb = AABB(Vector3(-1e5, -1e4, -1e5), Vector3(2e5, 2e4, 2e5))
