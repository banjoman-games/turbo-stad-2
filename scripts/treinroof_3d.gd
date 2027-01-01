class_name Treinroof3D
extends Node3D
## De treinroof in 3D: de Klunsbende, vliegende taarten, de goudkist en de lage balk. Alles wordt pas gemaakt bij de eerste roof.

var spel: Spel
var _bende: Array[Poppetje3D] = []
var _van: Treinroof.Bandiet
var _taarten: Array[MeshInstance3D] = []
var _kist: MeshInstance3D
var _balk: MeshInstance3D
var _sterren: Label3D
var _taartgezicht: MeshInstance3D


func _mesh(d: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visible = false
	add_child(mi)
	return mi


func _maak() -> void:
	var goud := Color(1.0, 0.8, 0.2)
	var hout := Color(0.45, 0.28, 0.14)
	_kist = _mesh([[Vector3(0, 0.22, 0), Vector3(0.55, 0.44, 0.85), hout], [Vector3(0, 0.5, 0), Vector3(0.5, 0.14, 0.8), goud], [Vector3(-0.28, 0.72, 0), Vector3(0.12, 0.46, 0.87), hout, Vector3(0, 0, 0.35)],
		[Vector3(0, 0.22, 0.3), Vector3(0.58, 0.46, 0.08), goud], [Vector3(0, 0.22, -0.3), Vector3(0.58, 0.46, 0.08), goud], [Vector3(0.05, 0.6, 0.12), Vector3(0.22, 0.1, 0.14), goud.lightened(0.3), Vector3(0.3, 0.5, 0)], [Vector3(-0.05, 0.6, -0.18), Vector3(0.22, 0.1, 0.14), goud.lightened(0.2), Vector3(-0.3, 0.9, 0)]])
	for i in 5:
		_taarten.append(_mesh([[Vector3(0, 0, 0), Vector3(0.1, 0.34, 0.34), Color(0.85, 0.62, 0.35)], [Vector3(0, 0, 0), Vector3(0.1, 0.34, 0.34), Color(0.85, 0.62, 0.35), Vector3(PI / 4, 0, 0)],
			[Vector3(-0.08, 0, 0), Vector3(0.1, 0.27, 0.27), Color(1.0, 0.97, 0.92)], [Vector3(-0.15, 0, 0), Vector3(0.08, 0.1, 0.1), Color(0.9, 0.1, 0.15)]]))
	_taartgezicht = _mesh([[Vector3(0.16, 1.63, 0), Vector3(0.06, 0.24, 0.26), Color(1.0, 0.97, 0.92)], [Vector3(0.16, 1.47, 0.05), Vector3(0.05, 0.14, 0.07), Color(1.0, 0.97, 0.92)], [Vector3(0.21, 1.66, 0), Vector3(0.06, 0.06, 0.06), Color(0.9, 0.1, 0.15)]])
	# De balk: een paal rechts van de weg, met een arm over de rijstrook (x = vooruit, z = naar rechts).
	var top := Treinroof.DAKHOOGTE + Treinroof.BALK_H
	var d := [[Vector3(0, top * 0.5 + 0.2, 3.6), Vector3(0.28, top + 0.9, 0.28), Color(0.35, 0.36, 0.4)]]
	for i in 11:
		d.append([Vector3(0, top + 0.14, 3.6 - i * 0.5), Vector3(0.22, 0.28, 0.5), Color(0.98, 0.8, 0.1) if i % 2 == 0 else Color(0.1, 0.1, 0.12)])
	d.append([Vector3(0, top + 0.75, 0.6), Vector3(0.1, 0.8, 3.4), Color(0.8, 0.12, 0.1)])
	_balk = _mesh(d)
	var l := _label("MAX 3 METER", 0.5)
	l.position = Vector3(-0.08, top + 0.75, 0.6)
	l.rotation.y = -PI * 0.5
	l.double_sided = false
	_balk.add_child(l)
	_sterren = _label("", 0.45)
	_sterren.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sterren.visible = false
	add_child(_sterren)


func _label(t: String, groot: float) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = 80
	l.pixel_size = groot / 80.0
	l.outline_size = 16
	l.outline_modulate = Color(0.2, 0.02, 0.02)
	return l


func _process(_dt: float) -> void:
	if spel == null:
		return
	var r := spel.treinroof
	visible = r.op_dak()
	if not visible:
		if not _bende.is_empty():
			for m in _bende:
				m.queue_free()
			_bende.clear()
			_van = null
		return
	if _kist == null:
		_maak()
	if _van != r.bende[0]:                           # een nieuwe roof
		for m in _bende:
			m.queue_free()
		_bende.clear()
		_van = r.bende[0]
		for b in r.bende:
			var m := Poppetje3D.new()
			add_child(m)
			m.start(b.pop)
			_bende.append(m)
	for i in _bende.size():
		_bende[i].visible = r.bende[i].staat != Treinroof.Staat.WEG
	for i in _taarten.size():
		_taarten[i].visible = i < r.taarten.size()
		if _taarten[i].visible:
			var t := r.taarten[i]
			_zet(_taarten[i], r.plaats(t.u, t.y, t.z))
	var gepakt := r.fase == Treinroof.Fase.FEEST or r.fase == Treinroof.Fase.UIT and r._gelukt
	_kist.visible = true
	if gepakt:                                        # boven je hoofd
		_zet(_kist, r.plaats(r.u, r.y, r.z + 2.15))
	else:
		_zet(_kist, r.plaats(Treinroof.KIST_U + 0.35, 0.0, 0.0))
	_balk.visible = r.balk_u != INF
	_balk.position = r.balk_plek
	_balk.rotation.y = -r.balk_hoek
	_taartgezicht.visible = r.taart_op > 0.0
	if _taartgezicht.visible:
		_zet(_taartgezicht, r.plaats(r.u, r.y, r.z - (0.42 if spel.speler.bukt else 0.0)))
	var b := r.nu()
	_sterren.visible = b != null and (b.staat == Treinroof.Staat.DUIZELIG or b.staat == Treinroof.Staat.DUW)
	if _sterren.visible:
		var duizelig := b.staat == Treinroof.Staat.DUIZELIG
		_sterren.text = "* * *" if duizelig else "!"
		_sterren.modulate = Color(1.0, 0.9, 0.2) if duizelig else Color(1.0, 0.25, 0.15)
		_sterren.position = Vector3(b.pop.pos.x, b.pop.hoogte + 2.25 * b.pop.vorm.y, b.pop.pos.y)


func _zet(n: Node3D, w: Array) -> void:
	var p: Vector2 = w[0]
	n.position = Vector3(p.x, w[1], p.y)
	n.rotation.y = -float(w[2])
