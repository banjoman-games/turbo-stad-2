class_name Binnen2D
extends Node2D
## De kamer van Binnen van bovenaf. De hele kamer past in beeld, dus de camera staat stil.

const PX := Wereld2D.PX

var spel: Spel
var _camera := Camera2D.new()
var _mensen := Node2D.new()         ## elke frame opnieuw; de kamer zelf alleen als er iets verandert
var _tekenaar := Autos2D.new()
var _autos: Array[Node2D] = []


func start(s: Spel) -> void:
	spel = s
	_tekenaar.spel = s
	add_child(_camera)
	_mensen.z_index = 1
	_mensen.draw.connect(_teken_mensen)
	add_child(_mensen)
	spel.binnen.veranderd.connect(_bouw)
	zet_actief(false)


func _exit_tree() -> void:
	_tekenaar.free()


func zet_actief(aan: bool) -> void:
	visible = aan
	_camera.enabled = aan
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	_bouw()
	if aan:
		_camera.make_current()
		_process(0.0)


func _bouw() -> void:
	for n in _autos:
		n.queue_free()
	_autos.clear()
	if not visible or spel.binnen.kamer == null:
		return
	modulate = Color(0.6, 0.64, 0.88) if spel.binnen.kamer.donker else Color.WHITE
	for a in spel.binnen.kamer.autos:
		var n := Node2D.new()
		n.draw.connect(_tekenaar._teken.bind(n, a))
		n.position = a.pos * PX
		n.rotation = a.hoek
		add_child(n)
		_autos.append(n)
	queue_redraw()


func _process(_dt: float) -> void:
	if spel.binnen.kamer == null:
		return
	var ruim := get_viewport_rect().size / ((spel.binnen.kamer.maat + Vector2(2, 5)) * PX)
	_camera.zoom = Vector2.ONE * minf(minf(ruim.x, ruim.y), 6.5)
	_camera.position = Vector2.ZERO
	if spel.binnen.kamer.maat.y > 30.0:            # een lange gang: de camera loopt mee
		_camera.zoom = Vector2.ONE * 3.2
		_camera.position.y = spel.binnen.loper.pos.y * PX
	_mensen.queue_redraw()


func _draw() -> void:
	if spel == null or spel.binnen.kamer == null:
		return
	var k := spel.binnen.kamer
	var h := k.maat * 0.5 * PX
	draw_rect(Rect2(-3000, -3000, 6000, 6000), Color(0.05, 0.06, 0.09))
	draw_rect(Rect2(-h - Vector2(3, 3), h * 2.0 + Vector2(6, 6)), k.muur.darkened(0.25))
	for i in ceili(k.maat.x):
		for j in ceili(k.maat.y):
			var a := Vector2(i, j) * PX - h
			draw_rect(Rect2(a, (a + Vector2(PX, PX)).min(h) - a), k.vloer.darkened(0.07 * ((i + j) % 2)))
	for f: Array in k.fotos:                       # ingelijste foto's aan de muur
		draw_rect(Rect2(f[1] * PX - Vector2(4.6, 2.5), Vector2(9.2, 2.5)), Achtbaan.GEEL)
		draw_rect(Rect2(f[1] * PX - Vector2(4.0, 2.0), Vector2(8.0, 1.5)), Color(0.45, 0.72, 0.95))
	if k.uitgang:
		draw_rect(Rect2(-8, h.y, 16, 3), Color(0.42, 0.26, 0.16))
		draw_rect(Rect2(-8, h.y - 9, 16, 8), Color(0.5, 0.22, 0.14))
	var op_hoogte := k.dingen.duplicate()
	op_hoogte.sort_custom(func(a, b): return a.top < b.top)
	for d: Binnen.Ding in op_hoogte:
		var half := d.maat * 0.5 * PX
		var schaduw := Vector2(1.2, 1.2) * minf(d.top - d.bodem, 1.5)
		for laag in 3:                                 # schaduw, rand, bovenkant
			if laag == 0 and d.top < 0.1:
				continue
			var kleur: Color = [Color(0, 0, 0, 0.2), d.kleur.darkened(0.3), d.kleur][laag]
			draw_set_transform(d.pos * PX + (schaduw if laag == 0 else Vector2.ZERO), d.hoek)
			var in_px := minf(0.5, half[half.min_axis_index()] * 0.4) if laag == 2 else 0.0
			if d.rond:
				draw_circle(Vector2.ZERO, half.x - in_px, kleur)
			else:
				draw_rect(Rect2(-half + Vector2.ONE * in_px, (half - Vector2.ONE * in_px) * 2.0), kleur)
	draw_set_transform(Vector2.ZERO)


func _teken_mensen() -> void:
	if spel == null or spel.binnen.kamer == null:
		return
	var k := spel.binnen.kamer
	for m in k.mensen:
		Voetgangers2D.teken(_mensen, m.pop, m.pop.pos * PX, m.pop.hoek, m.ligt)
	for d in k.dieren:
		Dieren2D._teken_dier(_mensen, d, d.pos * PX)
	for p in k.poorten:
		_mensen.draw_set_transform(p.pos * PX, p.naar.angle())
		var half := Binnen.POORT_BREED * 0.5 * PX
		_mensen.draw_rect(Rect2(-1, -half, 2, half * (1.0 - p.open)), Shitea.GEEL)
		_mensen.draw_rect(Rect2(-1, half * p.open, 2, half * (1.0 - p.open)), Shitea.GEEL)
	_mensen.draw_set_transform(Vector2.ZERO)
	if k.bol.z > 0.0:                              # de rots
		var m := Vector2(k.bol.x, k.bol.y) * PX
		_mensen.draw_circle(m + Vector2(3, 3), k.bol.z * PX, Color(0, 0, 0, 0.3))
		_mensen.draw_circle(m, k.bol.z * PX, Color(0.42, 0.35, 0.27))
		for i in 7:
			var y := fposmod(k.bol.y / k.bol.z + i * 0.9, TAU)
			if y < PI:
				_mensen.draw_circle(m + Vector2(sin(i * 2.4) * 0.6, -cos(y) * 0.8) * k.bol.z * PX, 2.4, Color(0.3, 0.25, 0.19))
	var hand := spel.meubels.hand()
	if not hand.is_empty():
		var q: Vector3 = hand[1]
		for d: Binnen.Ding in hand[0]:
			_mensen.draw_set_transform((Vector2(q.x, q.y) + d.pos.rotated(q.z)) * PX, d.hoek + q.z)
			if d.rond:
				_mensen.draw_circle(Vector2.ZERO, d.maat.x * 0.5 * PX, d.kleur)
			else:
				_mensen.draw_rect(Rect2(-d.maat * 0.5 * PX, d.maat * PX), d.kleur)
		_mensen.draw_set_transform(Vector2.ZERO)
	var s := spel.binnen.loper
	Voetgangers2D.teken(_mensen, s, s.pos * PX, s.hoek)
	for p in k.punten:
		if p.actie.begins_with("meubel"):
			continue
		_mensen.draw_arc(p.pos * PX, 4.0, 0.0, TAU, 20, Color(1.0, 0.85, 0.2, 0.8 if p.actie in ["winkel", "zuster"] else 0.35), 0.6)
	var h := k.maat * 0.5 * PX
	_tekst(k.naam, Vector2(0, -h.y - 6), 34, Color(1.0, 0.85, 0.2))
	if k.uitgang:
		_tekst(k.uit_bord, Vector2(0, h.y - 5), 20, Color.WHITE)
	for b in k.borden:
		if b.tekst != k.naam:
			_tekst(b.tekst, b.pos * PX + Vector2.from_angle(b.hoek) * 7.0, 18, b.kleur)
	for m in k.mensen:
		if m.roep != "":
			_tekst(m.roep, m.pop.pos * PX - Vector2(0, 7), 20, Color.WHITE)
	for d in k.dieren:
		if d.roep != "":
			_tekst(d.roep, d.pos * PX - Vector2(0, 7), 20, Color(1.0, 0.35, 0.45) if d.roep == "♥" else Color.WHITE)


## Tekst in schermpixels, gecentreerd op p, zodat hij scherp blijft als de camera inzoomt.
func _tekst(tekst: String, p: Vector2, grootte: int, kleur: Color) -> void:
	var font := ThemeDB.fallback_font
	var regels := tekst.split("\n")
	for i in regels.size():
		var breed := font.get_string_size(regels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, grootte).x
		var plek := Vector2(-breed * 0.5, grootte * (0.35 + (i - (regels.size() - 1) * 0.5) * 1.2))
		_mensen.draw_set_transform(p, 0.0, Vector2.ONE / _camera.zoom)
		_mensen.draw_string_outline(font, plek, regels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, grootte, 7, Color(0.06, 0.06, 0.1))
		_mensen.draw_string(font, plek, regels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, grootte, kleur)
	_mensen.draw_set_transform(Vector2.ZERO)
