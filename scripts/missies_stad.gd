class_name MissiesStad
extends RefCounted
## Missies: klusjes, bezorgen, dieren en races in en rond de stad. Hoe een stap werkt, staat bovenaan missies.gd.

const VAK := "Klusjes"


static func schrijf(m: Missies) -> void:
	var platzak := m._op_straat(m._spel.gebouwen.bord_pos)
	_honden(m)
	_krant(m)
	_lijn_een(m)
	_schapen(m, platzak)
	_taart(m, platzak)
	_ijsco(m)
	_kabouters(m)
	_koeien(m, platzak)
	_koffer(m)
	_baron(m)


# ---------------------------------------------------------------- dieren

static func _honden(m: Missies) -> void:
	var park := _vrije_plek(m, Vector2(525, 805))
	var park2 := _vrije_plek(m, Vector2(625, 855))
	var harrie := _vrije_plek(m, park2 + Vector2(45, 0))
	m._nieuw("honden", "Vijf Hondjes Los", "Uitlaat-Harrie", 120, "Ik liet vijf honden uit. Of eigenlijk lieten zij mij uit. Nu zijn ze weg! Aai ze, dan worden ze weer braaf.", [
		{"tekst": "Rijd naar het eerste park", "doel": m._op_straat(park), "straal": 9.0, "klaar": "Woef! Je hoort ze al."},
		{"tekst": "Stap uit en aai de weggelopen honden", "doel": park, "dier": Dieren.Soort.HOND, "aai": 3, "klaar": "Drie brave hondjes. Nu de rakkers nog."},
		{"tekst": "Zoek de andere twee in het volgende park", "doel": m._op_straat(park2), "straal": 9.0, "klaar": "Daar! Ze graven een kuil. Een diepe."},
		{"tekst": "Aai de twee gravers", "doel": park2, "dier": Dieren.Soort.HOND, "aai": 2, "klaar": "Ze lopen met je mee. Snel naar Harrie!"},
		{"tekst": "Ren met de honden naar Harrie", "doel": harrie, "straal": 4.0, "te_voet": true, "tijd": 40.0, "klaar": "\"Mijn schatjes! En mijn schoen!\""}]).vak = VAK


static func _schapen(m: Missies, platzak: Vector2) -> void:
	var boerderij := m._gebouw_bij(Vector2(926, 819), Gebouwen.Soort.BOERDERIJ)
	var weg := m._op_straat(boerderij.pos)
	var deur := m._spel.voordeur(boerderij)
	m._nieuw("schapen", "Schaapjes Tellen", "Boer Barend", 130, "Gaap... Ik kan niet slapen. Schaapjes tellen lukt niet, ze staan nooit stil! Breng je warme melk en tel jij ze even?", [
		{"tekst": "Haal warme melk bij City Platzak", "doel": platzak, "stop": true, "uur": 21.5, "klaar": "Met een lepeltje honing."},
		{"tekst": "Breng de melk naar Boer Barend (niet knoeien!)", "doel": weg, "stop": true, "straal": 8.0, "kapot": "De melk zit nu in de vloermat.", "voorzichtig": 3, "klaar": "\"Slurp. Nu de schapen nog. Gaaap.\""},
		{"tekst": "Tel de schapen: sluip erheen en aai ze", "doel": _vrije_plek(m, boerderij.pos.lerp(weg, -0.8)), "dier": Dieren.Soort.SCHAAP, "aai": 5, "klaar": "Vijf! Of telde je die ene dubbel?"},
		{"tekst": "Zing een slaapliedje bij de deur van Barend", "doel": deur, "straal": 3.5, "te_voet": true, "wacht": 6.0, "klaar": "\"Zzzzzz...\""}]).vak = VAK


static func _koeien(m: Missies, platzak: Vector2) -> void:
	var boerderij := m._gebouw_bij(Vector2(246, 807), Gebouwen.Soort.BOERDERIJ)
	var weg := m._op_straat(boerderij.pos)
	m._nieuw("koeien", "Milkshake Express", "Boerin Bep", 160, "Mijn koeien geven alleen melk na een knuffel. En City Platzak wil milkshakes! Schudden doe je onderweg maar.", [
		{"tekst": "Rijd naar de boerderij van Bep", "doel": weg, "straal": 9.0, "klaar": "\"Boe!\" Dat betekent: kom hier."},
		{"tekst": "Geef vier koeien een aai", "doel": _vrije_plek(m, boerderij.pos.lerp(weg, -0.8)), "dier": Dieren.Soort.KOE, "aai": 4, "klaar": "Vier emmers vol. En jij zit vol koeienkwijl."},
		{"tekst": "Schud de melk: rijd 90 km/u (turbo = spatie of Shift)", "snelheid": 90.0, "klaar": "Klots, klots... het schuimt!"},
		{"tekst": "Breng de milkshakes naar City Platzak (niet botsen!)", "doel": platzak, "stop": true, "kapot": "De milkshakes plakken aan het plafond!", "voorzichtig": 3, "tijd": m._reistijd([weg, platzak], 8.0, 40.0), "klaar": "\"Met een rietje, graag!\""}]).vak = VAK


# ---------------------------------------------------------------- races

static func _lijn_een(m: Missies) -> void:
	var start := m._op_straat(Vector2(742, 821))
	var keer := m._op_straat(Vector2(522, 596))
	var bus := Auto.Soort.BUS
	m._nieuw("lijn1", "Sneller dan Lijn 1", "Buschauffeur Bertus", 150, "Ze zeggen dat mijn bus traag is. Traag?! Ik daag je uit: van halte Natte Sokken naar de Eindeloze Straat. En terug!", [
		{"tekst": "Rijd naar halte Natte Sokken", "doel": start, "stop": true, "klaar": "\"Deuren dicht... GAS!\""},
		{"tekst": "Wees eerder dan de bus in de Eindeloze Straat", "doel": keer, "straal": 9.0, "race": true, "wagen": _tegen(m, start, keer, bus, Buslijn.KLEUR, 1.15, -22.0), "klaar": "\"Telt niet! Er zat een oma in mijn dode hoek.\""},
		{"tekst": "Stap uit en stempel je kaartje bij de halte", "doel": _vrije_plek(m, m._spel.buslijn.haltes[6].pos), "straal": 5.0, "te_voet": true, "klaar": "Ka-tsjing! \"En nu terug. Zonder oma.\""},
		{"tekst": "Stap in en ga klaarstaan voor de terugweg", "doel": keer, "stop": true, "straal": 9.0, "klaar": "\"Drie, twee, tuut!\""},
		{"tekst": "Wees weer als eerste bij Natte Sokken", "doel": start, "straal": 9.0, "race": true, "wagen": _tegen(m, keer, start, bus, Buslijn.KLEUR, 1.3), "klaar": "\"Goed dan. Je krijgt een gratis ritje.\""}]).vak = VAK


static func _ijsco(m: Missies) -> void:
	var start := m._op_straat(Vector2(772, 768))
	var eind := m._op_straat(Vector2(471, 696))
	var fiets := Auto.Soort.FIETS
	m._nieuw("ijsco", "Trappen voor een IJsje", "IJscoman Ies", 130, "Mijn ijskar is het snelste ding op wielen. Win je op de fiets, dan krijg je een ijsje. Verlies je, dan smelt het.", [
		{"tekst": "Pak een fiets (bij een bushalte of winkel)", "soort": fiets, "klaar": "Tring tring! Hard trappen = spatie of Shift."},
		{"tekst": "Fiets naar Ies bij halte Platzakplein", "doel": start, "soort": fiets, "stop": true, "klaar": "\"Klaar? Af! Tingelingeling!\""},
		{"tekst": "Fiets sneller dan de ijskar", "doel": eind, "straal": 8.0, "soort": fiets, "race": true, "wagen": _tegen(m, start, eind, Auto.Soort.BESTEL, Color(1.0, 0.72, 0.82), 0.75, -22.0), "klaar": "\"Verslagen door een fiets... hier, je ijsje.\""},
		{"tekst": "Stap af en eet je ijsje op", "doel": _vrije_plek(m, m._spel.buslijn.haltes[5].pos), "straal": 6.0, "te_voet": true, "wacht": 5.0, "klaar": "Au, hersenbevriezing! Maar wel lekker."}]).vak = VAK


static func _baron(m: Missies) -> void:
	var start := m._op_straat(Vector2(850, 868))
	var eind := m._op_straat(Vector2(1340, 850))
	m._nieuw("baron", "De Baron van Gas", "Baron van Gas", 240, "Jij versloeg een bus? Schattig. Ik heb een sportwagen, een sjaal en een snor. Kom maar op, tot voorbij Niksveld!", [
		{"tekst": "Warm je motor op: rijd 100 km/u (turbo = spatie of Shift)", "snelheid": 100.0, "klaar": "Hij ronkt als een tevreden beer."},
		{"tekst": "Ga naast de Baron staan, aan de rand van de stad", "doel": start, "stop": true, "straal": 8.0, "klaar": "\"Eet mijn uitlaat, kruimeltje!\""},
		{"tekst": "Versla de Baron", "doel": eind, "straal": 9.0, "race": true, "wagen": _tegen(m, start, eind, Auto.Soort.SPORT, Color(0.55, 0.1, 0.6), 1.25), "klaar": "\"Mijn snor zat voor mijn ogen!\""},
		{"tekst": "Breng de beker naar de stad voor hij hem terug wil", "doel": start, "straal": 9.0, "stop": true, "tijd": m._reistijd([eind, start], 10.0, 20.0), "klaar": "De beker is van chocola. Was van chocola."}]).vak = VAK
	m.lijst[-1].na = "lijn1"


# ---------------------------------------------------------------- bezorgen en helpen

static func _krant(m: Missies) -> void:
	var fiets := Auto.Soort.FIETS
	var start := m._op_straat(Vector2(471, 696))
	var adressen: Array[Vector2] = []
	for p: Vector2 in [Vector2(400, 690), Vector2(440, 640), Vector2(440, 760), Vector2(510, 645), Vector2(505, 735), Vector2(400, 820)]:
		adressen.append(m._op_straat(p))
	var burgemeester := m._spel.voordeur(m._gebouw_bij(Vector2(460, 690), Gebouwen.Soort.HUIS))
	m._nieuw("krant", "Krant in de Plant", "Krantenbaas Karel", 140, "Vijf uur 's ochtends en mijn krantenjongen ligt te snurken. Pak een fiets en gooi overal een krant in de plantenbak!", [
		{"tekst": "Pak een fiets (bij een bushalte of winkel)", "soort": fiets, "uur": 5.0, "klaar": "De hele stad slaapt nog. Ssst!"},
		{"tekst": "Haal de kranten op bij halte Dropjeslaan", "doel": start, "soort": fiets, "stop": true, "klaar": "Voorpagina: \"Eend steekt over\"."},
		{"tekst": "Bezorg de kranten in Rijtjesdorp", "doelen": adressen, "straal": 7.0, "soort": fiets, "tijd": _rondje_tijd(m, start, adressen, 5.5, 12.0), "klaar": "Plof! Alles in de plant."},
		{"tekst": "Leg de laatste krant bij de burgemeester voor de deur", "doel": burgemeester, "straal": 3.5, "te_voet": true, "wacht": 3.0, "tijd": 0.0, "klaar": "\"Wie is daar? O, de eend staat erin!\""}]).vak = VAK


static func _taart(m: Missies, platzak: Vector2) -> void:
	var bus := Auto.Soort.BESTEL
	var feest := m._op_straat(Vector2(840, 900))
	var gym := m._op_straat(m._spel.winkels.winkels[Winkels.Soort.SPORTSCHOOL].pos)
	m._nieuw("taart", "Zeven Lagen Slagroom", "Bakker Bram Soes", 190, "Een bruidstaart van zeven lagen! Hij wiebelt al als je ernaar kijkt. Breng hem heel naar het feest in Villa Vervelingen.", [
		{"tekst": "Regel een bestelbus (ze staan langs de straat)", "soort": bus, "klaar": "Ruimte genoeg voor zeven lagen."},
		{"tekst": "Laad de taart in bij City Platzak", "doel": platzak, "soort": bus, "stop": true, "klaar": "Voorzichtig... voorzichtig... hij staat."},
		{"tekst": "Breng de taart naar het feest (niet botsen!)", "doel": feest, "soort": bus, "stop": true, "kapot": "Zeven lagen slagroom op de voorruit!", "voorzichtig": 2, "klaar": "\"Prachtig! Maar... waar is de bruidegom?\""},
		{"tekst": "Haal de bruidegom op bij Bas Biceps Gym", "doel": gym, "stop": true, "tijd": m._reistijd([feest, gym, feest], 8.0, 25.0), "klaar": "\"Nog één push-up! Oké, rijden!\""},
		{"tekst": "Breng hem naar de bruiloft voor de taart op is", "doel": feest, "stop": true, "klaar": "\"Ja, ik wil! Taart, bedoel ik.\""}]).vak = VAK


static func _kabouters(m: Missies) -> void:
	var huis := m._gebouw_bij(Vector2(790, 910), Gebouwen.Soort.HUIS)
	var deur := m._spel.voordeur(huis)
	var plekken: Array[Vector2] = []
	for i in 5:
		plekken.append(_vrije_plek(m, deur + Vector2.from_angle(i * TAU / 5.0 + 0.4) * (38.0 + 9.0 * (i % 3))))
	m._nieuw("kabouters", "Kabouter Kwijt", "Mevrouw Mos", 130, "Het mistte even en hup, al mijn tuinkabouters aan de wandel! Zoek je ze? Ze doen alsof ze van steen zijn.", [
		{"tekst": "Ga naar het huis van Mevrouw Mos", "doel": m._op_straat(huis.pos), "straal": 9.0, "weer": Klimaat.Weer.MIST, "klaar": "\"Ze kunnen niet ver zijn, met die beentjes!\""},
		{"tekst": "Zoek de tuinkabouters in de buurt", "doelen": plekken, "straal": 3.5, "te_voet": true, "klaar": "Vijf! Maar Kabouter Kees mist nog..."},
		{"tekst": "De kat zit op Kabouter Kees! Sluip erheen en aai hem", "doel": _vrije_plek(m, deur + Vector2(-20, 25)), "dier": Dieren.Soort.KAT, "aai": 1, "klaar": "Prrr... en daar is Kees. Vol kattenhaar."},
		{"tekst": "Breng alle kabouters terug naar Mevrouw Mos", "doel": deur, "straal": 3.5, "te_voet": true, "weer": Klimaat.Weer.ZON, "klaar": "\"En nu blijven staan, jullie!\""}]).vak = VAK


static func _koffer(m: Missies) -> void:
	var spoor := m._spel.spoor
	var flat := m._spel.voordeur(m._gebouw_bij(Vector2(700, 840), Gebouwen.Soort.FLAT))
	var station := m._op_straat(spoor.pos(spoor.stations[0].s))
	var op := spoor.perron(0, -1.0, 6.0)          # de kant waar de trein stopt, boven aan de trap
	var perron := spoor.perron(1, 1.0)
	var aan := Vector2(perron.x, perron.y)
	m._nieuw("koffer", "De Vergeten Koffer", "Professor Warhoofd", 170, "Ik sta op het station van Niksveld, maar mijn koffer staat nog thuis! Of was het andersom? Neem de trein, die mist nooit.", [
		{"tekst": "Haal de koffer op bij de flat van de professor", "doel": flat, "straal": 3.5, "te_voet": true, "klaar": "Hij tikt. Dat zal de wekker wel zijn."},
		{"tekst": "Breng de koffer naar station Hoogbouwhausen Oost", "doel": station, "straal": 14.0, "tijd": m._reistijd([flat, station], 8.0, 40.0), "klaar": "Trap op! De koffer weegt een ton."},
		{"tekst": "Zoek de trap en loop naar het perron", "doel": Vector2(op.x, op.y), "straal": 5.0, "te_voet": true, "boven": op.z - 1.5, "tijd": 0.0, "klaar": "Pfff... en nu wachten op de trein."},
		{"tekst": "Stap in de trein", "trein": true, "klaar": "Tsjoeketsjoek! Eerste halte: Niksveld."},
		{"tekst": "Stap uit op het perron van Niksveld Centraal", "doel": aan, "straal": 34.0, "te_voet": true, "boven": perron.z - 1.5, "klaar": "Waar is de professor? O, beneden!"},
		{"tekst": "Geef de koffer aan de professor, onder het spoor", "doel": _vrije_plek(m, spoor.pos(spoor.stations[1].s, 18.0)), "straal": 4.0, "te_voet": true, "klaar": "\"Mijn boterhammen! En mijn andere wekker!\""}]).vak = VAK


# ---------------------------------------------------------------- hulpjes

## Een plek bij p waar je kunt staan: niet op de weg, in een muur, een boom of het water.
static func _vrije_plek(m: Missies, p: Vector2) -> Vector2:
	var spel := m._spel
	for i in 300:
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.6
		var h := spel.terrein.bereken(q.x, q.y)
		if h > 0.5 and spel.wegen.afstand_tot_weg(q) > 1.5 and spel.gebouwen.vrij(q, 1.2) \
				and spel.gebouwen.botsing(q, 0.6, h) == Vector2.ZERO and spel.natuur.botsing(q, 0.6, h) == Vector2.ZERO:
			return q
	return p


## De tegenstander in een race. `voor` = zoveel meter voor jou op de rijstrook start hij; min = de andere kant op.
## (Zelf uitrekenen welke kant de kortste is kan met _afstand, maar dat maakt het opstarten langzaam.)
static func _tegen(m: Missies, start: Vector2, naar: Vector2, soort: int, kleur: Color, tempo: float, voor := 22.0) -> Dictionary:
	var pad := m._spel.verkeer.banen.dichtstbij(start, Vector2.ZERO)
	return {"soort": soort, "kleur": kleur, "bij": pad.op(clampf(pad.dichtstbij(start) + voor, 0.0, pad.lengte)), "naar": naar, "tempo": tempo}


## Eerlijke tijd voor een rondje langs plekken in willekeurige volgorde: steeds naar de dichtstbijzijnde.
static func _rondje_tijd(m: Missies, van: Vector2, plekken: Array[Vector2], snelheid: float, per_stop: float) -> float:
	var over := plekken.duplicate()
	var rij: Array[Vector2] = [van]
	while not over.is_empty():
		rij.append(Missies._dichtste(over, rij[-1]))
		over.erase(rij[-1])
	return m._reistijd(rij, snelheid, per_stop)
