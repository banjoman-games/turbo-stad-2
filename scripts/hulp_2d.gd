class_name Hulp2D
extends Node2D
## Vuilniszakken, bluswater en vlammen van bovenaf (zie Hulp3D).

const PX := Wereld2D.PX

var spel: Spel
var _leeg := true


func start(s: Spel) -> void:
	spel = s
	z_index = 1


func _process(_dt: float) -> void:
	if spel == null:
		return
	var niets := spel.hulp.zakken.is_empty() and spel.hulp.water.is_empty() and spel.knal.brandt() == null and spel.missies.nood.vuren.is_empty() and spel.hulp.vuren.is_empty()
	if not (niets and _leeg):
		queue_redraw()
	_leeg = niets


func _draw() -> void:
	if spel == null:
		return
	for z in spel.hulp.zakken:
		var p := (z.drager.pos + z.drager.vooruit() * 0.5 if z.drager else z.pos) * PX
		draw_circle(p + Vector2(1, 1), 3.4, Color(0, 0, 0, 0.25))
		draw_circle(p, 3.2, Color(0.13, 0.14, 0.17))
		draw_circle(p, 1.0, Color(0.4, 0.42, 0.48))
	var t := Time.get_ticks_msec() * 0.001
	for a: Auto in spel.knal.branden():
		_vlammen((a.pos + a.vooruit() * a.lengte * 0.33) * PX, 1.0 + 0.8 * spel.knal.heet(a), t)
	for v in spel.missies.nood.vuren + spel.hulp.vuren:
		draw_circle(v.pos * PX, 7.5, Color(0.13, 0.14, 0.17))
		_vlammen(v.pos * PX, 0.7 + v.kracht, t)
	for lijn: Array in [spel.hulp.water, spel.hulp.dienst.straal]:
		if lijn.is_empty():
			continue
		var van := Vector2(lijn[0].x, lijn[0].z) * PX
		var naar := Vector2(lijn[1].x, lijn[1].z) * PX
		var opzij := (naar - van).normalized().orthogonal()
		for i in 26:
			var u := fposmod(i / 26.0 + t * 1.3, 1.0)
			draw_circle(van.lerp(naar, u) + opzij * sin(i * 7.0) * (1.0 + u * 3.5), 1.2 + u, Color(0.65, 0.87, 1.0, 0.85))


func _vlammen(p: Vector2, groot: float, t: float) -> void:
	for i in 5:
		var d := Vector2.from_angle(i * TAU / 5.0 + t * 2.0) * (3.0 + sin(t * 13.0 + i * 2.0) * 1.8)
		draw_circle(p + d * groot, (3.4 + sin(t * 17.0 + i) * 0.9) * groot, Color(1.0, 0.45, 0.1, 0.85))
	draw_circle(p, 3.0 * groot, Color(1.0, 0.88, 0.3))
