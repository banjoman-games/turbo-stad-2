class_name Gevangenis2D
extends Node2D
## Hetzelfde van bovenaf: tralies als streepjes, en de naam.

var spel: Spel
var _was := 0.0


func start(s: Spel) -> void:
	spel = s


func _process(_dt: float) -> void:
	if spel == null:
		return
	visible = spel.speler_pos().distance_to(Gevangenis.MIDDEN) < 180.0
	var som := 0.0
	for d in spel.gevangenis.deuren:
		som += d.open
	if visible and som != _was:
		_was = som
		queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	var px := Wereld2D.PX
	for d in spel.gevangenis.deuren:
		var links := (d.laag.pos + Vector2(d.open * 0.92 - 0.5, 0) * Vector2(d.laag.maat.x, 0)) * px
		var breed := d.laag.maat.x * px
		draw_line(links, links + Vector2(breed, 0), Color(0.16, 0.17, 0.2), 2.5)
		var n := roundi(d.laag.maat.x / 0.4)
		for i in n + 1:
			draw_circle(links + Vector2(breed * i / n, 0), 2.2, Color(0.4, 0.42, 0.47))
	var font := ThemeDB.fallback_font
	var tekst := "GEVANGENIS De Kromme Tralie"
	var p := Gevangenis.plek(Vector2(0, Gevangenis.MAAT.y * 0.5 + 3.0)) * px - Vector2(font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x * 0.5, 0)
	draw_string_outline(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0.1, 0.1, 0.12))
	draw_string(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.9, 0.6))
