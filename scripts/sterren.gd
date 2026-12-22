class_name Sterren
extends Control
## De sterren rechtsboven. Zoekt de politie je nog, dan knipperen ze.

var spel: Spel
var _tijd := 0.0


func start(s: Spel) -> void:
	spel = s
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	offset_left = -90.0
	offset_right = 90.0
	offset_top = 46.0
	offset_bottom = 100.0


func _process(dt: float) -> void:
	if spel == null:
		return
	visible = spel.politie.sterren() > 0
	if visible:
		_tijd += dt
		queue_redraw()


func _draw() -> void:
	var p := spel.politie
	var n := p.sterren()
	var knipper := not p.gezien and fmod(_tijd, 0.6) < 0.3
	for i in Politie.MAX_STERREN:
		var punten := PackedVector2Array()
		for k in 10:
			punten.append(Vector2(18 + i * 36, 16) + Vector2.from_angle(-PI / 2 + k * PI / 5) * (15.0 if k % 2 == 0 else 6.5))
		var kleur := Color(0, 0, 0, 0.35)
		if i < n:
			kleur = Color(1, 1, 1, 0.35) if knipper else Color(1.0, 0.82, 0.1)
		draw_colored_polygon(punten, kleur)
		punten.append(punten[0])
		draw_polyline(punten, Color.BLACK, 1.5, true)
	if not p.gezien:
		# Balkje: hoe lang moet je nog uit het zicht blijven?
		var over := 1.0 - clampf(p.kwijt / p.zoek_tijd(), 0.0, 1.0)
		draw_rect(Rect2(0, 38, 180, 7), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(1, 39, 178 * over, 5), Color(0.4, 0.7, 1.0))
