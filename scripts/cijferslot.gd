class_name Cijferslot
extends CanvasLayer
## Het cijferslot van de geheime tempel: vier stenen wielen. Een getekend scherm (gelijk in 2D en 3D); het spel staat stil.
## Cijfers typen, of links/rechts = ander wiel en omhoog/omlaag = draaien. E, Enter of A = proberen, Esc of B = weg.

const WIEL := Vector2(150, 190)             ## maat van een wiel (scherm van 1280 x 720 punten)
const MIDDEN := Vector2(640, 400)
const STAP := 180.0

var spel: Spel
var cijfers := [0, 0, 0, 0]
var nu := 0
var _sinds := 0.0
var _open := -1.0                           ## >= 0: de deur schuift open
var _mis := 0.0                             ## > 0: rood en schudden
var _vast := Vector2.ZERO                   ## deze kant was al ingedrukt
var _herhaal := 0.0
var _doek := Control.new()
var _tik := AudioStreamPlayer.new()


func start(s: Spel) -> void:
	spel = s
	layer = 16
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	add_child(_doek)
	_doek.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_doek.draw.connect(_teken)
	_tik.stream = load("res://assets/geluid/klik.ogg")
	_tik.bus = &"Effecten"
	add_child(_tik)
	spel.tempel.slot_in.connect(open)


func open() -> void:
	nu = 0
	_sinds = 0.0
	_open = -1.0
	_mis = 0.0
	_vast = Vector2.ONE                     # wat je nog vasthoudt, telt niet
	visible = true
	get_tree().paused = true


func _sluit() -> void:
	visible = false
	for actie in InputMap.get_actions():       # wie de knop nog vasthoudt, springt anders meteen
		if Input.is_action_pressed(actie):
			Input.action_release(actie)
	get_tree().paused = false


func draai(n: int) -> void:
	cijfers[nu] = posmod(cijfers[nu] + n, 10)
	_klik()


func kies(n: int) -> void:
	nu = posmod(nu + n, 4)
	_klik()


func _klik() -> void:
	_tik.pitch_scale = 0.8 + nu * 0.1
	_tik.play()


func probeer() -> void:
	if _open >= 0.0:
		return
	if spel.tempel.probeer("%d%d%d%d" % cijfers):
		_open = 0.0
	else:
		_mis = 0.6


func _process(dt: float) -> void:
	if not visible:
		return
	dt = minf(dt, 0.1)
	_sinds += dt
	_mis = maxf(0.0, _mis - dt)
	if _open >= 0.0:
		_open += dt
		if _open > 1.3:
			_sluit()
			spel.binnen.ga(spel.tempel.winkel)
			return
	else:
		var op := maxf(Input.get_action_strength("loop_vooruit"), Input.get_action_strength("ui_up"))
		var neer := maxf(Input.get_action_strength("loop_achteruit"), Input.get_action_strength("ui_down"))
		var opzij := Input.get_axis("links", "rechts") + Input.get_axis("ui_left", "ui_right")
		var kant := Vector2(signf(opzij) if absf(opzij) > 0.5 else 0.0, signf(op - neer) if absf(op - neer) > 0.5 else 0.0)
		_herhaal -= dt
		if kant == Vector2.ZERO:
			_vast = kant
		elif _vast == Vector2.ZERO or _vast != Vector2.ONE and (kant != _vast or _herhaal <= 0.0):
			_herhaal = 0.4 if kant != _vast else 0.16
			_vast = kant
			if kant.x != 0.0:
				kies(int(kant.x))
			else:
				draai(int(kant.y))
	_doek.queue_redraw()


## Zolang dit scherm er is, krijgt het spel geen toetsen.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		return
	if event is InputEventMouseButton and Instellingen.met_controller:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or _sinds < 0.3 or _open >= 0.0:
		return
	var knop: int = event.button_index if event is InputEventJoypadButton else -1
	var toets: int = event.physical_keycode if event is InputEventKey else -1
	var getal := toets - KEY_0 if toets >= KEY_0 and toets <= KEY_9 else toets - KEY_KP_0 if toets >= KEY_KP_0 and toets <= KEY_KP_9 else -1
	if getal >= 0:
		cijfers[nu] = getal
		_klik()
		nu = mini(nu + 1, 3)
	elif toets == KEY_BACKSPACE:
		nu = maxi(nu - 1, 0)
	elif event.is_action("pauze") or event.is_action("ui_cancel") or knop == JOY_BUTTON_B:
		_sluit()
	elif event.is_action("ui_accept") or event.is_action("in_uitstappen") or knop == JOY_BUTTON_A:
		probeer()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_klik_op(event.position / _maat())


func _klik_op(p: Vector2) -> void:
	for i in 4:
		var d := p - _wiel(i)
		if absf(d.x) < WIEL.x * 0.5 and absf(d.y) < WIEL.y * 0.5 + 50.0:
			nu = i
			draai(1 if d.y < 0.0 else -1)
			return
	if Rect2(MIDDEN + Vector2(-110, 170), Vector2(220, 60)).has_point(p):
		probeer()


# ---------------------------------------------------------------- tekenen (in punten van 1280 x 720)

func _maat() -> Vector2:
	return _doek.size / Vector2(1280, 720)


func _wiel(i: int) -> Vector2:
	return MIDDEN + Vector2((i - 1.5) * STAP, 0)


func _teken() -> void:
	_doek.draw_set_transform(Vector2.ZERO, 0.0, _maat())
	_doek.draw_rect(Rect2(0, 0, 1280, 720), Color(0.07, 0.09, 0.06))
	var weg := smoothstep(0.3, 1.2, _open) * 660.0 if _open >= 0.0 else 0.0
	for k: float in [-1.0, 1.0]:                # de deur: twee helften van steen
		var x := (0.0 if k < 0.0 else 640.0) + k * weg
		_doek.draw_rect(Rect2(x, 0, 640, 720), Tempel.STEEN.darkened(0.25))
		for i in 6:
			_doek.draw_rect(Rect2(x + 6, i * 120 + 6, 628, 108), Tempel.STEEN.darkened(0.12 + 0.05 * ((i + int(k)) % 2)))
		for i in 7:                             # mos langs de randen
			_doek.draw_rect(Rect2(x + (0.0 if k < 0.0 else 600.0), i * 105 + (i % 3) * 18, 40, 60), Color(Tempel.MOS, 0.8))
	if weg > 10.0:
		return
	_tekst(Tempel.RAADSEL.get_slice("\n", 0), 92, 34, Color(1.0, 0.9, 0.6))
	_tekst(Tempel.RAADSEL.get_slice("\n", 1), 140, 34, Color(1.0, 0.9, 0.6))
	var schud := Vector2(sin(_sinds * 60.0) * 10.0 * _mis, 0)
	for i in 4:
		var p := _wiel(i) + schud
		var r := Rect2(p - WIEL * 0.5, WIEL)
		_doek.draw_rect(r.grow(8), Color(1.0, 0.85, 0.3) if i == nu else Color(0.15, 0.16, 0.12))
		_doek.draw_rect(r, Color(0.75, 0.3, 0.22) if _mis > 0.0 else Color(0.35, 0.75, 0.35) if _open >= 0.0 else Tempel.STEEN.lightened(0.22))
		_cijfer(str(cijfers[i]), p + Vector2(0, 46), 130, Color(0.12, 0.12, 0.1))
		for k: float in [-1.0, 1.0]:            # pijltjes boven en onder
			var t := p + Vector2(0, k * (WIEL.y * 0.5 + 30.0))
			_doek.draw_colored_polygon(PackedVector2Array([t + Vector2(0, k * 16), t + Vector2(-20, -k * 10), t + Vector2(20, -k * 10)]), Color(1.0, 0.9, 0.6, 1.0 if i == nu else 0.35))
	_doek.draw_rect(Rect2(MIDDEN + Vector2(-110, 170), Vector2(220, 60)), Color(0.15, 0.16, 0.12))
	_tekst(Instellingen.tekst("E = proberen"), 612, 30, Color.WHITE)
	_tekst("B = weggaan" if Instellingen.met_controller else "Esc = weggaan", 672, 24, Color(1, 1, 1, 0.7))


func _tekst(t: String, y: float, groot: int, kleur: Color) -> void:
	var f := ThemeDB.fallback_font
	_doek.draw_string_outline(f, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, 1280, groot, 8, Color(0, 0, 0, 0.8))
	_doek.draw_string(f, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, 1280, groot, kleur)


func _cijfer(t: String, p: Vector2, groot: int, kleur: Color) -> void:
	_doek.draw_string(ThemeDB.fallback_font, p - Vector2(100, 0), t, HORIZONTAL_ALIGNMENT_CENTER, 200, groot, kleur)
