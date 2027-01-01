class_name Tempel3D
extends Node3D
## De geheime tempel op Palmpje, en de graffiti in de stad.

const KLEUREN := [Color(1.0, 0.35, 0.55), Color(0.3, 0.8, 1.0), Color(1.0, 0.75, 0.15), Color(0.6, 0.45, 1.0), Color(0.4, 0.9, 0.4)]

var spel: Spel
var _code: Label3D


func start(s: Spel) -> void:
	spel = s
	_maak_tempel()
	for i in spel.tempel.muren.size():
		_maak_graffiti(spel.tempel.muren[i], i)
	spel.tempel.code_veranderd.connect(_schrijf)
	_schrijf()


func _schrijf() -> void:
	if _code:
		_code.text = " ".join(spel.tempel.code.split(""))


func _mesh(d: Array, ouder: Node3D, ver: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ver
	ouder.add_child(mi)


func _maak_tempel() -> void:
	var t := Node3D.new()
	t.name = "Tempel"
	t.position = Vector3(Tempel.MIDDEN.x, Tempel.VLOER, Tempel.MIDDEN.y)
	add_child(t)
	var s := Tempel.STEEN
	var d := []
	var onder := -0.8
	for i in Tempel.TREDEN.size():
		var half: float = Tempel.TREDEN[i][0]
		var top: float = Tempel.TREDEN[i][1]
		d.append([Vector3(0, (onder + top) * 0.5, 0), Vector3(half * 2, top - onder, half * 2), s.darkened(0.06 * (i % 2))])
		d.append([Vector3(0, top - 0.12, 0), Vector3(half * 2 + 0.3, 0.24, half * 2 + 0.3), s.lightened(0.12)])
		for k in 5:                             # mos en lianen
			var x := -half + (k + 0.5) * half * 0.4
			d.append([Vector3(x, top - 0.5 - 0.15 * (k % 3), half + 0.04), Vector3(0.35, 1.0 + 0.3 * (k % 3), 0.1), Tempel.MOS.lightened(0.08 * (k % 2))])
			d.append([Vector3(half + 0.04, top - 0.5 - 0.15 * (k % 2), x), Vector3(0.1, 1.0 + 0.3 * (k % 2), 0.5), Tempel.MOS])
		onder = top
	# De deur, met het slot erin.
	d.append([Vector3(0, 1.3, 8.05), Vector3(3.2, 2.6, 0.3), s.darkened(0.3)])
	d.append([Vector3(0, 1.15, 8.22), Vector3(2.3, 2.3, 0.1), s.lightened(0.15)])
	d.append([Vector3(0, 1.15, 8.28), Vector3(0.06, 2.3, 0.04), s.darkened(0.5)])
	for i in 4:
		d.append([Vector3((i - 1.5) * 0.4, 1.45, 8.3), Vector3(0.32, 0.42, 0.08), Color(0.9, 0.72, 0.25)])
	for k: float in [-1.0, 1.0]:                # twee stenen apen
		var p := Vector3(k * 3.4, 0, 9.6)
		d.append_array([[p + Vector3(0, 0.3, 0), Vector3(1.4, 0.6, 1.4), s.darkened(0.2)], [p + Vector3(0, 1.0, 0), Vector3(0.85, 0.9, 0.7), s], [p + Vector3(0, 1.8, 0.05), Vector3(0.8, 0.75, 0.7), s.lightened(0.06)],
			[p + Vector3(-0.5, 1.85, 0), Vector3(0.25, 0.35, 0.2), s.darkened(0.1)], [p + Vector3(0.5, 1.85, 0), Vector3(0.25, 0.35, 0.2), s.darkened(0.1)], [p + Vector3(0, 1.62, 0.42), Vector3(0.5, 0.3, 0.16), s.lightened(0.2)],
			[p + Vector3(-0.18, 1.95, 0.41), Vector3(0.13, 0.13, 0.06), Color(0.1, 0.1, 0.1)], [p + Vector3(0.18, 1.95, 0.41), Vector3(0.13, 0.13, 0.06), Color(0.1, 0.1, 0.1)],
			[p + Vector3(0, 1.05, 0.5), Vector3(0.42, 0.4, 0.4), Color(0.42, 0.27, 0.15)]])
	for q: Vector2 in [Vector2(-5.5, 11.5), Vector2(6.4, 12.3), Vector2(-9.6, 4.0), Vector2(9.5, -3.5), Vector2(-8.9, -7.5)]:      # brokken
		d.append([Vector3(q.x, 0.25, q.y), Vector3(0.9, 0.7, 0.7), s.darkened(0.1), Vector3(0.2, q.x, 0.15)])
	for i in 6:
		d.append([Vector3(sin(i * 2.4) * 0.5, 0.02, 9.6 + i * 0.75), Vector3(1.5, 0.08, 0.6), s.lightened(0.05), Vector3(0, 0.1 * sin(i * 3.0), 0)])
	_mesh(d, t, 190.0)


func _maak_graffiti(m: Tempel.Muur, i: int) -> void:
	var n := Node3D.new()
	n.name = "Graffiti%d" % i
	n.position = Vector3(m.pos.x, m.hoogte, m.pos.y)
	n.rotation.y = PI * 0.5 - m.naar.angle()    # +z = van de muur af
	add_child(n)
	var kleur: Color = KLEUREN[i % KLEUREN.size()]
	# Een dichtgemetseld stuk muur, anders hangt de verf voor de ramen.
	var d := [[Vector3(0, 1.75, 0.03), Vector3(7.0, 3.3, 0.06), Color(0.74, 0.72, 0.68)]]
	for k in 7:
		d.append([Vector3(k * 1.0 - 3.0, 0.5 + (k * 5 % 3) * 0.9, 0.065), Vector3(0.9, 0.04, 0.02), Color(0.6, 0.58, 0.54)])
	for k in 6:                                 # druipers
		d.append([Vector3(k * 0.85 - 2.1, 0.95 - 0.1 * (k % 3), 0.07), Vector3(0.05, 0.4 + 0.2 * (k % 3), 0.02), kleur])
	if m.tekst == "":
		var stam := Color(0.55, 0.32, 0.15)
		for k in 5:
			d.append([Vector3(-2.55 + 0.06 * k * k * 0.4, 0.5 + k * 0.42, 0.075), Vector3(0.22, 0.44, 0.03), stam.lightened(0.1 * (k % 2))])
		for k in 6:
			var a := PI * (0.02 + k * 0.19)
			d.append([Vector3(-2.15 + cos(a) * 0.48, 2.5 + sin(a) * 0.3, 0.08), Vector3(0.95, 0.2, 0.03), Color(0.15, 0.65, 0.25).lightened(0.12 * (k % 2)), Vector3(0, 0, a * 0.8 - (0.0 if a < PI * 0.5 else PI * 0.8))])
		for k: float in [-0.14, 0.14]:
			d.append([Vector3(-2.15 + k, 2.3, 0.1), Vector3(0.2, 0.2, 0.04), stam.darkened(0.3)])
	_mesh(d, n, 130.0)
	var l := Label3D.new()
	l.text = m.tekst
	l.font_size = 96
	l.outline_size = 20
	l.pixel_size = (1.35 if m.tekst == "" else 0.72) / 96.0
	l.modulate = kleur
	l.outline_modulate = Color(0.12, 0.08, 0.16)
	l.double_sided = false
	l.shaded = m.tekst != ""                   # de echte is van lichtgevende verf: 's nachts valt hij op
	l.position = Vector3(0.75 if m.tekst == "" else 0.0, 1.85, 0.12)
	l.rotation.z = 0.05 if i % 2 else -0.04
	l.visibility_range_end = 130.0
	n.add_child(l)
	if m.tekst == "":
		_code = l
