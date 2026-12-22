class_name Reisscherm
extends CanvasLayer
## De vlucht naar een ver land: een vliegtuig boven de wolken en een praatje van de piloot.
## Halverwege, als het beeld helemaal bedekt is, zet Spel.reis() je in het andere land.

const DUUR := 6.0
const FADE := 0.5
const PRAATJES := [
	"\"Hier spreekt uw piloot. Weet iemand waar de landkaart ligt?\"",
	"\"Links ziet u een wolk. Rechts ook.\"",
	"\"Vandaag eten we kip of vis. De kip is op. De vis ook.\"",
	"\"Mocht u een parachute zien: die is van mij.\"",
	"\"We vliegen op tien kilometer hoogte. Niet uitstappen, graag.\"",
]

var spel: Spel
var _doek := Control.new()
var _tijd := -1.0                   ## < 0: er is geen vlucht
var _land := 0
var _is_er := false
var _praatje := 0


func start(s: Spel) -> void:
	spel = s
	layer = 16
	visible = false
	add_child(_doek)
	_doek.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_doek.draw.connect(_teken)


func vertrek(land: int) -> void:
	_land = land
	_tijd = 0.0
	_is_er = false
	_praatje = (_praatje + randi_range(1, PRAATJES.size() - 1)) % PRAATJES.size()
	spel.bediening = false
	_doek.modulate.a = 0.0
	visible = true


func _process(dt: float) -> void:
	if _tijd < 0.0:
		return
	_tijd += minf(dt, 0.1)
	_doek.modulate.a = minf(clampf(_tijd / FADE, 0.0, 1.0), clampf((DUUR - _tijd) / FADE, 0.0, 1.0))
	_doek.queue_redraw()
	if not _is_er and _tijd > FADE * 2.0:
		_is_er = true
		spel.reis(_land)
	if _tijd >= DUUR:
		_tijd = -1.0
		visible = false
		spel.bediening = true
		spel.melding.emit("Welkom in %s!" % VerreLanden.NAMEN[_land] if _land > 0 else "Weer thuis!")


## Onderweg doen de toetsen niets.
func _input(event: InputEvent) -> void:
	if _tijd >= 0.0 and (event is InputEventKey or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()


func _teken() -> void:
	var m := _doek.size
	for i in 12:                          # de lucht: van donker- naar lichtblauw
		_doek.draw_rect(Rect2(0, m.y * i / 12.0, m.x, m.y / 12.0 + 1.0), Color(0.2, 0.42, 0.8).lerp(Color(0.72, 0.86, 0.97), i / 11.0))
	for i in 14:                          # wolken op drie afstanden
		var diep := 1.0 + i % 3
		var x := fposmod(i * 317.0 - _tijd * 90.0 * diep, m.x + 400.0) - 200.0
		if _land == VerreLanden.Land.THUIS:
			x = m.x - x
		var y := m.y * (0.5 + 0.13 * diep) + (i * 53 % 60)
		for k in 5:
			_doek.draw_circle(Vector2(x + (k - 2) * 34.0 * diep * 0.6, y - (18.0 if k % 2 else 0.0) * diep * 0.5), (24.0 + 7.0 * (k % 3)) * diep * 0.62, Color(1, 1, 1, 0.55 + 0.12 * diep))
	_vliegtuig(Vector2(m.x * (0.3 + 0.4 * _tijd / DUUR if _land > 0 else 0.7 - 0.4 * _tijd / DUUR), m.y * 0.4 + sin(_tijd * 1.6) * 8.0), 1.0 if _land > 0 else -1.0)
	_tekst("Naar %s" % VerreLanden.NAMEN[_land], m.y * 0.14, 46, Color(1.0, 0.85, 0.2))
	_tekst(PRAATJES[_praatje], m.y * 0.9, 24, Color.WHITE)


func _vliegtuig(p: Vector2, kant: float) -> void:
	_doek.draw_set_transform(p, sin(_tijd * 0.9) * 0.03 - 0.05 * kant, Vector2(kant, 1.0) * 1.3)
	var wit := Color(0.96, 0.96, 0.98)
	var blauw := Color(0.1, 0.45, 0.55)
	_doek.draw_colored_polygon([Vector2(-128, -8), Vector2(-150, -58), Vector2(-122, -58), Vector2(-84, -14)], blauw)
	_doek.draw_colored_polygon([Vector2(-140, 2), Vector2(-120, -18), Vector2(90, -20), Vector2(122, -8), Vector2(134, 4), Vector2(118, 15), Vector2(-60, 18)], wit)
	_doek.draw_colored_polygon([Vector2(-139, 3), Vector2(134, 4), Vector2(118, 15), Vector2(-60, 18)], blauw)
	_doek.draw_colored_polygon([Vector2(98, -17), Vector2(114, -11), Vector2(118, -5), Vector2(98, -5)], Color(0.2, 0.3, 0.4))
	for i in 11:
		_doek.draw_circle(Vector2(-92 + i * 16, -7), 3.6, Color(0.25, 0.4, 0.55))
	_doek.draw_colored_polygon([Vector2(-34, 6), Vector2(22, 6), Vector2(-46, 62), Vector2(-68, 62)], Color(0.78, 0.8, 0.84))
	_doek.draw_rect(Rect2(-26, 26, 34, 13), Color(0.6, 0.63, 0.68))
	_doek.draw_colored_polygon([Vector2(-126, -2), Vector2(-100, -2), Vector2(-132, 18), Vector2(-146, 18)], Color(0.78, 0.8, 0.84))
	_doek.draw_set_transform(Vector2.ZERO)


func _tekst(tekst: String, y: float, grootte: int, kleur: Color) -> void:
	var font := ThemeDB.fallback_font
	var p := Vector2(0, y)
	_doek.draw_string_outline(font, p, tekst, HORIZONTAL_ALIGNMENT_CENTER, _doek.size.x, grootte, 8, Color(0.05, 0.1, 0.25))
	_doek.draw_string(font, p, tekst, HORIZONTAL_ALIGNMENT_CENTER, _doek.size.x, grootte, kleur)
