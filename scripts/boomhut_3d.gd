class_name Boomhut3D
extends Node3D
## De boomhut in 3D: de grote boom, de vier delen (elk een eigen mesh), planken in het bos en de bladerhoop. In eigen meters van Boomhut.

const ZIE := 190.0
const HOUT := Color(0.66, 0.45, 0.25)
const SCHORS := Color(0.36, 0.25, 0.16)

var spel: Spel
var _delen: Array[Node3D] = []
var _dak: MeshInstance3D
var _lampjes: Node3D
var _kruin: MeshInstance3D
var _vlag: MeshInstance3D
var _planken: Array[MeshInstance3D] = []
var _in_hand: MeshInstance3D
var _stapel: MeshInstance3D
var _hamer: MeshInstance3D
var _pet: MeshInstance3D
var _blad: CPUParticles3D
var _plof := 0
var _plank: Mesh
var _tijd := 0.0


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Boomhut.MIDDEN.x, Boomhut.VLOER, Boomhut.MIDDEN.y)
	_maak_boom()
	for i in 4:
		var n := Node3D.new()
		add_child(n)
		_delen.append(n)
	_maak_vloer(_delen[0])
	_maak_hut(_delen[1])
	_maak_glijbaan(_delen[2])
	_maak_post(_delen[3])
	_maak_versiering()
	_plank = Kermis3D.blokken([[Vector3(0, 0.1, 0), Vector3(1.9, 0.07, 0.28), HOUT], [Vector3(0.1, 0.19, 0.05), Vector3(1.7, 0.07, 0.26), HOUT.lightened(0.12), Vector3(0, 0.25, 0)], [Vector3(0, 1.5, 0), Vector3(0.1, 0.5, 0.1), Color(1, 0.9, 0.3)], [Vector3(0, 1.16, 0), Vector3(0.1, 0.1, 0.1), Color(1, 0.9, 0.3)]])
	var d := []
	for i in 4:
		d.append([Vector3(0.5, 1.05 + i * 0.07, 0.03 * (i % 2)), Vector3(0.26, 0.06, 1.8), HOUT.lightened(0.07 * i)])
	_in_hand = _mesh(d, self)
	_in_hand.top_level = true
	_hamer = _mesh([[Vector3(0, 0.22, 0), Vector3(0.05, 0.45, 0.05), HOUT], [Vector3(0, 0.46, 0), Vector3(0.28, 0.11, 0.11), Color(0.35, 0.36, 0.4)]], self)
	_pet = _mesh([[Vector3(0, 0, 0), Vector3(0.28, 0.12, 0.28), Color(0.3, 0.35, 0.2)], [Vector3(0.18, -0.03, 0), Vector3(0.16, 0.04, 0.24), Color(0.3, 0.35, 0.2)], [Vector3(0.13, -0.27, 0), Vector3(0.06, 0.12, 0.2), Color(0.9, 0.9, 0.88)]], self)
	_pet.top_level = true
	_blad = CPUParticles3D.new()
	_blad.emitting = false
	_blad.one_shot = true
	_blad.amount = 40
	_blad.lifetime = 1.6
	_blad.explosiveness = 0.95
	_blad.direction = Vector3.UP
	_blad.spread = 60.0
	_blad.initial_velocity_min = 2.0
	_blad.initial_velocity_max = 5.5
	_blad.gravity = Vector3(0, -6, 0)
	_blad.angular_velocity_max = 300.0
	_blad.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_blad.emission_sphere_radius = 0.9
	_blad.mesh = Kermis3D.blokken([[Vector3.ZERO, Vector3(0.18, 0.02, 0.14), Color(0.85, 0.5, 0.15)]])
	_blad.material_override = Kermis3D.verf()
	_blad.position = Vector3(Boomhut.BLADEREN.x, 0.4, Boomhut.BLADEREN.y)
	add_child(_blad)


func _mesh(d: Array, ouder: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ZIE
	ouder.add_child(mi)
	return mi


static func _v(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, h, p.y)


## Een balk van a naar b.
static func _balk(d: Array, a: Vector3, b: Vector3, dik: float, kleur: Color) -> void:
	var x := (b - a).normalized()
	var z := x.cross(Vector3.UP if absf(x.y) < 0.95 else Vector3.BACK).normalized()
	d.append([(a + b) * 0.5, Vector3(a.distance_to(b), dik, dik), kleur, Basis(x, z.cross(x), z).get_euler()])


func _maak_boom() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ringen := [[-0.5, 1.35], [0.5, 0.95], [1.6, 0.75], [4.5, 0.66], [7.6, 0.58]]
	for i in ringen.size() - 1:
		for j in 9:
			for q: Array in [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]:
				var a: float = q[1] * TAU / 9.0
				var r: float = ringen[q[0]][1] * (1.0 + 0.1 * sin(float(q[1] % 9) * 2.3))
				st.set_color(SCHORS.lightened(0.08 * (j % 3)))
				st.set_normal(Vector3(cos(a), 0, sin(a)))
				st.add_vertex(Vector3(Boomhut.STAM.x + cos(a) * r, ringen[q[0]][0], Boomhut.STAM.y + sin(a) * r))
	var stam := MeshInstance3D.new()
	stam.mesh = st.commit()
	stam.material_override = Kermis3D.verf()
	stam.visibility_range_end = ZIE
	add_child(stam)
	# De kruin: bollen blad achter en opzij, zodat je vanaf de hut kunt kijken.
	var d := []
	var s := Vector3(Boomhut.STAM.x, 0, Boomhut.STAM.y)
	for q: Vector3 in [Vector3(4.2, 7.2, -5.4), Vector3(-2.2, 7.5, -5.2), Vector3(6.0, 7.6, -1.2), Vector3(1.4, 6.9, -6.0)]:      # takken
		_balk(d, s + Vector3(0, 5.9, 0), q, 0.3, SCHORS)
	_mesh(d, self)
	var bol := SphereMesh.new()
	bol.radial_segments = 9
	bol.rings = 4
	bol.radius = 1.0
	bol.height = 2.0
	var vorm := bol.get_mesh_arrays()
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for q: Array in [[Vector3(4.6, 7.9, -5.6), 2.3], [Vector3(1.4, 7.5, -6.4), 2.4], [Vector3(-2.3, 8.0, -5.5), 2.2], [Vector3(6.4, 8.3, -1.6), 2.0], [Vector3(3.3, 9.6, -5.9), 1.9], [Vector3(-0.4, 9.5, -6.2), 1.9], [Vector3(6.4, 9.4, -4.0), 1.7], [Vector3(-4.6, 7.4, -3.9), 1.6]]:
		var groen := Color(0.3, 0.52, 0.12).lightened(0.05 * (n % 3))
		n += 1
		for i: int in vorm[Mesh.ARRAY_INDEX]:
			var p: Vector3 = vorm[Mesh.ARRAY_VERTEX][i]
			st.set_color(groen.lightened(0.12 * p.y) if p.y > 0.0 else groen.darkened(-0.25 * p.y))
			st.set_normal(vorm[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(q[0] + p * q[1] * Vector3(1.0, 0.8, 1.0))
	_kruin = MeshInstance3D.new()
	_kruin.mesh = st.commit()
	_kruin.material_override = Kermis3D.verf()
	_kruin.visibility_range_end = ZIE
	add_child(_kruin)
	# De werkbank en een bordje.
	var w := Boomhut.WERKBANK
	d = [[_v(w, 0.85), Vector3(1.8, 0.1, 0.8), HOUT]]
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.3, 0.3]:
			d.append([_v(w + Vector2(x, z), 0.4), Vector3(0.1, 0.8, 0.1), HOUT.darkened(0.3)])
	d.append([_v(w + Vector2(0.6, 0.1), 0.97), Vector3(0.35, 0.14, 0.2), Color(0.8, 0.2, 0.15)])      # gereedschapskist
	d.append([Vector3(4.6, 0.6, 7.2), Vector3(0.1, 1.5, 0.1), HOUT.darkened(0.3)])
	d.append([Vector3(4.6, 1.3, 7.2), Vector3(2.9, 0.8, 0.08), HOUT])
	_mesh(d, self)
	var l := _label("BOOMHUT\nVerboden voor Klunsbendes", 0.2)
	l.position = Vector3(4.6, 1.3, 7.25)
	add_child(l)
	d = []
	for i in 4:
		d.append([_v(w + Vector2(-0.3, 0.0), 0.93 + i * 0.07), Vector3(1.5, 0.06, 0.26), HOUT.lightened(0.07 * i), Vector3(0, 0.08 * (i % 2), 0)])
	_stapel = _mesh(d, self)


func _label(t: String, groot: float) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = 64
	l.pixel_size = groot / 64.0
	l.outline_size = 12
	l.outline_modulate = Color(0.2, 0.1, 0.03)
	l.double_sided = false
	l.visibility_range_end = 60.0
	return l


## Een hek van palen en een leuning langs elk stuk.
func _hek(d: Array, stukken: Array[Rect2], h: float) -> void:
	for r in stukken:
		var c := r.get_center()
		d.append([_v(c, h + 0.9), Vector3(r.size.x, 0.09, r.size.y), HOUT.darkened(0.12)])
		d.append([_v(c, h + 0.5), Vector3(r.size.x, 0.06, r.size.y * 0.6) if r.size.x > r.size.y else Vector3(r.size.x * 0.6, 0.06, r.size.y), HOUT.darkened(0.2)])
		var lang := maxf(r.size.x, r.size.y)
		var aantal := maxi(1, roundi(lang / 1.3))
		for i in aantal + 1:
			var t := (float(i) / aantal - 0.5) * (lang - 0.1)
			d.append([_v(c + (Vector2(t, 0) if r.size.x > r.size.y else Vector2(0, t)), h + 0.46), Vector3(0.1, 0.92, 0.1), SCHORS.lightened(0.1)])


func _planken_vloer(d: Array, r: Rect2, h: float) -> void:
	var n := roundi(r.size.y / 0.4)
	for i in n:
		d.append([Vector3(r.get_center().x, h - 0.06, r.position.y + (i + 0.5) * r.size.y / n), Vector3(r.size.x, 0.12, r.size.y / n - 0.03), HOUT.lightened(0.08 * (i % 3))])


## Twee touwen met houten treden.
func _ladder(d: Array, p: Vector2, van: float, tot: float) -> void:
	for x: float in [-0.35, 0.35]:
		d.append([_v(p + Vector2(x, 0), (van + tot) * 0.5), Vector3(0.05, tot - van, 0.05), Color(0.85, 0.75, 0.5)])
	var n := int((tot - van) / 0.38)
	for i in n:
		d.append([_v(p, van + 0.25 + i * 0.38), Vector3(0.84, 0.07, 0.1), HOUT.darkened(0.1 * (i % 2))])


func _maak_vloer(n: Node3D) -> void:
	var d := []
	_planken_vloer(d, Boomhut.DEK, Boomhut.HOOG)
	for x: float in [-3.1, 0.0, 3.1]:
		d.append([Vector3(x, Boomhut.HOOG - 0.2, Boomhut.DEK.get_center().y), Vector3(0.2, 0.2, Boomhut.DEK.size.y), SCHORS])
	for q: Vector2 in [Vector2(-3.1, -2.7), Vector2(-3.1, 3.1), Vector2(3.1, 3.1)]:      # schoren naar de stam
		_balk(d, Vector3(Boomhut.STAM.x, 2.2, Boomhut.STAM.y), _v(q, Boomhut.HOOG - 0.25), 0.2, SCHORS)
	_hek(d, Boomhut.hekken(), Boomhut.HOOG)
	_ladder(d, Boomhut.LADDER + Vector2(0, 0.06), 0.1, Boomhut.HOOG + 0.1)
	_mesh(d, n)


func _maak_hut(n: Node3D) -> void:
	var d := []
	const MUUR := 2.15
	for r in Boomhut.muren():
		var c := r.get_center()
		var plat := r.size.x > r.size.y
		var lang := maxf(r.size.x, r.size.y)
		var gat := lang > 3.0                            # in de lange muren een raam
		for i in 5:
			var h := Boomhut.HOOG + (i + 0.5) * MUUR / 5.0
			var kleur := HOUT.darkened(0.1).lightened(0.09 * (i % 2))
			if gat and (i == 2 or i == 3):
				for k: float in [-1.0, 1.0]:
					var stuk := lang * 0.5 - 0.55
					var q := c + (Vector2(k * (0.55 + stuk * 0.5), 0) if plat else Vector2(0, k * (0.55 + stuk * 0.5)))
					d.append([_v(q, h), Vector3(stuk, MUUR / 5.0 - 0.02, 0.12) if plat else Vector3(0.12, MUUR / 5.0 - 0.02, stuk), kleur])
			else:
				d.append([_v(c, h), Vector3(r.size.x, MUUR / 5.0 - 0.02, r.size.y), kleur])
	var b := Boomhut.HUT
	d.append([Vector3(Boomhut.DEUR, Boomhut.HOOG + 2.0, b.end.y - 0.06), Vector3(1.1, 0.3, 0.14), SCHORS])
	# Binnen: kleed, kistje met een strip, en de hangmat.
	d.append([Vector3(-0.9, Boomhut.HOOG + 0.02, -0.7), Vector3(1.6, 0.03, 1.5), Color(0.75, 0.2, 0.2)])
	d.append([Vector3(-0.9, Boomhut.HOOG + 0.03, -0.7), Vector3(1.1, 0.03, 1.0), Color(0.95, 0.8, 0.3)])
	d.append([Vector3(0.1, Boomhut.HOOG + 0.25, -2.2), Vector3(0.7, 0.5, 0.6), HOUT.darkened(0.3)])
	d.append([Vector3(0.1, Boomhut.HOOG + 0.52, -2.2), Vector3(0.4, 0.04, 0.3), Color(0.2, 0.5, 0.9), Vector3(0, 0.3, 0)])
	var m := _v(Boomhut.HANGMAT, Boomhut.HOOG)
	for i in 7:
		var t := i / 6.0 * 2.0 - 1.0
		d.append([m + Vector3(0, 0.38 + 0.28 * t * t, t * 1.0), Vector3(0.75, 0.05, 0.36), [Color(0.95, 0.5, 0.15), Color(0.95, 0.9, 0.8)][i % 2], Vector3(-t * 0.5, 0, 0)])
	_balk(d, m + Vector3(0, 0.7, 1.15), m + Vector3(0, 1.5, 1.9), 0.05, Color(0.85, 0.75, 0.5))
	_balk(d, m + Vector3(0, 0.7, -1.15), m + Vector3(0, 1.5, -1.8), 0.05, Color(0.85, 0.75, 0.5))
	_mesh(d, n)
	# Het dak apart: dat gaat weg als je binnen bent.
	var top := Boomhut.HOOG + MUUR
	var mid := b.get_center()
	d = []
	for kant: float in [-1.0, 1.0]:
		for i in 5:
			var t := (i + 0.5) / 5.0
			d.append([Vector3(mid.x + kant * t * 2.35, top + 1.15 - t * 1.2, mid.y), Vector3(0.62, 0.1, b.size.y + 0.7), Color(0.62, 0.22, 0.14).lightened(0.09 * (i % 2)), Vector3(0, 0, -kant * 0.47)])
	for z: float in [b.position.y + 0.06, b.end.y - 0.06]:
		for i in 3:
			d.append([Vector3(mid.x, top + 0.17 + i * 0.32, z), Vector3(3.3 - i * 1.25, 0.3, 0.1), HOUT.lightened(0.06 * i)])
	_dak = _mesh(d, n)


func _maak_glijbaan(n: Node3D) -> void:
	var d := []
	var lang := Boomhut.kromme().get_baked_length()
	var stuks := int(lang / 0.55)
	for i in stuks:
		var t := Boomhut.goot((i + 0.5) * lang / stuks)
		var e := t.basis.get_euler()
		var kleur := Color(0.95, 0.75, 0.1) if i % 2 == 0 else Color(0.98, 0.82, 0.25)
		d.append([t.origin - t.basis.y * 0.08, Vector3(0.68, 0.08, 0.8), kleur, e])
		for k: float in [-0.43, 0.43]:
			d.append([t.origin + t.basis.y * 0.1 + t.basis.z * k, Vector3(0.68, 0.34, 0.08), Color(0.85, 0.25, 0.15), e])
	for p: Vector3 in [Vector3(6.6, 3.85, 0.5), Vector3(7.0, 2.6, -3.9), Vector3(1.6, 1.5, -5.6)]:
		d.append([Vector3(p.x, p.y * 0.5 - 0.15, p.z), Vector3(0.2, p.y, 0.2), SCHORS])
	for i in 26:                                       # de berg bladeren
		var a := i * 2.4
		var r := 0.28 * sqrt(float(i))
		d.append([Vector3(Boomhut.BLADEREN.x + cos(a) * r, 0.32 - r * 0.16, Boomhut.BLADEREN.y + sin(a) * r), Vector3(0.75, 0.3, 0.6), [Color(0.85, 0.5, 0.15), Color(0.75, 0.3, 0.12), Color(0.9, 0.7, 0.2)][i % 3], Vector3(0.3 * sin(a), a, 0.3 * cos(a))])
	_mesh(d, n)


func _maak_post(n: Node3D) -> void:
	var d := []
	_planken_vloer(d, Boomhut.NEST_DEK, Boomhut.NEST)
	for q: Vector2 in [Vector2(0.7, -0.95), Vector2(3.2, -3.1), Vector2(0.7, -3.1), Vector2(3.2, -0.95)]:
		_balk(d, Vector3(Boomhut.STAM.x, Boomhut.NEST - 1.5, Boomhut.STAM.y), _v(q, Boomhut.NEST - 0.15), 0.16, SCHORS)
	_hek(d, Boomhut.nest_hekken(), Boomhut.NEST)
	_ladder(d, Boomhut.NEST_LADDER + Vector2(0, 0.05), Boomhut.HOOG, Boomhut.NEST + 0.1)
	var k := _v(Boomhut.KIJKER + Vector2(-0.3, -0.05), Boomhut.NEST)
	d.append([k + Vector3(0, 0.55, 0), Vector3(0.08, 1.1, 0.08), SCHORS])
	d.append([k + Vector3(0, 1.2, -0.1), Vector3(0.16, 0.16, 0.7), Color(0.8, 0.6, 0.2)])
	d.append([k + Vector3(0, 1.2, -0.5), Vector3(0.22, 0.22, 0.2), Color(0.2, 0.2, 0.25)])
	_mesh(d, n)


func _maak_versiering() -> void:
	_lampjes = Node3D.new()
	add_child(_lampjes)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var d := []
	var hoeken := [Vector3(-3.35, 5.7, 3.35), Vector3(0.0, 5.75, 3.35), Vector3(1.8, 5.7, 3.35)]
	hoeken.append_array([Vector3(3.35, 5.7, 3.35), Vector3(3.35, 5.7, -2.9)])
	for i in hoeken.size() - 1:
		for j in 6:
			var t := j / 6.0
			var p: Vector3 = (hoeken[i] as Vector3).lerp(hoeken[i + 1], t)
			if i != 2:
				d.append([p - Vector3(0, 0.25 * sin(t * PI), 0), Vector3(0.12, 0.14, 0.12), [Color(1, 0.35, 0.3), Color(1, 0.85, 0.3), Color(0.4, 0.9, 0.45), Color(0.4, 0.7, 1.0)][(i * 6 + j) % 4]])
	d.append([Vector3(-0.9, Boomhut.HOOG + 1.9, -0.8), Vector3(0.2, 0.25, 0.2), Color(1.0, 0.9, 0.55)])      # de lamp in de hut
	var mi := _mesh(d, _lampjes)
	mi.material_override = m
	var vlag := [[Vector3(0, 1.3, 0), Vector3(0.07, 2.6, 0.07), Color(0.9, 0.9, 0.9)]]
	for i in 5:
		vlag.append([Vector3(0.18 + i * 0.25, 2.2, 0.04 * sin(i * 1.5)), Vector3(0.26, 0.75, 0.04), Color(0.9, 0.2, 0.2) if i % 2 == 0 else Color(1.0, 0.85, 0.2)])
	_vlag = _mesh(vlag, _lampjes)
	_vlag.position = Vector3(3.3, Boomhut.NEST, -3.2)


func _process(dt: float) -> void:
	if spel == null:
		return
	var b := spel.boomhut
	var waar := spel.speler_pos()
	visible = waar.distance_to(Boomhut.MIDDEN) < ZIE + 20.0
	if not visible:
		return
	_tijd += dt
	for i in 4:
		_delen[i].visible = b.gebouwd > i
	_dak.visible = not b.in_de_hut()
	if b.doet == Boomhut.Doet.KIJK:                    # niets voor de verrekijker
		_delen[3].visible = false
	_vlag.visible = b.doet != Boomhut.Doet.KIJK
	_kruin.visible = b.doet != Boomhut.Doet.KIJK
	_lampjes.visible = b.gebouwd >= 4
	_vlag.rotation.y = 0.5 + 0.25 * sin(_tijd * 1.3)
	_stapel.visible = b.doet == Boomhut.Doet.TIMMER
	while _planken.size() < b.planken.size():
		var mi := MeshInstance3D.new()
		mi.mesh = _plank
		mi.material_override = Kermis3D.verf()
		mi.top_level = true
		mi.visibility_range_end = 80.0
		add_child(mi)
		_planken.append(mi)
	for i in _planken.size():
		_planken[i].visible = i < b.planken.size()
		if _planken[i].visible:
			var q := b.planken[i]
			_planken[i].global_position = Vector3(q.x, q.z, q.y)
			_planken[i].rotation.y = _tijd * 0.8 + i
	var sp := spel.speler
	_in_hand.visible = b.in_hand > 0 and b.doet == Boomhut.Doet.NIETS and spel.te_voet and not spel.reist() and not sp.zwemt and sp.klimt == null
	if _in_hand.visible:
		_in_hand.global_position = Vector3(sp.pos.x, sp.hoogte, sp.pos.y)
		_in_hand.rotation.y = -sp.hoek
		_in_hand.scale = Vector3(1, 1, 1)
	_hamer.visible = b.doet == Boomhut.Doet.TIMMER
	if _hamer.visible:                                 # hij zwaait mee met de balk
		_hamer.position = _v(Boomhut.WERKBANK + Vector2(-0.3, 0.1), 1.2 + 0.25 * (1.0 - sp.gooit))
		_hamer.rotation = Vector3(0, 0, b.naald * 0.9)
	var v := b.baas.v
	_pet.visible = v != null and v.staat == Voetganger.Staat.WACHT
	if _pet.visible:
		_pet.global_position = Vector3(v.pos.x, v.hoogte + 1.84, v.pos.y)
		_pet.rotation.y = -v.hoek
	if _plof != b.plof:
		_plof = b.plof
		_blad.restart()
