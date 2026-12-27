class_name Baas
extends RefCounted
## Iemand die op straat bij zijn wagen staat en bij wie je een dienst begint (Fred Stank, Taxi Toon).
## Hij bestaat alleen als je in de buurt bent. Tijdens zijn eigen dienst is hij weg (hij rijdt mee).

const ZIET := 45.0                   ## zo dichtbij staat hij er (m)

var plek := [Vector2.INF, 0.0]       ## hier staat de wagen: [plek, hoek]
var sta := Vector2.INF               ## en hier hijzelf
var v: Voetganger                    ## of null
var _shirt: Color
var _praat: Array
var _praat_tijd := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel, bij: Vector2, shirt: Color, praat: Array, vast := []) -> void:
	_spel = spel
	_shirt = shirt
	_praat = praat
	_rng.seed = hash(bij)
	if not vast.is_empty():                        # een vaste plek, met de baas ernaast
		plek = vast
		sta = plek[0] + Vector2.from_angle(plek[1]).orthogonal() * 5.0
		return
	plek = spel.stoepplek(bij)
	sta = plek[0] + Vector2.from_angle(plek[1]).orthogonal() * 3.0
	var beste := INF
	for i in 24:                                   # een ruime plek rond de wagen, zo dicht mogelijk bij de straat
		var p: Vector2 = plek[0] + Vector2.from_angle(i * TAU / 12.0) * (4.0 if i < 12 else 6.0)
		var d := spel.wegen.afstand_tot_weg(p)
		if d > 1.5 and d < beste and spel.gebouwen.vrij(p, 2.2) and spel.natuur.botsing(p, 1.2, spel.terrein.bereken(p.x, p.y)) == Vector2.ZERO \
				and spel.wagenpark.rond(p, 3.0).is_empty():
			beste = d
			sta = p


## Elke tik vanuit Spel. bezig = zijn eigen dienst loopt.
func tik(dt: float, bezig: bool) -> void:
	var vg := _spel.voetgangers
	if v and not vg.mensen.has(v):
		v = null
	if v and v.staat == Voetganger.Staat.LOOPT:    # omver gereden of opzij gesprongen: hij blijft waar hij is
		v.staat = Voetganger.Staat.WACHT
	if _spel.missies.actief:
		if v and bezig:
			v.weg_ermee = true
		return
	var d := _spel.speler_pos().distance_to(sta)
	if v == null:
		if d < minf(ZIET, vg.afstand) and _spel.terrein.is_klaar(sta):
			_zet_neer()
		return
	_praat_tijd -= dt
	if d < 9.0 and _praat_tijd <= 0.0 and v.staat == Voetganger.Staat.WACHT:
		_praat_tijd = 7.0
		v.hoek = (_spel.speler_pos() - v.pos).angle()
		v.zeg(_praat[randi() % _praat.size()])


func _zet_neer() -> void:
	v = Voetganger.new(_rng)
	var h := _spel.terrein.hoogte(sta)
	v.pos = sta + _spel._duw_speler(sta, h)
	v.hoogte = h
	v.grond = h
	v.shirt = _shirt
	v.heeft_paraplu = false
	v.hoek = (v.pos - plek[0]).angle()
	v.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(v.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(v)


## Staat de speler naast hem, en kun je beginnen?
func naast() -> bool:
	return v != null and _spel.te_voet and not _spel.reist() and v.staat == Voetganger.Staat.WACHT and _spel.missies.actief == null \
			and v.pos.distance_to(_spel.speler.pos) < 2.2 and absf(v.hoogte - _spel.speler.hoogte) < 1.5
