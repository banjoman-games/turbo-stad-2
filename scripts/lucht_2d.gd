class_name Lucht2D
extends Node2D
## Van bovenaf: de parachutes van de passagiers (Luchtverkeer.springers).

var spel: Spel
var _leeg := true


func start(s: Spel) -> void:
	spel = s
	z_index = 2


func _process(_dt: float) -> void:
	if spel == null or (spel.lucht.springers.is_empty() and _leeg):
		return
	_leeg = spel.lucht.springers.is_empty()
	queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	for s in spel.lucht.springers:
		var r := 15.0 + clampf(s.hoogte, 0.0, 80.0) * 0.15
		draw_circle(s.pos * Wereld2D.PX, r, s.kleur)
		for i in 4:
			var kant := Vector2.from_angle(i * PI * 0.25) * r
			draw_line(s.pos * Wereld2D.PX - kant, s.pos * Wereld2D.PX + kant, Color(1, 1, 1, 0.8), 2.0)
