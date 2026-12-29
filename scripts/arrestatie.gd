class_name Arrestatie
extends RefCounted
## Gepakt (Spel.arrest): eerst handboeien om, dan met het politiebusje naar het bureau of (vijf sterren) de gevangenis.
## Het laatste stuk van de rit rijd je echt mee (`Spel.meerit`); E = doorspoelen. Lukt er iets niet (geen plek, in het
## water), dan gaat het meteen naar de cel, met zwart beeld.

enum Staat {NIETS, BOEIEN, DONKER, RIT, UITSTAPPEN}

const BOEI_TIJD := 3.4
const RIT_METERS := 260.0           ## ongeveer zo lang is de rit
const TE_LANG := 45.0               ## staat het busje vast in het verkeer, dan is het na zoveel seconden mooi geweest
const KLEUR := Color(0.1, 0.2, 0.5)
const AGENT := ["\"Handjes op je rug. Nee, je eigen handjes.\"", "\"Je hebt het recht om te zwijgen. Doe dat dan ook.\"", "\"Klik! Die past. Ik had maat M.\"", "\"Lach eens! Voor op de koelkast van het bureau.\""]
const PRAAT := ["Agent: \"Niet met de sirene meezingen achterin!\"", "Agent: \"Ruik jij dat ook? O, dat is de vorige.\"", "Agent: \"We waren net op weg naar de donuts. Dus bedankt, hè.\"",
	"Naast je zit een man. \"Ik zit hier voor een verkeersbordje. Ik had het nodig als dienblad.\"", "Agent: \"Gordel om. Boeven zonder gordel krijgen ook nog een bon.\"",
	"Naast je zit niemand. Er ligt wel een schoen. Je vraagt maar niets.", "Agent: \"Zijn we er al? Nee. En wie dat nog één keer vraagt, gaat lopen.\"", "Op de muur staat gekrast: 'Hier zat Klaas Kluns. Al vier keer.'"]

var _bureau: Politiebureaus.Bureau  ## hier gaat de rit heen
var staat := Staat.NIETS
var sterren := 1
var bus: Auto                       ## het politiebusje
var _b: Verkeer.Bestuurder
var _tijd := 0.0
var _praat := 0.0
var _regels: Array = []
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


func bezig() -> bool:
	return staat != Staat.NIETS


## Mag je lopen en knoppen gebruiken? Met boeien om niet.
func houdt_vast() -> bool:
	return staat == Staat.BOEIEN


## De politie heeft je. False = dit kan hier niet, dan maar zonder busje.
func begin() -> bool:
	if bezig():
		return true
	if not _spel.te_voet:
		if _spel.auto.vaart or _spel.auto.in_lucht:
			return false
		_spel._stap_uit(false)
	var s := _spel.speler
	if not _spel.te_voet or s.zwemt or s.in_lucht or _spel.reist():
		return false
	sterren = maxi(1, _spel.politie.sterren())
	s.geboeid = true
	s.rolt = false
	s.klimt = null
	s.snelheid = 0.0
	staat = Staat.BOEIEN
	_tijd = 0.0
	_agent_erbij()
	_spel.geluid.emit("klik", s.pos, 1.0)
	_spel.melding.emit("Agent: " + AGENT.pick_random())
	return true


## Zat je in de auto, dan stapt er nu pas een agent uit.
func _agent_erbij() -> void:
	var dichtst: Politie.Wagen = null
	for w in _spel.politie.wagens:
		if w.agent and w.agent.pos.distance_to(_spel.speler.pos) < 6.0:
			return
		if w.agent == null and w.auto.pos.distance_to(_spel.speler.pos) < 30.0 and (dichtst == null or w.auto.pos.distance_to(_spel.speler.pos) < dichtst.auto.pos.distance_to(_spel.speler.pos)):
			dichtst = w
	if dichtst:
		dichtst.auto.snelheid = 0.0
		dichtst.agent = _spel.voetgangers.agent(dichtst.auto)


## Alles voorbij, ook midden in de rit (ander spel, knock-out, ergens anders neergezet).
func stop() -> void:
	staat = Staat.NIETS
	_spel.speler.geboeid = false
	if _b and _spel.verkeer.bestuurders.has(_b):
		_spel.verkeer.weg_ermee(_b)
	if bus and _spel.meerit == bus:
		_spel.meerit = null
	bus = null
	_b = null
	_bureau = null


func tik(dt: float) -> void:
	if staat == Staat.NIETS:
		return
	_tijd += dt
	match staat:
		Staat.BOEIEN:
			_spel.speler.geboeid = true
			if _tijd > BOEI_TIJD:
				_wordt_donker(Staat.DONKER, "HET BUSJE IN!")
		Staat.DONKER:
			if _spel.gepakt_tijd <= 1.0 and not _in_het_busje():
				_opsluiten()
		Staat.RIT:
			_rit(dt)
		Staat.UITSTAPPEN:
			if _spel.gepakt_tijd <= 1.0:
				_opsluiten()


func _wordt_donker(straks: Staat, tekst: String) -> void:
	staat = straks
	_spel.gepakt_tekst = tekst
	_spel.gepakt_tijd = 2.6
	_spel.geluid.emit("deur", _spel.speler_pos(), 0.9)


func _opsluiten() -> void:
	var hoeveel := sterren
	var naar := _bureau
	stop()
	_spel.politie.wis()
	_spel.gevangenis.opsluiten(hoeveel, naar)


# ---------------------------------------------------------------- de rit

func _in_het_busje() -> bool:
	var naar_cel := sterren >= Politie.MAX_STERREN
	_bureau = _spel.bureaus.dichtste(_spel.speler_pos())      # waar je gepakt bent, niet waar het busje straks is
	var doel := Gevangenis.plek(Vector2(0, Gevangenis.MAAT.y * 0.5 + 6.0)) if naar_cel else _bureau.pos
	var r := _zoek_rit(doel)
	if r.is_empty():
		return false
	_spel.politie.wis()
	_spel.zet_neer(r[2], 0.0)                      # het beeld is zwart: de straten daar worden geladen
	if VerreLanden.van(r[2]) != _spel.klimaat.land:
		_spel.klimaat.naar_land(VerreLanden.van(r[2]))
	_spel._vul_omgeving()
	for a in _spel.wagenpark.rond(r[2], 14.0):     # plaats voor het busje
		var ander := _spel.verkeer.van(a)
		if ander:
			_spel.verkeer.weg_ermee(ander)
	bus = Auto.new(Auto.Soort.BOEVENBUS, KLEUR)
	bus.zwaailicht = true
	_b = _spel.verkeer.maak(r[0], r[1], bus, null, 0, r[3])
	var pad: Rijbanen.Pad = r[4]
	_b.haast = 1.2
	_b.laatste = pad
	_b.rem_pad = pad
	_b.eind_s = clampf(pad.dichtstbij(doel), 3.0, pad.lengte - 3.0)
	_b.rem_s = _b.eind_s + 0.5
	_spel.meerit = bus
	_spel.speler.geboeid = true
	_spel.speler.pos = bus.pos
	_spel.speler.hoek = bus.hoek
	_spel.zoek_zichtbare()
	_spel.verplaatst.emit()
	staat = Staat.RIT
	_tijd = 0.0
	_praat = 1.0
	_regels = PRAAT.duplicate()
	_regels.shuffle()
	return true


## Een plek op straat met een goede route van ongeveer RIT_METERS naar doel: [pad, s, plek, route, laatste pad].
func _zoek_rit(doel: Vector2) -> Array:
	var v := _spel.verkeer
	var bij := v.banen.dichtstbij(doel, Vector2.ZERO)
	var beste := []
	var fout := INF
	var geprobeerd := 0
	for n in 400:
		if geprobeerd >= 14:
			break
		var plek: Array = v.plekken[randi() % v.plekken.size()]
		var d: float = plek[2].distance_to(doel)
		if d < 90.0 or d > RIT_METERS or plek[0] == bij or plek[0] == bij.tegen:
			continue
		geprobeerd += 1
		for naar: Rijbanen.Pad in [bij, bij.tegen]:
			var route := v.banen.zoek(plek[0], -1, naar, false, true)
			if route.is_empty():
				continue
			var m: float = plek[0].lengte - float(plek[1]) + naar.dichtstbij(doel)
			for q: Rijbanen.Pad in route.slice(0, -1):
				m += q.lengte + 12.0
			if absf(m - RIT_METERS) < fout:
				fout = absf(m - RIT_METERS)
				beste = [plek[0], plek[1], plek[2], route, naar]
	return beste if fout < 220.0 else []


func _rit(dt: float) -> void:
	_praat -= dt
	if _praat <= 0.0 and not _regels.is_empty():
		_praat = 5.5
		_spel.melding.emit(_regels.pop_back())
	if _b.aangekomen and absf(bus.snelheid) < 0.5 or _tijd > TE_LANG or not _spel.verkeer.bestuurders.has(_b) or _spel.meerit != bus:
		_wordt_donker(Staat.UITSTAPPEN, "UITSTAPPEN!")


## E tijdens de rit. Geeft terug of het voor ons was.
func doe() -> bool:
	if staat == Staat.RIT:
		_wordt_donker(Staat.UITSTAPPEN, "UITSTAPPEN!")
	return bezig()


func hint() -> String:
	return "Politiebusje   %d km/u   E = doorspoelen" % roundi(bus.km_u()) if staat == Staat.RIT else "Handboeien om!"


func tekst() -> String:
	return "Op weg naar %s" % ("Gevangenis De Kromme Tralie" if sterren >= Politie.MAX_STERREN else "bureau " + _bureau.plaats) if staat == Staat.RIT else ""
