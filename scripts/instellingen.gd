extends Node
## Autoload "Instellingen": de kwaliteitsstand en andere instellingen.
## Wordt bewaard in user://instellingen.cfg, zodat je keuze blijft na afsluiten.
## Andere scripts lezen de waarden hieronder en luisteren naar het signaal `veranderd`.

signal veranderd

enum Kwaliteit { LAAG, MIDDEL, HOOG }
const NAMEN := ["Laag", "Middel", "Hoog"]
const BESTAND := "user://instellingen.cfg"

var kwaliteit := Kwaliteit.MIDDEL
var toon_fps := false
var volledig_scherm := false
var volume := 0.8                ## 0..1, voor al het geluid samen
var radio_volume := 0.6          ## 0..1, alleen de radio
var zender := 1                 ## welke radiozender aan staat (0 = uit)
var trillen := true             ## controller trilt bij botsen, landen en turbo
var schudden := true            ## beeld schudt bij harde klappen
var kijk_snelheid := 0.5        ## 0..1, hoe snel de camera draait met muis of rechterknuppel
var kijkt := false              ## de muis draait nu de camera (Kijken): de pijl is dan weg
var toetsen := {}                ## actie -> toets (alleen wat de speler zelf heeft veranderd)

# Afgeleide waarden per stand. Later komen hier ook "aantal mensen/auto's" en effecten bij.
var schaduwen := true           ## schaduw van de zon
var schaduw_resolutie := 2048
var schaduw_lagen := 2          ## 1, 2 of 4 lagen (elke laag = alles nog een keer tekenen)
var kijkafstand := 400.0        ## meters; verder weg wordt niet getekend
var detail_afstand := 300.0     ## tot hier gedetailleerd landschap; verder weg een grof model van het eiland
var boom_afstand := 220.0       ## tot hier bomen en struiken (ze krimpen weg aan de rand)
var auto_afstand := 150.0       ## tot hier andere auto's
var mensen_afstand := 100.0     ## tot hier voetgangers
var resolutie_schaal := 1.0     ## 3D-beeld op lagere resolutie tekenen = sneller
var msaa := Viewport.MSAA_DISABLED
var drukte := 1.0               ## 0..1: hoeveel mensen en verkeer (vanaf stap 4)


var pad := 0                    ## welke controller het laatst iets deed
var _joy_tijd := 0              ## wanneer de controller voor het laatst iets deed (ms)
var met_controller := false     ## het laatst gebruikt: controller (true) of toetsenbord en muis
signal invoer_veranderd         ## gewisseld tussen die twee: teksten met een knop erin moeten opnieuw

const KNOPPEN := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "linkerstick indrukken", JOY_BUTTON_RIGHT_STICK: "rechterstick indrukken", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB"}


# Namen opzoeken is traag en de teksten in beeld vragen er elk beeldje om: daarom onthouden.
var _namen := {}                ## actie -> naam
var _vervang: Array[Array] = [] ## [standaardtekst, met de goede knop]


func _vergeet_namen() -> void:
	_namen.clear()
	_vervang.clear()


## Op sommige Linux-computers is de controller óók een muis: de knuppel beweegt de pijl, A en B klikken.
## Daarom houden we de muis vast zolang je met de controller speelt, en tellen die nepklikken niet mee.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_joy_tijd = Time.get_ticks_msec()
		pad = event.device
		_zet_controller(true)
	elif not met_controller:
		return
	elif event is InputEventKey:
		_zet_controller(false)                     # een toets geeft de muis altijd terug
	elif event is InputEventMouse:
		var echt: bool = _controller_in_rust() and (event is not InputEventMouseMotion or event.relative.length() > 3.0)
		if echt:
			_zet_controller(false)
		else:
			get_viewport().set_input_as_handled()


func _zet_controller(aan: bool) -> void:
	if aan == met_controller:
		return
	met_controller = aan
	_zet_muis()
	_vergeet_namen()
	invoer_veranderd.emit()


## Kijken zegt elk beeldje of de muis de camera draait.
func zet_kijkt(aan: bool) -> void:
	if aan != kijkt:
		kijkt = aan
		_zet_muis()


func _zet_muis() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if met_controller or kijkt else Input.MOUSE_MODE_VISIBLE


func kijk_factor() -> float:
	return 0.25 + 1.5 * kijk_snelheid


func zet_kijk_snelheid(v: float) -> void:
	kijk_snelheid = v
	bewaar()


## Niets ingedrukt en alle knuppels los, al een halve seconde lang? Dan komt een klik van een echte muis.
func _controller_in_rust() -> bool:
	if Time.get_ticks_msec() - _joy_tijd < 500:
		return false
	for pad in Input.get_connected_joypads():
		for as_nr in JOY_AXIS_SDL_MAX:
			if absf(Input.get_joy_axis(pad, as_nr)) > 0.12:
				_joy_tijd = Time.get_ticks_msec()
				return false
		for knop in JOY_BUTTON_SDL_MAX:
			if Input.is_joy_button_pressed(pad, knop):
				_joy_tijd = Time.get_ticks_msec()
				return false
	return true


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS             # ook in menu's bijhouden waar je mee speelt
	_menuknoppen()
	for bus: StringName in [&"Effecten", &"Radio"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var cfg := ConfigFile.new()
	if cfg.load(BESTAND) == OK:
		kwaliteit = clampi(cfg.get_value("beeld", "kwaliteit", Kwaliteit.MIDDEL), 0, 2) as Kwaliteit
		toon_fps = cfg.get_value("beeld", "toon_fps", false)
		volledig_scherm = cfg.get_value("beeld", "volledig_scherm", false)
		volume = clampf(cfg.get_value("geluid", "volume", 0.8), 0.0, 1.0)
		radio_volume = clampf(cfg.get_value("geluid", "radio", 0.6), 0.0, 1.0)
		zender = clampi(cfg.get_value("geluid", "zender", 1), 0, 4)
		trillen = cfg.get_value("besturing", "trillen", true)
		schudden = cfg.get_value("beeld", "schudden", true)
		kijk_snelheid = clampf(cfg.get_value("besturing", "kijken", 0.5), 0.0, 1.0)
		toetsen = cfg.get_value("besturing", "toetsen", {})
	else:
		kwaliteit = _gok_kwaliteit()
	_pas_toe()
	if volledig_scherm:
		zet_volledig_scherm(true)
	zet_volume(volume, false)
	zet_radio_volume(radio_volume, false)
	for actie in toetsen:
		_koppel(actie, toetsen[actie])


## Eerste keer starten: kies een stand die past bij de videokaart.
## Ingebouwde Intel-graphics (zoals de HD 510 van de laptop) krijgen Middel, de rest Hoog.
func _gok_kwaliteit() -> Kwaliteit:
	var kaart := RenderingServer.get_video_adapter_name().to_lower()
	if "intel" in kaart or "llvmpipe" in kaart:
		return Kwaliteit.MIDDEL
	return Kwaliteit.HOOG


func zet_kwaliteit(k: Kwaliteit) -> void:
	kwaliteit = k
	_pas_toe()
	bewaar()


func volgende_kwaliteit() -> void:
	zet_kwaliteit(((kwaliteit + 1) % 3) as Kwaliteit)


func zet_toon_fps(aan: bool) -> void:
	toon_fps = aan
	bewaar()
	veranderd.emit()


func zet_trillen(aan: bool) -> void:
	trillen = aan
	if aan:
		Input.start_joy_vibration(pad, 0.6, 0.4, 0.3)      # even voelen
	else:
		Input.stop_joy_vibration(pad)
	bewaar()


func zet_schudden(aan: bool) -> void:
	schudden = aan
	bewaar()


func zet_volledig_scherm(aan: bool) -> void:
	volledig_scherm = aan
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if aan else DisplayServer.WINDOW_MODE_WINDOWED)
	bewaar()


func zet_volume(v: float, onthoud := true) -> void:
	volume = v
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(0, v <= 0.0)
	if onthoud:
		bewaar()


func zet_radio_volume(v: float, onthoud := true) -> void:
	radio_volume = v
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Radio"), linear_to_db(maxf(v * 0.8, 0.0001)))
	if onthoud:
		bewaar()


func zet_zender(nr: int) -> void:
	zender = nr
	bewaar()


## Geef een actie een andere toets. Had een andere actie die toets al, dan ruilen ze.
func zet_toets(actie: String, nieuw: int) -> void:
	var oud := _toetscode(actie)
	for ander: Array in Menu.TOETSEN:
		if ander[0] != actie and _toetscode(ander[0]) == nieuw and not _mag_samen(actie, ander[0]):
			toetsen[ander[0]] = oud
			_koppel(ander[0], oud)
	toetsen[actie] = nieuw
	_koppel(actie, nieuw)
	bewaar()


## Rijden en lopen doe je nooit tegelijk (W en S), en turbo mag ook op de toets voor dalen zitten.
func _mag_samen(a: String, b: String) -> bool:
	for paar: Array in [["gas", "loop_vooruit"], ["rem", "loop_achteruit"], ["turbo", "dalen"]]:
		if a in paar and b in paar:
			return true
	return false


func _toetscode(actie: String) -> int:
	for e in InputMap.action_get_events(actie):
		if e is InputEventKey:
			return e.physical_keycode
	return KEY_NONE


## De naam van de toets of controllerknop bij een actie, voor de uitleg in beeld.
func toets(actie: String) -> String:
	if not _namen.has(actie):
		_namen[actie] = _zoek_naam(actie)
	return _namen[actie]


func _zoek_naam(actie: String) -> String:
	if met_controller:
		for e in InputMap.action_get_events(actie):
			if e is InputEventJoypadButton and KNOPPEN.has(e.button_index):
				return KNOPPEN[e.button_index]
	return toetsenbord(actie)


## In teksten staan de standaardtoetsen; hier komen de toetsen (of knoppen) die de speler echt gebruikt.
func tekst(t: String) -> String:
	if _vervang.is_empty():
		_maak_vervang()
	for r in _vervang:
		if r[0] in t:
			t = t.replace(r[0], r[1])
	return t


func _maak_vervang() -> void:
	var boost := toets("spring" if met_controller else "turbo")          # in een voertuig is A de boost
	var buk := toets("turbo" if met_controller else "dalen")                # op het dak van de trein
	_vervang = [["E = ", toets("in_uitstappen") + " = "], ["Druk op E ", "Druk op %s " % toets("in_uitstappen")], ["T = telefoon", toets("telefoon") + " = telefoon"],
			["M = sluiten", toets("kaart") + " = sluiten"], ["G = sirene", toets("gadget") + " = sirene"], ["G = hond", toets("gadget") + " = hond"], ["(G)", "(%s)" % toets("gadget")], ["G = magneet", toets("gadget") + " = magneet"], ["G = loslaten", toets("gadget") + " = loslaten"], ["G = vuur", toets("gadget") + " = vuur"], ["G = draaien", toets("gadget") + " = draaien"], ["G = gebruiken", toets("gadget") + " = gebruiken"], ["G = andere", toets("gadget") + " = andere"], ["Shift = omlaag", toets("dalen") + " = omlaag"],
			["Shift = bukken", buk + " = bukken"], ["(Shift)", "(%s)" % buk], ["(Shift vasthouden)", "(%s vasthouden)" % buk], ["F = springen", toets("spring") + " = springen"], ["spring (F)", "spring (%s)" % toets("spring")],
			["Spatie = omhoog", boost + " = omhoog"], ["spatie = omhoog", boost + " = omhoog"], ["spatie of Shift", boost if met_controller else "spatie of Shift"]]


## Alleen de toets van het toetsenbord.
func toetsenbord(actie: String) -> String:
	var code := _toetscode(actie)
	if code == KEY_NONE:
		return "-"
	if code == KEY_SPACE:
		return "Spatie"
	if DisplayServer.get_name() != "headless":             # op een ander toetsenbord kan er iets anders op staan
		code = DisplayServer.keyboard_get_keycode_from_physical(code as Key)
	return OS.get_keycode_string(code)


## Godot zet geen controllerknop op "kiezen" en "terug" in menu's: dat doen we zelf (A en B).
func _menuknoppen() -> void:
	for paar: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var knop := InputEventJoypadButton.new()
		knop.device = -1                           # elke controller
		knop.button_index = paar[1]
		if not InputMap.action_has_event(paar[0], knop):
			InputMap.action_add_event(paar[0], knop)


func standaard_toetsen() -> void:
	toetsen.clear()
	InputMap.load_from_project_settings()
	_vergeet_namen()
	_menuknoppen()
	bewaar()


## De eerste toets van een actie wordt vervangen; de pijltjes en de controller blijven werken.
func _koppel(actie: String, toets: int) -> void:
	if not InputMap.has_action(actie):
		return
	_vergeet_namen()
	var nieuw := InputEventKey.new()
	nieuw.physical_keycode = toets as Key
	var oude := InputMap.action_get_events(actie)
	InputMap.action_erase_events(actie)
	InputMap.action_add_event(actie, nieuw)
	var vervangen := false
	for e in oude:
		if e is InputEventKey and not vervangen:
			vervangen = true
		else:
			InputMap.action_add_event(actie, e)


func naam() -> String:
	return NAMEN[kwaliteit]


func bewaar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("beeld", "kwaliteit", kwaliteit)
	cfg.set_value("beeld", "toon_fps", toon_fps)
	cfg.set_value("beeld", "volledig_scherm", volledig_scherm)
	cfg.set_value("beeld", "schudden", schudden)
	cfg.set_value("geluid", "volume", volume)
	cfg.set_value("geluid", "radio", radio_volume)
	cfg.set_value("geluid", "zender", zender)
	cfg.set_value("besturing", "trillen", trillen)
	cfg.set_value("besturing", "kijken", kijk_snelheid)
	cfg.set_value("besturing", "toetsen", toetsen)
	cfg.save(BESTAND)


func _pas_toe() -> void:
	match kwaliteit:
		Kwaliteit.LAAG:
			schaduwen = false
			schaduw_resolutie = 1024
			schaduw_lagen = 1
			kijkafstand = 220.0
			detail_afstand = 200.0
			boom_afstand = 130.0
			auto_afstand = 100.0
			mensen_afstand = 80.0
			resolutie_schaal = 0.75
			msaa = Viewport.MSAA_DISABLED
			drukte = 0.4
		Kwaliteit.MIDDEL:
			schaduwen = true
			schaduw_resolutie = 2048
			schaduw_lagen = 2
			kijkafstand = 400.0
			detail_afstand = 300.0
			boom_afstand = 220.0
			auto_afstand = 150.0
			mensen_afstand = 100.0
			resolutie_schaal = 1.0
			msaa = Viewport.MSAA_DISABLED
			drukte = 0.7
		Kwaliteit.HOOG:
			schaduwen = true
			schaduw_resolutie = 4096
			schaduw_lagen = 4
			kijkafstand = 700.0
			detail_afstand = 420.0
			boom_afstand = 350.0
			auto_afstand = 230.0
			mensen_afstand = 130.0
			resolutie_schaal = 1.0
			msaa = Viewport.MSAA_2X
			drukte = 1.0
	var vp := get_tree().root
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = resolutie_schaal
	vp.msaa_3d = msaa
	RenderingServer.directional_shadow_atlas_set_size(schaduw_resolutie, true)
	veranderd.emit()
