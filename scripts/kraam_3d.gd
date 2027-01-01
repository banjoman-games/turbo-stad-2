class_name Kraam3D
extends Node3D
## De frikandellenkraam in 3D. Tijdens het bakken kijk je van achter de toonbank naar buiten: dan zijn het dak en de achterwand weg.

const ZIE := 200.0
const ROOD := Color(0.85, 0.15, 0.12)
const WIT := Color(0.96, 0.95, 0.92)
const STAAL := Color(0.72, 0.75, 0.8)
const SAUS := [Color(1.0, 0.97, 0.78), Color(0.85, 0.3, 0.08), Color(0.97, 0.93, 0.98)]

var spel: Spel
var _dicht: Node3D                          ## dak, achterwand en bord
var _werk: Node3D                           ## alles wat je alleen tijdens het bakken ziet
var _vorm := {}                             ## [snack, staat] -> Mesh (0 = rauw, 1 = goudbruin, 2 = zwart)
var _in_vet: Array[MeshInstance3D] = []
var _rook: Array[CPUParticles3D] = []
var _op_blad: MeshInstance3D
var _saus: Array[MeshInstance3D] = []
var _pijl: MeshInstance3D
var _modellen := {}                         ## Klant -> Poppetje3D
var _borden: Array[Label3D] = []
var _harten: Array[Label3D] = []
var _lamp: OmniLight3D
var _krat: MeshInstance3D                   ## voor de hond


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Kraam.MIDDEN.x, Kraam.VLOER, Kraam.MIDDEN.y)
	rotation.y = -Kraam.HOEK
	_maak_kraam()


func _mesh(d: Array, ouder: Node3D, licht := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	if licht:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		mi.material_override = m
	mi.visibility_range_end = ZIE
	ouder.add_child(mi)
	return mi


func _maak_kraam() -> void:
	var d := []
	var r := Kraam.HOK
	d.append([Vector3(0, 0.04, r.get_center().y), Vector3(r.size.x, 0.1, r.size.y), Color(0.45, 0.45, 0.48)])
	for i in 9:                                        # de toonbank, rood met wit
		d.append([Vector3(r.position.x + (i + 0.5) * 0.6, 0.48, 1.34), Vector3(0.6, 0.96, 0.12), ROOD if i % 2 == 0 else WIT])
	d.append([Vector3(0, 0.98, 1.0), Vector3(r.size.x, 0.08, 1.1), STAAL])
	d.append([Vector3(0, 1.05, 1.36), Vector3(r.size.x + 0.1, 0.08, 0.36), Color(0.6, 0.42, 0.24)])
	for x: float in [r.position.x + 0.06, r.end.x - 0.06]:
		d.append([Vector3(x, 0.5, -0.1), Vector3(0.12, 1.0, r.size.y - 0.1), ROOD])
		d.append([Vector3(x, 1.5, 1.32), Vector3(0.12, 2.9, 0.12), WIT])
		d.append([Vector3(x, 1.5, r.position.y + 0.06), Vector3(0.12, 2.9, 0.12), WIT])
	for i in 3:                                        # de bakken met vet
		var x := Kraam.plek_x(i)
		d.append([Vector3(x, 1.06, 0.82), Vector3(0.54, 0.12, 0.66), STAAL.darkened(0.25)])
		d.append([Vector3(x, 1.09, 0.82), Vector3(0.46, 0.09, 0.56), Color(0.85, 0.62, 0.15)])
		d.append([Vector3(x, 1.16, 0.42), Vector3(0.06, 0.05, 0.3), Color(0.12, 0.12, 0.14)])
	for i in 2:                                        # flessen mayo en curry
		var x := Kraam.plek_x(3 + i)
		d.append([Vector3(x, 1.2, 0.85), Vector3(0.22, 0.38, 0.22), SAUS[i]])
		d.append([Vector3(x, 1.44, 0.85), Vector3(0.1, 0.12, 0.1), [Color(0.2, 0.4, 0.85), Color(0.6, 0.15, 0.05)][i]])
	var u := Kraam.plek_x(5)
	d.append([Vector3(u, 1.1, 0.85), Vector3(0.42, 0.16, 0.42), STAAL])
	for i in 9:
		d.append([Vector3(u - 0.14 + 0.14 * (i % 3), 1.19, 0.71 + 0.14 * (i / 3)), Vector3(0.1, 0.06, 0.1), SAUS[2].darkened(0.08 * (i % 2)), Vector3(0.3 * i, i, 0)])
	var b := Kraam.plek_x(6)
	d.append([Vector3(b, 1.05, 0.85), Vector3(0.5, 0.04, 0.56), Color(0.35, 0.22, 0.14)])
	d.append([Vector3(b, 1.08, 0.85), Vector3(0.44, 0.03, 0.3), WIT])
	var a := Kraam.plek_x(7)
	d.append([Vector3(a, 0.98, 0.72), Vector3(0.44, 0.16, 0.5), Color(0.25, 0.4, 0.28)])
	d.append([Vector3(a, 1.065, 0.72), Vector3(0.34, 0.01, 0.4), Color(0.05, 0.06, 0.05)])
	_mesh(d, self)
	_dicht = Node3D.new()
	add_child(_dicht)
	d = []
	d.append([Vector3(0, 1.45, r.position.y + 0.06), Vector3(r.size.x, 2.8, 0.1), WIT])
	for x: float in [r.position.x + 0.06, r.end.x - 0.06]:
		d.append([Vector3(x, 1.9, -0.1), Vector3(0.1, 1.9, r.size.y - 0.2), WIT])
	for i in 9:                                        # een gestreept dak met een afdakje
		d.append([Vector3(r.position.x + (i + 0.5) * 0.6, 2.95, -0.1), Vector3(0.6, 0.12, r.size.y + 0.2), ROOD if i % 2 == 0 else WIT])
		d.append([Vector3(r.position.x + (i + 0.5) * 0.6, 2.75, 1.85), Vector3(0.6, 0.08, 0.95), ROOD if i % 2 == 0 else WIT, Vector3(0.4, 0, 0)])
	d.append([Vector3(0, 3.35, 1.3), Vector3(4.4, 0.75, 0.12), Color(1.0, 0.8, 0.2)])
	for k in 4:                                        # een reuzenfrikandel op het dak
		d.append([Vector3(0, 4.05, 0.1), Vector3(3.4, 0.62, 0.26), Color(0.5, 0.27, 0.13).lightened(0.05 * (k % 2)), Vector3(k * PI / 4.0, 0, 0)])
	for i in 9:
		d.append([Vector3(-1.2 + i * 0.3, 4.4, 0.1 + 0.1 * (1 if i % 2 == 0 else -1)), Vector3(0.36, 0.1, 0.12), SAUS[0], Vector3(0, 0.7 * (1 if i % 2 == 0 else -1), 0)])
	_mesh(d, _dicht)
	var l := Label3D.new()
	l.text = "DE VETTE HAP"
	l.font_size = 80
	l.pixel_size = 0.0066
	l.outline_size = 16
	l.modulate = ROOD
	l.outline_modulate = Color.WHITE
	l.double_sided = false
	l.visibility_range_end = 120.0
	l.position = Vector3(0, 3.35, 1.38)
	_dicht.add_child(l)
	_mesh([[Vector3(-1.2, 2.82, 0.3), Vector3(0.5, 0.06, 0.12), Color(1, 0.95, 0.75)], [Vector3(1.2, 2.82, 0.3), Vector3(0.5, 0.06, 0.12), Color(1, 0.95, 0.75)]], _dicht, true)


## De blokken van een snack; de kleur hangt af van hoe lang hij bakte.
func _snack(s: int, staat: int) -> Mesh:
	var nr := s * 3 + staat
	if _vorm.has(nr):
		return _vorm[nr]
	var d := []
	var kleur: Color = [[Color(0.75, 0.55, 0.45), Color(0.5, 0.26, 0.12), Color(0.07, 0.06, 0.06)], [Color(0.9, 0.82, 0.6), Color(0.78, 0.5, 0.16), Color(0.08, 0.07, 0.06)], [Color(0.97, 0.93, 0.7), Color(1.0, 0.78, 0.22), Color(0.1, 0.08, 0.06)]][s][staat]
	match s:
		Kraam.Snack.FRIKANDEL:
			for k in 2:
				d.append([Vector3.ZERO, Vector3(0.11, 0.11, 0.46), kleur.lightened(0.05 * k), Vector3(0, 0, k * PI / 4.0)])
		Kraam.Snack.KROKET:
			for k in 2:
				d.append([Vector3.ZERO, Vector3(0.15, 0.15, 0.32), kleur.lightened(0.06 * k), Vector3(0, 0, k * PI / 4.0)])
			for k in 5:
				d.append([Vector3(0.05 * (k % 3 - 1), 0.08, -0.12 + k * 0.06), Vector3(0.03, 0.03, 0.03), kleur.lightened(0.2)])
		Kraam.Snack.PATAT:
			for k in 14:
				d.append([Vector3(0.05 * (k % 5 - 2), 0.02 + 0.03 * (k % 3), 0.06 * (k % 4) - 0.1), Vector3(0.04, 0.04, 0.24), kleur.darkened(0.07 * (k % 3)), Vector3(0.3 * (k % 3 - 1), k * 0.9, 0)])
	_vorm[nr] = Kermis3D.blokken(d)
	return _vorm[nr]


func _maak_werk() -> void:
	_werk = Node3D.new()
	add_child(_werk)
	for i in 3:
		var mi := _mesh([[Vector3.ZERO, Vector3.ONE * 0.1, WIT]], _werk)
		_in_vet.append(mi)
		var p := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.14, 0.14)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 1, 1, 0.35)
		q.material = m
		p.mesh = q
		p.amount = 10
		p.lifetime = 1.0
		p.direction = Vector3.UP
		p.spread = 15.0
		p.initial_velocity_min = 0.3
		p.initial_velocity_max = 0.7
		p.gravity = Vector3.ZERO
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.16, 0.0, 0.2)
		p.position = Vector3(Kraam.plek_x(i), 1.18, 0.82)
		p.emitting = false
		_werk.add_child(p)
		_rook.append(p)
	var bx := Kraam.plek_x(6)
	_op_blad = _mesh([[Vector3.ZERO, Vector3.ONE * 0.1, WIT]], _werk)
	_op_blad.position = Vector3(bx, 1.17, 0.85)
	_op_blad.rotation.y = PI * 0.5
	for i in 3:
		var d := []
		for k in 6:
			if i == 2:
				d.append([Vector3(-0.16 + k * 0.064, 0.1, 0.05 * (k % 3 - 1)), Vector3(0.05, 0.04, 0.05), SAUS[2], Vector3(k, k * 2, 0)])
			else:
				d.append([Vector3(-0.16 + k * 0.064, 0.075, (0.03 if k % 2 == 0 else -0.03) + (i * 2 - 1) * 0.025), Vector3(0.09, 0.03, 0.035), SAUS[i], Vector3(0, 0.7 if k % 2 == 0 else -0.7, 0)])
		var mi := _mesh(d, _werk)
		mi.position = _op_blad.position
		_saus.append(mi)
	_pijl = _mesh([[Vector3(0, 0.1, 0), Vector3(0.07, 0.16, 0.07), Color(1, 0.9, 0.2)], [Vector3(0, 0, 0), Vector3(0.15, 0.15, 0.07), Color(1, 0.9, 0.2), Vector3(0, 0, PI / 4.0)]], _werk, true)
	for i in Kraam.RIJ.size() + 3:
		for lijst: Array in [_borden, _harten]:
			var l := Label3D.new()
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.font_size = 64
			l.pixel_size = 0.0026 if lijst == _borden else 0.003
			l.outline_size = 18
			l.width = 640.0
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			l.no_depth_test = true
			_werk.add_child(l)
			lijst.append(l)
	_krat = _mesh([[Vector3(0, 0.33, 0), Vector3(0.9, 0.66, 1.1), Color(0.6, 0.42, 0.24)], [Vector3(0, 0.67, 0), Vector3(0.94, 0.06, 1.14), Color(0.72, 0.52, 0.3)], [Vector3(0, 0.35, 0), Vector3(0.94, 0.12, 1.14), Color(0.72, 0.52, 0.3)]], _werk)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, 2.7, 1.2)
	_lamp.omni_range = 7.0
	_lamp.light_color = Color(1.0, 0.9, 0.7)
	_lamp.shadow_enabled = false
	_werk.add_child(_lamp)


func _process(_dt: float) -> void:
	if spel == null:
		return
	var k := spel.kraam
	visible = k.bakt or spel.speler_pos().distance_to(Kraam.MIDDEN) < ZIE + 15.0
	if not visible:
		return
	_dicht.visible = not k.bakt
	if k.bakt and _werk == null:
		_maak_werk()
	if _werk:
		_werk.visible = k.bakt
	for q: Kraam.Klant in _modellen.keys():
		if not k.klanten.has(q):
			_modellen[q].queue_free()
			_modellen.erase(q)
	if not k.bakt:
		return
	_lamp.light_energy = 1.4 * spel.klimaat.nacht()
	_lamp.visible = _lamp.light_energy > 0.05
	var t := Time.get_ticks_msec() * 0.001
	for i in 3:
		var b := k.bakken[i]
		_in_vet[i].visible = b.tijd >= 0.0
		_rook[i].emitting = b.tijd >= 0.0
		if b.tijd < 0.0:
			continue
		_in_vet[i].mesh = _snack(i, 2 if k.zwart(i) else 1 if k.gaar(i) else 0)
		_in_vet[i].position = Vector3(Kraam.plek_x(i), 1.17 + 0.012 * sin(t * 9.0 + i), 0.82)
		((_rook[i].mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color(0.1, 0.1, 0.1, 0.6) if k.zwart(i) else Color(1, 0.9, 0.4, 0.55) if k.gaar(i) else Color(1, 1, 1, 0.3)
	_op_blad.visible = k.op_blad >= 0
	if k.op_blad >= 0:
		_op_blad.mesh = _snack(k.op_blad, 2 if k.verbrand else 1)
	for i in 3:
		_saus[i].visible = k.op_blad >= 0 and k.saus[i]
	_pijl.position = Vector3(Kraam.plek_x(k.plek), 1.62 + 0.04 * sin(t * 6.0), 0.8)
	_krat.visible = false
	for i in _borden.size():
		var q: Kraam.Klant = k.klanten[i] if i < k.klanten.size() else null
		var wacht := q != null and q.fase == Kraam.Fase.WACHT
		_borden[i].visible = q != null and (q.roep != "" or wacht)
		_harten[i].visible = wacht
		if q == null:
			continue
		if q.pop and not _modellen.has(q):
			var m := Poppetje3D.new()
			m.top_level = true
			add_child(m)
			m.start(q.pop)
			_modellen[q] = m
		if q.dier and wacht:
			_krat.visible = true
			_krat.position = Vector3(q.pos.x, 0, q.pos.y)
		var h := 2.05 if q.pop else 1.75
		_harten[i].position = Vector3(q.pos.x, h, q.pos.y)
		_harten[i].text = "♥".repeat(clampi(ceili(q.geduld * 5.0), 0, 5))
		_harten[i].modulate = Color(1, 0.3, 0.35)
		_borden[i].position = Vector3(q.pos.x, h + 0.2, q.pos.y)
		_borden[i].text = q.roep if q.roep != "" else k.wens(q)
		_borden[i].modulate = Color(1.0, 0.85, 0.3) if q.roep != "" else Color.WHITE
