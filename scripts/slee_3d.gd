class_name Slee3D
extends Node3D
## De sledebaan en de sleeën in 3D. De baan is één mesh; koekjes en sneeuwhopen zijn MultiMeshes. De dieren tekent Dieren3D.

const ZIE := 330.0

var spel: Spel
var _mijn: MeshInstance3D
var _sleeen: Array[MeshInstance3D] = []
var _poppen: Array[Poppetje] = []
var _modellen: Array[Poppetje3D] = []
var _koekjes := MultiMeshInstance3D.new()
var _hopen := MultiMeshInstance3D.new()
var _wakken: MeshInstance3D
var _stuif: CPUParticles3D


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Sledebaan.O.x, VerreLanden.IJS_HOOGTE, Sledebaan.O.y)
	add_child(_mesh(_baan()))
	_label("GLIBBERRACE", Vector3(Sledebaan.op(0, 0).x, 4.3, Sledebaan.op(0, 0).y) - _voor(0) * 0.2, 1.0, Color.WHITE, -Sledebaan.richting(0) - PI * 0.5)
	var h := Sledebaan.HUT
	_label("SLEE-SJAAN", Vector3(h.end.x + 0.12, 2.35, h.get_center().y), 0.42, Color(1.0, 0.9, 0.6), PI * 0.5)
	var wak := []
	for w: Vector2 in Sledebaan.WAKKEN:
		var p := Slee.plek_van(w)
		for k in 3:
			wak.append([Vector3(p.x, 0.015 + k * 0.004, p.y), Vector3(2.5, 0.03, 1.5), Color(0.08, 0.2, 0.36), Vector3(0, k * PI / 3.0, 0)])
		for k in 9:
			var q := p + Vector2.from_angle(k * TAU / 9.0) * 1.45
			wak.append([Vector3(q.x, 0.06, q.y), Vector3(0.55, 0.14, 0.3), Color(0.85, 0.95, 1.0), Vector3(0, -k * TAU / 9.0 + 1.1, 0)])
	_wakken = _mesh(wak)
	add_child(_wakken)
	_veel(_koekjes, [[Vector3(0, 0.55, 0), Vector3(0.6, 0.14, 0.14), Color(0.95, 0.75, 0.4)], [Vector3(0.32, 0.55, 0.09), Vector3(0.2, 0.18, 0.18), Color(0.95, 0.75, 0.4)], [Vector3(0.32, 0.55, -0.09), Vector3(0.2, 0.18, 0.18), Color(0.95, 0.75, 0.4)],
		[Vector3(-0.32, 0.55, 0.09), Vector3(0.2, 0.18, 0.18), Color(0.95, 0.75, 0.4)], [Vector3(-0.32, 0.55, -0.09), Vector3(0.2, 0.18, 0.18), Color(0.95, 0.75, 0.4)]], Sledebaan.KOEKJES.size())
	_veel(_hopen, [[Vector3(0, 0.25, 0), Vector3(1.5, 0.5, 1.5), Color(0.93, 0.96, 1.0)], [Vector3(0, 0.6, 0), Vector3(1.05, 0.4, 1.05), Color.WHITE, Vector3(0, 0.6, 0)], [Vector3(0.05, 0.9, 0), Vector3(0.55, 0.3, 0.55), Color(0.95, 0.97, 1.0), Vector3(0, 0.2, 0)],
		[Vector3(0, 1.15, 0), Vector3(0.05, 0.5, 0.05), Sledebaan.HOUT], [Vector3(0.0, 1.35, 0.18), Vector3(0.04, 0.22, 0.36), Color(0.9, 0.3, 0.1)]], Sledebaan.HOPEN.size())
	_mijn = _slee(Color(0.85, 0.2, 0.2))
	for i in Slee.TEGEN.size():
		var q: Array = Slee.TEGEN[i]
		_sleeen.append(_slee(q[3]))
		var p := Poppetje.new()
		p.shirt = q[3]
		p.broek = Color(0.25, 0.22, 0.3)
		p.kapsel = 5 if i == 2 else 4 if i == 0 else 3
		p.haar = Color(0.92, 0.9, 0.85) if i == 1 else Color(0.35, 0.2, 0.1)
		p.extra = "baard" if i != 1 else ""
		p.houdt = true
		var model := Poppetje3D.new()
		model.top_level = true
		add_child(model)
		model.start(p)
		model.visible = false
		_poppen.append(p)
		_modellen.append(model)
	_stuif = CPUParticles3D.new()
	var k := BoxMesh.new()
	k.size = Vector3.ONE * 0.08
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.96, 0.98, 1.0)
	k.material = m
	_stuif.mesh = k
	_stuif.amount = 22
	_stuif.lifetime = 0.6
	_stuif.local_coords = false
	_stuif.direction = Vector3.UP
	_stuif.spread = 45.0
	_stuif.initial_velocity_min = 1.0
	_stuif.initial_velocity_max = 3.0
	_stuif.gravity = Vector3(0, -7, 0)
	_stuif.emitting = false
	_stuif.top_level = true
	add_child(_stuif)


func _voor(s: float) -> Vector3:
	var r := Vector2.from_angle(Sledebaan.richting(s))
	return Vector3(r.x, 0, r.y)


func _mesh(d: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ZIE
	return mi


func _veel(mi: MultiMeshInstance3D, d: Array, n: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Kermis3D.blokken(d)
	mm.instance_count = n
	mi.multimesh = mm
	mi.material_override = Kermis3D.verf()
	mi.custom_aabb = AABB(Vector3(-60, -1, -60), Vector3(120, 5, 120))
	add_child(mi)


## Een slee met de lijn eraan. Het nulpunt is waar de bestuurder staat, achter op de ijzers.
func _slee(kleur: Color) -> MeshInstance3D:
	var d := []
	for z: float in [-0.36, 0.36]:
		d.append([Vector3(0.65, 0.05, z), Vector3(2.1, 0.07, 0.07), Color(0.75, 0.78, 0.82)])
		d.append([Vector3(1.8, 0.17, z), Vector3(0.42, 0.07, 0.07), Color(0.75, 0.78, 0.82), Vector3(0, 0, 0.7)])
		d.append([Vector3(0.95, 0.52, z), Vector3(1.5, 0.08, 0.06), kleur])
		for x: float in [0.35, 1.0, 1.6]:
			d.append([Vector3(x, 0.28, z), Vector3(0.06, 0.5, 0.05), Sledebaan.HOUT])
		d.append([Vector3(0.32, 0.72, z), Vector3(0.06, 0.85, 0.05), Sledebaan.HOUT, Vector3(0, 0, 0.12)])
	d.append([Vector3(0.95, 0.3, 0), Vector3(1.45, 0.06, 0.7), Sledebaan.HOUT.lightened(0.2)])
	d.append([Vector3(1.0, 0.45, 0), Vector3(1.0, 0.26, 0.56), kleur.lightened(0.35)])      # een deken
	d.append([Vector3(0.27, 1.13, 0), Vector3(0.07, 0.07, 0.8), Sledebaan.HOUT])
	d.append([Vector3(2.5, 0.36, 0), Vector3(1.5, 0.035, 0.035), Color(0.2, 0.15, 0.12)])
	var mi := _mesh(d)
	mi.top_level = true
	mi.visible = false
	add_child(mi)
	return mi


func _baan() -> Array:
	var d := []
	var n := roundi(Sledebaan.lengte / 3.4)
	for i in n:                                        # randen van sneeuw
		var s := i * Sledebaan.lengte / n
		for k: float in [-1.0, 1.0]:
			var q := Sledebaan.op(s, k * (Sledebaan.HALF + 0.5))
			var h := 0.3 + 0.14 * sin(i * 2.3 + k)
			d.append([Vector3(q.x, h * 0.5, q.y), Vector3(3.3, h, 0.75), Color(0.9, 0.94, 1.0) if i % 2 == 0 else Color.WHITE, Vector3(0, -Sledebaan.richting(s), 0)])
			if i % 6 == 3:
				d.append([Vector3(q.x, 0.8, q.y), Vector3(0.1, 1.6, 0.1), Color(1.0, 0.5, 0.1)])
				d.append([Vector3(q.x, 1.4, q.y) + _voor(s) * 0.32, Vector3(0.6, 0.4, 0.04), Sledebaan.LETTER if k > 0.0 else Color(0.2, 0.6, 0.85), Vector3(0, -Sledebaan.richting(s), 0)])
	var r := Sledebaan.richting(0)
	for k in 11:                                       # geblokte streep
		for j in 2:
			var q := Sledebaan.op(0.35 + j * 0.7, k - 5.0)
			d.append([Vector3(q.x, 0.012, q.y), Vector3(0.7, 0.024, 1.0), Color(0.1, 0.1, 0.12) if (k + j) % 2 == 0 else Color.WHITE, Vector3(0, -r, 0)])
	for k: float in [-1.0, 1.0]:
		var q := Sledebaan.op(0, k * (Sledebaan.HALF + 1.0))
		d.append([Vector3(q.x, 2.4, q.y), Vector3(0.35, 5.0, 0.35), Sledebaan.LETTER])
	var m := Sledebaan.op(0, 0)
	d.append([Vector3(m.x, 4.3, m.y), Vector3(0.25, 1.2, Sledebaan.HALF * 2.0 + 2.4), Sledebaan.LETTER, Vector3(0, -r, 0)])
	var h := Sledebaan.HUT
	var c := h.get_center()
	for i in 5:
		d.append([Vector3(c.x, 0.25 + i * 0.5, c.y), Vector3(h.size.x + (i % 2) * 0.12, 0.48, h.size.y + (i % 2) * 0.12), Sledebaan.HOUT.lightened((i % 2) * 0.1)])
	for k: float in [-1.0, 1.0]:
		d.append([Vector3(c.x, 3.0, c.y + k * 0.8), Vector3(h.size.x + 0.8, 0.3, 2.1), Color(0.96, 0.98, 1.0), Vector3(k * 0.55, 0, 0)])
	d.append([Vector3(h.end.x + 0.05, 0.95, c.y - 0.5), Vector3(0.1, 1.9, 0.9), Sledebaan.HOUT.darkened(0.4)])
	d.append([Vector3(h.end.x + 0.05, 1.3, c.y + 0.85), Vector3(0.1, 0.7, 0.8), Color(1.0, 0.85, 0.5)])
	d.append([Vector3(h.end.x + 0.6, 0.35, c.y + 2.2), Vector3(1.1, 0.7, 1.0), Color(0.75, 0.3, 0.25)])      # hondenhok van Snorrie
	d.append([Vector3(h.end.x + 1.16, 0.3, c.y + 2.2), Vector3(0.04, 0.5, 0.5), Color(0.08, 0.06, 0.06)])
	d.append([Vector3(h.end.x + 0.6, 0.78, c.y + 2.2), Vector3(1.3, 0.16, 1.2), Color(0.96, 0.98, 1.0)])
	return d


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color, draai: float) -> void:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 80
	l.outline_size = 12
	l.pixel_size = groot / 80.0
	l.modulate = kleur
	l.outline_modulate = Color(0.12, 0.06, 0.2)
	l.double_sided = false
	l.position = plek
	l.rotation.y = draai
	l.visibility_range_end = 150.0
	add_child(l)


## De slee staat zoals de grond loopt.
func _zet(mi: Node3D, p: Vector2, hoek: float, zak := 0.0) -> void:
	var voor := Vector2.from_angle(hoek)
	var a := spel.terrein.hoogte(p)
	var b := spel.terrein.hoogte(p + voor * 1.6)
	mi.global_transform = Transform3D(Basis(Vector3.UP, -hoek) * Basis(Vector3.BACK, atan2(b - a, 1.6)), Vector3(p.x, a - zak, p.y))


func _process(_dt: float) -> void:
	if spel == null:
		return
	var k := spel.slee
	visible = VerreLanden.van(spel.speler_pos()) == VerreLanden.Land.BRRRLAND
	if not visible:
		return
	var rijdt := k.rit != Slee.Rit.NIETS
	_mijn.visible = true
	_zet(_mijn, spel.speler.pos if rijdt else k.slee_plek, k.richting if rijdt else k.slee_hoek, clampf(k.nat, 0.0, 1.0) * 0.6)
	var v := k.snelheid()
	_stuif.emitting = rijdt and v > 5.0 and (absf(k.stuur) > 0.25 or v > 13.0)
	if _stuif.emitting:
		_stuif.global_position = Vector3(spel.speler.pos.x, spel.speler.hoogte, spel.speler.pos.y)
	var race := k.racet()
	for i in _sleeen.size():
		var mee := race and i < k.tegen.size()
		_sleeen[i].visible = mee
		_modellen[i].visible = mee
		if mee:
			var t := k.tegen[i]
			_zet(_sleeen[i], t.pos, t.hoek)
			_poppen[i].pos = t.pos
			_poppen[i].hoogte = VerreLanden.IJS_HOOGTE + 0.14
			_poppen[i].hoek = t.hoek
	_wakken.visible = race
	_koekjes.visible = race
	_hopen.visible = race
	if race:
		var draai := Basis(Vector3.UP, Time.get_ticks_msec() * 0.003)
		for i in k.koekjes.size():
			var p := Slee.plek_van(Sledebaan.KOEKJES[i])
			_koekjes.multimesh.set_instance_transform(i, Transform3D(draai if k.koekjes[i] <= 0.0 else Basis.from_scale(Vector3.ONE * 0.001), Vector3(p.x, 0, p.y)))
		for i in k.hopen.size():
			var p := Slee.plek_van(Sledebaan.HOPEN[i])
			_hopen.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY if k.hopen[i] <= 0.0 else Basis.from_scale(Vector3(1.0, 0.15, 1.0)), Vector3(p.x, 0, p.y)))
