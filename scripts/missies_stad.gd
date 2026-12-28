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
	m._nieuw("honden", "Het Bewijs Is Opgegeten", "Uitlaat-Harrie", 130, "Mijn vijf honden hebben iets opgegeten. Een portemonnee. En de pet van een agent. Misschien zat de agent er nog onder. Vind ze voordat de politie dat doet!", [
		{"tekst": "Rijd naar het eerste park", "doel": m._op_straat(park), "straal": 9.0, "praat": ["Harrie: \"Ze zijn heel lief. Tegen mij. Op dinsdag.\""], "klaar": "Je hoort gesmak. Heel tevreden gesmak."},
		{"tekst": "Doe onschuldig en aai drie verdachten", "doel": park, "dier": Dieren.Soort.HOND, "aai": 3, "klaar": "Eentje boert. Er komt een knoop uit. Van een uniform."},
		{"tekst": "Schud de politie af: ze zoeken een pet", "sterren": 2, "ontsnap": true, "praat": ["Politieradio: \"De verdachten zijn met zijn vijven en hebben samen twintig poten.\""], "klaar": "De agent leeft nog. Hij heeft alleen koude oren."},
		{"tekst": "Zoek de andere twee in het volgende park", "doel": m._op_straat(park2), "straal": 9.0, "klaar": "Daar! Ze begraven iets. Je wilt niet weten wat."},
		{"tekst": "Aai de twee gravers", "doel": park2, "dier": Dieren.Soort.HOND, "aai": 2, "klaar": "Het was een schoen. Er zat niemand meer in. Rennen!"},
		{"tekst": "Ren met de honden naar Harrie", "doel": harrie, "straal": 4.0, "te_voet": true, "tijd": 40.0, "klaar": "\"Mijn schatjes! En mijn schoen! Dus dáár is oom Wim gebleven.\""}]).vak = VAK


static func _schapen(m: Missies, platzak: Vector2) -> void:
	var boerderij := m._gebouw_bij(Vector2(926, 819), Gebouwen.Soort.BOERDERIJ)
	var weg := m._op_straat(boerderij.pos)
	var deur := m._spel.voordeur(boerderij)
	m._nieuw("schapen", "Laat Barend Slapen", "Een onbekend nummer", 150, "Boer Barend moet slapen. Vannacht nog. Jij weet wat ik bedoel. Haal het spul, ga naar binnen, en zorg dat er geen getuigen zijn. En trek sokken aan.", [
		{"tekst": "Haal 'het spul' op bij City Platzak", "doel": platzak, "stop": true, "uur": 22.5, "klaar": "Een thermosfles. Hij is warm. Er staat een doodshoofdje op. Nee wacht, een schaapje."},
		{"tekst": "Breng het spul naar de boerderij (niet knoeien!)", "doel": weg, "stop": true, "straal": 8.0, "kapot": "Het spul zit in de vloermat. De vloermat slaapt nu.", "voorzichtig": 3, "praat": ["Onbekend: \"Ben je alleen? Mooi. Zet de radio uit. Dit is een serieus moment.\""], "klaar": "Het is stil. Te stil. O nee, daar is een schaap."},
		{"tekst": "Vijf getuigen in wollen jassen! Aai ze tot ze zwijgen", "doel": _vrije_plek(m, boerderij.pos.lerp(weg, -0.8)), "dier": Dieren.Soort.SCHAAP, "aai": 5, "klaar": "Ze hebben niets gezien. Bèèètrouwbaar."},
		{"tekst": "Sluip naar de deur en maak het af", "doel": deur, "straal": 3.5, "te_voet": true, "geen_sterren": true, "wacht": 7.0, "praat": ["Je schenkt warme melk in. Je zingt zachtjes: \"Slaap, Barendje, slaap...\""], "klaar": "\"Zzzzz...\" Het is gebeurd. Hij slaapt. Een uur of acht, staat op de fles."}]).vak = VAK


static func _koeien(m: Missies, platzak: Vector2) -> void:
	var boerderij := m._gebouw_bij(Vector2(246, 807), Gebouwen.Soort.BOERDERIJ)
	var weg := m._op_straat(boerderij.pos)
	m._nieuw("koeien", "Melk Zonder Vragen", "Boerin Bep", 180, "Ik heb goed spul. Wit spul. Zo van de koe. De burgemeester zegt dat het in een pak moet. Ik zeg: de burgemeester hoeft niet alles te weten.", [
		{"tekst": "Rijd naar de boerderij van Bep", "doel": weg, "straal": 9.0, "klaar": "\"Ben je gevolgd? Die koe daar vertrouw ik niet.\""},
		{"tekst": "Geef vier koeien een aai, anders werken ze niet mee", "doel": _vrije_plek(m, boerderij.pos.lerp(weg, -0.8)), "dier": Dieren.Soort.KOE, "aai": 4, "klaar": "Vier emmers vol. Ze willen een advocaat."},
		{"tekst": "Schud het spul: rijd 90 km/u (turbo = spatie of Shift)", "snelheid": 90.0, "klaar": "Klots, klots... Een agent vraagt zich af waarom je auto loeit!"},
		{"tekst": "Schud nu ook de politie", "sterren": 2, "ontsnap": true, "praat": ["Politieradio: \"Volg het witte spoor. Eh... Bob, stop met likken.\"", "Bep: \"Als ze je pakken: het is VERF!\""], "klaar": "Weg zijn ze. De melk is nu slagroom."},
		{"tekst": "Lever het spul af bij City Platzak (niet botsen!)", "doel": platzak, "stop": true, "kapot": "De milkshakes plakken aan het plafond!", "voorzichtig": 3, "klaar": "\"Aardbei?\" \"Aardbei.\" Niemand heeft iets gezien."}]).vak = VAK


# ---------------------------------------------------------------- races

static func _lijn_een(m: Missies) -> void:
	var start := m._op_straat(Vector2(742, 821))
	var keer := m._op_straat(Vector2(522, 596))
	var bus := Auto.Soort.BUS
	m._nieuw("lijn1", "Sneller dan Lijn 1", "Buschauffeur Bertus", 150, "Ze zeggen dat mijn bus traag is. Ik ben in dertig jaar één keer op tijd geweest. Toen stond er niemand. Race tegen mij: van halte Natte Sokken naar de Eindeloze Straat. En terug! De passagiers weten van niks.", [
		{"tekst": "Rijd naar halte Natte Sokken", "doel": start, "stop": true, "klaar": "\"Deuren dicht! Mevrouw, uw hond zit er nog tussen. GAS!\""},
		{"tekst": "Wees eerder dan de bus in de Eindeloze Straat", "doel": keer, "straal": 9.0, "race": true, "wagen": _tegen(m, start, keer, bus, Buslijn.KLEUR, 1.0, -22.0), "klaar": "\"Telt niet! Er zat een oma in mijn dode hoek.\""},
		{"tekst": "Stap uit en stempel je kaartje bij de halte", "doel": _vrije_plek(m, m._spel.buslijn.haltes[6].pos), "straal": 5.0, "te_voet": true, "klaar": "Ka-tsjing! \"En nu terug. Zonder oma.\""},
		{"tekst": "Stap in en ga klaarstaan voor de terugweg", "doel": keer, "stop": true, "straal": 9.0, "klaar": "\"Drie, twee, tuut!\""},
		{"tekst": "Wees weer als eerste bij Natte Sokken", "doel": start, "straal": 9.0, "race": true, "wagen": _tegen(m, keer, start, bus, Buslijn.KLEUR, 1.1), "klaar": "\"Goed dan. Je krijgt een gratis ritje. Zij ook, ze willen er niet meer uit. Ze KUNNEN het niet meer.\""}]).vak = VAK


static func _ijsco(m: Missies) -> void:
	var start := m._op_straat(Vector2(772, 768))
	var eind := m._op_straat(Vector2(471, 696))
	var fiets := Auto.Soort.FIETS
	m._nieuw("ijsco", "Trappen voor een IJsje", "IJscoman Ies", 130, "Dit is MIJN wijk. Hier verkoopt niemand ijs behalve ik. De vorige ijscoman is met pensioen. Plotseling. Naar Brrrland. Versla je me op de fiets, dan mag je blijven.", [
		{"tekst": "Pak een fiets (bij een bushalte of winkel)", "soort": fiets, "klaar": "Tring tring! Hard trappen = spatie of Shift."},
		{"tekst": "Fiets naar Ies bij halte Platzakplein", "doel": start, "soort": fiets, "stop": true, "klaar": "Ies draait zijn muziekje aan. Het is een heel langzaam, dreigend muziekje. \"AF!\""},
		{"tekst": "Fiets sneller dan de ijskar", "doel": eind, "straal": 8.0, "soort": fiets, "race": true, "wagen": _tegen(m, start, eind, Auto.Soort.BESTEL, Color(1.0, 0.72, 0.82), 0.75, -22.0), "klaar": "\"Verslagen door een fiets... Mijn hoorntje is gebroken. Net als mijn hart. Hier, je ijsje.\""},
		{"tekst": "Stap af en eet je ijsje op", "doel": _vrije_plek(m, m._spel.buslijn.haltes[5].pos), "straal": 6.0, "te_voet": true, "wacht": 5.0, "klaar": "Au, hersenbevriezing! Dit was zijn plan. DIT WAS ZIJN PLAN."}]).vak = VAK


static func _baron(m: Missies) -> void:
	var start := m._op_straat(Vector2(850, 868))
	var eind := m._op_straat(Vector2(1340, 850))
	m._nieuw("baron", "De Baron van Gas", "Baron van Gas", 240, "Jij versloeg een bus? Schattig. Ik heb een sportwagen, een sjaal en een snor. Twee van die drie zijn gestolen. Kom maar op, tot voorbij Niksveld!", [
		{"tekst": "Warm je motor op: rijd 100 km/u (turbo = spatie of Shift)", "snelheid": 100.0, "klaar": "Hij ronkt als een beer die net een kampeerder heeft... ontmoet."},
		{"tekst": "Ga naast de Baron staan, aan de rand van de stad", "doel": start, "stop": true, "straal": 8.0, "klaar": "\"Eet mijn uitlaat, kruimeltje!\""},
		{"tekst": "Versla de Baron", "doel": eind, "straal": 9.0, "race": true, "wagen": _tegen(m, start, eind, Auto.Soort.SPORT, Color(0.55, 0.1, 0.6), 1.0), "klaar": "\"Mijn snor zat voor mijn ogen! Ik geef die beker NIET af!\" Hij rijdt weg met jouw prijs!"},
		{"tekst": "Ram de Baron tot hij je beker teruggeeft", "wagen": {"soort": Auto.Soort.SPORT, "kleur": Color(0.55, 0.1, 0.6), "bij": MissiesBoef._verderop(m, eind, 35.0), "tempo": 1.4}, "ram": 4, "praat": ["Baron: \"Niet de lak! NIET DE LAK!\"", "Butler, vanuit de kofferbak: \"Ik neem ontslag, meneer.\""], "klaar": "Krak! De kofferbak springt open. De butler zwaait vriendelijk."},
		{"tekst": "De Baron rent weg met de beker! Pak hem te voet", "boef": Vector2.INF, "klaar": "De beker is van chocola. Hij heeft er al een oor van opgegeten. Net als van de butler, zegt de butler."}]).vak = VAK
	m.lijst[-1].na = "lijn1"


# ---------------------------------------------------------------- bezorgen en helpen

static func _krant(m: Missies) -> void:
	var fiets := Auto.Soort.FIETS
	var start := m._op_straat(Vector2(471, 696))
	var adressen: Array[Vector2] = []
	for p: Vector2 in [Vector2(400, 690), Vector2(440, 640), Vector2(440, 760), Vector2(510, 645), Vector2(505, 735), Vector2(400, 820)]:
		adressen.append(m._op_straat(p))
	var burgemeester := m._spel.voordeur(m._gebouw_bij(Vector2(460, 690), Gebouwen.Soort.HUIS))
	m._nieuw("krant", "De Doofpot", "Burgemeester Bombast", 160, "Er staat een foto van mij in de krant. In bad. Met een eendje. En een kroon. Steel ALLE kranten voordat iemand wakker wordt! Op de fiets, dan horen ze je niet.", [
		{"tekst": "Pak een fiets (bij een bushalte of winkel)", "soort": fiets, "uur": 5.0, "klaar": "De perfecte misdaad. Je bel rinkelt een beetje."},
		{"tekst": "Zoek uit waar de kranten liggen, bij halte Dropjeslaan", "doel": start, "soort": fiets, "stop": true, "klaar": "Je ziet de voorpagina. Dat zie je nu voor altijd."},
		{"tekst": "Steel de kranten in Rijtjesdorp", "doelen": adressen, "straal": 7.0, "soort": fiets, "tijd": _rondje_tijd(m, start, adressen, 5.5, 12.0), "praat": ["Bombast: \"Niet kijken! NIET KIJKEN!\"", "Bombast: \"Het eendje heet Willem. Willem heeft hier niet om gevraagd.\""], "klaar": "Alle zes! Niemand zal het ooit weten."},
		{"tekst": "Breng de kranten naar de burgemeester", "doel": burgemeester, "straal": 3.5, "te_voet": true, "wacht": 3.0, "tijd": 0.0, "klaar": "\"Waarom lach je? WAAROM LACH JE?\" (Hij staat ook op internet.)"}]).vak = VAK


static func _taart(m: Missies, platzak: Vector2) -> void:
	var bus := Auto.Soort.BESTEL
	var feest := m._op_straat(Vector2(840, 900))
	m._nieuw("taart", "De Getuige in de Taart", "Bakker Bram Soes", 220, "In deze taart zit een getuige. Hij zag wie op het feest de laatste bitterbal pakte. Breng hem er heel naartoe. En niet snoepen! Vooral niet van de linkerkant. Daar zit zijn knie.", [
		{"tekst": "Regel een bestelbus (ze staan langs de straat)", "soort": bus, "klaar": "Ruimte genoeg voor zeven lagen en een man."},
		{"tekst": "Laad de taart in bij City Platzak", "doel": platzak, "soort": bus, "stop": true, "klaar": "De taart niest. \"Gezondheid\", zeg je tegen de taart."},
		{"tekst": "Breng de taart naar het feest (niet botsen!)", "doel": feest, "soort": bus, "stop": true, "kapot": "Slagroom op de voorruit. En een verbaasde man op de motorkap.", "voorzichtig": 2, "praat": ["Taart: \"Kan het raampje open? Het is hier erg... romig.\"", "Taart: \"Als ik dit niet overleef: de aardbeien zijn voor mijn zus.\""], "klaar": "\"HIJ WAS HET!\" roept de taart. Een man in smoking rent naar zijn auto!"},
		{"tekst": "Ram de auto van de bitterbaldief", "wagen": {"soort": Auto.Soort.SPORT, "kleur": Color(0.08, 0.08, 0.1), "bij": MissiesBoef._verderop(m, feest, 35.0), "tempo": 1.4}, "ram": 3, "praat": ["Dief: \"Hij lag daar gewoon! Helemaal ALLEEN!\""], "klaar": "KRAK! Er rollen mosterdpotjes over de weg."},
		{"tekst": "Hij rent weg! Pak hem te voet", "boef": Vector2.INF, "klaar": "\"Goed dan! Ik had TREK, oké?\" Tien jaar cel. Zonder snacks."}]).vak = VAK


static func _kabouters(m: Missies) -> void:
	var huis := m._gebouw_bij(Vector2(790, 910), Gebouwen.Soort.HUIS)
	var deur := m._spel.voordeur(huis)
	var straat := m._op_straat(huis.pos)
	m._nieuw("kabouters", "De Kabouters Weten Te Veel", "Mevrouw Mos", 200, "Mijn tuinkabouters zijn ONTVOERD! Er lag een puntmuts in de brievenbus. Eén puntmuts. Ze menen het. En nee, je mag niet vragen wat er ín de kabouters zit.", [
		{"tekst": "Ga naar het huis van Mevrouw Mos", "doel": straat, "straal": 9.0, "stop": true, "weer": Klimaat.Weer.MIST, "klaar": "\"Daar! Dat groene busje! Kees ligt tegen de achterruit!\""},
		{"tekst": "Ram het busje van de ontvoerders", "wagen": {"soort": Auto.Soort.BESTEL, "kleur": Color(0.2, 0.5, 0.25), "bij": MissiesBoef._verderop(m, straat, 40.0), "tempo": 1.35}, "ram": 4, "praat": ["Ontvoerder: \"Blijf achter! Of de kleine met de hengel gaat eraan!\"", "Ontvoerder: \"Ze zeggen niks. Ze kijken alleen maar. DAT IS HET ERGSTE.\""], "klaar": "De deuren vliegen open. Een regen van puntmutsen!"},
		{"tekst": "De ontvoerder rent weg met Kabouter Kees! Pak hem", "boef": Vector2.INF, "klaar": "\"Neem hem maar mee! Hij KNIPOOGDE naar me!\""},
		{"tekst": "Schud de politie af: ze zagen je praten met een kabouter", "sterren": 2, "ontsnap": true, "weer": Klimaat.Weer.ZON, "praat": ["Politieradio: \"Verdachte heeft zeven kleine mannetjes bij zich. Ze verzetten zich niet.\""], "klaar": "Kees heeft de hele tijd niet met zijn ogen geknipperd. Wat een prof."},
		{"tekst": "Breng de kabouters naar de deur van Mevrouw Mos", "doel": deur, "straal": 3.5, "te_voet": true, "klaar": "\"Kees is zijn neus kwijt. Maar hij heeft NIKS verraden. Brave jongen.\""}]).vak = VAK


static func _koffer(m: Missies) -> void:
	var spoor := m._spel.spoor
	var flat := m._spel.voordeur(m._gebouw_bij(Vector2(700, 840), Gebouwen.Soort.FLAT))
	var station := m._op_straat(spoor.pos(spoor.stations[0].s))
	var op := spoor.perron(0, -1.0, 6.0)          # de kant waar de trein stopt, boven aan de trap
	var perron := spoor.perron(1, 1.0)
	var aan := Vector2(perron.x, perron.y)
	m._nieuw("koffer", "Het Koffertje Dat Tikt", "Professor Warhoofd", 190, "Breng mijn koffertje naar Niksveld, met de trein. Niet openmaken. Niet schudden. En vooral niet vragen waarom het tikt.", [
		{"tekst": "Haal de koffer op bij de flat van de professor", "doel": flat, "straal": 3.5, "te_voet": true, "klaar": "Tik. Tik. Tik. Er zit een briefje op: SUCCES! Met een doodskopje."},
		{"tekst": "Breng de koffer naar station Hoogbouwhausen Oost", "doel": station, "straal": 14.0, "tijd": m._reistijd([flat, station], 8.0, 40.0), "kapot": "TRIIIING! Iedereen duikt onder een bankje. Vals alarm. Maar wel stuk.", "voorzichtig": 4, "praat": ["Professor: \"Hoor je het nog tikken? Mooi. Als het stopt met tikken, moet je me bellen. Snel.\""], "klaar": "Trap op! Is het nou sneller gaan tikken?"},
		{"tekst": "Zoek de trap en loop naar het perron", "doel": Vector2(op.x, op.y), "straal": 5.0, "te_voet": true, "boven": op.z - 1.5, "tijd": 0.0, "klaar": "Pfff... en nu wachten op de trein."},
		{"tekst": "Stap in de trein", "trein": true, "klaar": "Conducteur: \"Wat tikt daar?\" Jij: \"Mijn hart, meneer.\""},
		{"tekst": "Stap uit op het perron van Niksveld Centraal", "doel": aan, "straal": 34.0, "te_voet": true, "boven": perron.z - 1.5, "praat": ["De mevrouw naast je schuift een stukje op. En nog een stukje. Ze staat nu in de andere wagon."], "klaar": "De hele wagon klapt als je uitstapt."},
		{"tekst": "Geef de koffer aan de professor, onder het spoor", "doel": _vrije_plek(m, spoor.pos(spoor.stations[1].s, 18.0)), "straal": 4.0, "te_voet": true, "klaar": "TRIIING! \"Mijn eierwekker! Vijf minuten te laat. Nu zijn ze HARD. Dit vergeef ik je nooit.\""}]).vak = VAK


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
