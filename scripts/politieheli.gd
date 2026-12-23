class_name Politieheli
extends RefCounted
## De politieheli: komt bij drie sterren en houdt je van bovenaf in de gaten met een zoeklicht.
## Muren helpen maar een beetje. Een bosje helpt wel, en af en toe moet hij even tanken.

const VANAF := 3                    ## zoveel sterren
const ZICHT := 60.0
const HOOGTE := 24.0                ## zo hoog boven de grond of het dak onder hem (m)
const TOP := 34.0                   ## m/s: met turbo ben je sneller!
const JACHT_TOP := 42.0             ## met Pien aan het stuur haal je 47; is hij ver achter, dan geeft hij extra gas
const VLIEGTIJD := 55.0             ## dan is de tank leeg
const TANKTIJD := 25.0

var auto := Auto.new(Auto.Soort.HELI, Color(0.12, 0.2, 0.5))
var ziet := false
var lok := false                    ## missie: hij ziet je altijd (oma lokt hem mee)
var jaagt := false                  ## missie: hij vliegt je achterna door de lucht
var weg := false                    ## vliegt naar huis
var licht := Vector2.ZERO           ## hier schijnt het zoeklicht
var _vaart := Vector2.ZERO
var _tijd := 0.0
var _spel: Spel


func _init(spel: Spel, plek: Vector2) -> void:
	_spel = spel
	auto.pos = plek
	auto.in_lucht = true
	auto.zwaailicht = true          # dan draait de rotor
	auto.hoogte = maxf(0.0, spel.terrein.hoogte(plek)) + 60.0
	licht = plek


## Geeft false als hij helemaal weg is.
func tik(dt: float, laatst_gezien: Vector2) -> bool:
	_tijd += dt
	var speler := _spel.speler_pos()
	var doel := laatst_gezien
	if weg:
		doel = auto.pos + (auto.pos - speler).normalized() * 100.0
		if auto.pos.distance_to(speler) > 170.0:
			return false
	elif ziet:
		doel = speler
		if not _spel.te_voet and not jaagt:
			doel += _spel.auto.vooruit() * _spel.auto.snelheid * 0.8
	# Hij draait langzaam rondjes: dichtbij als hij je ziet, ruim als hij zoekt.
	var plek := doel + Vector2.from_angle(_tijd * 0.35) * (13.0 if ziet else 28.0)
	var top := JACHT_TOP + clampf((auto.pos.distance_to(speler) - 50.0) * 0.25, 0.0, 14.0) if jaagt else TOP
	_vaart = _vaart.move_toward(((plek - auto.pos) * 0.8).limit_length(top), 17.0 * dt)
	auto.pos += _vaart * dt
	auto.snelheid = _vaart.length()
	var kijk := (licht - auto.pos).angle() if _vaart.length() < 8.0 else _vaart.angle()
	auto.hoek = rotate_toward(auto.hoek, kijk, 1.6 * dt)
	# Op tijd omhoog voor een hoog gebouw verderop.
	var onder := maxf(_spel.grond_onder(auto.pos, 300.0), _spel.grond_onder(auto.pos + _vaart * 1.6, 300.0))
	var hoog := maxf(0.0, onder) + HOOGTE
	if jaagt and not weg:                      # op jouw hoogte
		hoog = maxf(hoog, _spel.auto.hoogte + 3.0)
	auto.hoogte = move_toward(auto.hoogte, hoog, 13.0 * dt)
	var schijn := speler if ziet else doel + Vector2.from_angle(_tijd * 1.1) * 16.0
	licht = licht.move_toward(auto.pos + (schijn - auto.pos).limit_length(ZICHT), 42.0 * dt)
	return true


func kijk() -> void:
	ziet = not weg and (lok or jaagt or _kan_zien())


func _kan_zien() -> bool:
	if _spel.in_bosje or _spel.reist():
		return false
	var speler := _spel.speler_pos()
	var d := auto.pos.distance_to(speler)
	if d > ZICHT * maxf(0.5, _spel.klimaat.zicht_factor()):
		return false
	var h := (_spel.speler.hoogte if _spel.te_voet else _spel.auto.hoogte) + 1.2
	var n := ceili(d / 3.0)
	for i in range(1, n):
		var t := float(i) / n
		if _spel.gebouwen.botsing(speler.lerp(auto.pos, t), 0.1, lerpf(h, auto.hoogte, t) - 0.3) != Vector2.ZERO:
			return false
	return true


func moet_tanken() -> bool:
	return _tijd > VLIEGTIJD and not lok and not jaagt
