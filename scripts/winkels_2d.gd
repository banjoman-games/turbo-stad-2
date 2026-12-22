class_name Winkels2D
extends Node2D
## Winkeldeuren en briefjes geld van bovenaf.

const PX := Wereld2D.PX

var spel: Spel
var focus := Vector2.ZERO
var bereik := 100.0
var _stand := -1
var _getekend := Vector2.INF        ## waar de camera was bij het tekenen


func start(s: Spel) -> void:
	spel = s
	spel.bezit.veranderd.connect(queue_redraw)


func _process(_dt: float) -> void:
	# Alleen tekenen wat (bijna) in beeld is, en pas opnieuw als de camera een eind verder is.
	if spel and (_stand != spel.winkels.stand or focus.distance_to(_getekend) > 15.0):
		_stand = spel.winkels.stand
		_getekend = focus
		queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	for b in spel.winkels.briefjes:
		if b.weg <= 0.0 and b.pos.distance_to(focus) < bereik + 20.0:
			draw_set_transform(b.pos * PX, b.pos.x)
			draw_rect(Rect2(-6, -3.4, 12, 6.8), Color(0.75, 0.95, 0.7))
			draw_rect(Rect2(-5.2, -2.6, 10.4, 5.2), Color(0.12, 0.62, 0.25))
			draw_circle(Vector2.ZERO, 1.7, Color(0.75, 0.95, 0.7))
	draw_set_transform(Vector2.ZERO)
	var font := ThemeDB.fallback_font
	for w in spel.winkels.winkels:
		if w.pos.distance_to(focus) > bereik + 30.0:
			continue
		draw_arc(w.pos * PX, 11.0, 0.0, TAU, 24, w.kleur.lightened(0.3), 2.5)
		var breed := font.get_string_size(w.naam, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var p := w.pos * PX + Vector2(-breed * 0.5, 28)
		draw_string_outline(font, p, w.naam, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, w.kleur.darkened(0.4))
		draw_string(font, p, w.naam, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
