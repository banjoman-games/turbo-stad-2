class_name Trilling
extends Node
## Laat de controller trillen bij botsen, hard landen, aangereden worden en turbo. Leest alleen uit Spel.
## Niet elke controller kan trillen; zonder trilmotor gebeurt er gewoon niets.

const TURBO := 0.18                 ## zacht gebrom zolang de turbo aan staat
const PULS := 0.3                   ## zo lang duurt een stukje gebrom (s); daarna komt het volgende

var spel: Spel
var _bezig := 0.0                   ## zo lang trilt hij nog (s)
var _sterkte := 0.0                 ## van de trilling die nu bezig is
var _schrik := 0.0


func start(s: Spel) -> void:
	spel = s
	spel.gebotst.connect(func(v: float): tril(v / 16.0, 0.15 + v * 0.015))
	spel.gestunt.connect(func(_seconden: float):
		if spel.auto.klap > 3.0:
			tril(spel.auto.klap / 14.0, 0.2))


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
	if spel.te_voet:
		if spel.gezond.schrik > _schrik:           # net pijn gedaan: gevallen of aangereden
			tril(0.6, 0.25)
	elif spel.auto.turbo_actief and _bezig <= 0.0:
		tril(TURBO, PULS)
	_schrik = spel.gezond.schrik


## Pauze of menu: meteen stil.
func _notification(wat: int) -> void:
	if wat == NOTIFICATION_PAUSED or wat == NOTIFICATION_EXIT_TREE:
		_bezig = 0.0
		Input.stop_joy_vibration(Instellingen.pad)
