class_name Autos2D
extends Node2D
## Alle auto's in de buurt van bovenaf. Elke auto wordt één keer getekend en daarna alleen verplaatst.

const PX := Wereld2D.PX

var spel: Spel
var _nodes := {}            ## Auto -> Node2D


func start(s: Spel) -> void:
	spel = s


func node(a: Auto) -> Node2D:
	if not _nodes.has(a):
		var n := Node2D.new()
		n.draw.connect(_teken.bind(n, a))
		n.position = a.pos * PX
		n.rotation = a.hoek
		add_child(n)
		_nodes[a] = n
	return _nodes[a]


func _process(_dt: float) -> void:
	if spel == null:
		return
	for a in _nodes.keys():
		if a != spel.auto and not spel.zichtbaar.has(a):
			_nodes[a].queue_free()
			_nodes.erase(a)
	for a: Auto in spel.zichtbaar:
		var n := node(a)
		if a.zwaailicht:
			n.queue_redraw()
		if a != spel.auto:          # die van de speler zet Wereld2D neer
			n.position = a.pos * PX
			n.rotation = a.hoek
			n.scale = Vector2.ONE


## Met de neus naar rechts (+x).
func _teken(n: Node2D, a: Auto) -> void:
	var l := a.lengte * PX
	var b := a.breedte * PX
	var k := a.kleur
	var ruit := Color(0.55, 0.75, 0.9)
	for x: float in [-l * 0.31, l * 0.31]:
		for y: float in [-b / 2 - 1, b / 2 - 5]:
			n.draw_rect(Rect2(x - 6, y, 12, 6), Color(0.08, 0.08, 0.08))
	n.draw_rect(Rect2(-l / 2, -b / 2, l, b), k)
	n.draw_rect(Rect2(-l / 2, -b / 2, l, b), k.darkened(0.4), false, 1.5)
	match a.soort:
		Auto.Soort.BESTEL:
			n.draw_rect(Rect2(-l * 0.48, -b * 0.45, l * 0.65, b * 0.9), k.lightened(0.15))
			n.draw_line(Vector2(-l * 0.48, 0), Vector2(l * 0.17, 0), k.darkened(0.15), 1.0)
			n.draw_rect(Rect2(l * 0.2, -b * 0.42, l * 0.12, b * 0.84), k.darkened(0.15))
			n.draw_rect(Rect2(l * 0.32, -b * 0.42, l * 0.09, b * 0.84), ruit)
		Auto.Soort.SPORT:
			n.draw_rect(Rect2(-l * 0.5, -b * 0.12, l, b * 0.24), Color(0.95, 0.95, 0.95) if k.v < 0.9 or k.s > 0.3 else ZWART)
			n.draw_rect(Rect2(-l * 0.2, -b * 0.36, l * 0.22, b * 0.72), k.darkened(0.15))
			n.draw_rect(Rect2(l * 0.02, -b * 0.38, l * 0.14, b * 0.76), ruit)
			n.draw_rect(Rect2(-l * 0.32, -b * 0.34, l * 0.11, b * 0.68), ruit.darkened(0.2))
			n.draw_rect(Rect2(-l * 0.5, -b * 0.46, l * 0.06, b * 0.92), ZWART)
		Auto.Soort.BUS:
			n.draw_rect(Rect2(-l * 0.49, -b * 0.46, l * 0.95, b * 0.92), Color(0.92, 0.92, 0.92))
			n.draw_rect(Rect2(l * 0.455, -b * 0.44, l * 0.035, b * 0.88), ruit)
			for x: float in [-0.3, 0.12]:                          # dakluiken
				n.draw_rect(Rect2(l * x, -b * 0.2, l * 0.1, b * 0.4), Color(0.7, 0.72, 0.75))
			n.draw_string(ThemeDB.fallback_font, Vector2(-l * 0.13, 6), "1", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, k)
		_:
			n.draw_rect(Rect2(-l * 0.22, -b * 0.4, l * 0.4, b * 0.8), k.darkened(0.15))
			n.draw_rect(Rect2(l * 0.18, -b * 0.38, l * 0.1, b * 0.76), ruit)
			n.draw_rect(Rect2(-l * 0.3, -b * 0.36, l * 0.08, b * 0.72), ruit.darkened(0.2))
			if a.soort == Auto.Soort.POLITIE:
				for y: float in [-b * 0.46, b * 0.38]:
					n.draw_rect(Rect2(-l * 0.48, y, l * 0.94, b * 0.08), Color(0.1, 0.25, 0.75))
				var links := a.zwaailicht and Time.get_ticks_msec() % 360 < 180
				var rechts := a.zwaailicht and not links
				n.draw_rect(Rect2(-l * 0.1, -b * 0.36, l * 0.07, b * 0.36), Color(0.35, 0.6, 1.0) if links else Color(0.05, 0.1, 0.4))
				n.draw_rect(Rect2(-l * 0.1, 0.0, l * 0.07, b * 0.36), Color(0.35, 0.6, 1.0) if rechts else Color(0.05, 0.1, 0.4))
				if a.zwaailicht:
					n.draw_circle(Vector2(-l * 0.07, -b * 0.2 if links else b * 0.2), 22.0, Color(0.3, 0.55, 1.0, 0.25))
			if a.soort == Auto.Soort.TAXI:
				n.draw_rect(Rect2(-l * 0.08, -b * 0.22, l * 0.1, b * 0.44), Color.WHITE)
				n.draw_rect(Rect2(-l * 0.08, -b * 0.22, l * 0.1, b * 0.44), ZWART, false, 1.0)
	for y: float in [-b / 2 + 2, b / 2 - 7]:
		n.draw_rect(Rect2(l / 2 - 3, y, 3, 5), Color(1, 0.95, 0.6))
		n.draw_rect(Rect2(-l / 2, y, 2, 5), Color(0.8, 0.05, 0.05))


const ZWART := Color(0.08, 0.08, 0.08)
