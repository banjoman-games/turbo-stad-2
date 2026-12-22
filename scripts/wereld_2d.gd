class_name Wereld2D
extends Node2D
## De 2D-weergave: alles van bovenaf. De grond komt uit Grond2D (chunks met een shader),
## de auto wordt in code getekend.

const PX := 10.0   ## pixels per meter

var spel: Spel
var _auto_node: Node2D
var _schaduw_node: Node2D
var _speler_node: Node2D
var _camera: Camera2D
var _grond: Grond2D
var _natuur: Natuur2D


func start(s: Spel) -> void:
	spel = s
	_grond = Grond2D.new()
	_grond.name = "Grond"
	add_child(_grond)
	_grond.start(spel.terrein, spel.gebouwen)

	# Het bord van City Platzak: de naam op het dak.
	var wc := spel.gebouwen.winkelcentrum
	if wc:
		var naam := Label.new()
		naam.name = "CityPlatzak"
		naam.text = "City Platzak"
		naam.add_theme_font_size_override("font_size", 64)
		naam.add_theme_color_override("font_color", Color(0.9, 0.2, 0.35))
		naam.add_theme_color_override("font_outline_color", Color.WHITE)
		naam.add_theme_constant_override("outline_size", 14)
		add_child(naam)
		naam.position = wc.pos * PX - naam.get_combined_minimum_size() * 0.5

	_schaduw_node = Node2D.new()
	_schaduw_node.name = "AutoSchaduw"
	_schaduw_node.draw.connect(func():
		var l := Auto.LENGTE * PX
		var b := Auto.BREEDTE * PX
		_schaduw_node.draw_rect(Rect2(-l / 2, -b / 2, l, b), Color(0, 0, 0, 0.28)))
	add_child(_schaduw_node)

	_auto_node = Node2D.new()
	_auto_node.name = "Auto"
	_auto_node.draw.connect(_teken_auto.bind(_auto_node))
	add_child(_auto_node)

	_speler_node = Node2D.new()
	_speler_node.name = "Speler"
	_speler_node.draw.connect(_teken_speler.bind(_speler_node))
	add_child(_speler_node)

	# Boomkruinen komen over de auto heen; hun schaduwen eronder.
	_natuur = Natuur2D.new()
	_natuur.name = "Natuur"
	add_child(_natuur)
	_natuur.start(spel.natuur)
	move_child(_natuur.schaduw_laag, _grond.get_index() + 1)

	_camera = Camera2D.new()
	_camera.zoom = Vector2(1.2, 1.2)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	add_child(_camera)


func zet_actief(aan: bool) -> void:
	visible = aan
	_camera.enabled = aan
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	if aan:
		_process(1.0)      # 1 seconde: de zoom staat meteen goed
		_camera.reset_smoothing()
		_grond.laad_alles()
		_natuur.laad_alles()


func _process(dt: float) -> void:
	if spel == null:
		return
	var a := spel.auto
	# Hoe hoger boven de grond, hoe groter de auto en hoe verder de schaduw weg schuift.
	var lucht := maxf(0.0, a.hoogte - spel.terrein.hoogte(a.pos))   # op een dak: groter, want dichterbij
	_auto_node.position = a.pos * PX
	_auto_node.rotation = a.hoek
	_auto_node.scale = Vector2.ONE * (1.0 + minf(lucht, 15.0) * 0.04)
	_schaduw_node.position = a.pos * PX + Vector2(3, 3) + Vector2(1, 1) * lucht * PX * 0.5
	_schaduw_node.rotation = a.hoek
	_speler_node.visible = spel.te_voet
	if spel.te_voet:
		_speler_node.position = spel.speler.pos * PX
		_speler_node.rotation = spel.speler.hoek
		_speler_node.queue_redraw()
	# De camera kijkt een stukje vooruit, zodat je ziet waar je heen rijdt. Te voet zoomt hij in.
	_camera.position = (spel.speler.pos if spel.te_voet else a.pos + a.vooruit() * a.snelheid * 0.5) * PX
	_camera.zoom = _camera.zoom.lerp(Vector2.ONE * (2.4 if spel.te_voet else 1.2), minf(1.0, dt * 4.0))
	_grond.focus = _camera.position / PX
	_grond.bereik = get_viewport_rect().size.length() * 0.5 / (PX * _camera.zoom.x)
	_natuur.focus = _grond.focus
	_natuur.bereik = _grond.bereik
	_natuur.zet_auto(spel.speler_pos())


## De auto van bovenaf, met de neus naar rechts (+x).
func _teken_auto(n: Node2D) -> void:
	var l := Auto.LENGTE * PX
	var b := Auto.BREEDTE * PX
	var kleur := spel.auto.kleur
	# wielen
	for x in [-l * 0.3, l * 0.3]:
		for y in [-b / 2 - 1, b / 2 - 5]:
			n.draw_rect(Rect2(x - 6, y, 12, 6), Color(0.08, 0.08, 0.08))
	# carrosserie
	n.draw_rect(Rect2(-l / 2, -b / 2, l, b), kleur)
	n.draw_rect(Rect2(-l / 2, -b / 2, l, b), kleur.darkened(0.4), false, 1.5)
	# dak en ramen
	n.draw_rect(Rect2(-l * 0.22, -b * 0.4, l * 0.4, b * 0.8), kleur.darkened(0.15))
	n.draw_rect(Rect2(l * 0.18, -b * 0.38, l * 0.1, b * 0.76), Color(0.55, 0.75, 0.9))    # voorruit
	n.draw_rect(Rect2(-l * 0.3, -b * 0.36, l * 0.08, b * 0.72), Color(0.45, 0.6, 0.75))   # achterruit
	# lampen
	n.draw_rect(Rect2(l / 2 - 3, -b / 2 + 2, 3, 5), Color(1, 0.95, 0.6))
	n.draw_rect(Rect2(l / 2 - 3, b / 2 - 7, 3, 5), Color(1, 0.95, 0.6))
	n.draw_rect(Rect2(-l / 2, -b / 2 + 2, 2, 5), Color(0.8, 0.05, 0.05))
	n.draw_rect(Rect2(-l / 2, b / 2 - 7, 2, 5), Color(0.8, 0.05, 0.05))


## Het poppetje van bovenaf, met de neus naar rechts (+x): schoenen, schouders, handen, hoofd.
func _teken_speler(n: Node2D) -> void:
	var s := spel.speler
	var zwaai := sin(s.stap * Poppetje3D.PAS) * minf(absf(s.snelheid) / 3.0, 1.0)
	n.draw_circle(Vector2(1.5, 1.5).rotated(-s.hoek), 4.5, Color(0, 0, 0, 0.25))
	for kant: float in [-1.0, 1.0]:
		n.draw_circle(Vector2(zwaai * kant * 4.0, kant * 1.4), 1.5, Color(0.12, 0.12, 0.14))
		n.draw_circle(Vector2(-zwaai * kant * 3.0 + 0.8, kant * 3.6), 1.1, s.huid)
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.55, 1.0))
	n.draw_circle(Vector2.ZERO, 3.8, s.shirt)
	n.draw_set_transform(Vector2.ZERO)
	n.draw_circle(Vector2(0.5, 0), 2.0, s.huid)
	n.draw_circle(Vector2(-0.2, 0), 1.9, s.haar)
