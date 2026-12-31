class_name Circuit3D
extends Node3D
## Circuit Bochtvoort in 3D: de baan is één mesh, alles eromheen ook. Los zijn alleen de startlampen, de namen boven
## de tegenstanders en de confetti.

const ZIE := 520.0

var spel: Spel
var _lampen: Array[MeshInstance3D] = []
var _namen: Array[Label3D] = []
var _confetti := CPUParticles3D.new()
var _uit := _stof(Color(0.16, 0.05, 0.05), false)
var _rood := _stof(Color(1.0, 0.1, 0.08), true)
var _groen := _stof(Color(0.2, 1.0, 0.3), true)


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Circuit.MIDDEN.x, Circuit.VLOER, Circuit.MIDDEN.y)
	rotation.y = -Circuit.HOEK
	_maak_baan()
	var d := []
	_maak_pits(d)
	_maak_tribune(d)
	_maak_start(d)
	_maak_rand(d)
	_maak_podium(d)
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ZIE
	add_child(mi)
	for i in 5:
		var lamp := MeshInstance3D.new()
		var bol := BoxMesh.new()
		bol.size = Vector3(0.2, 0.75, 0.75)
		lamp.mesh = bol
		lamp.material_override = _uit
		lamp.position = Vector3(Circuit.START_X - 0.6, 6.0, Circuit.RECHT_Y - 2.4 + i * 1.2)
		lamp.visibility_range_end = 200.0
		add_child(lamp)
		_lampen.append(lamp)
	for i in range(1, Races.NAMEN.size()):
		var l := _label(Races.NAMEN[i], Vector3.ZERO, 0.75, Circuit.KLEUREN[i].lightened(0.35))
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.visibility_range_end = 70.0
		l.visible = false
		_namen.append(l)
	_maak_confetti()


func _process(_dt: float) -> void:
	if spel == null:
		return
	var r := spel.races
	_confetti.emitting = r.fase == Races.Fase.HULDE and r.uitslag in [1, 2, 3] and r.tijd < 8.0
	for i in 5:
		_lampen[i].material_override = _groen if r.lampen < 0 else _rood if i < r.lampen else _uit
	for i in _namen.size():
		_namen[i].visible = r.fase != Races.Fase.NIETS and r.rijders.size() > i + 1
		if _namen[i].visible:
			var a := r.rijders[i + 1].auto
			var q := Circuit.eigen(a.pos)
			_namen[i].position = Vector3(q.x, 1.9, q.y)


static func _stof(kleur: Color, licht: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = kleur
	if licht:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


# ---------------------------------------------------------------- de baan

func _maak_baan() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for v: Array in vlakken():
		st.set_color(v[1])
		st.set_uv2(Vector2(v[2], 0))
		var p: Array = v[0]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(Vector3(p[k].x, 0.05, p[k].y))
	var los := Vliegveld3D.maak_baan([[Rect2(0, 0, 1, 1), Color.WHITE, 0]])      # alleen om het materiaal te lenen
	var mat := los.mesh.surface_get_material(0)
	los.free()
	# Het pad van de weg volgt de grond.
	var r := Circuit.PAD
	st.set_color(Circuit.ASFALT)
	st.set_uv2(Vector2.ZERO)
	for j in int(r.size.y / 2.0):
		for i in int(r.size.x / 2.0):
			for k: Vector2 in [Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 0), Vector2(2, 2), Vector2(0, 2)]:
				var p := r.position + Vector2(i, j) * 2.0 + k
				var w := Circuit.plek(p)
				st.add_vertex(Vector3(p.x, spel.terrein.bereken(w.x, w.y) - Circuit.VLOER + 0.05, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


static func _rechthoek(r: Rect2) -> Array:
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]


## Alles wat plat op de grond ligt: [vier hoeken met de klok mee, kleur, laag]. Ook voor 2D.
static func vlakken() -> Array:
	var uit := [[_rechthoek(Circuit.TERRAS), Circuit.ASFALT.lightened(0.08), 0], [_rechthoek(Rect2(-60, -53, 100, 11)), Circuit.ASFALT.lightened(0.08), 0]]
	var half := Circuit.BREED * 0.5
	var n := Circuit.lijn.size()
	for i in n:
		var a := i * Circuit.stap
		var b := a + Circuit.stap
		var strook := func(van: float, tot: float, kleur: Color, laag: int, erbij_a := 0.0, erbij_b := 0.0) -> void:
			uit.append([[Circuit.op(a, van + erbij_a), Circuit.op(b, van + erbij_b), Circuit.op(b, tot + erbij_b), Circuit.op(a, tot + erbij_a)], kleur, laag])
		var pa := Circuit.pit_kant(a)
		var pb := Circuit.pit_kant(b)
		if pa < 0.0 or pb < 0.0:
			strook.call(-Circuit.PITBREED * 0.5, Circuit.PITBREED * 0.5, Circuit.ASFALT.lightened(0.05), 0, pa, pb)
			if pa < -9.0 and i % 2 == 0:
				strook.call(Circuit.PITBREED * 0.5 - 0.2, Circuit.PITBREED * 0.5, Circuit.WIT, 2, pa, pb)
		strook.call(-half, half, Circuit.ASFALT, 1)
		var krom := maxf(absf(Circuit.bocht[i]), maxf(absf(Circuit.bocht[posmod(i - 4, n)]), absf(Circuit.bocht[(i + 4) % n])))
		if krom > 0.022:                           # rood-wit in de bochten
			var kleur := Circuit.ROOD if i % 2 == 0 else Circuit.WIT
			strook.call(-half - 0.5, -half + 0.4, kleur, 2)
			strook.call(half - 0.4, half + 0.5, kleur, 2)
		else:
			strook.call(-half + 0.1, -half + 0.35, Circuit.WIT, 2)
			strook.call(half - 0.35, half - 0.1, Circuit.WIT, 2)
	for i in 2:                                    # geblokte startstreep
		for k in 11:
			uit.append([_rechthoek(Rect2(Circuit.START_X + i, Circuit.RECHT_Y - half + k, 1, 1)), Circuit.WIT if (i + k) % 2 == 0 else Color(0.08, 0.08, 0.1), 3])
	for i in 6:                                    # startplekken en pitvakken
		var y := Circuit.RECHT_Y + (2.6 if i % 2 == 0 else -2.6)
		var x := Circuit.START_X - 9.0 - i * 7.0 + 2.6
		uit.append([_rechthoek(Rect2(x, y - 1.4, 0.25, 2.8)), Circuit.WIT, 3])
		for z: float in [-1.4, 1.2]:
			uit.append([_rechthoek(Rect2(x - 2.0, y + z, 2.0, 0.2)), Circuit.WIT, 3])
		var m := Circuit.box(i)
		var geel: Color = Color(1.0, 0.8, 0.1) if i == 0 else Circuit.KLEUREN[i].darkened(0.25)
		uit.append([_rechthoek(Rect2(m.x - 3.2, m.y - 1.9, 6.4, 3.8)), geel, 2])
		uit.append([_rechthoek(Rect2(m.x - 2.9, m.y - 1.6, 5.8, 3.2)), Circuit.ASFALT, 3])
	return uit


# ---------------------------------------------------------------- eromheen

func _mens(d: Array, p: Vector3, shirt: Color, nr: int) -> void:
	d.append([p + Vector3(0, 0.45, 0), Vector3(0.34, 0.9, 0.5), shirt])
	d.append([p + Vector3(0, 1.08, 0), Vector3(0.3, 0.32, 0.3), [Color(0.95, 0.76, 0.6), Color(0.55, 0.36, 0.24), Color(0.8, 0.58, 0.42)][nr % 3]])


func _maak_pits(d: Array) -> void:
	var g := Circuit.GEBOUW
	var m := g.get_center()
	d.append([Vector3(m.x, 2.5, m.y), Vector3(g.size.x, 5.0, g.size.y), Color(0.86, 0.87, 0.9)])
	d.append([Vector3(m.x, 5.15, m.y + 1.0), Vector3(g.size.x + 1.0, 0.3, g.size.y + 3.0), Color(0.75, 0.12, 0.14)])
	for i in 7:
		var x := -52.5 + i * 13.0
		d.append([Vector3(x, 2.5, g.end.y + 0.1), Vector3(0.8, 5.0, 0.4), Color(0.75, 0.12, 0.14)])
	for i in 6:
		var b := Circuit.box(i)
		d.append([Vector3(b.x, 1.7, g.end.y + 0.02), Vector3(9.0, 3.4, 0.1), Color(0.14, 0.15, 0.18)])      # de open deur
		d.append([Vector3(b.x, 3.9, g.end.y + 0.05), Vector3(9.0, 0.8, 0.2), Circuit.KLEUREN[i]])
		_label("JIJ" if i == 0 else Races.NAMEN[i].to_upper(), Vector3(b.x, 3.9, g.end.y + 0.18), 0.62, Color.WHITE)
		for k in 4:                                # nieuwe banden en twee monteurs
			d.append([Vector3(b.x + 3.4, 0.17 + k * 0.32, g.end.y + 1.1), Vector3(0.75, 0.28, 0.75), Color(0.1, 0.1, 0.11)])
		_mens(d, Vector3(b.x - 2.6, 0, g.end.y + 1.3), Circuit.KLEUREN[i].darkened(0.1), i)
		_mens(d, Vector3(b.x + 1.6, 0, g.end.y + 1.0), Circuit.KLEUREN[i].darkened(0.1), i + 1)
	for i in 9:
		d.append([Vector3(-5.0 - 45.0 + i * 10.0 + 5.0, 0.45, -40.4), Vector3(9.9, 0.9, 0.5), Circuit.WIT if i % 2 == 0 else Circuit.ROOD])


func _maak_tribune(d: Array) -> void:
	var t := Circuit.TRIBUNE
	for i in 5:
		var top := 0.5 + i * 0.5
		var z := t.position.y + 0.8 + i * 1.6
		d.append([Vector3(t.get_center().x, top * 0.5, z), Vector3(t.size.x, top, 1.6), Color(0.62, 0.64, 0.68) if i % 2 == 0 else Color(0.56, 0.58, 0.63)])
		for k in 44:                               # het publiek, met hier en daar een lege stoel
			var gok := (k * 7 + i * 13) % 11
			if gok == 3 or gok == 8:
				continue
			_mens(d, Vector3(t.position.x + 1.5 + k * 1.62, top, z + 0.2), Color.from_hsv(fmod(k * 0.381 + i * 0.17, 1.0), 0.65, 0.85), k + i)
	d.append([Vector3(t.get_center().x, 6.6, t.get_center().y), Vector3(t.size.x + 1.0, 0.25, t.size.y + 1.5), Color(0.16, 0.3, 0.6)])
	for x: float in [t.position.x, t.get_center().x, t.end.x]:
		d.append([Vector3(x, 3.25, t.end.y + 0.3), Vector3(0.35, 6.5, 0.35), Color(0.4, 0.42, 0.48)])
	d.append([Vector3(t.get_center().x, 6.0, t.position.y - 0.7), Vector3(t.size.x, 1.1, 0.15), Color(0.95, 0.75, 0.12)])
	for i in 3:
		_label(["FRIKANJET", "SHITEA: ZET HEM IN ELKAAR", "CITY PLATZAK"][i], Vector3(t.position.x + 13.0 + i * 24.0, 6.0, t.position.y - 0.8), 0.8, Color(0.12, 0.2, 0.5)).rotation.y = PI


func _maak_start(d: Array) -> void:
	var x := Circuit.START_X
	for y: float in [-40.4, -23.6]:
		d.append([Vector3(x, 3.6, y), Vector3(0.6, 7.2, 0.6), Color(0.2, 0.2, 0.24)])
	d.append([Vector3(x, 7.7, Circuit.RECHT_Y), Vector3(0.7, 1.7, 17.4), Color(0.75, 0.12, 0.14)])
	d.append([Vector3(x - 0.3, 6.0, Circuit.RECHT_Y), Vector3(0.3, 1.2, 6.4), Color(0.08, 0.08, 0.1)])
	_label("CIRCUIT BOCHTVOORT", Vector3(x - 0.37, 7.7, Circuit.RECHT_Y), 1.15, Color.WHITE).rotation.y = -PI * 0.5
	_label("DAAG!", Vector3(x + 0.37, 7.7, Circuit.RECHT_Y), 1.15, Color.WHITE).rotation.y = PI * 0.5


func _maak_rand(d: Array) -> void:
	for r: Array in Circuit.vangrails():
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var m := (a + b) * 0.5
		var maat := (b - a).abs()
		d.append([Vector3(m.x, 0.65, m.y), Vector3(maxf(maat.x, 0.15), 0.4, maxf(maat.y, 0.15)), Color(0.72, 0.74, 0.78)])
		var n := int(a.distance_to(b) / 6.0)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			d.append([Vector3(p.x, 0.4, p.y), Vector3(0.2, 0.9, 0.2), Color(0.5, 0.52, 0.56)])
	for i in Circuit.banden.size():
		var b: Array = Circuit.banden[i]
		for k in 3:
			d.append([Vector3(b[0].x, 0.18 + k * 0.33, b[0].y), Vector3(3.0, 0.3, 1.0), [Color(0.12, 0.12, 0.13), Circuit.WIT, Circuit.ROOD][(k + i) % 3 if k == 1 else 0], Vector3(0, -b[1], 0)])
	var borden := [["LAAT REMMEN MAG", Vector2(104, -30), PI * 0.5], ["OEPS-BOCHT", Vector2(-107, 45), -PI * 0.5], ["ZIE JE WEL, TE HARD", Vector2(24, 60), 0.0], ["BANDENPLAK BV", Vector2(-20, 60), 0.0]]
	for b: Array in borden:
		var p: Vector2 = b[1]
		var draai := Vector3(0, b[2] + PI, 0)
		d.append([Vector3(p.x, 1.6, p.y), Vector3(14.0, 1.6, 0.2), Color(0.1, 0.35, 0.6), draai])
		var voor := Vector3(0, 0, 0.13).rotated(Vector3.UP, draai.y)
		_label(b[0], Vector3(p.x, 1.6, p.y) + voor, 1.05, Color.WHITE).rotation.y = draai.y
	for i in 6:                                    # vlaggen bij de ingang
		var x := 40.0 + i * 4.0 if i < 2 else 56.0 + i * 5.0
		d.append([Vector3(x, 3.5, -61.0), Vector3(0.14, 7.0, 0.14), Color(0.85, 0.85, 0.88)])
		d.append([Vector3(x + 0.95, 6.3, -61.0), Vector3(1.8, 1.1, 0.06), Circuit.KLEUREN[i]])


func _maak_podium(d: Array) -> void:
	for i in 3:
		var p: Array = Circuit.PODIUM[i]
		d.append([Vector3(p[0].x, p[1] * 0.5, p[0].y), Vector3(2.7, p[1], 2.2), [Color(1.0, 0.78, 0.2), Color(0.78, 0.8, 0.85), Color(0.78, 0.5, 0.28)][i]])
		_label(str(i + 1), Vector3(p[0].x, p[1] * 0.5, p[0].y + 1.12), p[1] * 0.8, Color.WHITE)
	d.append([Vector3(84, 2.6, -58.6), Vector3(9.5, 4.0, 0.2), Color(0.1, 0.35, 0.6)])
	_label("BOCHTVOORT", Vector3(84, 3.9, -58.48), 1.0, Color(1.0, 0.9, 0.4))


func _maak_confetti() -> void:
	var m := BoxMesh.new()
	m.size = Vector3(0.12, 0.02, 0.09)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	_confetti.mesh = m
	_confetti.amount = 110
	_confetti.lifetime = 4.0
	_confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_confetti.emission_box_extents = Vector3(6.5, 0.3, 4.0)
	_confetti.direction = Vector3.DOWN
	_confetti.initial_velocity_min = 0.5
	_confetti.initial_velocity_max = 1.6
	_confetti.gravity = Vector3(0, -0.8, 0)
	_confetti.angular_velocity_max = 300.0
	_confetti.particle_flag_rotate_y = true
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.9, 0.4), Color(0.3, 0.6, 1), Color(0.9, 0.4, 0.9)])
	_confetti.color_initial_ramp = g
	_confetti.position = Vector3(84, 7.5, -55)
	_confetti.emitting = false
	add_child(_confetti)


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 80
	l.outline_size = 12
	l.pixel_size = groot / 80.0
	l.modulate = kleur
	l.outline_modulate = Color(0.05, 0.05, 0.08)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 230.0
	add_child(l)
	return l
