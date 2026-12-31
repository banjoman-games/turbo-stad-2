class_name Bezorg2D
extends Node2D
## Van bovenaf: de doos in je armen en het meubel dat je in elkaar zet (Bezorgdienst).

const PX := Wereld2D.PX

var spel: Spel
var _was_leeg := true


func start(s: Spel) -> void:
	spel = s
	z_index = 1


func _process(_dt: float) -> void:
	if spel == null:
		return
	var leeg := spel.speler.draagt == 0 and spel.bezorgdienst.werkstuk.is_empty()
	if not leeg or not _was_leeg:
		queue_redraw()
	_was_leeg = leeg


func _draw() -> void:
	if spel == null:
		return
	var w := spel.bezorgdienst.werkstuk
	if not w.is_empty():
		var delen := Meubels.delen(w[0], Vector2.ZERO, 0.0)
		var n := ceili(delen.size() * float(w[4]))
		_teken(delen.slice(0, n) if n > 0 else Bezorg3D.doos(), w[1], w[2])
	var s := spel.speler
	if spel.bezorgdienst.draagt() > 0 and spel.te_voet:
		_teken(Bezorg3D.doos(), s.pos + s.vooruit() * 0.52, s.hoek)


func _teken(delen: Array, p: Vector2, hoek: float) -> void:
	for d: Binnen.Ding in delen:
		draw_set_transform((p + d.pos.rotated(hoek)) * PX, hoek + d.hoek)
		if d.rond:
			draw_circle(Vector2.ZERO, d.maat.x * 0.5 * PX, d.kleur)
		else:
			draw_rect(Rect2(-d.maat * 0.5 * PX, d.maat * PX), d.kleur)
	draw_set_transform(Vector2.ZERO)
