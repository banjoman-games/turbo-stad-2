class_name Treindienst
extends Werkdienst
## De treindienst: begin bij Machinist Truus onder station Hoogbouwhausen Oost (N op de kaart) en rijd zelf de trein.
## Gas en rem, precies bij het perron stoppen, en verder als iedereen binnen is. Een rit = van station naar station.
## Bij elk station stapt een gekke reiziger in met een wens (`GASTEN`). De trein is er een van Spoor (`hand` = true:
## wij bepalen `s`). De andere trein rijdt gewoon door; het sein en de noodrem zorgen dat je er niet op botst.

const LOON := 3000
const ERBIJ := 500
const MEEST := 10000
const PER_REIZIGER := 100
const NETJES := 1500                 ## precies bij het perron gestopt
const PRECIES := 1.2                 ## zo precies is dat (m)
const GOED := 5.0                    ## zo dichtbij kunnen de deuren open (m)
const VOORBIJ := 45.0                ## verder doorgeschoten: dan maar naar het volgende station
const TREK := 1.7                    ## m/s2
const REM := 2.4
const UITROL := 0.08
const MAX := 31.0                    ## m/s (112 km/u)
const ACHTERUIT := 3.0
const DEUREN := 5.0
const HALF := 25.0                   ## halve lengte van de trein
const EIND := 155.0                  ## bij de eindpunten is er maar één spoor: zover ervandaan moet je wachten
const ACHTER := 80.0                 ## zoveel ruimte tot de trein voor je
const SOEP := 19.5                   ## m/s (70 km/u)
const PRAAT := ["Tjoek tjoek! Dat zeg ik zelf, de trein doet het niet meer.", "Vertraging? Nee hoor. Wij noemen dat 'extra uitzicht'.", "Sturen hoeft niet. Dat vergeet ik steeds.", "Er lag een blaadje op het spoor. Eén blaadje!"]
## [naam, wens, wat er in beeld staat, wat hij onderweg zegt, wat hij bij het uitstappen zegt]
## gewoon = niets, haast = minder tijd, soep = nooit te hard, hard = juist wel, toeter = drie keer toeteren, schaap = er staat er een op het spoor
const GASTEN := [
	["Soep-Sien", "soep", "heeft een volle pan soep. Niet harder dan 70!", "\"Het klotst. Het klotst!\"", "Geen druppel gemorst! Er zat trouwens een sok in."],
	["Racende Rinus", "hard", "wil een keer écht hard", "\"Is dit alles? Mijn step gaat harder!\"", "WOEHOE! Mijn wenkbrauwen zitten achterop!"],
	["Kleine Kees", "toeter", "wil drie keer de toeter horen (E)", "\"Toeteren! Toeteren! TOETEREN!\"", "Beste dag van mijn leven!"],
	["Boer Bèrend", "schaap", "mist een schaap. Het staat... op het spoor!", "\"Ze heet Wolletje. Ze luistert naar niemand.\"", "Bedankt! Ik had al 299 schapen geteld. Toen viel ik in slaap."],
	["Directeur Druk", "haast", "moet vijf minuten geleden in een vergadering zijn", "\"Kan deze trein ook afsnijden?\"", "Op tijd! Nu nog bedenken waarover het gaat."],
	["Koffer Karel", "gewoon", "zit in zijn eigen koffer, dat is gratis", "\"Mmpf! Mmmpf mpf!\"", "Mmpf!"],
	["Tante Thermos", "soep", "schenkt thee in voor de hele wagon. Niet harder dan 70!", "\"Wie wil er melk? In je kopje, bedoel ik.\"", "Iedereen droog! Op je opa na."],
	["Treinspotter Teun", "toeter", "heeft er 40 jaar op gewacht: toeter drie keer (E)", "\"Dit is een serie 7, met de ronde boutjes!\"", "Ik ga dit aan niemand vertellen. Niemand wil het horen."],
	["Bruid Babette", "haast", "trouwt over drie minuten", "\"Hij zegt vast ja. Als ik er ben!\"", "Ik ben er! O nee. Verkeerde kerk."],
	["Schapendoes Does", "schaap", "blaft naar iets wits op het spoor", "\"Woef! (Dat betekent: remmen.)\"", "Woef! (Dat betekent: dank u.)"],
	["Oma Turbo", "hard", "breit een trui en wil snelheid", "\"Harder, kind! Ik heb niet eeuwig de tijd!\"", "Dat was lekker. De trui is nu een sjaal."],
	["Meneer Stil", "gewoon", "zit in de stiltecoupé en belt heel hard", "\"JA! IK ZIT IN DE STILTECOUPÉ!\"", "IK STAP NU UIT! JA! UIT!"]]

signal schok(kracht: float)          ## tegen het stootblok (Trilling)

var baas: Baas
var trein: Spoor.Trein               ## of null
var v := 0.0                         ## m/s; onder nul = achteruit
var halte := 0                       ## het station waar je heen moet
var gast := []
var sein := 0                        ## 0 = groen, 1 = oranje, 2 = rood
var schaap: Dieren.Dier              ## staat op het spoor, of null
var _schaap_s := 0.0
var _schaap_weg := -1.0              ## >= 0: hij loopt opzij
var _getoeterd := 0
var _hardst := 0.0
var _moet := 0.0                     ## zo hard wil hij
var _soep := 0.0
var _open := -1.0                    ## zo lang zijn de deuren open (< 0 = dicht)
var _klaar := false
var _netjes := false
var _losgelaten := false             ## de rem is los geweest sinds je stilstaat: dan mag je achteruit
var _noodrem := false
var _zegt := -1.0
var _wachters: Array[Voetganger] = []


func _init(spel: Spel) -> void:
	super(spel)
	var bij := spel.spoor.pos(spel.spoor.stations[0].s, 16.0)
	baas = Baas.new(spel, bij, Color(0.95, 0.75, 0.05), PRAAT, [bij, 0.0])
	baas.sta = _vrije_plek(spel.spoor.stations[0])
	baas.plek = [baas.sta, 0.0]


## Een vrij stukje grond vlak bij het station, waar je er goed bij kunt.
func _vrije_plek(st: Spoor.Station) -> Vector2:
	var sp := _spel.spoor
	for ver: float in [13.0, 16.0, 20.0, 25.0, 30.0]:
		for i in 13:
			for kant: float in [1.0, -1.0]:
				var p := sp.pos(st.s + (i / 2 + i % 2) * 4.0 * (1.0 if i % 2 else -1.0), kant * ver)
				var h := _spel.terrein.bereken(p.x, p.y)
				if _spel.wegen.afstand_tot_weg(p) > 1.2 and _spel.gebouwen.vrij(p, 1.6) and _spel._duw_speler(p, h) == Vector2.ZERO \
						and _spel.wagenpark.rond(p, 3.0).is_empty() and _spel.winkels.winkels.all(func(w): return w.pos.distance_to(p) > 6.0) \
						and _spel.buslijn.haltes.all(func(q): return q.pos.distance_to(p) > 6.0):
					return p
	push_warning("Geen plek voor Truus")
	return sp.pos(st.s, 13.0)


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Truus: \"Maak eerst af waar je mee bezig bent!\"")
		return
	var sp := _spel.spoor
	_spel.magneet.kraan.herstel(true)
	trein = sp.treinen[0]
	trein.hand = true
	trein.s = sp.stations[0].s
	trein.richting = 1
	trein.station = -1
	trein.tempo = 1.0
	sp.zet_op_half(sp.treinen[1])                  # de andere begint aan de overkant
	v = 0.0
	halte = 1
	gast = []
	_open = -1.0
	_klaar = false
	_ruim_op()
	_start("treindienst", "Treindienst", "Machinist Truus", "Rijd de trein van station naar station. Bij drie missers is je dienst voorbij.",
		{"tekst": "Ga in de cabine zitten", "trein": true, "klaar": "Truus: \"Gas is vooruit, rem is... ook vooruit, maar korter!\""})
	_spel.trein = trein
	sp.plaats(trein)
	_spel._tik_reis()
	_spel.speler.snelheid = 0.0
	_spel.geluid.emit("dingdong", _spel.speler.pos, 0.8)


func _telling() -> String:
	return "%d %s gereden" % [ritten, "station" if ritten == 1 else "stations"]


## Nog zoveel meter tot het station (onder nul = voorbij).
func nog() -> float:
	return (_spel.spoor.stations[halte].s - trein.s) * trein.richting


func _nieuwe_rit() -> void:
	var st := _spel.spoor.stations[halte]
	var ver := absf(nog())
	_ruim_schaap()
	gast = _volgende(GASTEN)
	if ver < 280.0 and gast[1] in ["hard", "schaap"]:       # daar is nu geen ruimte voor
		gast = GASTEN[5]
	_getoeterd = 0
	_hardst = 0.0
	_soep = 0.0
	_zegt = 7.0
	_klaar = false
	_netjes = false
	_noodrem = false
	var tempo := minf(12.0 + ritten * 0.35, 17.0)
	var tijd := ver / tempo + 28.0
	match gast[1]:
		"haast":
			tijd = ver / (tempo + 4.0) + 22.0
		"soep":
			tijd = ver / minf(tempo, 14.0) + 30.0
		"schaap":
			tijd += 30.0
			_zet_schaap(trein.s + trein.richting * ver * 0.55)
	var wens: String = gast[2]
	if gast[1] == "hard":
		# Wat kun je halen als je de helft optrekt en daarna remt? Daar driekwart van, op vijftallen.
		var top := sqrt(maxf(ver, 1.0) / (0.5 / TREK + 0.5 / REM)) * 0.75
		_moet = floorf(minf(top, 27.8) * 3.6 / 5.0) * 5.0 / 3.6
		wens += ": %d km/u" % roundi(_moet * 3.6)
	missie.stappen.append({"tekst": "Station %d: %s. %s %s" % [ritten + 1, st.naam, gast[0], wens], "trein": true, "rit": true, "tijd": tijd,
		"op": "Te laat! De reizigers bellen allemaal hun moeder"})


# ---------------------------------------------------------------- rijden (elke tik vanuit Spel, voor Spoor.tik)

func tik(dt: float) -> void:
	baas.tik(dt, bezig())
	if trein == null:
		return
	if not bezig():
		_geef_terug()
		return
	if _spel.trein != trein:                       # iemand heeft de speler ergens anders neergezet
		_spel.missies.stop()
		return
	_seinen()
	var gas := 0.0
	if _spel.mag_sturen() and _open < 0.0:
		gas = clampf(maxf(Input.get_action_strength("gas"), Input.get_action_strength("loop_vooruit"))
				- maxf(Input.get_action_strength("rem"), Input.get_action_strength("loop_achteruit")), -1.0, 1.0)
	_rijd(gas, dt)
	_tik_schaap(dt)
	if trein == null or not bezig():
		return
	_wensen(dt)
	if trein == null or not bezig():
		return
	_tik_station(dt)


func _rijd(gas: float, dt: float) -> void:
	if v == 0.0 and gas >= 0.0:
		_losgelaten = true
	if _noodrem:
		v = move_toward(v, 0.0, REM * 1.5 * dt)
		if v == 0.0:
			_noodrem = false
	elif gas > 0.0:
		v += (TREK * (1.0 - 0.5 * maxf(v, 0.0) / MAX) if v >= 0.0 else REM) * gas * dt
	elif gas < 0.0 and v > 0.0:
		v = maxf(0.0, v + REM * gas * dt)
		_losgelaten = false
	elif gas < 0.0 and _losgelaten:
		v = maxf(-ACHTERUIT, v + 0.9 * gas * dt)
	else:
		v = move_toward(v, 0.0, (UITROL if v > 0.6 else 0.5 if v > 0.0 else 1.8) * dt)
	v = minf(v, MAX)
	trein.s += v * dt * trein.richting
	var sp := _spel.spoor
	var in_baan := clampf(trein.s, sp.stations[0].s - 7.0, sp.stations[-1].s + 7.0)
	if in_baan != trein.s:                         # het stootblok
		trein.s = in_baan
		if absf(v) > 1.0:
			_spel.geluid.emit("klap", _spel.speler.pos, minf(1.0, absf(v) * 0.1))
			schok.emit(absf(v))
			_spel.melding.emit("BOINK! Dat was het stootblok. Alle koffers liggen nu voorin")
		v = 0.0
	trein.v = absf(v)


## Zoveel meter mag je nog: verderop rijdt de andere trein, of die staat op het enkele spoor bij het eindpunt.
func vrij() -> float:
	var sp := _spel.spoor
	var beste := INF
	for t in sp.treinen:
		if t == trein or not t.knopen.is_empty():
			continue
		var voor := (t.s - trein.s) * trein.richting
		if t.richting == trein.richting and voor > 0.0:
			beste = minf(beste, voor - ACHTER)
		var eind := sp.stations[-1 if trein.richting > 0 else 0].s
		var ik := absf(eind - trein.s)
		if absf(eind - t.s) < EIND and ik > EIND:
			beste = minf(beste, ik - EIND)
	return beste


func _seinen() -> void:
	var ruimte := vrij()
	var remweg := v * v / (2.0 * REM)
	sein = 2 if ruimte < remweg * 1.5 + 25.0 else 1 if ruimte < 250.0 else 0
	if v > 0.0 and not _noodrem and ruimte < remweg * 0.8 + 4.0:
		_noodrem = true
		_spel.melding.emit("Rood sein! De noodrem redt je. Wacht op groen")


func _tik_station(dt: float) -> void:
	var ver := nog()
	var sp := _spel.spoor
	if _wachters.is_empty() and _open < 0.0 and absf(ver) < minf(80.0, _spel.voetgangers.afstand - 8.0):
		_zet_wachters()
	if _open < 0.0:
		if v == 0.0 and absf(ver) < GOED:
			_open = 0.0
			_netjes = absf(ver) < PRECIES
			_spel.geluid.emit("dingdong", _spel.speler.pos, 0.8)
			for i in 2:
				_op_perron(-6.0 + i * 13.0, Spoor.PERRON + 0.8)
			if gast[1] == "toeter" and _getoeterd < 3:
				_spel.melding.emit("%s stapt niet uit voor er getoeterd is! (E)" % gast[0])
			for p in _wachters:
				p.staat = Voetganger.Staat.INSTAP
				p.vlucht = _deur(p.pos)
				p.tijd = DEUREN
		elif ver < -VOORBIJ:
			_verder()
			_spel.missies._fout("je bent het station voorbij", "Je bent %s voorbij gereden! De mensen zwaaien boos" % sp.stations[_vorige()].naam)
		return
	_open += dt
	_spel.missies.tijd_over = maxf(_spel.missies.tijd_over, 3.0)      # je bent er: de klok telt niet meer
	if _open > DEUREN and not (gast[1] == "toeter" and _getoeterd < 3):
		_klaar = true


func _vorige() -> int:
	return clampi(halte - trein.richting, 0, _spel.spoor.stations.size() - 1)


## Het volgende station; bij het eindpunt keer je om.
func _verder() -> void:
	var n := _spel.spoor.stations.size()
	if halte + trein.richting < 0 or halte + trein.richting >= n:
		trein.richting = -trein.richting
	halte += trein.richting
	_wachters.clear()


func mag_door(s: Dictionary, _dt: float) -> bool:
	return not s.has("rit") or _klaar


func stap_klaar(s: Dictionary) -> void:
	if not s.has("rit"):
		return
	var mee := _wachters.filter(func(p): return p.weg_ermee).size()
	var loon := mini(LOON + ERBIJ * ritten, MEEST) + mee * PER_REIZIGER + _fooi(minf(_spel.missies.tijd_over, 30.0))
	var tekst := "%d nieuwe %s" % [mee, "reiziger" if mee == 1 else "reizigers"]
	if _netjes:
		loon += NETJES
		tekst = "Precies bij het perron! " + tekst
	_op_perron(1.0, Spoor.PERRON + 1.0).zeg(gast[4])
	_open = -1.0
	_klaar = false
	_spel.geluid.emit("deur", _spel.speler.pos, 0.8)
	_betaal(loon, tekst)
	_verder()
	_nieuwe_rit()


# ---------------------------------------------------------------- wensen

func _wensen(dt: float) -> void:
	_hardst = maxf(_hardst, v)
	if _zegt > 0.0:
		_zegt -= dt
		if _zegt <= 0.0:
			_spel.melding.emit("%s: %s" % [gast[0], gast[3]])
	match gast[1]:
		"soep":
			_soep = _soep + dt if v > SOEP else 0.0
			if _soep > 1.5:
				_spel.missies._fout("de soep is op", "SPLETS! Alles van %s ligt op de vloer" % gast[0])
		"hard":
			if _hardst >= _moet and _moet > 0.0:
				_moet = 0.0
				_spel.melding.emit("%s: \"JAAAAA! DIT IS HET!\"" % gast[0])
			elif _moet > 0.0 and v == 0.0 and absf(nog()) < GOED:
				_moet = 0.0
				_verder()
				_spel.missies._fout("te langzaam", "%s: \"Noem je dat hard? Ik ga lopen!\"" % gast[0])


## De knop E: toeteren.
func doe() -> void:
	if trein == null or not bezig():
		return
	_spel.geluid.emit("toeter", _spel.speler.pos, 0.9)
	_getoeterd += 1
	if gast[1] == "toeter" and _getoeterd == 3:
		_spel.melding.emit("%s klapt in zijn handen!" % gast[0])
	if schaap and _schaap_weg < 0.0:
		if v < 0.5 and _tot_schaap() < 60.0:
			_schaap_weg = 0.0
			schaap.roep = "Bèèèh!"
			schaap.roep_tijd = 2.0
			_spel.geluid.emit("beh", schaap.pos, 0.9)
			_spel.melding.emit("Het schaap zucht en doet een stap opzij")
		elif _tot_schaap() < 200.0:
			_spel.melding.emit("Het schaap kauwt rustig door. Stop er vlak voor en toeter dan")


func _zet_schaap(s: float) -> void:
	_schaap_s = s
	_schaap_weg = -1.0
	schaap = _spel.dieren.maak(Dieren.Soort.SCHAAP, _spel.spoor.pos(s, _spel.spoor.opzij(s, trein.richting)))
	schaap.vast = true
	schaap.blok = true
	schaap.hoogte = _spel.spoor.hoogte(s) + 0.1
	schaap.grond = schaap.hoogte
	schaap.hoek = _spel.spoor.hoek(s) + PI * 0.5
	schaap.maat = 1.3
	_spel.dieren.lijst.append(schaap)


func _tot_schaap() -> float:
	return (_schaap_s - trein.s) * trein.richting - HALF


func _tik_schaap(dt: float) -> void:
	if schaap == null:
		return
	var ver := _tot_schaap()
	if _schaap_weg >= 0.0:                         # opzij, tot naast de rails
		_schaap_weg = minf(_schaap_weg + dt * 0.9, 2.0)
		var y := _spel.spoor.opzij(_schaap_s, trein.richting)
		schaap.pos = _spel.spoor.pos(_schaap_s, y + signf(y) * _schaap_weg)
		schaap.hoek = _spel.spoor.hoek(_schaap_s) + PI * 0.5 * signf(y)
		schaap.stap += dt * (0.9 if _schaap_weg < 2.0 else 0.0)
		if ver < -90.0:
			_ruim_schaap()
	elif ver < 1.5:
		_schaap_weg = 1.9
		v = minf(v, 2.0)
		_spel.geluid.emit("beh", schaap.pos, 1.0)
		_spel.geluid.emit("boing", schaap.pos, 0.8)
		var s := schaap
		schaap = null                              # een nieuwe rit ruimt hem anders meteen op
		_spel.dieren.lijst.erase(s)
		_spel.missies._fout("er stond een schaap", "BOING! Het schaap springt op het dak en rijdt mee. Gratis!")


func _ruim_schaap() -> void:
	if schaap:
		_spel.dieren.lijst.erase(schaap)
	schaap = null


# ---------------------------------------------------------------- mensen op het perron

func _kant() -> float:
	return signf(_spel.spoor.opzij(trein.s, trein.richting))


func _op_perron(langs: float, opzij: float) -> Voetganger:
	var sp := _spel.spoor
	var st := sp.stations[halte]
	var p := _maak(sp.pos(st.s + langs, _kant() * opzij))
	p.pos = sp.pos(st.s + langs, _kant() * opzij)
	p.hoogte = sp.hoogte(st.s) + Spoor.PERRON_HOOGTE
	p.grond = p.hoogte
	p.staat = Voetganger.Staat.WACHT
	p.hoek = sp.hoek(st.s) - PI * 0.5 * _kant()
	return p


func _zet_wachters() -> void:
	for i in _rng.randi_range(2, 4):
		_wachters.append(_op_perron(-18.0 + i * 9.0 + _rng.randf_range(-2.0, 2.0), 6.0))


func _deur(p: Vector2) -> Vector2:
	var sp := _spel.spoor
	var s := sp.stations[halte].s
	var langs := (p - sp.pos(s)).dot(Vector2.from_angle(sp.hoek(s)))
	return sp.pos(s + langs, _kant() * (Spoor.PERRON + 0.4))


# ---------------------------------------------------------------- klaar

func _ruim_op() -> void:
	_ruim_schaap()
	_wachters.clear()


## De trein gaat weer volgens de dienstregeling rijden.
func _geef_terug() -> void:
	var t := trein
	trein = null
	t.hand = false
	_spel.spoor.zet_terug(t, _spel.spoor.vind_f(t, t.s))
	v = 0.0
	_ruim_op()


func afgelopen() -> void:
	if trein:
		var t := trein
		_geef_terug()
		if _spel.trein == t:                       # op het perron van het dichtstbijzijnde station
			var plek := _spel.spoor.perron(_spel.spoor.dichtste_station(t.s), _spel.spoor.opzij(t.s, t.richting))
			_spel.trein = null
			_spel.speler.pos = Vector2(plek.x, plek.y)
			_spel.speler.hoogte = plek.z
			_spel.speler.in_lucht = false
	super()


func hint() -> String:
	if _open >= 0.0:
		return "%s: de deuren zijn open   (E = toeteren)" % _spel.spoor.stations[halte].naam
	var ver := nog()
	var begin_ := "%d m   %d km/u   " % [roundi(ver), roundi(absf(v) * 3.6)]
	if ver < -GOED:
		return begin_ + "Te ver! Rem = achteruit"
	if schaap and _schaap_weg < 0.0 and _tot_schaap() < 260.0:
		var tot := maxi(0, roundi(_tot_schaap()))
		return "%d km/u   SCHAAP over %d m!   E = toeteren" % [roundi(absf(v) * 3.6), tot]
	if sein < 2 and v > 1.0 and v * v / (2.0 * REM * 0.85) > ver + 1.0:
		return begin_ + "REMMEN!"
	return begin_ + "sein %s   E = toeteren" % ["groen", "oranje", "ROOD"][sein]
