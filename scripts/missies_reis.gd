class_name MissiesReis
extends RefCounted
## Missies: lucht, water, eilanden en verre landen. Hoe een stap werkt, staat bovenaan missies.gd.

const VAK := "Verre reizen"
const PLATFORM := Vector2(2245, 1000)      ## hier kom je op het vliegveld het platform op
const BRRR := VerreLanden.Land.BRRRLAND
const ZAND := VerreLanden.Land.ZANDBAK


static func schrijf(m: Missies) -> void:
	_lucht(m)
	_water(m)
	_palmpje(m)
	_brrrland(m)
	_zandbak(m)


## Geeft de laatst geschreven missie de goede groep.
static func _zet(missie: Missies.Missie, land := VerreLanden.Land.THUIS, wie := "") -> void:
	missie.vak = VAK
	missie.land = land
	missie.wie = wie


## De vrije plek het dichtst bij p: droog, vlak en niet in een muur, een boom of op de weg.
static func _plek(m: Missies, p: Vector2, ruim := 1.5) -> Vector2:
	var spel := m._spel
	for i in 12 * 14:                          # steeds grotere kringen
		var q := p + Vector2.from_angle(i * TAU / 12.0) * (i / 12) * 1.5
		var h := spel.terrein.bereken(q.x, q.y)
		if h > 0.7 and spel.wegen.afstand_tot_weg(q) > ruim and spel.gebouwen.vrij(q, ruim) and spel.natuur.botsing(q, ruim, h) == Vector2.ZERO:
			return q
	return p


## Hetzelfde, maar dan gemeten vanaf het midden van een ver land (Zandbak is gespiegeld).
static func _ver(m: Missies, land: int, lokaal: Vector2, ruim := 1.5) -> Vector2:
	return _plek(m, VerreLanden.plek(land, lokaal), ruim)


# ---------------------------------------------------------------- in de lucht

static func _lucht(m: Missies) -> void:
	var vliegtuig := Auto.Soort.VLIEGTUIG
	var baan := Vliegveld.BAAN.get_center()
	var ringen: Array[Dictionary] = [
		{"tekst": "Ga naar het vliegveld", "doel": PLATFORM, "straal": 28.0, "klaar": "\"Kies maar een kleur. Rood vliegt het roodst.\""},
		{"tekst": "Stap in een vliegtuig", "soort": vliegtuig, "klaar": "Eerst vaart maken op de baan!"}]
	# [plek, hoogte]: boven zee en het lege Niksveld, dus zonder flats in de weg.
	var lucht := [[Vector2(2175, 1500), 40.0], [Vector2(1950, 1660), 60.0], [Vector2(1600, 1570), 85.0], [Vector2(1300, 1700), 50.0],
			[Vector2(1120, 1420), 80.0], [Vector2(1390, 1170), 100.0], [Vector2(2050, 1430), 55.0]]
	var klaar := ["Ring 1! De klok loopt!", "Zoef!", "Recht door het midden. Bijna.", "Een meeuw geeft je een 8.", "Zoef, zoef!", "Nog eentje!", "Alle ringen! Nu nog heel landen."]
	for i in lucht.size():
		ringen.append({"tekst": "Vlieg door ring %d van %d, minstens %d m hoog" % [i + 1, lucht.size(), lucht[i][1]], "doel": lucht[i][0],
				"straal": 32.0, "boven": lucht[i][1], "vliegend": true, "soort": vliegtuig, "klaar": klaar[i]})
	ringen[2].tekst = "Stijg op naar het zuiden en vlieg door ring 1, minstens 40 m hoog"
	ringen[3]["tijd"] = 130.0
	ringen.append({"tekst": "Land op de startbaan en sta stil", "doel": baan, "straal": 110.0, "soort": vliegtuig, "stop": true, "tijd": 0.0, "klaar": "\"Alle wielen zitten er nog aan!\""})
	_zet(m._nieuw("ringen", "Door de Ringen", "Vlieglerares Vlerk", 200, "Ik heb zeven ringen in de lucht gehangen. Vraag niet hoe. Vlieg jij erdoorheen, dan krijg je je vliegbrevet!", ringen))

	var heli := Auto.Soort.HELI
	var boerderij := m._gebouw_bij(Vector2(1190, 1010), Gebouwen.Soort.BOERDERIJ).pos
	var dak: Gebouwen.Gebouw                   # niet de toren van de kat
	for g in m._spel.gebouwen.gebouwen:
		if g.soort == Gebouwen.Soort.HOOGBOUW and g.lagen.size() == 1 and g.lagen[0].top > 48.0 and (dak == null or g.lagen[0].maat.x > dak.lagen[0].maat.x):
			dak = g
	_zet(m._nieuw("luchtpost", "Luchtpost", "Postbode Pieter Porto", 260, "Mijn fiets heeft een lekke band en de post moet weg. Kan Pien hem uit een heli gooien? Alleen het laatste pakje is breekbaar.", [
		{"tekst": "Haal de postzakken op bij het vliegveld", "doel": PLATFORM, "straal": 28.0, "klaar": "Vier zakken. Vooral rekeningen."},
		{"tekst": "Stap in een heli", "soort": heli, "klaar": "Spatie = omhoog. De post is onderweg!"},
		{"tekst": "Vlieg over de adressen en gooi de post eruit", "doelen": [boerderij, Vector2(1165, 620), Vector2(400, 360)], "straal": 30.0, "vliegend": true, "soort": heli, "klaar": "Alles bezorgd. Min of meer in de bus."},
		{"tekst": "Land op Mount Puf met wollen sokken voor de kluizenaar", "doel": m._top(), "straal": 14.0, "soort": heli, "stop": true, "klaar": "\"Eindelijk! Eén sok had ik al.\""},
		{"tekst": "Er komt mist! Land op het dak van de toren met het breekbare pakje", "doel": dak.pos, "straal": dak.lagen[0].maat.x * 0.5, "boven": dak.lagen[0].top - 1.0, "soort": heli, "stop": true, "weer": Klimaat.Weer.MIST, "klaar": "\"Mijn vaas! O, het was al een puzzel.\""}]),
		VerreLanden.Land.THUIS, "pien")


# ---------------------------------------------------------------- op het water

static func _water(m: Missies) -> void:
	var boot := Auto.Soort.BOOT
	var steiger: Haven.Steiger = m._spel.gebouwen.steigers[1]
	var race: Array[Dictionary] = [
		{"tekst": "Ga naar de steiger bij Verstopwoud", "doel": steiger.begin, "straal": 14.0, "klaar": "\"Zwemvest aan? Buik in? Hup!\""},
		{"tekst": "Pak een speedboot", "soort": boot, "klaar": "Hij ruikt naar garnalen."},
		{"tekst": "Vaar naar de startboei en lig stil", "doel": Vector2(905, 1475), "straal": 13.0, "soort": boot, "stop": true, "klaar": "3, 2, 1... PLONS!"}]
	var boeien: Array[Vector2] = [Vector2(1000, 1560), Vector2(880, 1640), Vector2(1020, 1720)]
	for i in boeien.size():
		race.append({"tekst": "Slalom langs boei %d van %d" % [i + 1, boeien.size()], "doel": boeien[i], "straal": 12.0, "soort": boot, "klaar": ["Spetter!", "Spat!", "Nu het rechte stuk!"][i]})
	race[3]["tijd"] = 120.0
	race.append({"tekst": "Turbo! Haal 110 km/u op het water", "snelheid": 110.0, "soort": boot, "klaar": "De vissen zwaaien je na!"})
	race.append({"tekst": "Vis de drie weggewaaide vlaggetjes op", "doelen": [Vector2(1180, 1620), Vector2(1110, 1500), Vector2(1240, 1510)], "straal": 12.0, "soort": boot, "klaar": "Alle vlaggetjes. En een laars."})
	race.append({"tekst": "Naar de finish bij de steiger", "doel": Vector2(905, 1450), "straal": 15.0, "soort": boot, "klaar": "\"Een record! En een nat pak.\""})
	_zet(m._nieuw("boeien", "Boeiende Boeien", "Bootsvrouw Bubbels", 170, "Mijn boeienrace is hartstikke boeiend, maar niemand doet mee. Durf jij wel? De boot ligt bij Verstopwoud.", race))

	var haven: Haven.Steiger = m._spel.gebouwen.steigers[0]
	var geheim := Eilanden.GEHEIM
	_zet(m._nieuw("schatkaart", "De Kaart van Opa Kabeljauw", "Kapitein Kees Kabeljauw", 300, "Op de oude zeekaart van mijn opa staat een kruis, midden in het niets. \"Volg de flessen\", zei hij altijd. Varen we erheen?", [
		{"tekst": "Ga naar de steiger in de haven van Containerdam", "doel": haven.begin - Vector2(0, 4), "straal": 12.0, "klaar": "De kaart ruikt naar haring. Dat is een goed teken."},
		{"tekst": "Pak een speedboot", "soort": boot, "klaar": "Trossen los!"},
		{"tekst": "Vis de fles op die daar drijft", "doel": Vector2(2040, 1560), "straal": 12.0, "soort": boot, "klaar": "Een briefje: \"Warm. Zoek er nog drie. Groetjes, opa\""},
		{"tekst": "Zoek de andere flessen", "doelen": [Vector2(2210, 1720), Vector2(2070, 1880), Vector2(2260, 1980)], "straal": 12.0, "soort": boot, "klaar": "\"Heet! Nu recht de mist in.\""},
		{"tekst": "Vaar de mist in", "doel": Vector2(2350, 2212), "straal": 16.0, "soort": boot, "weer": Klimaat.Weer.MIST, "klaar": "LAND! Dat staat op geen enkele kaart!"},
		{"tekst": "Leg aan bij het strand en zoek het kruis", "doel": _plek(m, geheim + Vector2(24, 26)), "straal": 4.0, "te_voet": true, "klaar": "Een kruis van schelpen. Graven!"},
		{"tekst": "Blijf staan en graaf", "doel": _plek(m, geheim + Vector2(24, 26)), "straal": 4.0, "te_voet": true, "wacht": 8.0, "weer": Klimaat.Weer.ZON, "klaar": "Klonk! Opa's kunstgebit. Van goud!"},
		{"tekst": "Breng het gebit naar de haven", "doel": Vector2(1815, 1445), "straal": 16.0, "soort": boot, "stop": true, "klaar": "\"Hij past! Iek hep teranen in mun ogen.\""}]),
		VerreLanden.Land.THUIS, "kees")


# ---------------------------------------------------------------- Palmpje

static func _palmpje(m: Missies) -> void:
	var midden := Eilanden.PALMPJE
	var steiger: Haven.Steiger = m._spel.gebouwen.steigers[2]
	var noten: Array = []
	for q: Vector2 in [Vector2(20, -160), Vector2(-50, -130), Vector2(-75, -70), Vector2(-15, -45), Vector2(55, -80)]:
		noten.append(_plek(m, midden + q))
	var strand := _plek(m, midden + Vector2(95, -140))
	_zet(m._nieuw("kokos", "Kokosnotenalarm", "Badmeester Bert", 180, "Help! Het regent kokosnoten op Palmpje en mijn slippers zijn weg. Kom snel met een boot of een heli. Neem een pet mee.", [
		{"tekst": "Ga met een boot of heli naar de steiger van Palmpje", "doel": steiger.begin, "straal": 32.0, "klaar": "BONK. \"Au! Daar was er weer een.\""},
		{"tekst": "Raap de kokosnoten op", "doelen": noten, "straal": 4.0, "te_voet": true, "klaar": "Vijf noten. Eén heeft een gezicht getekend gekregen."},
		{"tekst": "Aai de strandhonden, dan geven ze de slippers terug", "doel": _plek(m, midden + Vector2(20, -100)), "dier": Dieren.Soort.HOND, "aai": 3, "klaar": "Drie slippers terug. Drie?"},
		{"tekst": "De ijscoboot vertrekt! Ren naar de steiger", "doel": _plek(m, steiger.begin + Vector2(-1, 5)), "straal": 5.0, "te_voet": true, "tijd": 60.0, "klaar": "Gehaald! Twee bolletjes kokos."},
		{"tekst": "Kijk op het strand naar de zonsondergang", "doel": strand, "straal": 5.0, "te_voet": true, "wacht": 8.0, "uur": 17.6, "weer": Klimaat.Weer.ZON, "tijd": 0.0, "klaar": "\"Mooi hè? BONK. Au.\""}]))


# ---------------------------------------------------------------- Brrrland

static func _brrrland(m: Missies) -> void:
	var scooter := Auto.Soort.SNEEUWSCOOTER
	var pinguin := Dieren.Soort.PINGUIN
	var pop := _ver(m, BRRR, VerreLanden.DORP + Vector2(-9, 0), 1.0)
	_zet(m._nieuw("pinguins", "Pinguïns Tellen", "Professor IJspegel", 180, "Ik tel elk jaar alle pinguïns van Brrrland, maar ze staan nooit stil. Aai ze, dan weet je welke je gehad hebt!", [
		{"tekst": "Regel een sneeuwscooter (die staan bij het vliegveld)", "soort": scooter, "klaar": "Vroem! Wat een frisse wind."},
		{"tekst": "Aai de pinguïns in de heuvels", "doel": _ver(m, BRRR, Vector2(-110, 235), 3.0), "dier": pinguin, "aai": 4, "klaar": "Een, twee, drie, vier. Volgende groep!"},
		{"tekst": "Aai de pinguïns aan de oostkant", "doel": _ver(m, BRRR, Vector2(245, 120), 3.0), "dier": pinguin, "aai": 5, "klaar": "Negen! Er moet er nog eentje zijn..."},
		{"tekst": "Er staat er een te dansen op het Glibbermeer. Aai hem", "doel": VerreLanden.plek(BRRR, VerreLanden.MEER + Vector2(-8, 6)), "dier": pinguin, "aai": 1, "klaar": "Tien! Hij heet Joop."},
		{"tekst": "Meld het aantal bij de reuzensneeuwpop in Iglodorp", "doel": pop, "straal": 4.0, "te_voet": true, "klaar": "\"Tien! Net als vorig jaar. En als elk jaar.\""}]), BRRR)

	var meer := VerreLanden.plek(BRRR, VerreLanden.MEER)
	var glijden: Array[Dictionary] = [
		{"tekst": "Regel een sneeuwscooter", "soort": scooter, "klaar": "\"Remmen? Die heb je daar niks aan!\""},
		{"tekst": "Rijd naar de start op het Glibbermeer en sta stil", "doel": meer + Vector2(-48, 0), "straal": 7.0, "soort": scooter, "stop": true, "klaar": "3, 2, 1... GLIJ!"}]
	var palen: Array[Vector2] = [Vector2(-18, -36), Vector2(-6, 36), Vector2(18, -36), Vector2(30, 34), Vector2(48, -4)]
	for i in palen.size():
		glijden.append({"tekst": "Glij langs paal %d van %d" % [i + 1, palen.size()], "doel": meer + palen[i], "straal": 7.0, "soort": scooter})
	glijden[2]["tijd"] = 80.0
	glijden[-1]["klaar"] = "\"Wat een gladjakker!\""
	glijden.append({"tekst": "Haal 80 km/u op het ijs", "doel": meer, "straal": 56.0, "snelheid": 80.0, "soort": scooter, "tijd": 0.0, "klaar": "WIEEEEE!"})
	glijden.append({"tekst": "En nu precies stilstaan op de middenstip", "doel": meer, "straal": 5.0, "soort": scooter, "stop": true, "klaar": "\"Een tien! En een elf voor het piepen.\""})
	_zet(m._nieuw("glibber", "Gladjakkers", "Glijdende Gerda", 160, "Op het Glibbermeer win ik altijd, want er doet nooit iemand mee. Kom maar op met je sneeuwscooter!", glijden), BRRR)

	var keuken := m._op_straat(VerreLanden.plek(BRRR, VerreLanden.DORP + Vector2(0, -40)))
	var top := _ver(m, BRRR, VerreLanden.BERG, 2.0)
	var tent := _plek(m, top + Vector2(-9, 8))
	_zet(m._nieuw("snert", "Snert voor de Snotterhorn", "Kok Klappertand", 240, "Boven op de Snotterhorn zitten drie bergbeklimmers met koude neuzen. Breng jij mijn snert, voordat het een ijsje is?", [
		{"tekst": "Haal de pan snert op in Iglodorp", "doel": keuken, "straal": 9.0, "klaar": "De lepel staat er rechtop in. Goed zo."},
		{"tekst": "Regel een sneeuwscooter (er staat er een in het dorp)", "soort": scooter, "klaar": "De pan zit achterop, met een gordel om."},
		{"tekst": "Rijd door de sneeuwstorm naar de top", "doel": top, "straal": 11.0, "soort": scooter, "tijd": 120.0, "uur": 20.5, "weer": Klimaat.Weer.SNEEUW, "klaar": "Je hoort drie buiken knorren."},
		{"tekst": "Loop naar de klimmers en schep de snert op", "doel": tent, "straal": 4.0, "te_voet": true, "wacht": 6.0, "tijd": 0.0, "klaar": "\"Mmmm! Mijn neus doet het weer!\""},
		{"tekst": "Stap op de sneeuwscooter en suis de berg af: haal 100 km/u", "snelheid": 100.0, "soort": scooter, "klaar": "Je wenkbrauwen zitten nu achterop."},
		{"tekst": "Breng de lege pan terug naar Iglodorp", "doel": keuken, "straal": 9.0, "soort": scooter, "stop": true, "klaar": "\"Leeg! Zelfs de worst is op!\""}]), BRRR)


# ---------------------------------------------------------------- Zandbak

static func _zandbak(m: Missies) -> void:
	var buggy := Auto.Soort.BUGGY
	var berg := VerreLanden.BERG
	var piramides: Array = []                  # voor elke piramide, aan de kant van het dorp
	for q: Vector2 in [Vector2(-17, -14), Vector2(-59, 28), Vector2(12, 50)]:
		piramides.append(_ver(m, ZAND, berg + q, 3.0))
	var sfinks := _ver(m, ZAND, berg + Vector2(-70, -24))
	var put := _ver(m, ZAND, VerreLanden.DORP + Vector2(3.5, 0), 0.8)
	_zet(m._nieuw("vloek", "De Vloek van Toetanjaap", "Archeoloog Schepje", 260, "Farao Toetanjaap heeft een schat verstopt bij De Puntige Drie. Er rust een vloek op, maar dat zal wel meevallen. Toch?", [
		{"tekst": "Regel een woestijnbuggy (die staan bij het vliegveld)", "soort": buggy, "klaar": "Er zit nu al zand in je sokken."},
		{"tekst": "Vraag de kamelen bij de oase de weg (aaien)", "doel": _ver(m, ZAND, VerreLanden.MEER + Vector2(-78, 20), 3.0), "dier": Dieren.Soort.KAMEEL, "aai": 3, "klaar": "Ptoe! Dat betekent: linksaf."},
		{"tekst": "Zoek sporen bij de drie piramides", "doelen": piramides, "straal": 9.0, "soort": buggy, "klaar": "Alle pijlen wijzen naar de sfinks!"},
		{"tekst": "Kietel de sfinks onder zijn poten", "doel": sfinks, "straal": 4.0, "te_voet": true, "wacht": 7.0, "klaar": "HATSJOE! De vloek! Een zandstorm!"},
		{"tekst": "Vlucht met de buggy voor de zandstorm naar Schepdorp", "doel": m._op_straat(VerreLanden.plek(ZAND, VerreLanden.DORP + Vector2(0, -40))), "straal": 9.0, "soort": buggy, "stop": true, "tijd": 100.0, "weer": Klimaat.Weer.MIST, "klaar": "Pfff. Net op tijd."},
		{"tekst": "Maak de schat open bij de waterput", "doel": put, "straal": 3.5, "te_voet": true, "tijd": 0.0, "weer": Klimaat.Weer.ZON, "klaar": "Een emmertje en een gouden schepje!"}]), ZAND)

	var start := m._op_straat(VerreLanden.plek(ZAND, Vector2(-185, 90)))
	var rita := m._op_straat(VerreLanden.plek(ZAND, Vector2(-197, 58)))     # zij staat een stukje voor je
	var eind := m._op_straat(VerreLanden.plek(ZAND, Vector2(100, -240)))
	var vlaggen: Array = []
	for q: Vector2 in [Vector2(30, -190), Vector2(-70, -225), Vector2(-60, -120)]:
		vlaggen.append(_ver(m, ZAND, q, 4.0))
	_zet(m._nieuw("duinrally", "Zand Erover", "Rally Rita", 230, "Ik ken elke bocht van de weg door Zandbak. Maar wie zegt dat jij over de weg moet? Wie het eerst is, krijgt mijn stofbril!", [
		{"tekst": "Regel een woestijnbuggy (die staan bij het vliegveld)", "soort": buggy, "klaar": "\"Leuk karretje. Kan hij ook hard?\""},
		{"tekst": "Rijd naar de start en sta stil", "doel": start, "straal": 8.0, "soort": buggy, "stop": true, "klaar": "3, 2, 1... STUIVEN!"},
		{"tekst": "Wees eerder dan Rita! Dwars door de duinen mag ook", "doel": eind, "straal": 11.0, "soort": buggy, "race": true, "wagen": {"soort": buggy, "kleur": Color(0.85, 0.25, 0.6), "bij": rita, "tempo": 1.1, "naar": eind}, "klaar": "\"Mijn stofbril! Dubbel of niets?\""},
		{"tekst": "Spring met turbo van een duin: 0,8 seconde in de lucht", "sprong": 0.8, "soort": buggy, "klaar": "\"Oké, dat was knap.\""},
		{"tekst": "Rijd langs de vlaggen in het zand", "doelen": vlaggen, "straal": 9.0, "soort": buggy, "klaar": "Je hebt nu meer zand dan auto."},
		{"tekst": "Spoel de buggy af bij de oase", "doel": _ver(m, ZAND, VerreLanden.MEER + Vector2(-66, 0), 3.0), "straal": 9.0, "soort": buggy, "stop": true, "klaar": "\"Goed gereden. Hier, de bril. Zit wel zand in.\""}]), ZAND)
