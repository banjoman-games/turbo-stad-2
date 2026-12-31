class_name Kamelen2D
extends Node2D
## De kamelenbaan van bovenaf. De baan wordt één keer getekend, de rest elk beeldje.

const PX := Wereld2D.PX

var spel: Spel
var _beweegt := Node2D.new()
var _ruiters := Node2D.new()                ## boven de kamelen


func _ready() -> void:
	position = Kamelenbaan.O * PX
	_beweegt.draw.connect(_teken)
	add_child(_beweegt)
	_ruiters.z_index = 1
	_ruiters.draw.connect(_teken_ruiters)
	add_child(_ruiters)


func _process(_dt: float) -> void:
	visible = VerreLanden.van(spel.speler_pos()) == VerreLanden.Land.ZANDBAK
	if visible:
		_beweegt.queue_redraw()
		_ruiters.queue_redraw()


func _draw() -> void:
	var lijn := PackedVector2Array()
	for i in int(Kamelenbaan.lengte) + 1:
		lijn.append(Kamelenbaan.op(i, 0.0) * PX)
	draw_polyline(lijn, Color(0.7, 0.54, 0.3), (Kamelenbaan.HALF * 2.0 + 1.0) * PX)
	draw_polyline(lijn, Color(0.9, 0.78, 0.53), Kamelenbaan.HALF * 2.0 * PX)
	for i in range(8, int(Kamelenbaan.lengte), 10):
		var p := Kamelenbaan.op(i, 0.0) * PX
		var r := Vector2.from_angle(Kamelenbaan.richting(i))
		draw_polyline(PackedVector2Array([p - r * 9.0 + r.orthogonal() * 8.0, p, p - r * 9.0 - r.orthogonal() * 8.0]), Color(0.72, 0.56, 0.32, 0.7), 2.0)
	for k in 11:
		for j in 2:
			draw_set_transform(Kamelenbaan.op(0.4 + j * 0.8, k - 5.0) * PX, Kamelenbaan.richting(0))
			draw_rect(Rect2(-4, -5, 8, 10), Color(0.12, 0.1, 0.1) if (k + j) % 2 == 0 else Color(0.97, 0.95, 0.9))
	draw_set_transform(Vector2.ZERO)
	var t := Kamelenbaan.TENT
	draw_rect(Rect2(t.position * PX + Vector2(4, 5), t.size * PX), Color(0.3, 0.2, 0.1, 0.35))
	for i in 5:
		draw_rect(Rect2((t.position + Vector2(i, 0)) * PX, Vector2(1, t.size.y) * PX), Color(0.75, 0.2, 0.2) if i % 2 == 0 else Color(0.95, 0.9, 0.78))
	var p := Kamelenbaan.POORT
	draw_rect(Rect2((p + Vector2(-1.2, -0.6)) * PX, Vector2(24, 6)), Color(0.05, 0.03, 0.03))
	for k: float in [-2.1, 2.1]:
		draw_rect(Rect2((p + Vector2(k - 0.5, -1.5)) * PX, Vector2(10, 10)), Color(0.2, 0.45, 0.65))
	_tekst(Vector2(t.get_center().x, t.position.y - 1.0) * PX, "KAMELEN-KAMIEL", 12)
	_tekst(Kamelenbaan.op(0, Kamelenbaan.HALF + 2.5) * PX, "KAMELENRACE", 14)


func _tekst(p: Vector2, tekst: String, groot: int) -> void:
	var f := ThemeDB.fallback_font
	p += Vector2(-f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, groot * 0.35)
	draw_string_outline(f, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.25, 0.08, 0.05))
	draw_string(f, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, Color(1.0, 0.92, 0.7))


func _teken() -> void:
	var k := spel.kamelen
	if not k.racet():
		return
	for w: Vector2 in Kamelenbaan.PLASSEN:
		_beweegt.draw_circle(Kamelen.plek_van(w) * PX, Kamelenbaan.PLAS * PX, Color(0.25, 0.6, 0.85))
	for w: Vector2 in Kamelenbaan.DRIJFZAND:
		_beweegt.draw_circle(Kamelen.plek_van(w) * PX, Kamelenbaan.ZAND * PX, Color(0.55, 0.4, 0.22))
		_beweegt.draw_circle(Kamelen.plek_van(w) * PX, Kamelenbaan.ZAND * PX * 0.55, Color(0.45, 0.32, 0.17))
	for i in k.muurtjes.size():
		var m: Vector3 = Kamelenbaan.MUURTJES[i]
		_beweegt.draw_set_transform(Kamelen.plek_van(Vector2(m.x, m.y)) * PX, Kamelenbaan.richting(m.x * Kamelenbaan.lengte))
		var kleur := Kamelenbaan.STEEN.darkened(0.3)
		if k.muurtjes[i] > 0.0:
			kleur.a = 0.35
		_beweegt.draw_rect(Rect2(-3, -m.z * PX, 6, m.z * 2.0 * PX), kleur)
		_beweegt.draw_rect(Rect2(-2, -m.z * PX, 3, m.z * 2.0 * PX), Color(Kamelenbaan.STEEN.lightened(0.2), kleur.a))
	_beweegt.draw_set_transform(Vector2.ZERO)


func _teken_ruiters() -> void:
	var k := spel.kamelen
	for t in k.tegen:
		_ruiters.draw_set_transform(Kamelenbaan.eigen(t.pos) * PX, t.hoek, Vector2.ONE * (1.0 + t.z * 0.15))
		_ruiters.draw_rect(Rect2(-2, -4, 4, 8), t.kleur)
		_ruiters.draw_circle(Vector2.ZERO, 2.6, t.kleur.darkened(0.35))
	_ruiters.draw_set_transform(Vector2.ZERO)
	for q: Array in k.spuugjes:
		var p := (q[0] as Vector3).lerp(q[1], q[2])
		_ruiters.draw_circle((Vector2(p.x, p.z) - Kamelenbaan.O) * PX, 1.8, Color(0.85, 0.95, 0.75))
