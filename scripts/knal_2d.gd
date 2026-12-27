class_name Knal2D
extends Node2D
## De ontploffing van bovenaf: vuurbal, luchtstoot, brokjes en rook (zie Knal3D).

const DUUR := 1.8
const PX := Wereld2D.PX

var _tijd := DUUR


func start(spel: Spel) -> void:
	z_index = 2
	spel.ontploft.connect(func(p: Vector2, _hoogte: float):
		position = p * PX
		_tijd = 0.0)


func _process(dt: float) -> void:
	if _tijd < DUUR:
		_tijd += dt
		queue_redraw()


func _draw() -> void:
	if _tijd >= DUUR:
		return
	var u := _tijd / DUUR
	for i in 9:                                    # rook
		var r := Vector2.from_angle(i * 2.4) * (12.0 + 34.0 * sqrt(u)) * (0.5 + 0.5 * sin(i * 5.0))
		draw_circle(r, 14.0 + 16.0 * u, Color(0.25, 0.25, 0.27, 0.5 * (1.0 - u)))
	for i in 16:                                   # brokjes
		var r := Vector2.from_angle(i * TAU / 16.0 + sin(i * 9.0)) * (50.0 + 40.0 * sin(i * 3.0)) * minf(1.0, u * 1.8)
		draw_circle(r, 1.8, Color(0.12, 0.1, 0.1, 1.0 - u))
	var v := _tijd / 0.6
	if v < 1.0:
		draw_circle(Vector2.ZERO, 14.0 + 30.0 * sqrt(v), Color(1.0, 0.45, 0.1, 0.9 * (1.0 - v)))
		draw_circle(Vector2.ZERO, 10.0 + 16.0 * sqrt(v), Color(1.0, 0.9, 0.4, 1.0 - v))
		draw_arc(Vector2.ZERO, 20.0 + 80.0 * v, 0.0, TAU, 40, Color(1, 1, 1, 0.6 * (1.0 - v)), 3.0)
