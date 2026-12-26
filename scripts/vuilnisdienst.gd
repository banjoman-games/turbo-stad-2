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

var baas: Baas                       ## Fred
var _stort := Vector2.INF


func _init(spel: Spel) -> void:
	super(spel)
	baas = Baas.new(spel, Vector2(560, 760), Noodklus.VUILNISMAN, PRAAT)


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Fred Stank: \"Maak eerst af waar je mee bezig bent!\"")
		return
	_start("vuilnisdienst", "Vuilnisdienst", "Fred Stank", "Haal zakken op en breng ze heel naar de stort. Bij drie missers is je dienst voorbij.",
		MissiesNood._stap_in(baas.plek, Auto.Soort.VUILNIS, "Stap in de vuilniswagen", "\"Raampje open! Stoppen kan met je telefoon.\""))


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
	var vanaf: Vector2 = ms._op_straat(baas.plek[0]) if _spel.te_voet else _spel.auto.pos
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
	var midden := _zoek_plek(_spel.missies._op_straat(baas.plek[0]))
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
