class_name Wereld2D
extends Node2D
## De 2D-weergave: alles van bovenaf, getekend in code.
## Het veld wordt één keer getekend; alleen de auto beweegt.

const PX := 10.0   ## pixels per meter

var spel: Spel
var _auto_node: Node2D
var _camera: Camera2D


func start(s: Spel) -> void:
	spel = s
	_auto_node = Node2D.new()
	_auto_node.name = "Auto"
	_auto_node.draw.connect(_teken_auto.bind(_auto_node))
	add_child(_auto_node)

	_camera = Camera2D.new()
	_camera.zoom = Vector2(1.2, 1.2)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	add_child(_camera)
	queue_redraw()


func zet_actief(aan: bool) -> void:
	visible = aan
	_camera.enabled = aan
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	if aan:
		_process(0.0)
		_camera.reset_smoothing()


func _process(_dt: float) -> void:
	if spel == null:
		return
	_auto_node.position = spel.auto.pos * PX
	_auto_node.rotation = spel.auto.hoek
	# De camera kijkt een stukje vooruit, zodat je ziet waar je heen rijdt.
	_camera.position = (spel.auto.pos + spel.auto.vooruit() * spel.auto.snelheid * 0.5) * PX


func _draw() -> void:
	var veld := Testveld.VELD
	draw_rect(_px(veld.grow(200)), Testveld.KLEUR_GRAS.darkened(0.25))
	draw_rect(_px(veld), Testveld.KLEUR_GRAS)
	for r in Testveld.ASFALT:
		draw_rect(_px(r.grow(0.6)), Color(0.6, 0.6, 0.6))     # stoeprand
	for r in Testveld.ASFALT:
		draw_rect(_px(r), Testveld.KLEUR_ASFALT)
	for s in Testveld.streepjes():
		draw_line(s[0] * PX, s[1] * PX, Testveld.KLEUR_LIJN, 0.3 * PX)
	for p in Testveld.pionnen():
		draw_circle(p * PX, 0.45 * PX, Testveld.KLEUR_PION)
		draw_circle(p * PX, 0.18 * PX, Color.WHITE)
	draw_rect(_px(veld), Testveld.KLEUR_HEK, false, 0.4 * PX)


func _px(r: Rect2) -> Rect2:
	return Rect2(r.position * PX, r.size * PX)


## De auto van bovenaf, met de neus naar rechts (+x).
func _teken_auto(n: Node2D) -> void:
	var l := Auto.LENGTE * PX
	var b := Auto.BREEDTE * PX
	var kleur := spel.auto.kleur
	# schaduw
	n.draw_rect(Rect2(-l / 2 + 3, -b / 2 + 3, l, b), Color(0, 0, 0, 0.25))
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
