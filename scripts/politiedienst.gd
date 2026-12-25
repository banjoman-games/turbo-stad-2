class_name Politiedienst
extends Werkdienst
## De politiedienst: begin bij Inspecteur Snor op het bureau en vang boeven. Drie soorten klussen, om de beurt:
## een dief te voet, een vluchtauto (rammen of klemrijden, dan rent de boef weg) en een hardrijder (achterna = bon).
## Zolang je dienst hebt krijg je geen sterren, maar brokken maken kost geld (`boete()`).

const LOON := 4500
const ERBIJ := 1000
const MEEST := 14000
const BOETE := 500
const BON := 0.6                     ## een bon levert minder op dan een arrestatie
const TEMPO := 9.0
const WIT := Color(0.95, 0.95, 0.97)
const KLUSSEN := ["voet", "auto", "hard"]
## [naam, wat hij deed, wat hij zegt als je hem pakt]
const DIEVEN := [
	["Vlugge Vera", "stal een slagroomtaart", "\"Het bewijs? Dat zit in mijn buik.\""],
	["Kleine Krelis", "jatte de pet van Inspecteur Snor", "\"Hij stond mij beter!\""],
	["Stille Stef", "steelt tuinkabouters", "\"Ze keken zo zielig...\""],
	["Gladde Gijs", "rent weg met een hele kassa", "\"Hij zat vast aan mijn hand!\""],
	["Dolle Dirk", "stal een eend uit het park", "\"Welke eend?\" Kwak, zegt zijn jas."]]
const VLUCHTERS := [
	["Racer Ronnie", "tankte zonder te betalen", "\"Ik dacht dat het een cadeautje was.\""],
	["Bennie Blik", "stal een auto met de hond er nog in", "\"Die hond reed, niet ik!\""],
	["Malle Molly", "vlucht met een kofferbak vol kaas", "\"Neem een stukje. Nee? Jammer.\""],
	["Toeter Ties", "jatte alle toeters van de stad", "\"TOET! Sorry, reflex.\""]]
const RACERS := [
	["Meneer Haast", "rijdt veel te hard", "\"Mijn soep staat nog op!\""],
	["Mevrouw Vroem", "rijdt door elk rood licht", "\"Rood? Ik noem dat donkeroranje.\""],
	["Sjakie Sjees", "racet door de stad", "\"Mijn rempedaal is voor de sier.\""],
	["Opa Plankgas", "is te laat voor de bingo", "\"Bingo! O nee, een bon.\""]]

var klus := ""
var _wie: Array
var _over := 0.0                     ## tijd die over was toen je hem pakte
var _nr := {}                        ## soort klus -> hoeveelste
var _boete_tijd := -INF


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Inspecteur Snor: \"Maak eerst af waar je mee bezig bent!\"")
		return
	_spel.politie.wis()
	_nr.clear()
	_boete_tijd = -INF
	_start("politiedienst", "Politiedienst", "Inspecteur Snor", "Vang boeven en breng ze naar het bureau. Bij drie missers is je dienst voorbij.",
		{"tekst": "Stap in de politieauto bij het bureau", "soort": Auto.Soort.POLITIE, "wijs": _spel.bureauplek, "klaar": "\"G = sirene. Stoppen? Loop het bureau weer in.\"",
		"klaarzet": {"soort": Auto.Soort.POLITIE, "kleur": WIT, "plek": _spel.bureauplek, "hoek": _spel.bureauhoek}})


func _basis() -> Vector2:
	return _spel.missies._op_straat(_spel.politie.bureau_pos)


func stap_klaar(s: Dictionary) -> void:
	if s.has("boef") or s.has("volg"):
		_over = _spel.missies.tijd_over
	if s.has("boef"):
		_spel.geluid.emit("klik", _spel.speler_pos(), 0.8)
		var w := _spel.missies.wagen
		if w and not w.rijdt():
			_spel.verkeer.neem_over(w.auto)        # een collega rijdt de vluchtauto weg
	if not s.has("rit"):
		return
	var loon := mini(LOON + ERBIJ * ritten, MEEST)
	if klus == "hard":
		loon = roundi(loon * BON / 100.0) * 100
	else:
		_spel.auto.schade = 0.0                    # de monteur van het bureau
	_betaal(loon + _fooi(_over), "%s heeft een bon!" % _wie[0] if klus == "hard" else "%s zit achter slot en grendel!" % _wie[0])
	_nieuwe_rit()


func _telling() -> String:
	return "%d %s gepakt" % [ritten, "boef" if ritten == 1 else "boeven"]


## Iemand aangereden of iets anders stouts gedaan, terwijl je agent bent (Politie.misdaad).
func boete() -> void:
	if _spel.speeltijd - _boete_tijd < 4.0:
		return
	_boete_tijd = _spel.speeltijd
	var bedrag := mini(BOETE, _spel.geld)
	_spel.geld -= bedrag
	verdiend -= bedrag
	_spel.melding.emit("Inspecteur Snor: \"Voorzichtig, jij! Dat kost je %s.\"" % Winkels.euro(bedrag))


func _nieuwe_rit() -> void:
	var ms := _spel.missies
	var soort := Auto.Soort.POLITIE
	var basis := _basis()
	var vanaf := basis if _spel.te_voet else _spel.auto.pos
	klus = _volgende(KLUSSEN.map(func(k): return [k]))[0]
	var lijst: Array = {"voet": DIEVEN, "auto": VLUCHTERS, "hard": RACERS}[klus]
	if not _nr.has(klus):
		_nr[klus] = _rng.randi() % lijst.size()
	_wie = lijst[_nr[klus] % lijst.size()]
	_nr[klus] += 1
	var n := ritten
	var kop := "Klus %d: " % (n + 1)
	var weg := "%s is ontsnapt!" % _wie[0]
	var uit: Array[Dictionary] = []
	match klus:
		"voet":
			var p := _zoek_plek(basis)
			uit.append({"tekst": kop + "%s %s. Erheen!" % [_wie[0], _wie[1]], "doel": p, "straal": 24.0, "soort": soort, "sirene": true,
				"tijd": ms._reistijd([vanaf, p], TEMPO, 25.0), "op": weg, "klaar": "Daar is hij! Stap uit en ren erachteraan!" if _wie[0] != "Vlugge Vera" else "Daar is ze! Stap uit en ren erachteraan!"})
			uit.append({"tekst": kop + "pak %s (te voet)" % _wie[0], "boef": p, "tijd": maxf(75.0 - n * 2.0, 50.0), "op": weg, "klaar": _wie[2]})
		"auto":
			uit.append({"tekst": kop + "%s %s. Ram de vluchtauto!" % [_wie[0], _wie[1]], "soort": soort, "sirene": true, "ram": 3, "op": weg, "tijd": 150.0,
				"wagen": {"soort": Auto.Soort.SPORT if n > 4 else Auto.Soort.GEWOON, "kleur": Color.from_hsv(_rng.randf(), 0.75, 0.85), "bij": _in_de_buurt(vanaf), "tempo": minf(1.2 + n * 0.04, 1.6)},
				"klaar": "De auto is stuk! %s gaat er te voet vandoor!" % _wie[0]})
			uit.append({"tekst": kop + "stap uit en pak %s" % _wie[0], "boef": Vector2.INF, "tijd": maxf(75.0 - n * 2.0, 50.0), "op": weg, "klaar": _wie[2]})
		"hard":
			uit.append({"tekst": kop + "%s %s. Blijf er vlak achter!" % [_wie[0], _wie[1]], "soort": soort, "sirene": true, "volg": 10.0, "volg_max": 28.0, "volg_kwijt": 25.0, "op": weg, "tijd": 110.0,
				"wagen": {"soort": Auto.Soort.SPORT, "kleur": Color.from_hsv(_rng.randf(), 0.8, 0.9), "bij": _in_de_buurt(vanaf), "tempo": minf(1.15 + n * 0.03, 1.5)}, "klaar": _wie[2], "rit": true})
	if klus != "hard":
		uit.append({"tekst": kop + "breng %s naar het bureau" % _wie[0], "doel": basis, "stop": true, "straal": 10.0, "soort": soort, "tijd": 0.0, "rit": true})
	uit[0]["begin"] = true
	missie.stappen.append_array(uit)


## Een plek op de weg waar hij vandaan komt scheuren: niet vlak voor je neus, wel al geladen.
func _in_de_buurt(p: Vector2) -> Vector2:
	var plekken := _spel.verkeer.plekken
	for poging in 400:
		var q: Vector2 = plekken[_rng.randi() % plekken.size()][2]
		var d := q.distance_to(p)
		if d > 45.0 and d < 100.0 and Terrein.in_stad(q) and _spel.terrein.is_klaar(q) and _spel.missies._afstand(p, q) < 260.0:
			return q
	return p
