class_name Trekker
extends RefCounted
## De tractor van één boerderij. Staat hij op zijn plek, dan kan de boer instappen en rondjes over de akker rijden.
## `boer` = wie erin zit (null = hij staat geparkeerd). Zolang de boer rijdt, staat hij niet in Voetgangers.mensen.

const SNELHEID := 2.8
const DRAAI := 1.15                  ## rad/s
const KIJK := 4.2                    ## staat hier iets voor de neus, dan stopt hij (m)
const KLEUREN := [Color(0.16, 0.5, 0.2), Color(0.8, 0.16, 0.12), Color(0.12, 0.35, 0.7), Color(0.95, 0.7, 0.1)]
const BANEN := [-3.75, 2.25, -0.75, 3.75]     ## y op de akker: zo passen de wielen net tussen de rijen

var erf: Erven.Erf
var auto: Auto
var boer: Voetganger
var tijd := 0.0                      ## zo lang rijdt hij nog
var _punten: Array[Vector2] = []
var _nr := 0
var _roept_na := 0.0
var _spel: Spel


func _init(spel: Spel, e: Erven.Erf, nr: int) -> void:
	_spel = spel
	erf = e
	auto = Auto.new(Auto.Soort.TRACTOR, KLEUREN[nr % KLEUREN.size()])
	parkeer()
	spel.wagenpark.voeg_toe(auto)
	for i in BANEN.size():                             # heen en weer, met ruime bochten binnen de akker
		var kant := 1.0 if i % 2 == 0 else -1.0
		for x: float in [-6.0, 0.0, 6.0]:
			_punten.append(e.akker.plek(Vector2(x * kant, BANEN[i])))


func parkeer() -> void:
	auto.pos = erf.trekker
	auto.hoek = erf.akker.hoek
	auto.hoogte = NAN
	auto.snelheid = 0.0
	auto.glij = Vector2.ZERO
	auto.glij_draai = 0.0
	if _spel.wagenpark.is_van_ons(auto):
		_spel.wagenpark.verplaatst(auto)


## Is hij nog van de boer, en staat hij waar hij hoort?
func is_vrij() -> bool:
	return boer == null and not auto.van_speler and auto.pos.distance_to(erf.trekker) < 3.0


func start(v: Voetganger, zo_lang: float) -> void:
	boer = v
	tijd = zo_lang
	_nr = 0
	_roept_na = 0.0
	if is_nan(auto.hoogte):
		auto.hoogte = _spel.terrein.hoogte(auto.pos)


## De boer springt eraf, aan de linkerkant.
func stap_uit() -> Voetganger:
	var v := boer
	boer = null
	auto.snelheid = 0.0
	v.pos = auto.pos - auto.rechts() * (auto.breedte * 0.5 + 1.1)
	v.hoogte = _spel.terrein.hoogte(v.pos)
	v.pos += _spel._duw_speler(v.pos, v.hoogte)
	v.hoogte = _spel.terrein.hoogte(v.pos)
	v.grond = v.hoogte
	v.ijkpunt = v.pos
	v.hoek = auto.hoek - PI * 0.5
	return v


## Geeft true als hij klaar is en de boer kan uitstappen.
func tik(dt: float) -> bool:
	tijd -= dt
	var naar := erf.trekker if tijd <= 0.0 else _punten[_nr]
	var weg := naar - auto.pos
	if tijd <= 0.0 and (weg.length() < 1.6 or tijd < -25.0):      # komt hij niet precies uit, dan parkeert hij waar hij is
		return true
	if weg.length() < 1.8:
		_nr = (_nr + 1) % _punten.size()
	var scheef := absf(angle_difference(auto.hoek, weg.angle()))
	var doel := 0.0 if _staat_iets() else SNELHEID * (0.55 if scheef > 0.8 else 1.0)
	auto.snelheid = move_toward(auto.snelheid, doel, 3.0 * dt)
	auto.hoek = rotate_toward(auto.hoek, weg.angle(), DRAAI * dt * clampf(auto.snelheid / 1.5, 0.0, 1.0))
	auto.pos += auto.vooruit() * auto.snelheid * dt
	auto.hoogte = _spel.terrein.hoogte(auto.pos)
	_spel.wagenpark.verplaatst(auto)
	return false


func _staat_iets() -> bool:
	var neus := auto.pos + auto.vooruit() * KIJK
	if neus.distance_to(_spel.speler_pos()) < 2.6:
		if _spel.speeltijd > _roept_na:
			_roept_na = _spel.speeltijd + 8.0
			_spel.melding.emit("Boer: \"Aan de kant, ik moet ploegen!\"")
		return true
	if _spel.wagenpark.rond(neus, 2.6).any(func(b): return b != auto):
		return true
	for v in _spel.voetgangers.mensen:
		if v.pos.distance_squared_to(neus) < 4.0:
			if v.staat in [Voetganger.Staat.WERK, Voetganger.Staat.LOOPT]:      # opzij, trekker!
				v.staat = Voetganger.Staat.VLUCHT
				v.vlucht = auto.rechts() * (1.0 if (v.pos - auto.pos).dot(auto.rechts()) > 0.0 else -1.0)
				v.tijd = 1.3
			return true
	return _spel.dieren.lijst.any(func(d): return d.pos.distance_squared_to(neus) < 5.0 and d.soort in [Dieren.Soort.KOE, Dieren.Soort.SCHAAP])
