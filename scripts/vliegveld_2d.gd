class_name Vliegveld2D
extends Node2D
## De startbaan van bovenaf. Wordt één keer getekend; Godot bewaart de tekening.

const PX := Wereld2D.PX


func _draw() -> void:
	var lijst := Vliegveld.vlakken()
	lijst.sort_custom(func(a, b): return a[2] < b[2])
	for v in lijst:
		var r: Rect2 = v[0]
		draw_rect(Rect2(r.position * PX, r.size * PX), v[1])
	var font := ThemeDB.fallback_font
	draw_set_transform(Vliegveld.TERMINAL * PX, -PI * 0.5)
	var tekst := "Vliegveld Havermouth"
	var breed := font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	draw_string_outline(font, Vector2(-breed * 0.5, 16), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 12, Color(0.1, 0.25, 0.45))
	draw_string(font, Vector2(-breed * 0.5, 16), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1.0, 0.95, 0.75))
