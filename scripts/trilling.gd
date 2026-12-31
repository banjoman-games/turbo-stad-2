class_name Trilling
extends Node
## Laat het beeld schudden bij harde klappen, en de controller trillen bij botsen, hard landen, aangereden worden en turbo. Leest alleen uit Spel.
## Niet elke controller kan trillen; zonder trilmotor gebeurt er gewoon niets.

const TURBO := 0.18                 ## zacht gebrom zolang de turbo aan staat
const PULS := 0.3                   ## zo lang duurt een stukje gebrom (s); daarna komt het volgende
const HARD := 6.0                   ## vanaf deze klap schudt het beeld (m/s, ruim 20 km/u)
const UITDOVEN := 1.8               ## hoe snel het schudden stopt (per seconde)

var spel: Spel
var schok := 0.0                    ## 0..1: hoe hard het beeld nu schudt (de weergaven vragen `duw()`)
var _bezig := 0.0                   ## zo lang trilt hij nog (s)
var _sterkte := 0.0                 ## van de trilling die nu bezig is
var _schrik := 0.0


func start(s: Spel) -> void:
	spel = s
	spel.gebotst.connect(func(v: float):
		tril(v / 16.0, 0.15 + v * 0.015)
		schud((v - HARD) / 14.0))
	spel.gestunt.connect(func(_seconden: float):
		if spel.auto.klap > 3.0:
			tril(spel.auto.klap / 14.0, 0.2)
			schud((spel.auto.klap - HARD) / 14.0))
	spel.treindienst.schok.connect(func(v: float):          # het stootblok
		tril(v / 10.0, 0.3)
		schud(v / 15.0))
	spel.spook.schrik.connect(func(v: float):
		tril(v / 10.0, 0.2)
		schud(v / 12.0))
	spel.attracties.botste.connect(func(v: float):          # botsauto's
		tril(v / 12.0, 0.15)
		schud(v / 40.0))
	spel.ontploft.connect(func(p: Vector2, _hoogte: float):
		var hard := 1.0 - p.distance_to(spel.speler_pos()) / 60.0
		tril(hard, 0.6)
		schud(hard))


## Sterkte 0..1; onder de 0 (een tikje) gebeurt er niets.
func schud(sterkte: float) -> void:
	if Instellingen.schudden and spel.bediening and sterkte > 0.0:
		schok = maxf(schok, minf(0.25 + sterkte, 1.0))


## Zoveel is het beeld nu verschoven (-1..1 in beide richtingen).
func duw() -> Vector2:
	if schok <= 0.0:
		return Vector2.ZERO
	var t := Time.get_ticks_msec() * 0.001
	return Vector2(sin(t * 47.0), sin(t * 59.0 + 1.0)) * schok * schok


## Sterkte 0..1. Een zachte trilling onderbreekt nooit een hardere.
func tril(sterkte: float, duur: float) -> void:
	if not Instellingen.trillen or not Instellingen.met_controller or not spel.bediening:
		return
	sterkte = clampf(sterkte, 0.0, 1.0)
	if _bezig > 0.0 and sterkte < _sterkte:
		return
	_sterkte = sterkte
	_bezig = minf(duur, 0.6)
	# De snelle motor voel je als gezoem, de zware pas bij een flinke klap.
	Input.start_joy_vibration(Instellingen.pad, sterkte, maxf(0.0, sterkte - 0.2), _bezig)


func _physics_process(dt: float) -> void:
	_bezig -= dt
	schok = maxf(0.0, schok - dt * UITDOVEN)
	if spel.te_voet:
		if spel.gezond.schrik > _schrik:           # net pijn gedaan: gevallen of aangereden
			tril(0.6, 0.25)
			schud(0.4)
	elif spel.auto.turbo_actief and _bezig <= 0.0:
		tril(TURBO, PULS)
	_schrik = spel.gezond.schrik


## Pauze of menu: meteen stil.
func _notification(wat: int) -> void:
	if wat == NOTIFICATION_PAUSED or wat == NOTIFICATION_EXIT_TREE:
		_bezig = 0.0
		Input.stop_joy_vibration(Instellingen.pad)
