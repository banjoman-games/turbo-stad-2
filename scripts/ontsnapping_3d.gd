class_name Ontsnapping3D
extends Node3D
## De ontsnapping in 3D: de bende met hun vermommingen, de echte dozen, struiken en kliko's, de parachute van de hond
## en de H bij de gevangenis. Het zoeklicht tekent Politie3D. Modellen worden pas gemaakt bij de eerste zoektocht.

var spel: Spel
var _bende: Array[Poppetje3D] = []
var _van: Ontsnapping.Bandiet
var _om: Array[Dictionary] = []             ## per bandiet: ding -> model
var _nep: Array[Dictionary] = []
var _scherm: MeshInstance3D
var _lakens: MeshInstance3D
var _pad: MeshInstance3D
var _lamp := SpotLight3D.new()              ## een echte lamp, zonder schaduw: zo licht ook de boef zelf op
var _ballonnen: Array[Label3D] = []
var _vlieg: Array[float] = [0.0, 0.0, 0.0]  ## de vermomming vliegt weg (s)


func _mesh(d: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visible = false
	add_child(mi)
	return mi


func _model(ding: String) -> MeshInstance3D:
	var karton := Color(0.72, 0.54, 0.34)
	match ding:
		"doos":
			return _mesh([[Vector3(0, 0.95, 0), Vector3(0.95, 1.15, 0.95), karton], [Vector3(0, 1.54, 0), Vector3(0.97, 0.03, 0.14), karton.lightened(0.35)], [Vector3(0.49, 1.05, 0), Vector3(0.02, 0.5, 0.14), karton.lightened(0.35)],
				[Vector3(0.48, 0.75, 0.28), Vector3(0.02, 0.22, 0.22), Color(0.75, 0.12, 0.1)], [Vector3(-0.56, 1.6, 0), Vector3(0.35, 0.03, 0.9), karton.darkened(0.1), Vector3(0, 0, 0.5)]])
		"struik":
			var groen := Color(0.2, 0.42, 0.16)
			return _mesh([[Vector3(0, 0.95, 0), Vector3(1.1, 0.95, 1.1), groen], [Vector3(0, 1.0, 0), Vector3(1.15, 0.9, 1.15), groen.lightened(0.08), Vector3(0.2, 0.78, 0.1)], [Vector3(0.1, 1.45, 0.05), Vector3(0.8, 0.55, 0.8), groen.lightened(0.15), Vector3(0.3, 0.4, 0.2)],
				[Vector3(-0.3, 0.75, 0.35), Vector3(0.6, 0.5, 0.6), groen.darkened(0.15), Vector3(0.5, 0.2, 0.4)], [Vector3(0.45, 1.2, 0.3), Vector3(0.12, 0.12, 0.12), Color(0.95, 0.3, 0.45)], [Vector3(0.2, 1.5, -0.4), Vector3(0.12, 0.12, 0.12), Color(0.95, 0.3, 0.45)]])
	var bak := Color(0.16, 0.3, 0.22)
	return _mesh([[Vector3(0, 0.95, 0), Vector3(0.78, 1.15, 0.82), bak], [Vector3(0.03, 1.57, 0), Vector3(0.95, 0.12, 0.92), Color(0.2, 0.45, 0.75)], [Vector3(-0.5, 1.5, 0), Vector3(0.12, 0.08, 0.7), bak.darkened(0.3)],
		[Vector3(-0.35, 0.42, 0.45), Vector3(0.3, 0.3, 0.08), Color(0.08, 0.08, 0.09)], [Vector3(-0.35, 0.42, -0.45), Vector3(0.3, 0.3, 0.08), Color(0.08, 0.08, 0.09)], [Vector3(0.4, 1.1, 0), Vector3(0.02, 0.28, 0.4), Color(0.9, 0.9, 0.85)]])


func _alle() -> Dictionary:
	var d := {}
	for ding: String in Ontsnapping.DINGEN:
		d[ding] = _model(ding)
	return d


func _maak() -> void:
	for i in 3:
		_om.append(_alle())
		var l := Label3D.new()
		l.font_size = 64
		l.fixed_size = true                          # ook van hoog te lezen
		l.pixel_size = 0.00055
		l.outline_size = 18
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.visible = false
		add_child(l)
		_ballonnen.append(l)
	for i in Ontsnapping.NEP:
		_nep.append(_alle())
	# Een parachute met acht banen en vier touwtjes, op hondenmaat.
	var d := []
	for i in 8:
		var h := i * TAU / 8.0
		var kleur := Color(0.15, 0.3, 0.75) if i % 2 == 0 else Color(0.95, 0.95, 0.95)
		d.append([Vector3(cos(h) * 0.75, 2.45, sin(h) * 0.75), Vector3(1.05, 0.06, 0.9), kleur, Vector3(0, -h, -0.5)])
	d.append([Vector3(0, 2.68, 0), Vector3(0.9, 0.06, 0.9), Color(1.0, 0.8, 0.2)])
	for i in 4:
		var h := i * TAU / 4.0 + 0.4
		d.append([Vector3(cos(h) * 0.5, 1.5, sin(h) * 0.5), Vector3(0.03, 1.8, 0.03), Color(0.2, 0.2, 0.2), Vector3(sin(h) * 0.45, 0, -cos(h) * 0.45)])
	_scherm = _mesh(d)
	# Aan elkaar geknoopte lakens over de muur: zo kwamen ze eruit.
	var l := []
	for i in 9:
		l.append([Vector3(sin(i * 1.7) * 0.12, 5.1 - i * 0.58, 0.45), Vector3(0.34, 0.6, 0.1), Color(0.95, 0.95, 0.97) if i % 2 == 0 else Color(0.5, 0.65, 0.9), Vector3(0, 0, 0.25 if i % 2 == 0 else -0.25)])
		l.append([Vector3(sin(i * 1.7) * 0.12, 4.82 - i * 0.58, 0.47), Vector3(0.2, 0.14, 0.16), Color(0.8, 0.82, 0.88)])
	_lakens = _mesh(l)
	var m := Gevangenis.plek(Vector2(11.0, Gevangenis.MAAT.y * 0.5))
	_lakens.position = Vector3(m.x, Gevangenis.VLOER, m.y)


func start(s: Spel) -> void:
	spel = s
	var wit := Color(0.93, 0.93, 0.9)
	var d := [[Vector3(0, -0.2, 0), Vector3(11, 0.5, 11), Color(0.33, 0.34, 0.36)]]
	for k: float in [-1.0, 1.0]:
		d.append([Vector3(k * 1.3, 0.06, 0), Vector3(0.5, 0.03, 4.4), wit])
		d.append([Vector3(k * 5.2, 0.06, 0), Vector3(0.25, 0.03, 10.6), Color(0.95, 0.75, 0.15)])
		d.append([Vector3(0, 0.06, k * 5.2), Vector3(10.6, 0.03, 0.25), Color(0.95, 0.75, 0.15)])
	d.append([Vector3(0, 0.06, 0), Vector3(2.2, 0.03, 0.5), wit])
	_pad = _mesh(d)
	_pad.position = Vector3(Ontsnapping.PAD.x, spel.terrein.hoogte(Ontsnapping.PAD), Ontsnapping.PAD.y)
	_pad.visibility_range_end = 220.0
	_pad.visible = true
	_lamp.visible = false
	_lamp.spot_range = 110.0
	_lamp.spot_attenuation = 0.1
	_lamp.spot_angle_attenuation = 0.35
	_lamp.light_color = Color(1.0, 0.95, 0.8)
	_lamp.light_specular = 0.0
	add_child(_lamp)


func _process(dt: float) -> void:
	if spel == null:
		return
	var o := spel.ontsnapping
	_lamp.visible = o.schijnt()
	if _lamp.visible:
		var van := Vector3(o.heli.pos.x, o.heli.hoogte, o.heli.pos.y)
		var naar := Vector3(o.licht.x, maxf(0.0, spel.terrein.hoogte(o.licht)), o.licht.y)
		_lamp.look_at_from_position(van, naar, Vector3(cos(o.heli.hoek), 0.3, sin(o.heli.hoek)).normalized())
		_lamp.spot_angle = rad_to_deg(atan2(Ontsnapping.STRAAL * 1.15, van.distance_to(naar)))
		_lamp.light_energy = 1.7 if o._hoog() <= Ontsnapping.TE_HOOG else 0.3
	if o.bende.is_empty():
		if _van:
			for m in _bende:
				m.queue_free()
			_bende.clear()
			_van = null
			for d: Dictionary in _om + _nep:
				for m: MeshInstance3D in d.values():
					m.visible = false
			for l in _ballonnen:
				l.visible = false
			_scherm.visible = false
			_lakens.visible = false
		return
	if _om.is_empty():
		_maak()
	if _van != o.bende[0]:
		for m in _bende:
			m.queue_free()
		_bende.clear()
		_van = o.bende[0]
		for b in o.bende:
			var m := Poppetje3D.new()
			add_child(m)
			m.start(b.v)
			_bende.append(m)
	_lakens.visible = true
	for i in o.bende.size():
		_werk_bandiet(i, o.bende[i], dt)
	for i in _nep.size():
		for ding: String in _nep[i]:
			var m: MeshInstance3D = _nep[i][ding]
			m.visible = i < o.nep.size() and o.nep[i].ding == ding
			if m.visible:
				m.position = Vector3(o.nep[i].pos.x, o.nep[i].hoogte - 0.38, o.nep[i].pos.y)
				m.rotation.y = -o.nep[i].hoek
	_scherm.visible = o.hond_staat == Ontsnapping.Hond.VALT
	if _scherm.visible:
		_scherm.position = Vector3(o.hond.pos.x, o.hond.hoogte + 0.3, o.hond.pos.y)
		_scherm.rotation = Vector3(sin(o.hond_tijd * 2.0) * 0.1, o.hond_tijd * 0.3, 0)


func _werk_bandiet(i: int, b: Ontsnapping.Bandiet, dt: float) -> void:
	var v := b.v
	_bende[i].visible = b.staat != Ontsnapping.Staat.WEG
	var vermomd := b.staat == Ontsnapping.Staat.VERMOMD
	_vlieg[i] = 0.0 if vermomd else _vlieg[i] + dt
	for ding: String in _om[i]:
		var m: MeshInstance3D = _om[i][ding]
		m.visible = b.ding == ding and _vlieg[i] < 1.3
		if not m.visible:
			continue
		if vermomd:                                   # loopt hij, dan zie je zijn voeten eronder
			var wiebel := sin(v.stap * 2.6) * 0.1 * minf(v.snelheid, 1.0)
			m.position = Vector3(v.pos.x, v.hoogte + (-0.38 if v.bukt else 0.12 + absf(wiebel)), v.pos.y)
			m.rotation = Vector3(wiebel, -v.hoek, 0)
			m.scale = Vector3.ONE * (1.0 + (sin(Time.get_ticks_msec() * 0.05) * 0.03 if b.licht else 0.0))      # bibberen
		else:
			m.position.y += (6.0 - 14.0 * _vlieg[i]) * dt
			m.rotation += Vector3(5.0, 2.0, 3.0) * dt
	_ballonnen[i].visible = v.roep != "" and _bende[i].visible and v.pos.distance_squared_to(spel.speler_pos()) < 4900.0
	if _ballonnen[i].visible:
		_ballonnen[i].text = v.roep
		_ballonnen[i].position = Vector3(v.pos.x, v.hoogte + 2.7, v.pos.y)
