class_name Zeepkist2D
extends Node2D
## De zeepkistenrace van bovenaf: het schuurtje, het lint langs de bergweg, de kisten en alles wat er op de weg ligt.

const PX := Wereld2D.PX
const HOUT := Color(0.6, 0.42, 0.24)

var spel: Spel
var _baan := Node2D.new()
var _beweegt := Node2D.new()


func _ready() -> void:
	_baan.visible = false
	_baan.draw.connect(_teken_baan)
	_beweegt.draw.connect(_teken)
	add_child(_baan)
	add_child(_beweegt)


func _process(_dt: float) -> void:
	var b := spel.zeepkist
	visible = b.in_kist() or spel.speler_pos().distance_to(Zeepkist.MIDDEN) < 140.0
	if not visible:
		return
	if _baan.visible != b.in_kist():
		_baan.visible = b.in_kist()
		_baan.queue_redraw()
	_beweegt.queue_redraw()


func _draw() -> void:
	draw_set_transform(Zeepkist.MIDDEN * PX, Zeepkist.HOEK)
	var r := Zeepkist.SCHUUR
	draw_rect(Rect2((r.position + Vector2(0.5, 0.5)) * PX, r.size * PX), Color(0, 0, 0, 0.25))
	draw_rect(Rect2((r.position - Vector2(0.3, 0.3)) * PX, (r.size + Vector2(0.6, 0.6)) * PX), Color(0.35, 0.37, 0.42))
	draw_rect(Rect2((r.position - Vector2(0.3, 0.3)) * PX, Vector2(r.size.x + 0.6, r.size.y * 0.5 + 0.3) * PX), Color(0.43, 0.45, 0.5))
	draw_rect(Rect2((Zeepkist.PODIUM - Vector2(1.7, 1.2)) * PX, Vector2(3.4, 2.4) * PX), HOUT)
	for i in 12:
		draw_rect(Rect2((Zeepkist.PODIUM + Vector2(-1.7 + i * 0.284, 1.0)) * PX, Vector2(0.284, 0.2) * PX), Color.WHITE if i % 2 == 0 else Color(0.1, 0.1, 0.12))
	draw_set_transform((Zeepkist.plek(r.get_center())) * PX, Zeepkist.HOEK + PI * 0.5)
	var f := ThemeDB.fallback_font
	draw_string_outline(f, Vector2(-17, 4), "MOER", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0.25, 0.05, 0.05))
	draw_string(f, Vector2(-17, 4), "MOER", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


func _teken_baan() -> void:
	if not spel.zeepkist.in_kist():
		return
	for k: float in [-1.0, 1.0]:
		var rand := PackedVector2Array()
		for i in range(4, int(Zeepkist.lengte()), 2):
			rand.append(Zeepkist.op(i, k * Zeepkist.HALF) * PX)
		_baan.draw_polyline(rand, Color.WHITE, 3.0)
		for i in range(0, rand.size() - 1, 2):
			_baan.draw_line(rand[i], rand[i + 1], Color(0.9, 0.15, 0.15), 3.0)
	for m: float in [Zeepkist.START + 2.0, Zeepkist.FINISH]:
		for i in 8:
			for j in 2:
				_baan.draw_set_transform(Zeepkist.op(m + j * 0.7, i * 0.9 - 3.15) * PX, Zeepkist.richting_op(m))
				_baan.draw_rect(Rect2(-3.5, -4.5, 7, 9), Color.WHITE if (i + j) % 2 == 0 else Color(0.1, 0.1, 0.12))
	for q in Zeepkist.MODDER:
		_baan.draw_set_transform(Zeepkist.op(q.x, q.y) * PX, Zeepkist.richting_op(q.x), Vector2(1.9, 1.0))
		_baan.draw_circle(Vector2.ZERO, 15.0, Color(0.32, 0.2, 0.1))
	for q in Zeepkist.SCHANSEN:
		_baan.draw_set_transform(Zeepkist.op(q.x, q.y) * PX, Zeepkist.richting_op(q.x))
		for j in 6:
			_baan.draw_rect(Rect2(-30 + j * 5, -13, 5, 26), HOUT.lightened(0.07 * j))
		_baan.draw_polyline(PackedVector2Array([Vector2(-22, -7), Vector2(-10, 0), Vector2(-22, 7)]), Color(1, 0.9, 0.3), 2.5)
	_baan.draw_set_transform(Vector2.ZERO)


## Neus naar rechts.
static func teken_kist(op: Node2D, k: int, w: int) -> void:
	var wl := Vector2([6.0, 3.5, 8.5][w], [1.6, 2.6, 4.2][w])
	for x: float in [-7.5, 7.5]:
		for y: float in [-6.6, 6.6]:
			op.draw_rect(Rect2(Vector2(x, y) - wl * 0.5, wl), [Color(0.16, 0.16, 0.18), Color(0.95, 0.35, 0.6), Color(0.1, 0.1, 0.12)][w])
	match k:
		0:
			op.draw_rect(Rect2(-11, -5.6, 22, 11.2), Color(0.97, 0.98, 1.0))
			op.draw_rect(Rect2(-9, -4, 18, 8), Color(0.72, 0.84, 0.92))
			op.draw_rect(Rect2(8, -0.6, 3, 1.2), Color(0.55, 0.57, 0.6))
			op.draw_circle(Vector2(-10.5, 0), 1.6, Color(1, 0.85, 0.1))
		1:
			op.draw_rect(Rect2(-12, -6, 24, 12), HOUT.darkened(0.2))
			op.draw_rect(Rect2(-11, -5.5, 22, 11), Color(0.95, 0.94, 0.9))
			op.draw_rect(Rect2(-4, -5.6, 15, 11.2), Color(0.3, 0.45, 0.85))
			for i in 3:
				op.draw_rect(Rect2(-2 + i * 4.5, -5.6, 1.5, 11.2), Color(0.95, 0.85, 0.3))
		2:
			op.draw_rect(Rect2(-8, -4.6, 17, 9.2), Color(0.5, 0.53, 0.58))
			for i in 5:
				op.draw_line(Vector2(-8 + i * 4, -4.6), Vector2(-8 + i * 4, 4.6), Color(0.85, 0.87, 0.9), 0.8)
			op.draw_rect(Rect2(-8, -4.6, 17, 9.2), Color(0.85, 0.87, 0.9), false, 1.2)
			op.draw_line(Vector2(-10, -4.8), Vector2(-10, 4.8), Color(0.9, 0.2, 0.25), 1.6)
		3:
			op.draw_rect(Rect2(-11, -5, 22, 10), Color(0.95, 0.94, 0.9))
			op.draw_line(Vector2(-11, 0), Vector2(11, 0), Color(0.55, 0.3, 0.14), 6.5)
			op.draw_circle(Vector2(-11, 0), 3.2, Color(0.5, 0.27, 0.12))
			op.draw_circle(Vector2(11, 0), 3.2, Color(0.5, 0.27, 0.12))
			op.draw_polyline(PackedVector2Array([Vector2(2, -2), Vector2(4, 2), Vector2(6, -2), Vector2(8, 2), Vector2(10, -2)]), Color(1, 0.97, 0.8), 1.4)


func _rijdt(p: Vector2, hoek: float, hoog: float, k: int, w: int, pop: Poppetje) -> void:
	_beweegt.draw_set_transform(p * PX + Vector2(3, 3) * (1.0 + hoog * 3.0), hoek)
	_beweegt.draw_rect(Rect2(-11, -6, 22, 12), Color(0, 0, 0, 0.25))
	_beweegt.draw_set_transform(p * PX, hoek, Vector2.ONE * (1.0 + hoog * 0.12))
	teken_kist(_beweegt, k, w)
	if pop:
		Voetgangers2D.teken(_beweegt, pop, Vector2(-2.5, 0), 0.0)


func _teken() -> void:
	var b := spel.zeepkist
	if not b.in_kist():
		_rijdt(Zeepkist.plek(Zeepkist.PODIUM), Time.get_ticks_msec() * 0.0006 if b.rit == Zeepkist.Rit.KIES else Zeepkist.HOEK + 0.3, 0.0, b.kist, b.wielen, null)
		_beweegt.draw_set_transform(Vector2.ZERO)
		return
	for i in b.balen.size():
		var om := clampf((15.0 - b.balen[i]) * 1.6, 0.0, 1.0) if b.balen[i] > 0.0 else 0.0
		var q := Zeepkist.BALEN[i]
		_beweegt.draw_set_transform(Zeepkist.op(q.x + om * 4.0, q.y + om * (3.4 if q.y > 0.0 else -3.4)) * PX, Zeepkist.richting_op(q.x) + om * 5.0)
		_beweegt.draw_rect(Rect2(-4.5, -7.5, 9, 15), Color(0.9, 0.75, 0.32))
		_beweegt.draw_line(Vector2(-4.5, -4), Vector2(4.5, -4), Color(0.8, 0.3, 0.2), 1.0)
		_beweegt.draw_line(Vector2(-4.5, 4), Vector2(4.5, 4), Color(0.8, 0.3, 0.2), 1.0)
	for i in b.snacks.size():
		if b.snacks[i] <= 0.0:
			_beweegt.draw_set_transform(Zeepkist.op(Zeepkist.SNACKS[i].x, Zeepkist.SNACKS[i].y) * PX, Time.get_ticks_msec() * 0.003)
			_beweegt.draw_line(Vector2(-6, 0), Vector2(6, 0), Color(1, 0.95, 0.5, 0.5), 7.0)
			_beweegt.draw_line(Vector2(-5, 0), Vector2(5, 0), Color(0.55, 0.3, 0.14), 3.6)
			_beweegt.draw_line(Vector2(-4, 0), Vector2(4, 0), Color(1, 0.97, 0.8), 1.0)
	_beweegt.draw_set_transform(Vector2.ZERO)
	for t in b.tegen:
		_rijdt(t.pos, t.hoek, t.z, t.kist, t.wielen, t.pop)
	_rijdt(spel.speler.pos, b.richting, b.z, b.kist, b.wielen, spel.speler)
	_beweegt.draw_set_transform(Vector2.ZERO)
	for q in b.taarten:
		var p := (Zeepkist.op(q.s, q.kant).lerp(Vector2(q.van.x, q.van.z), q.vlucht)) * PX
		var groot := 1.0 + sin(q.vlucht * PI) * 0.8
		Voetgangers2D.rondje(_beweegt, p, 4.0 * groot, Color(0.85, 0.6, 0.3))
		Voetgangers2D.rondje(_beweegt, p, 3.0 * groot, Color(1, 0.97, 0.94))
		Voetgangers2D.rondje(_beweegt, p, 1.0 * groot, Color(0.9, 0.1, 0.15))
	if b.slagroom > 0.0:
		Voetgangers2D.rondje(_beweegt, (spel.speler.pos - Vector2.from_angle(b.richting) * 0.25) * PX, 3.6, Color(1, 0.98, 0.95))
