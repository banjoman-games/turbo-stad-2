class_name Kraam2D
extends Node2D
## De frikandellenkraam van bovenaf. Tijdens het bakken is het dak weg en zie je de toonbank.

const PX := Wereld2D.PX
const ROOD := Color(0.85, 0.15, 0.12)
const WIT := Color(0.96, 0.95, 0.92)

var spel: Spel


func _ready() -> void:
	position = Kraam.MIDDEN * PX
	rotation = Kraam.HOEK


func _process(_dt: float) -> void:
	var was := visible
	visible = spel.kraam.bakt or spel.speler_pos().distance_to(Kraam.MIDDEN) < 130.0
	if visible and (spel.kraam.bakt or not was or _open):
		queue_redraw()
	_open = spel.kraam.bakt

var _open := false


func _vlak(r: Rect2, kleur: Color) -> void:
	draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _draw() -> void:
	var k := spel.kraam
	var r := Kraam.HOK
	_vlak(Rect2(r.position + Vector2(0.4, 0.5), r.size), Color(0, 0, 0, 0.25))
	if not k.bakt:
		for i in 9:
			_vlak(Rect2(r.position.x + i * 0.6, r.position.y, 0.6, r.size.y + 0.7), ROOD if i % 2 == 0 else WIT)
		draw_line(Vector2(-16, -2), Vector2(16, -2), Color(0.5, 0.27, 0.13), 7.0)
		draw_polyline(PackedVector2Array([Vector2(-13, -3.5), Vector2(-8, -0.5), Vector2(-3, -3.5), Vector2(2, -0.5), Vector2(7, -3.5), Vector2(12, -0.5)]), Color(1, 0.97, 0.78), 1.5)
		return
	_vlak(r, Color(0.5, 0.5, 0.53))
	_vlak(Rect2(r.position.x, 0.45, r.size.x, 0.95), Color(0.72, 0.75, 0.8))
	for i in 9:
		_vlak(Rect2(r.position.x + i * 0.6, 1.3, 0.6, 0.15), ROOD if i % 2 == 0 else WIT)
	for i in 3:
		var x := Kraam.plek_x(i)
		_vlak(Rect2(x - 0.24, 0.52, 0.48, 0.62), Color(0.85, 0.62, 0.15))
		if k.bakken[i].tijd >= 0.0:
			_snack(Vector2(x, 0.83), i, 2 if k.zwart(i) else 1 if k.gaar(i) else 0)
			if k.gaar(i):
				draw_rect(Rect2((x - 0.24) * PX, 5.2, 4.8, 6.2), Color(0.1, 0.1, 0.1) if k.zwart(i) else Color(0.3, 1.0, 0.3), false, 0.5)
	for i in 3:
		Voetgangers2D.rondje(self, Vector2(Kraam.plek_x(3 + i), 0.83) * PX, 1.8, [Color(1, 0.97, 0.78), Color(0.85, 0.3, 0.08), Color(0.95, 0.9, 0.97)][i])
	var b := Vector2(Kraam.plek_x(6), 0.83)
	_vlak(Rect2(b - Vector2(0.24, 0.26), Vector2(0.48, 0.52)), Color(0.35, 0.22, 0.14))
	if k.op_blad >= 0:
		_snack(b, k.op_blad, 2 if k.verbrand else 1)
		for i in 3:
			if k.saus[i]:
				Voetgangers2D.rondje(self, b * PX + Vector2(i - 1.0, 0) * 1.3, 0.7, [Color(1, 0.97, 0.78), Color(0.85, 0.3, 0.08), Color(0.95, 0.9, 0.97)][i])
	_vlak(Rect2(Kraam.plek_x(7) - 0.2, 0.6, 0.4, 0.45), Color(0.15, 0.25, 0.17))
	draw_rect(Rect2((Kraam.plek_x(k.plek) - 0.28) * PX, 4.7, 5.6, 7.2), Color(1, 0.9, 0.2), false, 0.7)
	Voetgangers2D.teken(self, spel.speler, Vector2(Kraam.plek_x(k.plek), -0.25) * PX, PI * 0.5)
	for q in k.klanten:
		if q.pop:
			Voetgangers2D.teken(self, q.pop, q.pos * PX, q.hoek)
	draw_set_transform(Vector2.ZERO)
	for i in k.klanten.size():
		var q := k.klanten[i]
		if q.roep != "" or q.fase == Kraam.Fase.WACHT:
			_tekst(q.pos * PX + Vector2(0, 9.0), q.roep if q.roep != "" else k.wens(q), Color(1, 0.85, 0.3) if q.roep != "" else Color.WHITE)
		if q.fase == Kraam.Fase.WACHT:
			draw_rect(Rect2(q.pos * PX + Vector2(-5, 5.5), Vector2(10, 1.2)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(q.pos * PX + Vector2(-5, 5.5), Vector2(10.0 * clampf(q.geduld, 0.0, 1.0), 1.2)), Color(0.3, 0.85, 0.35) if q.geduld > 0.5 else Color(0.95, 0.3, 0.2))


func _snack(p: Vector2, s: int, staat: int) -> void:
	var kleur: Color = [[Color(0.75, 0.55, 0.45), Color(0.5, 0.26, 0.12), Color(0.07, 0.06, 0.06)], [Color(0.9, 0.82, 0.6), Color(0.75, 0.45, 0.12), Color(0.08, 0.07, 0.06)], [Color(0.97, 0.93, 0.7), Color(1.0, 0.8, 0.25), Color(0.1, 0.08, 0.06)]][s][staat]
	var q := p * PX
	match s:
		Kraam.Snack.FRIKANDEL: draw_line(q - Vector2(0, 2.3), q + Vector2(0, 2.3), kleur, 1.3)
		Kraam.Snack.KROKET: draw_line(q - Vector2(0, 1.5), q + Vector2(0, 1.5), kleur, 2.0)
		Kraam.Snack.PATAT:
			for i in 6:
				draw_line(q + Vector2(i * 0.6 - 1.5, -1.3 + 0.5 * (i % 2)), q + Vector2(i * 0.6 - 1.3, 1.1 + 0.5 * (i % 2)), kleur, 0.45)


## Kleine letters, scherp getekend: groot tekenen en dan verkleinen. In stukjes van een paar woorden onder elkaar.
func _tekst(p: Vector2, t: String, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	draw_set_transform(p, -Kraam.HOEK, Vector2.ONE * 0.27)
	draw_multiline_string_outline(f, Vector2(-34, 14), t, HORIZONTAL_ALIGNMENT_CENTER, 68, 12, 5, 5, Color.BLACK)
	draw_multiline_string(f, Vector2(-34, 14), t, HORIZONTAL_ALIGNMENT_CENTER, 68, 12, 5, kleur)
	draw_set_transform(Vector2.ZERO)
