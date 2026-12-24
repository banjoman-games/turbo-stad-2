class_name Kazerne2D
extends Node2D
## De kazerne van bovenaf: het dak ligt over de wagens heen en verdwijnt als je binnen bent.

const PX := Wereld2D.PX

var spel: Spel
var _dak := Node2D.new()
var _was := -1.0


func start(s: Spel) -> void:
	spel = s
	position = Kazerne.MIDDEN * PX
	rotation = Kazerne.HOEK
	_dak.z_index = 1
	_dak.draw.connect(_teken_dak)
	add_child(_dak)


func _process(dt: float) -> void:
	if spel == null:
		return
	visible = spel.speler_pos().distance_to(Kazerne.MIDDEN) < 180.0
	if not visible:
		return
	var h := spel.speler.hoogte if spel.te_voet else spel.auto.hoogte
	var binnen := Kazerne.binnen(spel.speler_pos(), h)
	_dak.modulate.a = move_toward(_dak.modulate.a, 0.0 if binnen else 1.0, dt * 4.0)
	var som := 0.0
	for d in spel.gebouwen.kazerne.deuren:
		som += d.open
	if som != _was:
		_was = som
		queue_redraw()


## De vloer met de strepen, de kastjes en de deuren.
func _draw() -> void:
	if spel == null:
		return
	var hal := Kazerne.HAL
	var geel := Color(0.95, 0.78, 0.1)
	for x in Kazerne.DEUR_X:
		for kant: float in [-1.0, 1.0]:
			draw_line(Vector2(x + kant * 1.75, -7.4) * PX, Vector2(x + kant * 1.75, 3.0) * PX, geel, 1.5)
	for i in 8:
		var p := Vector2(hal.position.x + 0.83 + i * 1.02, hal.position.y + Kazerne.MUUR)
		draw_rect(Rect2(p * PX, Vector2(0.94, 0.55) * PX), Color(0.3, 0.33, 0.38))
		draw_circle((p + Vector2(0.47, 0.3)) * PX, 2.0, geel if i % 3 else Color(0.8, 0.13, 0.08))
	for i in Kazerne.DEUR_X.size():
		var dicht := 1.0 - spel.gebouwen.kazerne.deuren[i].open
		if dicht > 0.02:                                   # hij rolt op, dus de streep wordt dunner
			var y := hal.end.y - Kazerne.MUUR * 0.5
			draw_line(Vector2(Kazerne.DEUR_X[i] - 2.2, y) * PX, Vector2(Kazerne.DEUR_X[i] + 2.2, y) * PX, Color(0.9, 0.9, 0.92), 3.5 * dicht)


func _teken_dak() -> void:
	var r := Kazerne.HAL.grow(0.25)
	_dak.draw_rect(Rect2(r.position * PX, r.size * PX), Color(0.52, 0.5, 0.47))
	r = r.grow(-0.35)
	_dak.draw_rect(Rect2(r.position * PX, r.size * PX), Color(0.76, 0.74, 0.7))
	_dak.draw_rect(Rect2(Vector2(-1.6, -7.6) * PX, Vector2(1.6, 1.6) * PX), Color(0.6, 0.62, 0.65))
	var font := ThemeDB.fallback_font
	var tekst := "BRANDWEER"
	var breed := font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var p := Vector2(r.get_center().x * PX - breed * 0.5, 0.0)
	_dak.draw_string_outline(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.45, 0.05, 0.03))
	_dak.draw_string(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.95, 0.85))
