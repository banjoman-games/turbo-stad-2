class_name GroteKaart
extends Control
## De kaart van het hele eiland (toets M). Het spel staat zolang stil.

const FRED := Color(0.85, 0.4, 0.05)
const HAVEN := Color(0.1, 0.3, 0.65)
const TAXI := Color(0.72, 0.55, 0.0)
const TRUUS := Color(0.05, 0.2, 0.6)
const JAN := Color(0.6, 0.35, 0.1)

var spel: Spel
var _hud: Hud


func start(s: Spel, hud: Hud) -> void:
	spel = s
	_hud = hud
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false


func open(aan: bool) -> void:
	visible = aan
	get_tree().paused = aan
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("kaart") or (visible and event.is_action_pressed("ui_cancel")):
		if visible or (spel.mag_sturen() and not get_tree().paused):      # niet in het startmenu
			open(not visible)
			get_viewport().set_input_as_handled()


func _draw() -> void:
	if spel == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.1, 0.18, 0.94))
	# Links blijft 405 pixels vrij voor de uitleg.
	var zij := minf(size.y - 30.0, size.x - 425.0)
	var hoek := Vector2(405.0 + (size.x - 405.0 - zij) * 0.5, (size.y - zij) * 0.5)
	var land := VerreLanden.van(spel.speler_pos())
	var schaal := zij / VerreLanden.GEBIED[land].size.x
	draw_texture_rect(_hud.kaart(land).get_texture(), Rect2(hoek, Vector2.ONE * zij), false)
	draw_rect(Rect2(hoek, Vector2.ONE * zij), Color.WHITE, false, 2.0)
	if land != VerreLanden.Land.THUIS:
		_teken_ver(land, hoek, schaal)
		return
	for h in spel.buslijn.haltes:
		draw_circle(hoek + h.pos * schaal, 4.0, Color.WHITE)
		draw_circle(hoek + h.pos * schaal, 3.0, Buslijn.KLEUR)
	for g in Gebieden.LIJST:
		_tekst(hoek + (g[1] as Vector2) * schaal, g[0], 19, true)
	if spel.geheim > 0:
		_tekst(hoek + (Eilanden.GEHEIM - Vector2(60, 0)) * schaal, Eilanden.GEHEIM_NAAM, 19, true)
	if spel.gebouwen.winkelcentrum:
		Minikaart.teken_letter(self, hoek + spel.gebouwen.winkelcentrum.pos * schaal, "P", Color(0.9, 0.2, 0.35))
	var y := 285.0
	var gehad := {}
	for w in spel.winkels.winkels:
		if w.soort == Winkels.Soort.PIRAMIDE:          # ligt in Zandbak
			continue
		if w.soort == Winkels.Soort.ASIEL:             # staat bij de tweede rij
			Minikaart.teken_letter(self, hoek + w.pos * schaal, w.letter, w.kleur)
			Minikaart.teken_letter(self, Vector2(338, 420), w.letter, w.kleur)
			_tekst(Vector2(360, 426), "Asiel", 17)
			continue
		if w.soort >= Winkels.Soort.VLIEGZAAK and not w.soort in [Winkels.Soort.GADGETS, Winkels.Soort.INBRAAK, Winkels.Soort.MEUBELS]:            # die staan bij de V en de H
			continue
		if w.soort >= Winkels.Soort.SPORTSCHOOL:
			Minikaart.teken_letter(self, hoek + w.pos * schaal, w.letter, w.kleur)
		var naam := "Huis om in te breken" if w.soort == Winkels.Soort.INBRAAK else w.naam
		if w.soort == Winkels.Soort.HUIS or gehad.has(naam):
			continue
		gehad[naam] = true
		Minikaart.teken_letter(self, Vector2(36, y), w.letter, w.kleur)
		_tekst(Vector2(60, y + 6), naam, 17)
		y += 32.0
	Minikaart.teken_letter(self, hoek + Vliegveld.TERMINAL * schaal, "V", Color(0.1, 0.45, 0.55))
	Minikaart.teken_letter(self, Vector2(36, y), "V", Color(0.1, 0.45, 0.55))
	_tekst(Vector2(60, y + 6), "Vliegveld (vliegtuig en heli kopen)", 17)
	for s in spel.gebouwen.steigers:
		Minikaart.teken_letter(self, hoek + s.eind * schaal, "H", Color(0.1, 0.25, 0.5))
	Minikaart.teken_letter(self, Vector2(36, y + 32), "H", Color(0.1, 0.25, 0.5))
	_tekst(Vector2(60, y + 38), "Steiger met boten (te koop in de haven)", 17)
	for s in spel.spoor.stations:
		Minikaart.teken_letter(self, hoek + spel.spoor.pos(s.s) * schaal, "T", Color(0.75, 0.5, 0.0))
	Minikaart.teken_letter(self, Vector2(36, y + 64), "T", Color(0.75, 0.5, 0.0))
	_tekst(Vector2(60, y + 70), "Treinstation", 17)
	Minikaart.teken_letter(self, Vector2(36, y + 96), "W", Bezit.TE_KOOP_KLEUR)
	_tekst(Vector2(60, y + 102), "Huis te koop (groen: van jou, blauw: van je team)", 17)
	Minikaart.teken_letter(self, hoek + spel.gezond.ziekenhuis_pos * schaal, "Z", Color(0.8, 0.1, 0.15))
	Minikaart.teken_letter(self, hoek + Gevangenis.MIDDEN * schaal, "C", Color(0.3, 0.3, 0.33))
	for b in spel.bureaus.lijst:
		if VerreLanden.van(b.pos) == VerreLanden.Land.THUIS:
			Minikaart.teken_letter(self, hoek + b.pos * schaal, "B", Color(0.15, 0.3, 0.8))
	if spel.te_voet and VerreLanden.van(spel.auto.pos) == land:
		Minikaart.teken_letter(self, hoek + spel.auto.pos * schaal, "A", spel.auto.kleur.darkened(0.1))
	_teken_missie(hoek, schaal)
	Minikaart.teken_pijl(self, hoek + spel.speler_pos() * schaal, spel.speler.hoek if spel.te_voet else spel.auto.hoek, 12.0)
	# Uitleg links
	_tekst(Vector2(24, 60), "Turbo Stad", 34)
	Minikaart.teken_pijl(self, Vector2(36, 110), 0.0, 10.0)
	_tekst(Vector2(60, 116), "Hier ben jij", 17)
	Minikaart.teken_letter(self, Vector2(36, 145), "P", Color(0.9, 0.2, 0.35))
	_tekst(Vector2(60, 151), "City Platzak", 17)
	Minikaart.teken_letter(self, Vector2(36, 180), "A", spel.auto.kleur.darkened(0.1))
	_tekst(Vector2(60, 186), "Jouw auto", 17)
	draw_circle(Vector2(36, 215), 5.0, Color.WHITE)
	draw_circle(Vector2(36, 215), 3.8, Buslijn.KLEUR)
	_tekst(Vector2(60, 221), "Bushalte", 17)
	Minikaart.teken_letter(self, Vector2(36, 250), "B", Color(0.15, 0.3, 0.8))
	_tekst(Vector2(60, 256), "Politiebureau", 17)
	Minikaart.teken_letter(self, Vector2(200, 250), "Z", Color(0.8, 0.1, 0.15))
	_tekst(Vector2(224, 256), "Ziekenhuis", 17)
	Minikaart.teken_letter(self, Vector2(200, 145), "K", Color(0.75, 0.25, 0.05))
	_tekst(Vector2(224, 151), "Brandweerkazerne", 17)
	Minikaart.teken_letter(self, hoek + Kazerne.MIDDEN * schaal, "K", Color(0.75, 0.25, 0.05))
	Minikaart.teken_letter(self, Vector2(200, 180), "F", FRED)
	_tekst(Vector2(224, 186), "Fred (vuilnisdienst)", 17)
	Minikaart.teken_letter(self, hoek + spel.vuilnisdienst.baas.plek[0] * schaal, "F", FRED)
	Minikaart.teken_letter(self, Vector2(350, 420), "S", Treintje.LETTER)
	_tekst(Vector2(374, 426), "Hobbelslak (treintje)", 17)
	for st in spel.treintje.stations:
		Minikaart.teken_letter(self, hoek + st.perron * schaal + Vector2(0, 15), "S", Treintje.LETTER)
	Minikaart.teken_letter(self, Vector2(200, 420), "O", Dierentuin.LETTER)
	_tekst(Vector2(224, 426), "Dierentuin", 17)
	Minikaart.teken_letter(self, hoek + Dierentuin.MIDDEN * schaal, "O", Dierentuin.LETTER)
	Minikaart.teken_letter(self, Vector2(320, 509), "U", Achtbaan.LETTER)
	_tekst(Vector2(344, 515), "Achtbaan", 17)
	Minikaart.teken_letter(self, hoek + Achtbaan.MIDDEN * schaal, "U", Achtbaan.LETTER)
	Minikaart.teken_letter(self, Vector2(200, 606), "Δ", Camping.LETTER)
	_tekst(Vector2(224, 612), "Camping", 17)
	Minikaart.teken_letter(self, hoek + Camping.MIDDEN * schaal, "Δ", Camping.LETTER)
	Minikaart.teken_letter(self, Vector2(320, 606), "★", Knalplein.LETTER)
	_tekst(Vector2(344, 612), "Knalplein", 17)
	Minikaart.teken_letter(self, hoek + Knalplein.MIDDEN * schaal, "★", Knalplein.LETTER)
	Minikaart.teken_letter(self, Vector2(340, 638), "E", Color(0.75, 0.4, 0.1))
	_tekst(Vector2(364, 644), "Frans", 17)
	Minikaart.teken_letter(self, hoek + spel.hondenles.zaak.baas.sta * schaal, "E", Color(0.75, 0.4, 0.1))
	Minikaart.teken_letter(self, Vector2(200, 638), "D", Hondenschool.LETTER)
	_tekst(Vector2(224, 644), "Hondenschool", 17)
	Minikaart.teken_letter(self, hoek + Hondenschool.MIDDEN * schaal, "D", Hondenschool.LETTER)
	Minikaart.teken_letter(self, Vector2(350, 250), "Y", Hondenshow.LETTER)
	_tekst(Vector2(374, 256), "Hondenshow", 17)
	Minikaart.teken_letter(self, hoek + Hondenshow.MIDDEN * schaal, "Y", Hondenshow.LETTER)
	Minikaart.teken_letter(self, Vector2(200, 509), "L", Zwembad.LETTER)
	_tekst(Vector2(224, 515), "Zwembad", 17)
	Minikaart.teken_letter(self, hoek + Zwembad.MIDDEN * schaal, "L", Zwembad.LETTER)
	Minikaart.teken_letter(self, Vector2(400, 78), "Q", Circuit.LETTER)
	_tekst(Vector2(424, 84), "Circuit", 17)
	Minikaart.teken_letter(self, hoek + Circuit.MIDDEN * schaal, "Q", Circuit.LETTER)
	Minikaart.teken_letter(self, Vector2(200, 78), "R", Kermis.LETTER)
	_tekst(Vector2(224, 84), "Kermis", 17)
	Minikaart.teken_letter(self, hoek + Kermis.MIDDEN * schaal, "R", Kermis.LETTER)
	Minikaart.teken_letter(self, Vector2(200, 110), "X", TAXI)
	_tekst(Vector2(224, 116), "Taxi Toon (taxidienst)", 17)
	Minikaart.teken_letter(self, hoek + spel.taxidienst.baas.plek[0] * schaal, "X", TAXI)
	Minikaart.teken_letter(self, Vector2(200, 285), "M", HAVEN)
	_tekst(Vector2(224, 291), "Hijs (havendienst)", 17)
	Minikaart.teken_letter(self, hoek + Haven.HELI * schaal, "M", HAVEN)
	Minikaart.teken_letter(self, Vector2(200, 320), "J", JAN)
	_tekst(Vector2(224, 326), "Jan Doos (bezorgdienst)", 17)
	Minikaart.teken_letter(self, hoek + spel.bezorgdienst.baas.plek[0] * schaal + Vector2(-6, 15), "J", JAN)
	Minikaart.teken_letter(self, Vector2(200, 355), "N", TRUUS)
	_tekst(Vector2(224, 361), "Truus (treindienst)", 17)
	Minikaart.teken_letter(self, hoek + spel.treindienst.baas.sta * schaal + Vector2(0, 14), "N", TRUUS)
	Minikaart.teken_letter(self, Vector2(200, 390), "1", Buslijn.KLEUR)
	_tekst(Vector2(224, 396), "Bertus (busdienst)", 17)
	Minikaart.teken_letter(self, hoek + spel.busdienst.baas.plek[0] * schaal, "1", Buslijn.KLEUR)
	Minikaart.teken_letter(self, Vector2(200, 215), "C", Color(0.3, 0.3, 0.33))
	_tekst(Vector2(224, 221), "Gevangenis (cel)", 17)
	_tekst(Vector2(24, size.y - 30), Instellingen.tekst("M = sluiten"), 17)


## De route en het doel van de missie.
func _teken_missie(hoek: Vector2, schaal: float) -> void:
	var lijn := PackedVector2Array()
	for p in spel.missies.route:
		lijn.append(hoek + p * schaal)
	if lijn.size() > 1:
		draw_polyline(lijn, Color(0.75, 0.2, 1.0), 4.0)
	if spel.missies.actief and spel.missies.wijs() != Vector2.INF:
		Minikaart.teken_letter(self, hoek + spel.missies.wijs() * schaal, "!", Color(0.85, 0.6, 0.0))


func _teken_ver(land: int, hoek: Vector2, schaal: float) -> void:
	var o := VerreLanden.GEBIED[land].position
	for q in [[VerreLanden.DORP, 85.0], [VerreLanden.BERG, 0.0], [VerreLanden.MEER, -45.0], [VerreLanden.TERMINAL, -135.0]]:
		var p := VerreLanden.plek(land, q[0])
		_tekst(hoek + (p + Vector2(0, q[1]) - o) * schaal, VerreLanden.naam(p), 19, true)
	Minikaart.teken_letter(self, hoek + (VerreLanden.balie(land) - o) * schaal, "V", Color(0.1, 0.45, 0.55))
	if land == VerreLanden.Land.BRRRLAND:
		Minikaart.teken_letter(self, hoek + (Skipiste.plek(Skipiste.LIFT_IN) - o) * schaal, "S", Skipiste.LETTER)
		Minikaart.teken_letter(self, Vector2(36, 180), "S", Skipiste.LETTER)
		_tekst(Vector2(60, 186), "Skipiste en sneeuwballen", 17)
		Minikaart.teken_letter(self, hoek + (Sledebaan.plek(Sledebaan.BAAS) - o) * schaal, "G", Sledebaan.LETTER)
		Minikaart.teken_letter(self, Vector2(36, 210), "G", Sledebaan.LETTER)
		_tekst(Vector2(60, 216), "Glibberrace met de slee", 17)
	else:
		for q: Array in [["K", Kamelenbaan.plek(Kamelenbaan.BAAS), Kamelenbaan.LETTER, "Kamelenrace", 180.0], ["P", Kamelenbaan.voor_de_poort(), Piramide.KLEUR, "Piramide met de schat", 210.0]]:
			Minikaart.teken_letter(self, hoek + (q[1] - o) * schaal, q[0], q[2])
			Minikaart.teken_letter(self, Vector2(36, q[4]), q[0], q[2])
			_tekst(Vector2(60, q[4] + 6), q[3], 17)
	if spel.te_voet and VerreLanden.van(spel.auto.pos) == land:
		Minikaart.teken_letter(self, hoek + (spel.auto.pos - o) * schaal, "A", spel.auto.kleur.darkened(0.1))
	_teken_missie(hoek - o * schaal, schaal)
	Minikaart.teken_pijl(self, hoek + (spel.speler_pos() - o) * schaal, spel.speler.hoek if spel.te_voet else spel.auto.hoek, 12.0)
	_tekst(Vector2(24, 60), VerreLanden.NAMEN[land], 34)
	Minikaart.teken_pijl(self, Vector2(36, 110), 0.0, 10.0)
	_tekst(Vector2(60, 116), "Hier ben jij", 17)
	Minikaart.teken_letter(self, Vector2(36, 145), "V", Color(0.1, 0.45, 0.55))
	_tekst(Vector2(60, 151), "Vliegveld (terug naar huis)", 17)
	_tekst(Vector2(24, size.y - 30), Instellingen.tekst("M = sluiten"), 17)


func _tekst(p: Vector2, tekst: String, grootte: int, midden := false) -> void:
	var font := ThemeDB.fallback_font
	if midden:
		p.x -= font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, grootte).x * 0.5
	draw_string_outline(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, grootte, 6, Color(0, 0, 0, 0.85))
	draw_string(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, grootte)
