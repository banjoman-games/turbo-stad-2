class_name Gadgets3D
extends Node3D
## De wolk van een rookbom, en een schaduwvlek op de grond onder iemand die valt of zweeft.

var spel: Spel
var _ijs: Array[MeshInstance3D] = []
var _ijs_verf := StandardMaterial3D.new()
var _buit := MeshInstance3D.new()
var _ijs_te_zien := false
var _rook := CPUParticles3D.new()
var _vlek := MeshInstance3D.new()
var _stof := CPUParticles3D.new()    ## als je over de grond rolt
const BROEKEN := 6                  ## zoveel brandende broeken tegelijk zie je
var _broeken: Array[CPUParticles3D] = []
var _vuur := CPUParticles3D.new()    ## na een hete peper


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
	var vlam := BoxMesh.new()
	vlam.size = Vector3.ONE * 0.3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	vlam.material = mat
	_vuur.mesh = vlam
	_vuur.emitting = false
	_vuur.amount = 60
	_vuur.lifetime = 0.55
	_vuur.local_coords = false
	_vuur.spread = 13.0
	_vuur.gravity = Vector3(0, 2.5, 0)
	_vuur.initial_velocity_min = 8.0
	_vuur.initial_velocity_max = 11.5
	_vuur.color_ramp = Hulp3D.vuur_verloop()
	var groei := Curve.new()                         # klein bij je mond, dan een grote wolk vuur
	groei.max_value = 2.0
	groei.add_point(Vector2(0, 0.2))
	groei.add_point(Vector2(0.6, 1.7))
	groei.add_point(Vector2(1, 0.4))
	_vuur.scale_amount_curve = groei
	_vuur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vuur)
	for i in BROEKEN:
		var b := CPUParticles3D.new()
		b.mesh = vlam
		b.emitting = false
		b.visible = false
		b.amount = 16
		b.lifetime = 0.5
		b.local_coords = false
		b.direction = Vector3.UP
		b.spread = 25.0
		b.gravity = Vector3(0, 2.0, 0)
		b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		b.emission_sphere_radius = 0.16
		b.initial_velocity_min = 0.6
		b.initial_velocity_max = 1.6
		b.scale_amount_min = 0.4
		b.scale_amount_max = 0.9
		b.color_ramp = _vuur.color_ramp
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_broeken.append(b)
	_stof.mesh = vlam                                # hetzelfde blokje, maar dan zandkleurig
	_stof.emitting = false
	_stof.amount = 26
	_stof.lifetime = 0.7
	_stof.local_coords = false
	_stof.direction = Vector3.UP
	_stof.spread = 70.0
	_stof.gravity = Vector3(0, -2.0, 0)
	_stof.initial_velocity_min = 0.8
	_stof.initial_velocity_max = 2.4
	_stof.scale_amount_min = 0.3
	_stof.scale_amount_max = 0.9
	_stof.color = Color(0.7, 0.66, 0.58)
	_stof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stof)
	var plat := _vlak(BaseMaterial3D.BILLBOARD_DISABLED)
	plat.orientation = PlaneMesh.FACE_Y
	(plat.material as StandardMaterial3D).albedo_color = Color(0, 0, 0, 0.75)
	_vlek.mesh = plat
	_vlek.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vlek)
	_ijs_verf.albedo_color = Color(0.72, 0.9, 1.0)
	_ijs_verf.roughness = 0.15
	var lap := BoxMesh.new()
	lap.size = Vector3(0.06, 0.22, 0.3)
	var stof := StandardMaterial3D.new()
	stof.albedo_color = Voetganger.BROEKEN[1].lightened(0.15)
	_buit.mesh = lap
	_buit.material_override = stof
	_buit.visible = false
	add_child(_buit)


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
	_vuur.emitting = g.vuur > 0.0
	_stof.emitting = s.rolt and not s.in_lucht and s.rol_v.length() > 2.0
	if _stof.emitting:
		_stof.position = Vector3(s.pos.x, s.hoogte + 0.1, s.pos.y)
	if _vuur.emitting:
		var mond := s.pos + s.vooruit() * 0.3 * s.vorm.x
		_vuur.position = Vector3(mond.x, s.hoogte + 1.55 * s.vorm.y, mond.y)
		_vuur.direction = Vector3(s.vooruit().x, -0.08, s.vooruit().y)
	var nr := 0
	for v in spel.voetgangers.mensen:
		if v.staat == Voetganger.Staat.BRAND and nr < BROEKEN:
			_broeken[nr].visible = true
			_broeken[nr].emitting = true
			_broeken[nr].position = Vector3(v.pos.x, v.hoogte + 0.85, v.pos.y) - Vector3(cos(v.hoek), 0, sin(v.hoek)) * 0.12
			nr += 1
	while nr < BROEKEN and _broeken[nr].visible:
		_broeken[nr].visible = false
		nr += 1
	_dierenkracht()
	var hoog := g.ruimte() if spel.te_voet and s.in_lucht else 0.0
	_vlek.visible = hoog > 1.0
	if _vlek.visible:
		_vlek.position = Vector3(s.pos.x, s.hoogte - hoog + 0.15, s.pos.y)
		_vlek.scale = Vector3.ONE * ((3.5 if s.parachute else 1.4) + minf(hoog, 60.0) * 0.05)


## Het ijs van de pinguïn, en het stuk broek in de bek van de hond.
func _dierenkracht() -> void:
	var k := spel.huisdier.kracht
	if k.ijs.is_empty() and k.buit <= 0.0 and not _ijs_te_zien:
		return
	_ijs_te_zien = not k.ijs.is_empty() or k.buit > 0.0
	while _ijs.size() < k.ijs.size():
		var schijf := CylinderMesh.new()
		schijf.top_radius = Dierkracht.IJS_STRAAL
		schijf.bottom_radius = Dierkracht.IJS_STRAAL + 0.1
		schijf.height = 0.06
		schijf.radial_segments = 11
		schijf.rings = 0
		var mi := MeshInstance3D.new()
		mi.mesh = schijf
		mi.material_override = _ijs_verf
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_ijs.append(mi)
	for i in _ijs.size():
		_ijs[i].visible = i < k.ijs.size()
		if _ijs[i].visible:
			var y := k.ijs[i]
			_ijs[i].position = Vector3(y.pos.x, y.hoogte + 0.05 + i * 0.004, y.pos.y)      # niet precies even hoog: dat flikkert
			_ijs[i].rotation.y = i * 1.3
			_ijs[i].scale = Vector3.ONE * clampf(y.tijd / 2.0, 0.05, 1.0)
	var d := spel.huisdier.dier
	_buit.visible = k.buit > 0.0 and d != null and not d.mee
	if _buit.visible:
		var p := d.pos + Vector2.from_angle(d.hoek) * 0.66 * d.maat
		_buit.position = Vector3(p.x, d.hoogte + 0.56 * d.maat, p.y)
		_buit.rotation.y = -d.hoek
