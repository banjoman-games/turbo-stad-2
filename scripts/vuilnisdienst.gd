class_name Vuilnisdienst
extends Werkdienst
## De vuilnisdienst: Fred Stank staat bij zijn wagen op straat (F op de kaart). Jij rijdt, Fred gooit de zakken erin.
## Elke ronde: een paar plekken langs, en dan alles naar de stort zonder te veel te botsen (anders vliegt de klep open).
## Soms zit er iets in het vuilnis dat geld waard is.

const LOON := 4000
const ERBIJ := 1000
const MEEST := 13000
const TEMPO := 7.0                   ## m/s waarmee je het moet kunnen halen
const SNELLER := 0.4
const SNELST := 11.0
const PER_STOP := 24.0               ## s: stoppen, Fred gooit twee zakken, verder
const PLEKKEN := 3                   ## in de eerste ronde; elke twee rondes een meer
const MEEST_PLEKKEN := 6
const ZIET := 45.0                   ## zo dichtbij staat Fred er (m)
## [wat Fred vindt, wat het waard is]
const VONDSTEN := [
	["een halve pizza. \"Lunch!\"", 0],
	["een gouden kies. \"Niet van mij. Denk ik.\"", 2500],
	["een pratende knuffelbeer. \"Hij zegt dat ik stink.\"", 800],
	["42 linkersokken. \"Eindelijk een paar!\"", 300],
	["een schilderij van een boze kip. \"Kunst!\"", 4000],
	["een wekker die nog afgaat. \"TRRRING! Goedemorgen!\"", 500],
	["zijn eigen broodtrommel van vorig jaar. \"Er zit nog iets in...\"", 0],
	["een trofee: Beste Buurman 1987. \"Die zet ik thuis neer.\"", 1000]]
const PRAAT := ["Ruik jij iets? Ik niet!", "Zin in een rondje? Jij rijdt!", "Mijn neus zit al jaren dicht.", "Zakken zijn net kussens, maar dan vies."]

var plek := [Vector2.INF, 0.0]       ## hier staat de vuilniswagen: [plek, hoek]
var fred: Voetganger                 ## alleen als je in de buurt bent en niet aan het werk
var _fred_plek := Vector2.INF
var _stort := Vector2.INF
var _praat := 3.0


func _init(spel: Spel) -> void:
	super(spel)
	plek = spel.stoepplek(Vector2(560, 760))
	_fred_plek = plek[0] + Vector2.from_angle(plek[1]).orthogonal() * 3.0
	var beste := INF
	for i in 24:                                   # een ruime plek rond de wagen, zo dicht mogelijk bij de straat
		var p: Vector2 = plek[0] + Vector2.from_angle(i * TAU / 12.0) * (4.0 if i < 12 else 6.0)
		var d := spel.wegen.afstand_tot_weg(p)
		if d > 1.5 and d < beste and spel.gebouwen.vrij(p, 2.2) and spel.natuur.botsing(p, 1.2, spel.terrein.bereken(p.x, p.y)) == Vector2.ZERO \
				and spel.wagenpark.rond(p, 3.0).is_empty():
			beste = d
			_fred_plek = p


## Elke tik vanuit Spel: Fred staat bij zijn wagen te wachten.
func tik(dt: float) -> void:
	var vg := _spel.voetgangers
	if fred and not vg.mensen.has(fred):
		fred = null
	if fred and fred.staat == Voetganger.Staat.LOOPT:       # omver gereden of opzij gesprongen: hij blijft waar hij is
		fred.staat = Voetganger.Staat.WACHT
	if _spel.missies.actief:                       # hij zit naast je, of je hebt iets anders te doen
		if fred and bezig():
			fred.weg_ermee = true
		return
	var d := _spel.speler_pos().distance_to(_fred_plek)
	if fred == null:
		if d < minf(ZIET, vg.afstand) and _spel.terrein.is_klaar(_fred_plek):
			_zet_fred()
		return
	_praat -= dt
	if d < 9.0 and _praat <= 0.0 and fred.staat == Voetganger.Staat.WACHT:
		_praat = 7.0
		fred.hoek = (_spel.speler_pos() - fred.pos).angle()
		fred.zeg(PRAAT[randi() % PRAAT.size()])


func _zet_fred() -> void:
	fred = Voetganger.new(_rng)
	var h := _spel.terrein.hoogte(_fred_plek)
	fred.pos = _fred_plek + _spel._duw_speler(_fred_plek, h)
	fred.hoogte = h
	fred.grond = h
	fred.shirt = Noodklus.VUILNISMAN
	fred.heeft_paraplu = false
	fred.hoek = (fred.pos - plek[0]).angle()
	fred.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(fred, _spel.verkeer.banen.dichtstbij(fred.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(fred)


## Staat de speler naast Fred?
func bij_fred() -> bool:
	return fred != null and _spel.te_voet and not _spel.reist() and fred.staat == Voetganger.Staat.WACHT and _spel.missies.actief == null \
			and fred.pos.distance_to(_spel.speler.pos) < 2.2 and absf(fred.hoogte - _spel.speler.hoogte) < 1.5


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Fred Stank: \"Maak eerst af waar je mee bezig bent!\"")
		return
	_start("vuilnisdienst", "Vuilnisdienst", "Fred Stank", "Haal zakken op en breng ze heel naar de stort. Bij drie missers is je dienst voorbij.",
		MissiesNood._stap_in(plek, Auto.Soort.VUILNIS, "Stap in de vuilniswagen", "\"Raampje open! Stoppen kan met je telefoon.\""))


func stap_klaar(s: Dictionary) -> void:
	if s.has("vuilnis"):
		var v: Array = _volgende(VONDSTEN)
		_spel.melding.emit("Fred vindt %s" % v[0])
		if v[1] > 0:
			verdiend += v[1]
			_spel.verdien(v[1], "voor de vondst")
	if s.has("rit"):
		_betaal(mini(LOON + ERBIJ * ritten, MEEST) + _fooi(_spel.missies.tijd_over), "KLEDDER! De wagen is weer leeg")
		_nieuwe_rit()


func _telling() -> String:
	return "%d %s gereden" % [ritten, "ronde" if ritten == 1 else "rondes"]


## Twee stappen erbij: zakken ophalen en naar de stort.
func _nieuwe_rit() -> void:
	var ms := _spel.missies
	var soort := Auto.Soort.VUILNIS
	if _stort == Vector2.INF:
		_stort = ms._buiten_de_stad()
	var vanaf: Vector2 = ms._op_straat(plek[0]) if _spel.te_voet else _spel.auto.pos
	var stops := _zoek_stops(mini(PLEKKEN + ritten / 2, MEEST_PLEKKEN))
	var verste := stops[0]                         # wie weet welke jij het laatst doet
	for p in stops:
		if p.distance_to(_stort) > verste.distance_to(_stort):
			verste = p
	var tempo := minf(TEMPO + SNELLER * ritten, SNELST)
	var kop := "Ronde %d: " % (ritten + 1)
	missie.stappen.append({"tekst": kop + "stop naast de zakken en wacht op Fred", "vuilnis": stops, "soort": soort,
		"tijd": MissiesStad._rondje_tijd(ms, vanaf, stops, tempo, PER_STOP) + 15.0, "op": "Te laat! De meeuwen hebben alles opengepikt"})
	missie.stappen.append({"tekst": kop + "breng alles heel naar de stort", "doel": _stort, "stop": true, "straal": 9.0, "soort": soort,
		"voorzichtig": 5, "kapot": "De klep vloog open! De hele straat ligt vol bananenschillen",
		"tijd": ms._reistijd([verste, _stort], tempo, 40.0), "op": "De stort is al dicht! Nu ligt alles bij Fred thuis", "rit": true})


## Een paar stoepen bij elkaar in de buurt, elke ronde in een andere wijk.
func _zoek_stops(n: int) -> Array[Vector2]:
	var midden := _zoek_plek(_spel.missies._op_straat(plek[0]))
	var uit: Array[Vector2] = [midden]
	var plekken := _spel.verkeer.plekken
	for poging in 400:
		if uit.size() >= n:
			break
		var q: Vector2 = plekken[_rng.randi() % plekken.size()][2]
		if q.distance_to(midden) > 170.0 or not Terrein.in_stad(q) or uit.any(func(u): return u.distance_to(q) < 50.0):
			continue
		var p := MissiesNood._stoepen(_spel.missies, [q])[0]
		if _spel.wegen.afstand_tot_weg(p) > 0.5 and uit.all(func(u): return u.distance_to(p) > 40.0):
			uit.append(p)
	return uit
