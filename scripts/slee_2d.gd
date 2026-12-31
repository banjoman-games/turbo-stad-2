class_name Slee2D
extends Node2D
## De sledebaan van bovenaf. De baan wordt één keer getekend, de sleeën en de spullen elk beeldje.

const PX := Wereld2D.PX

var spel: Spel
var _beweegt := Node2D.new()


func _ready() -> void:
	position = Sledebaan.O * PX
	_beweegt.draw.connect(_teken)
	add_child(_beweegt)


func _process(_dt: float) -> void:
	visible = VerreLanden.van(spel.speler_pos()) == VerreLanden.Land.BRRRLAND
	if visible:
		_beweegt.queue_redraw()


func _draw() -> void:
	for k: float in [-1.0, 1.0]:
		var rand := PackedVector2Array()
		for i in int(Sledebaan.lengte) + 1:
			rand.append(Sledebaan.op(i, k * (Sledebaan.HALF + 0.5)) * PX)
		draw_polyline(rand, Color(0.55, 0.68, 0.85), 9.0)
		draw_polyline(rand, Color.WHITE, 6.0)
	for i in range(8, int(Sledebaan.lengte), 9):       # welke kant op?
		var p := Sledebaan.op(i, 0.0) * PX
		var r := Vector2.from_angle(Sledebaan.richting(i))
		draw_polyline(PackedVector2Array([p - r * 9.0 + r.orthogonal() * 8.0, p, p - r * 9.0 - r.orthogonal() * 8.0]), Color(1, 1, 1, 0.55), 2.0)
	for k in 11:
		for j in 2:
			draw_set_transform(Sledebaan.op(0.35 + j * 0.7, k - 5.0) * PX, Sledebaan.richting(0))
			draw_rect(Rect2(-3.5, -5, 7, 10), Color(0.1, 0.1, 0.12) if (k + j) % 2 == 0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	var h := Sledebaan.HUT
	draw_rect(Rect2(h.position * PX + Vector2(4, 5), h.size * PX), Color(0.2, 0.3, 0.45, 0.35))
	draw_rect(Rect2(h.position * PX, h.size * PX), Color(0.95, 0.97, 1.0))
	draw_rect(Rect2(h.position * PX, Vector2(h.size.x, h.size.y * 0.5) * PX), Color(0.8, 0.86, 0.94))
	draw_rect(Rect2((Vector2(h.end.x + 0.1, h.get_center().y + 1.7)) * PX, Vector2(11, 10)), Color(0.75, 0.3, 0.25))
	_tekst((h.get_center() - Vector2(0, 2.3)) * PX, "SLEE-SJAAN", 12, Color(1.0, 0.9, 0.6))
	_tekst(Sledebaan.op(0, -Sledebaan.HALF - 2.5) * PX, "GLIBBERRACE", 14, Color.WHITE)


func _tekst(p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	p += Vector2(-f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, groot * 0.35)
	draw_string_outline(f, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.12, 0.06, 0.2))
	draw_string(f, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)


## Neus naar rechts; het nulpunt is de bestuurder.
static func teken_slee(op: Node2D, kleur: Color) -> void:
	op.draw_line(Vector2(18, 0), Vector2(33, 0), Color(0.2, 0.15, 0.12), 0.8)
	for y: float in [-3.6, 3.6]:
		op.draw_line(Vector2(-4, y), Vector2(20, y), Color(0.6, 0.63, 0.68), 1.0)
	op.draw_rect(Rect2(3, -3.2, 15, 6.4), Sledebaan.HOUT.lightened(0.15))
	op.draw_rect(Rect2(5, -2.6, 10, 5.2), kleur)
	op.draw_line(Vector2(2.7, -4), Vector2(2.7, 4), Sledebaan.HOUT, 1.2)


func _teken() -> void:
	var k := spel.slee
	if k.rit == Slee.Rit.NIETS:
		_beweegt.draw_set_transform(Sledebaan.eigen(k.slee_plek) * PX, k.slee_hoek)
		teken_slee(_beweegt, Color(0.85, 0.2, 0.2))
	if not k.racet():
		return
	_beweegt.draw_set_transform(Vector2.ZERO)
	for w: Vector2 in Sledebaan.WAKKEN:
		_beweegt.draw_circle(Slee.plek_van(w) * PX, Sledebaan.WAK * PX + 2.0, Color(0.88, 0.96, 1.0))
		_beweegt.draw_circle(Slee.plek_van(w) * PX, Sledebaan.WAK * PX, Color(0.08, 0.2, 0.36))
	for i in k.hopen.size():
		if k.hopen[i] <= 0.0:
			var p := Slee.plek_van(Sledebaan.HOPEN[i]) * PX
			_beweegt.draw_circle(p + Vector2(1.5, 2), 8.0, Color(0.2, 0.3, 0.45, 0.35))
			_beweegt.draw_circle(p, 8.0, Color(0.88, 0.93, 1.0))
			_beweegt.draw_circle(p, 5.0, Color.WHITE)
			_beweegt.draw_circle(p, 1.6, Color(0.9, 0.3, 0.1))
	for i in k.koekjes.size():
		if k.koekjes[i] <= 0.0:
			var p := Slee.plek_van(Sledebaan.KOEKJES[i]) * PX
			_beweegt.draw_line(p - Vector2(3, 0), p + Vector2(3, 0), Color(0.8, 0.5, 0.15), 2.4)
			for q: Vector2 in [Vector2(-3.5, -1.3), Vector2(-3.5, 1.3), Vector2(3.5, -1.3), Vector2(3.5, 1.3)]:
				_beweegt.draw_circle(p + q, 1.7, Color(0.8, 0.5, 0.15))
	for t in k.tegen:
		_beweegt.draw_set_transform(Sledebaan.eigen(t.pos) * PX, t.hoek)
		teken_slee(_beweegt, t.kleur)
		_beweegt.draw_rect(Rect2(-2, -4.2, 4, 8.4), t.kleur)
		_beweegt.draw_circle(Vector2.ZERO, 2.6, Color(0.35, 0.2, 0.1))
