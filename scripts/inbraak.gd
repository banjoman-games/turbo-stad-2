class_name Inbraak
extends RefCounted
## Inbreken in huizen (I op de kaart). Eerst wrik je het slot open: blijf stilstaan en zorg dat niemand kijkt.
## Overdag is er niemand thuis, maar na een tijdje gaat het alarm. 's Nachts slaapt de bewoner: rennen en krakende
## planken maken herrie, en dan wordt hij wakker. De buit krijg je pas als je weer buiten staat.

const AANTAL := 10
const SLOT := 4.0                    ## zo lang duurt het openwrikken (s)
const KLUIS := 4.0                   ## en de kluis
const KIJKT := 13.0                  ## zo dichtbij zien mensen wat je doet (m)
const ALARM_NA := 30.0               ## overdag: zo lang duurt het tot het alarm gaat
const POLITIE_NA := 12.0             ## daarna staat de politie voor de deur
const WEER_VOL := 900.0              ## na zoveel seconden spelen valt er weer iets te halen
const NAMEN := ["Pannenkoek", "Van Puffelen", "Snurkmans", "Kruimel", "De Knoop", "Bromsnor", "Spruit", "Wiebelstoel", "Appelflap", "Dondersteen"]
const KLEUR := Color(0.22, 0.22, 0.3)
## [naam, waarde, herrie bij het pakken, maat, hoogte, kleur]
const SPULLEN := [
	["gouden frikandel", 3500, 0.1, Vector2(0.6, 0.2), 0.2, Color(1.0, 0.78, 0.15)],
	["postzegels", 1200, 0.0, Vector2(0.4, 0.3), 0.08, Color(0.3, 0.45, 0.75)],
	["zilveren theepot", 1800, 0.2, Vector2(0.35, 0.3), 0.35, Color(0.8, 0.83, 0.88)],
	["parelketting", 2600, 0.0, Vector2(0.3, 0.3), 0.06, Color(0.96, 0.92, 0.88)],
	["lelijk schilderij", 4000, 0.15, Vector2(0.9, 0.15), 0.8, Color(0.75, 0.3, 0.65)],
	["radio", 700, 0.25, Vector2(0.6, 0.3), 0.35, Color(0.85, 0.35, 0.2)],
	["spaarvarken", 900, 0.35, Vector2(0.45, 0.3), 0.35, Color(0.98, 0.6, 0.7)],
	["gouden wc-rol", 2900, 0.05, Vector2(0.3, 0.3), 0.3, Color(1.0, 0.82, 0.25)],
	["opgezette kip", 1500, 0.3, Vector2(0.45, 0.3), 0.55, Color(0.93, 0.9, 0.82)]]

class Buit:
	var naam: String
	var waarde: int
	var herrie: float
	var maat: Vector2
	var hoog: float
	var kleur: Color
	var plek: int                    ## op welk meubel (0..3), 4 = de kluis
	var weg := false

var leeg := {}                       ## id van het huis -> de speeltijd waarop er weer iets te halen valt
var bezig: Winkels.Winkel            ## aan dit slot ben je aan het wrikken
var gewrikt := 0.0                   ## 0..1
var argwaan := 0.0                   ## 0..1: er staat iemand naar je te kijken
var spullen: Array[Buit] = []
var zak := 0                         ## zoveel is de buit waard (€)
var nacht := false                   ## de bewoner ligt in bed
var herrie := 0.0                    ## 0..1
var alarm := false
var tijd := 0.0                      ## tot het alarm gaat, en daarna tot de politie er is
var kraakt := 0.0                    ## 0..1: de kluis
var bewoner: Binnen.Mens
var planken: Array[Vector2] = []
var _op_plank := -1
var _sprong := false
var _klik := 0.0
var _mep := 0.0
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


func binnen() -> bool:
	return _spel.binnen.kamer != null and _spel.binnen.winkel != null and _spel.binnen.winkel.soort == Winkels.Soort.INBRAAK


func is_leeg(w: Winkels.Winkel) -> bool:
	return float(leeg.get(w.id, 0.0)) > _spel.speeltijd


# ---------------------------------------------------------------- het slot

## E voor de deur.
func probeer(w: Winkels.Winkel) -> void:
	if bezig:
		_stop()
	elif is_leeg(w):
		_spel.melding.emit("Hier valt niets meer te halen. Kom later nog eens terug")
	elif _spel.politiedienst.bezig() or _spel.havendienst.bezig():
		_spel.melding.emit("Niet onder werktijd!")
	else:
		bezig = w
		gewrikt = 0.0
		argwaan = 0.0
		_spel.melding.emit("Blijf stilstaan... en zorg dat niemand kijkt")


func _stop() -> void:
	bezig = null
	gewrikt = 0.0
	argwaan = 0.0


## Buiten, elke tik.
func tik(dt: float) -> void:
	if bezig == null:
		return
	var s := _spel.speler
	if not _spel.te_voet or not _spel.mag_sturen() or _spel.politie.sterren() > 0 or s.in_lucht or absf(s.snelheid) > 0.5 or s.pos.distance_to(bezig.pos) > Winkels.BIJ_DE_DEUR:
		_stop()
		return
	gewrikt += dt / SLOT * _spel.team.kraak_factor()
	argwaan = clampf(argwaan + (dt / 1.3 if kijker() else -dt * 0.5), 0.0, 1.0)
	_klik -= dt
	if _klik <= 0.0:
		_klik = 0.7
		_spel.geluid.emit("klik", s.pos, 0.4)
	if argwaan >= 1.0:
		var v := kijker()
		if v:
			v.zeg(["Hé! Een inbreker!", "Dat is jouw huis niet!", "Politie! POLITIE!"][randi() % 3])
		_stop()
		_spel.politie.misdaad(1.0 / _spel.team.ster_factor(), true)
	elif gewrikt >= 1.0:
		var w := bezig
		_stop()
		ga(w)


## Wie staat er naar je te kijken? (null = niemand)
func kijker() -> Voetganger:
	var p := _spel.speler.pos
	if _spel.in_bosje:                                 # rook, of oma die stilstaat
		return null
	for v in _spel.voetgangers.mensen:
		var naar := p - v.pos
		if naar.length() < KIJKT and v.staat != Voetganger.Staat.LIGT and v.vooruit().dot(naar.normalized()) > 0.2 and _spel.politie.vrij_zicht(v.pos, p):
			return v
	return null


# ---------------------------------------------------------------- binnen

func ga(w: Winkels.Winkel) -> void:
	_stop()
	_nieuw(w)
	_spel.binnen.ga(w)
	_spel.melding.emit("Ssst... er slaapt iemand. Niet rennen en niet op de donkere planken!" if nacht else "Niemand thuis! Maar over %d tellen gaat het alarm" % roundi(ALARM_NA))


func _nieuw(w: Winkels.Winkel) -> void:
	nacht = _spel.klimaat.uur >= 22.0 or _spel.klimaat.uur < 6.5
	zak = 0
	herrie = 0.0
	alarm = false
	tijd = ALARM_NA
	kraakt = 0.0
	_mep = 0.0
	_op_plank = -1
	_sprong = false
	bewoner = null
	spullen.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(w.id) + _spel.klimaat.dag
	var kan := SPULLEN.duplicate()
	for i in 4:
		var d: Array = kan.pop_at(rng.randi() % kan.size())
		_leg(d[0], d[1], d[2], d[3], d[4], d[5], i)
	_leg("kluis", 4000 + 500 * (rng.randi() % 9), 0.1, Vector2(0.8, 0.7), 0.9, Color(0.3, 0.34, 0.4), 4)


func _leg(naam: String, waarde: int, lawaai: float, maat: Vector2, hoog: float, kleur: Color, plek: int) -> void:
	var b := Buit.new()
	b.naam = naam
	b.waarde = waarde
	b.herrie = lawaai
	b.maat = maat
	b.hoog = hoog
	b.kleur = kleur
	b.plek = plek
	spullen.append(b)


## De kamer. Wordt opnieuw gemaakt als je iets meeneemt.
func richt_in(b: Binnen, w: Winkels.Winkel) -> void:
	var nr := absi(hash(w.id))
	var maat: Vector2 = [Vector2(12, 10), Vector2(11, 9), Vector2(14, 11)][nr % 3]
	var stof: Color = [Color(0.4, 0.5, 0.7), Color(0.75, 0.35, 0.25), Color(0.3, 0.55, 0.4), Color(0.6, 0.35, 0.6)][nr % 4]
	var hout := Color(0.45, 0.31, 0.2)
	b._ruimte(maat, Color(0.66, 0.48, 0.32), [Color(0.93, 0.87, 0.72), Color(0.75, 0.83, 0.86), Color(0.86, 0.76, 0.76)][nr % 3])
	b.kamer.donker = nacht
	var h := maat * 0.5
	var bed := Vector2(h.x - 1.3, -h.y + 0.8)
	b._bed(bed, stof)
	b._kleed(Vector2(-h.x + 2.4, h.y - 2.4), Vector2(2.6, 2.2), stof.lightened(0.35))
	b._blok(Vector2(-h.x + 3.6, h.y - 2.4), Vector2(0.8, 2.0), 0.5, stof)
	b._blok(Vector2(-h.x + 4.0, h.y - 2.4), Vector2(0.25, 2.0), 1.0, stof.darkened(0.15))
	b._ton(Vector2(0.9, 0.2), 1.3, 0.75, hout.lightened(0.2))
	b._stoel(Vector2(2.0, 0.2), PI, hout)
	b._plant(Vector2(h.x - 0.6, h.y - 0.6))
	# Vier meubels met iets erop, en de kluis. De tweede waarde is waar je moet staan.
	var plekken := [[Vector2(-h.x + 0.45, h.y - 2.4), Vector2(0.95, 0)], [Vector2(-h.x + 1.4, -h.y + 0.4), Vector2(0, 1.0)],
			[Vector2(-0.4, -h.y + 0.4), Vector2(0, 1.0)], [Vector2(h.x - 0.4, 0.6), Vector2(-0.95, 0)], [Vector2(h.x - 2.6, h.y - 0.5), Vector2(0, -1.0)]]
	for i in 4:
		var breed := Vector2(0.6, 1.4) if i in [0, 3] else Vector2(1.6, 0.6)
		b._blok(plekken[i][0], breed, 0.8, hout)
	for s in spullen:
		var p: Vector2 = plekken[s.plek][0]
		if s.plek == 4:
			b._blok(p, s.maat, s.hoog, s.kleur)
			b._blok(p + Vector2(0, -0.36), Vector2(0.55, 0.05), 0.7, Color(0.1, 0.1, 0.12) if s.weg else Color(0.62, 0.66, 0.72), 0.2)
		elif not s.weg:
			b._blok(p, s.maat if s.plek in [1, 2] else Vector2(s.maat.y, s.maat.x), 0.8 + s.hoog, s.kleur, 0.8).botst = false
		if not s.weg:
			b._punt(p + plekken[s.plek][1], "kluis kraken" if s.plek == 4 else "%s pakken" % s.naam, "buit%d" % s.plek)
	planken = [Vector2(-1.6, 1.2), Vector2(h.x - 2.4, -1.6), Vector2(-h.x + 2.0, -1.2), Vector2(1.6, h.y - 2.2)]
	for p in planken:
		b._kleed(p, Vector2(1.5, 0.45), Color(0.36, 0.24, 0.15))
	if nacht:
		var oud := bewoner
		bewoner = b._mens(bed, PI, [], Color(0.75, 0.8, 0.95))
		if oud and alarm:
			bewoner.pop.pos = oud.pop.pos
			bewoner.pop.hoek = oud.pop.hoek
		else:
			bewoner.ligt = true
			bewoner.pop.hoogte = 0.62


## E bij een van de spullen.
func pak(plek: int) -> void:
	for s in spullen:
		if s.plek != plek or s.weg:
			continue
		if plek == 4 and kraakt < 1.0:
			if kraakt <= 0.0:
				kraakt = 0.01
				_spel.melding.emit("Blijf stilstaan... links, rechts, links...")
			return
		s.weg = true
		zak += s.waarde
		leeg[_spel.binnen.winkel.id] = _spel.speeltijd + WEER_VOL
		_lawaai(s.herrie)
		_spel.geluid.emit("kluis" if plek == 4 else "klik", _spel.speler.pos, 0.6)
		_spel.melding.emit("In de zak: %s (%s)" % ["de inhoud van de kluis" if plek == 4 else s.naam, Winkels.euro(s.waarde)])
		_spel.binnen.vernieuw()
		return


func _lawaai(n: float) -> void:
	if nacht:
		herrie += n * (0.5 if _spel.team.steelt_stil() else 1.0)


## Binnen, elke tik (vanuit Binnen.tik).
func tik_binnen(dt: float) -> void:
	var s := _spel.binnen.loper
	var v := absf(s.snelheid)
	if kraakt > 0.0 and kraakt < 1.0:
		if v > 0.5 or s.in_lucht:
			kraakt = 0.0
		else:
			kraakt += dt / KLUIS * _spel.team.kraak_factor()
			if kraakt >= 1.0:
				pak(4)
				s = _spel.binnen.loper                 # de kamer is opnieuw gemaakt
	if alarm:
		_tik_alarm(dt)
		return
	if not nacht:
		tijd -= dt
		if tijd <= 0.0:
			_alarm("TRRRING! Het alarm! Wegwezen!")
		return
	if v > 3.0:
		_lawaai(0.5 * dt)
	else:
		herrie = maxf(0.0, herrie - 0.07 * dt)
	if _sprong and not s.in_lucht:
		_lawaai(0.4)
	_sprong = s.in_lucht
	var op := -1
	for i in planken.size():
		var q := (s.pos - planken[i]).abs()
		if q.x < 0.75 and q.y < 0.3 and not s.in_lucht:
			op = i
	if op >= 0 and op != _op_plank:
		_lawaai(0.35)
		_spel.geluid.emit("krak", _spel.speler.pos, 0.5)
	_op_plank = op
	if herrie >= 1.0:
		bewoner.ligt = false
		bewoner.pop.hoogte = 0.0
		bewoner.pop.pos += Vector2(-0.3, 1.2)
		_alarm("Oeps, wakker! Wegwezen!")
		bewoner.roep = "WIE IS DAAR?!"
		bewoner.roep_tijd = 2.5
		_spel.binnen.veranderd.emit()
	else:
		bewoner.roep = "Hmm? Hoorde ik iets?" if herrie > 0.55 else "Zzzzz..." if fmod(_spel.klimaat.uur * 60.0, 6.0) < 3.0 else ""
		bewoner.roep_tijd = 1.0


func _alarm(tekst: String) -> void:
	alarm = true
	tijd = POLITIE_NA
	_klik = 0.0
	leeg[_spel.binnen.winkel.id] = _spel.speeltijd + WEER_VOL
	_spel.melding.emit(tekst)
	_spel.politie.misdaad(2.0, true)


func _tik_alarm(dt: float) -> void:
	tijd -= dt
	_klik -= dt
	if _klik <= 0.0 and not nacht:
		_klik = 3.0
		_spel.geluid.emit("brandbel", _spel.speler.pos, 0.6)
	if tijd <= 0.0:
		zak = 0
		_spel.binnen.uit()
		_spel.melding.emit("De politie stond al voor de deur. De buit gaat terug")
		_spel._gepakt()
		return
	if bewoner == null:
		return
	# In zijn pyjama achter je aan, met een pantoffel.
	var m := bewoner.pop
	var naar := _spel.binnen.loper.pos - m.pos
	_mep -= dt
	if naar.length() > 1.0:
		m.hoek = naar.angle()
		m.snelheid = 2.6
		m.stap += m.snelheid * dt
		m.pos += naar.normalized() * m.snelheid * dt
		m.pos += _spel.binnen.duw(m.pos, bewoner)
	else:
		m.snelheid = 0.0
		if _mep <= 0.0:
			_mep = 1.4
			bewoner.roep = ["Pak aan! Pantoffel!", "Geef terug!", "Boef!"][randi() % 3]
			bewoner.roep_tijd = 1.3
			_spel.geluid.emit("oef", _spel.speler.pos, 0.5)
			if _spel.gezond.leven > 15.0:              # een pantoffel slaat je niet knock-out
				_spel.gezond.pijn(4.0)


## Door de deur: nu is de buit van jou. (Vanuit Binnen.uit, hoe je ook buiten kwam.)
func buiten() -> void:
	var n := zak
	zak = 0
	spullen.clear()
	bewoner = null
	alarm = false
	if n > 0:
		_spel.verdien(n, "buit")


# ---------------------------------------------------------------- in beeld

func hint(w: Winkels.Winkel) -> String:
	if bezig:
		return "Er kijkt iemand! Loop weg!" if argwaan > 0.0 else "Slot openwrikken..."
	return "%s: hier ben je net geweest" % w.naam if is_leeg(w) else "E = inbreken bij %s" % w.naam


func hint_binnen() -> String:
	return "In de zak: %s" % Winkels.euro(zak)


## De extra balk rechtsonder: [hoe vol, kleur, tekst], of leeg.
func balk() -> Array:
	var rood := Color(0.95, 0.3, 0.15)
	if bezig:
		return [argwaan, rood, "Gezien"] if argwaan > 0.0 else [gewrikt, Color(0.95, 0.8, 0.25), "Slot"]
	if not binnen():
		return []
	if alarm:
		return [tijd / POLITIE_NA, rood, "Politie over %d" % ceili(tijd)]
	if kraakt > 0.0 and kraakt < 1.0:
		return [kraakt, Color(0.95, 0.8, 0.25), "Kluis"]
	if nacht:
		return [herrie, rood if herrie > 0.55 else Color(0.5, 0.75, 0.95), "Herrie"]
	return [tijd / ALARM_NA, Color(0.95, 0.65, 0.15), "Alarm over %d" % ceili(tijd)]


# ---------------------------------------------------------------- opslag

func bewaar() -> Dictionary:
	return leeg.duplicate()


## Voor een ander spel: wat er nog in de zak zat, telt niet meer.
func wis() -> void:
	_stop()
	zak = 0
	leeg.clear()


func begin(d: Dictionary) -> void:
	for id: String in d:
		leeg[id] = float(d[id])
