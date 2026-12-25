class_name Doel2D
extends Node2D
## De plek waar je voor de missie heen moet: een kloppende ring.

var spel: Spel


func start(s: Spel) -> void:
	spel = s


func _process(_dt: float) -> void:
	var s := spel.missies.stap() if spel else {}
	var p := spel.missies.wijs() if spel else Vector2.INF
	visible = not s.is_empty() and p != Vector2.INF
	if visible:
		position = p * Wereld2D.PX
		queue_redraw()


func _draw() -> void:
	var r: float = (1.6 if spel.missies.boef else spel.missies.stap().get("straal", 6.0) * 0.6) * Wereld2D.PX
	var klop := 1.0 + 0.1 * sin(Time.get_ticks_msec() * 0.006)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.8, 0.1, 0.25))
	draw_arc(Vector2.ZERO, r * klop, 0.0, TAU, 32, Color(1.0, 0.8, 0.1), 5.0)
