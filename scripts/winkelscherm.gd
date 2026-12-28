class_name Winkelscherm
extends CanvasLayer
## In de winkel: links een draaiend poppetje als voorbeeld, rechts wat je kunt kiezen.
## Passen is gratis; pas als je op Kopen drukt, betaal je wat er anders is.

const HAAR := [["Bruin", Color(0.35, 0.2, 0.1)], ["Zwart", Color(0.08, 0.07, 0.07)], ["Blond", Color(0.88, 0.72, 0.35)],
	["Rood", Color(0.7, 0.22, 0.08)], ["Grijs", Color(0.65, 0.65, 0.68)], ["Blauw", Color(0.15, 0.4, 0.95)],
	["Roze", Color(0.98, 0.4, 0.7)], ["Groen", Color(0.2, 0.8, 0.3)]]
const SHIRT := [["Geel", Color(0.95, 0.75, 0.1)], ["Rood", Color(0.8, 0.15, 0.12)], ["Blauw", Color(0.15, 0.35, 0.8)],
	["Groen", Color(0.2, 0.55, 0.25)], ["Wit", Color(0.93, 0.93, 0.93)], ["Zwart", Color(0.12, 0.12, 0.14)],
	["Oranje", Color(1.0, 0.45, 0.05)], ["Paars", Color(0.5, 0.2, 0.7)], ["Turquoise", Color(0.1, 0.75, 0.7)]]
const BROEK := [["Spijkerbroek", Color(0.2, 0.3, 0.6)], ["Zwart", Color(0.1, 0.1, 0.12)], ["Beige", Color(0.72, 0.62, 0.45)],
	["Grijs", Color(0.45, 0.45, 0.48)], ["Rood", Color(0.65, 0.12, 0.12)], ["Legergroen", Color(0.3, 0.36, 0.2)]]
const LAK := [["Rood", Color(0.85, 0.12, 0.1)], ["Blauw", Color(0.15, 0.3, 0.75)], ["Wit", Color(0.92, 0.92, 0.92)],
	["Zwart", Color(0.13, 0.13, 0.15)], ["Grijs", Color(0.55, 0.58, 0.62)], ["Groen", Color(0.15, 0.5, 0.3)],
	["Oranje", Color(0.95, 0.5, 0.1)], ["Lichtblauw", Color(0.45, 0.75, 0.9)], ["Geel", Color(1.0, 0.78, 0.05)], ["Roze", Color(0.98, 0.45, 0.72)]]
const SLAAP_TOT := 8.0              ## uur
const DICHTBIJ := 40.0              ## zo dicht bij de deur moet je auto staan (m)
const PRIJS := {"haar": 65, "kapsel": 32, "shirt": 25, "broek": 60}

signal op_reis(land: int)            ## er is een ticket gekocht
signal veranderd                    ## de speler ziet er anders uit

var _uitgang: Button
var spel: Spel
var _winkel: Winkels.Winkel
var _pop := Poppetje.new()          ## het voorbeeld
var _model: Node3D                  ## het poppetje of een voertuig
var _bouwer := Autos3D.new()        ## maakt de voorbeelden van voertuigen
var _kijker := SubViewport.new()
var _titel := Label.new()
var _lijst := VBoxContainer.new()
var _koop: Button
var _leeg := Button.new()           ## staat nergens: als er niets te kopen valt
var _beeld := TextureRect.new()


func start(s: Spel) -> void:
	spel = s
	_leeg.disabled = true
	_bouwer.start(s)
	layer = 15
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	var doek := ColorRect.new()
	doek.color = Color(0.05, 0.12, 0.24, 0.85)
	add_child(doek)
	doek.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var midden := CenterContainer.new()
	add_child(midden)
	midden.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rij := HBoxContainer.new()
	rij.add_theme_constant_override("separation", 40)
	midden.add_child(rij)

	_kijker.size = Vector2i(320, 460)
	_kijker.own_world_3d = true
	_kijker.transparent_bg = true
	_kijker.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_kijker)
	var zon := DirectionalLight3D.new()
	zon.rotation_degrees = Vector3(-35, 30, 0)
	_kijker.add_child(zon)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 1.0)
	env.ambient_light_energy = 0.5
	var cam := Camera3D.new()
	cam.environment = env
	cam.fov = 38.0
	cam.position = Vector3(0, 1.15, 3.6)
	cam.rotation_degrees.x = -4.0
	_kijker.add_child(cam)
	_beeld.texture = _kijker.get_texture()
	rij.add_child(_beeld)

	var kolom := VBoxContainer.new()
	kolom.custom_minimum_size.x = 440.0
	kolom.alignment = BoxContainer.ALIGNMENT_CENTER
	kolom.add_theme_constant_override("separation", 10)
	rij.add_child(kolom)
	_titel.add_theme_font_size_override("font_size", 42)
	_titel.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	kolom.add_child(_titel)
	_lijst.add_theme_constant_override("separation", 10)
	kolom.add_child(_lijst)
	spel.winkel_in.connect(open)


func open(w: Winkels.Winkel) -> void:
	_winkel = w
	_pop = spel.team.maak(spel.team.wie)
	_pop.zet_uiterlijk(spel.speler.uiterlijk())
	_pop.hoek = PI * 0.5                    # met het gezicht naar de camera
	_kijker.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visible = true
	get_tree().paused = true
	_vul()


func sluit() -> void:
	visible = false
	_kijker.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_tree().paused = false


func _process(dt: float) -> void:
	if visible:
		_pop.hoek += dt * 0.7
		if _model is not Poppetje3D:
			_model.rotation.y -= dt * 0.7
		if _winkel.soort == Winkels.Soort.SPORTSCHOOL:       # op de loopband
			_pop.snelheid = _pop.ren_snelheid
			_pop.stap += dt * _pop.ren_snelheid


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pauze") or event.is_action_pressed("ui_cancel")):
		sluit()
		get_viewport().set_input_as_handled()


var _gadget := 0                    ## welke er bij Gekke Gerrit in beeld is
var _vol := false                  ## "Laat klaarzetten" lukte net niet

func _vul() -> void:
	_nieuw_model()
	for k in _lijst.get_children():
		_lijst.remove_child(k)
		k.queue_free()
	_titel.text = _winkel.naam
	if _vol:
		_tekst("Er is geen plek vrij voor de deur!")
	match _winkel.soort:
		Winkels.Soort.KLEDING:
			_keuze("Shirt", "shirt", SHIRT)
			_keuze("Broek", "broek", BROEK)
			_koop_knop()
		Winkels.Soort.KAPPER:
			_keuze("Kapsel", "kapsel", Poppetje.KAPSELS.map(func(n): return [n, Poppetje.KAPSELS.find(n)]))
			_keuze("Kleur", "haar", HAAR)
			_koop_knop()
		Winkels.Soort.SPORTSCHOOL:
			_tekst("Conditie: %s" % ("●".repeat(spel.speler.conditie) + "○".repeat(Winkels.MAX_CONDITIE - spel.speler.conditie)))
			_tekst("Rennen: %.0f km/u" % (spel.speler.ren_snelheid * 3.6))
			_koop = _knop("", _train)
			var prijs := Winkels.training_prijs(spel.speler.conditie)
			if spel.speler.conditie >= Winkels.MAX_CONDITIE:
				_koop.text = "Je bent al superfit!"
				_koop.disabled = true
			else:
				_koop.text = "Trainen (%s)" % Winkels.euro(prijs)
				_koop.disabled = spel.geld < prijs
		Winkels.Soort.HUIS:
			_vul_huis()
		Winkels.Soort.AUTOZAAK:
			_vul_autozaak()
		Winkels.Soort.WERKPLAATS:
			_vul_werkplaats()
		Winkels.Soort.VLIEGZAAK:
			_vul_speciaal([Auto.Soort.HELI, Auto.Soort.VLIEGTUIG], func(v): return v.vliegt)
		Winkels.Soort.BOTENZAAK:
			_vul_speciaal([Auto.Soort.BOOT], func(v): return v.vaart)
		Winkels.Soort.TICKETS:
			_vul_tickets()
		Winkels.Soort.GADGETS:
			_vul_gadgets()
	_tekst("Je hebt %s" % Winkels.euro(spel.geld))
	_uitgang = _knop("Klaar", sluit)
	_kies_knop.call_deferred()


func _kies_knop() -> void:
	var knop := _uitgang if _koop.disabled or not _koop.is_inside_tree() else _koop
	if knop.is_inside_tree():
		knop.grab_focus()


func _exit_tree() -> void:
	_bouwer.free()
	_leeg.free()


# ---------------------------------------------------------------- huizen en voertuigen

func _vul_huis() -> void:
	var b := spel.bezit
	var wie := spel.team.wie
	if b.verkocht(_winkel) and not b.van_mij(_winkel):
		_tekst("Hier woont %s.\n\"Kom erin! Koffie?\"" % spel.team.naam(b.huizen[_winkel.id]))
		_koop = _leeg
		_vul_garage()
		return
	if not b.van_mij(_winkel):
		_tekst("Dit huis is te koop!")
		var al := b.huis_van(wie)
		if al:
			_tekst("%s woont al in\n%s.\nVerkoop dat eerst, of kom terug\nmet een ander poppetje." % [spel.team.naam(wie), al.naam])
			_koop = _leeg
			return
		_tekst("Garage voor %d auto's" % _winkel.garage if _winkel.garage != 1 else "Garage voor 1 auto")
		_koop_voor(_winkel.prijs, func(): return b.koop_huis(_winkel))
		return
	if spel.politie.sterren() > 0:
		_tekst("Snel, iets anders aantrekken!")
		_koop = _knop("Omkleden (gratis)", func():
			for keuze: Array in [["shirt", SHIRT], ["broek", BROEK]]:
				var anders: Array = keuze[1].filter(func(k): return not _gelijk(k[1], _pop.get(keuze[0])))
				_pop.set(keuze[0], anders.pick_random()[1])
			spel.speler.zet_uiterlijk(_pop.uiterlijk())
			veranderd.emit()
			spel.politie.vermomd(2)
			_vul())
		return
	_tekst("Welkom thuis!  Garage: %d van de %d plekken bezet" % [b.bezet(), b.plekken()])
	_koop = _knop("Slapen tot %d uur" % SLAAP_TOT, func():
		if spel.klimaat.uur >= SLAAP_TOT:
			spel.klimaat.dag += 1
		spel.klimaat.uur = SLAAP_TOT
		spel.gezond.beter()
		spel.melding.emit("Goedemorgen!")
		sluit())
	_vul_garage()
	var terug := roundi(_winkel.prijs * Bezit.HUIS_TERUG)
	var zeker := [false]
	var weg: Array[Button] = [null]
	weg[0] = _knop("Verhuizen: dit huis verkopen (%s)" % Winkels.euro(terug) if b.kan_weg(_winkel) else "Verkopen kan niet: de garage staat vol", func():
		if zeker[0]:
			b.verkoop_huis(_winkel)
			_vul()
		zeker[0] = true
		if is_instance_valid(weg[0]):
			weg[0].text = "Zeker weten? Druk nog een keer")
	weg[0].disabled = not b.kan_weg(_winkel)


## De garages zijn van het hele team: bij elk huis kun je een voertuig klaar laten zetten.
func _vul_garage() -> void:
	var b := spel.bezit
	var a := spel.auto
	if not b.voertuigen.has(a) and not (a.vliegt or a.vaart) and a.pos.distance_to(_winkel.pos) < DICHTBIJ:
		var kosten := roundi(Bezit.prijs(a) * Bezit.PAPIEREN)
		var knop := _knop("Zet deze %s op mijn naam (%s)" % [a.naam(), Winkels.euro(kosten)], func():
			if b.past(a) and spel.betaal(kosten):
				b.neem(a)
			_vul())
		if not b.past(a):
			knop.text = "Je garage is vol"
		knop.disabled = not b.past(a) or spel.geld < kosten
	var lijst := b.voertuigen.filter(func(v): return not (v.vliegt or v.vaart))
	if not lijst.is_empty() and not _winkel.parkeer.is_empty():
		_kies_eigen(lijst, {"Laat klaarzetten": _zet_klaar})


const FOLDER := ["Weer lekker naar huis.", "Sneeuw, iglo's en een spekglad meer.", "Zand, zon, piramides en nog meer zand."]

## Tickets naar de verre landen. De terugreis is gratis.
func _vul_tickets() -> void:
	_koop = _leeg
	var hier := spel.klimaat.land
	if spel.missies.actief:
		_tekst("Je bent nog met een missie bezig.\nMaak die eerst af, of stop ermee (T).")
		return
	_tekst("\"Welkom! Beenruimte kost extra.\"")
	for land in VerreLanden.NAMEN.size():
		if land == hier:
			continue
		var prijs := 0 if land == VerreLanden.Land.THUIS else VerreLanden.TICKET
		_tekst(FOLDER[land])
		var knop := _knop("%s  (%s)" % [VerreLanden.NAMEN[land], "gratis terugreis" if prijs == 0 else Winkels.euro(prijs)], func():
			if prijs == 0 or spel.betaal(prijs):
				sluit()
				op_reis.emit(land))
		knop.disabled = spel.geld < prijs
		if _koop == _leeg and not knop.disabled:
			_koop = knop


## Bladeren door de gadgets van Gekke Gerrit.
func _vul_gadgets() -> void:
	var g := spel.gadgets
	var ids := Gadgets.LIJST.keys()
	var uitleg := _tekst("")
	uitleg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	uitleg.custom_minimum_size = Vector2(440, 96)
	var toon := func():
		var id: String = ids[_gadget]
		var d: Dictionary = Gadgets.LIJST[id]
		uitleg.text = "%s\nIn je rugzak: %d" % [get_node("/root/Instellingen").tekst(d.uitleg), g.aantal(id)]
		var vol: bool = g.aantal(id) >= d.max
		_koop.text = ("Die heb je al" if d.max == 1 else "Je rugzak is vol") if vol else ("Kopen (%s)" if d.prijs <= spel.geld else "Te duur (%s)") % Winkels.euro(d.prijs)
		_koop.disabled = vol or d.prijs > spel.geld
		_pop.parachute = id == "parachute"
		_pop.schaatsen = id == "schaatsen"
		_model.scale = Vector3.ONE * (0.38 if _pop.parachute else 1.0)       # dan past het scherm in beeld
	_blader("Gadget", ids.map(func(id): return Gadgets.LIJST[id].naam), _gadget, func(i):
		_gadget = i
		toon.call())
	_koop = _knop("", func():
		g.koop(ids[_gadget])
		_vul())
	toon.call()
	_tekst("Kiezen wat je gebruikt: telefoon, Rugzak")


func _vul_autozaak() -> void:
	var soorten := Bezit.PRIJZEN.keys().filter(func(s): return not s in [Auto.Soort.POLITIE, Auto.Soort.AMBULANCE, Auto.Soort.BRANDWEER, Auto.Soort.VUILNIS, Auto.Soort.BOEVENBUS, Auto.Soort.BOOT, Auto.Soort.HELI, Auto.Soort.VLIEGTUIG, Auto.Soort.SNEEUWSCOOTER])
	_vul_verkoop(soorten, true)


## Vliegtuigen, heli's en boten: kopen, of je eigen laten klaarleggen.
func _vul_speciaal(soorten: Array, welke: Callable) -> void:
	_vul_verkoop(soorten, false)
	var lijst := spel.bezit.voertuigen.filter(welke)
	if not lijst.is_empty():
		_kies_eigen(lijst, {"Laat klaarzetten": _zet_klaar, "Verkopen": _verkoop})


## Upgrades en een nieuwe kleur voor de auto die voor de deur staat.
func _vul_werkplaats() -> void:
	var a := spel.auto
	_koop = _leeg
	if a.vliegt or a.vaart or a.pos.distance_to(_winkel.pos) > DICHTBIJ:
		_tekst("Zet je auto (of fiets) voor de deur,\ndan maken we hem sneller!")
		return
	_nieuw_voertuig(a)
	_tekst("Jouw %s%s" % [a.naam(), "" if spel.bezit.voertuigen.has(a) else "  (let op: niet op jouw naam)"])
	if a.schade > 1.0:
		var maak_prijs := ceili(a.schade * 25.0)
		_koop = _knop("Deuken eruit en alles maken (%s)" % Winkels.euro(maak_prijs), func():
			if spel.betaal(maak_prijs):
				a.schade = 0.0
			_vul())
		_koop.disabled = maak_prijs > spel.geld
	for u in [["motor", "Motor"], ["remmen", "Remmen"], ["banden", "Banden"]]:
		var niveau: int = a.upgrades[u[0]]
		var sterren := "●".repeat(niveau) + "○".repeat(Auto.MAX_UPGRADE - niveau)
		var prijs_nu := Bezit.upgrade_prijs(a, u[0])
		var knop := _knop("%s  %s   %s" % [u[1], sterren, "klaar!" if niveau == Auto.MAX_UPGRADE else Winkels.euro(prijs_nu)], func():
			spel.bezit.upgrade(a, u[0])
			_vul())
		knop.disabled = niveau == Auto.MAX_UPGRADE or prijs_nu > spel.geld
		if _koop == _leeg and not knop.disabled:
			_koop = knop
	_tekst("Top: %d km/u, met turbo %d km/u" % [roundi(a.max_snelheid * 3.6), roundi(a.turbo_snelheid * 3.6)])
	var nu := 0
	for i in LAK.size():
		if _gelijk(LAK[i][1], a.kleur):
			nu = i
	var keuze := [nu]
	var spuit := [null]
	_blader("Kleur", LAK.map(func(k): return k[0]), nu, func(i):
		keuze[0] = i
		var proef := Auto.new(a.soort, LAK[i][1])
		proef.uitvoering = a.uitvoering
		_nieuw_voertuig(proef)
		spuit[0].disabled = _gelijk(LAK[i][1], a.kleur) or spel.geld < Bezit.SPUIT_PRIJS)
	spuit[0] = _knop("Overspuiten (%s)" % Winkels.euro(Bezit.SPUIT_PRIJS), func():
		spel.bezit.spuit(a, LAK[keuze[0]][1])
		_vul())
	spuit[0].disabled = true


## Nieuwe voertuigen: kies een model en een kleur. Daaronder: je eigen voertuigen inruilen.
func _vul_verkoop(soorten: Array, inruilen: bool) -> void:
	var keuze := [Auto.new(soorten[0], LAK[0][1])]      # een lijstje, want een lambda krijgt een kopie van een losse variabele
	var b := spel.bezit
	var toon := func():
		var nieuw: Auto = keuze[0]
		_nieuw_voertuig(nieuw)
		var p := Bezit.prijs(nieuw)
		_koop.disabled = p > spel.geld or not b.past(nieuw) or not b.plek_vrij(nieuw, _winkel)
		_koop.text = "Kopen (%s)" % Winkels.euro(p)
		if not b.past(nieuw):
			_koop.text = "Geen plek: koop een huis met garage"
		elif p > spel.geld:
			_koop.text = "Te duur (%s)" % Winkels.euro(p)
		elif not b.plek_vrij(nieuw, _winkel):
			_koop.text = "Haal eerst je vorige aankoop weg"
	var modellen := []                                 # [soort, uitvoering, naam]
	for s: int in soorten:
		var u: Array = Auto.UITVOERINGEN.get(s, [])
		for i in maxi(1, u.size()):
			modellen.append([s, i, u[i][1] if u.size() > 1 else (Auto.NAMEN[s] as String).capitalize()])
	_blader("Model", modellen.map(func(m): return m[2]), 0, func(i):
		keuze[0] = Auto.new(modellen[i][0], keuze[0].kleur)
		keuze[0].uitvoering = modellen[i][1]
		toon.call())
	_blader("Kleur", LAK.map(func(k): return k[0]), 0, func(i):
		var u: int = keuze[0].uitvoering
		keuze[0] = Auto.new(keuze[0].soort, LAK[i][1])
		keuze[0].uitvoering = u
		toon.call())
	_koop = _knop("", func():
		if b.koop(keuze[0], _winkel):
			spel.melding.emit("Van jou: %s! Hij staat buiten klaar" % keuze[0].naam())
			sluit())
	toon.call()
	var lijst := b.voertuigen.filter(func(v): return v.soort in Bezit.PRIJZEN and not (v.vliegt or v.vaart))
	if inruilen and not lijst.is_empty():
		_kies_eigen(lijst, {"Verkopen": _verkoop})


func _verkoop(a: Auto) -> void:
	spel.bezit.verkoop(a)
	_vul()


## Bladeren door je eigen voertuigen, met knoppen eronder (tekst -> wat hij doet).
func _kies_eigen(lijst: Array, knoppen: Dictionary) -> void:
	var keuze := [lijst[0]]
	_blader("Van jou", lijst.map(func(a): return _omschrijving(a)), 0, func(i):
		keuze[0] = lijst[i]
		_nieuw_voertuig(keuze[0]))
	for tekst: String in knoppen:
		_knop(tekst, func(): knoppen[tekst].call(keuze[0]))


func _omschrijving(a: Auto) -> String:
	for k in LAK:
		if _gelijk(k[1], a.kleur):
			return "%s (%s)" % [a.naam(), (k[0] as String).to_lower()]
	return a.naam()


func _zet_klaar(a: Auto) -> void:
	if spel.bezit.zet_klaar(a, _winkel):
		spel.melding.emit("Je %s staat klaar" % a.naam())
		sluit()
	else:
		_vol = true                    # in het scherm zelf: een melding valt weg achter de winkel
		_vul()
		_vol = false


func _koop_voor(bedrag: int, actie: Callable) -> void:
	_koop = _knop(("Kopen (%s)" if bedrag <= spel.geld else "Te duur (%s)") % Winkels.euro(bedrag), func():
		if actie.call():
			_vul())
	_koop.disabled = bedrag > spel.geld


func _nieuw_voertuig(a: Auto) -> void:
	if _model:
		_model.queue_free()
	_model = _bouwer._maak(a)
	_model.scale = Vector3.ONE * minf(1.0, 1.75 / a.lengte)
	_model.position.y = 0.75
	_model.rotation.y = 0.6
	_kijker.add_child(_model)


func _train() -> void:
	if spel.betaal(Winkels.training_prijs(spel.speler.conditie)):
		spel.speler.zet_conditie(spel.speler.conditie + 1)
		_pop.zet_conditie(spel.speler.conditie)
	_vul()


func _keuze(tekst: String, veld: String, keuzes: Array) -> void:
	var nu := 0
	for i in keuzes.size():
		if _gelijk(keuzes[i][1], _pop.get(veld)):
			nu = i
	_blader("%s (%s)" % [tekst, Winkels.euro(PRIJS[veld])], keuzes.map(func(k): return k[0]), nu, func(i):
		_pop.set(veld, keuzes[i][1])
		_nieuw_model()
		_werk_prijs_bij())


## Een rij met  <  waarde  >  om door de keuzes te bladeren.
func _blader(tekst: String, namen: Array, begin: int, gekozen: Callable) -> void:
	var rij := HBoxContainer.new()
	var l := Label.new()
	l.text = tekst
	l.custom_minimum_size.x = 170.0
	l.add_theme_font_size_override("font_size", 22)
	rij.add_child(l)
	var waarde := Label.new()
	waarde.custom_minimum_size.x = 150.0
	waarde.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	waarde.add_theme_font_size_override("font_size", 22)
	var nr := [begin]
	waarde.text = namen[begin]
	var blader := func(stap: int):
		nr[0] = posmod(nr[0] + stap, namen.size())
		waarde.text = namen[nr[0]]
		gekozen.call(nr[0])
	for stap: int in [-1, 1]:
		var b := Button.new()
		b.text = " < " if stap < 0 else " > "
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(blader.bind(stap))
		rij.add_child(b)
		if stap < 0:
			rij.add_child(waarde)
	_lijst.add_child(rij)


## Kleuren vergelijken we als #rrggbb: bij bewaren en passen worden ze een klein beetje afgerond.
static func _gelijk(a: Variant, b: Variant) -> bool:
	return (a as Color).to_html(false) == (b as Color).to_html(false) if a is Color else a == b


func prijs() -> int:
	var som := 0
	for veld: String in _anders():
		som += PRIJS[veld]
	return som


## Wat is er anders dan hoe je er nu uitziet?
func _anders() -> Array:
	return PRIJS.keys().filter(func(veld): return not _gelijk(_pop.get(veld), spel.speler.get(veld)))


func _koop_knop() -> void:
	_koop = _knop("", func():
		var dingen := _anders().size()
		if prijs() > 0 and spel.betaal(prijs()):
			spel.speler.zet_uiterlijk(_pop.uiterlijk())
			veranderd.emit()
			spel.politie.vermomd(dingen)
			_vul())
	_werk_prijs_bij()


func _werk_prijs_bij() -> void:
	var p := prijs()
	_koop.text = "Kies iets nieuws" if p == 0 else ("Kopen (%s)" if p <= spel.geld else "Te duur (%s)") % Winkels.euro(p)
	_koop.disabled = p == 0 or p > spel.geld
	if not _koop.disabled and spel.politie.sterren() > 0:
		_koop.text += "   -%d ★" % mini(_anders().size(), spel.politie.sterren())


func _nieuw_model() -> void:
	if _model:
		_model.queue_free()
	var pop := Poppetje3D.new()
	_model = pop
	_kijker.add_child(pop)
	pop.start(_pop)


func _knop(tekst: String, actie: Callable) -> Button:
	var b := Button.new()
	b.text = tekst
	b.add_theme_font_size_override("font_size", 24)
	b.custom_minimum_size.y = 46.0
	b.pressed.connect(actie)
	_lijst.add_child(b)
	return b


func _tekst(tekst: String) -> Label:
	var l := Label.new()
	l.text = tekst
	l.add_theme_font_size_override("font_size", 22)
	_lijst.add_child(l)
	return l
