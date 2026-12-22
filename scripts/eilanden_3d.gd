class_name Eilanden3D
extends Node3D
## De lava en de rook van Hete Hoed, en de schatkist op het geheime eiland.

const LAVA := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() {
	float g = sin(p.x * 0.55 + TIME * 0.5) + sin(p.y * 0.7 - TIME * 0.4) + sin((p.x + p.y) * 0.9 + TIME * 0.3);
	ALBEDO = mix(vec3(0.85, 0.16, 0.02), vec3(1.0, 0.75, 0.15), smoothstep(-0.4, 2.2, g));
}
"""

var _spel: Spel
var _kist := MeshInstance3D.new()


func start(spel: Spel) -> void:
	_spel = spel
	var schijf := CylinderMesh.new()
	schijf.top_radius = Eilanden.LAVA_STRAAL + 5.0
	schijf.bottom_radius = schijf.top_radius
	schijf.height = 0.1
	schijf.radial_segments = 24
	schijf.rings = 0
	var sh := Shader.new()
	sh.code = LAVA
	var mat := ShaderMaterial.new()
	mat.shader = sh
	schijf.material = mat
	var lava := MeshInstance3D.new()
	lava.name = "Lava"
	lava.mesh = schijf
	lava.position = Vector3(Eilanden.HOED.x, Eilanden.LAVA_HOOGTE, Eilanden.HOED.y)
	add_child(lava)
	_maak_rook()

	var doos := BoxMesh.new()
	doos.size = Vector3(1.3, 0.9, 0.9)
	var goud := StandardMaterial3D.new()
	goud.albedo_color = Color(0.85, 0.6, 0.15)
	doos.material = goud
	_kist.name = "Schatkist"
	_kist.mesh = doos
	_kist.position = Vector3(Eilanden.GEHEIM.x, spel.terrein.hoogte(Eilanden.GEHEIM) + 0.45, Eilanden.GEHEIM.y)
	_kist.visibility_range_end = 150.0
	add_child(_kist)
	spel.geheim_veranderd.connect(_werk_bij)
	_werk_bij()


func _werk_bij() -> void:
	_kist.visible = _spel.geheim < 2


func _maak_rook() -> void:
	var rook := CPUParticles3D.new()
	rook.name = "Rook"
	rook.amount = 14
	rook.lifetime = 9.0
	rook.preprocess = 9.0
	rook.direction = Vector3(0.25, 1, 0)
	rook.spread = 8.0
	rook.gravity = Vector3.ZERO
	rook.initial_velocity_min = 5.0
	rook.initial_velocity_max = 7.0
	rook.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	rook.emission_sphere_radius = 7.0
	rook.scale_amount_min = 0.8
	rook.scale_amount_max = 1.3
	var groei := Curve.new()
	groei.max_value = 3.0
	groei.add_point(Vector2(0, 0.6))
	groei.add_point(Vector2(1, 2.6))
	rook.scale_amount_curve = groei
	var verloop := Gradient.new()
	verloop.set_color(0, Color(0.35, 0.3, 0.3, 0.0))
	verloop.set_color(1, Color(0.6, 0.6, 0.62, 0.0))
	verloop.add_point(0.15, Color(0.38, 0.34, 0.34, 0.6))
	rook.color_ramp = verloop
	var vlak := QuadMesh.new()
	vlak.size = Vector2(13, 13)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var vlek := GradientTexture2D.new()           # rond en zacht: in het midden dicht, aan de rand doorzichtig
	vlek.width = 64
	vlek.height = 64
	vlek.fill = GradientTexture2D.FILL_RADIAL
	vlek.fill_from = Vector2(0.5, 0.5)
	vlek.fill_to = Vector2(1.0, 0.5)
	vlek.gradient = Gradient.new()
	vlek.gradient.set_color(0, Color.WHITE)
	vlek.gradient.set_color(1, Color(1, 1, 1, 0))
	mat.albedo_texture = vlek
	vlak.material = mat
	rook.mesh = vlak
	rook.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rook.position = Vector3(Eilanden.HOED.x, Eilanden.LAVA_HOOGTE + 3.0, Eilanden.HOED.y)
	rook.visibility_range_end = 700.0
	add_child(rook)
