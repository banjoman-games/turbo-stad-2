class_name Werkdienst
extends RefCounted
## Wat de diensten (Ambulancedienst, Politiedienst) gemeen hebben. Een dienst is een Missie die nooit af is: na elke rit
## plakt `_nieuwe_rit()` er stappen aan. De laatste stap van een rit heeft `rit`. Drie missers = einde.
## De missie staat niet in Missies.lijst, dus hij telt niet mee bij "alle missies gedaan".

const MISSERS := 3
const BOETE := 500
const FOOI := 60                     ## per seconde die je over hebt

var missie: Missies.Missie
var ritten := 0
var missers := 0
var verdiend := 0
var record := 0                      ## meeste ritten in één dienst (bewaard)
var _boete_tijd := -INF
var _rij: Array = []                 ## wie er nog komt
var _laatste := Vector2.ZERO
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel


func bezig() -> bool:
	return missie != null and _spel.missies.actief == missie


func _start(id: String, naam: String, van: String, uitleg: String, eerste: Dictionary) -> void:
	_rng.seed = hash(_spel.speeltijd)              # elke dienst anders
	_rij.clear()
	_boete_tijd = -INF
	_laatste = Vector2.ZERO
	ritten = 0
	missers = 0
	verdiend = 0
	missie = Missies.Missie.new()
	missie.id = id
	missie.naam = naam
	missie.van = van
	missie.uitleg = uitleg
	missie.dienst = self
	missie.stappen = [eerste]
	_nieuwe_rit()
	_spel.missies.begin(missie)


func _nieuwe_rit() -> void:
	pass


## Iemand aangereden of iets anders stouts gedaan tijdens je werk (Politie.misdaad): geen ster, maar het kost je geld.
func boete() -> void:
	if _spel.speeltijd - _boete_tijd < 4.0:
		return
	_boete_tijd = _spel.speeltijd
	var bedrag := mini(BOETE, _spel.geld)
	_spel.geld -= bedrag
	verdiend -= bedrag
	_spel.melding.emit("%s: \"Voorzichtig, jij! Dat kost je %s.\"" % [missie.van, Winkels.euro(bedrag)])


## Missies: een eigen plek voor de lichtzuil. INF = gewoon wat er in de stap staat.
func wijs(_s: Dictionary) -> Vector2:
	return Vector2.INF


## Missies: mag deze stap verder, of is er nog iets te doen?
func mag_door(_s: Dictionary, _dt: float) -> bool:
	return true


## Missies: deze stap is gelukt.
func stap_klaar(_s: Dictionary) -> void:
	pass


func _betaal(loon: int, tekst: String) -> void:
	ritten += 1
	verdiend += loon
	_spel.verdien(loon, tekst)


func _fooi(seconden: float) -> int:
	return roundi(maxf(0.0, seconden) * FOOI / 100.0) * 100


## Er ging iets mis. True = de dienst gaat verder met een nieuwe rit.
func misser(waarom: String) -> bool:
	missers += 1
	_spel.melding.emit(waarom if missers >= MISSERS else "%s\nMisser %d van %d" % [waarom, missers, MISSERS])
	return missers < MISSERS


## Missies.stop(): gestopt, gepakt of drie missers.
func afgelopen() -> void:
	missie = null
	if ritten == 0:
		_spel.melding.emit("Je dienst zit erop. Tot een andere keer!")
		return
	var tekst := "Dienst voorbij: %s, %s verdiend" % [_telling(), Winkels.euro(verdiend)]
	if ritten > record:
		record = ritten
		tekst += "\nNieuw record!"
	_spel.melding.emit(tekst)


func _telling() -> String:
	return "%d ritten" % ritten


## Neemt de volgende uit de lijst, elke keer in een andere volgorde.
func _volgende(lijst: Array) -> Array:
	if _rij.is_empty():
		_rij = lijst.duplicate()
		for i in range(_rij.size() - 1, 0, -1):    # schudden met onze eigen rng
			var k := _rng.randi() % (i + 1)
			var r: Array = _rij[i]
			_rij[i] = _rij[k]
			_rij[k] = r
	return _rij.pop_back()


## Een stoep in de stad, met een goede weg naar de basis, en elke keer ergens anders.
func _zoek_plek(basis: Vector2) -> Vector2:
	var plekken := _spel.verkeer.plekken
	var beste := MissiesNood._stoepen(_spel.missies, [Vector2(620, 860)])[0]      # voor het geval dat
	for poging in 300:
		var q: Vector2 = plekken[_rng.randi() % plekken.size()][2]
		var d := q.distance_to(basis)
		if d < 110.0 or d > 330.0 or not Terrein.in_stad(q) or q.distance_to(_laatste) < 90.0:
			continue
		var p := MissiesNood._stoepen(_spel.missies, [q])[0]
		if _spel.wegen.afstand_tot_weg(p) > 0.5 and _spel.missies._afstand(basis, p) < 600.0:
			beste = p
			break
	_laatste = beste
	return beste


## Een nieuwe voetganger bij p: een passagier.
func _maak(p: Vector2) -> Voetganger:
	var v := Voetganger.new(_rng)
	var h := _spel.terrein.hoogte(p)
	v.pos = p + _spel._duw_speler(p, h)
	v.hoogte = h
	v.grond = h
	v.heeft_paraplu = false
	v.loop_snelheid = 2.6
	_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(p, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(v)
	return v
