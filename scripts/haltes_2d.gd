class_name Haltes2D
extends Node2D
## Bushaltes van bovenaf: het dak van het hokje, "BUS" op de weg en de naam. Wordt één keer getekend.

var spel: Spel


func start(s: Spel) -> void:
	spel = s
	queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	var px := Wereld2D.PX
	var font := ThemeDB.fallback_font
	for h in spel.buslijn.haltes:
		draw_set_transform(h.pad.op(h.s) * px, h.hoek)
		draw_rect(Rect2(-55, -14, 110, 28), Color(1.0, 0.85, 0.2, 0.8), false, 2.0)
		draw_string(font, Vector2(-22, 7), "BUS", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.85, 0.2, 0.8))
		draw_set_transform(h.pos * px, h.hoek)
		draw_rect(Rect2(-18, 2, 36, 8), Buslijn.KLEUR)
		draw_rect(Rect2(-18, 2, 36, 8), Buslijn.KLEUR.darkened(0.4), false, 1.0)
		draw_set_transform(Vector2.ZERO)
		var breed := font.get_string_size(h.naam, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var p := h.pos * px + Vector2.from_angle(h.hoek).orthogonal() * -26.0 + Vector2(-breed * 0.5, 5)
		draw_string_outline(font, p, h.naam, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
		draw_string(font, p, h.naam, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
