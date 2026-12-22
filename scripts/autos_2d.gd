class_name Autos2D
extends Node2D
## Alle auto's in de buurt van bovenaf. Elke auto wordt één keer getekend en daarna alleen verplaatst.

const PX := Wereld2D.PX

var spel: Spel
var _bezig: Auto            ## werd net nog steeds opnieuw getekend
var _nodes := {}            ## Auto -> Node2D


func start(s: Spel) -> void:
	spel = s
	spel.bezit.overgespoten.connect(func(a):
		if _nodes.has(a):
			_nodes[a].queue_redraw())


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
		var bezig := (a.vliegt or a.vaart or a.open) and a == spel.auto and not spel.te_voet
		if a.zwaailicht or bezig or a == _bezig:      # ook nog één keer als je net uitstapt
			n.queue_redraw()
			if bezig:
				_bezig = a
			elif a == _bezig:
				_bezig = null
		if a != spel.auto:          # die van de speler zet Wereld2D neer
			n.position = a.pos * PX
			n.rotation = a.hoek
			n.scale = Vector2.ONE
			if a.vliegt and a.zwaailicht:          # de politieheli hangt boven de bomen
				n.z_index = 1
				n.scale = Vector2.ONE * 1.35


## Vleugels, romp en staart als rechthoeken (m): ook voor de schaduw.
static func vorm(a: Auto) -> Array[Rect2]:
	match a.soort:
		Auto.Soort.VLIEGTUIG:
			return [Rect2(-4.25, -0.35, 2.6, 0.7), Rect2(-4.25, -1.8, 1.0, 3.6), Rect2(-1.9, -0.66, 5.8, 1.32), Rect2(-0.75, -5.5, 1.7, 11.0)]
		Auto.Soort.HELI:
			return [Rect2(-4.8, -0.15, 3.6, 0.3), Rect2(-4.2, -0.8, 0.5, 1.6), Rect2(-1.6, -0.95, 4.2, 1.9)]
	return [Rect2(-a.lengte * 0.5, -a.breedte * 0.5, a.lengte, a.breedte)]


func _teken_boot(n: Node2D, a: Auto) -> void:
	var schuim := clampf(absf(a.snelheid) / 24.0, 0.0, 1.0)
	if schuim > 0.1:                                       # een V van schuim achter de boot
		for kant: float in [-1.0, 1.0]:
			n.draw_colored_polygon(PackedVector2Array([Vector2(-20, 6 * kant), Vector2(-33, 11 * kant),
					Vector2(-40 - 90 * schuim, (14 + 22 * schuim) * kant), Vector2(-40 - 60 * schuim, 8 * kant)]), Color(1, 1, 1, 0.45 * schuim))
	var romp := PackedVector2Array([Vector2(-32, -11), Vector2(10, -11.5), Vector2(24, -7), Vector2(34, 0), Vector2(24, 7), Vector2(10, 11.5), Vector2(-32, 11)])
	n.draw_colored_polygon(romp, a.kleur)
	n.draw_rect(Rect2(-29, -8, 32, 16), Color(0.93, 0.93, 0.91))
	n.draw_rect(Rect2(3, -9, 5, 18), Color(0.55, 0.75, 0.9))
	for y: float in [-7.0, 1.0]:
		n.draw_rect(Rect2(-11, y, 7, 6), a.kleur.darkened(0.2))
	n.draw_rect(Rect2(-36, -3, 6, 6), ZWART)
	romp.append(romp[0])
	n.draw_polyline(romp, a.kleur.darkened(0.4), 1.5)


func _teken_tweewieler(n: Node2D, a: Auto) -> void:
	var stuur := 1.0 if a.soort == Auto.Soort.SCOOTER else 0.7
	n.draw_line(Vector2(-9, 0), Vector2(9, 0), ZWART, 2.0 * stuur)
	n.draw_line(Vector2(-6, 0), Vector2(5, 0), a.kleur, 4.5 if a.soort == Auto.Soort.SCOOTER else 1.6)
	n.draw_line(Vector2(-5, 0), Vector2(-1.5, 0), ZWART, 3.0)                       # zadel
	n.draw_line(Vector2(4, -3.2), Vector2(4, 3.2), Color(0.3, 0.3, 0.33), 1.3)      # stuur
	if a == spel.auto and not spel.te_voet:
		Voetgangers2D.teken(n, spel.speler, Vector2(-2, 0), 0.0)


func _teken_sneeuwscooter(n: Node2D, a: Auto) -> void:
	for y: float in [-4.6, 4.6]:
		n.draw_line(Vector2(3, y), Vector2(15, y), a.kleur.darkened(0.3), 1.8)            # ski's
	n.draw_rect(Rect2(-13, -2.8, 16, 5.6), ZWART)                                             # rupsband
	n.draw_rect(Rect2(-11, -2, 11, 4), a.kleur.darkened(0.25))
	n.draw_colored_polygon(PackedVector2Array([Vector2(1, -4), Vector2(9, -3.4), Vector2(12, 0), Vector2(9, 3.4), Vector2(1, 4)]), a.kleur)
	n.draw_line(Vector2(3, -3), Vector2(3, 3), Color(0.55, 0.75, 0.9), 1.6)
	n.draw_line(Vector2(1.5, -4), Vector2(1.5, 4), Color(0.3, 0.3, 0.33), 1.2)
	if a == spel.auto and not spel.te_voet:
		Voetgangers2D.teken(n, spel.speler, Vector2(-4, 0), 0.0)


func _teken_buggy(n: Node2D, a: Auto) -> void:
	for x: float in [-11.0, 11.5]:
		n.draw_line(Vector2(x, -8), Vector2(x, 8), Color(0.35, 0.36, 0.4), 1.4)
		for y: float in [-10.0, 7.0]:
			n.draw_rect(Rect2(x - 4.6, y, 9.2, 3.0), ZWART)
	n.draw_rect(Rect2(-14.5, -6, 28, 12), Color(0.16, 0.16, 0.18))
	n.draw_colored_polygon(PackedVector2Array([Vector2(5, -5.4), Vector2(12, -4.4), Vector2(16, -2.5), Vector2(16, 2.5), Vector2(12, 4.4), Vector2(5, 5.4)]), a.kleur)
	n.draw_rect(Rect2(-15, -4, 7, 8), Color(0.4, 0.41, 0.45))
	if a == spel.auto and not spel.te_voet:
		Voetgangers2D.teken(n, spel.speler, Vector2(-3, 0), 0.0)
	n.draw_rect(Rect2(-7, -6.8, 9.5, 13.6), a.kleur, false, 1.2)                              # rolkooi
	for y: float in [-3.8, 3.8]:
		n.draw_circle(Vector2(15, y), 1.2, Color(1, 0.95, 0.6))


func _teken_vlieger(n: Node2D, a: Auto) -> void:
	var draait := a.zwaailicht or (a == spel.auto and not spel.te_voet)
	var t := Time.get_ticks_msec() * 0.023
	var wit := Color(0.93, 0.93, 0.91)
	var ruit := Color(0.55, 0.75, 0.9)
	var delen := vorm(a)
	for i in delen.size():
		var r := Rect2(delen[i].position * PX, delen[i].size * PX)
		n.draw_rect(r, wit if i == 1 else a.kleur)
		n.draw_rect(r, a.kleur.darkened(0.4), false, 1.5)
	if a.soort == Auto.Soort.HELI:
		n.draw_rect(Rect2(8, -7, 15, 14), ruit)
		if draait:
			n.draw_circle(Vector2(1, 0), 46.0, Color(0.1, 0.1, 0.1, 0.13))
		for k in 2:
			var arm := Vector2.from_angle((t if draait else 0.0) + k * PI * 0.5) * 46.0
			n.draw_line(Vector2(1, 0) - arm, Vector2(1, 0) + arm, ZWART, 2.5)
	else:
		for y: float in [-55.0, 48.0]:
			n.draw_rect(Rect2(-7.5, y, 17, 7), wit)
		n.draw_rect(Rect2(10, -5, 7, 10), ruit)
		var half := absf(sin(t)) * 10.0 if draait else 10.0
		n.draw_line(Vector2(41, -half), Vector2(41, half), ZWART, 2.0)


## Met de neus naar rechts (+x).
func _teken(n: Node2D, a: Auto) -> void:
	if a.vliegt:
		_teken_vlieger(n, a)
		return
	if a.soort == Auto.Soort.SNEEUWSCOOTER:
		_teken_sneeuwscooter(n, a)
		return
	if a.soort == Auto.Soort.BUGGY:
		_teken_buggy(n, a)
		return
	if a.tweewieler:
		_teken_tweewieler(n, a)
		return
	if a.vaart:
		_teken_boot(n, a)
		return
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
