class_name Circuit2D
extends Node2D
## Circuit Bochtvoort van bovenaf. De baan wordt één keer getekend, alleen de startlampen en namen elk beeldje.

const PX := Wereld2D.PX

var spel: Spel
var _boven := Node2D.new()


func _ready() -> void:
	position = Circuit.MIDDEN * PX
	rotation = Circuit.HOEK
	_boven.z_index = 1
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(_dt: float) -> void:
	_boven.visible = spel.speler_pos().distance_to(Circuit.MIDDEN) < 200.0
	if _boven.visible:
		_boven.queue_redraw()


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _tekst(op: Node2D, p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	var q := p * PX - Vector2(f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, -groot * 0.35)
	op.draw_string_outline(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color.BLACK)
	op.draw_string(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)


func _draw() -> void:
	_vlak(self, Circuit.PAD, Circuit.ASFALT)
	# Per laag alles in één keer: dat is veel sneller dan duizend losse vlakken.
	for laag in 4:
		var punten := PackedVector2Array()
		var kleuren := PackedColorArray()
		var indices := PackedInt32Array()
		for v: Array in Circuit3D.vlakken():
			if v[2] != laag:
				continue
			var i := punten.size()
			for p: Vector2 in v[0]:
				punten.append(p * PX)
				kleuren.append(v[1])
			indices.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, punten, kleuren)
	for r: Array in Circuit.vangrails():
		draw_line(r[0] * PX, r[1] * PX, Color(0.75, 0.77, 0.8), 3.0)
	_vlak(self, Rect2(-50, -40.7, 90, 0.6), Circuit.WIT)
	for b: Array in Circuit.banden:
		draw_set_transform(b[0] * PX, b[1])
		draw_rect(Rect2(-15, -5, 30, 10), Color(0.12, 0.12, 0.13))
		draw_rect(Rect2(-15, -1.5, 30, 3), Circuit.ROOD)
	draw_set_transform(Vector2.ZERO)
	var t := Circuit.TRIBUNE
	for i in 5:
		_vlak(self, Rect2(t.position + Vector2(0, i * 1.6), Vector2(t.size.x, 1.6)), Color(0.6, 0.62, 0.66).darkened(0.08 * (i % 2)))
		for k in 44:
			var gok := (k * 7 + i * 13) % 11
			if gok != 3 and gok != 8:
				draw_circle((t.position + Vector2(1.5 + k * 1.62, i * 1.6 + 1.0)) * PX, 4.2, Color.from_hsv(fmod(k * 0.381 + i * 0.17, 1.0), 0.65, 0.85))
	_vlak(self, Circuit.GEBOUW.grow_side(SIDE_BOTTOM, 1.0), Color(0.72, 0.14, 0.16))
	_vlak(self, Circuit.GEBOUW.grow(-1.2), Color(0.6, 0.12, 0.14))
	for i in 6:
		_tekst(self, Circuit.box(i) + Vector2(0, -7.4), "JIJ" if i == 0 else Races.NAMEN[i].to_upper(), 14, Color.WHITE)
	for i in 3:
		var p: Array = Circuit.PODIUM[i]
		_vlak(self, Rect2(p[0] - Vector2(1.35, 1.1), Vector2(2.7, 2.2)), [Color(1.0, 0.78, 0.2), Color(0.78, 0.8, 0.85), Color(0.78, 0.5, 0.28)][i])


func _teken_boven() -> void:
	_vlak(_boven, Rect2(Circuit.START_X - 0.5, -40.6, 1.0, 17.2), Color(0.75, 0.12, 0.14))
	var r := spel.races
	for i in 5:
		var kleur := Color(0.2, 1.0, 0.3) if r.lampen < 0 else Color(1.0, 0.1, 0.08) if i < r.lampen else Color(0.2, 0.06, 0.06)
		_boven.draw_circle(Vector2(Circuit.START_X, Circuit.RECHT_Y - 2.4 + i * 1.2) * PX, 4.5, kleur)
	if r.fase == Races.Fase.NIETS:
		return
	for c in r.rijders:
		if c.nr > 0:
			_boven.draw_set_transform(Circuit.eigen(c.auto.pos) * PX, -Circuit.HOEK)
			_tekst(_boven, Vector2(0, -2.6), Races.NAMEN[c.nr], 13, Circuit.KLEUREN[c.nr].lightened(0.35))
	_boven.draw_set_transform(Vector2.ZERO)
	if r.fase == Races.Fase.HULDE and r.uitslag in [1, 2, 3]:
		for i in 60:
			var p := Vector2(84, -55) + Vector2(sin(i * 12.9) * 8.0, fmod(i * 1.37 + r.tijd * 2.0, 9.0) - 4.5)
			_boven.draw_rect(Rect2(p * PX, Vector2(3, 2)), Color.from_hsv(fmod(i * 0.21, 1.0), 0.75, 1.0))
