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
	m._nieuw("ambulance1", "Teen in de Klem", "Dokter Dop", 170, "Mijn chauffeur heeft zelf de hik en slingert over de weg. Kun jij even rijden? Ik doe de pleisters!", [
		_stap_in(plek, soort, "Stap in de ambulance bij het ziekenhuis", "\"Gordel om! G = sirene, dan gaat iedereen opzij.\""),
		{"tekst": "Stop naast meneer Teen, de dokter haalt hem op", "patient": p[0], "soort": soort, "sirene": true, "tijd": m._reistijd([zh, p[0]], 8.0, 45.0), "klaar": "\"Hij zit vast in een gieter. Rijden!\""},
		{"tekst": "Breng meneer Teen naar het ziekenhuis (niet te veel botsen!)", "doel": zh, "stop": true, "straal": 9.0, "soort": soort, "voorzichtig": 4, "kapot": "Nu zit zijn andere teen ook vast!", "tijd": m._reistijd([p[0], zh], 8.0, 35.0), "klaar": "Plop! De gieter is eraf. Volgende!"},
		{"tekst": "Stop naast mevrouw Hoest", "patient": p[1], "soort": soort, "sirene": true, "tijd": m._reistijd([zh, p[1]], 8.0, 45.0), "klaar": "\"Uche! Ik heb een kriebel. Van mijn kat.\""},
		{"tekst": "Breng mevrouw Hoest naar het ziekenhuis", "doel": zh, "stop": true, "straal": 9.0, "soort": soort, "voorzichtig": 4, "kapot": "Haar kunstgebit vloog uit het raam!", "tijd": m._reistijd([p[1], zh], 8.0, 35.0), "klaar": "\"Een pleister en een dropje. Klaar!\""}]).vak = VAK
	m._nieuw("ambulance2", "Hik, Hoest en Hoofdpijn", "Dokter Dop", 260, "Drie patiënten tegelijk! Ze passen er precies in, als niemand niest. Haal ze op en breng ze samen terug.", [
		_stap_in(plek, soort, "Stap in de ambulance bij het ziekenhuis", "\"Ik heb drie dropjes bij me. Snel!\""),
		{"tekst": "Haal eerst opa Hik op", "patient": p[2], "soort": soort, "sirene": true, "tijd": m._reistijd([zh, p[2]], 9.0, 35.0), "klaar": "\"Hik! Dank je. Hik!\""},
		{"tekst": "Haal tante Hoofdpijn op (zachtjes praten)", "patient": p[3], "soort": soort, "sirene": true, "tijd": m._reistijd([p[2], p[3]], 9.0, 35.0), "klaar": "\"Au. Kan die sirene uit?\" (G = sirene)"},
		{"tekst": "Haal buurman Bult op", "patient": p[4], "soort": soort, "tijd": m._reistijd([p[3], p[4]], 9.0, 35.0), "klaar": "\"Hij kwam uit het niets, die lantaarnpaal.\""},
		{"tekst": "Breng ze alle drie heel naar het ziekenhuis", "doel": zh, "stop": true, "straal": 9.0, "soort": soort, "voorzichtig": 3, "kapot": "Nu heeft iedereen een bult!", "tijd": m._reistijd([p[4], zh], 9.0, 30.0), "klaar": "Opa Hik schrok zo van jouw rijstijl: de hik is over!"}]).vak = VAK
	m.lijst[-1].na = "ambulance1"


static func _brandweer(m: Missies) -> void:
	var soort := Auto.Soort.BRANDWEER
	var plek := Kazerne.wagenplek(0)
	var start := m._op_straat(plek[0])
	var p := _stoepen(m, [Vector2(772, 700), Vector2(800, 730), Vector2(760, 640), Vector2(471, 696), Vector2(520, 800), Vector2(840, 860), Vector2(700, 890)])
	var tuin: Array[Vector2] = [p[0], p[1], p[2]]
	var stad: Array[Vector2] = [p[3], p[4], p[5], p[6]]
	m._nieuw("brand1", "Barbecue te Ver", "Commandant Vonk", 180, "Ome Kees wilde een worstje bakken. Nu staan er drie prullenbakken in brand. Het worstje is ook niet gelukt.", [
		_stap_in(plek, soort, "Stap in de brandweerauto in de kazerne", "\"De spuit gaat vanzelf aan als je langzaam rijdt!\""),
		{"tekst": "Blus de vuurtjes: rijd er rustig langs", "blus": tuin, "soort": soort, "sirene": true, "tijd": MissiesStad._rondje_tijd(m, start, tuin, 7.0, 30.0), "klaar": "Psssj! Alleen het worstje rookt nog."},
		{"tekst": "Breng Ome Kees een nieuw worstje van City Platzak", "doel": m._op_straat(m._spel.gebouwen.bord_pos), "stop": true, "soort": soort, "tijd": 0.0, "klaar": "\"Doe mij maar een rauwe wortel. Veiliger.\""}]).vak = VAK
	m._nieuw("brand2", "Nacht van de Vonken", "Commandant Vonk", 270, "Iemand stak vuurwerk af. In juni! Overal in de stad brandt het, en kat Lucifer durft niet meer naar huis.", [
		_stap_in(plek, soort, "Stap in de brandweerauto in de kazerne", "\"Vier vuurtjes, één tank water. Gaan!\"").merged({"uur": 22.5}),
		{"tekst": "Blus alle vuurtjes in de stad", "blus": stad, "soort": soort, "sirene": true, "tijd": MissiesStad._rondje_tijd(m, start, stad, 8.0, 25.0), "klaar": "Alles uit! Maar wie miauwt daar?"},
		{"tekst": "Stap uit en aai Lucifer, dan durft hij weer", "doel": MissiesStad._vrije_plek(m, p[6] + Vector2(12, 12)), "dier": Dieren.Soort.KAT, "aai": 1, "tijd": 0.0, "klaar": "Prrr! Hij ruikt een beetje naar worst."},
		{"tekst": "Zet de brandweerauto weer in de kazerne", "doel": Kazerne.wagenplek(1)[0], "stop": true, "straal": 2.5, "soort": soort, "klaar": "\"Goed gedaan! Lucifer is nu onze brandweerkat.\""}]).vak = VAK
	m.lijst[-1].na = "brand1"


static func _vuilnis(m: Missies) -> void:
	var soort := Auto.Soort.VUILNIS
	var plek := m._spel.stoepplek(m._op_straat(Vector2(560, 760)))
	var start := m._op_straat(plek[0])
	var stort := m._buiten_de_stad()
	var p := _stoepen(m, [Vector2(505, 735), Vector2(440, 760), Vector2(400, 690), Vector2(510, 645), Vector2(620, 860), Vector2(700, 840), Vector2(772, 820), Vector2(840, 900), Vector2(772, 768)])
	var wijk: Array[Vector2] = [p[0], p[1], p[2], p[3]]
	var ronde: Array[Vector2] = [p[4], p[5], p[6], p[7], p[8]]
	var burgemeester := m._spel.voordeur(m._gebouw_bij(Vector2(460, 690), Gebouwen.Soort.HUIS))
	m._nieuw("vuilnis1", "Ruikt U Dat Ook?", "Vuilnisman Fred Stank", 150, "Mijn neus zit dicht, dus ik merk er niks van. Maar de buurt klaagt! Rij jij, dan gooi ik de zakken erin.", [
		_stap_in(plek, soort, "Stap in de vuilniswagen", "\"Raampje dicht. Vertrouw me.\""),
		{"tekst": "Stop naast de vuilniszakken en wacht op Fred", "vuilnis": wijk, "soort": soort, "uur": 9.0, "klaar": "\"Vol! En er zat nog een halve pizza bij.\""},
		{"tekst": "Breng het vuilnis naar de stort buiten de stad", "doel": stort, "stop": true, "straal": 9.0, "soort": soort, "klaar": "KLEDDER! \"Ik ruik nog steeds niks.\""}]).vak = VAK
	m._nieuw("vuilnis2", "De Ring in de Rommel", "Burgemeester Bombast", 240, "Ramp! Mijn gouden ring zit in een vuilniszak. Welke? Eh, een zwarte. Haal ze allemaal op, voor de meeuwen dat doen!", [
		_stap_in(plek, soort, "Stap in de vuilniswagen", "\"Een ring? Ik vond laatst een heel gebit!\""),
		{"tekst": "Haal alle zakken op voor de meeuwen komen", "vuilnis": ronde, "soort": soort, "uur": 8.0, "tijd": MissiesStad._rondje_tijd(m, start, ronde, 7.0, 35.0), "klaar": "\"Hebbes! Hij zat om een kippenbotje.\""},
		{"tekst": "Breng de ring naar de deur van de burgemeester", "doel": burgemeester, "straal": 3.5, "te_voet": true, "tijd": m._reistijd([p[8], burgemeester], 7.0, 60.0), "klaar": "\"Mijn ring! Waarom ruikt hij naar vis?\""}]).vak = VAK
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
