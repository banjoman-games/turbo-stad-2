class_name MissiesNood
extends RefCounted
## Missies met de ambulance, de brandweer en de vuilniswagen. Hoe een stap werkt, staat bovenaan missies.gd.

const VAK := "Sirenes en stank"


static func schrijf(m: Missies) -> void:
	_ambulance(m)
	_brandweer(m)
	_vuilnis(m)


## Eerste stap van elke missie: de wagen staat al voor je klaar.
static func _stap_in(plek: Array, soort: int, tekst: String, klaar: String) -> Dictionary:
	return {"tekst": tekst, "soort": soort, "wijs": plek[0], "klaar": klaar,
		"klaarzet": {"soort": soort, "kleur": Hulpdiensten.KLEUR[soort], "plek": plek[0], "hoek": plek[1]}}


static func _ambulance(m: Missies) -> void:
	var soort := Auto.Soort.AMBULANCE
	var plek := m._spel.ambulanceplek
	var zh := m._op_straat(m._spel.gezond.ziekenhuis_pos)
	var p := _stoepen(m, [Vector2(505, 735), Vector2(840, 900), Vector2(772, 768), Vector2(440, 640), Vector2(620, 860)])
	m._nieuw("ambulance1", "Teen in de Klem", "Dokter Dop", 170, "Mijn chauffeur viel flauw. Hij zag een pleister. Kun jij rijden? Ik ben bijna echt dokter. Ik mis alleen het diploma nog. En de school.", [
		_stap_in(plek, soort, "Stap in de ambulance bij het ziekenhuis", "\"Gordel om! G = sirene, dan gaat iedereen opzij.\""),
		{"tekst": "Stop naast meneer Teen, de dokter haalt hem op", "patient": p[0], "soort": soort, "sirene": true, "tijd": m._reistijd([zh, p[0]], 8.0, 45.0), "klaar": "\"Zijn teen zit vast in een gieter. Ik heb een zaag bij me.\" Meneer Teen wordt opeens heel stil."},
		{"tekst": "Breng meneer Teen naar het ziekenhuis (niet te veel botsen!)", "doel": zh, "stop": true, "straal": 9.0, "soort": soort, "voorzichtig": 4, "kapot": "Nu zit zijn andere teen ook vast!", "tijd": m._reistijd([p[0], zh], 8.0, 35.0), "klaar": "Plop! De gieter is eraf. De teen zit er nog aan. \"Dat is een verrassing\", zegt Dop. Volgende!"},
		{"tekst": "Stop naast mevrouw Hoest", "patient": p[1], "soort": soort, "sirene": true, "tijd": m._reistijd([zh, p[1]], 8.0, 45.0), "klaar": "\"Uche! Ik heb iets ingeslikt.\" Je hoort een zacht miauw. Uit haar buik."},
		{"tekst": "Breng mevrouw Hoest naar het ziekenhuis", "doel": zh, "stop": true, "straal": 9.0, "soort": soort, "voorzichtig": 4, "kapot": "Haar kunstgebit vloog uit het raam!", "tijd": m._reistijd([p[1], zh], 8.0, 35.0), "klaar": "Een flinke klop op haar rug. PLOP. De kat is boos, maar gezond."}]).vak = VAK
	m._nieuw("ambulance2", "Hik, Hoest en Hoofdpijn", "Dokter Dop", 260, "Drie patiënten tegelijk! Vroeger waren het er vier, maar die ene werd vanzelf beter. Van schrik. Haal ze op, voor ze mijn rekening zien.", [
		_stap_in(plek, soort, "Stap in de ambulance bij het ziekenhuis", "\"Ik heb drie dropjes bij me. Snel!\""),
		{"tekst": "Haal eerst opa Hik op", "patient": p[2], "soort": soort, "sirene": true, "tijd": m._reistijd([zh, p[2]], 9.0, 35.0), "klaar": "\"Hik! Al sinds 1974. Hik! Mijn vrouw is verhuisd. Hik!\""},
		{"tekst": "Haal tante Hoofdpijn op (zachtjes praten)", "patient": p[3], "soort": soort, "sirene": true, "tijd": m._reistijd([p[2], p[3]], 9.0, 35.0), "klaar": "\"Au. Kan die sirene uit?\" (G = sirene)"},
		{"tekst": "Haal buurman Bult op", "patient": p[4], "soort": soort, "tijd": m._reistijd([p[3], p[4]], 9.0, 35.0), "klaar": "\"Die lantaarnpaal keek me al jaren zo raar aan. Ik begon.\""},
		{"tekst": "Breng ze alle drie heel naar het ziekenhuis", "doel": zh, "stop": true, "straal": 9.0, "soort": soort, "voorzichtig": 3, "kapot": "Nu heeft iedereen een bult!", "tijd": m._reistijd([p[4], zh], 9.0, 30.0), "klaar": "Opa Hik schrok zo van jouw rijstijl: de hik is over!"}]).vak = VAK
	m.lijst[-1].na = "ambulance1"


static func _brandweer(m: Missies) -> void:
	var soort := Auto.Soort.BRANDWEER
	var plek := Kazerne.wagenplek(0)
	var start := m._op_straat(plek[0])
	var p := _stoepen(m, [Vector2(772, 700), Vector2(800, 730), Vector2(760, 640), Vector2(471, 696), Vector2(520, 800), Vector2(840, 860), Vector2(700, 890)])
	var tuin: Array[Vector2] = [p[0], p[1], p[2]]
	var stad: Array[Vector2] = [p[3], p[4], p[5], p[6]]
	m._nieuw("brand1", "Barbecue te Ver", "Commandant Vonk", 180, "Drie brandjes in één straat. Ome Kees zegt dat het zijn worstje was. Maar mijn neus zegt: aanmaakblokjes. En mijn neus liegt nooit. Hij is van plastic.", [
		_stap_in(plek, soort, "Stap in de brandweerauto in de kazerne", "\"De spuit gaat vanzelf aan als je langzaam rijdt!\""),
		{"tekst": "Blus de vuurtjes: rijd er rustig langs", "blus": tuin, "soort": soort, "sirene": true, "tijd": MissiesStad._rondje_tijd(m, start, tuin, 7.0, 30.0), "klaar": "Psssj! Alles uit. Het worstje heeft het niet overleefd. We houden een minuut stilte. Klaar!"},
		{"tekst": "Verderop staat iemand met lucifers. Rijd erheen", "doel": m._op_straat(p[3]), "stop": true, "straal": 9.0, "soort": soort, "tijd": 0.0, "klaar": "\"Ik? Lucifers? Dit zijn... tandenstokers. Rode.\" Hij rent weg!"},
		{"tekst": "Stap uit en pak de vuurtjesstoker", "boef": MissiesBoef._verderop(m, m._op_straat(p[3]), 15.0), "klaar": "\"Ik had het KOUD!\" Hij krijgt een deken. En twee jaar cel, met verwarming."},
		{"tekst": "Breng Ome Kees een nieuw worstje van City Platzak", "doel": m._op_straat(m._spel.gebouwen.bord_pos), "stop": true, "soort": soort, "klaar": "\"Nog een worstje? Heb je lucifers?\" NEE, KEES."}]).vak = VAK
	m._nieuw("brand2", "Nacht van de Vonken", "Commandant Vonk", 270, "Overal in de stad brandt het. De enige getuige is een kat. Hij heet Lucifer. Ja, ik vind dat ook verdacht.", [
		_stap_in(plek, soort, "Stap in de brandweerauto in de kazerne", "\"Vier vuurtjes, één tank water. Gaan!\"").merged({"uur": 22.5}),
		{"tekst": "Blus alle vuurtjes in de stad", "blus": stad, "soort": soort, "sirene": true, "tijd": MissiesStad._rondje_tijd(m, start, stad, 8.0, 25.0), "klaar": "Alles uit! Maar wie miauwt daar?"},
		{"tekst": "Stap uit en aai Lucifer, dan durft hij weer", "doel": MissiesStad._vrije_plek(m, p[6] + Vector2(12, 12)), "dier": Dieren.Soort.KAT, "aai": 1, "tijd": 0.0, "klaar": "Prrr! Hij heeft een aansteker in zijn mandje. Niemand zegt er iets van."},
		{"tekst": "Zet de brandweerauto weer in de kazerne", "doel": Kazerne.wagenplek(1)[0], "stop": true, "straal": 2.5, "soort": soort, "klaar": "\"Lucifer is nu onze brandweerkat. Dan weten we tenminste waar hij is.\""}]).vak = VAK
	m.lijst[-1].na = "brand1"


static func _vuilnis(m: Missies) -> void:
	var soort := Auto.Soort.VUILNIS
	var plek := m._spel.vuilnisdienst.baas.plek
	var start := m._op_straat(plek[0])
	var stort := m._buiten_de_stad()
	var p := _stoepen(m, [Vector2(505, 735), Vector2(440, 760), Vector2(400, 690), Vector2(510, 645), Vector2(620, 860), Vector2(700, 840), Vector2(772, 820), Vector2(840, 900), Vector2(772, 768)])
	var wijk: Array[Vector2] = [p[0], p[1], p[2], p[3]]
	var ronde: Array[Vector2] = [p[4], p[5], p[6], p[7], p[8]]
	var burgemeester := m._spel.voordeur(m._gebouw_bij(Vector2(460, 690), Gebouwen.Soort.HUIS))
	m._nieuw("vuilnis1", "Ruikt U Dat Ook?", "Vuilnisman Fred Stank", 150, "De buurt klaagt over een lucht. Ik ruik niks. Ik ruik al sinds mijn achtste niks. Toen viel ik in de wagen. Pas na een week vonden ze me. Rij jij?", [
		_stap_in(plek, soort, "Stap in de vuilniswagen", "\"Raampje dicht. Vertrouw me.\""),
		{"tekst": "Stop naast de vuilniszakken en wacht op Fred", "vuilnis": wijk, "soort": soort, "uur": 9.0, "klaar": "\"Vol! Eén zak zei AU. Vast een pratende pop. Rijden maar!\""},
		{"tekst": "Breng het vuilnis naar de stort buiten de stad", "doel": stort, "stop": true, "straal": 9.0, "soort": soort, "klaar": "KLEDDER! De zak staat op. Het is buurman Joop. \"Eindelijk! Ik wilde alleen mijn sleutels zoeken!\""}]).vak = VAK
	m._nieuw("vuilnis2", "De Ring in de Rommel", "Burgemeester Bombast", 240, "Mijn trouwring zit in een vuilniszak. Mijn vrouw komt om vijf uur thuis. Ze heeft een koekenpan. Vind die ring, of je mag straks op MIJ stemmen in de hemel.", [
		_stap_in(plek, soort, "Stap in de vuilniswagen", "\"Een ring? Ik vond laatst een heel gebit!\""),
		{"tekst": "Haal alle zakken op voor de meeuwen komen", "vuilnis": ronde, "soort": soort, "uur": 8.0, "tijd": MissiesStad._rondje_tijd(m, start, ronde, 7.0, 35.0), "klaar": "\"Hebbes! Hij zat om een botje. Van een kip. Denk ik.\""},
		{"tekst": "Een man met een vergrootglas zwaait naar je. Stop bij hem", "doel": m._op_straat(p[8]), "stop": true, "straal": 9.0, "soort": soort, "tijd": 0.0, "klaar": "\"Mooie ring. Mag ik even?\" Hij grist hem weg en springt in een auto!"},
		{"tekst": "Ram de ringdief met de vuilniswagen", "soort": soort, "tijd": 0.0, "wagen": {"soort": Auto.Soort.GEWOON, "kleur": Color(0.5, 0.2, 0.6), "bij": MissiesBoef._verderop(m, m._op_straat(p[8]), 45.0), "tempo": 0.95}, "ram": 3, "volg_kwijt": 12.0,
			"praat": ["Dief: \"Ik word achtervolgd door een VUILNISWAGEN! Ma had gelijk!\"", "Fred: \"Als hij instapt, gooi ik hem in de pers!\" \"NEE FRED.\""], "klaar": "KRAK! De dief gooit de ring terug. Hij wil ook zijn neus dichtdoen."},
		{"tekst": "Breng de ring naar de deur van de burgemeester", "doel": burgemeester, "straal": 3.5, "te_voet": true, "klaar": "Net op tijd! Zijn vrouw ruikt aan de ring. Dan aan hem. Dan pakt ze de koekenpan."}]).vak = VAK
	m.lijst[-1].na = "vuilnis1"


## Bij elke plek een vrij stukje stoep, waar je met een grote wagen naast kunt stoppen.
static func _stoepen(m: Missies, plekken: Array) -> Array[Vector2]:
	var spel := m._spel
	var uit: Array[Vector2] = []
	for bij: Vector2 in plekken:
		var pad := spel.verkeer.banen.dichtstbij(bij, Vector2.ZERO)
		var s := pad.dichtstbij(bij)
		var gevonden := pad.op(clampf(s, 0.0, pad.lengte))
		for i in 60:
			var ver := s + (i / 2) * 2.0 * (1.0 if i % 2 == 0 else -1.0)
			if ver < 5.0 or ver > pad.lengte - 5.0:
				continue
			var opzij := (pad.op(ver + 1.0) - pad.op(ver - 1.0)).normalized().orthogonal()
			var p := pad.op(ver)
			var d := 1.5
			while d < 9.0 and spel.wegen.afstand_tot_weg(p - opzij * d) < 1.3:
				d += 0.3
			p -= opzij * d
			var h := spel.terrein.bereken(p.x, p.y)
			if d < 9.0 and h > 0.5 and spel.gebouwen.vrij(p, 1.6) and spel.natuur.botsing(p, 1.6, h) == Vector2.ZERO and spel.gebouwen.botsing(p, 1.2, h) == Vector2.ZERO \
					and spel.wagenpark.rond(p, 5.0).is_empty() and uit.all(func(q): return q.distance_to(p) > 20.0):
				gevonden = p
				break
		uit.append(gevonden)
	return uit
