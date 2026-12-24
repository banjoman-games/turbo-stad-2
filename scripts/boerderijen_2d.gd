class_name Boerderijen2D
extends Node2D
## De erven van bovenaf: één node per boerderij, die maar één keer getekend wordt.

const PX := Wereld2D.PX


func start(spel: Spel) -> void:
	for e in spel.gebouwen.erven.lijst:
		var n := Node2D.new()
		n.position = e.midden * PX
		n.draw.connect(_teken.bind(n, e))
		add_child(n)


func _teken(n: Node2D, e: Erven.Erf) -> void:
	var a := e.akker
	var h := a.maat * 0.5
	n.draw_set_transform((a.pos - e.midden) * PX, a.hoek)
	n.draw_rect(Rect2(-h * PX, a.maat * PX), Color(0.4, 0.28, 0.18))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(e.naam)
	for j in int(a.maat.y / 1.5):
		var y := -h.y + (j + 0.5) * 1.5
		n.draw_rect(Rect2(-h.x * PX, (y - 0.3) * PX, a.maat.x * PX, 0.6 * PX), Color(0.47, 0.34, 0.22))
		for i in int(a.maat.x / 1.1):
			if rng.randf() < 0.06:
				continue
			var p := Vector2(-h.x + 0.6 + i * 1.1 + rng.randf_range(-0.12, 0.12), y) * PX
			match e.gewas:
				Erven.Gewas.KOOL:
					n.draw_circle(p, 3.6, Color(0.42, 0.64, 0.36))
					n.draw_circle(p, 1.8, Color(0.58, 0.76, 0.48))
				Erven.Gewas.MAIS:
					n.draw_rect(Rect2(p - Vector2(3.4, 1.0), Vector2(6.8, 2.0)), Color(0.36, 0.56, 0.2))
					n.draw_rect(Rect2(p - Vector2(1.0, 3.4), Vector2(2.0, 6.8)), Color(0.42, 0.62, 0.24))
					n.draw_circle(p, 1.3, Color(0.95, 0.8, 0.25))
				_:
					n.draw_circle(p, 3.2, Color(0.98, 0.78, 0.12))
					n.draw_circle(p, 1.5, Color(0.32, 0.2, 0.1))
	n.draw_set_transform(Vector2.ZERO)
	for s: Array in e.hek:
		var p: Vector2 = (s[0] - e.midden) * PX
		var q: Vector2 = (s[1] - e.midden) * PX
		n.draw_line(p + Vector2(3, 3), q + Vector2(3, 3), Color(0, 0, 0, 0.2), 2.5)
		n.draw_line(p, q, Color(0.62, 0.47, 0.3), 1.8)
		n.draw_circle(p, 1.9, Color(0.42, 0.3, 0.2))
		n.draw_circle(q, 1.9, Color(0.42, 0.3, 0.2))
	var font := ThemeDB.fallback_font
	var tekst := "Boerderij " + e.naam
	var plek := (e.wei.pos - e.midden) * PX - Vector2(font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x * 0.5, 0)
	n.draw_string_outline(font, plek, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 7, Color(0.25, 0.14, 0.08, 0.7))
	n.draw_string(font, plek, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.93, 0.7, 0.8))
