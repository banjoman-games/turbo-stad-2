class_name Missies
extends RefCounted
## Het missiesysteem. Een missie is een rijtje stappen (Dictionary's); Missies loopt ze één voor één af.
##
## Wat er in een stap kan staan:
##   tekst     wat je moet doen (in beeld)
##   doel      Vector2: hier moet je heen (krijgt een lichtzuil, een plek op de kaart en een route)
##   straal    hoe dichtbij is goed genoeg (standaard 6 m)
##   stop      true: je moet daar ook stilstaan
##   soort     Auto.Soort: je moet in zo'n auto zitten
##   te_voet   true: je moet lopen
##   boven     zo hoog moet je minstens staan (m), bv. op een dak
##   wacht     zoveel seconden bij het doel blijven (een kluis kraken)
##   sprong    zoveel seconden in de lucht zijn
##   sterren   zoveel sterren krijg je aan het begin van deze stap
##   ontsnap   true: klaar als de politie je kwijt is
##   tijd      seconden vanaf deze stap (loopt door tot een stap met een nieuwe tijd; 0 = klok uit)
##   voorzichtig  zo vaak mag je hard botsen
##   klaar     melding als de stap gelukt is

class Missie:
	var id: String
	var naam: String
	var van: String
	var uitleg: String
	var beloning: int
	var poppetje := ""              ## dit teamlid speel je ermee vrij (zie Team)
	var stappen: Array[Dictionary] = []

signal veranderd                    ## andere stap, begonnen of gestopt

var lijst: Array[Missie] = []
var gedaan := {}                    ## id -> true
var actief: Missie
var nr := 0
var tijd_over := 0.0                ## 0 = geen klok
var botsingen := 0
var gewacht := 0.0
var route := PackedVector2Array()   ## weg naar het doel, voor de kaart
var _mag_botsen := -1
var _route_tijd := 0.0
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	spel.gestunt.connect(_bij_stunt)
	spel.gebotst.connect(_bij_botsing)
	spel.politie.gepakt.connect(func(): mislukt("Je bent gepakt!"))
	_schrijf_missies()


# ---------------------------------------------------------------- de missies zelf

func _nieuw(id: String, naam: String, van: String, beloning: int, uitleg: String, stappen: Array[Dictionary]) -> void:
	var m := Missie.new()
	m.id = id
	m.naam = naam
	m.van = van
	m.beloning = beloning
	m.uitleg = uitleg
	m.stappen = stappen
	lijst.append(m)


func _schrijf_missies() -> void:
	var platzak := _op_straat(_spel.gebouwen.bord_pos)
	var gym := _op_straat(_spel.winkels.winkels[Winkels.Soort.SPORTSCHOOL].pos)

	var pizza: Array[Dictionary] = [{"tekst": "Haal de pizza's op bij City Platzak", "doel": platzak, "stop": true, "klaar": "Ze zijn nog warm. Rijden!"}]
	var klanten := ["meneer Mozzarella", "de familie Salami", "juf Ananas"]
	var adressen := _adressen(3, platzak)
	for i in 3:
		pizza.append({"tekst": "Bezorg een pizza bij %s" % klanten[i], "doel": adressen[i], "stop": true, "klaar": ["Smakelijk!", "Mmm, extra kaas!", "Alleen nog een beetje scheef."][i]})
	pizza[1]["tijd"] = _reistijd([platzak] + adressen, 9.0, 12.0)
	_nieuw("pizza", "Pizza Panique", "Gino van de pizza", 80, "Mijn bezorger is van zijn scooter gevallen. Breng jij drie pizza's rond voor ze koud zijn?", pizza)

	var race: Array[Dictionary] = []
	var banen := _spel.buslijn.route
	for i in range(1, banen.size(), 2):
		race.append({"tekst": "Poortje %d van %d" % [race.size() + 1, banen.size() / 2], "doel": banen[i].punten[banen[i].punten.size() / 2], "straal": 9.0})
	race.push_front({"tekst": "Rijd naar de start", "doel": banen[0].punten[2], "stop": true, "klaar": "3, 2, 1... GAS!"})
	race[1]["tijd"] = 140.0
	_nieuw("race", "Rondje Stad", "Snelle Jelle", 120, "Lijn 1 doet er een kwartier over. Ik wed dat jij hetzelfde rondje in ruim twee minuten rijdt!", race)

	var halte: Vector2 = _spel.buslijn.haltes[3].pos
	_nieuw("taxi", "Taxi voor Tante Truus", "Tante Truus", 100, "Joehoe! Ik sta bij de bushalte, maar die bus stinkt. Kom je me halen met een taxi? En rustig rijden, hoor!", [
		{"tekst": "Regel een taxi", "soort": Auto.Soort.TAXI, "klaar": "Hebbes, een taxi!"},
		{"tekst": "Haal Tante Truus op bij de bushalte", "doel": _op_straat(halte), "soort": Auto.Soort.TAXI, "stop": true, "klaar": "\"Dag jongen! Naar de sportschool!\""},
		{"tekst": "Breng Truus naar Bas Biceps Gym (niet botsen!)", "doel": gym, "soort": Auto.Soort.TAXI, "stop": true, "voorzichtig": 3, "klaar": "\"Keurig gereden!\""}])

	_nieuw("bus", "Buslading", "Een onbekend nummer", 160, "Psst. Ik heb een stadsbus nodig. Vraag niet waarom. Zet hem buiten de stad neer, en neem geen politie mee.", [
		{"tekst": "Steel een stadsbus", "soort": Auto.Soort.BUS, "klaar": "Dat zag iedereen..."},
		{"tekst": "Schud de politie af", "sterren": 2, "ontsnap": true, "klaar": "Ze zijn weg. Nu die bus nog."},
		{"tekst": "Zet de bus op de afgesproken plek", "doel": _buiten_de_stad(), "soort": Auto.Soort.BUS, "stop": true, "straal": 9.0, "klaar": "\"Mooi. Jij hebt mij nooit gezien.\""}])

	_nieuw("sprong", "De Sprong van Mount Puf", "Stuntvrouw Sjaan", 200, "Boven op Mount Puf is de mooiste schans van het land: de rand. Durf jij?", [
		{"tekst": "Rijd naar de top van Mount Puf", "doel": _top(), "straal": 14.0, "klaar": "Wat een uitzicht! En nu naar beneden..."},
		{"tekst": "Maak een sprong van minstens 1,2 seconde", "sprong": 1.2, "tijd": 120.0, "klaar": "WOEHOE!"}])
	_schrijf_teammissies(platzak, gym)


## Met deze vijf speel je de rest van het team vrij.
func _schrijf_teammissies(platzak: Vector2, gym: Vector2) -> void:
	var toren: Gebouwen.Gebouw                  # een brede ronde toren met een plat dak
	for g in _spel.gebouwen.gebouwen:
		if g.soort == Gebouwen.Soort.HOOGBOUW and g.lagen.size() == 1 and g.lagen[0].top > 40.0 and (toren == null or g.lagen[0].maat.x > toren.lagen[0].maat.x):
			toren = g
	_nieuw("pien", "De Kat in de Wolken", "Pien Propeller", 200, "Mijn kat Propellertje zit boven op een wolkenkrabber in de stad! Leen een heli op het vliegveld en haal hem eraf. Met een trein ben je er zo.", [
		{"tekst": "Ga naar het vliegveld", "doel": Vector2(2245, 1000), "straal": 28.0, "klaar": "\"Daar staan ze. Neem er maar eentje mee!\""},
		{"tekst": "Stap in een heli", "soort": Auto.Soort.HELI, "klaar": "Spatie = omhoog. Op naar de stad!"},
		{"tekst": "Land op het dak van de toren", "doel": toren.pos, "straal": toren.lagen[0].maat.x * 0.5, "boven": toren.lagen[0].top - 1.0, "soort": Auto.Soort.HELI, "stop": true, "klaar": "Miauw! De kat springt op je schoot."},
		{"tekst": "Vlieg de kat terug naar het vliegveld", "doel": Vector2(2245, 1000), "straal": 45.0, "soort": Auto.Soort.HELI, "stop": true, "klaar": "\"Propellertje!!\""}])
	_team("pien")

	var vissen: Array[Dictionary] = [
		{"tekst": "Ga naar de steiger in de haven van Containerdam", "doel": _spel.gebouwen.steigers[0].begin - Vector2(0, 4), "straal": 12.0, "klaar": "\"Ahoy! Mijn kisten kabeljauw drijven weg!\""},
		{"tekst": "Pak een speedboot", "soort": Auto.Soort.BOOT, "klaar": "Volle kracht vooruit!"}]
	var zee: Array[Vector2] = [Vector2(1815, 1500), Vector2(1700, 1600), Vector2(1500, 1620), Vector2(1300, 1700), Vector2(1450, 1800), Vector2(1650, 1750)]
	for i in zee.size():
		vissen.append({"tekst": "Vis kist %d van %d op" % [i + 1, zee.size()], "doel": zee[i], "straal": 11.0, "soort": Auto.Soort.BOOT, "klaar": ["Hebbes!", "Plons, binnen!", "Die stinkt lekker.", "Nog twee!", "Nog eentje!", "Alles aan boord!"][i]})
	vissen[2]["tijd"] = 110.0
	vissen.append({"tekst": "Breng de vis terug naar de haven", "doel": Vector2(1815, 1445), "straal": 16.0, "soort": Auto.Soort.BOOT, "stop": true, "tijd": 60.0, "klaar": "\"Vanavond eten we vis!\""})
	_nieuw("kees", "Kabeljauw Overboord", "Kapitein Kees Kabeljauw", 180, "Blubberende bliksem! Mijn hele vangst is van de kade gewaaid. Vis de kisten op voordat de meeuwen het doen!", vissen)
	_team("kees")

	var kluis := _spel.voordeur(_gebouw_bij(Vector2(610, 850), Gebouwen.Soort.HOOGBOUW))
	_nieuw("sanne", "Kluis zonder Sleutel", "Sanne Slot", 220, "Ik heb mezelf buitengesloten van mijn eigen kluis. Echt waar! Kraak jij hem even? O ja, het alarm doet het nog.", [
		{"tekst": "Ga te voet naar de kluis", "doel": kluis, "straal": 3.0, "te_voet": true, "klaar": "Klik... klik... klik..."},
		{"tekst": "Blijf staan en kraak de kluis", "doel": kluis, "straal": 3.0, "te_voet": true, "wacht": 8.0, "klaar": "TRIIIING! Het alarm!"},
		{"tekst": "Schud de politie af", "sterren": 2, "ontsnap": true, "klaar": "Pfoe, ze zijn weg."},
		{"tekst": "Breng de buit naar Sanne bij City Platzak", "doel": platzak, "straal": 9.0, "stop": true, "klaar": "\"Mijn broodtrommel! Dank je!\""}])
	_team("sanne")

	var rondje: Array[Dictionary] = [{"tekst": "Ga te voet naar Bas Biceps Gym", "doel": _spel.winkels.winkels[Winkels.Soort.SPORTSCHOOL].pos, "straal": 4.0, "te_voet": true, "klaar": "\"Rennen! Met spatie of Shift!\""}]
	var hoeken := _loophoeken(gym, 5)
	for i in hoeken.size():
		rondje.append({"tekst": "Ren naar poortje %d van %d" % [i + 1, hoeken.size()], "doel": hoeken[i], "straal": 5.0, "te_voet": true})
	rondje.append({"tekst": "Ren terug naar de sportschool", "doel": rondje[0].doel, "straal": 4.0, "te_voet": true, "klaar": "\"Niet slecht, spaghetti-arm!\""})
	var meters := 0.0
	for i in rondje.size() - 1:
		meters += _afstand(rondje[i].doel, rondje[i + 1].doel)
	rondje[1]["tijd"] = ceilf(meters / 4.8 / 5.0) * 5.0 + 10.0
	_nieuw("bas", "Rennen met Bas", "Bas Biceps", 150, "Jij? Bij mij in het team? Eerst een warming-up: een rondje om de sportschool. Op je eigen benen, niet smokkelen!", rondje)
	_team("bas")

	var huis := _op_straat(_gebouw_bij(Vector2(400, 700), Gebouwen.Soort.HUIS).pos)
	_nieuw("oma", "Oma's Gehaktballen", "Oma Snelvoet", 150, "Lieverd, mijn gehakt ligt nog in City Platzak, en de bus is te langzaam. Neem een scooter. Maar niet vallen, anders wordt het soep!", [
		{"tekst": "Regel een scooter (bij een bushalte of winkel)", "soort": Auto.Soort.SCOOTER, "klaar": "Tuf tuf!"},
		{"tekst": "Haal het gehakt op bij City Platzak", "doel": platzak, "soort": Auto.Soort.SCOOTER, "stop": true, "klaar": "Twee kilo. Van de goede."},
		{"tekst": "Breng het gehakt naar oma in Rijtjesdorp (niet botsen!)", "doel": huis, "soort": Auto.Soort.SCOOTER, "stop": true, "voorzichtig": 2, "tijd": _reistijd([platzak, huis], 7.0, 25.0), "klaar": "\"Wat ben jij een schat!\""}])
	_team("oma")


## De laatst geschreven missie levert dit poppetje op.
func _team(id: String) -> void:
	lijst[-1].poppetje = id


func _gebouw_bij(p: Vector2, soort: int) -> Gebouwen.Gebouw:
	var beste: Gebouwen.Gebouw
	for g in _spel.gebouwen.gebouwen:
		if g.soort == soort and g != _spel.politie.bureau and (beste == null or g.pos.distance_to(p) < beste.pos.distance_to(p)):
			beste = g
	return beste


## Kruispunten rondom p, op volgorde van de klok: een rondje om het blok.
func _loophoeken(p: Vector2, aantal: int) -> Array[Vector2]:
	var kan := _spel.wegen.kruispunten.filter(func(k): return k.pos.distance_to(p) < 140.0).map(func(k): return k.pos)
	kan.sort_custom(func(a, b): return a.distance_to(p) < b.distance_to(p))
	kan = kan.slice(0, aantal)
	kan.sort_custom(func(a, b): return (a - p).angle() < (b - p).angle())
	var uit: Array[Vector2] = []
	uit.assign(kan)
	return uit


## Het punt midden op de dichtstbijzijnde rijstrook: daar kun je met een auto komen.
func _op_straat(p: Vector2) -> Vector2:
	var pad := _spel.verkeer.banen.dichtstbij(p, Vector2.ZERO)
	return pad.op(clampf(pad.dichtstbij(p), 0.0, pad.lengte))


## Adressen in verschillende hoeken van de woonwijken.
func _adressen(aantal: int, vanaf: Vector2) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var uit: Array[Vector2] = []
	var huizen := _spel.gebouwen.gebouwen.filter(func(g): return g.soort == Gebouwen.Soort.HUIS and g.pos.distance_to(Terrein.STAD_MIDDEN) < Terrein.STAD_STRAAL)
	for poging in 500:
		if uit.size() == aantal:
			break
		var p := _op_straat(huizen[rng.randi() % huizen.size()].pos)
		if p.distance_to(vanaf) > 110.0 and uit.all(func(q): return q.distance_to(p) > 110.0):
			uit.append(p)
	return uit


## Hoeveel tijd is eerlijk? De lengte van de route bij een gemiddelde snelheid, plus wat extra per stop.
func _reistijd(punten: Array, snelheid: float, per_stop: float) -> float:
	var meters := 0.0
	for i in punten.size() - 1:
		meters += _afstand(punten[i], punten[i + 1])
	return ceilf((meters / snelheid + per_stop * (punten.size() - 1)) / 5.0) * 5.0


## De kortste weg in meters. Je mag beide kanten op wegrijden en van beide kanten aankomen.
func _afstand(a: Vector2, b: Vector2) -> float:
	var banen := _spel.verkeer.banen
	var kortst := INF
	var pa := banen.dichtstbij(a, Vector2.ZERO)
	var pb := banen.dichtstbij(b, Vector2.ZERO)
	for van: Rijbanen.Pad in [pa, pa.tegen]:
		for naar: Rijbanen.Pad in [pb, pb.tegen]:
			var m := 0.0
			if van == naar:
				m = naar.dichtstbij(b) - van.dichtstbij(a)
				if m < 0.0:
					continue
			else:
				m = van.lengte - van.dichtstbij(a) + naar.dichtstbij(b)
				for p: Rijbanen.Pad in banen.zoek(van, -1, naar, true).slice(0, -1):
					m += p.lengte + 12.0
			kortst = minf(kortst, m)
	return kortst


func _buiten_de_stad() -> Vector2:
	var beste := Vector2.ZERO
	var fout := INF
	for s in _spel.verkeer.banen.stroken:
		var p := s.punten[s.punten.size() / 2]
		var d := absf(p.distance_to(Terrein.STAD_MIDDEN) - Terrein.STAD_STRAAL - 130.0)
		if d < fout:
			fout = d
			beste = p
	return beste


## Het hoogste punt van alle wegen.
func _top() -> Vector2:
	var beste := Vector2.ZERO
	var hoogst := -INF
	for w in _spel.wegen.wegen:
		if w.soort == Wegen.Soort.BERGWEG:
			for i in range(0, w.punten.size(), 4):
				var h := _spel.terrein.bereken(w.punten[i].x, w.punten[i].y)
				if h > hoogst:
					hoogst = h
					beste = w.punten[i]
	return beste


# ---------------------------------------------------------------- spelen

func stap() -> Dictionary:
	return actief.stappen[nr] if actief else {}


## De volgende missie die je nog niet gedaan hebt, of null.
func volgende() -> Missie:
	for m in lijst:
		if not gedaan.has(m.id):
			return m
	return null


func begin(m: Missie) -> void:
	actief = m
	nr = 0
	tijd_over = 0.0
	_mag_botsen = -1
	_begin_stap()
	_spel.melding.emit(m.naam)


func _begin_stap() -> void:
	var s := stap()
	if s.has("tijd"):
		tijd_over = s.tijd
	if s.has("sterren") and _spel.politie.sterren() < s.sterren:
		_spel.politie.misdaad(s.sterren - _spel.politie.hitte, true)
	_mag_botsen = s.get("voorzichtig", -1)
	botsingen = 0
	gewacht = 0.0
	route = PackedVector2Array()
	_route_tijd = 0.0
	veranderd.emit()


func stop() -> void:
	actief = null
	tijd_over = 0.0
	route = PackedVector2Array()
	veranderd.emit()


func mislukt(waarom: String) -> void:
	if actief:
		_spel.melding.emit("Missie mislukt: " + waarom)
		stop()


func _stap_klaar() -> void:
	var s := stap()
	nr += 1
	if nr < actief.stappen.size():
		if s.has("klaar"):
			_spel.melding.emit(s.klaar)
		_begin_stap()
		return
	var m := actief
	var eerste := not gedaan.has(m.id)
	gedaan[m.id] = true
	stop()
	_spel.verdien(m.beloning if eerste else m.beloning / 4, "%s gelukt!" % m.naam)
	if m.poppetje and not _spel.team.vrij.has(m.poppetje):
		_spel.team.speel_vrij(m.poppetje)
		_spel.melding.emit("Nieuw in je team: %s!  (wisselen: T = telefoon)" % _spel.team.naam(m.poppetje))


func tik(dt: float) -> void:
	if actief == null or not _spel.mag_sturen():
		return
	if tijd_over > 0.0:
		tijd_over -= dt
		if tijd_over <= 0.0:
			mislukt("de tijd is op")
			return
	var s := stap()
	if s.has("doel"):
		_werk_route_bij(dt, s.doel)
	if s.has("sprong"):
		return                                     # wacht op _bij_stunt
	if s.has("soort") and not in_goede_auto():
		return
	if s.has("ontsnap") and _spel.politie.sterren() > 0:
		return
	if s.has("doel") and _spel.speler_pos().distance_to(s.doel) > s.get("straal", 6.0):
		return
	if s.has("doel") and _spel.trein:
		return                                     # eerst uitstappen
	if s.has("doel") and not _spel.te_voet and _spel.auto.vliegt and _spel.auto.in_lucht:
		return                                     # eroverheen vliegen telt niet: eerst landen
	if s.get("te_voet", false) and (not _spel.te_voet or _spel.trein):
		return
	if s.has("boven") and (_spel.speler.hoogte if _spel.te_voet else _spel.auto.hoogte) < s.boven:
		return
	if s.has("wacht"):
		gewacht += dt * _spel.team.kraak_factor()
		if gewacht < s.wacht:
			return
	if s.get("stop", false) and not _spel.te_voet and absf(_spel.auto.snelheid) > 1.5:
		return
	_stap_klaar()


func in_goede_auto() -> bool:
	return not stap().has("soort") or (not _spel.te_voet and _spel.auto.soort == stap().soort)


## Wat staat er in beeld?
func tekst() -> String:
	var s := stap()
	if s.is_empty():
		return ""
	if s.has("doel") and not in_goede_auto():
		return "Stap weer in: %s" % Auto.NAMEN[s.soort]
	var t: String = s.tekst
	if s.get("te_voet", false) and not _spel.te_voet:
		t += "  (te voet)"
	if s.has("wacht") and gewacht > 0.0:
		t += "  %d%%" % mini(99, int(100.0 * gewacht / s.wacht))
	if _mag_botsen >= 0 and botsingen > 0:
		t += "  (gebotst: %d van %d)" % [botsingen, _mag_botsen]
	return t


func _bij_stunt(seconden: float) -> void:
	if actief and stap().has("sprong"):
		if seconden >= stap().sprong:
			_stap_klaar()
		elif seconden > 0.5:
			_spel.melding.emit("%.1f seconde. Nog iets langer!" % seconden)


func _bij_botsing(kracht: float) -> void:
	if actief and _mag_botsen >= 0 and kracht > 4.0:
		botsingen += 1
		if botsingen > _mag_botsen:
			mislukt("\"Ik ben misselijk, ik ga wel lopen!\"")


## De route over de weg, voor de minikaart. Eens per 2 seconden is genoeg.
func _werk_route_bij(dt: float, doel: Vector2) -> void:
	_route_tijd -= dt
	if _route_tijd > 0.0:
		return
	_route_tijd = 2.0
	var p := _spel.speler_pos()
	if not _spel.te_voet and (_spel.auto.vaart or _spel.auto.vliegt):       # recht eropaf
		route = PackedVector2Array([p, doel])
		return
	var banen := _spel.verkeer.banen
	var van := banen.dichtstbij(p, _spel.auto.vooruit() if not _spel.te_voet else Vector2.ZERO)
	var naar := banen.dichtstbij(doel, Vector2.ZERO)
	route = PackedVector2Array([p])
	var s := van.dichtstbij(p)
	var eind := naar.dichtstbij(doel)
	var paden: Array = [van]
	if van != naar:
		paden.append_array(banen.zoek(van, -1, naar, true))
	for i in paden.size():
		var pad: Rijbanen.Pad = paden[i]
		var tot := eind if i == paden.size() - 1 else pad.lengte
		var x := s if i == 0 else 0.0
		while x < tot:
			route.append(pad.op(x))
			x += 8.0
	route.append(doel)
