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
	var h := spel.speler.hoogte if spel.te_voet else spel.auto.hoogte
	var in_garage := Garage.op_vloer(spel.speler_pos())
	for a: Auto in spel.zichtbaar:
		var n := node(a)
		n.visible = not (in_garage and absf(a.hoogte - h) > 1.6 and Garage.op_vloer(a.pos))      # die staat op een andere verdieping
		n.modulate = Color(0.2, 0.19, 0.18) if a.wrak else Color.WHITE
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
			elif not a.vliegt:
				n.z_index = 0
	for b in spel.magneet.beweegt:             # aan de magneet: over de daken heen, en hoger = groter
		if b.auto and _nodes.has(b.auto):
			var hoog := clampf(b.laag.bodem - spel.terrein.hoogte(b.laag.pos), 0.0, 40.0)
			_nodes[b.auto].z_index = 1 if hoog > 1.0 else 0
			_nodes[b.auto].scale = Vector2.ONE * (1.0 + hoog * 0.01)


## Vleugels, romp en staart als rechthoeken (m): ook voor de schaduw.
static func vorm(a: Auto) -> Array[Rect2]:
	match a.soort:
		Auto.Soort.VLIEGTUIG:
			return [Rect2(-4.25, -0.35, 2.6, 0.7), Rect2(-4.25, -1.8, 1.0, 3.6), Rect2(-1.9, -0.66, 5.8, 1.32), Rect2(-0.75, -5.5, 1.7, 11.0)]
		Auto.Soort.PASSAGIER:
			return [Rect2(-13, -1.6, 25.5, 3.2), Rect2(-13.2, -4.6, 2.2, 9.2), Rect2(-2.4, -5.0, 4.0, 10.0), Rect2(-3.8, -9.0, 3.0, 18.0), Rect2(-4.8, -12.5, 2.0, 25.0)]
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


func _teken_raceauto(n: Node2D, a: Auto) -> void:
	var wit := Color(0.94, 0.94, 0.92)
	for x: float in [-14.0, 14.0]:
		n.draw_line(Vector2(x, -7), Vector2(x, 7), ZWART, 1.2)
		for y: float in [-10.0, 6.4]:
			n.draw_rect(Rect2(x - 3.7, y, 7.4, 3.6), ZWART)
	n.draw_rect(Rect2(18.5, -9.6, 4.5, 19.2), wit)
	n.draw_rect(Rect2(-14, -6.5, 17, 13), wit)
	n.draw_colored_polygon(PackedVector2Array([Vector2(-19, -4), Vector2(5, -4.2), Vector2(21, -2), Vector2(21, 2), Vector2(5, 4.2), Vector2(-19, 4)]), a.kleur)
	n.draw_rect(Rect2(-23, -8.2, 5.5, 16.4), a.kleur)
	n.draw_rect(Rect2(-5, -2.2, 8, 4.4), Color(0.08, 0.1, 0.14))


## De Hobbelslak van bovenaf: de locomotief met een slakkenkop, of een open wagon (zonder dak, dan zie je de mensen).
func _teken_treintje(n: Node2D, a: Auto) -> void:
	var goud := Color(0.98, 0.78, 0.25)
	if a.soort == Auto.Soort.WAGON:
		n.draw_line(Vector2(18, 0), Vector2(25, 0), Color(0.35, 0.36, 0.4), 1.6)
		n.draw_rect(Rect2(-20, -9.5, 40, 19), a.kleur)
		n.draw_rect(Rect2(-18, -7.5, 36, 15), Color(0.5, 0.34, 0.2))
		for x: float in [-18.0, -6.5, 5.0]:
			n.draw_rect(Rect2(x, -7.5, 2.0, 15), a.kleur.darkened(0.25))
		n.draw_rect(Rect2(-20, -9.5, 40, 19), goud, false, 1.2)
		return
	n.draw_rect(Rect2(-21, -8.4, 41, 16.8), a.kleur.darkened(0.45))
	n.draw_rect(Rect2(-5, -6.2, 23, 12.4), a.kleur)
	for x: float in [-2.0, 7.0, 15.0]:
		n.draw_rect(Rect2(x, -6.5, 1.4, 13), goud)
	n.draw_circle(Vector2(18.5, 0), 5.2, Color(0.55, 0.8, 0.35))
	for y: float in [-3.0, 3.0]:
		n.draw_circle(Vector2(20, y), 1.7, Color.WHITE)
		n.draw_circle(Vector2(20.8, y), 0.8, ZWART)
	n.draw_circle(Vector2(10.5, 0), 2.3, goud)
	n.draw_circle(Vector2(10.5, 0), 1.5, ZWART)
	n.draw_rect(Rect2(-22.5, -10, 19, 20), Color(0.82, 0.14, 0.12))
	for r: Array in [[6.5, goud], [4.6, Color(0.75, 0.42, 0.15)], [2.7, goud]]:
		n.draw_circle(Vector2(-13, 0), r[0], r[1])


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


func _teken_passagier(n: Node2D, a: Auto) -> void:
	var wit := Color(0.93, 0.93, 0.91)
	var grijs := Color(0.72, 0.74, 0.78)
	for kant: float in [-1.0, 1.0]:
		n.draw_rect(Rect2(-5, kant * 44 - 8, 34, 16), a.kleur)                                         # motoren
		n.draw_colored_polygon(PackedVector2Array([Vector2(32, 13 * kant), Vector2(-29, 120 * kant), Vector2(-46, 120 * kant), Vector2(-26, 13 * kant)]), grijs)
		n.draw_colored_polygon(PackedVector2Array([Vector2(-29, 118 * kant), Vector2(-44, 126 * kant), Vector2(-53, 126 * kant), Vector2(-46, 118 * kant)]), a.kleur)
		n.draw_colored_polygon(PackedVector2Array([Vector2(-98, 4 * kant), Vector2(-122, 46 * kant), Vector2(-133, 46 * kant), Vector2(-124, 4 * kant)]), grijs)
	var romp := PackedVector2Array([Vector2(130, 0), Vector2(121, -9), Vector2(108, -15), Vector2(86, -17), Vector2(-65, -16), Vector2(-100, -8.5), Vector2(-130, -1.5),
			Vector2(-130, 1.5), Vector2(-100, 8.5), Vector2(-65, 16), Vector2(86, 17), Vector2(108, 15), Vector2(121, 9)])
	n.draw_colored_polygon(romp, wit)
	romp.append(romp[0])
	n.draw_polyline(romp, a.kleur.darkened(0.2), 2.0)
	n.draw_colored_polygon(PackedVector2Array([Vector2(118, -8), Vector2(110, -12), Vector2(110, 12), Vector2(118, 8)]), Color(0.3, 0.4, 0.5))
	n.draw_line(Vector2(-136, 0), Vector2(-86, 0), a.kleur, 3.5)                                      # staart
	n.draw_string(ThemeDB.fallback_font, Vector2(-40, 7), a.maatschappij(), HORIZONTAL_ALIGNMENT_CENTER, 120, 17, a.kleur)


## Met de neus naar rechts (+x).
func _teken(n: Node2D, a: Auto) -> void:
	if a.soort == Auto.Soort.PASSAGIER:
		_teken_passagier(n, a)
		return
	if a.vliegt:
		_teken_vlieger(n, a)
		return
	if a.soort == Auto.Soort.SNEEUWSCOOTER:
		_teken_sneeuwscooter(n, a)
		return
	if a.soort == Auto.Soort.BUGGY:
		_teken_buggy(n, a)
		return
	if a.soort == Auto.Soort.HOBBELSLAK or a.soort == Auto.Soort.WAGON:
		_teken_treintje(n, a)
		return
	if a.soort == Auto.Soort.RACEAUTO:
		_teken_raceauto(n, a)
		return
	if a.tweewieler:
		_teken_tweewieler(n, a)
		return
	if a.vaart:
		_teken_boot(n, a)
		return
	if a.model() != "":
		_teken_model(n, a)
		return
	var l := a.lengte * PX                                  # de stadsbus
	var b := a.breedte * PX
	var k := a.kleur
	var ruit := Color(0.4, 0.55, 0.68)
	n.draw_rect(Rect2(-l / 2, -b / 2, l, b), k)
	n.draw_rect(Rect2(-l / 2, -b / 2, l, b), k.darkened(0.4), false, 1.5)
	n.draw_rect(Rect2(-l * 0.485, -b * 0.42, l * 0.93, b * 0.84), Color(0.92, 0.92, 0.9))
	n.draw_rect(Rect2(l * 0.45, -b * 0.42, l * 0.035, b * 0.84), ruit)
	for x: float in [-0.33, 0.04]:                          # airco's
		n.draw_rect(Rect2(l * x, -b * 0.24, l * 0.17, b * 0.48), Color(0.66, 0.68, 0.72))
		n.draw_rect(Rect2(l * x, -b * 0.24, l * 0.17, b * 0.48), Color(0.5, 0.52, 0.56), false, 1.0)
	n.draw_string(ThemeDB.fallback_font, Vector2(-l * 0.1, 6), "1", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, k)
	for kant: float in [-1.0, 1.0]:
		n.draw_rect(Rect2(l / 2 - 1, kant * (b / 2 + 1) - 1.2, 2.5, 2.4), ZWART)            # spiegels
		n.draw_rect(Rect2(l / 2 - 2, kant * b * 0.35 - 2.5, 3, 5), Color(1, 0.95, 0.6))
		n.draw_rect(Rect2(-l / 2 - 1, kant * b * 0.4 - 2, 2, 4), Color(0.8, 0.05, 0.05))


## Het plaatje van bovenaf (gereedschap/maak_autos.gd): eerst de vaste kleuren, dan de lak in de kleur van de auto.
func _teken_model(n: Node2D, a: Auto) -> void:
	if not _platen.has(a.model()):
		_platen[a.model()] = load("res://assets/autos/%s.png" % a.model())
	var plaat: Texture2D = _platen[a.model()]
	var stuk := Vector2(plaat.get_width(), plaat.get_height() / 2)
	var maat := stuk * PX / PLAAT_PXM
	var plek := Rect2(-maat * 0.5, maat)
	n.draw_texture_rect_region(plaat, plek, Rect2(Vector2.ZERO, stuk))
	n.draw_texture_rect_region(plaat, plek, Rect2(Vector2(0, stuk.y), stuk), a.kleur)
	if not a.heeft_sirene():
		return
	var links := Time.get_ticks_msec() % 360 < 180
	for i in 2:                                              # zwaailampen
		var aan := a.zwaailicht and links == (i == 0)
		for lamp: Array in Auto.ZWAAILAMPEN[a.soort]:
			var m := Vector2(lamp[0].x, lamp[0].z * (i * 2 - 1)) * PX
			var groot := Vector2(lamp[1].x, lamp[1].z) * PX
			n.draw_rect(Rect2(m - groot * 0.5, groot), Color(0.35, 0.6, 1.0) if aan else Color(0.05, 0.1, 0.4))
			if aan:
				n.draw_circle(m, 22.0, Color(0.3, 0.55, 1.0, 0.25))


const PLAAT_PXM := 30.0                                      ## PXM in gereedschap/maak_autos.gd
static var _platen := {}
const ZWART := Color(0.08, 0.08, 0.08)
