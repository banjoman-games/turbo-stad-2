class_name Kazerne3D
extends Node3D
## Het dak, de roldeuren, het bord en de spullen in de brandweerkazerne (zie Kazerne).

var spel: Spel
var _dak: MeshInstance3D
var _boven: MeshInstance3D           ## buitenkant van de slaapkamer
var _bovenin: MeshInstance3D         ## en wat erin staat
var _binnenkant: MeshInstance3D      ## alleen getekend als er een deur open is of als je binnen bent
var _deuren: Array[MeshInstance3D] = []


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Kazerne.MIDDEN.x, Kazerne.VLOER, Kazerne.MIDDEN.y)
	rotation.y = -Kazerne.HOEK
	var hal := Kazerne.HAL
	var m := hal.get_center()
	var delen := []
	for r in Kazerne.vloerdelen():
		delen.append(_plak(r, Kazerne.HOOG, Kazerne.ETAGE, Color(0.82, 0.8, 0.76)))
	_dak = _doos(delen)
	_slaapkamer()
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
	d.append([Vector3(Kazerne.PAAL.x, Kazerne.HOOG * 0.5, Kazerne.PAAL.y), Vector3(0.12, Kazerne.HOOG, 0.12), Color(0.95, 0.8, 0.35)])
	d.append([Vector3(Kazerne.PAAL.x, 0.1, Kazerne.PAAL.y), Vector3(1.3, 0.2, 1.3), Color(0.15, 0.3, 0.6)])
	var l := Kazerne.LADDER
	for kant: float in [-0.42, 0.42]:                  # de ladder, met een stukje om je bovenaan vast te houden
		d.append([Vector3(l.x + kant, 3.45, l.y), Vector3(0.07, 6.9, 0.09), rood])
	for i in 17:
		d.append([Vector3(l.x, 0.35 + i * 0.35, l.y), Vector3(0.8, 0.05, 0.06), Color(0.85, 0.86, 0.88)])
	d.append(_plak(Kazerne.KAST, 0.0, Kazerne.KAST_HOOG, Color(0.24, 0.36, 0.5)))
	d.append(_plak(Kazerne.KAST.grow(0.03), 1.05, 1.12, geel))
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


## De verdieping: bakstenen muren met ramen, en binnen vier bedden (het gele is voor de speler) met lampjes, een kleed en een tafel.
func _slaapkamer() -> void:
	var b := Kazerne.BOVEN
	var m := b.get_center()
	var v := Kazerne.ETAGE
	var top := Kazerne.BOVEN_HOOG
	var d := []
	for r in Kazerne.bovenmuren():
		d.append(_plak(r, v, top, Kazerne.BAKSTEEN))
	d.append(_plak(b.grow(0.25), top, top + 0.4, Color(0.82, 0.8, 0.76)))
	d.append([Vector3(m.x - 2.5, top + 0.8, m.y), Vector3(1.6, 0.8, 1.6), Color(0.6, 0.62, 0.65)])
	var glas := Color(0.35, 0.5, 0.62)
	var wit := Color(0.9, 0.9, 0.88)
	for i in 4:                                        # ramen aan de voorkant
		var x := b.position.x + 1.9 + i * 2.95
		d.append([Vector3(x, v + 1.6, b.end.y + 0.02), Vector3(1.7, 1.3, 0.06), wit])
		d.append([Vector3(x, v + 1.6, b.end.y + 0.04), Vector3(1.5, 1.1, 0.06), glas])
	for z: float in [-8.6, -5.8]:
		d.append([Vector3(b.end.x + 0.02, v + 1.6, z), Vector3(0.06, 1.3, 1.5), wit])
		d.append([Vector3(b.end.x + 0.04, v + 1.6, z), Vector3(0.06, 1.1, 1.3), glas])
	_boven = _doos(d)

	d = []
	var behang := Color(0.72, 0.79, 0.84)
	var hoog := top - v
	var y := v + hoog * 0.5
	var n := b.grow(-Kazerne.MUUR - 0.02)
	d.append([Vector3(m.x, y, n.position.y), Vector3(n.size.x, hoog, 0.04), behang])
	d.append([Vector3(m.x, y, n.end.y), Vector3(n.size.x, hoog, 0.04), behang.darkened(0.05)])
	d.append([Vector3(n.position.x, y, m.y), Vector3(0.04, hoog, n.size.y), behang.darkened(0.1)])
	d.append([Vector3(n.end.x, y, m.y), Vector3(0.04, hoog, n.size.y), behang.darkened(0.1)])
	d.append([Vector3(m.x, top - 0.02, m.y), Vector3(n.size.x, 0.04, n.size.y), Color(0.86, 0.86, 0.84)])
	var hout := Color(0.62, 0.45, 0.28)
	for r in Kazerne.vloerdelen():                     # houten vloer, alleen in de kamer
		var stuk := r.intersection(n)
		if stuk.has_area():
			d.append(_plak(stuk, v, v + 0.015, hout))
	d.append(_plak(Rect2(-3.6, -7.6, 4.6, 1.9), v, v + 0.03, Color(0.7, 0.2, 0.16)))
	d.append(_plak(Rect2(-3.35, -7.35, 4.1, 1.4), v, v + 0.036, Color(0.86, 0.72, 0.4)))
	var dekens := [Color(0.8, 0.2, 0.15), Color(0.2, 0.4, 0.7), Color(0.25, 0.55, 0.35), Color(0.95, 0.75, 0.15)]
	for i in Kazerne.BEDDEN.size():
		var x := Kazerne.BEDDEN[i]
		d.append([Vector3(x, v + 0.2, -9.3), Vector3(1.1, 0.4, 2.1), hout.darkened(0.3)])
		d.append([Vector3(x, v + 0.44, -8.95), Vector3(1.02, 0.12, 1.36), dekens[i]])
		d.append([Vector3(x, v + 0.44, -9.97), Vector3(1.02, 0.1, 0.68), wit])
		d.append([Vector3(x, v + 0.52, -10.05), Vector3(0.7, 0.12, 0.4), Color.WHITE])
		d.append([Vector3(x, v + 0.55, -10.36), Vector3(1.1, 1.1, 0.06), hout.darkened(0.4)])
		d.append([Vector3(x + 0.85, v + 0.25, -10.1), Vector3(0.4, 0.5, 0.4), hout.darkened(0.15)])
		d.append([Vector3(x + 0.85, v + 0.62, -10.1), Vector3(0.18, 0.24, 0.18), Color(1.0, 0.92, 0.6)])
	for i in 4:                                        # de ramen, van binnen
		d.append([Vector3(b.position.x + 1.9 + i * 2.95, v + 1.6, n.end.y - 0.03), Vector3(1.5, 1.1, 0.04), Color(0.6, 0.8, 0.92)])
	d.append([Vector3(Kazerne.PAAL.x, v + hoog * 0.5 - 0.2, Kazerne.PAAL.y), Vector3(0.12, hoog + 0.4, 0.12), Color(0.95, 0.8, 0.35)])
	for g: Rect2 in [Kazerne.PAALGAT, Kazerne.LADDERGAT]:       # gele rand: pas op, gat!
		for r: Rect2 in [Rect2(g.position.x - 0.12, g.position.y, 0.12, g.size.y), Rect2(g.position.x - 0.12, g.end.y, g.size.x + 0.12, 0.12)]:
			d.append(_plak(r, v, v + 0.03, Color(0.95, 0.78, 0.1)))
	d.append([Vector3(m.x, top - 0.1, m.y), Vector3(3.0, 0.1, 0.3), Color(1.0, 1.0, 0.94)])
	_bovenin = _doos(d, true)


## Een blok op de plattegrond r, van hoogte a tot b.
func _plak(r: Rect2, a: float, b: float, kleur: Color) -> Array:
	var c := r.get_center()
	return [Vector3(c.x, (a + b) * 0.5, c.y), Vector3(r.size.x, b - a, r.size.y), kleur]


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
	var p := Vector2(camera.global_position.x, camera.global_position.z)
	var y := camera.global_position.y
	var boven := Kazerne.boven(spel.speler_pos(), h)
	_bovenin.visible = boven or Kazerne.boven(p, y)
	_binnenkant.visible = binnen or boven or spel.gebouwen.kazerne.deuren.any(func(d): return d.open > 0.0) \
			or Kazerne.binnen(p, y)
	_dak.visible = not (binnen and y > Kazerne.VLOER + Kazerne.HOOG - 0.4)
	_boven.visible = _dak.visible and not (boven and y > Kazerne.VLOER + Kazerne.BOVEN_HOOG - 0.3)
	for i in _deuren.size():
		var open := spel.gebouwen.kazerne.deuren[i].open
		_deuren[i].visible = open < 0.99
		_deuren[i].scale.y = maxf(1.0 - open, 0.01)            # hij rolt op: alles wat er nog hangt, wordt korter
