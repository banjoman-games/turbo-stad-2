class_name Gadgets3D
extends Node3D
## De wolk van een rookbom, en een schaduwvlek op de grond onder iemand die valt of zweeft.

var spel: Spel
var _rook := CPUParticles3D.new()
var _vlek := MeshInstance3D.new()


func start(s: Spel) -> void:
	spel = s
	_rook.emitting = false
	_rook.amount = 34
	_rook.lifetime = 3.0
	_rook.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rook.emission_sphere_radius = Gadgets.ROOK_STRAAL * 0.6
	_rook.direction = Vector3.UP
	_rook.gravity = Vector3(0, 0.2, 0)
	_rook.initial_velocity_max = 0.6
	_rook.scale_amount_min = 4.0
	_rook.scale_amount_max = 6.5
	_rook.mesh = _vlak(BaseMaterial3D.BILLBOARD_PARTICLES)
	var wolk := Rook3D.maak_wolk()
	wolk.gradient.set_offset(0, 0.45)                # dikker dan de rook uit een motorkap
	((_rook.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture = wolk
	var verloop := Gradient.new()
	verloop.offsets = [0.0, 0.2, 0.7, 1.0]
	verloop.colors = [Color(0.8, 0.8, 0.84, 0.0), Color(0.8, 0.8, 0.84, 0.95), Color(0.72, 0.72, 0.76, 0.85), Color(0.7, 0.7, 0.72, 0.0)]
	_rook.color_ramp = verloop
	add_child(_rook)
	var plat := _vlak(BaseMaterial3D.BILLBOARD_DISABLED)
	plat.orientation = PlaneMesh.FACE_Y
	(plat.material as StandardMaterial3D).albedo_color = Color(0, 0, 0, 0.75)
	_vlek.mesh = plat
	_vlek.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vlek)


func _vlak(billboard: BaseMaterial3D.BillboardMode) -> QuadMesh:
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = billboard != BaseMaterial3D.BILLBOARD_DISABLED
	m.billboard_mode = billboard
	m.albedo_texture = Rook3D.maak_wolk()
	q.material = m
	return q


func _process(_dt: float) -> void:
	if spel == null:
		return
	var g := spel.gadgets
	_rook.emitting = g.rook > 3.0
	_rook.visible = g.rook > 0.0
	if _rook.visible:
		_rook.position = Vector3(g.rook_pos.x, g.rook_hoogte + 1.5, g.rook_pos.y)
	var s := spel.speler
	var hoog := g.ruimte() if spel.te_voet and s.in_lucht else 0.0
	_vlek.visible = hoog > 1.0
	if _vlek.visible:
		_vlek.position = Vector3(s.pos.x, s.hoogte - hoog + 0.15, s.pos.y)
		_vlek.scale = Vector3.ONE * ((3.5 if s.parachute else 1.4) + minf(hoog, 60.0) * 0.05)
