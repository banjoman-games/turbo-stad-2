class_name Zeepkist3D
extends Node3D
## De zeepkistenrace in 3D: het schuurtje, de kisten, en (pas gemaakt bij de eerste race) het lint en de spullen op de bergweg.

const ZIE := 220.0
const HOUT := Color(0.6, 0.42, 0.24)
const STRO := Color(0.9, 0.75, 0.32)

var spel: Spel
var _schuur: Node3D
var _baan: Node3D
var _balen: Array[MeshInstance3D] = []
var _snacks: Array[MeshInstance3D] = []
var _taarten: Array[MeshInstance3D] = []
var _kisten: Array[Node3D] = []             ## 0 = van jou (of op het podium), dan de anderen
var _stand: Array[int] = [-1, -1, -1, -1]   ## welk model er in _kisten staat
var _modellen: Array[Poppetje3D] = []
var _van: Array[Poppetje] = [null, null, null]
var _room: MeshInstance3D
var _stof: CPUParticles3D
var _rol := 0.0


func start(s: Spel) -> void:
	spel = s
	_schuur = Node3D.new()
	_schuur.position = Vector3(Zeepkist.MIDDEN.x, Zeepkist.VLOER, Zeepkist.MIDDEN.y)
	_schuur.rotation.y = -Zeepkist.HOEK
	add_child(_schuur)
	_maak_schuur()
	for i in 4:
		var n := Node3D.new()
		add_child(n)
		_kisten.append(n)
	_room = _mesh([[Vector3(0, 0, 0), Vector3(0.34, 0.3, 0.36), Color(1, 0.98, 0.95)], [Vector3(0.05, 0.18, 0.03), Vector3(0.22, 0.14, 0.22), Color.WHITE, Vector3(0, 0.6, 0)], [Vector3(0.05, 0.3, 0.03), Vector3(0.1, 0.1, 0.1), Color(0.9, 0.1, 0.15)]], self)
	_stof = CPUParticles3D.new()
	var k := BoxMesh.new()
	k.size = Vector3.ONE * 0.1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.62, 0.5)
	k.material = m
	_stof.mesh = k
	_stof.amount = 20
	_stof.lifetime = 0.6
	_stof.local_coords = false
	_stof.direction = Vector3.UP
	_stof.spread = 50.0
	_stof.initial_velocity_min = 1.0
	_stof.initial_velocity_max = 2.6
	_stof.gravity = Vector3(0, -7, 0)
	_stof.emitting = false
	add_child(_stof)


func _mesh(d: Array, ouder: Node3D, zie := ZIE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = zie
	ouder.add_child(mi)
	return mi


func _label(tekst: String, groot: float, ouder: Node3D, plek: Vector3, draai: float) -> void:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 72
	l.pixel_size = groot / 72.0
	l.outline_size = 14
	l.outline_modulate = Color(0.25, 0.05, 0.05)
	l.double_sided = false
	l.visibility_range_end = 120.0
	l.position = plek
	l.rotation.y = draai
	ouder.add_child(l)


func _maak_schuur() -> void:
	var d := []
	var r := Zeepkist.SCHUUR
	var c := r.get_center()
	for i in 7:
		d.append([Vector3(c.x, 0.2 + i * 0.4, c.y), Vector3(r.size.x - 0.06 * (i % 2), 0.39, r.size.y - 0.06 * (i % 2)), Color(0.62, 0.2, 0.16).lightened(0.08 * (i % 2))])
	for k: float in [-1.0, 1.0]:                       # het dak
		d.append([Vector3(c.x, 3.25, c.y + k * 1.1), Vector3(r.size.x + 0.7, 0.14, 2.6), Color(0.35, 0.37, 0.42), Vector3(k * 0.38, 0, 0)])
	for i in 3:
		d.append([Vector3(c.x, 2.95 + i * 0.25, c.y), Vector3(r.size.x - 0.1, 0.25, r.size.y - 0.9 - i * 1.15), Color(0.62, 0.2, 0.16)])
	d.append([Vector3(c.x - 0.9, 1.1, r.end.y), Vector3(2.4, 2.2, 0.1), Color(0.12, 0.1, 0.1)])      # open deur
	for k: float in [-1.0, 1.0]:
		d.append([Vector3(c.x - 0.9 + k * 1.75, 1.1, r.end.y + 0.1), Vector3(1.1, 2.2, 0.08), HOUT])
		d.append([Vector3(c.x - 0.9 + k * 1.75, 1.1, r.end.y + 0.15), Vector3(0.14, 2.4, 0.04), HOUT.lightened(0.3), Vector3(0, 0, k * 0.43)])
	for i in 5:                                        # wielen en troep
		var q := Vector3(r.end.x + 0.5 + 0.5 * (i % 2), 0.35 + 0.25 * (i / 2), -4.2 + i * 0.3)
		for h in 3:
			d.append([q, Vector3(0.2, 0.7, 0.3), Color(0.14, 0.14, 0.16), Vector3(h * PI / 3.0, 0, 0)])
	d.append([Vector3(c.x, 3.0, r.end.y + 0.8), Vector3(5.0, 0.62, 0.1), Color(0.95, 0.75, 0.2).darkened(0.35)])
	var p := Zeepkist.PODIUM
	d.append([Vector3(p.x, 0.1, p.y), Vector3(3.4, 0.3, 2.4), HOUT])
	for i in 12:                                       # een geblokte rand
		d.append([Vector3(p.x - 1.56 + i * 0.284, 0.12, p.y + 1.21), Vector3(0.284, 0.26, 0.03), Color.WHITE if i % 2 == 0 else Color(0.1, 0.1, 0.12)])
	_mesh(d, _schuur)
	_label("ZEEPKISTEN VAN MOER", 0.4, _schuur, Vector3(c.x, 3.0, r.end.y + 0.87), 0.0)


# ---------------------------------------------------------------- de kisten

## De blokken van een kist, neus naar +x, wielen los.
static func kist_delen(k: int) -> Array:
	var d := []
	match k:
		0:                                             # badkuip met een kraan en een badeend
			var wit := Color(0.95, 0.96, 0.98)
			d.append([Vector3(0, 0.36, 0), Vector3(1.9, 0.14, 0.9), wit.darkened(0.12)])
			for z: float in [-0.46, 0.46]:
				d.append([Vector3(0, 0.62, z), Vector3(2.0, 0.55, 0.1), wit, Vector3(signf(z) * 0.12, 0, 0)])
			for x: float in [-1.0, 1.0]:
				d.append([Vector3(x, 0.62, 0), Vector3(0.1, 0.55, 0.9), wit, Vector3(0, 0, -signf(x) * 0.15)])
			d.append([Vector3(0, 0.9, 0.52), Vector3(2.2, 0.08, 0.14), wit])
			d.append([Vector3(0, 0.9, -0.52), Vector3(2.2, 0.08, 0.14), wit])
			d.append([Vector3(1.05, 1.08, 0), Vector3(0.08, 0.35, 0.08), Color(0.8, 0.82, 0.86)])
			d.append([Vector3(0.93, 1.24, 0), Vector3(0.3, 0.07, 0.07), Color(0.8, 0.82, 0.86)])
			d.append([Vector3(1.05, 1.1, 0.18), Vector3(0.1, 0.1, 0.16), Color(0.9, 0.2, 0.2)])
			d.append([Vector3(1.05, 1.1, -0.18), Vector3(0.1, 0.1, 0.16), Color(0.2, 0.4, 0.95)])
			d.append([Vector3(-1.05, 1.02, 0.0), Vector3(0.24, 0.16, 0.18), Color(1, 0.85, 0.1)])
			d.append([Vector3(-0.97, 1.16, 0.0), Vector3(0.14, 0.14, 0.14), Color(1, 0.85, 0.1)])
			d.append([Vector3(-0.87, 1.14, 0.0), Vector3(0.08, 0.04, 0.1), Color(1, 0.5, 0.1)])
		1:                                             # bed met een kussen
			d.append([Vector3(0, 0.42, 0), Vector3(2.2, 0.16, 1.1), HOUT])
			d.append([Vector3(0, 0.6, 0), Vector3(2.1, 0.24, 1.04), Color(0.95, 0.94, 0.9)])
			d.append([Vector3(0.35, 0.68, 0), Vector3(1.45, 0.18, 1.12), Color(0.3, 0.45, 0.85)])
			for i in 3:
				d.append([Vector3(-0.1 + i * 0.45, 0.69, 0), Vector3(0.14, 0.19, 1.13), Color(0.95, 0.85, 0.3)])
			d.append([Vector3(-0.82, 0.8, 0), Vector3(0.4, 0.2, 0.8), Color.WHITE, Vector3(0, 0, 0.25)])
			d.append([Vector3(-1.12, 0.85, 0), Vector3(0.1, 0.9, 1.16), HOUT.darkened(0.2)])
			d.append([Vector3(1.12, 0.65, 0), Vector3(0.1, 0.55, 1.16), HOUT.darkened(0.2)])
			for z: float in [-0.53, 0.53]:
				d.append([Vector3(-1.12, 1.36, z), Vector3(0.14, 0.14, 0.14), Color(0.95, 0.8, 0.25)])
		2:                                             # winkelwagen van City Platzak
			var g := Color(0.72, 0.75, 0.8)
			d.append([Vector3(0, 0.5, 0), Vector3(1.6, 0.06, 0.86), g])
			for h: float in [0.68, 0.86, 1.04]:
				for z: float in [-0.44, 0.44]:
					d.append([Vector3(0.05, h, z), Vector3(1.7, 0.04, 0.04), g])
				d.append([Vector3(0.9, h, 0), Vector3(0.04, 0.04, 0.9), g])
			for i in 6:
				for z: float in [-0.44, 0.44]:
					d.append([Vector3(-0.75 + i * 0.32, 0.77, z), Vector3(0.03, 0.56, 0.03), g])
			for z: float in [-0.25, 0.0, 0.25]:
				d.append([Vector3(0.9, 0.77, z), Vector3(0.03, 0.56, 0.03), g])
			d.append([Vector3(-0.98, 1.12, 0), Vector3(0.1, 0.1, 0.95), Color(0.9, 0.2, 0.25)])
			d.append([Vector3(0.93, 0.86, 0), Vector3(0.03, 0.3, 0.55), Color(0.9, 0.2, 0.55)])
			d.append([Vector3(0.6, 0.66, 0.2), Vector3(0.24, 0.26, 0.2), Color(0.95, 0.7, 0.15)])      # nog wat boodschappen
			d.append([Vector3(0.62, 0.7, -0.18), Vector3(0.14, 0.34, 0.14), Color(0.3, 0.7, 0.3)])
		3:                                             # reuzenfrikandel in een bakje
			var f := Color(0.55, 0.3, 0.14)
			d.append([Vector3(0, 0.4, 0), Vector3(2.2, 0.12, 0.86), Color(0.95, 0.94, 0.9)])
			for z: float in [-0.43, 0.43]:
				d.append([Vector3(0, 0.52, z), Vector3(2.3, 0.3, 0.05), Color(0.95, 0.94, 0.9), Vector3(signf(z) * 0.3, 0, 0)])
			for h in 4:
				d.append([Vector3(0, 0.68, 0), Vector3(2.5, 0.56, 0.24), f.lightened(0.05 * (h % 2)), Vector3(h * PI / 4.0, 0, 0)])
			for x: float in [-1.3, 1.3]:
				d.append([Vector3(x, 0.68, 0), Vector3(0.14, 0.4, 0.4), f.darkened(0.15)])
			for i in 7:                                # mayonaise en curry
				d.append([Vector3(0.35 + i * 0.13, 0.98, 0.1 * (1 if i % 2 == 0 else -1)), Vector3(0.22, 0.07, 0.1), Color(1, 0.97, 0.8) if i % 2 == 0 else Color(0.85, 0.3, 0.1), Vector3(0, 0.8 * (1 if i % 2 == 0 else -1), 0)])
	d.append([Vector3(0.75, 0.3, 0), Vector3(0.1, 0.1, 1.3), Color(0.3, 0.3, 0.34)])      # assen
	d.append([Vector3(-0.75, 0.3, 0), Vector3(0.1, 0.1, 1.3), Color(0.3, 0.3, 0.34)])
	return d


static func wiel_delen(w: int) -> Array:
	var d := []
	var r: float = [0.3, 0.17, 0.42][w]
	var b: float = [0.08, 0.14, 0.26][w]
	var kleur: Color = [Color(0.16, 0.16, 0.18), Color(0.95, 0.35, 0.6), Color(0.1, 0.1, 0.12)][w]
	for i in 4:
		d.append([Vector3.ZERO, Vector3(r * 2.0, r * 0.83, b), kleur, Vector3(0, 0, i * PI / 4.0)])
	d.append([Vector3.ZERO, Vector3(r * 1.0, r * 1.0, b + 0.03), [Color(0.85, 0.87, 0.9), Color(1, 0.9, 0.4), Color(0.95, 0.75, 0.15)][w]])
	d.append([Vector3.ZERO, Vector3(r * 1.3, 0.05, b + 0.05), Color(0.4, 0.4, 0.45)])
	return d


func _zet_model(i: int, k: int, w: int) -> void:
	var nr := k * 10 + w
	if _stand[i] == nr:
		return
	_stand[i] = nr
	for c in _kisten[i].get_children():
		c.queue_free()
		_kisten[i].remove_child(c)
	_mesh(kist_delen(k), _kisten[i])
	var vorm := Kermis3D.blokken(wiel_delen(w))
	var r: float = [0.3, 0.17, 0.42][w]
	for x: float in [0.75, -0.75]:
		for z: float in [-0.66, 0.66]:
			var mi := MeshInstance3D.new()
			mi.mesh = vorm
			mi.material_override = Kermis3D.verf()
			mi.position = Vector3(x, r, z)
			mi.visibility_range_end = 120.0
			_kisten[i].add_child(mi)


# ---------------------------------------------------------------- de baan

func _punt(s: float, kant: float, h := 0.0) -> Vector3:
	var p := Zeepkist.op(s, kant)
	return Vector3(p.x, spel.terrein.hoogte(p) + h, p.y)


func _maak_baan() -> void:
	_baan = Node3D.new()
	add_child(_baan)
	var rood := Color(0.9, 0.15, 0.15)
	var n := int(Zeepkist.lengte() / 6.0)
	var d := []
	for i in range(1, n):                              # lint op paaltjes, en strobalen in de bochten
		var s := i * 6.0
		for k: float in [-1.0, 1.0]:
			var p := _punt(s, k * Zeepkist.HALF)
			var q := _punt(minf(s + 6.0, Zeepkist.lengte()), k * Zeepkist.HALF)
			d.append([p + Vector3(0, 0.45, 0), Vector3(0.1, 1.0, 0.1), Color.WHITE])
			var bocht := angle_difference(Zeepkist.richting_op(s - 4.0), Zeepkist.richting_op(s + 8.0))
			if i == n - 1:
				continue
			var x := (q - p).normalized()
			var zij := x.cross(Vector3.UP).normalized()
			var draai := Basis(x, zij.cross(x), zij).get_euler()
			if absf(bocht) > 0.3 and signf(bocht) != k:
				var lang := p.distance_to(q)
				var stuks := maxi(2, roundi(lang / 1.5))
				for j in stuks:
					d.append([p.lerp(q, (j + 0.5) / stuks) + Vector3(0, 0.35, 0), Vector3(1.4, 0.75, 0.7), STRO.lightened(0.1 * ((i + j) % 2)), draai])
			else:
				for j in 4:
					d.append([p.lerp(q, (j + 0.5) / 4.0) + Vector3(0, 0.85, 0), Vector3(p.distance_to(q) / 4.0, 0.12, 0.03), rood if j % 2 == 0 else Color.WHITE, draai])
		if i % 22 == 0 or i == n - 1:                 # in stukken, dan hoeft niet alles getekend te worden
			_mesh(d, _baan, 0.0)
			d = []
	for q: Array in [[Zeepkist.START + 2.0, "START", Color(0.2, 0.6, 0.25)], [Zeepkist.FINISH, "FINISH", Zeepkist.LETTER]]:
		d = []
		var s: float = q[0]
		var r := -Zeepkist.richting_op(s)
		var m := _punt(s, 0.0)
		for k: float in [-1.0, 1.0]:
			d.append([_punt(s, k * 4.9, 2.3), Vector3(0.3, 5.0, 0.3), q[2]])
		d.append([m + Vector3(0, 4.6, 0), Vector3(0.25, 1.1, 10.2), q[2], Vector3(0, r, 0)])
		for i in 8:
			for j in 2:
				d.append([_punt(s + j * 0.7, i * 0.9 - 3.15, 0.03), Vector3(0.7, 0.05, 0.9), Color.WHITE if (i + j) % 2 == 0 else Color(0.1, 0.1, 0.12), Vector3(0, r, 0)])
		_mesh(d, _baan)
		var naar := Vector2.from_angle(Zeepkist.richting_op(s))
		_label(q[1], 0.9, _baan, m + Vector3(-naar.x * 0.14, 4.6, -naar.y * 0.14), r - PI * 0.5)
	d = []
	for q in Zeepkist.SCHANSEN:
		for j in 6:
			var t := (j + 0.5) / 6.0
			d.append([_punt(q.x - 3.0 + t * 3.0, q.y, Zeepkist.SPRONG * t - 0.1), Vector3(0.56, 0.14, 2.6), HOUT.lightened(0.1 * (j % 2)), (Basis(Vector3.UP, -Zeepkist.richting_op(q.x)) * Basis(Vector3.BACK, 0.16)).get_euler()])
		for k: float in [-1.2, 1.2]:
			d.append([_punt(q.x - 0.25, q.y + k, 0.35), Vector3(0.14, 0.8, 0.14), HOUT.darkened(0.3)])
	for q in Zeepkist.MODDER:
		for j in 7:
			var v := Vector2.from_angle(j * 0.9) * (0.5 if j % 2 == 0 else 0.3)
			d.append([_punt(q.x + v.x * 4.0, q.y + v.y * 1.9, 0.02 + j * 0.003), Vector3(2.6, 0.05, 1.3), Color(0.32, 0.2, 0.1).lightened(0.03 * (j % 3)), Vector3(0, -Zeepkist.richting_op(q.x) + j * 0.5, 0)])
	_mesh(d, _baan, 0.0)
	var baal := Kermis3D.blokken([[Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 1.5), STRO], [Vector3(0, 0.45, -0.4), Vector3(0.93, 0.93, 0.06), Color(0.8, 0.3, 0.2)], [Vector3(0, 0.45, 0.4), Vector3(0.93, 0.93, 0.06), Color(0.8, 0.3, 0.2)]])
	for q in Zeepkist.BALEN:
		_balen.append(_los(baal, _punt(q.x, q.y), -Zeepkist.richting_op(q.x)))
	var snack := Kermis3D.blokken([[Vector3(0, 0.8, 0), Vector3(1.0, 0.24, 0.24), Color(0.55, 0.3, 0.14)], [Vector3(0, 0.8, 0), Vector3(0.98, 0.24, 0.24), Color(0.6, 0.34, 0.16), Vector3(PI / 4.0, 0, 0)], [Vector3(0, 0.95, 0), Vector3(0.8, 0.06, 0.1), Color(1, 0.97, 0.8)]])
	for q in Zeepkist.SNACKS:
		_snacks.append(_los(snack, _punt(q.x, q.y), 0.0))
	var taart := Kermis3D.blokken([[Vector3(0, 0.08, 0), Vector3(0.62, 0.12, 0.62), Color(0.85, 0.6, 0.3)], [Vector3(0, 0.08, 0), Vector3(0.62, 0.12, 0.62), Color(0.85, 0.6, 0.3), Vector3(0, PI / 4.0, 0)], [Vector3(0, 0.2, 0), Vector3(0.5, 0.16, 0.5), Color(1, 0.97, 0.94), Vector3(0, 0.4, 0)], [Vector3(0, 0.33, 0), Vector3(0.14, 0.12, 0.14), Color(0.9, 0.1, 0.15)]])
	for i in 8:
		_taarten.append(_los(taart, Vector3.ZERO, 0.0))


func _los(m: Mesh, p: Vector3, draai: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = 150.0
	mi.position = p
	mi.rotation.y = draai
	_baan.add_child(mi)
	return mi


func _process(dt: float) -> void:
	if spel == null:
		return
	var b := spel.zeepkist
	var waar := spel.speler_pos()
	visible = b.in_kist() or waar.distance_to(Zeepkist.MIDDEN) < ZIE + 20.0
	if not visible:
		return
	var race := b.in_kist()
	if race and _baan == null:
		_maak_baan()
	if _baan:
		_baan.visible = race
	# Jouw kist: op het podium, of onder je.
	_kisten[0].visible = true
	_zet_model(0, b.kist, b.wielen)
	if race:
		_kisten[0].transform = spel.speler.stoel * Transform3D(Basis.IDENTITY, -Zeepkist.zitplek(b.kist, b.plat))
	else:
		_kisten[0].transform = _schuur.transform * Transform3D(Basis(Vector3.UP, Time.get_ticks_msec() * 0.0006 if b.rit == Zeepkist.Rit.KIES else 0.5), Vector3(Zeepkist.PODIUM.x, 0.25, Zeepkist.PODIUM.y))
	_rol -= b.snelheid() * dt * 3.0
	_draai_wielen(0, _rol, b.stuur)
	for i in 3:
		var mee := race and i < b.tegen.size()
		_kisten[i + 1].visible = mee
		if not mee:
			if i < _modellen.size():
				_modellen[i].visible = false
			continue
		var t := b.tegen[i]
		if _van[i] != t.pop:                           # een nieuwe race: nieuwe tegenstanders
			_van[i] = t.pop
			var model := Poppetje3D.new()
			add_child(model)
			model.start(t.pop)
			if i < _modellen.size():
				_modellen[i].queue_free()
				_modellen[i] = model
			else:
				_modellen.append(model)
		_modellen[i].visible = true
		_zet_model(i + 1, t.kist, t.wielen)
		_kisten[i + 1].transform = t.pop.stoel * Transform3D(Basis.IDENTITY, -Zeepkist.zitplek(t.kist))
		_draai_wielen(i + 1, -t.totaal * 3.0, t.stuur)
	_room.visible = b.slagroom > 0.0
	if _room.visible:
		_room.transform = spel.speler.stoel * Transform3D(Basis.from_scale(Vector3.ONE * minf(1.0, b.slagroom * 1.5)), Vector3(0.06, 0.92, 0))
	_stof.emitting = race and b.z <= 0.0 and b.snelheid() > 6.0 and (absf(b.stuur) > 0.6 or Input.is_action_pressed("loop_achteruit"))
	if _stof.emitting:
		_stof.position = Vector3(spel.speler.pos.x, spel.speler.hoogte + 0.1, spel.speler.pos.y)
	if not race:
		return
	for i in _balen.size():                            # omver gereden: hij rolt opzij
		var om := clampf((15.0 - b.balen[i]) * 1.6, 0.0, 1.0) if b.balen[i] > 0.0 else 0.0
		var q := Zeepkist.BALEN[i]
		_balen[i].position = _punt(q.x + om * 4.0, q.y + om * (3.4 if q.y > 0.0 else -3.4), sin(om * PI) * 1.6)
		_balen[i].rotation.x = om * TAU
	for i in _snacks.size():
		_snacks[i].visible = b.snacks[i] <= 0.0
		_snacks[i].rotation.y = Time.get_ticks_msec() * 0.003
	for i in _taarten.size():
		_taarten[i].visible = i < b.taarten.size()
		if _taarten[i].visible:
			var q := b.taarten[i]
			_taarten[i].position = _punt(q.s, q.kant, 0.02).lerp(q.van, q.vlucht) + Vector3(0, sin(q.vlucht * PI) * 2.5, 0)
			_taarten[i].rotation.y = q.vlucht * 9.0


func _draai_wielen(i: int, rol: float, stuur: float) -> void:
	for j in range(1, _kisten[i].get_child_count()):
		(_kisten[i].get_child(j) as Node3D).rotation = Vector3(0, -stuur * 0.4 if j < 3 else 0.0, rol)
