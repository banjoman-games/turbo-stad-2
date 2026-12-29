class_name Menu
extends CanvasLayer
## Startmenu, pauzemenu, opslagvakken, instellingen en toetsen. Alles met muis, toetsenbord en controller.
## Bij het startmenu leeft de stad op de achtergrond gewoon door; bij pauze staat alles stil.

const TOETSEN := [["gas", "Gas geven"], ["rem", "Remmen / achteruit"], ["links", "Links"], ["rechts", "Rechts"],
	["loop_vooruit", "Lopen: vooruit"], ["loop_achteruit", "Lopen: achteruit"], ["turbo", "Turbo / rennen / stijgen"], ["dalen", "Dalen (vliegen)"],
	["in_uitstappen", "In- en uitstappen"], ["spring", "Springen"], ["kaart", "Kaart"], ["radio", "Radio: andere zender"], ["telefoon", "Telefoon"], ["gadget", "Gadget / sirene / magneet"], ["wissel_weergave", "2D / 3D"]]
const AUTOMATISCH := 60.0           ## zo vaak wordt je spel vanzelf bewaard (s)

var main: Node
var vak := 0                        ## het vak waar je in speelt (0 = nog geen)
var _doek := ColorRect.new()
var _lijst := VBoxContainer.new()
var _in_start := false              ## het startmenu is open (dus geen pauze)
var _terug := Callable()            ## wat Esc doet op deze bladzijde
var _wacht_op := ""                 ## actie die een nieuwe toets krijgt
var _toets_knoppen := {}            ## actie -> knop
var _sinds_bewaren := 0.0


func start(m: Node) -> void:
	main = m
	layer = 20
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	add_child(_doek)
	_doek.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var midden := CenterContainer.new()
	add_child(midden)
	midden.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	midden.add_child(_lijst)
	_lijst.custom_minimum_size.x = 460.0
	_lijst.add_theme_constant_override("separation", 8)


func _process(dt: float) -> void:
	if vak == 0 or visible or get_tree().paused:
		return
	_sinds_bewaren += dt
	if _sinds_bewaren > AUTOMATISCH:
		bewaar()


func _notification(wat: int) -> void:
	if wat == NOTIFICATION_WM_CLOSE_REQUEST and main:
		bewaar()                    # op het kruisje geklikt


func bewaar() -> bool:
	_sinds_bewaren = 0.0
	return vak > 0 and Opslag.schrijf(vak, main.spel.bewaar())


# ---------------------------------------------------------------- openen en sluiten

func open_start() -> void:
	_in_start = true
	vak = 0
	main.spel.politie.wis()
	main.spel.bediening = false
	get_tree().paused = false
	main.hud.visible = false
	visible = true
	_blad_start()


func open_pauze() -> void:
	_in_start = false
	get_tree().paused = true
	visible = true
	_blad_pauze()


func sluit() -> void:
	visible = false
	_in_start = false
	get_tree().paused = false
	main.spel.bediening = true
	main.hud.visible = true
	main.hud.grote_kaart.visible = false
	_wacht_op = ""


func _speel(nummer: int, gegevens: Dictionary) -> void:
	vak = nummer
	main.hud.opnieuw()
	main.begin(gegevens)
	sluit()
	bewaar()


func _input(event: InputEvent) -> void:
	if _wacht_op != "":
		# Een toets = kiezen. Esc, een controllerknop of een muisklik = toch maar niet.
		if (event is InputEventKey or event is InputEventJoypadButton or (event is InputEventMouseButton and not Instellingen.met_controller)) and event.pressed:
			var actie := _wacht_op
			_wacht_op = ""
			if event is InputEventKey and event.physical_keycode != KEY_ESCAPE:
				Instellingen.zet_toets(actie, event.physical_keycode)
			for a in _toets_knoppen:               # allemaal: er kunnen er twee geruild zijn
				_toets_knoppen[a].text = Instellingen.toetsenbord(a)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pauze") or (visible and event.is_action_pressed("ui_cancel")):      # Esc, Start of B
		if visible:
			if _terug.is_valid():
				_terug.call()
		elif not get_tree().paused:
			open_pauze()
		else:
			return                  # de grote kaart is open: die sluit zichzelf
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- bladzijden

func _nieuw_blad(titel: String, terug := Callable()) -> void:
	_wacht_op = ""
	_toets_knoppen.clear()
	_doek.color = Color(0.05, 0.12, 0.24, 0.45 if _in_start else 0.75)
	for k in _lijst.get_children():
		_lijst.remove_child(k)
		k.queue_free()
	_terug = terug
	var l := Label.new()
	l.text = titel
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 54)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15))
	l.add_theme_constant_override("outline_size", 14)
	_lijst.add_child(l)


func _knop(tekst: String, actie: Callable, eerste := false) -> Button:
	var b := Button.new()
	b.text = tekst
	b.add_theme_font_size_override("font_size", 24)
	b.custom_minimum_size.y = 46.0
	if actie.is_valid():
		b.pressed.connect(actie)
	_lijst.add_child(b)
	if eerste:
		_focus.call_deferred(b)
	return b


func _focus(b: Button) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _blad_start() -> void:
	_nieuw_blad("Turbo Stad 2")
	var laatste := Opslag.laatste()
	if laatste > 0:
		_knop("Verder spelen", func(): _speel(laatste, Opslag.lees(laatste)), true)
		_knop("Spel laden", _blad_vakken.bind(false))
	_knop("Nieuw spel", _blad_vakken.bind(true), laatste == 0)
	_knop("Instellingen", _blad_instellingen)
	_knop("Credits", func(): main.einde.toon_credits())
	_knop("Stoppen", get_tree().quit)


func _blad_vakken(nieuw: bool) -> void:
	_nieuw_blad("Nieuw spel" if nieuw else "Spel laden", _blad_start)
	for n in range(1, Opslag.AANTAL + 1):
		var vol := not Opslag.lees(n).is_empty()
		var b := _knop(Opslag.omschrijving(n), Callable(), n == 1)
		b.disabled = not nieuw and not vol
		b.pressed.connect(func():
			if not nieuw:
				_speel(n, Opslag.lees(n))
			elif not vol or b.has_meta("zeker"):
				_speel(n, {})
			else:
				b.set_meta("zeker", true)        # pas bij de tweede klik wordt het vak gewist
				b.text = "Vak %d wissen? Klik nog een keer" % n)
	_knop("Terug", _blad_start)


func _blad_pauze() -> void:
	_nieuw_blad("Pauze", sluit)
	_knop("Verder spelen", sluit, true)
	if vak > 0:
		var b := _knop("Opslaan in vak %d" % vak, Callable())
		b.pressed.connect(func(): b.text = "Opgeslagen!" if bewaar() else "Opslaan is mislukt")
	_knop("Instellingen", _blad_instellingen)
	_knop("Naar het hoofdmenu", func():
		bewaar()
		open_start())
	_knop("Stoppen", func():
		bewaar()
		get_tree().quit())


func _blad_instellingen() -> void:
	var terug := _blad_start if _in_start else _blad_pauze
	_nieuw_blad("Instellingen", terug)
	var k := _knop("Kwaliteit: " + Instellingen.naam(), Callable(), true)
	k.pressed.connect(func():
		Instellingen.volgende_kwaliteit()
		k.text = "Kwaliteit: " + Instellingen.naam())
	var v := _knop("Volledig scherm: " + _aan(Instellingen.volledig_scherm), Callable())
	v.pressed.connect(func():
		Instellingen.zet_volledig_scherm(not Instellingen.volledig_scherm)
		v.text = "Volledig scherm: " + _aan(Instellingen.volledig_scherm))
	var f := _knop("FPS-meter: " + _aan(Instellingen.toon_fps), Callable())
	f.pressed.connect(func():
		Instellingen.zet_toon_fps(not Instellingen.toon_fps)
		f.text = "FPS-meter: " + _aan(Instellingen.toon_fps))
	var t := _knop("Controller trilt: " + _aan(Instellingen.trillen), Callable())
	t.pressed.connect(func():
		Instellingen.zet_trillen(not Instellingen.trillen)
		t.text = "Controller trilt: " + _aan(Instellingen.trillen))
	var s := _knop("Beeld schudt: " + _aan(Instellingen.schudden), Callable())
	s.pressed.connect(func():
		Instellingen.zet_schudden(not Instellingen.schudden)
		s.text = "Beeld schudt: " + _aan(Instellingen.schudden))
	_schuif("Geluid", Instellingen.volume, Instellingen.zet_volume)
	_schuif("Radio", Instellingen.radio_volume, Instellingen.zet_radio_volume)
	_schuif("Kijken", Instellingen.kijk_snelheid, Instellingen.zet_kijk_snelheid)
	_knop("Toetsen", _blad_toetsen)
	_knop("Terug", terug)


func _schuif(tekst: String, waarde: float, actie: Callable) -> void:
	var rij := HBoxContainer.new()
	var l := Label.new()
	l.text = tekst
	l.add_theme_font_size_override("font_size", 24)
	l.custom_minimum_size.x = 120.0
	rij.add_child(l)
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = waarde
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(actie)
	rij.add_child(s)
	_lijst.add_child(rij)


func _blad_toetsen() -> void:
	_nieuw_blad("Toetsen", _blad_instellingen)
	var rooster := GridContainer.new()
	rooster.columns = 4
	rooster.add_theme_constant_override("h_separation", 16)
	_lijst.add_child(rooster)
	for t in TOETSEN:
		var l := Label.new()
		l.text = t[1]
		l.custom_minimum_size.x = 260.0
		l.add_theme_font_size_override("font_size", 19)
		rooster.add_child(l)
		var b := Button.new()
		b.text = Instellingen.toetsenbord(t[0])
		_toets_knoppen[t[0]] = b
		b.custom_minimum_size = Vector2(150, 34)
		b.pressed.connect(func():
			_wacht_op = t[0]
			b.text = "Druk op een toets...")
		rooster.add_child(b)
		if t == TOETSEN[0]:
			_focus.call_deferred(b)
	var uitleg := Label.new()
	uitleg.text = "Controller:  A = springen / boost,  B = doen (E),  X = kaart,  Y = telefoon\nRT = gas,  LT = rem,  LB = rennen / boost,  linkerstick indrukken = dalen\nRB = radio / gadget / sirene / magneet,  Back = 2D/3D,  Start = pauze\nRechterknuppel = rondkijken.  Met de muis: klik in het spel en beweeg (Esc = muis los)"
	uitleg.add_theme_font_size_override("font_size", 15)
	uitleg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lijst.add_child(uitleg)
	_knop("Standaardtoetsen", func():
		Instellingen.standaard_toetsen()
		_blad_toetsen())
	_knop("Terug", _blad_instellingen)


static func _aan(b: bool) -> String:
	return "aan" if b else "uit"
