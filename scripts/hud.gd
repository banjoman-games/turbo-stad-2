class_name Hud
extends CanvasLayer
## Snelheidsmeter en een korte hint. Wordt later uitgebreid (minikaart, geld, sterren).

var spel: Spel
var _snelheid: Label
var _info: Label


func start(s: Spel) -> void:
	spel = s
	_snelheid = _label(40, Vector2(-24, -24), HORIZONTAL_ALIGNMENT_RIGHT)
	_snelheid.anchor_left = 1.0
	_snelheid.anchor_right = 1.0
	_snelheid.anchor_top = 1.0
	_snelheid.anchor_bottom = 1.0
	_snelheid.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_snelheid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info = _label(18, Vector2(16, 12), HORIZONTAL_ALIGNMENT_LEFT)


func zet_weergave(naam: String) -> void:
	_info.text = "Weergave: %s   (V of Y op controller = wisselen)" % naam


func _process(_dt: float) -> void:
	if spel == null:
		return
	var tekst := "%d km/u" % roundi(spel.auto.km_u())
	if spel.auto.turbo_actief:
		tekst = "TURBO  " + tekst
	_snelheid.text = tekst


func _label(grootte: int, pos: Vector2, uitlijning: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = pos
	l.horizontal_alignment = uitlijning
	l.add_theme_font_size_override("font_size", grootte)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l
