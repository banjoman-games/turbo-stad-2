class_name Treintje
extends RefCounted
## De Hobbelslak (Spel.treintje): een pretparktreintje op wielen tussen de kermis en de dierentuin.
## De locomotief is een gewone Auto met een Verkeer.Bestuurder; de wagons zijn Auto's die er als aanhangers achter hangen.
## Je kunt meerijden (met de quiz van Conducteur Knip), of zelf rijden en de passagiers heel afleveren.
## Tekenen: Autos3D/Autos2D (de trein zelf) en treintje_3d.gd / treintje_2d.gd (de haltes).

enum Staat {RIJDT, STATION, STIL, ZELF}      ## STIL = zonder bestuurder, ergens langs de weg

const LOC_KLEUR := Color(0.16, 0.55, 0.3)
const WAGONS: Array[Color] = [Color(0.93, 0.7, 0.12), Color(0.16, 0.42, 0.8), Color(0.82, 0.2, 0.42)]
const LETTER := Color(0.12, 0.45, 0.25)       ## de S op de kaart
const GAT := 0.5                              ## tussen twee wagens (m)
const TOP := 11.0                             ## zo hard rijdt de machinist (m/s)
const PRIJS := 5
const WACHT := 12.0                           ## zo lang staat hij op een station (s)
const ZITJES: Array[Vector2] = [Vector2(1.15, -0.45), Vector2(1.15, 0.45), Vector2(0.0, 0.45), Vector2(0.0, -0.45)]   ## per wagon
const MIJN_ZITJE := Vector2(-1.2, 0.0)        ## in de laatste wagon
const IN_DE_BAK := 0.25                       ## zo hoog staan de voeten boven de weg (de benen zie je niet)
const HARD := 3.0                             ## vanaf zo'n klap (m/s) springt er een passagier af
const LOON := 150                             ## per passagier die je aflevert
const GOED := 250                             ## per goed antwoord
const VRAGEN_PER_RIT := 6
const DENKTIJD := 11.0

## [vraag, goed antwoord, fout antwoord, wat Knip zegt]
const VRAGEN := [
	["Hoe heet het monster van de camping?", "Vlog Ness", "Loch Niks", "Hij heeft meer volgers dan ik!"],
	["Hoe heet de kameel van Kamiel?", "Gerard", "Bultje", "Gerard spuugt alleen naar mensen die hij aardig vindt."],
	["Hoe heet de dierentuin?", "De Beestenboel", "Het Kattenluik", "En het ruikt er ook zo."],
	["Hoe heet de burgemeester?", "Bitterbal", "Kroket", "Kroket was zijn opa."],
	["Hoe heet de achtbaan?", "De Maagomkeerder", "De Slaapverwekker", "Eet dus NA de rit. Niet ervoor."],
	["Wie ligt er in de piramide?", "Toetanjaap", "Toetankaas", "Hij ligt er al drieduizend jaar. Lekker uitslapen."],
	["Wat verkoopt Shitea?", "Kasten zonder kast erin", "Thee", "Er blijft altijd één schroefje over."],
	["Wie wint er altijd met skiën?", "Oma Rollator", "Een luie pinguïn", "Haar rollator heeft winterbanden."],
	["Hoeveel wielen heeft dit treintje?", "Zestien", "Een slak heeft geen wielen", "Ik tel ze elke ochtend. Eén keer waren het er vijftien."],
	["Wie haalt het afval op?", "Fred Stank", "Frits Fris", "Frits Fris verkoopt deodorant. Aan Fred."],
	["Wat is sneller: een slak of deze trein?", "Deze trein", "Een slak", "Maar bergop scheelt het weinig."],
	["Wie knalt er met oud en nieuw?", "Karel Knal", "Stille Willie", "Karel zegt nog steeds: WAT ZEG JE?"]]
const PRAATJES := ["Links ziet u een boom. Rechts... ook een boom. Genieten maar!", "Niet over de rand hangen. Mijn vorige pet ligt nog in de sloot.",
	"Deze trein gaat nul tot honderd in... nee. Hij gaat niet naar honderd.", "Zwaai naar de auto's achter ons! Ze toeteren van blijdschap.",
	"Wie een broodje ham vindt: dat is van mij.", "De machinist heeft zijn rijbewijs bijna."]
const AF := ["Ik ga wel LOPEN!", "Mijn ijsje!", "Ik wil mijn vijf euro terug!", "Stop! Mijn gebit!", "Dit is geen botsauto!"]

class Station:
	var naam: String
	var pad: Rijbanen.Pad
	var s := 0.0                              ## hier staat de locomotief
	var pos := Vector2.ZERO                   ## ...
	var hoek := 0.0
	var perron := Vector2.ZERO                ## midden van het perron, rechts van de weg

var loc: Auto
var wagons: Array[Auto] = []
var staat := Staat.STATION
var stations: Array[Station] = []
var doel := 1                                 ## naar dit station, of (bij STATION) hier staat hij
var mee := false                              ## de speler zit in de laatste wagon
var passagiers: Array[Voetganger] = []
var wachtenden := [[], []]                    ## per station
var route := PackedVector2Array()             ## bij zelf rijden: de weg naar het volgende station
var record := 0                               ## meeste passagiers afgeleverd in één keer
var quiz_record := 0
var prijs := false
var geleverd := 0
var klok := 0.0                               ## seconden onderweg
var tijd := 0.0                               ## zo lang mag je erover doen
var goed := 0
var gesteld := 0
var vraag: Array = []
var goed_links := true
var _heen: Array = []                         ## per station: de rijstroken vanaf daar naar het andere
var _meters := [0.0, 0.0]
var _ai: Verkeer.Bestuurder
var _wacht := 0.0
var _denk := 0.0
var _pauze := 0.0
var _volgorde: Array = []
var _assen := PackedVector2Array()            ## per wagon: de achteras
var _vorige: Auto                             ## de eigen auto van de speler
var _laatst := Vector2.ZERO                   ## hier zetten wij de speler neer
var _eraf := 0.0                              ## nog eens E = er echt af springen
var _vastgehouden := true
var _net_geraakt := 0.0                       ## er is net al iemand af gesprongen
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 101
	_maak_station("Kermis", Kermis.MIDDEN, Kermis.plek(Vector2(0, 31)), 1.0)
	_maak_station("Dierentuin", Dierentuin.MIDDEN, Dierentuin.plek(Vector2(0, 43)), -1.0)
	for i in 2:
		_heen.append(_spel.verkeer.banen.zoek(stations[i].pad, -1, stations[1 - i].pad))
		var m := stations[i].pad.lengte - stations[i].s + stations[1 - i].s - stations[1 - i].pad.lengte
		for p: Rijbanen.Pad in _heen[i]:
			m += p.lengte + 15.0
		_meters[i] = m
	_spel.gebotst.connect(_bij_klap)
	_maak_trein()


## Aan welke kant van de weg ligt de halte? 1 = bij de poort, -1 = aan de overkant. Zo is de rit heen en terug even lang
## (met twee haltes bij de poort was de weg terug drie kilometer).
func _maak_station(naam: String, midden: Vector2, poort: Vector2, zij: float) -> void:
	var st := Station.new()
	st.naam = naam
	var pad := _spel.verkeer.banen.dichtstbij(poort, Vector2.ZERO)
	for p: Rijbanen.Pad in [pad, pad.tegen]:
		var s := p.dichtstbij(poort)
		var voor := (p.op(s + 1.0) - p.op(s - 1.0)).normalized()
		if (midden - p.op(s)).dot(-voor.orthogonal()) * zij > 0.0:
			st.pad = p
			st.s = s + 8.0                    # de wagons staan dan voor de poort
	var r := (st.pad.op(st.s + 1.0) - st.pad.op(st.s - 1.0)).normalized()
	st.pos = st.pad.op(st.s)
	st.hoek = r.angle()
	var terug := st.pad.op(st.s - 7.5)
	var rt := (st.pad.op(st.s - 6.5) - st.pad.op(st.s - 8.5)).normalized()
	st.perron = terug - rt.orthogonal() * (_spel.wegen.wegen[st.pad.weg].breedte * 0.25 + 1.6)
	stations.append(st)


func _maak_trein() -> void:
	loc = Auto.new(Auto.Soort.HOBBELSLAK, LOC_KLEUR)
	wagons.clear()
	for k in WAGONS:
		wagons.append(Auto.new(Auto.Soort.WAGON, k))
	_plaats(0, stations[0].s)
	_kom_aan(0)


func bewaar() -> Dictionary:
	return {"record": record, "quiz": quiz_record, "prijs": prijs}


func begin(d: Dictionary) -> void:
	_geef_auto_terug()
	mee = false
	vraag = []
	route.clear()
	passagiers.clear()
	wachtenden = [[], []]
	record = int(d.get("record", 0))
	quiz_record = int(d.get("quiz", 0))
	prijs = bool(d.get("prijs", false))
	for a: Auto in [loc] + wagons:
		if _spel.wagenpark.is_van_ons(a):
			_spel.wagenpark.verwijder(a)
		_spel.zichtbaar.erase(a)
	_maak_trein()


# ---------------------------------------------------------------- wat andere bestanden vragen

## Hoort deze auto bij het treintje?
func is_trein(a: Auto) -> bool:
	return a == loc or wagons.has(a)


func rijdt_zelf() -> bool:
	return staat == Staat.ZELF


## De auto van de speler voor de opslag: niet de geleende locomotief.
func eigen_auto() -> Auto:
	return _vorige if staat == Staat.ZELF and _vorige else _spel.auto


func lopers() -> Array[Voetganger]:
	return passagiers


## Waar je staat als je hier opslaat: op het perron van het volgende station.
func veilig() -> Vector3:
	var p := stations[doel].perron
	return Vector3(p.x, p.y, _spel.terrein.hoogte(p))


func station_bij(p: Vector2, r := 11.0) -> int:
	for i in 2:
		if stations[i].perron.distance_squared_to(p) < r * r:
			return i
	return -1


## Hoe lang duurt het nog tot hij bij dit station is (s)?
func wachttijd(i: int) -> float:
	if staat == Staat.STATION:
		return 0.0 if doel == i else INF
	return _nog() / TOP if staat == Staat.RIJDT and doel == i else INF


func _nog() -> float:
	if _ai == null:
		return loc.pos.distance_to(stations[doel].pos)
	var m := -_ai.s
	for p in _ai.paden:
		if p == stations[doel].pad and _ai.route.is_empty():
			return m + stations[doel].s
		m += p.lengte
	for p: Rijbanen.Pad in _ai.route:
		m += p.lengte + 15.0
	return m + stations[doel].s - stations[doel].pad.lengte


func _in_de_buurt() -> bool:
	if not _spel.te_voet or _spel.reist() or _spel.speler.in_lucht or _spel.speler.zwemt:
		return false
	return loc.pos.distance_squared_to(_spel.speler.pos) < 900.0 and absf(loc.hoogte - _spel.speler.hoogte) < 3.0


func _bij(a: Auto) -> bool:
	return Spel._van_auto_af(a, _spel.speler.pos).length() < 2.4


func _bij_wagon() -> bool:
	return wagons.any(_bij)


func hint() -> String:
	if mee:
		if staat == Staat.STATION:
			return "%s:  E = uitstappen" % stations[doel].naam
		return "De Hobbelslak naar de %s   nog %d m" % [stations[doel].naam, roundi(maxf(_nog(), 0.0))]
	if _in_de_buurt():
		if _bij(loc):
			return "E = zelf de Hobbelslak rijden" if staat != Staat.RIJDT else "Hij rijdt! Wacht op het station"
		if _bij_wagon():
			return "E = meerijden met de Hobbelslak (%s)" % Winkels.euro(PRIJS) if staat == Staat.STATION else "Hij rijdt! Wacht op het station" if staat == Staat.RIJDT else "De machinist is even weg. Rij zelf: ga naar de locomotief"
	var i := station_bij(_spel.speler.pos) if _spel.te_voet and not _spel.reist() else -1
	if i >= 0:
		var t := wachttijd(i)
		return "Halte %s:  de Hobbelslak komt eraan" % stations[i].naam if is_inf(t) else "Halte %s:  stap in!" % stations[i].naam if t == 0.0 else "Halte %s:  de Hobbelslak over %d s" % [stations[i].naam, ceili(t)]
	return ""


## De knop E. true = wij hebben er iets mee gedaan.
func doe() -> bool:
	if mee:
		if staat == Staat.STATION or _eraf > 0.0:
			_stap_af()
		else:
			_eraf = 3.0
			_zeg("\"Uitstappen doen we op het station! Of wou je springen?\"  (nog eens E = eraf)")
		return true
	if not _in_de_buurt() or not (_bij(loc) or _bij_wagon()):
		return false
	if _spel.politie.sterren() > 0:
		_zeg("\"Met zwaailichten achter je aan? Niet in MIJN trein!\"")
	elif staat == Staat.RIJDT:
		_zeg("\"Hij rijdt! Wacht maar op het station.\"")
	elif _bij(loc):
		_ga_rijden()
	elif staat == Staat.STATION:
		_ga_zitten()
	else:
		_zeg("De machinist is even weg. Rij zelf: ga naar de locomotief")
	return true


func _zeg(t: String) -> void:
	_spel.melding.emit(t)


# ---------------------------------------------------------------- neerzetten

## Zet de hele trein op de weg naar station i, `s` meter op zijn rijstrook.
func _plaats(i: int, s: float) -> void:
	if _ai and _spel.verkeer.bestuurders.has(_ai):
		_spel.verkeer._laat_los(_ai)
		_spel.verkeer.bestuurders.erase(_ai)
	if _spel.wagenpark.is_van_ons(loc):
		_spel.wagenpark.verwijder(loc)
	_heel()
	var pad := stations[i].pad
	_ai = _spel.verkeer.maak(pad, s, loc)
	loc.snelheid = 0.0
	_stel_in(i)
	_assen.clear()
	var af := loc.lengte * 0.5 + GAT
	for w in wagons:
		w.pos = pad.op(maxf(s - af - w.lengte * 0.5, 0.0))
		w.hoek = (pad.op(maxf(s - af, 1.0)) - pad.op(maxf(s - af - w.lengte, 0.0))).angle()
		w.hoogte = _spel.terrein.hoogte(w.pos)
		_assen.append(w.pos - w.vooruit() * w.lengte * 0.5)
		af += w.lengte + GAT
		if _spel.wagenpark.is_van_ons(w):
			_spel.wagenpark.verwijder(w)
		_spel.wagenpark.voeg_toe(w)


## De straat moet leeg (de optocht): wacht op het station waar hij heen ging.
func aan_de_kant() -> void:
	_plaats(doel, stations[doel].s)
	_kom_aan(doel)


func _heel() -> void:
	for a: Auto in [loc] + wagons:
		_spel._glijders.erase(a)
		a.glij = Vector2.ZERO
		a.glij_draai = 0.0
		a.schade = 0.0
		a.zijslip = 0.0
		a.turbo_actief = false


## De machinist rijdt naar station i: daar stopt hij vanzelf.
func _stel_in(i: int) -> void:
	_ai.blijft = true
	_ai.top = TOP
	_ai.laatste = stations[i].pad
	_ai.eind_s = stations[i].s
	_ai.rem_pad = stations[i].pad
	_ai.rem_s = stations[i].s + 0.25
	doel = i


func _vertrek() -> void:
	var van := doel
	staat = Staat.RIJDT
	_ai.paden = [stations[van].pad] as Array[Rijbanen.Pad]
	_ai.route = (_heen[van] as Array).duplicate()
	_ai.aangekomen = false
	_stel_in(1 - van)
	_spel.verkeer._plan(_ai)
	_spel.geluid.emit("stoomfluit", loc.pos, 0.8)
	if mee:
		_zeg("Conducteur Knip: \"Instappen, vasthouden, en niet aan de slak likken. TUUUT!\"")
		goed = 0
		gesteld = 0
		_pauze = 7.0
		_volgorde = range(VRAGEN.size())
		for k in range(_volgorde.size() - 1, 0, -1):
			var j := _rng.randi() % (k + 1)
			var t: int = _volgorde[k]
			_volgorde[k] = _volgorde[j]
			_volgorde[j] = t


func _kom_aan(i: int) -> void:
	staat = Staat.STATION
	doel = i
	_wacht = WACHT
	loc.snelheid = 0.0
	vraag = []
	_wissel_mensen(i)
	if mee:
		_uitslag()


## De mensen in de trein stappen uit, wie op het perron staat stapt in.
func _wissel_mensen(i: int) -> void:
	passagiers.clear()
	for n in wagons.size() * ZITJES.size():
		var v := Voetganger.new(_rng)
		v.heeft_paraplu = false
		v.staat = Voetganger.Staat.WACHT
		v.maat = 1.0
		passagiers.append(v)
	var knip := passagiers[-1]                # achterop de laatste wagon: de conducteur
	knip.shirt = Color(0.1, 0.14, 0.35)
	knip.naam = "Conducteur Knip"
	for v: Voetganger in wachtenden[i]:
		v.weg_ermee = true
		_spel.voetgangers.mensen.erase(v)
	wachtenden[i] = []
	_zet_passagiers()


# ---------------------------------------------------------------- meerijden

func _ga_zitten() -> void:
	mee = true
	_wacht = minf(_wacht, 4.0)
	_eraf = 0.0
	var sp := _spel.speler
	sp.snelheid = 0.0
	sp.vz = 0.0
	_zet_speler()
	_spel.geluid.emit("dingdong", loc.pos, 0.6)
	if _spel.betaal(PRIJS):
		_zeg("Kaartje geknipt: %s. Onderweg is er een QUIZ: links of rechts!" % Winkels.euro(PRIJS))
	else:
		_zeg("Geen geld? \"Dan betaal je met goede antwoorden,\" zegt Knip")


func _stap_af() -> void:
	mee = false
	vraag = []
	_spel.zet_naast(wagons[-1])
	_spel.speler.snelheid = 0.0


func _zet_speler() -> void:
	var w := wagons[-1]
	var sp := _spel.speler
	sp.pos = w.pos + MIJN_ZITJE.rotated(w.hoek)
	sp.hoogte = w.hoogte + IN_DE_BAK
	sp.hoek = w.hoek
	sp.snelheid = 0.0
	sp.in_lucht = false
	_laatst = sp.pos


func _tik_quiz(dt: float) -> void:
	_pauze -= dt
	if vraag.is_empty():
		if _pauze > 0.0 or staat != Staat.RIJDT:
			return
		if gesteld < VRAGEN_PER_RIT and _nog() > 130.0:
			vraag = VRAGEN[_volgorde[gesteld]]
			gesteld += 1
			goed_links = _rng.randf() < 0.5
			_denk = DENKTIJD
			_vastgehouden = true              # eerst de knoppen loslaten
			_spel.geluid.emit("dingdong", loc.pos, 0.4)
		return
	_denk -= dt
	var kies := Input.get_axis("links", "rechts") if _spel.mag_sturen() else 0.0
	if absf(kies) < 0.4:
		_vastgehouden = false
	elif not _vastgehouden:
		antwoord(kies < 0.0)
		return
	if _denk <= 0.0:
		_zeg("Knip: \"Te laat! Zelfs een slak was sneller. Het was: %s.\"" % vraag[1])
		_klaar_met_vraag()


## De speler kiest het linker (of rechter) antwoord.
func antwoord(links: bool) -> void:
	if vraag.is_empty():
		return
	if links == goed_links:
		goed += 1
		_spel.geluid.emit("geld", loc.pos, 0.7)
		_zeg("GOED!  Knip: \"%s\"" % vraag[3])
	else:
		_spel.geluid.emit("boing", loc.pos, 0.7)
		_zeg("FOUT! Het was: %s.  Knip zucht heel diep" % vraag[1])
	_klaar_met_vraag()


func _klaar_met_vraag() -> void:
	vraag = []
	_pauze = clampf((_nog() - 130.0) / TOP / maxf(VRAGEN_PER_RIT - gesteld + 1, 1.0) - 4.0, 5.0, 16.0)
	if gesteld % 2 == 0:
		_zeg("Knip: \"%s\"" % PRAATJES[_rng.randi() % PRAATJES.size()])


func _uitslag() -> void:
	if gesteld == 0:
		return
	quiz_record = maxi(quiz_record, goed)
	if goed > 0:
		_spel.verdien(goed * GOED, "%d van de %d goed in de quiz" % [goed, gesteld])
	if goed == gesteld and gesteld >= 4:
		_spel.geluid.emit("juich", loc.pos, 0.8)
		_zeg("ALLES GOED! Knip: \"Jij mag mijn pet lenen. Nee, toch niet.\"")
	elif goed == 0:
		_zeg("Nul goed. Knip: \"Was je er wel bij?\"")
	gesteld = 0
	goed = 0


# ---------------------------------------------------------------- zelf rijden

func _ga_rijden() -> void:
	var al_bezig := staat == Staat.STIL
	if _ai:
		_spel.verkeer._laat_los(_ai)
		_spel.verkeer.bestuurders.erase(_ai)
		_ai = null
	_vorige = _spel.auto
	_heel()
	loc.van_speler = true                     # lenen, niet stelen
	staat = Staat.ZELF
	_spel._stap_in(loc)
	if not al_bezig:
		geleverd = 0
		_nieuw_doel(1 - doel)
		_zeg("Machinist: \"Rij jij maar, ik heb pauze. Maar NIET botsen, dan springen ze eraf!\"  (G = stoomfluit)")


func _nieuw_doel(i: int) -> void:
	klok = 0.0
	tijd = 20.0 + _meters[1 - i] / 8.0
	doel = i
	_maak_route()


func _maak_route() -> void:
	route.clear()
	var van := stations[1 - doel]
	var s := van.s
	while s < van.pad.lengte:
		route.append(van.pad.op(s))
		s += 8.0
	for p: Rijbanen.Pad in _heen[1 - doel]:
		s = 0.0
		var tot := p.lengte if p != stations[doel].pad else stations[doel].s
		while s < tot:
			route.append(p.op(s))
			s += 8.0
	route.append(stations[doel].pos)


func _bij_klap(kracht: float) -> void:
	if staat != Staat.ZELF or _spel.te_voet or kracht < HARD or passagiers.size() <= 1:
		return
	_net_geraakt = 1.0
	_gooi_eraf(1 if kracht < 9.0 else 3)


## Politie roept dit aan als je iemand omver rijdt of iets sloopt.
func brokken() -> void:
	if _net_geraakt <= 0.0:
		_net_geraakt = 1.0
		_gooi_eraf(1)


## Er springt iemand van de trein: hij loopt boos verder.
func _gooi_eraf(aantal: int) -> void:
	for k in aantal:
		if passagiers.size() <= 1:            # de conducteur blijft
			return
		var v := passagiers[0]
		passagiers.remove_at(0)
		var w := wagons[0]
		v.pos = w.pos + w.rechts() * (w.breedte * 0.5 + 1.0) - w.vooruit() * k
		v.hoogte = _spel.terrein.hoogte(v.pos)
		v.grond = v.hoogte
		v.staat = Voetganger.Staat.LOOPT
		v.roep = AF[_rng.randi() % AF.size()]
		v.roep_tijd = 4.0
		_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(w.pos, w.vooruit()).weg)
		_spel.voetgangers.mensen.push_front(v)
	_zeg("Au! Een passagier springt eraf. Nog %d aan boord" % (passagiers.size() - 1))


func _tik_zelf(dt: float) -> void:
	klok += dt
	var st := stations[doel]
	if loc.is_kapot():
		_spel._stap_uit()
		_zeg("De Hobbelslak is stuk. De machinist haalt de plakband...")
		return
	if loc.pos.distance_to(st.pos) > 7.0 or absf(loc.snelheid) > 0.6 or absf(angle_difference(loc.hoek, st.hoek)) > 0.7:
		return
	var n := passagiers.size() - 1
	var op_tijd := klok <= tijd
	geleverd += n
	record = maxi(record, geleverd)
	_spel.geluid.emit("stoomfluit", loc.pos, 0.8)
	if n > 0:
		_spel.verdien(roundi(n * LOON * (1.5 if op_tijd else 1.0)), "%d passagiers bij de %s%s" % [n, st.naam, ", op tijd!" if op_tijd else ""])
	else:
		_zeg("Een lege trein. Knip: \"Dat is ook rustig.\"")
	if n == wagons.size() * ZITJES.size() - 1 and op_tijd:
		_spel.geluid.emit("juich", loc.pos, 0.9)
		if not prijs:
			prijs = true
			_spel.meubels.dozen.append("hobbelslak")
			_zeg("IEDEREEN heel en op tijd! Cadeau van de machinist: een GOUDEN SLAK voor in huis")
	_wissel_mensen(doel)
	_nieuw_doel(1 - doel)
	_zeg("Nieuwe passagiers! Door naar de %s, of E = klaar" % stations[doel].naam)


## Uitgestapt: de trein blijft staan tot je wegloopt, daarna neemt de machinist hem weer over.
func _klaar_met_rijden() -> void:
	staat = Staat.STIL
	_wacht = 4.0
	loc.snelheid = 0.0
	route.clear()
	if _spel.auto == loc:
		_geef_auto_terug()
	else:
		_vorige = null


func _geef_auto_terug() -> void:
	if _spel.auto == loc and _vorige:
		if not _spel.wagenpark.is_van_ons(_vorige):
			_spel.wagenpark.voeg_toe(_vorige)
		_spel.auto = _vorige
		_spel._laatste_land = _vorige.pos
		_spel._laatste_hoogte = _vorige.hoogte
	_vorige = null


func fluit() -> void:
	_spel.geluid.emit("stoomfluit", loc.pos, 1.0)


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	_eraf = maxf(0.0, _eraf - dt)
	_net_geraakt -= dt
	if mee and (_spel.speler.pos != _laatst or not _spel.te_voet):
		mee = false                           # iemand anders heeft de speler ergens neergezet
		vraag = []
	if staat == Staat.ZELF:
		if _spel.te_voet or _spel.auto != loc:
			_klaar_met_rijden()
		else:
			_tik_zelf(dt)
	if (staat == Staat.RIJDT or staat == Staat.STATION) and not _spel.verkeer.bestuurders.has(_ai):
		_ai = null                            # van de weg geduwd: de machinist is uitgestapt
		staat = Staat.STIL
		_wacht = 4.0
		if mee:
			_zeg("De trein staat naast de weg. Iedereen eruit!")
			_stap_af()
	match staat:
		Staat.RIJDT:
			if _ai.aangekomen and loc.snelheid < 0.1:
				_kom_aan(doel)
		Staat.STATION:
			_wacht -= dt
			if _wacht <= 0.0 and not _spel.optocht.bezig() and not _spel.hondenles.zaak.bezig():      # tijdens de optocht is de stad afgezet
				_vertrek()
		Staat.STIL:
			if loc.pos.distance_to(_spel.speler_pos()) > 70.0:
				_wacht -= dt
				if _wacht <= 0.0:
					aan_de_kant()
	_trek(dt)
	_zet_passagiers()
	if mee:
		_zet_speler()
		_tik_quiz(dt)
	_kom_halen()
	_tik_wachtenden()


## Sta jij te wachten en is hij ver weg? Dan is hij er toevallig bijna.
func _kom_halen() -> void:
	if mee or staat == Staat.ZELF or staat == Staat.STIL:
		return
	var i := station_bij(_spel.speler_pos(), 30.0)
	if i < 0 or loc.pos.distance_to(_spel.speler_pos()) < 300.0 or staat == Staat.RIJDT and doel == i and _nog() < 320.0:
		return
	var s := stations[i].s - 150.0
	var p := stations[i].pad.op(s)
	if s < 20.0 or not _spel.wagenpark.rond(p, 20.0).all(func(a): return is_trein(a) or _spel.verkeer.van(a) == null):
		return
	_plaats(i, s)
	staat = Staat.RIJDT
	loc.snelheid = TOP * 0.7


## De wagons hangen als aanhangers achter elkaar: elke achteras wordt naar de haak getrokken.
func _trek(dt: float) -> void:
	var voor := loc
	for i in wagons.size():
		var w := wagons[i]
		_spel._glijders.erase(w)
		w.glij = Vector2.ZERO
		w.glij_draai = 0.0
		w.schade = 0.0
		w.snelheid = loc.snelheid
		var haak := voor.pos - voor.vooruit() * (voor.lengte * 0.5 + GAT * 0.5)
		var lang := w.lengte + GAT * 0.5
		var hoek := (haak - _assen[i]).angle()
		hoek = voor.hoek + clampf(angle_difference(voor.hoek, hoek), -1.0, 1.0)      # niet verder knikken (achteruit)
		var as_plek := haak - Vector2.from_angle(hoek) * lang
		if as_plek.distance_squared_to(_assen[i]) > 0.0000001 or is_nan(w.hoogte):
			_assen[i] = as_plek
			w.pos = as_plek + Vector2.from_angle(hoek) * w.lengte * 0.5
			w.hoek = hoek
			if _spel.terrein.is_klaar(w.pos):
				var h := _spel.terrein.hoogte(w.pos)
				w.hoogte = h if absf(h - w.hoogte) > 1.0 else lerpf(w.hoogte, h, minf(1.0, dt * 15.0))
			_spel.wagenpark.verplaatst(w)
		voor = w


func _zet_passagiers() -> void:
	if loc.pos.distance_squared_to(_spel.speler_pos()) > 40000.0:
		return
	var per := ZITJES.size()
	var leeg := wagons.size() * per - passagiers.size()      # de voorste zijn eraf gesprongen
	for i in passagiers.size():
		var n := i + leeg
		var w := wagons[n / per]
		var v := passagiers[i]
		v.pos = w.pos + ZITJES[n % per].rotated(w.hoek)
		v.hoogte = w.hoogte + IN_DE_BAK
		v.hoek = w.hoek
		v.snelheid = 0.0


## Ben je bij een halte, dan staan er ook andere mensen te wachten.
func _tik_wachtenden() -> void:
	for i in 2:
		var st := stations[i]
		var ver := st.perron.distance_to(_spel.speler_pos())
		var lijst: Array = wachtenden[i]
		if ver > 90.0:
			lijst.clear()
		elif lijst.is_empty() and ver < 70.0 and not (staat == Staat.STATION and doel == i) and _spel.terrein.is_klaar(st.perron):
			for k in 3:
				var v := Voetganger.new(_rng)
				v.pos = st.perron + Vector2(k * 1.1 - 3.4, _rng.randf_range(-0.3, 0.3)).rotated(st.hoek)
				v.hoogte = _spel.terrein.hoogte(v.pos)
				v.grond = v.hoogte
				v.hoek = st.hoek - PI * 0.5
				v.heeft_paraplu = false
				v.staat = Voetganger.Staat.WACHT
				_spel.voetgangers.op_weg_bij(v, st.pad.weg)
				_spel.voetgangers.mensen.push_front(v)
				lijst.append(v)


func tekst() -> String:
	if mee:
		if vraag.is_empty():
			return "De Hobbelslak" + ("   quiz: %d goed" % goed if gesteld > 0 else "")
		return "QUIZ %d/%d:  %s\n<  %s        %s  >      (%d)" % [gesteld, VRAGEN_PER_RIT, vraag[0], vraag[1 if goed_links else 2], vraag[2 if goed_links else 1], ceili(_denk)]
	if staat == Staat.ZELF:
		var over := ceili(tijd - klok)
		return "Naar halte %s   %d passagiers   %s\nStop in het gele vak. Niet botsen!" % [stations[doel].naam, passagiers.size() - 1, "nog %d:%02d" % [over / 60, over % 60] if over > 0 else "te laat, maar wel gezellig"]
	return ""
