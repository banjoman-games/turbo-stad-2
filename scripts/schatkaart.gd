class_name Schatkaart
extends CanvasLayer
## De schatkaart van Zwartneus in beeld: links de vier stukken, rechts het raadsel en de tips. Het spel staat stil.
## Het is een stuk van de echte kaart rond het kruis; het kruis staat precies waar de vier stukken bij elkaar komen.

const VAK := Rect2(60, 70, 580, 580)        ## de kaart (scherm van 1280 x 720 punten)
const PAPIER := Color(0.93, 0.83, 0.62)
const INKT := Color(0.28, 0.16, 0.07)
const TANDEN := 12                          ## hoekjes in een scheur

var spel: Spel
var _hud: Hud
var _sinds := 0.0
var _arm := false                           ## te weinig geld voor een tip
var _doek := Control.new()
var _vormen: Array[PackedVector2Array] = []      ## de vier stukken, 0..1


func start(s: Spel, hud: Hud) -> void:
	spel = s
	_hud = hud
	layer = 16
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	add_child(_doek)
	_doek.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_doek.draw.connect(_teken)
	_scheur()
	spel.schatjacht.kaart_in.connect(open)


func open() -> void:
	_sinds = 0.0
	_arm = false
	visible = true
	get_tree().paused = true


func _sluit() -> void:
	visible = false
	for actie in InputMap.get_actions():       # wie de knop nog vasthoudt, doet anders meteen iets in het spel
		if Input.is_action_pressed(actie):
			Input.action_release(actie)
	get_tree().paused = false


## De scheuren: buurstukken delen dezelfde rand, dus ze passen precies.
func _scheur() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 107
	var armen: Array[PackedVector2Array] = []
	for naar: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:      # van het midden naar de rand
		var a := PackedVector2Array()
		for i in TANDEN + 1:
			var opzij := 0.0 if i == 0 or i == TANDEN else rng.randf_range(-0.022, 0.022)
			a.append(Vector2(0.5, 0.5) + naar * 0.5 * i / TANDEN + naar.orthogonal() * opzij)
		armen.append(a)
	var hoeken := [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)]
	for i in 4:
		var vorm := armen[i].duplicate()
		vorm.append(hoeken[i])
		var terug := armen[(i + 1) % 4].duplicate()
		terug.reverse()
		terug.remove_at(TANDEN)                 # het midden staat er al in
		vorm.append_array(terug)
		_vormen.append(vorm)


func _process(dt: float) -> void:
	if visible:
		_sinds += dt
		_doek.queue_redraw()


## Zolang dit scherm er is, krijgt het spel geen toetsen.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		return
	if event is InputEventMouseButton and Instellingen.met_controller:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or _sinds < 0.3:
		return
	var knop: int = event.button_index if event is InputEventJoypadButton else -1
	if event.is_action("pauze") or event.is_action("ui_cancel") or event.is_action("kaart") or knop == JOY_BUTTON_B:
		_sluit()
	elif event.is_action("ui_accept") or event.is_action("in_uitstappen") or knop == JOY_BUTTON_A:
		if spel.schatjacht.tips_over() == 0:
			_sluit()
		else:
			_arm = not spel.schatjacht.koop_tip()


# ---------------------------------------------------------------- tekenen (in punten van 1280 x 720)

func _teken() -> void:
	var j := spel.schatjacht
	_doek.draw_set_transform(Vector2.ZERO, 0.0, _doek.size / Vector2(1280, 720))
	_doek.draw_rect(Rect2(0, 0, 1280, 720), Color(0.2, 0.12, 0.07))
	for i in 9:                                 # een houten tafel
		_doek.draw_rect(Rect2(0, i * 80 + 2, 1280, 76), Color(0.33, 0.2, 0.11).lightened(0.03 * (i * 5 % 3)))
	var plaat := _hud.kaart(0).get_texture()
	for i in 4:
		_teken_stuk(i, i < j.stuk, plaat)
	if j.stuk == 4:
		_teken_kruis(VAK.get_center())
	_doek.draw_rect(Rect2(690, 70, 530, 580), PAPIER.darkened(0.25))
	_doek.draw_rect(Rect2(696, 76, 518, 568), PAPIER)
	var y := 130.0
	_tekst("De kaart van Zwartneus", y, 34)
	y += 55.0
	if j.fase == Schatjacht.Fase.ZOEK:
		var r: Dictionary = Schatjacht.RAADSELS[j.stuk]
		_tekst("Stuk %d ligt op %s:" % [j.stuk + 1, r.eiland], y, 22)
		y += 48.0
		for regel in (r.tekst as String).split("\n"):
			_tekst(regel, y, 27)
			y += 37.0
		y += 20.0
		for i in j.tips:
			y = _blok("Tip: " + r.tips[i], y, 21, Color(0.1, 0.35, 0.15))
	elif j.fase == Schatjacht.Fase.GRAAF:
		y = _blok("De kaart is heel! Het kruis staat ergens op het grote eiland.", y, 25, INKT)
		y = _blok("Kijk goed naar de wegen en de kust, en zoek dezelfde plek op de grote kaart (M). Het noorden is boven.", y + 12.0, 22, INKT)
		y = _blok("In de buurt voelt je schep koud, lauw, warm of HEET. Graaf bij HEET, en geef niet te snel op!", y + 12.0, 22, INKT)
	else:
		y = _blok("De schat is gevonden! Kapitein Houtje heeft vast nog wel een kaart.", y, 25, INKT)
	if _arm:
		_tekst("Daar heb je te weinig geld voor", 560, 20, Color(0.7, 0.1, 0.05))
	if j.tips_over() > 0:
		_tekst(Instellingen.tekst("E = een tip kopen (%s)" % Winkels.euro(Schatjacht.TIP)), 592, 22)
	_tekst("B = wegstoppen" if Instellingen.met_controller else "Esc = wegstoppen", 626, 20)


func _teken_stuk(i: int, heb: bool, plaat: Texture2D) -> void:
	# Wat je nog niet hebt, is een lege plek. Zolang de kaart niet heel is, liggen de stukken een beetje los.
	var los := Vector2.ZERO if spel.schatjacht.stuk == 4 else [Vector2(9, -9), Vector2(9, 9), Vector2(-9, 9), Vector2(-9, -9)][i] as Vector2
	var vorm := PackedVector2Array()
	var uv := PackedVector2Array()
	for p in _vormen[i]:
		vorm.append(VAK.position + p * VAK.size + los)
		uv.append((spel.schatjacht.kruis + (p - Vector2(0.5, 0.5)) * 2.0 * Schatjacht.STRAAL) / Terrein.GROOTTE)
	if heb:
		_doek.draw_polygon(vorm, [Color(1.0, 0.86, 0.62)], uv, plaat)
		vorm.append(vorm[0])
		_doek.draw_polyline(vorm, PAPIER.lightened(0.3), 4.0)
		return
	_doek.draw_colored_polygon(vorm, Color(0.12, 0.07, 0.04, 0.6))
	var midden := VAK.position + VAK.size * ([Vector2(0.75, 0.25), Vector2(0.75, 0.75), Vector2(0.25, 0.75), Vector2(0.25, 0.25)][i] as Vector2)
	_doek.draw_string(ThemeDB.fallback_font, midden + Vector2(-60, 34), "?", HORIZONTAL_ALIGNMENT_CENTER, 120, 96, Color(1, 1, 1, 0.25))


func _teken_kruis(m: Vector2) -> void:
	for dik: float in [15.0, 9.0]:
		var kleur := PAPIER.lightened(0.5) if dik > 10.0 else Color(0.85, 0.08, 0.05)
		_doek.draw_line(m + Vector2(-17, -17), m + Vector2(17, 17), kleur, dik)
		_doek.draw_line(m + Vector2(17, -17), m + Vector2(-17, 17), kleur, dik)
	var k := VAK.position + Vector2(54, 64)     # het kompas
	_doek.draw_circle(k, 32.0, Color(PAPIER, 0.85))
	_doek.draw_colored_polygon(PackedVector2Array([k + Vector2(0, -26), k + Vector2(-8, 4), k + Vector2(8, 4)]), Color(0.8, 0.1, 0.05))
	_doek.draw_string(ThemeDB.fallback_font, k + Vector2(-20, 24), "N", HORIZONTAL_ALIGNMENT_CENTER, 40, 18, INKT)


func _tekst(t: String, y: float, groot: int, kleur := INKT) -> void:
	_doek.draw_string(ThemeDB.fallback_font, Vector2(700, y), t, HORIZONTAL_ALIGNMENT_CENTER, 510, groot, kleur)


## Tekst over meer regels; geeft terug waar het volgende stuk begint.
func _blok(t: String, y: float, groot: int, kleur: Color) -> float:
	var f := ThemeDB.fallback_font
	_doek.draw_multiline_string(f, Vector2(725, y), t, HORIZONTAL_ALIGNMENT_CENTER, 460, groot, -1, kleur)
	return y + f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, 460, groot).y + 8.0
