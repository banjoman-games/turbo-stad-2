class_name Telefoon
extends CanvasLayer
## De telefoon (toets T): missies kiezen, je gegevens bekijken en opslaan. Het spel staat dan stil.

const WEGENWACHT := 125
const SCORES_PER_BLAD := 6
const BRONS_ZILVER_GOUD := [3, 6, 10]        ## vanaf zoveel ritten in een dienst krijg je die medaille
const MEDAILLES := [Color(0.75, 0.8, 0.9), Color(0.87, 0.56, 0.32), Color(0.82, 0.86, 0.92), Color(1.0, 0.82, 0.2)]
const TITELS := ["Groentje", "Harde werker", "Alleskunner", "Topper van de stad", "Bijna een legende"]

var main: Node
var spel: Spel
var _toestel := PanelContainer.new()
var _lijst := VBoxContainer.new()
var _terug := Callable()
var _ouder: Container               ## hier komen de knoppen in (de lijst, of een vak dat kan schuiven)


func start(m: Node) -> void:
	main = m
	spel = m.spel
	layer = 14
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	var rand := StyleBoxFlat.new()
	rand.bg_color = Color(0.1, 0.14, 0.22)
	rand.border_color = Color(0.03, 0.03, 0.05)
	rand.set_border_width_all(10)
	rand.border_width_top = 26
	rand.border_width_bottom = 26
	rand.set_corner_radius_all(26)
	rand.set_content_margin_all(24)
	rand.content_margin_top = 40
	rand.content_margin_bottom = 40
	_toestel.add_theme_stylebox_override("panel", rand)
	add_child(_toestel)
	_toestel.anchor_left = 1.0
	_toestel.anchor_right = 1.0
	_toestel.anchor_top = 0.5
	_toestel.anchor_bottom = 0.5
	_toestel.offset_left = -400.0
	_toestel.offset_right = -30.0
	_toestel.offset_top = -310.0
	_toestel.offset_bottom = 310.0
	_lijst.add_theme_constant_override("separation", 7)
	_toestel.add_child(_lijst)
	spel.huisdier.geadopteerd.connect(func():      # net opgehaald: kies meteen een naam
		open()
		_blad_huisdier())


func open() -> void:
	visible = true
	get_tree().paused = true
	_blad_begin()


func sluit() -> void:
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("telefoon"):
		if visible:
			sluit()
		elif not get_tree().paused and spel.mag_sturen():
			open()
		else:
			return
	elif visible and (event.is_action_pressed("pauze") or event.is_action_pressed("ui_cancel")):
		_terug.call()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- bladzijden

func _nieuw_blad(titel: String, terug: Callable) -> void:
	for k in _lijst.get_children():
		_lijst.remove_child(k)
		k.queue_free()
	_terug = terug
	_ouder = _lijst
	_tekst("%s   %s" % [spel.klimaat.klok(), spel.klimaat.weer_naam()], 15, Color(0.65, 0.72, 0.85))
	_tekst(titel, 30, Color(1.0, 0.85, 0.2))


func _blad_begin() -> void:
	_nieuw_blad("Telefoon", sluit)
	var m := spel.missies
	_tekst("%s  op de bank" % Winkels.euro(spel.geld), 19)
	_tekst("Missies: %d van %d gedaan" % [m.gedaan.size(), m.lijst.size()], 19)
	if m.actief:
		_tekst("Nu bezig: " + m.actief.naam, 19, Color(0.6, 0.95, 0.6))
		_tekst(m.tekst(), 16)
	else:
		_grote_knop("Volgende missie", _blad_volgende)
	_knop("Alle missies", _blad_missies, m.actief != null)
	var dicht := spel.niet_naar_huis()
	var h := _knop("Snel naar huis" if dicht == "" else "Naar huis: " + dicht, func():
		sluit()
		spel.naar_huis())
	h.disabled = dicht != ""
	h.visible = m.actief == null                 # dan kan het toch niet, en zo past alles
	_naast([["Mijn team", _blad_team], ["Huisdier", _blad_huisdier]])
	var rij := [["Rugzak", _blad_rugzak], ["Scorebord", _blad_scores]]
	if spel.schatjacht.fase != Schatjacht.Fase.NIETS and m.actief == null:
		rij = [["Rugzak", _blad_rugzak], ["Kaart", func():
			sluit()
			spel.schatjacht.kaart_in.emit()], ["Scores", _blad_scores]]
	_naast(rij)
	if spel.auto.schade > 40.0 and spel.speler_pos().distance_to(spel.auto.pos) < 40.0:
		var b := _knop("Wegenwacht bellen (%s)" % Winkels.euro(WEGENWACHT), func():
			if spel.betaal(WEGENWACHT):
				spel.auto.schade = 25.0
				spel.melding.emit("Wegenwacht: \"Plakbandje erop, hij rijdt weer!\"")
				sluit())
		b.disabled = spel.geld < WEGENWACHT
	if m.actief:
		_knop("Missie stoppen", func():
			m.stop()
			_blad_begin())
	if main.menu.vak > 0:
		var b := _knop("Opslaan", Callable())
		b.pressed.connect(func(): b.text = "Opgeslagen!" if main.menu.bewaar() else "Mislukt")
	_knop("Wegstoppen", sluit)


func _blad_missies() -> void:
	_nieuw_blad("Missies", _blad_begin)
	_schuifvak()
	var volgende := spel.missies.volgende()      # begin meteen bij de eerste die je nog niet deed
	var vak := ""
	for m in _op_volgorde():
		if m.vak != vak:
			vak = m.vak
			_tekst(vak, 18, Color(1.0, 0.85, 0.2))
		var af: bool = spel.missies.gedaan.has(m.id)
		var dicht := spel.missies.slot(m) != ""
		var b := _knop(("✓ " if af else "") + m.naam, _blad_missie.bind(m), m == volgende)
		if af:
			b.add_theme_color_override("font_color", Color(0.55, 0.8, 0.55))
		elif dicht:
			b.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
	_ouder = _lijst
	_knop("Terug", _blad_begin, volgende == null)


## De missie die nu aan de beurt is, meteen klaar om te starten. `sla_over` = zoveel verder in de lijst.
func _blad_volgende(sla_over := 0) -> void:
	var ms := spel.missies
	var open := ms.lijst.filter(func(m): return not ms.gedaan.has(m.id) and ms.slot(m) == "")
	if open.is_empty():
		_nieuw_blad("Volgende missie", _blad_begin)
		var nog := ms.lijst.filter(func(m): return not ms.gedaan.has(m.id))
		if nog.is_empty():
			_tekst("Je hebt alle missies gedaan! Je mag ze allemaal nog een keer doen.", 19)
		else:
			_tekst("%s:" % nog[0].naam, 19)
			_tekst(ms.slot(nog[0]), 19, Color(1.0, 0.8, 0.35))
		_knop("Terug", _blad_begin, true)
		return
	var m: Missies.Missie = open[sla_over % open.size()]
	_nieuw_blad(m.naam, _blad_begin)
	_tekst("Missie %d van %d" % [ms.gedaan.size() + 1, ms.lijst.size()], 17, Color(0.78, 0.6, 1.0))
	_tekst("Van: " + m.van, 17, Color(0.65, 0.85, 1.0))
	_tekst("\"%s\"" % m.uitleg, 19)
	if m.wie:
		_tekst("Je speelt als %s" % spel.team.naam(m.wie), 17, Color(1.0, 0.8, 0.35))
	if m.poppetje:
		_tekst("Hiermee komt %s in je team!" % spel.team.naam(m.poppetje), 17, Color(1.0, 0.8, 0.35))
	_tekst("Beloning: %s" % Winkels.euro(m.beloning), 19, Color(0.55, 0.95, 0.5))
	var politie := spel.politie.sterren() > 0
	var start := _grote_knop("Eerst de politie kwijtraken" if politie else "Start!", func():
		sluit()
		ms.begin(m, ms.verder.get(m.id, 0)))
	start.disabled = politie
	if open.size() > 1:
		_knop("Een andere missie", _blad_volgende.bind(sla_over + 1), politie)
	_knop("Later", _blad_begin, politie and open.size() <= 1)


func _grote_knop(tekst: String, actie: Callable) -> Button:
	var b := _knop(tekst, actie, true)
	b.custom_minimum_size.y = 62.0
	b.add_theme_font_size_override("font_size", 25)
	for stand: Array in [["normal", 0.0], ["hover", 0.12], ["focus", 0.12], ["pressed", -0.15]]:
		var vak := StyleBoxFlat.new()
		vak.bg_color = Color(0.12, 0.5, 0.25).lightened(stand[1]) if stand[1] >= 0.0 else Color(0.12, 0.5, 0.25).darkened(-stand[1])
		vak.set_corner_radius_all(10)
		vak.border_color = Color.WHITE
		vak.set_border_width_all(3 if stand[0] == "focus" else 0)
		b.add_theme_stylebox_override(stand[0], vak)
	return b


## Alles van hetzelfde vak bij elkaar.
func _op_volgorde() -> Array:
	var vakken := []
	for m in spel.missies.lijst:
		if not vakken.has(m.vak):
			vakken.append(m.vak)
	var uit := []
	for v in vakken:
		uit.append_array(spel.missies.lijst.filter(func(m): return m.vak == v))
	return uit


func _blad_missie(m: Missies.Missie) -> void:
	_nieuw_blad(m.naam, _blad_missies)
	_tekst("Van: " + m.van, 17, Color(0.65, 0.85, 1.0))
	_tekst("\"%s\"" % m.uitleg, 19)
	var af := spel.missies.gedaan.has(m.id)
	if m.wie:
		_tekst("Je speelt als %s" % spel.team.naam(m.wie), 17, Color(1.0, 0.8, 0.35))
	if m.heel_team:
		_tekst("Hiervoor heb je alle zes de poppetjes nodig", 17, Color(1.0, 0.8, 0.35))
	if m.poppetje and not af:
		_tekst("Hiermee komt %s in je team!" % spel.team.naam(m.poppetje), 17, Color(1.0, 0.8, 0.35))
	_tekst("Beloning: %s%s" % [Winkels.euro(m.beloning / 4 if af else m.beloning), "  (al gedaan)" if af else ""], 19, Color(0.55, 0.95, 0.5))
	var dicht := spel.missies.slot(m)
	var sterren := spel.politie.sterren() > 0 or dicht != ""
	var punt: int = spel.missies.verder.get(m.id, 0)
	if punt > 0 and not sterren:
		_knop("Verder waar je was", func():
			sluit()
			spel.missies.begin(m, punt), true)
	var b := _knop(dicht if dicht else "Eerst de politie kwijtraken" if sterren else "Opnieuw beginnen" if punt > 0 else "Doen!", func():
		sluit()
		spel.missies.begin(m), punt == 0 or sterren)
	b.disabled = sterren
	_knop("Terug", _blad_missies)


## Vanaf nu komen de knoppen in een vak dat kan schuiven, voor lange lijsten.
func _schuifvak() -> void:
	var schuif := ScrollContainer.new()
	schuif.custom_minimum_size.y = 370.0
	schuif.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	schuif.follow_focus = true
	_lijst.add_child(schuif)
	var vak := VBoxContainer.new()
	vak.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vak.add_theme_constant_override("separation", 9)
	schuif.add_child(vak)
	_ouder = vak


## Welk gadget zit er onder de toets G?
func _blad_rugzak() -> void:
	_nieuw_blad("Rugzak", _blad_begin)
	var g := spel.gadgets
	if g.heb.is_empty():
		_tekst("Leeg! Gadgets koop je bij Gekke Gerrit: de X op de kaart.", 19)
	var eerste := true
	for id: String in g.heb:
		var d: Dictionary = Gadgets.LIJST[id]
		var tekst := "%s%s" % [d.naam, "  x%d" % g.heb[id] if d.op else ""]
		if id == "parachute":
			_tekst("%s: openen met %s als je valt" % [tekst, Instellingen.toets("in_uitstappen")], 17, Color(0.65, 0.85, 1.0))
			continue
		_knop(("● " if g.gekozen == id else "") + tekst, func():
			g.gekozen = id
			_blad_rugzak(), eerste)
		eerste = false
	if g.gekozen:
		_tekst(Gadgets.LIJST[g.gekozen].uitleg, 17)
		_tekst("Gebruiken met %s" % Instellingen.toets("gadget"), 17, Color(0.6, 0.95, 0.6))
	_knop("Terug", _blad_begin, eerste)


## Je beste diensten, met medailles.
## Er zijn te veel records voor een scherm: SCORES_PER_BLAD per bladzijde.
func _blad_scores(blad := 0) -> void:
	_nieuw_blad("Scorebord", _blad_begin)
	var goud := 0
	var hoogste := 0
	var alle := scores()
	var bladen := ceili(float(alle.size()) / SCORES_PER_BLAD)
	for i in alle.size():
		var r: Array = alle[i]
		var n: int = r[1]
		var m := medaille(n)
		goud += 1 if m == 3 else 0
		hoogste += m
		if i / SCORES_PER_BLAD != blad:
			continue
		_tekst("%s%s" % [r[0], ["", ":  brons", ":  zilver", ":  GOUD!"][m]], 17, MEDAILLES[m])
		_tekst("%d %s" % [n, r[2] if n == 1 else r[3]] if n > 0 else "Begin bij %s" % r[4], 13)
		if r[0] == "Circuit" and spel.races.beste_ronde > 0.0:
			_tekst("Snelste ronde: %s" % Races.klok(spel.races.beste_ronde), 13)
		if r[0] == "Wildwaterbaan" and spel.zwempret.snel_record > 0:
			_tekst("De Broekverliezer: %d km/u" % spel.zwempret.snel_record, 13)
	var titel := "Alles goud! Je bent de held van Turbo Stad" if goud == alle.size() else "Titel: %s" % TITELS[mini(hoogste / 3, TITELS.size() - 1)]
	_tekst(titel, 18, Color(0.78, 0.6, 1.0))
	_tekst("Brons vanaf %d, zilver vanaf %d, goud vanaf %d" % BRONS_ZILVER_GOUD, 14, Color(0.65, 0.72, 0.85))
	_knop("Meer records (%d van %d)" % [blad + 1, bladen], _blad_scores.bind((blad + 1) % bladen))
	_knop("Terug", _blad_begin)


## [naam, record, enkelvoud, meervoud, waar je begint]
func scores() -> Array:
	return [["Ambulance", spel.ambulancedienst.record, "patiënt in één dienst", "patiënten in één dienst", "Dokter Prik (ziekenhuis)"],
		["Politie", spel.politiedienst.record, "boef in één dienst", "boeven in één dienst", "Inspecteur Snor (bureau)"],
		["Vuilniswagen", spel.vuilnisdienst.record, "ronde in één dienst", "rondes in één dienst", "Fred Stank (F op de kaart)"],
		["Taxi", spel.taxidienst.record, "passagier in één dienst", "passagiers in één dienst", "Taxi Toon (X op de kaart)"],
		["Shitea", spel.bezorgdienst.record, "meubel in één dienst", "meubels in één dienst", "Jan Doos (J op de kaart)"],
		["Bus", spel.busdienst.record, "halte in één dienst", "haltes in één dienst", "Buschauffeur Bertus (1 op de kaart)"],
		["Trein", spel.treindienst.record, "station in één dienst", "stations in één dienst", "Machinist Truus (N op de kaart)"],
		["Dierentuin", spel.dierendienst.record, "dier in één dienst", "dieren in één dienst", "Oppasser Zoë (O op de kaart)"],
		["Circuit", spel.races.record, "race gewonnen", "races gewonnen", "Racebaas Vera (Q op de kaart)"],
		["Schiettent", spel.attracties.schiet_record, "eend in één beurt", "eenden in één beurt", "de kermis (R op de kaart)"],
		["Spookhuis", spel.spook.record, "spook bang in één rit", "spoken bang in één rit", "de kermis (R op de kaart)"],
		["Wildwaterbaan", spel.zwempret.eend_record, "badeendje in één keer", "badeendjes in één keer", "het zwembad (L op de kaart)"],
		["Duikplank", floori(spel.zwempret.duik_record), "punt van de jury", "punten van de jury", "het zwembad (L op de kaart)"],
		["Vissen", spel.kamperen.gevangen.size(), "soort gevangen", "soorten gevangen", "de camping (Δ op de kaart)"],
		["Skiën", spel.skien.races, "keer gewonnen van Oma", "keer gewonnen van Oma", "De Blauwe Bil (S in Brrrland)"],
		["De grote optocht", spel.optocht.record, "blij mens (record)", "blije mensen (record)", "burgemeester Bitterbal op het Knalplein (★)"],
		["De Hobbelslak", spel.treintje.record, "passagier heel afgeleverd", "passagiers heel afgeleverd", "het treintje (S op de kaart)"],
		["De frikandellenroof", spel.hondenles.zaak.keer, "keer alles terug", "keer alles terug", "Frituur-Frans (City Platzak, E)"],
		["Hondenschool", spel.hondenles.meeste(), "botje (van de 9)", "botjes (van de 9)", "Juf Kluif (D op de kaart)"],
		["De ontsnapping", spel.ontsnapping.keer, "keer de bende gevangen", "keer de bende gevangen", "Cipier Sloot (gevangenis, C)"],
		["De treinroof", spel.treinroof.keer, "keer het goud gered", "keer het goud gered", "Machinist Stoom (halte Kermis, S)"],
		["Oud en nieuw", spel.oudjaar.shows, "show met alle lonten", "shows met alle lonten", "Karel Knal (★ op de kaart)"],
		["Oliebollen eten", spel.oudjaar.zeges, "wedstrijd gewonnen", "wedstrijden gewonnen", "Ollie op het Knalplein (★)"],
		["Kamelenrace", spel.kamelen.races, "race gewonnen", "races gewonnen", "Kamelen-Kamiel (K in Zandbak)"],
		["Schat van Toetanjaap", spel.piramide.gehaald, "keer gevonden", "keer gevonden", "De piramide (P in Zandbak)"],
		["Glibberrace", spel.slee.races, "race gewonnen", "races gewonnen", "Slee-Sjaan (G in Brrrland)"],
		["Sneeuwballen", spel.sneeuwballen.record * 3, "punt", "punten", "Bibber-Bas (S in Brrrland)"],
		["Huisdier", spel.huisdier.kracht.beet, "agent beetgenomen", "agenten beetgenomen", "het asiel (♥ op de kaart)"],
		["Hondenshow", spel.optreden.record, "show gewonnen", "shows gewonnen", "Omroeper Kees (Y op de kaart)"],
		["Achtbaan", spel.achtrit.ritten, "rit overleefd", "ritten overleefd", "De Maagomkeerder (U op de kaart)"],
		["Haven", spel.havendienst.record, "container in één dienst", "containers in één dienst", "Havenmeester Hijs (M op de kaart)"],
		["Schatten", spel.schatjacht.keer, "schat opgegraven", "schatten opgegraven", "Kapitein Houtje (? op de kaart)"],
		["De Vette Hap", spel.kraam.geholpen, "blije klant", "blije klanten", "Tante Bep (Ψ op de kaart)"],
		["Zeepkistenrace", spel.zeepkist.races, "race gewonnen", "races gewonnen", "Monteur Moer (# op de kaart)"],
		["Boomhut", spel.boomhut.ritten, "keer van de glijbaan", "keer van de glijbaan", "Opa Spijker (♣ op de kaart)"],
		["De Gouden Kokosnoot" if spel.tempel.gehaald else "???", int(spel.tempel.gehaald), "geheim ontdekt", "geheimen ontdekt", "Zeggen we niet"],
		["Brandweer", spel.hulp.dienst.record, "brand geblust", "branden geblust", "het gele bed (kazerne)"]]


## 0 = geen, 1 = brons, 2 = zilver, 3 = goud.
static func medaille(n: int) -> int:
	return BRONS_ZILVER_GOUD.filter(func(vanaf): return n >= vanaf).size()


## Twee knoppen naast elkaar: [[tekst, actie], ...]. Anders past het niet op het scherm.
func _naast(knoppen: Array) -> void:
	var rij := HBoxContainer.new()
	rij.add_theme_constant_override("separation", 9)
	_ouder.add_child(rij)
	var oud := _ouder
	_ouder = rij
	for k: Array in knoppen:
		_knop(k[0], k[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ouder = oud


## Hoe heet hij, hoe goed zijn jullie bevriend, en wie gaat er mee?
func _blad_huisdier(id := "") -> void:
	var h := spel.huisdier
	if h.lijst.is_empty():
		_nieuw_blad("Huisdier", _blad_begin)
		_tekst("Je hebt nog geen huisdier. Bij %s zoeken ze een baasje: het ♥ op de kaart." % Huisdier.WINKEL, 19)
		_knop("Terug", _blad_begin, true)
		return
	if h.van(id).is_empty():
		id = h.mee if h.mee else h.lijst[0].id
	var q := h.van(id)
	_nieuw_blad("Huisdier", _blad_begin)
	var veld := LineEdit.new()                   # zijn naam: gewoon typen
	veld.text = q.naam
	veld.max_length = 16
	veld.alignment = HORIZONTAL_ALIGNMENT_CENTER
	veld.add_theme_font_size_override("font_size", 24)
	veld.text_changed.connect(func(t: String):
		if t.strip_edges() != "":
			q.naam = t.strip_edges())
	veld.text_submitted.connect(func(_t): _blad_huisdier(id))
	_lijst.add_child(veld)
	_knop("Verzin een andere naam", func():
		q.naam = Huisdier.NAMEN.filter(func(n): return n != q.naam).pick_random()
		_blad_huisdier(id), true)
	var n := h.hartjes(id)
	_tekst("Vriendschap:  " + "♥".repeat(n) + "♡".repeat(5 - n), 19, Color(1.0, 0.5, 0.6))
	var kan := Huisdier.KUNSTJES.filter(func(k): return q.vriend >= k[0]).map(func(k): return k[2])
	_tekst("Kan: " + ", ".join(kan) if not kan.is_empty() else "Aai hem met E, dan leert hij kunstjes", 16)
	_tekst("Kracht: %s" % Dierkracht.UITLEG[Huisdier.DIEREN[id][0]], 16)
	var les := spel.hondenles
	_tekst("Hondenschool:  speuren %s  baan %s  parachute %s" % [Hondenles.teken_botjes(les.botjes(id, 0)), Hondenles.teken_botjes(les.botjes(id, 1)), Hondenles.teken_botjes(les.botjes(id, 2))] if les.totaal(id) > 0 else "Nog nooit naar de hondenschool geweest (D op de kaart)", 16)
	if h.opgegraven > 0:
		_tekst("Opgegraven: %d dingen" % h.opgegraven if h.opgegraven > 1 else "Opgegraven: 1 ding", 16)
	if spel.zit_vast():
		_tekst("Hij wacht tot je vrijkomt.", 16)
	elif h.mee == id:
		_knop("Thuis laten", func():
			h.neem_mee("")
			_blad_huisdier(id))
	else:
		_knop("Meenemen", func():
			h.neem_mee(id)
			_blad_huisdier(id))
	if h.lijst.size() > 1:
		_knop("Volgend huisdier (%d)" % h.lijst.size(), _blad_huisdier.bind(h.lijst[(h.lijst.find(q) + 1) % h.lijst.size()].id))
	_knop("Terug", _blad_begin)


func _blad_team() -> void:
	_nieuw_blad("Mijn team", _blad_begin)
	var eerste := true
	for id: String in Team.LEDEN:
		var vrij := spel.team.vrij.has(id)
		var b := _knop(("● " if id == spel.team.wie else "") + (spel.team.naam(id) if vrij else "???"), _blad_lid.bind(id), eerste)
		if not vrij:
			b.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
		eerste = false
	_knop("Terug", _blad_begin)


func _blad_lid(id: String) -> void:
	var kan := not spel.team.vrij.has(id)          # is er boven "Terug" iets te kiezen?
	if not spel.team.vrij.has(id):
		_nieuw_blad("???", _blad_team)
		for m in spel.missies.lijst:
			if m.poppetje == id:
				_tekst("Speel eerst de missie \"%s\"." % m.naam, 19)
				_knop("Naar de missie", _blad_missie.bind(m), true)
	else:
		_nieuw_blad(spel.team.naam(id), _blad_team)
		_tekst(Team.LEDEN[id].talent, 19)
		var huis := spel.bezit.huis_van(id)
		_tekst("Woont in: %s" % huis.naam if huis else "Heeft nog geen huis (W op de kaart)", 17, Color(0.65, 0.85, 1.0))
		if id == spel.team.wie:
			_tekst("Hiermee speel je nu.", 17, Color(0.6, 0.95, 0.6))
		else:
			var sterren := spel.politie.sterren() > 0
			var bezig: bool = spel.missies.actief != null and (spel.missies.actief.wie != "" or spel.missies.actief.heel_team)
			var vast := spel.zit_vast()
			sterren = sterren or bezig or vast
			var b := _knop("Eerst vrijkomen" if vast else "Eerst de missie afmaken" if bezig else "Eerst de politie kwijtraken" if sterren else "Speel met dit poppetje", func():
				sluit()
				spel.wissel_poppetje(id), not sterren)
			b.disabled = sterren
			kan = not sterren
	_knop("Terug", _blad_team, not kan)


func _tekst(tekst: String, grootte: int, kleur := Color.WHITE) -> void:
	var l := Label.new()
	l.text = Instellingen.tekst(tekst)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", grootte)
	l.add_theme_color_override("font_color", kleur)
	(_ouder if _ouder else _lijst).add_child(l)


func _knop(tekst: String, actie: Callable, eerste := false) -> Button:
	var b := Button.new()
	b.text = tekst
	b.add_theme_font_size_override("font_size", 20)
	b.custom_minimum_size.y = 42.0
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if actie.is_valid():
		b.pressed.connect(actie)
	_ouder.add_child(b)
	if eerste:
		(func(): if is_instance_valid(b) and b.is_inside_tree(): b.grab_focus()).call_deferred()
	return b
