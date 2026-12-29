class_name Kijken
extends Node
## Zelf de camera draaien in 3D: klik in het spel en beweeg de muis (Esc of een menu = muis weer los),
## of gebruik de rechterknuppel van de controller. Wereld3D en Binnen3D lezen `totaal` en `kantel`;
## `Spel.kijk` = hoe ver de camera naast de kijkrichting van de speler staat. Loop je, dan draait het poppetje bij.

const MUIS := 0.0035                ## radialen per pixel
const KNUPPEL := Vector2(2.8, 1.7)  ## radialen per seconde: opzij, omhoog
const DOOD := 0.2                   ## zo ver mag de knuppel scheef staan zonder dat er iets gebeurt
const HOOGSTE := 1.1                ## zo ver kun je omhoog en omlaag kijken
const WACHT := 1.5                  ## in een rijdende auto draait de camera na zoveel seconden vanzelf terug

var spel: Spel
var totaal := 0.0                   ## alles wat er ooit gedraaid is: weergaven draaien het verschil meteen mee
var kantel := 0.0                   ## > 0 = van hoger kijken, < 0 = naar de lucht kijken
var in_3d := true
var _vast := false                  ## er is in het spel geklikt: de muis draait de camera
var _rust := 0.0                    ## zo lang is er niet gedraaid (s)
var _uitgelegd := false


func start(s: Spel) -> void:
	spel = s
	process_mode = PROCESS_MODE_ALWAYS         # ook in menu's: daar moet de muis los
	Instellingen.invoer_veranderd.connect(func():
		if Instellingen.met_controller:
			_vast = false)


func _notification(wat: int) -> void:
	if wat == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_vast = false


## De camera weer recht achter de speler.
func recht() -> void:
	kantel = 0.0
	spel.kijk = 0.0


func _mag() -> bool:
	return in_3d and spel.bediening and not get_tree().paused


func _input(event: InputEvent) -> void:
	if Instellingen.met_controller or not _mag():      # de controller geeft op deze laptop nepkliks
		return
	if event is InputEventMouseButton and event.pressed and not _vast:
		_vast = true
		if not _uitgelegd:
			_uitgelegd = true
			spel.melding.emit("Beweeg de muis = rondkijken, Esc = muis los")
	elif event is InputEventMouseMotion and _vast:
		draai(event.screen_relative * MUIS * Instellingen.kijk_factor())


func draai(d: Vector2) -> void:
	totaal += d.x
	spel.kijk = wrapf(spel.kijk + d.x, -PI, PI)
	kantel = clampf(kantel + d.y, -HOOGSTE, HOOGSTE)
	_rust = 0.0


func _process(dt: float) -> void:
	var mag := _mag()
	Instellingen.zet_kijkt(_vast and mag)
	if not mag:
		return
	_rust += dt
	if Instellingen.met_controller:
		var k := Vector2(Input.get_joy_axis(Instellingen.pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(Instellingen.pad, JOY_AXIS_RIGHT_Y))
		var kracht := clampf((k.length() - DOOD) / (0.95 - DOOD), 0.0, 1.0)
		if kracht > 0.0:
			draai(k.normalized() * kracht * kracht * KNUPPEL * dt * Instellingen.kijk_factor())
	if _rust > WACHT and (not spel.te_voet and absf(spel.auto.snelheid) > 3.0 or spel.attracties.rit == Attracties.Rit.BOTS):
		var over := exp(-2.5 * dt)
		spel.kijk *= over
		kantel *= over


## Een camera op `ver` meter achter en `hoog` meter boven het punt waar hij naar kijkt, gedraaid met `kantel`.
## Geeft (ver, hoog, zoveel meter hoger kijken).
func plaats(ver: float, hoog: float) -> Vector3:
	if absf(kantel) < 0.001:
		return Vector3(ver, hoog, 0.0)
	var straal := Vector2(ver, hoog).length()
	var wens := atan2(hoog, ver) + kantel
	var e := clampf(wens, -0.1, 1.35)
	return Vector3(straal * cos(e), straal * sin(e), tan(clampf(e - wens, 0.0, 0.8)) * ver)
