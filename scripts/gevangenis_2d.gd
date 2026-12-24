class_name Gevangenis2D
extends Node2D
## Hetzelfde van bovenaf: tralies als streepjes, en de naam.

var spel: Spel
var _was := 0.0
var _licht := false                      ## de kegels van de bewakers staan nog op het beeld


func start(s: Spel) -> void:
	spel = s


func _process(_dt: float) -> void:
	if spel == null:
		return
	visible = spel.speler_pos().distance_to(Gevangenis.MIDDEN) < 180.0
	var som := 0.0
	for d in spel.gevangenis.deuren:
		som += d.open
	if visible and (som != _was or spel.gevangenis.zit or _licht):
		_licht = spel.gevangenis.zit
		_was = som
		queue_redraw()


func _draw() -> void:
	if spel == null:
		return
	var px := Wereld2D.PX
	var wacht := spel.gevangenis.bewakers
	if spel.gevangenis.zit:
		for i in wacht.mensen.size():
			var p := wacht.kegel(i)
			for k in range(1, p.size() - 1):
				if absf((p[k] - p[0]).cross(p[k + 1] - p[0])) > 0.02:
					draw_colored_polygon(PackedVector2Array([p[0] * px, p[k] * px, p[k + 1] * px]), wacht.kleur(i))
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
