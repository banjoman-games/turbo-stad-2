class_name Hulp3D
extends Node3D
## Bij Hulpdiensten: de vuilniszakken, het bluswater en de vlammen uit een kapotte auto.

const DUUR := 0.8                    ## zo lang is een druppel onderweg (s)
const VAL := 9.0

var spel: Spel
var _zakken := MultiMeshInstance3D.new()
var _water := CPUParticles3D.new()
var _vlam := CPUParticles3D.new()


func start(s: Spel) -> void:
	spel = s
	var zak := SphereMesh.new()
	zak.radius = 0.34
	zak.height = 0.62
	zak.radial_segments = 8
	zak.rings = 4
	zak.material = _effen(Color(0.13, 0.14, 0.17))
	_zakken.multimesh = MultiMesh.new()
	_zakken.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_zakken.multimesh.mesh = zak
	_zakken.multimesh.instance_count = 8
	_zakken.multimesh.visible_instance_count = 0
	_zakken.custom_aabb = AABB(Vector3(0, -50, 0), Vector3(Terrein.BREED, 300, Terrein.GROOTTE))
	add_child(_zakken)

	var druppel := BoxMesh.new()
	druppel.size = Vector3(0.16, 0.16, 0.16)
	druppel.material = _effen(Color(0.62, 0.85, 1.0))
	_water.mesh = druppel
	_water.amount = 70
	_water.lifetime = DUUR
	_water.spread = 2.5
	_water.gravity = Vector3(0, -VAL, 0)
	_water.scale_amount_min = 0.5
	_water.scale_amount_max = 1.3

	var vuur := BoxMesh.new()
	vuur.size = Vector3(0.3, 0.3, 0.3)
	var mat := _effen(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	vuur.material = mat
	_vlam.mesh = vuur
	_vlam.amount = 16
	_vlam.lifetime = 0.55
	_vlam.direction = Vector3.UP
	_vlam.spread = 16.0
	_vlam.gravity = Vector3(0, 1.5, 0)
	_vlam.initial_velocity_min = 0.9
	_vlam.initial_velocity_max = 2.0
	_vlam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_vlam.emission_box_extents = Vector3(0.35, 0.05, 0.5)
	_vlam.color_ramp = vuur_verloop()
	var krimp := Curve.new()
	krimp.add_point(Vector2(0, 1))
	krimp.add_point(Vector2(1, 0.15))
	_vlam.scale_amount_curve = krimp
	for p: CPUParticles3D in [_water, _vlam]:
		p.emitting = false
		p.local_coords = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)


static func vuur_verloop() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.88, 0.3))
	g.set_color(1, Color(0.85, 0.15, 0.05))
	g.add_point(0.45, Color(1.0, 0.5, 0.1))
	return g


func _effen(k: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = k
	m.roughness = 0.5
	if k != Color(0.13, 0.14, 0.17):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _process(_dt: float) -> void:
	if spel == null:
		return
	var h := spel.hulp
	var n := mini(h.zakken.size(), 8)
	for i in n:
		var z := h.zakken[i]
		var p := Vector3(z.pos.x, z.hoogte + 0.26, z.pos.y)
		if z.drager:                                       # in zijn handen
			var hand := z.drager.pos + z.drager.vooruit() * 0.5
			p = Vector3(hand.x, z.drager.hoogte + 0.85, hand.y)
		_zakken.multimesh.set_instance_transform(i, Transform3D(Basis(), p))
	_zakken.multimesh.visible_instance_count = n

	_water.emitting = not h.water.is_empty()
	if _water.emitting:
		var weg: Vector3 = h.water[1] - h.water[0]
		var v := weg / DUUR + Vector3(0, VAL * DUUR * 0.5, 0)      # zo komt de straal precies op de auto uit
		_water.position = h.water[0]
		_water.direction = v.normalized()
		_water.initial_velocity_min = v.length() * 0.96
		_water.initial_velocity_max = v.length() * 1.04

	var a := spel.auto
	_vlam.emitting = a.is_kapot() and not a.vaart and a.pos.distance_to(spel.speler_pos()) < 90.0
	if _vlam.emitting:
		var p := a.pos + a.vooruit() * a.lengte * 0.33
		_vlam.position = Vector3(p.x, a.hoogte + 0.95, p.y)
