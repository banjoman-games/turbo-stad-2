class_name Hud
extends CanvasLayer
## Snelheidsmeter en een korte hint. Wordt later uitgebreid (minikaart, geld, sterren).

var spel: Spel
var _snelheid: Label
var _info: Label
var _meter: Label
var _melding: Label
var _meter_tijd := 0.0
var _melding_tijd := 0.0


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

	# FPS-meter rechtsboven (F3)
	_meter = _label(16, Vector2(-16, 12), HORIZONTAL_ALIGNMENT_RIGHT)
	_meter.anchor_left = 1.0
	_meter.anchor_right = 1.0
	_meter.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	# Melding in het midden (bv. "Kwaliteit: Hoog")
	_melding = _label(28, Vector2(0, 90), HORIZONTAL_ALIGNMENT_CENTER)
	_melding.anchor_left = 0.5
	_melding.anchor_right = 0.5
	_melding.grow_horizontal = Control.GROW_DIRECTION_BOTH

	Instellingen.veranderd.connect(_werk_meter_bij.bind(true))
	_werk_meter_bij(true)


## Korte melding in beeld die na 2 seconden verdwijnt.
func melding(tekst: String) -> void:
	_melding.text = tekst
	_melding.modulate.a = 1.0
	_melding_tijd = 2.0


func zet_weergave(naam: String) -> void:
	_info.text = "Weergave: %s   (E = in/uitstappen,  V = 2D/3D,  F3 = FPS-meter,  F4 = kwaliteit)" % naam


func _process(dt: float) -> void:
	if spel == null:
		return
	_meter_tijd -= dt
	if _meter_tijd <= 0.0:
		_werk_meter_bij(false)
	if _melding_tijd > 0.0:
		_melding_tijd -= dt
		_melding.modulate.a = clampf(_melding_tijd / 0.5, 0.0, 1.0)
	var tekst := "%d km/u" % roundi(spel.auto.km_u())
	if spel.te_voet:
		var a := spel.instap_auto()
		if a:
			tekst = "E = instappen" if a.van_speler else "E = %s stelen" % a.naam()
		else:
			tekst = spel.speler.naam
	elif spel.auto.turbo_actief:
		tekst = "TURBO  " + tekst
	if spel.in_bosje:
		tekst = "Verstopt!   " + tekst
	_snelheid.text = tekst


func _werk_meter_bij(_meteen: bool) -> void:
	_meter_tijd = 0.25
	_meter.visible = Instellingen.toon_fps
	if not _meter.visible:
		return
	var fps := Engine.get_frames_per_second()
	_meter.text = "%d FPS  (%.1f ms)\nGeheugen: %.0f MB\nVideo: %.0f MB\nTekenopdrachten: %d\nKwaliteit: %s" % [
		fps, 1000.0 / maxf(fps, 1.0),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Instellingen.naam()]
	_meter.add_theme_color_override("font_color",
		Color(0.5, 1, 0.5) if fps >= 55 else (Color(1, 0.9, 0.3) if fps >= 30 else Color(1, 0.4, 0.4)))


func _label(grootte: int, pos: Vector2, uitlijning: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = pos
	l.horizontal_alignment = uitlijning
	l.add_theme_font_size_override("font_size", grootte)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l
