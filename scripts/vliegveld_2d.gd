class_name Vliegveld2D
extends Node2D
## De startbaan van bovenaf. Wordt één keer getekend; Godot bewaart de tekening.

const PX := Wereld2D.PX

var hekken: Hekken
var _poort := Line2D.new()


func _ready() -> void:
	var half := Vector2(0, Hekken.POORT_BREED * 0.5 * PX)
	_poort.points = [Hekken.POORT * PX - half, Hekken.POORT * PX + half]
	_poort.width = 3.0
	_poort.default_color = Color(0.95, 0.7, 0.15)
	add_child(_poort)


func _process(_dt: float) -> void:
	_poort.position.y = hekken.open * Hekken.POORT_BREED * PX * 0.95


func _draw() -> void:
	var lijst := Vliegveld.vlakken() + Vliegveld.heli_vlakken(Haven.HELI)
	for land in VerreLanden.LANDEN:
		lijst.append_array(VerreLanden.vlakken(land))
	lijst.sort_custom(func(a, b): return a[2] < b[2])
	for v in lijst:
		var r: Rect2 = v[0]
		draw_rect(Rect2(r.position * PX, r.size * PX), v[1])
	for l: Array in hekken.lijnen:                   # het hek: draad met palen, en een schaduwlijn
		var a: Vector2 = l[0] * PX
		var b: Vector2 = l[1] * PX
		draw_line(a + Vector2(5, 5), b + Vector2(5, 5), Color(0, 0, 0, 0.18), 3.0)
		draw_line(a, b, Color(0.62, 0.65, 0.68), 2.0)
		var n := ceili(a.distance_to(b) / (4.0 * PX))
		for i in n + 1:
			draw_circle(a.lerp(b, float(i) / n), 2.6, Color(0.36, 0.39, 0.42))
	_naam("Vliegveld Havermouth", Vliegveld.TERMINAL)
	for land in VerreLanden.LANDEN:
		var p := VerreLanden.plek(land, VerreLanden.TERMINAL)
		_naam(VerreLanden.naam(p), p)


func _naam(tekst: String, p: Vector2) -> void:
	var font := ThemeDB.fallback_font
	draw_set_transform(p * PX, -PI * 0.5)
	var breed := font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	draw_string_outline(font, Vector2(-breed * 0.5, 16), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 12, Color(0.1, 0.25, 0.45))
	draw_string(font, Vector2(-breed * 0.5, 16), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1.0, 0.95, 0.75))
