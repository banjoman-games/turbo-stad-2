class_name Gadgets2D
extends Node2D
## Van bovenaf: de rookwolk, en de parachute met zijn schaduw.

const PX := Wereld2D.PX

var spel: Spel
var _was_leeg := true


func start(s: Spel) -> void:
	spel = s
	z_index = 1


func _process(_dt: float) -> void:
	if spel == null:
		return
	var leeg := spel.gadgets.rook <= 0.0 and spel.gadgets.vuur <= 0.0 and not (spel.te_voet and spel.speler.in_lucht)
	if not leeg or not _was_leeg:
		queue_redraw()
	_was_leeg = leeg


func _draw() -> void:
	if spel == null:
		return
	var g := spel.gadgets
	if g.rook > 0.0:
		var t := Time.get_ticks_msec() * 0.001
		var a := minf(g.rook / 3.0, 1.0) * 0.75
		for i in 11:
			var p := Vector2.from_angle(i * 2.4 + t * 0.15) * sqrt(i / 11.0) * Gadgets.ROOK_STRAAL * 0.8
			draw_circle((g.rook_pos + p) * PX, (24.0 + 5.0 * sin(t + i)), Color(0.8, 0.8, 0.84, a))
	var s := spel.speler
	if g.vuur > 0.0:
		var t := Time.get_ticks_msec() * 0.001
		for i in 34:                               # van ver naar dichtbij, zodat het geel bovenop ligt
			var u := 1.0 - fposmod(i / 34.0 - t * 2.0, 1.0)
			var opzij := sin(i * 7.3) * u * Gadgets.VUUR_BREED * 0.7
			var kleur := Color(1.0, 0.9, 0.35).lerp(Color(1.0, 0.35, 0.05), minf(1.0, u * 1.5))
			draw_circle((s.pos + Vector2.from_angle(s.hoek + opzij) * (0.35 + u * (Gadgets.VUUR_VER - 0.6))) * PX, 1.5 + 6.0 * u, Color(kleur, 0.9 * (1.0 - u * u)))
	if not spel.te_voet or not s.in_lucht:
		return
	var hoog := g.ruimte()
	if hoog < 1.0:
		return
	var plek := s.pos * PX
	var straal := 24.0 if s.parachute else 5.0
	draw_circle(plek + Vector2(1, 1) * minf(hoog, 28.0) * PX * 0.5, straal, Color(0, 0, 0, 0.25))
	if s.parachute:
		var groot := straal * (1.0 + minf(hoog, 40.0) * 0.02)
		var punten := PackedVector2Array()
		for i in 9:
			punten.append(plek + Vector2.from_angle(s.hoek + (i - 0.5) * TAU / 8.0) * groot)
		for i in 8:
			var kleur: Color = Poppetje3D.SCHERM[i % 2]
			draw_colored_polygon(PackedVector2Array([plek, punten[i], punten[i + 1]]), kleur)
		draw_circle(plek, 3.0, Color(0.2, 0.2, 0.25))
