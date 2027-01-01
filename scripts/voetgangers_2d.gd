class_name Voetgangers2D
extends Node2D
## Voetgangers van bovenaf, allemaal in één keer getekend, plus hun tekstballonnetjes.

const PX := Wereld2D.PX

var spel: Spel
static var _rond: ImageTexture
var bereik := 100.0           ## meters rond het midden van het beeld
var focus := Vector2.ZERO


func start(s: Spel) -> void:
	spel = s


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	var font := ThemeDB.fallback_font
	var lijst := spel.gevangenis.bewakers.mensen + spel.hulp.ploeg.mensen + spel.optocht.lopers() + spel.treintje.lopers() + spel.voetgangers.mensen
	for v in lijst:
		if v.pos.distance_squared_to(focus) < bereik * bereik:
			var ligt := v.staat == Voetganger.Staat.LIGT
			var plek := v.pos - Vector2.from_angle(v.hoek) * 0.95 if ligt and v.helm else v.pos      # precies in bed
			teken(self, v, plek * PX, v.hoek, ligt, Vector2(1.15, 1.7) if v.plat else Vector2.ONE)
			if v.erf and v.staat != Voetganger.Staat.LIGT:          # strohoed en hooivork
				var d := Vector2.from_angle(v.hoek)
				var hand := v.pos * PX + d.orthogonal() * -3.4 + d * (v.steek * 18.0)
				var kop := hand + d * (13.0 if v.staat == Voetganger.Staat.BOER else 5.0)
				draw_line(hand - d * 4.0, kop, Color(0.5, 0.34, 0.18), 1.2)
				for k: float in [-1.6, 0.0, 1.6]:
					draw_line(kop + d.orthogonal() * k, kop + d.orthogonal() * k + d * 4.0, Color(0.35, 0.36, 0.4), 0.8)
				draw_circle(v.pos * PX, 3.6, Color(0.88, 0.74, 0.36))
				draw_circle(v.pos * PX, 1.9, Color(0.78, 0.62, 0.28))
			if v.helm and v.staat != Voetganger.Staat.LIGT:
				draw_circle(v.pos * PX, 2.9, Color(0.85, 0.14, 0.08))
				draw_line(v.pos * PX - Vector2.from_angle(v.hoek) * 2.6, v.pos * PX + Vector2.from_angle(v.hoek) * 2.6, Color(0.98, 0.85, 0.3), 1.0)
			if v.staat == Voetganger.Staat.BRAND:
				var t := Time.get_ticks_msec() * 0.01
				for i in 5:
					var w := Vector2.from_angle(v.hoek + PI + sin(t + i * 2.1) * 0.7) * (2.0 + i * 1.5)
					draw_circle(v.pos * PX + w, 2.6 - i * 0.4, Color(1.0, 0.85 - i * 0.15, 0.2, 0.9))
			if v.paraplu_op:
				draw_circle(v.pos * PX, 6.2, v.paraplu_kleur)
				for i in 4:
					var d := Vector2.from_angle(v.hoek + i * PI / 4.0) * 6.0
					draw_line(v.pos * PX - d, v.pos * PX + d, v.paraplu_kleur.darkened(0.3), 0.8)
	for v in lijst:
		if v.roep != "" and v.pos.distance_squared_to(focus) < bereik * bereik:
			var breed := font.get_string_size(v.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			var p := v.pos * PX + Vector2(-breed * 0.5, -14)
			draw_string_outline(font, p, v.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color.BLACK)
			draw_string(font, p, v.roep, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)


## Een rondje als plaatje: dezelfde textuur voor iedereen, dus de videokaart tekent ze allemaal in een keer
## (elke `draw_circle` is een losse tekenopdracht).
static func rondje(op: CanvasItem, p: Vector2, r: float, kleur: Color) -> void:
	if _rond == null:
		var im := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				im.set_pixel(x, y, Color(1, 1, 1, clampf(15.5 - Vector2(x - 15.5, y - 15.5).length(), 0.0, 1.0)))
		_rond = ImageTexture.create_from_image(im)
	r *= 16.0 / 15.0
	op.draw_texture_rect(_rond, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, kleur)


## Een poppetje met de neus naar rechts (+x): schoenen, schouders, handen, hoofd. Ook voor de speler.
static func teken(op: CanvasItem, s: Poppetje, plek: Vector2, hoek: float, ligt := false, plat := Vector2.ONE) -> void:
	if s.zwemt:                                  # alleen hoofd, schouders en armen steken boven water uit
		op.draw_set_transform(plek, hoek)
		var golf := fposmod(Time.get_ticks_msec() * 0.001, 1.0)
		op.draw_arc(Vector2(-1, 0), 4.0 + golf * 5.0, 0.0, TAU, 20, Color(1, 1, 1, 0.5 * (1.0 - golf)), 0.8)
		for kant: float in [-1.0, 1.0]:
			var slag := sin(s.stap * 1.9 + (PI if kant > 0.0 else 0.0))
			op.draw_line(Vector2(-1, kant * 2.4), Vector2(1.0 + slag * 5.0, kant * 3.4), s.huid, 1.5)
		op.draw_rect(Rect2(-5.5, -2.0, 5.5, 4.0), Color(s.shirt.lerp(Color(0.2, 0.5, 0.7), 0.35), 0.85))
		op.draw_circle(Vector2(1.6, 0), 2.0, s.huid)
		op.draw_circle(Vector2(0.9, 0), 1.9, s.haar if s.kapsel != 5 else s.huid)
		op.draw_set_transform(Vector2.ZERO)
		return
	var zwaai := sin(s.stap * Poppetje3D.PAS) * minf(absf(s.snelheid) / 3.0, 1.0)
	op.draw_set_transform(plek + Vector2(1.5, 1.5), hoek)
	rondje(op, Vector2.ZERO, 4.5, Color(0, 0, 0, 0.25))
	op.draw_set_transform(plek, hoek)
	if ligt:
		op.draw_set_transform(plek, hoek, plat)
		for y: float in [-1.6, 1.6]:
			op.draw_line(Vector2(1, y), Vector2(9, y * 1.3), s.broek, 2.2)
			op.draw_line(Vector2(-4, y * 2.0), Vector2(0, y * 3.6), s.huid, 1.6)
		op.draw_rect(Rect2(-5, -2.6, 7, 5.2), s.shirt)
		rondje(op, Vector2(-7, 0), 2.0, s.huid)
		rondje(op, Vector2(-7.8, 0), 1.6, s.haar)
	else:
		for kant: float in [-1.0, 1.0]:
			rondje(op, Vector2(zwaai * kant * 4.0, kant * 1.4), 1.5, Color(0.12, 0.12, 0.14))
			rondje(op, Vector2(-3.2, kant * 1.0) if s.geboeid else Vector2(-zwaai * kant * 3.0 + 0.8, kant * 3.6), 1.1, s.huid)
		if s.geboeid:
			op.draw_rect(Rect2(-4.0, -1.6, 0.9, 3.2), Color(0.8, 0.83, 0.9))
		op.draw_set_transform(plek, hoek, Vector2(0.55, 1.0))
		rondje(op, Vector2.ZERO, 3.8, s.shirt)
		op.draw_set_transform(plek, hoek)
		rondje(op, Vector2(0.5, 0), 2.0, s.huid)
		match s.kapsel:
			0:
				rondje(op, Vector2(-0.2, 0), 1.9, s.haar)
			1:
				rondje(op, Vector2(-0.4, 0), 2.1, s.haar)
				op.draw_rect(Rect2(-3.2, -1.7, 2.6, 3.4), s.haar)
			2:
				op.draw_rect(Rect2(-2.2, -0.5, 4.2, 1.0), s.haar)
			3:
				rondje(op, Vector2(-0.3, 0), 2.7, s.haar)
			4:
				op.draw_rect(Rect2(0.6, -1.6, 2.6, 3.2), s.shirt.darkened(0.35))
				rondje(op, Vector2(-0.1, 0), 2.0, s.shirt.darkened(0.2))
	op.draw_set_transform(Vector2.ZERO)
