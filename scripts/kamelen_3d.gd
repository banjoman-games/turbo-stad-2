class_name Kamelen3D
extends Node3D
## De kamelenbaan, de tent van Kamiel en de ingang van de piramide in 3D. De kamelen zelf tekent Dieren3D.

const ZIE := 330.0
const DOEK := Color(0.75, 0.2, 0.2)

var spel: Spel
var _muurtjes: Array[MeshInstance3D] = []
var _plekken: MeshInstance3D                ## plassen en drijfzand
var _zadels: Array[MeshInstance3D] = []     ## 0 = Gerard, daarna de anderen
var _poppen: Array[Poppetje] = []
var _modellen: Array[Poppetje3D] = []
var _spuug: Array[MeshInstance3D] = []
var _stof: CPUParticles3D


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Kamelenbaan.O.x, 0.0, Kamelenbaan.O.y)
	var d := []
	_baan(d)
	_tent(d)
	_ingang(d)
	add_child(_mesh(d))
	_borden()
	for m: Vector3 in Kamelenbaan.MUURTJES:
		var p := Kamelen.plek_van(Vector2(m.x, m.y))
		var b := []
		var n := maxi(3, roundi(m.z * 2.0 / 1.1))
		for i in n:
			for r in 2:
				b.append([Vector3(0.0, 0.2 + r * 0.38, (i - (n - 1) * 0.5) * m.z * 2.0 / n + (0.12 if r else 0.0)), Vector3(0.55 - r * 0.08, 0.36, m.z * 2.0 / n - 0.06), Kamelenbaan.STEEN.darkened(0.08 * ((i + r) % 3))])
		var mi := _mesh(b)
		mi.position = Vector3(p.x, _grond(p), p.y)
		mi.rotation.y = -Kamelenbaan.richting(m.x * Kamelenbaan.lengte)
		mi.visible = false
		add_child(mi)
		_muurtjes.append(mi)
	var e := []
	for w: Vector2 in Kamelenbaan.PLASSEN:
		_schijf(e, Kamelen.plek_van(w), Kamelenbaan.PLAS, Color(0.25, 0.6, 0.85))
	for w: Vector2 in Kamelenbaan.DRIJFZAND:
		_schijf(e, Kamelen.plek_van(w), Kamelenbaan.ZAND, Color(0.55, 0.4, 0.22))
		_schijf(e, Kamelen.plek_van(w), Kamelenbaan.ZAND * 0.55, Color(0.45, 0.32, 0.17), 0.03)
	_plekken = _mesh(e)
	_plekken.visible = false
	add_child(_plekken)
	for i in Kamelen.TEGEN.size() + 1:
		var kleur: Color = DOEK if i == 0 else Kamelen.TEGEN[i - 1][2]
		var z := _mesh([[Vector3(-0.02, 1.66, 0), Vector3(0.34, 0.1, 0.72), kleur.darkened(0.2)], [Vector3(0, 1.4, 0.33), Vector3(0.7, 0.5, 0.05), kleur], [Vector3(0, 1.4, -0.33), Vector3(0.7, 0.5, 0.05), kleur],
			[Vector3(0, 1.17, 0.335), Vector3(0.7, 0.06, 0.06), Color(1.0, 0.8, 0.25)], [Vector3(0, 1.17, -0.335), Vector3(0.7, 0.06, 0.06), Color(1.0, 0.8, 0.25)]])
		z.top_level = true
		z.visible = false
		add_child(z)
		_zadels.append(z)
		if i == 0:
			continue
		var p := Poppetje.new()
		p.shirt = kleur
		p.broek = kleur.darkened(0.15)
		p.haar = [Color(0.95, 0.94, 0.9), Color(0.85, 0.85, 0.88), kleur][i - 1]
		p.kapsel = [1, 3, 5][i - 1]
		p.extra = ["baard", "bril", ""][i - 1]
		if i == 3:
			p.huid = kleur.darkened(0.08)
		p.ruiter = true
		var model := Poppetje3D.new()
		model.top_level = true
		add_child(model)
		model.start(p)
		model.visible = false
		_poppen.append(p)
		_modellen.append(model)
	for i in 3:
		var m := _mesh([[Vector3.ZERO, Vector3(0.22, 0.2, 0.2), Color(0.85, 0.95, 0.75)], [Vector3(-0.25, 0.05, 0.05), Vector3(0.12, 0.1, 0.1), Color(0.85, 0.95, 0.75)]])
		m.top_level = true
		m.visible = false
		add_child(m)
		_spuug.append(m)
	_stof = CPUParticles3D.new()
	var k := BoxMesh.new()
	k.size = Vector3.ONE * 0.12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.73, 0.48)
	k.material = mat
	_stof.mesh = k
	_stof.amount = 24
	_stof.lifetime = 0.7
	_stof.local_coords = false
	_stof.direction = Vector3.UP
	_stof.spread = 50.0
	_stof.initial_velocity_min = 0.8
	_stof.initial_velocity_max = 2.6
	_stof.gravity = Vector3(0, -5, 0)
	_stof.emitting = false
	_stof.top_level = true
	add_child(_stof)


func _grond(q: Vector2) -> float:
	var p := Kamelenbaan.plek(q)
	return spel.terrein.bereken(p.x, p.y)


func _mesh(d: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ZIE
	return mi


func _schijf(d: Array, p: Vector2, straal: float, kleur: Color, op := 0.0) -> void:
	for k in 4:
		d.append([Vector3(p.x, _grond(p) + 0.04 + op + k * 0.003, p.y), Vector3(straal * 1.9, 0.04, straal * 0.85), kleur, Vector3(0, k * PI / 4.0, 0)])


func _baan(d: Array) -> void:
	var n := roundi(Kamelenbaan.lengte / 6.0)
	for i in n:                                        # stenen langs de rand, met vlaggetjes
		var s := i * Kamelenbaan.lengte / n
		var r := -Kamelenbaan.richting(s)
		for k: float in [-1.0, 1.0]:
			var q := Kamelenbaan.op(s, k * (Kamelenbaan.HALF + 0.6))
			var g := _grond(q)
			d.append([Vector3(q.x, g + 0.12, q.y), Vector3(1.5 + 0.4 * sin(i * 3.1), 0.5, 0.7), Kamelenbaan.STEEN.darkened(0.12 * (i % 3)), Vector3(0, r, 0)])
			if i % 4 == 1:
				d.append([Vector3(q.x, g + 1.2, q.y), Vector3(0.1, 2.4, 0.1), Color(0.5, 0.34, 0.2)])
				var v := Vector2.from_angle(-r) * 0.45
				d.append([Vector3(q.x + v.x, g + 2.1, q.y + v.y), Vector3(0.9, 0.5, 0.05), [DOEK, Color(0.15, 0.5, 0.7), Color(0.95, 0.75, 0.2)][(i / 4) % 3], Vector3(0, r, 0)])
	var r := -Kamelenbaan.richting(0)
	for k in 11:
		for j in 2:
			var q := Kamelenbaan.op(0.4 + j * 0.8, k - 5.0)
			d.append([Vector3(q.x, _grond(q) + 0.05, q.y), Vector3(0.8, 0.05, 1.0), Color(0.12, 0.1, 0.1) if (k + j) % 2 == 0 else Color(0.97, 0.95, 0.9), Vector3(0, r, 0)])
	var m := Kamelenbaan.op(0, 0)
	for k: float in [-1.0, 1.0]:                       # twee obelisken met een doek ertussen
		var q := Kamelenbaan.op(0, k * (Kamelenbaan.HALF + 1.4))
		var g := _grond(q)
		for i in 5:
			d.append([Vector3(q.x, g + 0.8 + i * 1.6, q.y), Vector3(1.1 - i * 0.15, 1.6, 1.1 - i * 0.15), Kamelenbaan.STEEN.darkened(0.06 * (i % 2)), Vector3(0, r, 0)])
		d.append([Vector3(q.x, g + 8.2, q.y), Vector3(0.4, 0.5, 0.4), Color(1.0, 0.82, 0.25), Vector3(0, r, 0)])
	d.append([Vector3(m.x, _grond(m) + 7.0, m.y), Vector3(0.12, 1.3, Kamelenbaan.HALF * 2.0 + 2.4), DOEK, Vector3(0, r, 0)])


func _tent(d: Array) -> void:
	var t := Kamelenbaan.TENT
	var c := t.get_center()
	var g := _grond(c)
	d.append([Vector3(c.x, g + 0.9, c.y - 1.7), Vector3(t.size.x, 2.4, 0.15), DOEK])
	for k: float in [-1.0, 1.0]:
		d.append([Vector3(c.x + k * (t.size.x * 0.5 - 0.08), g + 0.9, c.y), Vector3(0.15, 2.4, t.size.y), DOEK.lightened(0.12)])
		d.append([Vector3(c.x + k * 1.3, g + 2.55, c.y), Vector3(2.9, 0.14, t.size.y + 0.8), Color(0.95, 0.9, 0.78), Vector3(0, 0, -k * 0.42)])
		for i in 3:
			d.append([Vector3(c.x + k * (0.6 + i * 0.85), g + 2.87 - (0.6 + i * 0.85) * 0.446 + 0.21, c.y), Vector3(0.4, 0.04, t.size.y + 0.82), DOEK, Vector3(0, 0, -k * 0.42)])
	d.append([Vector3(c.x, g + 0.35, c.y), Vector3(2.6, 0.7, 1.2), Color(0.25, 0.45, 0.6)])      # kussens
	d.append([Vector3(c.x, g + 0.06, c.y + 1.2), Vector3(4.2, 0.08, 2.4), Color(0.6, 0.2, 0.3)])
	var b := Vector2(-5.6, -80.5)                       # een trog
	d.append([Vector3(b.x, _grond(b) + 0.35, b.y), Vector3(2.0, 0.7, 0.8), Color(0.5, 0.34, 0.2)])
	d.append([Vector3(b.x, _grond(b) + 0.68, b.y), Vector3(1.8, 0.08, 0.6), Color(0.3, 0.6, 0.85)])


func _ingang(d: Array) -> void:
	var p := Kamelenbaan.POORT
	var g := _grond(p + Vector2(0, -1.5))
	d.append([Vector3(p.x, g + 1.15, p.y - 0.05), Vector3(2.4, 2.9, 0.2), Color(0.03, 0.02, 0.02)])
	for k: float in [-1.0, 1.0]:
		d.append([Vector3(p.x + k * 2.1, g + 0.2, p.y - 1.0), Vector3(1.3, 0.5, 1.3), Kamelenbaan.STEEN.darkened(0.2)])
		for i in 5:                                     # bonte zuilen
			d.append([Vector3(p.x + k * 2.1, g + 0.8 + i * 0.8, p.y - 1.0), Vector3(0.9, 0.8, 0.9), [Kamelenbaan.STEEN, Color(0.2, 0.45, 0.65), Kamelenbaan.STEEN.lightened(0.1), Color(0.75, 0.3, 0.2), Kamelenbaan.STEEN][i]])
		d.append([Vector3(p.x + k * 1.4, g + 1.15, p.y - 0.2), Vector3(0.4, 2.9, 0.4), Kamelenbaan.STEEN.darkened(0.15)])
		# een vuurschaal
		d.append([Vector3(p.x + k * 3.6, g + 0.5, p.y - 1.8), Vector3(0.25, 1.4, 0.25), Color(0.25, 0.2, 0.18)])
		d.append([Vector3(p.x + k * 3.6, g + 1.25, p.y - 1.8), Vector3(0.7, 0.2, 0.7), Color(0.25, 0.2, 0.18)])
		d.append([Vector3(p.x + k * 3.6, g + 1.5, p.y - 1.8), Vector3(0.45, 0.45, 0.45), Color(1.0, 0.55, 0.1), Vector3(0.4, 0.7, 0.3)])
	d.append([Vector3(p.x, g + 4.7, p.y - 1.0), Vector3(5.6, 0.7, 1.5), Kamelenbaan.STEEN.darkened(0.08)])
	d.append([Vector3(p.x, g + 5.25, p.y - 1.0), Vector3(6.2, 0.4, 1.8), Color(0.2, 0.45, 0.65)])
	d.append([Vector3(p.x, g + 4.75, p.y - 1.8), Vector3(0.7, 0.7, 0.12), Color(1.0, 0.82, 0.25), Vector3(0, 0, PI * 0.25)])


func _borden() -> void:
	var m := Kamelenbaan.op(0, 0)
	var r := Vector2.from_angle(Kamelenbaan.richting(0)) * 0.1
	_label("KAMELENRACE", Vector3(m.x - r.x, _grond(m) + 7.0, m.y - r.y), 1.1, Color(1.0, 0.92, 0.7), -Kamelenbaan.richting(0) - PI * 0.5)
	var t := Kamelenbaan.TENT.get_center()
	_label("KAMELEN-KAMIEL", Vector3(t.x, _grond(t) + 2.5, t.y + 2.42), 0.45, Color(1.0, 0.92, 0.7), 0.0)


func _label(tekst: String, waar: Vector3, groot: float, kleur: Color, draai: float) -> void:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 80
	l.outline_size = 12
	l.pixel_size = groot / 80.0
	l.modulate = kleur
	l.outline_modulate = Color(0.25, 0.08, 0.05)
	l.double_sided = false
	l.position = waar
	l.rotation.y = draai
	l.visibility_range_end = 150.0
	add_child(l)


func _process(_dt: float) -> void:
	if spel == null:
		return
	var k := spel.kamelen
	visible = VerreLanden.van(spel.speler_pos()) == VerreLanden.Land.ZANDBAK
	if not visible:
		return
	var race := k.racet()
	_plekken.visible = race
	for i in _muurtjes.size():
		_muurtjes[i].visible = race
		_muurtjes[i].scale.y = 1.0 if k.muurtjes[i] <= 0.0 else 0.25
	for i in _zadels.size():
		var d: Dieren.Dier = k.kameel if i == 0 else k.tegen[i - 1].dier if race and i <= k.tegen.size() else null
		_zadels[i].visible = d != null
		if d:
			_zadels[i].global_transform = Transform3D(Basis(Vector3.UP, -d.hoek), Vector3(d.pos.x, d.hoogte, d.pos.y))
		if i > 0:
			_modellen[i - 1].visible = d != null
			if d:
				_poppen[i - 1].pos = d.pos
				_poppen[i - 1].hoek = d.hoek
				_poppen[i - 1].hoogte = d.hoogte + Kamelen.RUG + 0.05 * sin(d.stap * 3.2)
	for i in _spuug.size():
		_spuug[i].visible = i < k.spuugjes.size()
		if _spuug[i].visible:
			var q: Array = k.spuugjes[i]
			_spuug[i].global_position = (q[0] as Vector3).lerp(q[1], q[2]) + Vector3(0, sin(q[2] * PI) * 0.8, 0)
	_stof.emitting = k.rit != Kamelen.Rit.NIETS and k.z <= 0.0 and k.v > 9.0
	if _stof.emitting:
		_stof.global_position = Vector3(spel.speler.pos.x, spel.terrein.hoogte(spel.speler.pos) + 0.1, spel.speler.pos.y)
