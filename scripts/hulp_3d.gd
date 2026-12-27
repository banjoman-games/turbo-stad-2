class_name Hulp3D
extends Node3D
## Bij Hulpdiensten: de vuilniszakken, het bluswater en de vlammen uit een kapotte auto.

const DUUR := 0.8                    ## zo lang is een druppel onderweg (s)
const VAL := 9.0
const MAX_ZAKKEN := 20
const MAX_VUREN := 5
const MAX_AUTOS := 3                 ## zoveel brandende auto's tegelijk

var spel: Spel
var _zakken := MultiMeshInstance3D.new()
var _water: CPUParticles3D
var _straal: CPUParticles3D          ## uit de slang van de speler (Dienst)
var _helmen := MultiMeshInstance3D.new()
var _vlammen: Array[CPUParticles3D] = []   ## uit de motorkap van brandende auto's
var _vuren: Array[CPUParticles3D] = []   ## van een missie, elk op een hoopje rommel
var _hopen: Array[MeshInstance3D] = []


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
	_zakken.multimesh.instance_count = MAX_ZAKKEN
	_zakken.multimesh.visible_instance_count = 0
	_zakken.custom_aabb = AABB(Vector3(0, -50, 0), Vector3(Terrein.BREED, 300, Terrein.GROOTTE))
	add_child(_zakken)

	var helm := SphereMesh.new()
	helm.radius = 0.24
	helm.height = 0.27
	helm.is_hemisphere = true
	helm.radial_segments = 8
	helm.rings = 3
	helm.material = StandardMaterial3D.new()
	helm.material.albedo_color = Color(0.85, 0.14, 0.08)
	helm.material.roughness = 0.5
	_helmen.multimesh = MultiMesh.new()
	_helmen.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_helmen.multimesh.mesh = helm
	_helmen.multimesh.instance_count = 10
	_helmen.multimesh.visible_instance_count = 0
	_helmen.custom_aabb = _zakken.custom_aabb
	add_child(_helmen)

	_water = _maak_water()
	_straal = _maak_water()
	for i in MAX_AUTOS:
		_vlammen.append(_maak_vlam())
	var rommel := CylinderMesh.new()
	rommel.top_radius = 0.35
	rommel.bottom_radius = 0.75
	rommel.height = 0.5
	rommel.radial_segments = 7
	rommel.rings = 0
	rommel.material = _effen(Color(0.13, 0.14, 0.17))
	for i in MAX_VUREN:
		var v := _maak_vlam()
		v.amount = 26
		v.lifetime = 0.8
		v.scale_amount_min = 1.4
		v.scale_amount_max = 2.2
		_vuren.append(v)
		var hoop := MeshInstance3D.new()
		hoop.mesh = rommel
		hoop.visible = false
		add_child(hoop)
		_hopen.append(hoop)


func _maak_water() -> CPUParticles3D:
	var w := CPUParticles3D.new()
	var druppel := BoxMesh.new()
	druppel.size = Vector3(0.16, 0.16, 0.16)
	druppel.material = _effen(Color(0.62, 0.85, 1.0))
	w.mesh = druppel
	w.amount = 70
	w.lifetime = DUUR
	w.spread = 2.5
	w.gravity = Vector3(0, -VAL, 0)
	w.scale_amount_min = 0.5
	w.scale_amount_max = 1.3
	w.emitting = false
	w.local_coords = false
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)
	return w


func _maak_vlam() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var vuur := BoxMesh.new()
	vuur.size = Vector3(0.3, 0.3, 0.3)
	var mat := _effen(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	vuur.material = mat
	p.mesh = vuur
	p.amount = 16
	p.lifetime = 0.55
	p.direction = Vector3.UP
	p.spread = 16.0
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.35, 0.05, 0.5)
	p.color_ramp = vuur_verloop()
	var krimp := Curve.new()
	krimp.add_point(Vector2(0, 1))
	krimp.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = krimp
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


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
	var n := mini(h.zakken.size(), MAX_ZAKKEN)
	for i in n:
		var z := h.zakken[i]
		var p := Vector3(z.pos.x, z.hoogte + 0.26, z.pos.y)
		if z.drager:                                       # in zijn handen
			var hand := z.drager.pos + z.drager.vooruit() * 0.5
			p = Vector3(hand.x, z.drager.hoogte + 0.85, hand.y)
		_zakken.multimesh.set_instance_transform(i, Transform3D(Basis(), p))
	_zakken.multimesh.visible_instance_count = n

	n = 0
	for v: Voetganger in h.met_helm():
		if n < 9:
			var draai := Basis(Vector3.UP, -v.hoek).scaled(Vector3.ONE * v.maat)
			_helmen.multimesh.set_instance_transform(n, Transform3D(draai, Vector3(v.pos.x, v.hoogte, v.pos.y) + draai * Vector3(-0.02, 1.68, 0.0)))
			n += 1
	if h.dienst.helm():
		var s := spel.speler
		var draai := Basis(Vector3.UP, -s.hoek).scaled(s.vorm)
		_helmen.multimesh.set_instance_transform(n, Transform3D(draai.scaled_local(Vector3(1.1, 1.1, 1.1)), Vector3(s.pos.x, s.hoogte, s.pos.y) + draai * Vector3(-0.02, 1.7, 0.0)))
		n += 1
	_helmen.multimesh.visible_instance_count = n

	_spuit(_water, h.water)
	_spuit(_straal, h.dienst.straal)

	var vuren := spel.missies.nood.vuren + h.vuren
	for i in MAX_VUREN:
		var brandt: bool = i < vuren.size() and vuren[i].pos.distance_to(spel.speler_pos()) < 110.0
		_vuren[i].emitting = brandt
		_hopen[i].visible = brandt
		if brandt:
			var v := vuren[i]
			_hopen[i].position = Vector3(v.pos.x, v.hoogte + 0.2, v.pos.y)
			_vuren[i].position = Vector3(v.pos.x, v.hoogte + 0.5, v.pos.y)
			_vuren[i].initial_velocity_max = 0.9 + 2.2 * v.kracht     # het vuur wordt lager terwijl je spuit

	var branden := spel.knal.branden().filter(func(a): return a.pos.distance_to(spel.speler_pos()) < 90.0)
	for i in MAX_AUTOS:
		_vlammen[i].emitting = i < branden.size()
		if _vlammen[i].emitting:
			var a: Auto = branden[i]
			var p := a.pos + a.vooruit() * a.lengte * 0.33
			_vlammen[i].position = Vector3(p.x, a.hoogte + 0.95, p.y)
			_vlammen[i].initial_velocity_max = 2.0 + 3.0 * spel.knal.heet(a)     # steeds hogere vlammen


func _spuit(w: CPUParticles3D, lijn: Array) -> void:
	w.emitting = not lijn.is_empty()
	if w.emitting:
		var weg: Vector3 = lijn[1] - lijn[0]
		var v := weg / DUUR + Vector3(0, VAL * DUUR * 0.5, 0)      # zo komt de straal precies op het vuur uit
		w.position = lijn[0]
		w.direction = v.normalized()
		w.initial_velocity_min = v.length() * 0.96
		w.initial_velocity_max = v.length() * 1.04
