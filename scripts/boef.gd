class_name Boef
extends RefCounted
## Een boef die te voet wegrent (missiestap `boef`). Hij rent over de stoep de stad door; loop je hem klem of haal je
## hem in, dan heb je hem. In het begin is hij bijna net zo snel als jij, daarna wordt hij moe.

const SNEL := 0.9                    ## van jouw renvaart
const MOE := 0.72
const ADEM := 9.0                    ## na zoveel seconden is hij moe
const PAK := 1.5                     ## zo dichtbij is gepakt (m)
const VER := 60.0                    ## verder weg dan dit raak je hem kwijt
const ROEP := ["Je krijgt me toch niet!", "Pff... pff...", "Ik heb niks gedaan!", "Kijk, daar! Een olifant!", "Mijn veters!"]

var v: Voetganger
var gepakt := false
var kwijt := 0.0                     ## zo lang ben je al te ver weg (s)
var _tijd := 0.0
var _keer := 0.0                     ## net omgedraaid: even niet nog eens
var _roep := 2.0
var _oud := Vector2.INF
var _vast := 0.0
var _spel: Spel


func _init(spel: Spel, p: Vector2) -> void:
	_spel = spel
	var vg := spel.voetgangers
	v = Voetganger.new(vg._rng)
	var h := spel.grond_onder(p, spel.terrein.hoogte(p) + 0.5)
	v.pos = p + spel._duw_speler(p, h)
	v.hoogte = h
	v.grond = h
	v.shirt = Color(0.12, 0.12, 0.14)
	v.broek_nr = 1
	v.broek = Voetganger.BROEKEN[1]
	v.heeft_paraplu = false
	v.oplettend = 1.6                              # springt goed opzij voor auto's
	v.staat = Voetganger.Staat.BOEF
	vg.op_weg_bij(v, spel.verkeer.banen.dichtstbij(p, Vector2.ZERO).weg)
	_ga_weg_van(spel.speler_pos())
	v.zeg("Wegwezen!")
	vg.mensen.push_front(v)


## Elke tik vanuit Missies. True = gepakt.
func tik(dt: float) -> bool:
	_tijd += dt
	_keer -= dt
	_roep -= dt
	if not _spel.voetgangers.mensen.has(v):        # te ver weg: hij loopt niet echt meer mee
		kwijt += dt
		return false
	if v.staat in [Voetganger.Staat.LOOPT, Voetganger.Staat.BOOS]:       # opzij gesprongen of omgevallen: verder rennen
		v.staat = Voetganger.Staat.BOEF
		v.licht = -1
	var weg := v.pos - _spel.speler_pos()
	kwijt = kwijt + dt if weg.length() > VER else 0.0
	if _roep <= 0.0:
		_roep = 5.0
		v.zeg(ROEP[randi() % ROEP.size()])
	if _spel.te_voet and not _spel.reist() and weg.length() < PAK and absf(v.hoogte - _spel.speler.hoogte) < 1.5:
		gepakt = true
	return gepakt


func ontsnapt() -> bool:
	return kwijt > 5.0


## Vanuit Voetgangers: een stukje rennen.
func ren(dt: float) -> void:
	var vg := _spel.voetgangers
	v.ren_snelheid = _spel.speler.ren_snelheid * (SNEL if _tijd < ADEM else MOE)
	var doel := vg._stoep(v)
	if v.pos.distance_squared_to(doel) < 3.0:
		vg._volgend_punt(v)
		v.licht = -1                               # rood licht? Boeven wachten niet
		doel = vg._stoep(v)
	# Kom je hem tegemoet, dan draait hij om.
	var jij := _spel.speler_pos() - v.pos
	if _keer <= 0.0 and jij.length() < 9.0 and jij.normalized().dot((doel - v.pos).normalized()) > 0.4:
		_ga_weg_van(_spel.speler_pos())
		doel = vg._stoep(v)
	_vast = _vast + dt if _oud != Vector2.INF and v.pos.distance_to(_oud) < 1.0 * dt else maxf(0.0, _vast - dt)
	_oud = v.pos
	if _vast > 2.5:                                # komt er niet langs: andere kant op
		_vast = 0.0
		v.richting = -v.richting
		vg._volgend_punt(v)
	vg._ren_achter(v, doel - v.pos, dt)


func _ga_weg_van(p: Vector2) -> void:
	_keer = 2.5
	var beste := v.punt
	var ver := -INF
	var hier := v.punt
	var n := _spel.wegen.wegen[v.weg].punten.size()
	for r: int in [1, -1]:
		v.punt = clampi(hier + r * 4, 0, n - 1)
		var d := _spel.voetgangers._stoep(v).distance_to(p)
		if v.punt != hier and d > ver:
			ver = d
			beste = v.punt
			v.richting = r
	v.punt = beste


## De stap is voorbij. Gepakt = hij zit achterin; anders loopt hij gewoon verder.
func laat_los() -> void:
	if gepakt:
		v.weg_ermee = true
	elif v.staat == Voetganger.Staat.BOEF:
		v.staat = Voetganger.Staat.LOOPT
