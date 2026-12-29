class_name Schiettent
extends CanvasLayer
## Eendjes schieten op de kermis: een getekend scherm (gelijk in 2D en 3D). Het spel staat zolang stil.
## Mikken met de muis, de pijltjes/WASD of de linkerknuppel; schieten met klik, E, spatie of A. Esc of B = stoppen.
## Wat je wint, regelt Attracties.schiet_klaar().

const KURKEN := 12
const TIJD := 45.0
const VLUCHT := 0.13                 ## zo lang is een kurk onderweg (s)
const MIK := 620.0                   ## punten per seconde (op een scherm van 1280 breed)
## Drie rijen: [y, snelheid, grootte, tussenruimte]; het scherm is 1280 x 720 punten
const RIJEN := [[245.0, 150.0, 0.8, 215.0], [370.0, -115.0, 1.0, 250.0], [500.0, 85.0, 1.2, 300.0]]
const EEND := Vector2(46.0, 34.0)    ## zo ver van het midden is raak
const GOUD := Color(1.0, 0.8, 0.2)

class Eend:
	var rij: int
	var x: float
	var om := -1.0                  ## >= 0: zo lang ligt hij al om
	var fase: float

var spel: Spel
var mik := Vector2(640, 400)
var eenden: Array[Eend] = []
var kurken := KURKEN
var geraakt := 0
var _tijd := TIJD
var _sinds := 0.0
var _kurk := -1.0                    ## >= 0: zo lang vliegt hij al
var _kurk_naar := Vector2.ZERO
var _plof := []                      ## [plek, tijd, raak]
var _klaar := ""                     ## de tekst op het eindbord
var _eind := 0.0
var _doek := Control.new()
var _pof := AudioStreamPlayer.new()
var _tik := AudioStreamPlayer.new()


func start(s: Spel) -> void:
	spel = s
	layer = 16
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	add_child(_doek)
	_doek.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_doek.draw.connect(_teken)
	for p: Array in [[_pof, "stap"], [_tik, "klik"]]:
		p[0].stream = load("res://assets/geluid/%s.ogg" % p[1])
		p[0].bus = &"Effecten"
		add_child(p[0])
	spel.attracties.schieten.connect(open)


func open() -> void:
	mik = Vector2(640, 400)
	eenden.clear()
	for r in RIJEN.size():
		for i in ceili(1500.0 / RIJEN[r][3]):
			var e := Eend.new()
			e.rij = r
			e.x = i * RIJEN[r][3]
			e.fase = i * 1.7 + r
			eenden.append(e)
	kurken = KURKEN
	geraakt = 0
	_tijd = TIJD
	_sinds = 0.0
	_kurk = -1.0
	_plof.clear()
	_klaar = ""
	_eind = 0.0
	visible = true
	get_tree().paused = true


func _sluit() -> void:
	visible = false
	for actie in InputMap.get_actions():           # wie de knop nog vasthoudt, springt anders meteen
		if Input.is_action_pressed(actie):
			Input.action_release(actie)
	get_tree().paused = false


func _plek(e: Eend) -> Vector2:
	return Vector2(e.x - 110.0, RIJEN[e.rij][0] + sin(_sinds * 3.0 + e.fase) * 5.0)


func _process(dt: float) -> void:
	if not visible:
		return
	dt = minf(dt, 0.1)
	_sinds += dt
	for e in eenden:
		var breed: float = ceili(1500.0 / RIJEN[e.rij][3]) * RIJEN[e.rij][3]
		e.x = fposmod(e.x + RIJEN[e.rij][1] * dt * (1.0 + (KURKEN - kurken) * 0.05), breed)
		if e.om >= 0.0:
			e.om += dt
			if e.om > 1.0 and (e.x < 40.0 or e.x > breed - 40.0):
				e.om = -1.0                        # buiten beeld weer overeind gezet
	for p: Array in _plof:
		p[1] += dt
	_plof = _plof.filter(func(p): return p[1] < 0.6)
	if _klaar != "":
		_eind += dt
	else:
		var op := maxf(Input.get_action_strength("gas"), Input.get_action_strength("loop_vooruit"))
		var neer := maxf(Input.get_action_strength("rem"), Input.get_action_strength("loop_achteruit"))
		mik += Vector2(Input.get_axis("links", "rechts"), neer - op) * MIK * dt
		mik = mik.clamp(Vector2(60, 150), Vector2(1220, 600))
		_tijd -= dt
		if _kurk >= 0.0:
			_kurk += dt
			if _kurk >= VLUCHT:
				_kurk = -1.0
				_land()
		elif kurken == 0 or _tijd <= 0.0:
			_klaar = spel.attracties.schiet_klaar(geraakt)
	_doek.queue_redraw()


func schiet() -> void:
	if _kurk >= 0.0 or kurken == 0 or _klaar != "":
		return
	kurken -= 1
	_kurk = 0.0
	_kurk_naar = mik
	_pof.pitch_scale = 1.8
	_pof.play()


func _land() -> void:
	for i in range(eenden.size() - 1, -1, -1):     # de voorste rij eerst
		var e := eenden[i]
		var d: Vector2 = (_plek(e) - _kurk_naar).abs() / (EEND * RIJEN[e.rij][2])
		if e.om < 0.0 and d.x < 1.0 and d.y < 1.0:
			e.om = 0.0
			geraakt += 1
			_plof.append([_kurk_naar, 0.0, true])
			_tik.pitch_scale = 1.0 + geraakt * 0.05
			_tik.play()
			return
	_plof.append([_kurk_naar, 0.0, false])


## Zolang dit scherm er is, krijgt het spel geen toetsen.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		if not Instellingen.met_controller:
			mik = event.position / _maat()
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		return
	if event is InputEventMouseButton and Instellingen.met_controller:
		return
	# De pijltjes moeten wel gewoon in Input terechtkomen: dat gebeurt ook als het hier stopt.
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or _sinds < 0.3:
		return
	var knop: int = event.button_index if event is InputEventJoypadButton else -1
	if event.is_action("pauze") or event.is_action("ui_cancel") or knop == JOY_BUTTON_B:
		_sluit()
	elif event.is_action("ui_accept") or event.is_action("in_uitstappen") or event.is_action("spring") or knop == JOY_BUTTON_A \
			or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT or event is InputEventKey and event.physical_keycode == KEY_SPACE:
		if _klaar == "":
			schiet()
		elif _eind > 0.6:
			_sluit()


# ---------------------------------------------------------------- tekenen (in punten van 1280 x 720)

func _maat() -> Vector2:
	return _doek.size / Vector2(1280, 720)


func _teken() -> void:
	_doek.draw_set_transform(Vector2.ZERO, 0.0, _maat())
	_doek.draw_rect(Rect2(0, 0, 1280, 720), Color(0.16, 0.3, 0.52))
	for i in 9:                                    # wolken van karton
		_doek.draw_circle(Vector2(90 + i * 145, 160 + (i % 3) * 14), 34 + (i % 2) * 12, Color(0.85, 0.92, 1.0, 0.35))
	for r in RIJEN.size():
		for e in eenden:
			if e.rij == r:
				_teken_eend(e)
		var y: float = RIJEN[r][0] + 34.0 * RIJEN[r][2]
		var golf := PackedVector2Array()
		for i in 65:                               # geschulpte golven schuiven heen en weer
			golf.append(Vector2(i * 20.0, y + absf(sin(i * 0.5 + _sinds * (1.0 + r * 0.3))) * -14.0))
		golf.append_array([Vector2(1280, y + 95), Vector2(0, y + 95)])
		_doek.draw_colored_polygon(golf, Color(0.12, 0.42, 0.72).lightened(r * 0.08))
	for p: Array in _plof:
		if p[2]:
			for i in 8:
				_doek.draw_circle(p[0] + Vector2.from_angle(i * TAU / 8.0) * p[1] * 150.0, 7.0 * (1.0 - p[1] / 0.6), GOUD)
		else:
			_tekst("mis!", p[0] + Vector2(-60, -p[1] * 50.0), 24, Color(1, 1, 1, 1.0 - p[1] / 0.6), 120)
	_teken_kraam()
	if _klaar == "":
		_teken_geweer()
	else:
		_teken_eindbord()
	_doek.draw_set_transform(Vector2.ZERO)


func _teken_eend(e: Eend) -> void:
	var p := _plek(e)
	var k: float = RIJEN[e.rij][2]
	var kant := signf(RIJEN[e.rij][1])
	var om := 1.0 if e.om < 0.0 else maxf(0.0, 1.0 - e.om * 6.0)
	if om <= 0.0:
		return
	_doek.draw_set_transform(Vector2(p.x, p.y + 34.0 * k * (1.0 - om)) * _maat(), 0.0, _maat() * Vector2(kant * k, k * om))
	var geel := Color(1.0, 0.62, 0.2) if e.rij == 1 else Color(1.0, 0.83, 0.18)
	_doek.draw_colored_polygon([Vector2(-46, -10), Vector2(-22, 2), Vector2(24, -2), Vector2(38, 8), Vector2(28, 30), Vector2(-28, 30), Vector2(-42, 14)], geel)
	_doek.draw_circle(Vector2(22, -14), 17, geel)
	_doek.draw_colored_polygon([Vector2(36, -18), Vector2(56, -11), Vector2(36, -5)], Color(0.95, 0.4, 0.1))
	_doek.draw_colored_polygon([Vector2(-20, 6), Vector2(8, 6), Vector2(-10, 22)], geel.darkened(0.15))
	_doek.draw_circle(Vector2(26, -18), 4, Color.BLACK)
	_doek.draw_arc(Vector2(-2, 12), 9, 0, TAU, 16, Kermis.ROOD, 4.0)
	_doek.draw_set_transform(Vector2.ZERO, 0.0, _maat())


func _teken_kraam() -> void:
	_doek.draw_rect(Rect2(0, 590, 1280, 130), Color(0.5, 0.3, 0.16))
	_doek.draw_rect(Rect2(0, 590, 1280, 14), Color(0.68, 0.43, 0.24))
	for x: float in [0.0, 1240.0]:
		_doek.draw_rect(Rect2(x, 0, 40, 600), Kermis.ROOD.darkened(0.2))
	for i in 16:                                   # het gestreepte zeil
		var kleur := Kermis.ROOD if i % 2 else Kermis.WIT
		_doek.draw_rect(Rect2(i * 80, 0, 80, 70), kleur)
		_doek.draw_circle(Vector2(i * 80 + 40, 70), 40, kleur)
	var n := spel.attracties.knuffels.size()
	for i in Attracties.KNUFFELS.size():           # de knuffels die je al hebt, op de toonbank
		var p := Vector2(960 + i * 48, 664)
		var kleur: Color = Kermis.KLEUREN[i] if i < n else Color(0, 0, 0, 0.25)
		_doek.draw_circle(p, 16, kleur)
		_doek.draw_circle(p + Vector2(0, -20), 12, kleur)
		for k: float in [-9.0, 9.0]:
			_doek.draw_circle(p + Vector2(k, -30), 5, kleur)
	_tekst("Knuffels %d/%d" % [n, Attracties.KNUFFELS.size()], Vector2(930, 706), 18, Color.WHITE, 310)
	for i in KURKEN:
		_doek.draw_rect(Rect2(50 + i * 26, 630, 16, 26), Color(0.82, 0.62, 0.4) if i < kurken else Color(0, 0, 0, 0.25))
	_tekst("Kurken", Vector2(50, 690), 20, Color.WHITE, 300)
	_tekst("Geraakt: %d" % geraakt, Vector2(60, 120), 34, GOUD, 300, 8)
	_tekst("%d s" % ceili(maxf(_tijd, 0.0)), Vector2(1000, 120), 34, Color.WHITE, 220, 8)
	if _klaar == "":                               # op het zeil, waar het geweer er niet voor hangt
		_doek.draw_rect(Rect2(340, 8, 600, 36), Color(0.05, 0.05, 0.15, 0.75))
		_tekst(Instellingen.tekst("E = ") + "schieten     " + ("Knuppel" if Instellingen.met_controller else "Muis of pijltjes") + " = mikken     " + ("B" if Instellingen.met_controller else "Esc") + " = stoppen", Vector2(340, 33), 19, Color.WHITE, 600)


func _teken_geweer() -> void:
	for k: Array in [[7.0, Color(0, 0, 0, 0.6)], [3.0, Color.WHITE]]:
		_doek.draw_arc(mik, 26, 0, TAU, 28, k[1], k[0])
		for r: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_doek.draw_line(mik + r * 14, mik + r * 38, k[1], k[0])
	var voet := Vector2(640 + (mik.x - 640) * 0.35, 740)
	var richting := (mik - voet).normalized()
	var terug := 18.0 if _kurk >= 0.0 else 0.0
	var punt := voet + richting * (175.0 - terug)
	_doek.draw_line(voet - richting * terug, voet + richting * 70.0, Color(0.42, 0.24, 0.12), 44.0)
	_doek.draw_line(voet + richting * 40.0, punt, Color(0.25, 0.27, 0.32), 24.0)
	if _kurk >= 0.0:
		var t := _kurk / VLUCHT
		_doek.draw_circle(punt.lerp(_kurk_naar, t), lerpf(14.0, 6.0, t), Color(0.82, 0.62, 0.4))


func _teken_eindbord() -> void:
	var groei := minf(1.0, _eind * 4.0)
	_doek.draw_rect(Rect2(640 - 400 * groei, 210, 800 * groei, 270), Color(0.05, 0.06, 0.16, 0.92))
	_doek.draw_rect(Rect2(640 - 400 * groei, 210, 800 * groei, 270), GOUD, false, 5.0)
	if groei < 1.0:
		return
	_tekst("%d %s!" % [geraakt, "eend" if geraakt == 1 else "eenden"], Vector2(240, 300), 60, GOUD, 800, 10)
	_tekst(_klaar, Vector2(260, 365), 24, Color.WHITE, 760)
	_tekst("Record: %d" % spel.attracties.schiet_record, Vector2(260, 405), 20, Color(0.8, 0.85, 1.0), 760)
	_tekst(Instellingen.tekst("E = ") + "terug naar de kermis", Vector2(260, 455), 20, Color(1, 1, 1, 0.75), 760)


func _tekst(tekst: String, plek: Vector2, grootte: int, kleur: Color, breed: float, rand := 0) -> void:
	var f := ThemeDB.fallback_font
	if rand > 0:
		_doek.draw_string_outline(f, plek, tekst, HORIZONTAL_ALIGNMENT_CENTER, breed, grootte, rand, Color(0.05, 0.05, 0.15))
	_doek.draw_string(f, plek, tekst, HORIZONTAL_ALIGNMENT_CENTER, breed, grootte, kleur)
