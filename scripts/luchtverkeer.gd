class_name Luchtverkeer
extends RefCounted
## Andere vliegtuigen in de lucht (Spel.lucht). Ze vliegen rechtdoor over de speler heen en bestaan alleen in de buurt.
## Het zijn Auto's die niet in het wagenpark staan, maar wel in Spel.zichtbaar (net als de politieheli).
## Vlieg je ertegenaan, dan ontploffen jullie allebei. Alle passagiers springen er op tijd uit, met een parachute.

const OP_DE_GROND := 2              ## zoveel toestellen als je niet zelf vliegt
const IN_DE_LUCHT := 5
const BEGIN := 430.0                ## zo ver weg komen ze erbij (m)
const WEG := 520.0
const VRIJ := 38.0                  ## minstens zo hoog boven grond en daken
const SPAN := {Auto.Soort.PASSAGIER: 12.5, Auto.Soort.VLIEGTUIG: 5.5, Auto.Soort.HELI: 2.0}     ## halve spanwijdte
const DIEP := {Auto.Soort.PASSAGIER: Vector2(-4.5, 2.5), Auto.Soort.VLIEGTUIG: Vector2(-0.8, 1.0), Auto.Soort.HELI: Vector2(-2.0, 2.0)}    ## waar de vleugel zit
const DAAL := 5.0                   ## parachutes van de passagiers (m/s)
const ZINNEN := ["Omroep: \"Links ziet u de stad. Rechts ziet u ook de stad. We tollen.\"", "Passagier: \"Mag ik nog een zakje nootjes? Of een andere piloot?\"",
	"Omroep: \"Bij de uitgang vindt u de... o. Daar vindt u niks meer.\"", "Passagier: \"Mijn oren ploppen!\" Andere passagier: \"Dat was mijn cola.\"",
	"Omroep: \"De echte piloot staat nog op het vliegveld. Zwaai maar even.\"", "Passagier: \"Heeft U wel een brevet?\" Stilte. \"HALLO?\""]

class Vlucht:
	var auto: Auto
	var hoog: float                 ## hier wil hij vliegen (m)
	var draai := 0.0                ## heel flauwe bocht (rad/s)
	var valt := false
	var _teller := 0

class Springer:                     ## een passagier aan een parachute
	var pos: Vector2
	var hoogte: float
	var drijf: Vector2
	var kleur: Color
	var grond := NAN

var vluchten: Array[Vlucht] = []
var springers: Array[Springer] = []
var _wacht := 0.0
var _praat := 25.0
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


func tik(dt: float) -> void:
	var p := _spel.speler_pos()
	var mijn := _spel.auto
	var vlieg := not _spel.te_voet and mijn.vliegt and mijn.in_lucht
	_wacht -= dt
	if _wacht <= 0.0:
		_wacht = 1.5
		if vluchten.size() < ((0 if _spel.missies.actief else IN_DE_LUCHT) if vlieg else OP_DE_GROND):
			_nieuw(p, vlieg)
	for v: Vlucht in vluchten.duplicate():
		if v.valt:
			_val(v, dt)
		else:
			_vlieg(v, dt)
			if vlieg and _mag_botsen() and _raakt(mijn, v.auto):
				_boem(v)
				vlieg = false
		if v.auto.pos.distance_squared_to(p) > WEG * WEG:
			vluchten.erase(v)
	for s: Springer in springers.duplicate():
		s.pos += s.drijf * dt
		s.hoogte -= DAAL * dt
		if s.hoogte < (_spel.terrein.hoogte(s.pos) if s.hoogte < 100.0 and _spel.terrein.is_klaar(s.pos) else 0.0):
			springers.erase(s)
	if vlieg and mijn.soort == Auto.Soort.PASSAGIER and not _spel.missies.actief:
		_praat -= dt
		if _praat <= 0.0:
			_praat = randf_range(18.0, 30.0)
			_spel.melding.emit(ZINNEN[randi() % ZINNEN.size()])


## In een missie heb je het al druk genoeg.
func _mag_botsen() -> bool:
	return _spel.botsen and _spel.mag_sturen() and _spel.missies.actief == null and not _spel.auto.wrak


## Een toestel erbij: aan de rand, en hij vliegt ongeveer over je heen.
func _nieuw(p: Vector2, vlieg: bool) -> void:
	var van := p + Vector2.from_angle(randf() * TAU) * BEGIN
	var naar := p + Vector2.from_angle(randf() * TAU) * randf_range(20.0, 160.0)
	if vlieg:                                    # kom je tegen: mik op waar je straks bent
		naar += _spel.auto.vooruit() * _spel.auto.snelheid * 4.0
	var v := Vlucht.new()
	var i := randi() % Auto.MAATSCHAPPIJEN.size()
	var groot := randf() < 0.65
	v.auto = Auto.new(Auto.Soort.PASSAGIER if groot else Auto.Soort.VLIEGTUIG, Auto.MAATSCHAPPIJEN[i][1])
	v.auto.pos = van
	v.auto.hoek = (naar - van).angle()
	v.auto.snelheid = 48.0 if groot else 34.0
	v.auto.in_lucht = true
	v.auto.zwaailicht = true                     # dan draait de propeller
	v.hoog = clampf(_spel.auto.hoogte + randf_range(-18.0, 18.0), 45.0, Auto.PLAFOND) if vlieg else randf_range(65.0, 120.0)
	v.auto.hoogte = maxf(v.hoog, _onder(van) + VRIJ)
	v.draai = randf_range(-0.02, 0.02)
	vluchten.append(v)


func _onder(p: Vector2) -> float:
	return maxf(maxf(_spel.terrein.bereken(p.x, p.y), _spel.gebouwen.dak(p, 300.0)), 0.0)


func _vlieg(v: Vlucht, dt: float) -> void:
	var a := v.auto
	a.hoek = wrapf(a.hoek + v.draai * dt, -PI, PI)
	a.pos += a.vooruit() * a.snelheid * dt
	v._teller -= 1
	if v._teller <= 0:                           # op tijd omhoog voor een berg of een toren
		v._teller = 30
		for ver: float in [40.0, 110.0]:
			v.hoog = maxf(v.hoog, _onder(a.pos + a.vooruit() * ver) + VRIJ)
	a.vz = clampf((v.hoog - a.hoogte) * 0.5, -6.0, 16.0)
	a.hoogte += a.vz * dt


## Brandend en tollend naar beneden.
func _val(v: Vlucht, dt: float) -> void:
	var a := v.auto
	a.vz = maxf(a.vz - 11.0 * dt, -34.0)
	a.snelheid = move_toward(a.snelheid, 14.0, 9.0 * dt)
	a.hoek = wrapf(a.hoek + v.draai * dt, -PI, PI)
	a.pos += a.vooruit() * a.snelheid * dt
	a.hoogte += a.vz * dt
	var g := _spel.grond_onder(a.pos, a.hoogte) if a.hoogte < 100.0 else -INF
	if a.hoogte > maxf(g, 0.0):
		return
	a.hoogte = maxf(g, 0.0)
	_spel.ontploft.emit(a.pos, a.hoogte)
	_spel.geluid.emit("ontploffing", a.pos, 1.0)
	if g <= 0.0:
		_spel.geluid.emit("plons", a.pos, 1.0)
	_spel.knal._mensen(a)
	_spel.knal._dieren(a)
	vluchten.erase(v)


## Zit een punt (vanaf het midden, met de neus naar +x) in de romp of de vleugels?
static func _in_vorm(a: Auto, p: Vector2) -> bool:
	var q := (p - a.pos).rotated(-a.hoek)
	if absf(q.x) < a.lengte * 0.5 + 0.8 and absf(q.y) < a.breedte * 0.5 + 0.8:
		return true
	return absf(q.y) < SPAN[a.soort] + 0.5 and q.x > DIEP[a.soort].x - 0.8 and q.x < DIEP[a.soort].y + 0.8


static func _raakt(a: Auto, b: Auto) -> bool:
	if absf(a.hoogte - b.hoogte) > (3.6 if Auto.Soort.PASSAGIER in [a.soort, b.soort] else 2.2) or a.pos.distance_squared_to(b.pos) > 900.0:
		return false
	for paar: Array in [[a, b], [b, a]]:
		var x: Auto = paar[0]
		for q: Vector2 in [Vector2.ZERO, Vector2(0.5, 0), Vector2(0.25, 0), Vector2(-0.25, 0), Vector2(-0.5, 0)]:
			if _in_vorm(paar[1], x.pos + x.vooruit() * q.x * x.lengte):
				return true
		for zij: float in [-1.0, -0.5, 0.5, 1.0]:
			if _in_vorm(paar[1], x.pos + x.rechts() * zij * SPAN[x.soort]):
				return true
	return false


## Tegen elkaar: allebei in brand. De speler vliegt eruit en valt naar beneden (E = parachute, als je er een hebt).
func _boem(v: Vlucht) -> void:
	var mijn := _spel.auto
	for a: Auto in [mijn, v.auto]:
		a.schade = Auto.KAPOT
		a.wrak = true
		a.zwaailicht = false
		if a.soort == Auto.Soort.PASSAGIER:
			_springt(a)
	v.valt = true
	v.draai = 1.3 if randf() < 0.5 else -1.3
	v.auto.vz = 2.0
	_spel.knal._boem(mijn)
	if _spel.gadgets.aantal("parachute") > 0:
		_spel.melding.emit("Botsing in de lucht! E = parachute")
	else:
		_spel.melding.emit("Botsing in de lucht! En je hebt geen parachute... Zwaai met je armen!")
	if not springers.is_empty():
		_spel.melding.emit("Alle passagiers zweven naar beneden. Eentje houdt zijn koffie nog vast.")


func _springt(a: Auto) -> void:
	for i in 9:
		var s := Springer.new()
		s.pos = a.pos + a.vooruit() * (i - 4.0) * 3.5 + a.rechts() * randf_range(-9.0, 9.0)
		s.hoogte = a.hoogte + randf_range(-6.0, 5.0)
		s.drijf = a.vooruit() * randf_range(1.0, 4.0) + Vector2.from_angle(randf() * TAU) * 1.5
		s.kleur = Color.from_hsv(fmod(i * 0.23 + 0.05, 1.0), 0.65, 0.95)
		springers.append(s)


## Wat er nu brandend naar beneden valt (voor Ontploffing.branden).
func vallend() -> Array:
	return vluchten.filter(func(v): return v.valt).map(func(v): return v.auto)


## Het dichtstbijzijnde straalvliegtuig in de lucht, voor het geluid (null = geen).
func dichtste() -> Auto:
	var beste: Auto = null
	for v in vluchten:
		if beste == null or v.auto.pos.distance_squared_to(_spel.speler_pos()) < beste.pos.distance_squared_to(_spel.speler_pos()):
			beste = v.auto
	return beste


func opnieuw() -> void:
	vluchten.clear()
	springers.clear()
	_wacht = 0.0
