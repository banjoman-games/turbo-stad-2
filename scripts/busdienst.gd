class_name Busdienst
extends Werkdienst
## De busdienst: begin bij Buschauffeur Bertus (1 op de kaart) en rijd zelf lijn 1, van halte naar halte (zie Buslijn).
## Stop bij de halte en wacht tot iedereen binnen is. Bij elke halte stapt ook een gekke gast in, met een wens (`GASTEN`).
## Een rit = van de ene halte naar de volgende. Sta je precies goed, dan krijg je extra.

const LOON := 2500
const ERBIJ := 500
const MEEST := 9000
const PER_KAARTJE := 100
const NETJES := 1000                 ## precies bij de halte gestopt
const PRECIES := 1.6                 ## zo precies is dat (m)
const TEMPO := 5.5                   ## m/s waarmee je het moet kunnen halen
const SNELLER := 0.25
const SNELST := 9.0
const STOP_VER := 8.0                ## zo dicht bij de halte gaan de deuren open (m)
const DEUREN := 9.0                  ## zo lang wachten de deuren hoogstens op de laatste (s)
const REM_VANAF := 11.0              ## m/s: hard genoeg om iemand wakker te remmen
const REM_TIJD := 2.5
const WEG := "De bus is stuk! Bertus zet een nieuwe voor je klaar"
const PRAAT := ["Dertig jaar lijn 1. En nog steeds verdwaal ik.", "Jij rijden? Dan eet ik mijn boterham op!", "Niet praten met de chauffeur. O wacht, dat ben ik.", "Op tijd rijden? Dat is voor treinen."]
## [naam, wens, wat er in beeld staat, wat hij onderweg zegt, wat hij bij het uitstappen zegt]
## rustig = bijna niet botsen, haast = minder tijd, uit = wil er onderweg uit, slaap = wakker remmen, zwart = heeft geen kaartje
const GASTEN := [
	["Eier-Eef", "rustig", "heeft 144 eieren op schoot. Niet botsen!", "\"Nummer 87 kraakte. Ik hoorde het.\"", "Allemaal heel! Nou ja, bijna."],
	["Knipoog Kobus", "zwart", "knipoogt wel erg veel", "\"Kaartje? Dat zit in mijn andere broek.\"", ""],
	["Snurkende Sjors", "slaap", "slaapt en snurkt door de hele bus", "\"Zzzzz... nog vijf haltes, mam...\"", "Ben ik er al? Wie heeft er gekwijld?"],
	["Mevrouw Stop", "uit", "drukt op elk knopje", "\"PING! PING! PING!\"", "Hier woon ik niet eens!"],
	["Trompet Trudy", "haast", "moet nu naar het orkest!", "\"TETTERETET! Dat betekent: harder.\"", "Op tijd! TETTERETET!"],
	["Professor Wiebel", "rustig", "houdt een flesje vast waar BOEM op staat", "\"Het borrelt. Hoort dat? Nee, dat hoort niet.\"", "Geen boem. Jammer eigenlijk."],
	["Onzichtbare Otto", "zwart", "zegt dat niemand hem kan zien", "\"Hoe weet u dat ik geen kaartje heb? U ziet mij niet!\"", ""],
	["Kapper Kuif", "rustig", "knipt onderweg een klant", "\"Eén hobbel en hij is kaal.\"", "Prachtig! Op dat ene oor na."],
	["Dromer Douwe", "uit", "zit in de verkeerde bus", "\"Is dit niet de boot naar Palmpje?\"", "Ik zie geen zee. Ik wacht wel."],
	["Tante Tik", "haast", "kijkt op vijf horloges tegelijk", "\"Tik tak! Ze lopen allemaal anders, maar u bent te laat.\"", "Precies op tijd! Op één horloge."],
	["Nachtwaker Nico", "slaap", "is van zijn werk nog heel moe", "\"Zzz... halt... wie is daar... zzz...\"", "Ik sliep niet. Ik bewaakte mijn oogleden."],
	["Gratis Gerda", "zwart", "betaalt met een knoop", "\"Het is een heel mooie knoop.\"", ""]]

var baas: Baas
var aan_boord := 0                   ## gewone reizigers in de bus
var gast := []                       ## de gekke gast die nu meerijdt, of leeg
var _komt := []                      ## en wie er bij de volgende halte staat
var _wacht: Voetganger               ## dat is hij
var _halte := 0                      ## nummer van de halte waar je heen moet
var _bus: Auto
var _open := -1.0                    ## zo lang zijn de deuren al open (< 0 = dicht)
var _stond := Vector2.ZERO
var _stappen_in: Array[Voetganger] = []
var _kaartjes := 0
var _netjes := false
var _zegt := -1.0
var _hard := 0.0


func _init(spel: Spel) -> void:
	super(spel)
	var plek := _standplaats()
	baas = Baas.new(spel, plek[0], Buslijn.KLEUR, PRAAT, plek.slice(0, 2))
	baas.sta = plek[2]


## Een bus is negen meter lang: zoek een stuk stoep in de buurt van een halte waar hij helemaal past, met plek voor Bertus.
func _standplaats() -> Array:
	for h in _spel.buslijn.haltes:
		for i in 40:
			var s := h.s + (i / 2 + 7) * 2.0 * (1.0 if i % 2 else -1.0)
			if s < 8.0 or s > h.pad.lengte - 8.0:
				continue
			var voor := (h.pad.op(s + 1.0) - h.pad.op(s - 1.0)).normalized()
			var opzij := -voor.orthogonal()        # de kant van de halte
			for ver: float in [4.2, 5.0, 6.0]:
				var p := h.pad.op(s) + opzij * ver
				var sta := p + voor * 2.5 - opzij * 2.4
				if [-3.6, -1.2, 1.2, 3.6].all(func(d): return _past(p + voor * d, 1.7)) and _past(sta, 0.7):
					return [p, voor.angle(), sta]
				sta = p + voor * 2.5 + opzij * 2.4
				if [-3.6, -1.2, 1.2, 3.6].all(func(d): return _past(p + voor * d, 1.7)) and _past(sta, 0.7):
					return [p, voor.angle(), sta]
	push_warning("Geen plek voor de bus van Bertus")
	return [Vector2.INF, 0.0, Vector2.INF]


func _past(p: Vector2, straal: float) -> bool:
	var h := _spel.terrein.bereken(p.x, p.y)
	return _spel.wegen.afstand_tot_weg(p) > straal - 0.3 and _spel.gebouwen.vrij(p, straal) and _spel.natuur.botsing(p, straal, h) == Vector2.ZERO \
			and _spel.wagenpark.rond(p, straal + 2.5).is_empty() and _spel.fietsplekken.all(func(f): return f[0].distance_to(p) > straal + 1.5) \
			and _spel.winkels.winkels.all(func(w): return w.pos.distance_to(p) > 7.0) \
			and _spel.buslijn.haltes.all(func(q): return q.pos.distance_to(p) > 6.0) \
			and _spel.bureaus.lijst.all(func(b): return b.pos.distance_to(p) > 9.0 and b.parkeer[0].distance_to(p) > 9.0) \
			and [_spel.taxidienst.baas, _spel.vuilnisdienst.baas].all(func(b): return b.plek[0].distance_to(p) > 12.0)


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Bertus: \"Maak eerst af waar je mee bezig bent!\"")
		return
	_bus = null
	_wacht = null
	aan_boord = 0
	gast = []
	_dicht()
	_zoek_eerste_halte()
	_start("busdienst", "Busdienst", "Buschauffeur Bertus", "Rijd lijn 1 van halte naar halte. Bij drie missers is je dienst voorbij.",
		{"tekst": "Stap in de bus van Bertus", "soort": Auto.Soort.BUS, "wijs": baas.plek[0], "klaar": "\"Remmen is links. Of rechts. Stoppen kan met je telefoon!\"",
		"klaarzet": _nieuwe_bus()})


func _nieuwe_bus() -> Dictionary:
	return {"soort": Auto.Soort.BUS, "kleur": Buslijn.KLEUR, "plek": baas.plek[0], "hoek": baas.plek[1]}


func _telling() -> String:
	return "%d %s gereden" % [ritten, "halte" if ritten == 1 else "haltes"]


func _plek(h: Buslijn.Halte) -> Vector2:
	return h.pad.op(h.s)


## De dichtstbijzijnde halte die vóór je ligt als je wegrijdt bij Bertus.
func _zoek_eerste_halte() -> void:
	var voor := Vector2.from_angle(baas.plek[1])
	var beste := INF
	for i in _spel.buslijn.haltes.size():
		var naar: Vector2 = _plek(_spel.buslijn.haltes[i]) - baas.plek[0]
		var d := naar.length() * (1.0 if naar.dot(voor) > 0.0 else 3.0) + (1000.0 if naar.length() < 40.0 else 0.0)
		if d < beste:
			beste = d
			_halte = i


# ---------------------------------------------------------------- de ritten

func _nieuwe_rit() -> void:
	var ms := _spel.missies
	var soort := Auto.Soort.BUS
	var eerste := missie.stappen.size() == 1
	var nieuw := _bus != null and not _bus_is_er()
	if nieuw:
		_bus = null
		aan_boord = 0
		gast = []
		_zoek_eerste_halte()
	var vanaf: Vector2 = ms._op_straat(baas.plek[0]) if _bus == null else _bus.pos
	var h := _spel.buslijn.haltes[_halte]
	var doel := _plek(h)
	var tempo := minf(TEMPO + SNELLER * ritten, SNELST)
	var kop := "Halte %d: " % (ritten + 1)
	var wens: String = "" if gast.is_empty() else gast[1]
	_komt = _volgende(GASTEN)
	_wacht = null
	_zegt = 6.0
	_hard = 0.0
	_dicht()
	var uit: Array[Dictionary] = []
	var stap := {"tekst": kop + "rijd naar %s" % h.naam, "doel": doel, "stop": true, "straal": STOP_VER + 1.0, "soort": soort, "halte": true, "voorzichtig": 6,
		"kapot": "Alle reizigers zijn misselijk. Niemand durft nog mee", "tijd": ms._reistijd([vanaf, doel], tempo, 40.0), "op": "Veel te laat! De reizigers zijn gaan lopen"}
	match wens:
		"rustig":
			stap.tekst = kop + "%s. %s %s" % [h.naam, gast[0], gast[2]]
			stap.voorzichtig = 2
			stap.kapot = "KRAK! Dat was de spullenboel van %s" % gast[0]
		"haast":
			stap.tekst = kop + "snel naar %s! %s %s" % [h.naam, gast[0], gast[2]]
			stap.tijd = ms._reistijd([vanaf, doel], tempo + 2.0, 20.0)
			stap.op = "Te laat voor %s!" % gast[0]
		"zwart":
			stap.tekst = kop + "%s. %s %s" % [h.naam, gast[0], gast[2]]
		"uit":
			var halverwege := _onderweg(vanaf, doel)
			uit.append({"tekst": kop + "%s %s en wil er NU uit!" % [gast[0], gast[2]], "doel": halverwege, "stop": true, "straal": 9.0, "soort": soort, "eruit": true,
				"tijd": ms._reistijd([vanaf, halverwege], tempo, 30.0), "op": "%s klimt boos uit het raam" % gast[0]})
			stap.tijd = ms._reistijd([halverwege, doel], tempo, 40.0)
		"slaap":
			uit.append({"tekst": kop + "%s %s. Rijd 40 en trap dan hard op de rem!" % [gast[0], gast[2]], "soort": soort, "wakker": true,
				"tijd": 75.0, "op": "%s slaapt door tot morgen" % gast[0], "klaar": "%s: \"WAT? WIE? Is dit mijn halte?\"" % gast[0]})
	if nieuw:
		stap.klaarzet = _nieuwe_bus()
		stap.wijs = baas.plek[0]
		stap.tijd += ms._reistijd([_spel.speler_pos(), vanaf], 3.0, 30.0)
	elif eerste:
		stap.tijd += 15.0
	uit.append(stap)
	if wens == "zwart":
		stap.klaar = "%s heeft geen kaartje en rent weg! Stap uit en erachteraan!" % gast[0]
		uit.append({"tekst": kop + "pak %s (te voet)" % gast[0], "boef": h.pos, "tijd": 75.0, "op": "%s is ontsnapt, zonder te betalen" % gast[0],
			"klaar": "\"Goed, goed! Ik betaal. Heeft u terug van een knoop?\""})
		uit.append({"tekst": kop + "stap weer in de bus", "soort": soort, "rit": true, "tijd": 60.0, "op": "De reizigers rijden bijna zelf weg"})
	else:
		stap.rit = true
	missie.stappen.append_array(uit)


## Ongeveer halverwege, midden in een straat.
func _onderweg(van: Vector2, naar: Vector2) -> Vector2:
	var kijk := _bus.vooruit() if _bus else Vector2.ZERO
	var paden := _spel.verkeer.banen.kortste(van, kijk, naar)
	var beste := naar
	var verschil := INF
	for p: Rijbanen.Pad in paden:
		var q := p.op(p.lengte * 0.5)
		var d := absf(q.distance_to(van) - q.distance_to(naar))
		if d < verschil and q.distance_to(van) > 25.0 and q.distance_to(naar) > 25.0:
			verschil = d
			beste = q
	return beste


func _bus_is_er() -> bool:
	return _bus != null and _spel.wagenpark.is_van_ons(_bus) and not _bus.is_kapot()


func wijs(s: Dictionary) -> Vector2:
	if s.has("soort") and not s.has("wijs") and not _spel.missies.in_goede_auto():
		return _bus.pos if _bus_is_er() else baas.plek[0]
	return Vector2.INF


# ---------------------------------------------------------------- rijden en stoppen

func mag_door(s: Dictionary, dt: float) -> bool:
	if not s.has("soort"):
		return true
	if _spel.missies.in_goede_auto() and not _spel.auto.is_kapot():
		_bus = _spel.auto                          # een andere bus mag ook
	elif _bus != null and not _bus_is_er():
		_spel.missies._fout(WEG, WEG)
		return false
	else:
		return true                                # uitgestapt: Missies zegt zelf dat je weer in moet stappen
	_hard = REM_TIJD if absf(_bus.snelheid) >= REM_VANAF else _hard - dt
	if not gast.is_empty() and _zegt > 0.0 and (s.has("halte") or not s.has("rit")):
		_zegt -= dt
		if _zegt <= 0.0:
			_spel.melding.emit("%s: %s" % [gast[0], gast[3]])
	if s.has("wakker"):
		if _hard > 0.0 and absf(_bus.snelheid) < 1.0:
			_zegt = -1.0                           # hij snurkt niet meer
			return true
		return false
	if s.has("halte"):
		return _tik_halte(s, dt)
	return true


## Staat de bus bij de halte, dan gaan de deuren open. True = iedereen zit en je kunt weg.
func _tik_halte(s: Dictionary, dt: float) -> bool:
	var h := _spel.buslijn.haltes[_halte]
	if _wacht and _wacht not in _stappen_in and not _spel.voetgangers.mensen.has(_wacht):
		_wacht = null
	if _wacht == null and _open < 0.0 and h.pos.distance_to(_bus.pos) < minf(70.0, _spel.voetgangers.afstand - 5.0) and _spel.terrein.is_klaar(h.pos):
		_wacht = _maak(h.pos + Vector2.from_angle(h.hoek) * 2.6)
		_wacht.hoek = h.hoek - PI * 0.5
		_wacht.staat = Voetganger.Staat.WACHT
	if _open < 0.0:
		if _bus.pos.distance_to(s.doel) < STOP_VER and absf(_bus.snelheid) < 0.5:
			_doe_open(h, s)
		return false
	if _bus.pos.distance_to(_stond) > 1.5:         # weggereden met de deuren open
		_spel.melding.emit("\"HO! Mijn been zit er nog tussen!\" Stop weer bij de halte")
		for v in _stappen_in:
			if v.staat == Voetganger.Staat.INSTAP and not v.weg_ermee:
				v.staat = Voetganger.Staat.WACHT
		_tel_in()
		_dicht()
		s.tekst = s.gewoon
		return false
	_open += dt
	var nog := _stappen_in.any(func(v): return not v.weg_ermee and v.staat == Voetganger.Staat.INSTAP)
	if _open < 2.5 or (nog and _open < DEUREN):
		return false
	_tel_in()
	return true


func _doe_open(h: Buslijn.Halte, s: Dictionary) -> void:
	_open = 0.0
	_stond = _bus.pos
	s.gewoon = s.tekst
	s.tekst = "%s: de deuren zijn open, even wachten..." % h.naam
	_spel.geluid.emit("dingdong", _bus.pos, 0.8)
	_netjes = _bus.pos.distance_to(s.doel) < PRECIES and absf(_bus.vooruit().dot(Vector2.from_angle(h.hoek))) > 0.97
	h.leeg = 0.0                                   # straks komen er weer nieuwe mensen
	var deur := _deur(h.pos, _bus.lengte * 0.5 - 1.2)
	for v in _spel.voetgangers.mensen:
		if v.staat == Voetganger.Staat.WACHT and (v.halte == h or v == _wacht):
			v.staat = Voetganger.Staat.INSTAP
			v.vlucht = deur
			v.tijd = DEUREN + 1.0
			v.loop_snelheid = 2.6
			_stappen_in.append(v)
	for i in mini(aan_boord, _rng.randi_range(1, 3)):
		_maak(_deur(h.pos, -0.5 - i))
		aan_boord -= 1
	if not gast.is_empty() and gast[1] != "zwart":
		_zet_uit(gast[4])


## Naast de bus, aan de kant van `p`, zoveel meter voor of achter het midden.
func _deur(p: Vector2, langs: float) -> Vector2:
	var kant := 1.0 if (p - _bus.pos).dot(_bus.rechts()) >= 0.0 else -1.0
	return _bus.pos + _bus.rechts() * kant * (_bus.breedte * 0.5 + 0.6) + _bus.vooruit() * langs


func _tel_in() -> void:
	for v in _stappen_in:
		if v.weg_ermee and v != _wacht:
			aan_boord += 1
			_kaartjes += 1


func _dicht() -> void:
	_open = -1.0
	_stappen_in.clear()


func _zet_uit(tekst: String) -> void:
	if not gast.is_empty() and _bus_is_er():
		_maak(_deur(_bus.pos + _bus.rechts(), 0.5)).zeg(tekst)
	gast = []


func stap_klaar(s: Dictionary) -> void:
	if s.has("eruit"):
		_spel.geluid.emit("deur", _bus.pos, 0.8)
		_zet_uit(gast[4])
	if s.has("boef"):
		_spel.geluid.emit("klik", _spel.speler_pos(), 0.8)
	if s.has("halte"):
		_halte = (_halte + 1) % _spel.buslijn.haltes.size()
		gast = _komt if _wacht and _wacht.weg_ermee else []
		_spel.geluid.emit("deur", _bus.pos, 0.8)
	if not s.has("rit"):
		return
	var loon := mini(LOON + ERBIJ * ritten, MEEST) + _kaartjes * PER_KAARTJE
	var tekst := "%d %s verkocht" % [_kaartjes, "kaartje" if _kaartjes == 1 else "kaartjes"]
	if not s.has("halte"):
		loon += LOON
		tekst += ", en een boete geïnd!"
	elif _netjes:
		loon += NETJES
		tekst = "Precies bij de halte gestopt! " + tekst
	_kaartjes = 0
	_betaal(loon, tekst)
	_nieuwe_rit()


func misser(waarom: String) -> bool:
	var s := _spel.missies.stap()
	if s.has("halte") or s.has("eruit") or s.has("wakker"):    # bij de boef zit de nieuwe gast al in de bus
		_zet_uit("Bah! Ik neem de fiets!")
	return super(waarom)


func afgelopen() -> void:
	_zet_uit("Eindpunt? Hier?")
	if _wacht and _wacht.staat == Voetganger.Staat.WACHT:
		_wacht.staat = Voetganger.Staat.LOOPT
	_wacht = null
	_dicht()
	super()
