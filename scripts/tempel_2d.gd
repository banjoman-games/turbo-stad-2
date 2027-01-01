class_name Tempel2D
extends Node2D
## De geheime tempel van bovenaf, en de graffiti: op de stoep voor de muur, want een muur zie je van boven niet.

const PX := Wereld2D.PX

var spel: Spel


func _ready() -> void:
	spel.tempel.code_veranderd.connect(queue_redraw)


## Alles staat stil: een keer tekenen is genoeg.
func _draw() -> void:
	var m := Tempel.MIDDEN * PX
	var s := Tempel.STEEN
	for i in Tempel.TREDEN.size():
		var half: float = Tempel.TREDEN[i][0] * PX
		draw_rect(Rect2(m + Vector2(5, 5) - Vector2(half, half), Vector2(half, half) * 2.0), Color(0, 0, 0, 0.25))
		draw_rect(Rect2(m - Vector2(half, half), Vector2(half, half) * 2.0), s.lightened(0.07 * i))
		draw_rect(Rect2(m - Vector2(half, half), Vector2(half, half) * 2.0), s.darkened(0.3), false, 2.0)
		for k in 4:
			draw_rect(Rect2(m + Vector2(-half + k * half * 0.5 + 6, half - 9 - 3 * (k % 2)), Vector2(8, 8)), Tempel.MOS)
	draw_rect(Rect2(m + Vector2(-12, 76), Vector2(24, 8)), s.darkened(0.5))
	for i in 4:
		draw_rect(Rect2(m + Vector2(-9 + i * 5, 79), Vector2(3, 4)), Tempel.GOUD)
	for k: float in [-1.0, 1.0]:
		draw_rect(Rect2(m + Vector2(k * 34 - 7, 89), Vector2(14, 14)), s.darkened(0.2))
		draw_circle(m + Vector2(k * 34, 96), 5.0, s.lightened(0.15))
	for i in spel.tempel.muren.size():
		_graffiti(spel.tempel.muren[i], Tempel3D.KLEUREN[i % Tempel3D.KLEUREN.size()])
	draw_set_transform(Vector2.ZERO)


func _graffiti(g: Tempel.Muur, kleur: Color) -> void:
	var hoek := g.naar.angle() - PI * 0.5       # lezen met je rug naar de straat
	if cos(hoek) < -0.01:
		hoek += PI                              # nooit op zijn kop
	draw_set_transform((g.pos + g.naar * 2.0) * PX, hoek)
	draw_rect(Rect2(-36, -15, 72, 30), Color(0.74, 0.72, 0.68, 0.9))
	var f := ThemeDB.fallback_font
	if g.tekst == "":
		draw_line(Vector2(-25, 11), Vector2(-22, -3), Color(0.55, 0.32, 0.15), 3.0)
		for k in 5:
			draw_line(Vector2(-22, -3), Vector2(-22, -3) + Vector2.from_angle(PI + k * PI * 0.25) * Vector2(10, 7), Color(0.15, 0.65, 0.25), 2.5)
		draw_string_outline(f, Vector2(-14, 8), spel.tempel.code, HORIZONTAL_ALIGNMENT_CENTER, 48, 19, 4, Color(0.12, 0.08, 0.16))
		draw_string(f, Vector2(-14, 8), spel.tempel.code, HORIZONTAL_ALIGNMENT_CENTER, 48, 19, kleur)
		return
	for i in 2:
		draw_string_outline(f, Vector2(-36, -2 + i * 11), g.tekst.get_slice("\n", i), HORIZONTAL_ALIGNMENT_CENTER, 72, 8, 3, Color(0.12, 0.08, 0.16))
		draw_string(f, Vector2(-36, -2 + i * 11), g.tekst.get_slice("\n", i), HORIZONTAL_ALIGNMENT_CENTER, 72, 8, kleur)
