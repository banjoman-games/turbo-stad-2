class_name Treintje2D
extends Node2D
## De haltes van de Hobbelslak van bovenaf: perron, bankje, bord en het gele vak. Eén keer getekend.

const PX := Wereld2D.PX

var spel: Spel


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for st in spel.treintje.stations:
		draw_set_transform(st.perron * PX, st.hoek)
		draw_rect(Rect2(-45, -9, 90, 22), Color(0.72, 0.66, 0.55))
		draw_line(Vector2(-45, -8), Vector2(45, -8), Color(0.95, 0.93, 0.88), 1.5)
		for i in 9:
			draw_rect(Rect2(-43 + i * 9.6, 5, 9.6, 10), Treintje.LETTER if i % 2 == 0 else Color(0.96, 0.94, 0.88))
		var om := PI if absf(st.hoek) > PI * 0.5 else 0.0      # niet op zijn kop
		draw_set_transform(st.perron * PX + Vector2(0, 25).rotated(st.hoek), st.hoek + om)
		draw_string_outline(font, Vector2(-70, 5), "HALTE " + st.naam.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 140, 12, 4, Color(0.05, 0.15, 0.08))
		draw_string(font, Vector2(-70, 5), "HALTE " + st.naam.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 140, 12, Color(1.0, 0.95, 0.75))
		draw_set_transform(st.pos * PX, st.hoek)
		draw_rect(Rect2(-26, -12.5, 52, 25), Color(1.0, 0.8, 0.25), false, 1.6)
	draw_set_transform(Vector2.ZERO)
