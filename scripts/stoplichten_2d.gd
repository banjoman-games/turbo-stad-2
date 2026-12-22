class_name Stoplichten2D
extends Node2D
## Stoplichten van bovenaf: een stopstreep op de weg en een kastje met de brandende lamp ernaast.
## Wordt alleen opnieuw getekend als er ergens een licht verspringt.

const PX := Wereld2D.PX

var spel: Spel
var _stand := -1


func start(s: Spel) -> void:
	spel = s


func _process(_dt: float) -> void:
	if spel and spel.stoplichten.stand() != _stand:
		_stand = spel.stoplichten.stand()
		queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	for l in spel.stoplichten.lichten:
		draw_set_transform(l.streep * PX, l.hoek)
		draw_rect(Rect2(-1.75, -l.breedte * 0.5 * PX + 3.0, 3.5, l.breedte * PX - 6.0), Color(0.92, 0.92, 0.88))
		draw_set_transform(l.pos * PX, l.hoek)
		draw_rect(Rect2(-9, -4, 18, 8), Color(0.1, 0.1, 0.12))
		match spel.stoplichten.kleur(l.pad):
			Stoplichten.Kleur.ROOD: draw_circle(Vector2(5.5, 0), 3.0, Color(1.0, 0.15, 0.1))
			Stoplichten.Kleur.ORANJE: draw_circle(Vector2(0, 0), 3.0, Color(1.0, 0.65, 0.05))
			Stoplichten.Kleur.GROEN: draw_circle(Vector2(-5.5, 0), 3.0, Color(0.15, 1.0, 0.3))
	draw_set_transform(Vector2.ZERO)
