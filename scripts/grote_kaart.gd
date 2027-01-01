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
	_teken_letters(hoek, schaal)
	if spel.te_voet and VerreLanden.van(spel.auto.pos) == land:
		Minikaart.teken_letter(self, hoek + spel.auto.pos * schaal, "A", spel.auto.kleur.darkened(0.1))
	_teken_missie(hoek, schaal)
	Minikaart.teken_pijl(self, hoek + spel.speler_pos() * schaal, spel.speler.hoek if spel.te_voet else spel.auto.hoek, 12.0)
	_teken_uitleg("Turbo Stad", _vakken())


## Alles wat thuis op de kaart staat, per groep: [letter, kleur, naam, plekken (m), stukje opzij (pixels)].
## Iets nieuws op de kaart? Dan is hier een regel genoeg: de uitleg links deelt zichzelf in.
func _vakken() -> Array:
	var winkels := []
	for w in spel.winkels.winkels:
		if w.soort == Winkels.Soort.PIRAMIDE or w.soort in [Winkels.Soort.VLIEGZAAK, Winkels.Soort.BOTENZAAK, Winkels.Soort.TICKETS]:
			continue                               # ligt in Zandbak, of staat al bij de V en de H
		if w.soort == Winkels.Soort.HUIS:
			continue                               # die tekent _teken_letters zelf, in hun eigen kleur
		var naam: String = "Huis om in te breken" if w.soort == Winkels.Soort.INBRAAK else "Asiel" if w.soort == Winkels.Soort.ASIEL else w.naam
		var oud := winkels.filter(func(r): return r[2] == naam)
		if oud.is_empty():
			winkels.append([w.letter, w.kleur, naam, [w.pos]])
		else:
			oud[0][3].append(w.pos)
	var bureaus := spel.bureaus.lijst.filter(func(b): return VerreLanden.van(b.pos) == VerreLanden.Land.THUIS).map(func(b): return b.pos)
	if spel.gebouwen.winkelcentrum:
		winkels.push_front(["P", Color(0.9, 0.2, 0.35), "City Platzak", [spel.gebouwen.winkelcentrum.pos]])
	return [
		["Jij", [["pijl", Color.WHITE, "Hier ben jij", []], ["A", spel.auto.kleur.darkened(0.1), "Jouw auto", []],
			["W", Bezit.TE_KOOP_KLEUR, "Huis te koop", []], ["W", Bezit.EIGEN_KLEUR, "Jouw huis", []], ["W", Bezit.TEAM_KLEUR, "Huis van je team", []]]],
		["Reizen", [["halte", Buslijn.KLEUR, "Bushalte", []],
			["T", Color(0.75, 0.5, 0.0), "Treinstation", spel.spoor.stations.map(func(s): return spel.spoor.pos(s.s))],
			["S", Treintje.LETTER, "Hobbelslak", spel.treintje.stations.map(func(s): return s.perron), Vector2(0, 15)],
			["H", Color(0.1, 0.25, 0.5), "Steiger met boten", spel.gebouwen.steigers.map(func(s): return s.eind)],
			["V", Color(0.1, 0.45, 0.55), "Vliegveld", [Vliegveld.TERMINAL], Vector2(0, -15)]]],
		["Gebouwen", [["B", Color(0.15, 0.3, 0.8), "Politiebureau", bureaus], ["C", Color(0.3, 0.3, 0.33), "Gevangenis", [Gevangenis.MIDDEN]],
			["Z", Color(0.8, 0.1, 0.15), "Ziekenhuis", [spel.gezond.ziekenhuis_pos]], ["K", Color(0.75, 0.25, 0.05), "Brandweerkazerne", [Kazerne.MIDDEN]]]],
		["Werk", [["F", FRED, "Fred (vuilnis)", [spel.vuilnisdienst.baas.plek[0]]], ["X", TAXI, "Toon (taxi)", [spel.taxidienst.baas.plek[0]]],
			["M", HAVEN, "Hijs (haven)", [Haven.HELI]], ["J", JAN, "Jan Doos (bezorgen)", [spel.bezorgdienst.baas.plek[0]], Vector2(-6, 15)],
			["1", Buslijn.KLEUR, "Bertus (bus)", [spel.busdienst.baas.plek[0]]], ["N", TRUUS, "Truus (trein)", [spel.treindienst.baas.sta], Vector2(0, 14)]]],
		["Winkels", winkels],
		["Uitjes", [["R", Kermis.LETTER, "Kermis", [Kermis.MIDDEN]], ["U", Achtbaan.LETTER, "Achtbaan", [Achtbaan.MIDDEN]],
			["L", Zwembad.LETTER, "Zwembad", [Zwembad.MIDDEN]], ["O", Dierentuin.LETTER, "Dierentuin", [Dierentuin.MIDDEN]],
			["Q", Circuit.LETTER, "Circuit", [Circuit.MIDDEN]], ["Δ", Camping.LETTER, "Camping", [Camping.MIDDEN]],
			["★", Knalplein.LETTER, "Knalplein", [Knalplein.MIDDEN]], ["Y", Hondenshow.LETTER, "Hondenshow", [Hondenshow.MIDDEN]],
			["D", Hondenschool.LETTER, "Hondenschool", [Hondenschool.MIDDEN]], ["E", Color(0.75, 0.4, 0.1), "Frituur-Frans", [spel.hondenles.zaak.baas.sta]],
			["?", Schatjacht.LETTER, "Kapitein Houtje", [spel.schatjacht.baas.sta], Vector2(0, -14)],
			["♣", Boomhut.LETTER, "Boomhut (Opa Spijker)", [Boomhut.MIDDEN], Vector2(-12, 0)],
			["#", Zeepkist.LETTER, "Zeepkistenrace", [Zeepkist.MIDDEN]],
			["Ψ", Kraam.LETTER, "De Vette Hap", [Kraam.MIDDEN]]]]]


func _teken_letters(hoek: Vector2, schaal: float) -> void:
	for w in spel.winkels.winkels:
		if w.soort == Winkels.Soort.HUIS and VerreLanden.van(w.pos) == VerreLanden.Land.THUIS:
			Minikaart.teken_letter(self, hoek + w.pos * schaal, w.letter, w.kleur)
	for vak: Array in _vakken():
		for r: Array in vak[1]:
			for p: Vector2 in r[3]:
				Minikaart.teken_letter(self, hoek + p * schaal + (r[4] if r.size() > 4 else Vector2.ZERO), r[0], r[1])


## De uitleg links: groepen onder elkaar in twee kolommen. De regels worden vanzelf lager als er meer bij komen.
func _teken_uitleg(titel: String, vakken: Array) -> void:
	_tekst(Vector2(24, 48), titel, 32)
	_tekst(Vector2(24, size.y - 18), Instellingen.tekst("M = sluiten"), 17)
	const KOP := 1.35                              # een kopje is zoveel regels hoog, met de witregel erboven
	var hoog := 0.0
	for vak: Array in vakken:
		hoog += KOP + vak[1].size()
	# Waar begint de tweede kolom? Zo dat de langste kolom zo kort mogelijk is.
	var knip := vakken.size()
	var langst := hoog
	var links := 0.0
	for i in vakken.size():
		links += KOP + vakken[i][1].size()
		if maxf(links, hoog - links) < langst and vakken.size() > 1:
			langst = maxf(links, hoog - links)
			knip = i + 1
	var regel := minf(27.0, (size.y - 120.0) / langst)
	var groot := clampi(int(regel * 0.68), 11, 17)
	var y := 72.0
	var x := 24.0
	for i in vakken.size():
		if i == knip:
			x = 222.0
			y = 72.0
		_tekst(Vector2(x, y + regel), vakken[i][0], groot, false, 185.0, Color(1.0, 0.85, 0.4))
		y += regel * KOP
		for r: Array in vakken[i][1]:
			var m := Vector2(x + 10, y + regel * 0.5)
			if r[0] == "pijl":
				Minikaart.teken_pijl(self, m, 0.0, 9.0)
			elif r[0] == "halte":
				draw_circle(m, 5.0, Color.WHITE)
				draw_circle(m, 3.8, r[1])
			else:
				Minikaart.teken_letter(self, m, r[0], r[1])
			_tekst(m + Vector2(17, groot * 0.36), r[2], groot, false, 158.0)
			y += regel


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
	var uitleg := [["pijl", Color.WHITE, "Hier ben jij"], ["A", spel.auto.kleur.darkened(0.1), "Jouw auto"], ["V", Color(0.1, 0.45, 0.55), "Vliegveld (naar huis)"]]
	if land == VerreLanden.Land.BRRRLAND:
		Minikaart.teken_letter(self, hoek + (Skipiste.plek(Skipiste.LIFT_IN) - o) * schaal, "S", Skipiste.LETTER)
		uitleg += [["S", Skipiste.LETTER, "Skipiste"], ["G", Sledebaan.LETTER, "Glibberrace met slee"]]
		Minikaart.teken_letter(self, hoek + (Sledebaan.plek(Sledebaan.BAAS) - o) * schaal, "G", Sledebaan.LETTER)
	else:
		for q: Array in [["K", Kamelenbaan.plek(Kamelenbaan.BAAS), Kamelenbaan.LETTER, "Kamelenrace"], ["P", Kamelenbaan.voor_de_poort(), Piramide.KLEUR, "Piramide"]]:
			Minikaart.teken_letter(self, hoek + (q[1] - o) * schaal, q[0], q[2])
			uitleg.append([q[0], q[2], q[3]])
	if spel.te_voet and VerreLanden.van(spel.auto.pos) == land:
		Minikaart.teken_letter(self, hoek + (spel.auto.pos - o) * schaal, "A", spel.auto.kleur.darkened(0.1))
	_teken_missie(hoek - o * schaal, schaal)
	Minikaart.teken_pijl(self, hoek + (spel.speler_pos() - o) * schaal, spel.speler.hoek if spel.te_voet else spel.auto.hoek, 12.0)
	_teken_uitleg(VerreLanden.NAMEN[land], [["Op de kaart", uitleg]])


## max = zo breed mag het zijn: past het niet, dan worden de letters kleiner.
func _tekst(p: Vector2, tekst: String, grootte: int, midden := false, max_breed := INF, kleur := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	while grootte > 9 and font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, grootte).x > max_breed:
		grootte -= 1
	if midden:
		p.x -= font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, grootte).x * 0.5
	draw_string_outline(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, grootte, 6, Color(0, 0, 0, 0.85))
	draw_string(font, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, grootte, kleur)
