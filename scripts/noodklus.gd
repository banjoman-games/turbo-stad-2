class_name Noodklus
extends RefCounted
## Missiestappen met een dienstwagen: `blus`, `patient` en `vuilnis` (zie bovenaan missies.gd).
## Jij rijdt. Sta je stil bij de patiënt of de zakken, dan stapt je maat uit (een Klus van Hulpdiensten).

const BLUS_VER := 20.0               ## zo ver komt de waterstraal
const BLUS_TIJD := 4.0               ## s spuiten per vuurtje
const WERK_VER := 13.0               ## zo dichtbij moet je stoppen voor je maat
const VUILNISMAN := Color(1.0, 0.5, 0.1)
const DOKTER := Color(0.96, 0.96, 0.98)

class Vuur:
	var pos: Vector2
	var hoogte: float
	var kracht := 1.0

var vuren: Array[Vuur] = []
var patient_plek := Vector2.INF
var patient: Voetganger
var stapels := []                    ## per plek een lijstje met zakken
var totaal := 0
var _klus: Hulpdiensten.Klus
var _stond := Vector2.ZERO           ## hier stond de wagen toen je maat uitstapte
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


func begin(s: Dictionary) -> void:
	ruim_op()
	for p: Vector2 in s.get("blus", []):
		var v := Vuur.new()
		v.pos = p
		v.hoogte = _spel.terrein.bereken(p.x, p.y)
		vuren.append(v)
	patient_plek = s.get("patient", Vector2.INF)
	for p: Vector2 in s.get("vuilnis", []):
		var stapel: Array[Hulpdiensten.Zak] = []
		for i in 2:
			var z := Hulpdiensten.Zak.new()
			z.pos = p + Vector2(i * 0.7, 0.0)
			z.hoogte = _spel.terrein.bereken(z.pos.x, z.pos.y)
			stapel.append(z)
			_spel.hulp.zakken.append(z)
		stapels.append(stapel)
	totaal = nog()


func ruim_op() -> void:
	if _klus:
		_klus.klaar = true
		_klus = null
	vuren.clear()
	if patient and patient.staat == Voetganger.Staat.LIGT:
		patient.tijd = minf(patient.tijd, 1.0)         # dan maar zelf opstaan
	patient = null
	patient_plek = Vector2.INF
	for stapel in stapels:
		for z in stapel:
			_spel.hulp.zakken.erase(z)
	stapels.clear()
	totaal = 0


## Hoeveel vuurtjes, patiënten of stapels moeten er nog?
func nog() -> int:
	return vuren.size() + stapels.size() + (1 if patient_plek != Vector2.INF else 0)


func wijs(p: Vector2) -> Vector2:
	var plekken := vuren.map(func(v): return v.pos) + stapels.map(func(st): return st[0].pos)
	if patient_plek != Vector2.INF:
		plekken.append(patient_plek)
	return Missies._dichtste(plekken, p)


func tik(dt: float) -> void:
	if patient_plek != Vector2.INF and _klus == null:
		_leg_patient()
	var a := _spel.auto
	if _klus:
		_kijk_klus(a)
	elif _spel.missies.in_goede_auto():
		if not vuren.is_empty():
			_blus(a, dt)
		elif absf(a.snelheid) < 1.0:
			_stuur_maat(a)


func _blus(a: Auto, dt: float) -> void:
	var beste: Vuur
	for v in vuren:
		if v.pos.distance_to(a.pos) < BLUS_VER and (beste == null or v.pos.distance_to(a.pos) < beste.pos.distance_to(a.pos)):
			beste = v
	if beste == null or absf(a.snelheid) > 5.0:
		return
	var spuit := a.pos + a.vooruit() * 1.2
	_spel.hulp.spuit(Vector3(spuit.x, a.hoogte + 3.0, spuit.y), Vector3(beste.pos.x, beste.hoogte + 0.4, beste.pos.y))
	beste.kracht -= dt / BLUS_TIJD
	if beste.kracht <= 0.0:
		vuren.erase(beste)
		if not vuren.is_empty():
			_spel.melding.emit("Psssj! Nog %d te gaan" % vuren.size())


## Mensen bestaan alleen in de buurt van de speler, dus hij ligt er pas als je dichtbij komt.
func _leg_patient() -> void:
	if patient and _spel.voetgangers.mensen.has(patient):
		patient.tijd = 100.0
		return
	if patient_plek.distance_to(_spel.speler_pos()) > minf(70.0, _spel.voetgangers.afstand - 5.0) or not _spel.terrein.is_klaar(patient_plek):
		return
	patient = Voetganger.new(_spel.voetgangers._rng)
	patient.pos = patient_plek
	patient.hoogte = _spel.terrein.hoogte(patient_plek)
	patient.grond = patient.hoogte
	patient.staat = Voetganger.Staat.LIGT
	patient.tijd = 100.0
	_spel.voetgangers.op_weg_bij(patient, _spel.verkeer.banen.dichtstbij(patient_plek, Vector2.ZERO).weg)
	patient.zeg("Joehoe! Hier lig ik!")
	_spel.voetgangers.mensen.push_front(patient)


func _stuur_maat(a: Auto) -> void:
	if patient and patient.pos.distance_to(a.pos) < WERK_VER:
		var deur := a.pos + a.rechts() * _kant(a, patient.pos) * (a.breedte * 0.5 + 0.9)
		var bij := patient.pos + (deur - patient.pos).normalized() * 1.1
		_klus = _spel.hulp.bemanning(a, null, deur, DOKTER, [[bij, 2.5, "haal"], [deur, 0.2, ""]])
		_klus.v.zeg("Zeg eens aaa!")
	for stapel in stapels:
		if stapel[0].pos.distance_to(a.pos) < WERK_VER and _klus == null:
			var achter: Vector2 = a.pos - a.vooruit() * (a.lengte * 0.5 - 0.3) + a.rechts() * _kant(a, stapel[0].pos) * (a.breedte * 0.5 + 0.8)
			var punten := []
			for z in stapel:
				punten.append([z.pos, 0.3, "pak"])
				punten.append([achter, 0.2, "gooi"])
			_klus = _spel.hulp.bemanning(a, null, achter, VUILNISMAN, punten)
	_stond = a.pos


func _kant(a: Auto, p: Vector2) -> float:
	return 1.0 if (p - a.pos).dot(a.rechts()) >= 0.0 else -1.0


func _kijk_klus(a: Auto) -> void:
	if not _klus.klaar and a.pos.distance_to(_stond) > 4.0:
		_klus.klaar = true
		_spel.melding.emit("Hé, wacht op je maat! Ga er nog eens naast staan")
	if not _klus.klaar:
		return
	for stapel in stapels:
		for z in stapel:
			if z.drager == _klus.v:                    # niet afgemaakt: de zak ligt er weer
				z.drager = null
	if patient and patient.weg_ermee:
		patient = null
		patient_plek = Vector2.INF
	_klus = null
	var over := stapels.size()
	for stapel in stapels:
		stapel.assign(stapel.filter(func(z): return _spel.hulp.zakken.has(z)))
	stapels = stapels.filter(func(st): return not st.is_empty())
	if stapels.size() < over and not stapels.is_empty():
		_spel.melding.emit("Nog %d te gaan" % stapels.size())


## Je maat is bij de patiënt klaar (Hulpdiensten).
func haal_patient() -> void:
	if patient:
		patient.weg_ermee = true
