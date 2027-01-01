class_name Schatjacht3D
extends Node3D
## De schatjacht: de fles met het stuk kaart, de kuilen, de kist en de hoed van Kapitein Houtje.

const ZIE := 120.0

var spel: Spel
var _fles: Node3D
var _hoed: MeshInstance3D
var _kist: MeshInstance3D
var _schep: MeshInstance3D
var _gaten: Array[MeshInstance3D] = []
var _gat: Mesh
var _tijd := 0.0


func start(s: Spel) -> void:
	spel = s
	_fles = Node3D.new()
	add_child(_fles)
	var glas := Color(0.2, 0.6, 0.4)
	_mesh([[Vector3(0, 0.3, 0), Vector3(0.34, 0.6, 0.34), glas], [Vector3(0, 0.7, 0), Vector3(0.16, 0.25, 0.16), glas.lightened(0.15)], [Vector3(0, 0.87, 0), Vector3(0.12, 0.12, 0.12), Color(0.6, 0.42, 0.25)],
		[Vector3(0, 0.33, 0), Vector3(0.36, 0.34, 0.36), Color(0.95, 0.87, 0.68)]], _fles)
	var gloed := MeshInstance3D.new()           # een draaiende glinstering erboven
	gloed.mesh = Kermis3D.blokken([[Vector3(0, 1.5, 0), Vector3(0.1, 0.6, 0.1), Color(1, 0.9, 0.3)], [Vector3(0, 1.5, 0), Vector3(0.6, 0.1, 0.1), Color(1, 0.9, 0.3)]])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	gloed.material_override = m
	_fles.add_child(gloed)
	var zwart := Color(0.1, 0.1, 0.13)
	_hoed = _mesh([[Vector3(0, 0, 0), Vector3(0.34, 0.1, 0.62), zwart], [Vector3(0, 0.1, 0), Vector3(0.24, 0.18, 0.36), zwart], [Vector3(0.14, 0.1, 0), Vector3(0.04, 0.11, 0.12), Color(0.95, 0.95, 0.9)]], self)
	var hout := Color(0.45, 0.27, 0.12)
	var goud := Color(1.0, 0.8, 0.2)
	_kist = _mesh([[Vector3(0, 0.25, 0), Vector3(1.0, 0.55, 0.7), hout], [Vector3(0, 0.53, 0), Vector3(0.86, 0.12, 0.56), goud], [Vector3(-0.18, 0.62, 0.05), Vector3(0.3, 0.12, 0.3), goud.lightened(0.2)],
		[Vector3(0, 0.78, -0.42), Vector3(1.0, 0.5, 0.18), hout.lightened(0.1), Vector3(-0.35, 0, 0)], [Vector3(-0.3, 0.25, 0), Vector3(0.1, 0.58, 0.74), goud.darkened(0.2)], [Vector3(0.3, 0.25, 0), Vector3(0.1, 0.58, 0.74), goud.darkened(0.2)]], self)
	_schep = _mesh([[Vector3(0, 0.75, 0), Vector3(0.06, 1.2, 0.06), hout.lightened(0.2)], [Vector3(0, 0.1, 0), Vector3(0.06, 0.34, 0.28), Color(0.6, 0.62, 0.66)], [Vector3(0, 1.35, 0), Vector3(0.06, 0.06, 0.3), hout]], self)
	var aarde := Color(0.36, 0.24, 0.14)
	var d := [[Vector3(0, 0.03, 0), Vector3(1.5, 0.08, 1.2), Color(0.13, 0.08, 0.05)]]
	for i in 9:                                 # een rand van losse aarde
		var a := i * TAU / 9.0
		d.append([Vector3(cos(a) * 0.85, 0.08, sin(a) * 0.7), Vector3(0.5, 0.28 + 0.1 * (i % 3), 0.42), aarde.lightened(0.05 * (i % 3)), Vector3(0.2, a, 0.15)])
	_gat = Kermis3D.blokken(d)


func _mesh(d: Array, ouder: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	ouder.add_child(mi)
	return mi


func _process(dt: float) -> void:
	_tijd += dt
	var j := spel.schatjacht
	var waar := spel.speler_pos()
	_fles.visible = false
	if j.fase == Schatjacht.Fase.ZOEK:
		var q := j.plekken[j.stuk]
		_fles.visible = waar.distance_to(Vector2(q.x, q.y)) < ZIE
		_fles.position = Vector3(q.x, q.z, q.y)
		_fles.rotation.y = _tijd * 1.5
	var v := j.baas.v
	_hoed.visible = v != null and v.staat == Voetganger.Staat.WACHT
	if _hoed.visible:
		_hoed.position = Vector3(v.pos.x, v.hoogte + 1.83, v.pos.y)
		_hoed.rotation.y = -v.hoek
	_schep.visible = j.vast()
	if _schep.visible:
		var s := spel.speler
		var p := s.pos + Vector2.from_angle(s.hoek) * 0.7
		_schep.position = Vector3(p.x, s.hoogte + 0.1 + 0.25 * absf(sin(j.graaft * 7.0)), p.y)
		_schep.rotation = Vector3(0, -s.hoek, 0.35)
	while _gaten.size() < j.kuilen.size():
		var g := MeshInstance3D.new()
		g.mesh = _gat
		g.material_override = Kermis3D.verf()
		g.visibility_range_end = 90.0
		add_child(g)
		_gaten.append(g)
	_kist.visible = false
	for i in _gaten.size():
		_gaten[i].visible = i < j.kuilen.size()
		if not _gaten[i].visible:
			continue
		var k: Array = j.kuilen[i]
		_gaten[i].position = Vector3(k[0].x, k[1], k[0].y)
		_gaten[i].scale = Vector3.ONE * (0.75 + 0.25 * k[2])
		if k[2] >= 3:
			_kist.visible = true
			_kist.position = _gaten[i].position + Vector3(0, 0.1, 0)
