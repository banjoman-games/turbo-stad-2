class_name Kazerne3D
extends Node3D
## Het dak, de roldeuren, het bord en de spullen in de brandweerkazerne (zie Kazerne).

var spel: Spel
var _dak: MeshInstance3D
var _binnenkant: MeshInstance3D      ## alleen getekend als er een deur open is of als je binnen bent
var _deuren: Array[MeshInstance3D] = []


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Kazerne.MIDDEN.x, Kazerne.VLOER, Kazerne.MIDDEN.y)
	rotation.y = -Kazerne.HOEK
	var hal := Kazerne.HAL
	var m := hal.get_center()
	_dak = _doos([[Vector3(m.x, Kazerne.HOOG + 0.2, m.y), Vector3(hal.size.x + 0.5, 0.4, hal.size.y + 0.5), Color(0.82, 0.8, 0.76)],
		[Vector3(m.x - 2.5, Kazerne.HOOG + 0.8, m.y - 3.0), Vector3(1.6, 0.8, 1.6), Color(0.6, 0.62, 0.65)]])
	var latten := []                                    # van boven (y = 0) naar beneden
	for i in 13:
		latten.append([Vector3(0, -(i + 0.5) * Kazerne.DEUR.y / 13.0, 0), Vector3(Kazerne.DEUR.x, Kazerne.DEUR.y / 13.0, 0.1 if i % 2 else 0.16),
			Color(0.8, 0.13, 0.08) if i == 12 else Color(0.88, 0.89, 0.9) if i % 2 == 0 else Color(0.72, 0.73, 0.76)])
	for x in Kazerne.DEUR_X:
		var d := _doos(latten)
		d.position = Vector3(x, Kazerne.DEUR.y, hal.end.y - Kazerne.MUUR * 0.5)
		_deuren.append(d)
	_spullen(hal)
	var bord := Label3D.new()
	bord.text = "BRANDWEER"
	bord.font_size = 128
	bord.outline_size = 24
	bord.pixel_size = 0.0085
	bord.double_sided = false
	bord.modulate = Color(1.0, 0.95, 0.85)
	bord.outline_modulate = Color(0.45, 0.05, 0.03)
	bord.position = Vector3(m.x, Kazerne.DEUR.y + 0.78, hal.end.y + 0.06)
	bord.visibility_range_end = 160.0
	add_child(bord)


## Alle spullen in één mesh: kastjes met jassen en helmen, slangen, de glijpaal en strepen op de vloer.
func _spullen(hal: Rect2) -> void:
	var d := []
	var achter := hal.position.y + Kazerne.MUUR
	var rood := Color(0.8, 0.13, 0.08)
	var geel := Color(0.95, 0.78, 0.1)
	for i in 8:
		var x := hal.position.x + 1.3 + i * 1.02
		d.append([Vector3(x, 1.0, achter + 0.25), Vector3(0.94, 2.0, 0.5), Color(0.3, 0.33, 0.38)])
		d.append([Vector3(x, 1.05, achter + 0.52), Vector3(0.6, 1.1, 0.08), Color(0.2, 0.2, 0.24)])
		d.append([Vector3(x, 0.85, achter + 0.57), Vector3(0.6, 0.1, 0.02), geel])
		d.append([Vector3(x, 2.13, achter + 0.28), Vector3(0.36, 0.26, 0.4), geel if i % 3 else rood])
	for z: float in [-7.0, -4.5, -2.0]:                # opgerolde slangen aan de muur
		d.append([Vector3(hal.end.x - Kazerne.MUUR - 0.12, 1.7, z), Vector3(0.24, 1.0, 1.0), rood])
		d.append([Vector3(hal.end.x - Kazerne.MUUR - 0.16, 1.7, z), Vector3(0.24, 0.4, 0.4), Color(0.85, 0.82, 0.7)])
	d.append([Vector3(hal.end.x - 1.3, Kazerne.HOOG * 0.5, achter + 0.9), Vector3(0.12, Kazerne.HOOG, 0.12), Color(0.95, 0.8, 0.35)])
	d.append([Vector3(hal.end.x - 1.3, 0.1, achter + 0.9), Vector3(1.3, 0.2, 1.3), Color(0.15, 0.3, 0.6)])
	for x in Kazerne.DEUR_X:                            # hier moet je tussen parkeren
		for kant: float in [-1.0, 1.0]:
			d.append([Vector3(x + kant * 1.75, 0.012, -2.2), Vector3(0.14, 0.024, 10.4), geel])
	var m := hal.get_center()
	var wit := Color(0.8, 0.79, 0.74)
	var diep := hal.size.y - Kazerne.MUUR * 2.0
	d.append([Vector3(m.x, Kazerne.HOOG * 0.5, achter + 0.02), Vector3(hal.size.x - 0.8, Kazerne.HOOG, 0.04), wit])
	for kant: float in [-1.0, 1.0]:
		var x := m.x + kant * (hal.size.x * 0.5 - Kazerne.MUUR - 0.02)
		d.append([Vector3(x, Kazerne.HOOG * 0.5, m.y), Vector3(0.04, Kazerne.HOOG, diep), wit.darkened(0.06)])
		d.append([Vector3(x, 0.6, m.y), Vector3(0.07, 1.2, diep), rood.darkened(0.15)])
	for x in Kazerne.DEUR_X:                            # tl-lampen
		for z: float in [-7.5, -3.8, -0.2]:
			d.append([Vector3(x, Kazerne.HOOG - 0.12, z), Vector3(0.3, 0.12, 2.0), Color(1.0, 1.0, 0.94)])
	_binnenkant = _doos(d, true)                                       # binnen brandt altijd licht
	d = []
	var toren := Kazerne.TOREN.get_center()
	d.append([Vector3(toren.x, 11.85, toren.y), Vector3(0.5, 0.7, 0.5), rood])
	var voor := Kazerne.TOREN.end.y + 0.03
	for y: float in [3.0, 5.6, 8.2]:                    # raampjes in de toren
		d.append([Vector3(toren.x, y, voor), Vector3(1.0, 1.3, 0.08), Color(0.35, 0.5, 0.62)])
	_doos(d)


## Losse blokken [midden, maat, kleur] samen in één mesh: één tekenopdracht.
func _doos(blokken: Array, licht := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kubus := BoxMesh.new().get_mesh_arrays()
	var punten: PackedVector3Array = kubus[Mesh.ARRAY_VERTEX]
	var normalen: PackedVector3Array = kubus[Mesh.ARRAY_NORMAL]
	for b: Array in blokken:
		st.set_color(b[2])
		for i: int in kubus[Mesh.ARRAY_INDEX]:
			st.set_normal(normalen[i])
			st.add_vertex(b[0] + punten[i] * b[1])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.8
	if licht:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st.set_material(mat)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	add_child(n)
	return n


func _process(_dt: float) -> void:
	if spel == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	visible = camera.global_position.distance_to(global_position) < Instellingen.kijkafstand
	if not visible:
		return
	# Hangt de camera boven het dak terwijl jij eronder staat, dan halen we het dak even weg.
	var h := spel.speler.hoogte if spel.te_voet else spel.auto.hoogte
	var binnen := Kazerne.binnen(spel.speler_pos(), h)
	_binnenkant.visible = binnen or spel.gebouwen.kazerne.deuren.any(func(d): return d.open > 0.0) \
			or Kazerne.binnen(Vector2(camera.global_position.x, camera.global_position.z), camera.global_position.y)
	_dak.visible = not (binnen and camera.global_position.y > Kazerne.VLOER + Kazerne.HOOG - 0.4)
	for i in _deuren.size():
		var open := spel.gebouwen.kazerne.deuren[i].open
		_deuren[i].visible = open < 0.99
		_deuren[i].scale.y = maxf(1.0 - open, 0.01)            # hij rolt op: alles wat er nog hangt, wordt korter
