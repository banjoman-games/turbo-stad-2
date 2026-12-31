class_name Camping2D
extends Node2D
## De camping van bovenaf. De grond en alles wat stilstaat wordt één keer getekend, de rest elk beeldje.

const PX := Wereld2D.PX

var spel: Spel
var _beweegt := Node2D.new()
var _boven := Node2D.new()


func _ready() -> void:
	position = Camping.MIDDEN * PX
	rotation = Camping.HOEK
	_beweegt.draw.connect(_teken_beweegt)
	add_child(_beweegt)
	_boven.z_index = 1
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(_dt: float) -> void:
	var dichtbij := spel.speler_pos().distance_to(Camping.MIDDEN) < 130.0
	_beweegt.visible = dichtbij
	_boven.visible = dichtbij
	if dichtbij:
		_beweegt.queue_redraw()
		_boven.queue_redraw()


func _vlak(op: Node2D, r: Rect2, kleur: Color) -> void:
	op.draw_rect(Rect2(r.position * PX, r.size * PX), kleur)


func _tekst(op: Node2D, p: Vector2, tekst: String, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	op.draw_set_transform(p * PX, -Camping.HOEK)
	var q := Vector2(-f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot).x * 0.5, groot * 0.35)
	op.draw_string_outline(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, 5, Color(0.12, 0.07, 0.03))
	op.draw_string(f, q, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, groot, kleur)
	op.draw_set_transform(Vector2.ZERO)


func _tent(op: Node2D, p: Vector2, kleur: Color, af := 1.0) -> void:
	var b := 1.2 * (1.5 - af * 0.5)
	_vlak(op, Rect2(p - Vector2(1.5, b), Vector2(3.0, b)), kleur.darkened(0.15))
	_vlak(op, Rect2(p - Vector2(1.5, 0), Vector2(3.0, b)), kleur)
	op.draw_line((p - Vector2(1.6, 0)) * PX, (p + Vector2(1.6, 0)) * PX, Color.WHITE, 1.0)


func _draw() -> void:
	_vlak(self, Camping.PAD, Camping.PADKLEUR)
	for laag in 3:
		for v: Array in Camping.vlakken():
			if v[2] == laag:
				_vlak(self, v[0], v[1])
	_vlak(self, Camping.STEIGER, Camping.HOUT.lightened(0.1))
	for i in 31:
		var y := Camping.STEIGER.position.y + i * 0.6
		draw_line(Vector2(Camping.STEIGER.position.x, y) * PX, Vector2(Camping.STEIGER.end.x, y) * PX, Camping.HOUT.darkened(0.2), 0.8)
	_vlak(self, Rect2(6.5, -20.6, 1.4, 3.2), Color(0.2, 0.5, 0.75))
	_vlak(self, Rect2(6.7, -20.4, 1.0, 2.8), Camping.HOUT)
	for b: Vector2 in Camping.BANKEN:
		_vlak(self, Rect2(b - Camping.bank_maat(b) * 0.5, Camping.bank_maat(b)), Camping.HOUT.darkened(0.15))
	draw_circle(Camping.VUUR * PX, 8.0, Color(0.5, 0.49, 0.47))
	draw_circle(Camping.VUUR * PX, 5.5, Color(0.15, 0.12, 0.1))
	for i in 2:
		_tent(self, Camping.BUREN[i], [Color(0.35, 0.6, 0.35), Color(0.65, 0.4, 0.7)][i])
	_vlak(self, Rect2(Camping.TAFEL - Vector2(1.0, 0.95), Vector2(2.0, 1.9)), Camping.HOUT)
	_vlak(self, Rect2(Camping.TAFEL - Vector2(1.0, 0.45), Vector2(2.0, 0.9)), Camping.HOUT.lightened(0.2))
	_vlak(self, Rect2(Camping.VISBORD - Vector2(0.85, 0.6), Vector2(1.7, 0.25)), Camping.HOUT.lightened(0.3))
	_vlak(self, Rect2(Camping.CARAVAN - Vector2(1.2, 2.5), Vector2(2.4, 5.0)), Camping.WIT)
	for i in 6:
		_vlak(self, Rect2(Camping.CARAVAN + Vector2(-3.0, -2.35 + i * 0.7), Vector2(1.8, 0.7)), Camping.ORANJE if i % 2 == 0 else Camping.WIT)
	_vlak(self, Camping.HUTJE.grow(0.35), Color(0.2, 0.42, 0.25))
	_vlak(self, Rect2(Camping.HUTJE.position - Vector2(0.35, 0.35), Vector2(Camping.HUTJE.size.x + 0.7, 1.95)), Color(0.24, 0.48, 0.29))
	_vlak(self, Camping.WC.grow(0.2), Color(0.6, 0.2, 0.2))
	for h: Array in Camping.hekken():
		draw_line(h[0] * PX, h[1] * PX, Camping.HOUT, 2.0)


func _teken_beweegt() -> void:
	var k := spel.kamperen
	var nu := Time.get_ticks_msec() * 0.001
	if k.tent >= 0:
		_tent(_beweegt, Camping.PLEKKEN[k.tent], Camping.TENTEN[k.tent], float(k.slagen) / Kamperen.SLAGEN)
	_beweegt.draw_circle(Camping.VUUR * PX, 4.0 + sin(nu * 11.0) * 0.8, Color(1.0, 0.45, 0.08))
	_beweegt.draw_circle(Camping.VUUR * PX, 2.2 + sin(nu * 17.0) * 0.5, Color(1.0, 0.85, 0.3))
	var s := spel.speler
	var hand := Camping.eigen(s.pos) * PX
	var voor := hand.direction_to((Camping.DOBBER if k.vist() else Camping.VUUR) * PX) * PX
	hand += voor * 0.4
	if k.vist():
		var top := hand + voor * 2.0
		_beweegt.draw_line(hand, top, Color(0.3, 0.2, 0.12), 1.2)
		if k.fase == Kamperen.Fase.TOON:
			var v: Array = Kamperen.VANGST[k.vis]
			var maat := clampf(3.0 + sqrt(k.kilo) * 1.8, 4.0, 9.0)
			if v[1] == "ring":
				_beweegt.draw_arc(top, 4.0, 0, TAU, 16, v[2], 2.0)
			else:
				_beweegt.draw_rect(Rect2(top - Vector2(maat, 1.8), Vector2(maat * 2.0, 3.6)), v[2])
		else:
			var d := Camping.DOBBER.lerp(Camping.VISPLEK + Vector2(0, -1.8), k.binnen) * PX
			if k.trekt:
				d.x += sin(nu * 14.0) * 5.0
			_beweegt.draw_line(top, d, Color(1, 1, 1, 0.7), 0.6)
			if k.fase == Kamperen.Fase.BEET or k.trekt:
				_beweegt.draw_arc(d, 4.0 + fmod(nu * 12.0, 6.0), 0, TAU, 20, Color(1, 1, 1, 0.8), 1.0)
			_beweegt.draw_circle(d, 1.4 if k.fase == Kamperen.Fase.BEET else 2.2, Color(0.95, 0.15, 0.12))
	elif k.fase == Kamperen.Fase.BAK:
		_beweegt.draw_line(hand, hand + voor * 1.2, Camping.HOUT, 1.0)
		_beweegt.draw_circle(hand + voor * 1.2, 1.7, Color(1.0, 0.45, 0.1) if k.brandt else Color(1.0, 0.98, 0.94).lerp(Color(0.85, 0.55, 0.2), clampf(k.gaar, 0.0, 1.0)).lerp(Color(0.08, 0.06, 0.05), clampf((k.gaar - 1.0) * 3.5, 0.0, 1.0)))


func _teken_boven() -> void:
	var k := spel.kamperen
	_vlak(_boven, Rect2(-3.0, 11.9, 6.0, 0.5), Camping.HOUT.lightened(0.12))
	_tekst(_boven, Vector2(0, 14.6), "CAMPING", 14, Color(1.0, 0.9, 0.55))
	if k.fase == Kamperen.Fase.MONSTER:            # het Monster van Vlog Ness van boven: bulten, petje en selfiestick
		var op := smoothstep(0.0, 1.6, k.tijd) * (1.0 - smoothstep(Kamperen.VLOG_TIJD - 0.9, Kamperen.VLOG_TIJD, k.tijd))
		var om := smoothstep(Kamperen.OMDRAAI - 0.6, Kamperen.OMDRAAI + 0.2, k.tijd)
		var groen := Color(0.25, 0.6, 0.42, op)
		_boven.draw_set_transform((Camping.VISPLEK + Vector2(0, -7.5)) * PX, PI * (1.0 - om))      # +y = zijn neus
		for i in 3:
			_boven.draw_circle(Vector2(0, -14.0 - i * 13.0), 9.0 - i * 1.5, groen.darkened(0.1 + i * 0.05))
		_boven.draw_line(Vector2(-6, 0), Vector2(-20, 20), Color(0.15, 0.15, 0.17, op), 1.5)
		_boven.draw_rect(Rect2(-29, 19, 18, 4), Color(0.08, 0.08, 0.1, op))
		_boven.draw_rect(Rect2(-28, 18, 16, 2), Color(0.45, 0.75, 0.95, op))
		_boven.draw_rect(Rect2(-7, -10, 14, 21), groen)
		_boven.draw_rect(Rect2(-7, -11, 14, 12), Color(0.85, 0.15, 0.2, op))
		_boven.draw_rect(Rect2(-5, -17, 10, 6), Color(0.7, 0.1, 0.15, op))
		for x: float in [-4.0, 4.0]:
			_boven.draw_circle(Vector2(x, 4), 2.6, Color(1, 1, 1, op))
			_boven.draw_circle(Vector2(x, 5), 1.2, Color(0, 0, 0, op))
		_boven.draw_set_transform(Vector2.ZERO)
