class_name Politie3D
extends Node3D
## Het zoeklicht van de politieheli en de hekjes van een wegversperring. De auto's en de heli zelf tekent Autos3D.

var spel: Spel
var _bundel := MeshInstance3D.new()
var _hekken: Array[MeshInstance3D] = []


func start(s: Spel) -> void:
	spel = s
	# Een doorzichtige kegel die een stuk de grond in steekt: zo volgt de lichtvlek vanzelf het landschap.
	var kegel := CylinderMesh.new()
	kegel.top_radius = 0.25
	kegel.bottom_radius = 5.0
	kegel.height = 1.0
	kegel.radial_segments = 14
	kegel.rings = 0
	kegel.cap_top = false
	kegel.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.95, 0.75, 0.1)
	kegel.material = mat
	_bundel.mesh = kegel
	_bundel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bundel.visible = false
	add_child(_bundel)
	# Het naambord boven de deur van het bureau.
	var deur := spel.politie.bureau.deur
	var bord := Label3D.new()
	bord.text = "POLITIEBUREAU"
	bord.font_size = 96
	bord.outline_size = 24
	bord.pixel_size = 0.008
	bord.double_sided = false
	bord.outline_modulate = Color(0.08, 0.12, 0.35)
	bord.position = Vector3(deur.pos.x + deur.naar.x * 1.6, deur.hoogte + 3.5, deur.pos.y + deur.naar.y * 1.6)
	bord.rotation.y = PI * 0.5 - deur.naar.angle()
	bord.visibility_range_end = 120.0
	add_child(bord)
	var hek := _hek_model()
	for i in 3:
		var h := MeshInstance3D.new()
		h.mesh = hek
		h.visible = false
		add_child(h)
		_hekken.append(h)


func _process(_dt: float) -> void:
	if spel == null:
		return
	var heli := spel.politie.heli
	_bundel.visible = heli != null and not heli.weg
	if _bundel.visible:
		var van := Vector3(heli.auto.pos.x, heli.auto.hoogte + 0.5, heli.auto.pos.y)
		var naar := Vector3(heli.licht.x, maxf(0.0, spel.terrein.hoogte(heli.licht)), heli.licht.y)
		naar += (naar - van).normalized() * 3.0
		var y := van - naar
		var x := y.cross(Vector3.FORWARD if absf(y.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
		_bundel.transform = Transform3D(Basis(x, y, x.cross(y.normalized())), (van + naar) * 0.5)
		(_bundel.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = lerpf(0.1, 0.22, spel.klimaat.nacht())
	var v := spel.politie.versperring
	for i in _hekken.size():
		_hekken[i].visible = v != null and i < v.hekken.size()
		if _hekken[i].visible:
			var h := v.hekken[i]
			var b := Basis(Vector3.UP, -h.hoek)
			_hekken[i].transform = Transform3D(b * Basis(Vector3.BACK, -PI * 0.47) if h.om else b, Vector3(h.pos.x, h.hoogte + (0.15 if h.om else 0.0), h.pos.y))


## Een rood-wit hek van 2,2 m breed, dwars op de rijrichting (+x).
func _hek_model() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rood := Color(0.85, 0.12, 0.1)
	var wit := Color(0.95, 0.95, 0.93)
	for i in 5:
		var k := rood if i % 2 == 0 else wit
		Autos3D._kist(st, 0.72, 1.0, Vector4(-0.03, 0.03, -0.03, 0.03), 0.22, 0.22, k, k, (i - 2) * 0.44)
		var k2 := wit if i % 2 == 0 else rood
		Autos3D._kist(st, 0.38, 0.56, Vector4(-0.03, 0.03, -0.03, 0.03), 0.22, 0.22, k2, k2, (i - 2) * 0.44)
	for z: float in [-0.85, 0.85]:
		Autos3D._kist(st, 0.0, 1.05, Vector4(-0.3, -0.24, -0.06, 0.0), 0.04, 0.04, Autos3D.ZWART, Autos3D.ZWART, z)
		Autos3D._kist(st, 0.0, 1.05, Vector4(0.24, 0.3, 0.0, 0.06), 0.04, 0.04, Autos3D.ZWART, Autos3D.ZWART, z)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh
