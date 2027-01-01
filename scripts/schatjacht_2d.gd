class_name Schatjacht2D
extends Node2D
## De schatjacht van bovenaf: fles, kuilen, kist en de hoed van Kapitein Houtje.

const PX := Wereld2D.PX

var spel: Spel
var _boven := Node2D.new()
var _tijd := 0.0


func _ready() -> void:
	_boven.z_index = 2
	_boven.draw.connect(_teken_boven)
	add_child(_boven)


func _process(dt: float) -> void:
	_tijd += dt
	var j := spel.schatjacht
	var was := visible
	visible = j.fase == Schatjacht.Fase.ZOEK or j.baas.v != null or not j.kuilen.is_empty()
	if visible or was:
		queue_redraw()
		_boven.queue_redraw()


func _draw() -> void:
	for k: Array in spel.schatjacht.kuilen:
		var p: Vector2 = k[0] * PX
		var r: float = 7.0 + 2.5 * k[2]
		Voetgangers2D.rondje(self, p, r, Color(0.42, 0.28, 0.16))
		Voetgangers2D.rondje(self, p, r * 0.7, Color(0.13, 0.08, 0.05))
		if k[2] >= 3:
			draw_rect(Rect2(p - Vector2(6, 4), Vector2(12, 8)), Color(0.45, 0.27, 0.12))
			draw_rect(Rect2(p - Vector2(4.5, 2.5), Vector2(9, 5)), Color(1.0, 0.8, 0.2))


func _teken_boven() -> void:
	var j := spel.schatjacht
	if j.fase == Schatjacht.Fase.ZOEK:
		var q := j.plekken[j.stuk]
		var p := Vector2(q.x, q.y) * PX
		Voetgangers2D.rondje(_boven, p, 9.0 + 2.0 * sin(_tijd * 4.0), Color(1.0, 0.9, 0.3, 0.35))
		_boven.draw_line(p - Vector2(5, 0), p + Vector2(4, 0), Color(0.2, 0.6, 0.4), 5.0)
		_boven.draw_line(p - Vector2(3, 0), p + Vector2(1, 0), Color(0.95, 0.87, 0.68), 4.0)
		_boven.draw_line(p + Vector2(4, 0), p + Vector2(7, 0), Color(0.6, 0.42, 0.25), 2.0)
	var v := j.baas.v
	if v and v.staat == Voetganger.Staat.WACHT:
		var opzij := Vector2.from_angle(v.hoek).orthogonal() * 3.5
		_boven.draw_line(v.pos * PX - opzij, v.pos * PX + opzij, Color(0.1, 0.1, 0.13), 4.0)
		_boven.draw_circle(v.pos * PX + Vector2.from_angle(v.hoek) * 1.5, 0.8, Color.WHITE)
	if j.vast():
		var s := spel.speler
		var n := Vector2.from_angle(s.hoek)
		_boven.draw_line((s.pos * PX) + n * 3.0, (s.pos * PX) + n * (8.0 + 2.0 * sin(j.graaft * 14.0)), Color(0.7, 0.55, 0.35), 1.6)
