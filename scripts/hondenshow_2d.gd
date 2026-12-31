class_name Hondenshow2D
extends Node2D
## Het showveld van de hondenshow van bovenaf. De grond en de toestellen worden één keer getekend; wat beweegt (wip,
## latten, ring, lekkers) en wat over de dieren heen ligt (hoepels, tunnel, poort, cijfers) elk beeldje.

const PX := Wereld2D.PX

var spel: Spel
var _beweegt := Node2D.new()
var _boven := Node2D.new()


func _ready() -> void:
	position = Hondenshow.MIDDEN * PX
	rotation = Hondenshow.HOEK
	_beweegt.draw.connect(_teken_beweegt)
	add_child(_beweegt)
	_boven.z_index = 1
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(_dt: float) -> void:
	var dichtbij := spel.speler_pos().distance_to(Hondenshow.MIDDEN) < 130.0
	_beweegt.visible = dichtbij
	_boven.visible = dichtbij
	if dichtbij:
		_beweegt.queue_redraw()
		_boven.queue_redraw()


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


## Rechtop in beeld, ook al is het veld een kwartslag gedraaid.
func _tekst(op: Node2D, p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	op.draw_set_transform(p * PX, -Hondenshow.HOEK)
	var q := Vector2(-f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, groot * 0.35)
	op.draw_string_outline(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.15, 0.05, 0.2))
	op.draw_string(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)
	op.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_vlak(self, Hondenshow.PAD, Hondenshow.TEGELS)
	for laag in 3:
		for v: Array in Hondenshow.vlakken():
			if v[2] == laag:
				_vlak(self, v[0], v[1])
	for h: Array in Hondenshow.hekken():
		draw_line(h[0] * PX, h[1] * PX, Hondenshow.WIT, 2.5)
	_vlak(self, Hondenshow.PODIUM, Hondenshow.PAARS)
	_vlak(self, Hondenshow.PODIUM.grow(-0.3), Color(0.8, 0.16, 0.24))
	draw_circle(Hondenshow.PODIUM.get_center() * PX, 9.0, Hondenshow.GOUD)
	_vlak(self, Hondenshow.JURYTAFEL, Hondenshow.WIT)
	var t := Hondenshow.TRIBUNE
	for i in 3:
		_vlak(self, Rect2(t.position + Vector2(0, i * 1.3), Vector2(t.size.x, 1.3)), Color(0.72, 0.52, 0.32).darkened(i * 0.06))
		for k in 9:
			if (k * 7 + i * 5) % 10 in [3, 7]:
				continue
			var p := (t.position + Vector2(0.9 + k * 1.28, 0.8 + i * 1.3)) * PX
			draw_rect(Rect2(p - Vector2(2.4, 1.6), Vector2(4.8, 3.2)), Color.from_hsv(fmod(k * 0.381 + i * 0.23, 1.0), 0.6, 0.88))
			draw_circle(p, 1.6, Voetganger.HAREN[(k * 3 + i) % 7])
	_vlak(self, Rect2(Hondenshow.op(Hondenshow.TAFEL_S) - Vector2(0.7, 0.6), Vector2(1.4, 1.2)), Hondenshow.GOUD)
	for i in Optreden.PALEN:
		draw_circle(Hondenshow.op(82.0 + i * Optreden.PAAL_AF) * PX, 1.6, Hondenshow.ROOD)
	for h: Array in Hondenshow3D.HORDES:
		var p := Hondenshow.op(h[0])
		for kant: float in [-1.4, 1.4]:
			_vlak(self, Rect2(p + Vector2(-0.1, kant - 0.45), Vector2(0.2, 0.9)), Hondenshow.BLAUW if h[1] < 0.7 else Hondenshow.ROOD)


func _teken_beweegt() -> void:
	var o := spel.optreden
	for i in 2:
		var s: float = Hondenshow3D.HORDES[i][0]
		var om := o.stuurt() and o.proeven.any(func(p): return p.get("mis", false) and absf(p.s - s) < 0.1)
		var p := Hondenshow.op(s) * PX
		var half := Vector2(0, 9.5).rotated(0.5 if om else 0.0)
		_beweegt.draw_line(p - half, p + half, Hondenshow.WIT, 1.6)
	var w := Hondenshow.op(Hondenshow.WIP_S)
	_vlak(_beweegt, Rect2(w - Vector2(2.0, 0.3), Vector2(4.0, 0.6)), Hondenshow.GOUD)
	_vlak(_beweegt, Rect2(w + Vector2(o.wip * 1.4 - 0.6, -0.3), Vector2(1.2, 0.6)), Hondenshow.GOUD.darkened(0.3))      # de lage kant
	_vlak(_beweegt, Rect2(w - Vector2(0.08, 0.45), Vector2(0.16, 0.9)), Hondenshow.ROOD)
	if o.bezig() and o.stuurt():
		for i in 2:
			var s: float = [35.5, 72.5][i]
			if i == 0 and not o.klasse.kat or o.s > s and o.proeven.any(func(p): return p.get("mis", false) and absf(p.s - s) < 0.1):
				continue
			var p := (Hondenshow.op(s) + Vector2.from_angle(Hondenshow.richting(s) + PI * 0.5) * 0.75) * PX
			_beweegt.draw_circle(p, 3.6, Color.WHITE if i == 1 else Color(0.85, 0.58, 0.28))
			_beweegt.draw_rect(Rect2(p - Vector2(1.0, 2.8), Vector2(2.0, 5.6)), Color(0.75, 0.25, 0.15) if i == 1 else Color(0.35, 0.7, 0.25))
	var r := o.ring()
	if r != Vector2.INF:
		var raak := o.raak()
		_beweegt.draw_arc(r * PX, 9.0 if raak else 7.0 + clampf(r.distance_to(Hondenshow.op(o.s)) - 1.0, 0.0, 6.0) * 0.8, 0.0, TAU, 28, Color(0.2, 1.0, 0.3) if raak else Color(1.0, 0.95, 0.4), 2.2)


func _teken_boven() -> void:
	var o := spel.optreden
	for i in 2:
		var p := Hondenshow.op(Hondenshow3D.HOEPELS[i]) * PX
		_boven.draw_line(p - Vector2(0, 9), p + Vector2(0, 9), Hondenshow.ROOD if i == 0 else Color(1.0, 0.55 + sin(Time.get_ticks_msec() * 0.02) * 0.2, 0.1), 2.4)
	var t := Hondenshow.TUNNEL_S
	for i in 12:
		var a := Hondenshow.op(t.x + i * 0.5)
		_vlak(_boven, Rect2(a.x - 0.5, a.y - 0.62, 0.5, 1.24), Hondenshow.BLAUW if i % 2 == 0 else Hondenshow.GOUD)
	_vlak(_boven, Rect2(Hondenshow.POORT - Vector2(3.2, 0.3), Vector2(6.4, 0.6)), Hondenshow.PAARS)
	_tekst(_boven, Hondenshow.POORT + Vector2(0, 1.4), "HONDENSHOW", 14, Hondenshow.GOUD)
	_tekst(_boven, Hondenshow.op(1.2) + Vector2(0, -3.6), "START", 11, Hondenshow.WIT)
	_tekst(_boven, Hondenshow.op(Hondenshow.LENGTE - 1.6) + Vector2(0, -3.6), "FINISH", 11, Hondenshow.WIT)
	if o.fase == Optreden.Fase.JURY or o.uitgaan > 0.0:
		for i in mini(o.getoond, o.cijfers.size()):
			_tekst(_boven, Hondenshow.JURY[i] + Vector2(-1.8, 0), Optreden.komma(o.cijfers[i]).trim_suffix(",0"), 10, Hondenshow.WIT)
	if o.uitgaan > 0.0:                            # confetti
		var nu := Time.get_ticks_msec() * 0.001
		for i in 40:
			var q := Hondenshow.PODIUM.get_center() + Vector2(fmod(i * 3.7 + nu * 0.6, 10.0) - 6.5, fmod(i * 2.3 + nu * (1.0 + i % 3 * 0.4), 8.0) - 4.0)
			_boven.draw_rect(Rect2(q * PX, Vector2(2.2, 1.4)), Color.from_hsv(fmod(i * 0.27, 1.0), 0.7, 1.0))
