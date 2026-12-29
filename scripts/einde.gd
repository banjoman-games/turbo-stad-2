class_name Einde
extends CanvasLayer
## Het eindscherm na de eindmissie: het team een voor een in beeld, een gekke aftiteling, de echte
## credits (in het Engels) en dan de cijfers van dit spel. Alles is getekend. Het spel staat zolang stil; daarna speel je gewoon verder.
## Moet als laatste aan Main hangen (na Menu en Telefoon): dan krijgt hij de toetsen als eerste.

enum Deel {TEAM, ROL, CREDITS, CIJFERS}

const FADE := 0.5
const WACHT := 1.0                  ## zo lang doen de toetsen nog niets (s)
const INTRO := 3.4                  ## de titel, voordat Tim in beeld komt
const PER_LID := 3.4                ## zo lang staat iemand groot in beeld
const ROL_TIJD := 17.0
const CREDITS_TIJD := 20.0
const KADE := 0.86                  ## bovenkant van de kade (deel van het scherm)
const ZEE := 0.72                   ## de horizon
const GOUD := Color(1.0, 0.8, 0.2)
const VUUR := [Color(1.0, 0.45, 0.35), Color(1.0, 0.85, 0.3), Color(0.45, 0.9, 1.0), Color(0.6, 1.0, 0.5), Color(1.0, 0.55, 0.95)]

const AFLOOP := {
	"tim": "Zoekt nog steeds een parkeerplek. Vond er gisteren een. Er stond al een bus.",
	"pien": "Begon een vliegschool voor katten. Propellertje is geslaagd. De heli niet.",
	"kees": "Ving eindelijk de grootste kabeljauw van de zee. De kabeljauw vertelt het anders.",
	"sanne": "Opende een eigen sleutelwinkel. De sleutel ligt nog binnen.",
	"bas": "Duwde City Platzak een stukje opzij, voor het uitzicht. Niemand durfde er iets van te zeggen.",
	"oma": "Was het niet. Zat de hele dag te breien. Aan een vluchtauto.",
}
const ROL := [
	["Regie", "Regisseur Flop"],
	["Stunts", "Stuntvrouw Sjaan"],
	["Mislukte stunts", "Ook Stuntvrouw Sjaan"],
	["Bushokjes die sneuvelden", "14"],
	["Vervoer van de spelers", "Buschauffeur Bertus (komt zo)"],
	["Eten op de set", "Gino van de pizza"],
	["Soep, na vier sterren", "Kok Karel"],
	["Vulkaan", "Hete Hoed, als zichzelf"],
	["Boeven", "Klaas Kluns, Loes Losvast en Baas Bonk"],
	["Snor", "Inspecteur Snor"],
	["Schapen geteld door", "Boer Barend (tot drie, toen sliep hij)"],
	["Oppas van de honden", "Uitlaat-Harrie (honden zijn weer weg)"],
	["Tuinkabouters", "Stonden stil. Dachten wij."],
	["Verloren voorwerpen", "De slippers van Badmeester Bert"],
	["Dieren die gewond raakten", "0"],
	["Dieren die beledigd zijn", "1 kameel"],
	["Frikandel gepoetst door", "Koning Kwak"],
	["En in de hoofdrol", "JIJ!"],
]
## De echte credits: [wat, wie]. Een derde waarde = grotere letters voor de naam.
const CREDITS := [
	["", "TURBO STAD 2", 60],
	["Created by", "Benjamin", 52],
	["Original idea", "Benjamin"],
	["Programming", "Claude"],
	["Game design", "Claude"],
	["Story and missions", "Claude"],
	["World and level design", "Claude"],
	["Characters and animation", "Claude"],
	["Buildings and 3D art", "Claude"],
	["Vehicles and physics", "Claude"],
	["User interface", "Claude"],
	["Visual effects", "Claude"],
	["Sound effects", "Claude"],
	["Music", "Claude"],
	["Bad jokes", "Claude (sorry)"],
	["Testing", "Claude"],
	["Special thanks", "Kenney (car models) and Godot Engine"],
	["", "Thank you for playing!", 46],
]

var spel: Spel
var _achter := Control.new()        ## lucht en sterren: wordt maar één keer getekend
var _vuur := Control.new()          ## vuurwerk en rook
var _stad := Control.new()          ## vulkaan, zee, skyline en kade: ook maar één keer
var _doek := Control.new()          ## poppetjes en tekst
var _muziek := AudioStreamPlayer.new()
var _deel := Deel.TEAM
var _tijd := 0.0                    ## sinds het begin
var _deel_tijd := 0.0               ## sinds het begin van dit deel
var _weg := -1.0                    ## >= 0: zo lang zijn we al aan het sluiten
var _had_3d_uit := false
var _los := false                   ## alleen de credits, vanuit het hoofdmenu
var _stond_stil := false            ## was het spel al gepauzeerd?
var _basis := Transform2D()         ## waar en hoe groot het poppetje wordt getekend
var _plat := false                  ## klein poppetje: zonder zijkanten


func start(s: Spel) -> void:
	spel = s
	layer = 17
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	for laag: Array in [[_achter, _teken_lucht], [_vuur, _teken_vuur], [_stad, _teken_stad], [_doek, _teken]]:
		add_child(laag[0])
		laag[0].set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		laag[0].draw.connect(laag[1])
	_muziek.bus = &"Radio"
	add_child(_muziek)
	spel.uitgespeeld.connect(toon)


func toon() -> void:
	_open(false)


## Alleen de echte credits (knop in het hoofdmenu); daarna ben je weer terug in het menu.
func toon_credits() -> void:
	_open(true)


func _open(los: bool) -> void:
	if visible:
		return
	_los = los
	layer = 21 if los else 17       # het menu zelf is laag 20
	_stond_stil = get_tree().paused
	_tijd = 0.0
	_weg = -1.0
	_naar_deel(Deel.CREDITS if los else Deel.TEAM)
	_zet_alpha(0.0)
	visible = true
	get_tree().paused = true
	var lied: AudioStreamOggVorbis = load("res://assets/geluid/einde.ogg")
	lied.loop = true
	_muziek.stream = lied
	_muziek.volume_db = 0.0
	_muziek.play()


func _naar_deel(d: Deel) -> void:
	_deel = d
	_deel_tijd = 0.0


func _sluit() -> void:
	if _weg < 0.0:
		_weg = 0.0
		if _tijd >= FADE:
			get_viewport().disable_3d = _had_3d_uit


func _klaar() -> void:
	visible = false
	_muziek.stop()
	_muziek.stream = null
	if _los:
		get_tree().paused = _stond_stil
		return
	# Wie de spatiebalk nog vasthoudt, geeft anders meteen turbo.
	for actie in InputMap.get_actions():
		if Input.is_action_pressed(actie):
			Input.action_release(actie)
	get_tree().paused = false
	spel.melding.emit("Uitgespeeld! Maar Turbo Stad is nog open: speel gerust verder")


func _process(dt: float) -> void:
	if not visible:
		return
	dt = minf(dt, 0.1)
	if _weg >= 0.0:
		_weg += dt
		_zet_alpha(minf(_achter.modulate.a, 1.0 - _weg / FADE))
		_muziek.volume_db = linear_to_db(maxf(1.0 - _weg / FADE, 0.001))
		if _weg >= FADE:
			_klaar()
		return
	if _tijd < FADE and _tijd + dt >= FADE:      # nu is alles bedekt: de 3D-wereld hoeft niet meer getekend te worden
		_had_3d_uit = get_viewport().disable_3d
		get_viewport().disable_3d = true
	_tijd += dt
	_deel_tijd += dt
	_zet_alpha(minf(1.0, _tijd / FADE))
	if _deel == Deel.TEAM and _deel_tijd >= INTRO + PER_LID * Team.LEDEN.size():
		_naar_deel(Deel.ROL)
	elif _deel == Deel.ROL and _deel_tijd >= ROL_TIJD:
		_naar_deel(Deel.CREDITS)
	elif _deel == Deel.CREDITS and _deel_tijd >= CREDITS_TIJD:
		_na_credits()
	_vuur.queue_redraw()
	_doek.queue_redraw()


func _na_credits() -> void:
	if _los:
		_sluit()
	else:
		_naar_deel(Deel.CIJFERS)


func _zet_alpha(a: float) -> void:
	for laag: Control in [_achter, _vuur, _stad, _doek]:
		laag.modulate.a = maxf(a, 0.0)


## Zolang dit scherm er is, krijgt het spel geen toetsen.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if _tijd < WACHT or _weg >= 0.0 or not event.is_pressed() or event.is_echo():
		return
	# In Godot 4.8 zitten de knoppen van de controller niet vanzelf in ui_accept en ui_cancel.
	var knop: int = event.button_index if event is InputEventJoypadButton else -1
	if event.is_action("pauze") or event.is_action("ui_cancel") or knop == JOY_BUTTON_B:
		_sluit()
	elif (event.is_action("ui_accept") or knop == JOY_BUTTON_A) and _deel_tijd > 0.4:     # niet per ongeluk een heel deel overslaan
		if _deel == Deel.CIJFERS:
			_sluit()
		elif _deel == Deel.CREDITS:
			_na_credits()
		else:
			_naar_deel(_deel + 1 as Deel)


# ---------------------------------------------------------------- de achtergrond

func _teken_lucht() -> void:
	var m := _achter.size
	var onder := m.y * ZEE
	var boven := Color(0.03, 0.04, 0.16)
	var midden := Color(0.16, 0.1, 0.34)
	var rand := Color(0.62, 0.26, 0.38)
	_achter.draw_polygon([Vector2.ZERO, Vector2(m.x, 0), Vector2(m.x, onder * 0.6), Vector2(0, onder * 0.6)], [boven, boven, midden, midden])
	_achter.draw_polygon([Vector2(0, onder * 0.6), Vector2(m.x, onder * 0.6), Vector2(m.x, onder + 2), Vector2(0, onder + 2)], [midden, midden, rand, rand])
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	for grootte: float in [1.5, 2.5]:
		var sterren := PackedVector2Array()
		for i in 90 if grootte < 2.0 else 25:
			var p := Vector2(rng.randf() * m.x, rng.randf() * onder * 0.75)
			sterren.append_array([p, p + Vector2(grootte, 0)])
		_achter.draw_multiline(sterren, Color(1, 1, 0.9, 0.7), grootte)
	var maan := Vector2(m.x * 0.9, m.y * 0.13)
	_achter.draw_circle(maan, m.y * 0.075, Color(1, 0.95, 0.75, 0.1))
	_achter.draw_circle(maan, m.y * 0.052, Color(1.0, 0.95, 0.78))
	_achter.draw_circle(maan + Vector2(-0.015, -0.012) * m.y, m.y * 0.011, Color(0.9, 0.83, 0.64))
	_achter.draw_circle(maan + Vector2(0.018, 0.014) * m.y, m.y * 0.008, Color(0.9, 0.83, 0.64))


func _krater(m: Vector2) -> Vector2:
	return Vector2(m.x * 0.17, m.y * 0.46)


func _teken_stad() -> void:
	var m := _stad.size
	var zee := m.y * ZEE
	var kade := m.y * KADE
	var k := _krater(m)
	var u := m.y
	# Hete Hoed, ver weg op zijn eiland
	_stad.draw_colored_polygon([Vector2(k.x - 0.3 * u, zee), Vector2(k.x - 0.13 * u, zee - 0.1 * u), Vector2(k.x - 0.035 * u, k.y), Vector2(k.x + 0.035 * u, k.y),
		Vector2(k.x + 0.12 * u, zee - 0.11 * u), Vector2(k.x + 0.3 * u, zee)], Color(0.14, 0.08, 0.17))
	for baan: Array in [[Vector2(-0.02, 0), Vector2(-0.03, 0.06), Vector2(-0.055, 0.1), Vector2(-0.06, 0.15)], [Vector2(0.015, 0), Vector2(0.02, 0.05), Vector2(0.045, 0.09)]]:
		var lijn := PackedVector2Array()
		for p: Vector2 in baan:
			lijn.append(k + p * u)
		_stad.draw_polyline(lijn, Color(1.0, 0.42, 0.12), 0.008 * u)
	_stad.draw_line(k + Vector2(-0.035, 0) * u, k + Vector2(0.035, 0) * u, Color(1.0, 0.65, 0.2), 0.009 * u)
	# de zee
	var ver := Color(0.36, 0.17, 0.34)
	var dicht := Color(0.05, 0.07, 0.2)
	_stad.draw_polygon([Vector2(0, zee), Vector2(m.x, zee), Vector2(m.x, kade), Vector2(0, kade)], [ver, ver, dicht, dicht])
	# Turbo Stad: twee rijen gebouwen. Alle ramen samen zijn één tekenopdracht.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for rij in 2:
		var ramen := PackedVector2Array()
		var spiegel := PackedVector2Array()
		var kleur := Color(0.13, 0.1, 0.27) if rij == 0 else Color(0.07, 0.06, 0.17)
		var x := m.x * (0.36 if rij == 0 else 0.42)
		while x < m.x:
			var b := rng.randf_range(0.055, 0.1) * u
			var top := 0.3 + 0.24 * sin(PI * clampf((x / m.x - 0.36) / 0.72, 0.0, 1.0))
			var h := rng.randf_range(0.55, 1.0) * top * (1.0 if rij == 0 else 0.62) * u
			_stad.draw_rect(Rect2(x, zee - h, b + 1.0, h), kleur)
			if rng.randf() < 0.4:                # antenne of trapje op het dak
				_stad.draw_rect(Rect2(x + b * 0.45, zee - h - 0.04 * u, 0.004 * u, 0.04 * u), kleur)
			else:
				_stad.draw_rect(Rect2(x + b * 0.25, zee - h - 0.012 * u, b * 0.5, 0.013 * u), kleur)
			var stap := 0.0165 * u
			for ix in int(b / stap) - 1:
				for iy in int(h / stap / 1.25) - 1:
					if rng.randf() < 0.36:
						var p := Vector2(x + stap * (ix + 0.75), zee - h + stap * 1.25 * (iy + 0.7))
						ramen.append_array([p, p + Vector2(0, 0.0095 * u)])
			spiegel.append_array([Vector2(x + b * 0.5, zee + 0.012 * u), Vector2(x + b * 0.5, zee + 0.012 * u + h * 0.22)])
			x += b * rng.randf_range(1.0, 1.25)
		_stad.draw_multiline(ramen, Color(1.0, 0.8, 0.42, 0.55 if rij == 0 else 0.9), 0.0075 * u)
		_stad.draw_multiline(spiegel, Color(1.0, 0.7, 0.4, 0.07), 0.05 * u)
	# de kade, met paaltjes
	_stad.draw_rect(Rect2(0, kade, m.x, m.y - kade), Color(0.16, 0.14, 0.22))
	_stad.draw_rect(Rect2(0, kade, m.x, 0.012 * u), Color(0.36, 0.31, 0.42))
	for i in int(m.x / (0.16 * u)) + 1:
		_stad.draw_rect(Rect2((i + 0.4) * 0.16 * u, kade - 0.022 * u, 0.02 * u, 0.024 * u), Color(0.36, 0.31, 0.42))


## Elke vuurpijl volgt helemaal uit de tijd. Een hele knal is één tekenopdracht.
func _teken_vuur() -> void:
	var m := _vuur.size
	var u := m.y
	var k := _krater(m)
	_vuur.draw_circle(k, (0.075 + 0.008 * sin(_tijd * 3.0)) * u, Color(1.0, 0.4, 0.1, 0.22))
	for i in 9:
		var t := fposmod(_tijd * 0.11 + i / 9.0, 1.0)
		_vuur.draw_circle(k + Vector2(t * t * 0.16 + sin(i * 2.4 + _tijd * 0.5) * 0.012, -t * 0.3) * u, (0.018 + 0.05 * t) * u,
			Color(0.62, 0.5, 0.56).lerp(Color(0.3, 0.25, 0.4), t) * Color(1, 1, 1, 0.5 * sin(PI * minf(1.0, t * 1.15 + 0.08))))
	for baan in 5:
		var duur := 2.5 + baan * 0.23
		var t := _tijd + baan * 1.13
		var nr := hash(Vector2i(baan, int(t / duur)))
		t = fmod(t, duur)
		var doel := Vector2(m.x * (0.06 + 0.88 * ((baan + 0.5) / 5.0 + 0.1 * sin(nr % 97))), (0.1 + 0.24 * ((nr / 97) % 50) / 50.0) * u)
		var kleur: Color = VUUR[(nr / 7) % VUUR.size()]
		if t < 0.7:                              # de pijl gaat omhoog
			var p := Vector2(doel.x, lerpf(ZEE * u, doel.y, 1.0 - pow(1.0 - t / 0.7, 2.0)))
			_vuur.draw_line(p, p + Vector2(0, 0.035 * u), Color(1, 0.85, 0.6, 0.8), 0.004 * u)
			continue
		t = (t - 0.7) / 1.6
		if t >= 1.0:
			continue
		if t < 0.12:
			_vuur.draw_circle(doel, 0.05 * u * (1.0 - t * 5.0), Color(1, 1, 0.9, 0.7))
		var strepen := PackedVector2Array()
		var ver := 1.0 - pow(1.0 - t, 3.0)
		var vorig := 1.0 - pow(1.0 - maxf(t - 0.09, 0.0), 3.0)
		var groot := (0.13 + 0.07 * ((nr / 13) % 10) / 10.0) * u
		for i in 30:
			var r := Vector2.from_angle(i * TAU / 30.0) * groot * (1.0 if i % 2 else 0.62)
			strepen.append_array([doel + r * vorig + Vector2(0, vorig * t * 0.05 * u), doel + r * ver + Vector2(0, t * t * 0.07 * u)])
		_vuur.draw_multiline(strepen, Color(kleur, pow(1.0 - t, 0.7)), 0.0045 * u)


# ---------------------------------------------------------------- poppetjes en tekst

func _teken() -> void:
	match _deel:
		Deel.TEAM:
			if _deel_tijd < INTRO:
				_teken_titel()
			else:
				_teken_lid()
		Deel.ROL:
			_teken_rol(ROL, ROL_TIJD)
		Deel.CREDITS:
			_teken_rol(CREDITS, CREDITS_TIJD)
		Deel.CIJFERS:
			_teken_cijfers()
	if _tijd > WACHT:
		var hint := "Enter of A: verder spelen" if _deel == Deel.CIJFERS else "Enter of A: verder     Esc: overslaan"
		if _los:
			hint = "Enter of A: terug naar het menu"
		_tekst(hint, Rect2(0, _doek.size.y * 0.985, _doek.size.x, 0), 16, Color(1, 1, 1, 0.65 * minf(1.0, _tijd - WACHT)), 4)


func _teken_titel() -> void:
	var m := _doek.size
	var a := minf(1.0, (INTRO - _deel_tijd) / 0.3)
	var groei := 1.0 - pow(1.0 - minf(1.0, _deel_tijd / 0.7), 3.0)
	_frikandel(Vector2(m.x * 0.5, m.y * 0.77), m.y * 0.36 * groei, a)
	_tekst("Het is gelukt!", Rect2(0, m.y * 0.24, m.x, 0), 76, Color(GOUD, a), 14)
	_tekst("De Gouden Frikandel is van het team. Hoe liep het af?", Rect2(0, m.y * 0.33, m.x, 0), 28, Color(1, 1, 1, a * clampf(_deel_tijd * 2.0 - 1.0, 0.0, 1.0)))


func _teken_lid() -> void:
	var m := _doek.size
	var t := _deel_tijd - INTRO
	var nr := mini(int(t / PER_LID), Team.LEDEN.size() - 1)
	t -= nr * PER_LID
	var id: String = Team.LEDEN.keys()[nr]
	var erin := 1.0 - pow(1.0 - clampf(t / 0.45, 0.0, 1.0), 3.0)
	var eruit := pow(clampf((t - PER_LID + 0.3) / 0.3, 0.0, 1.0), 2.0)
	var x := m.x * (0.27 - 0.55 * (1.0 - erin) - 0.55 * eruit)
	var kleur := Color(Team.LEDEN[id].uiterlijk.shirt).lightened(0.25)
	_doek.draw_circle(Vector2(x, m.y * 0.55), m.y * 0.33, Color(kleur, 0.35))
	_doek.draw_circle(Vector2(x, m.y * 0.55), m.y * 0.28, Color(kleur, 0.35))
	_popje(id, Vector2(x, m.y * 0.93), m.y * 0.3, false)
	var a := erin * (1.0 - eruit)
	var vak := Rect2(m.x * 0.47 + 60.0 * (1.0 - erin), m.y * 0.33, m.x * 0.48, m.y * 0.34)
	_paneel(vak, a)
	_doek.draw_rect(Rect2(vak.position + Vector2(0, 24), Vector2(7, vak.size.y - 48)), Color(kleur, a))
	var binnen := vak.grow_individual(-34, 0, -24, 0)
	_tekst(Team.LEDEN[id].naam, Rect2(binnen.position + Vector2(0, vak.size.y * 0.27), binnen.size), 42, Color(GOUD, a), 8, HORIZONTAL_ALIGNMENT_LEFT)
	_doek.draw_multiline_string(_font(), binnen.position + Vector2(0, vak.size.y * 0.48), AFLOOP[id], HORIZONTAL_ALIGNMENT_LEFT, binnen.size.x, _maat(27), -1, Color(1, 1, 1, a))


## Regels die omhoog rollen, voor de gekke aftiteling en voor de echte credits.
func _teken_rol(regels: Array, duur: float) -> void:
	var m := _doek.size
	var stap := m.y * 0.135
	var hoog := stap * regels.size()
	# De laatste regel blijft op het eind midden in beeld hangen.
	var y := lerpf(m.y * 0.85, m.y * 0.45 - hoog + stap, minf(1.0, _deel_tijd / (duur - 1.6)))
	_paneel(Rect2(m.x * 0.5 - m.y * 0.52, -40, m.y * 1.04, m.y * 0.79 + 40), 0.8 * minf(1.0, _deel_tijd * 2.0))
	for regel: Array in regels:
		var a := minf(smoothstep(0.02, 0.12, y / m.y), 1.0 - smoothstep(0.64, 0.72, y / m.y))
		if a > 0.0:
			_tekst(regel[0], Rect2(0, y, m.x, 0), 20, Color(GOUD, a), 0)
			var groot: int = regel[2] if regel.size() > 2 else 32
			_tekst(regel[1], Rect2(0, y + m.y * 0.047 + _maat(groot - 32) * 0.8, m.x, 0), groot, Color(1, 1, 1, a), 0)
		y += stap
	var i := 0
	for id: String in Team.LEDEN:                # het team wandelt over de kade
		var x := fposmod(_deel_tijd * 0.11 - i * 0.17, 1.55) - 0.1
		if x < 1.1:
			_popje(id, Vector2(x * m.x, m.y * 0.945), m.y * 0.085, true, true)
		i += 1


func _teken_cijfers() -> void:
	var m := _doek.size
	var alles := spel.missies.lijst.size()
	var over := spel.missies.lijst.filter(func(q): return not spel.missies.gedaan.has(q.id)).size()
	var minuten := int(spel.speeltijd / 60.0)
	var uren := minuten / 60
	minuten %= 60
	var duur := "%d %s" % [minuten, "minuut" if minuten == 1 else "minuten"]
	if uren > 0:
		duur = "%d uur en %s" % [uren, duur]
	var vak := Rect2(m.x * 0.5 - m.y * 0.5, m.y * 0.06, m.y, m.y * 0.66)
	_paneel(vak, minf(1.0, _deel_tijd * 2.0))
	_tekst("EINDE", Rect2(0, m.y * 0.205, m.x, 0), 92, Color(GOUD, minf(1.0, _deel_tijd * 2.0)), 14)
	var y := m.y * 0.3
	var i := 0
	for regel: Array in [["Speeltijd", duur], ["Geld op de bank", Winkels.euro(spel.geld)], ["Missies gedaan", "%d van %d" % [alles - over, alles]], ["Eigen huizen", str(spel.bezit.huizen.size())]]:
		var a := clampf(_deel_tijd * 3.0 - 1.0 - i, 0.0, 1.0)
		var rij := Rect2(vak.position.x + m.y * 0.1, y, vak.size.x - m.y * 0.2, 0)
		_tekst(regel[0], rij, 27, Color(0.78, 0.82, 0.95, a), 0, HORIZONTAL_ALIGNMENT_LEFT)
		_tekst(regel[1], rij, 27, Color(1, 1, 1, a), 0, HORIZONTAL_ALIGNMENT_RIGHT)
		_doek.draw_line(rij.position + Vector2(0, m.y * 0.018), rij.position + Vector2(rij.size.x, m.y * 0.018), Color(1, 1, 1, 0.12 * a), 1.0)
		y += m.y * 0.068
		i += 1
	var a := clampf(_deel_tijd * 3.0 - 6.0, 0.0, 1.0)
	var zin := "Alles gedaan! Zelfs Inspecteur Snor klapt voor je. Zachtjes."
	if over > 0:
		zin = "Er wacht nog %s op je. De telefoon trilt al." % ("1 missie" if over == 1 else "%d missies" % over)
	_tekst(zin, Rect2(0, m.y * 0.61, m.x, 0), 25, Color(0.6, 1.0, 0.6, a) if over == 0 else Color(1, 0.9, 0.6, a), 0)
	_tekst("Bedankt voor het spelen!", Rect2(0, m.y * 0.67, m.x, 0), 21, Color(1, 1, 1, a), 0)
	_frikandel(Vector2(m.x * 0.5, m.y * 0.885), m.y * 0.13, 1.0)
	i = 0
	for id: String in Team.LEDEN:                # om de beurt een sprongetje, met de frikandel in het midden
		var x := 0.5 + (i - 2.5 + (0.4 if i > 2 else -0.4)) * 0.14
		var sprong := maxf(0.0, sin(_tijd * 5.0 - i * 0.9)) * 0.035
		_popje(id, Vector2(x * m.x, (0.95 - sprong) * m.y), m.y * 0.093, true)
		i += 1


func _font() -> Font:
	return ThemeDB.fallback_font


## Lettergrootte die meegroeit met het scherm.
func _maat(grootte: int) -> int:
	return roundi(grootte * minf(_doek.size.x / 1280.0, _doek.size.y / 720.0))


func _tekst(tekst: String, vak: Rect2, grootte: int, kleur: Color, rand := 6, plek := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if kleur.a <= 0.0:
		return
	if rand > 0:
		_doek.draw_string_outline(_font(), vak.position, tekst, plek, vak.size.x, _maat(grootte), _maat(rand), Color(0.05, 0.04, 0.15, kleur.a))
	_doek.draw_string(_font(), vak.position, tekst, plek, vak.size.x, _maat(grootte), kleur)


func _paneel(vak: Rect2, a: float) -> void:
	var stijl := StyleBoxFlat.new()
	stijl.bg_color = Color(0.04, 0.04, 0.13, 0.82 * a)
	stijl.set_corner_radius_all(22)
	_doek.draw_style_box(stijl, vak)


## De Gouden Frikandel op zijn sokkel, `h` hoog; `p` = midden onderaan de frikandel.
func _frikandel(p: Vector2, h: float, a: float) -> void:
	for i in 10:                                 # draaiende stralen
		var r := Vector2.from_angle(_tijd * 0.4 + i * TAU / 10.0) * h * 0.95
		_doek.draw_colored_polygon([p + Vector2(0, -h * 0.35), p + Vector2(0, -h * 0.35) + r.rotated(0.13), p + Vector2(0, -h * 0.35) + r.rotated(-0.13)] if h > 1.0 else [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN], Color(1, 0.9, 0.4, 0.16 * a))
	var schuin := Vector2(0.42, -0.3).rotated(sin(_tijd * 2.0) * 0.08) * h
	var midden := p + Vector2(0, -h * 0.36)
	for laag: Array in [[0.24, Color(0.62, 0.38, 0.05), Vector2.ZERO], [0.2, Color(0.98, 0.72, 0.15), Vector2.ZERO], [0.05, Color(1, 0.96, 0.7), Vector2(-0.03, -0.05)]]:
		var kleur := Color(laag[1], a)
		var d: Vector2 = laag[2] * h
		_doek.draw_line(midden - schuin + d, midden + schuin + d, kleur, laag[0] * h)
		_doek.draw_circle(midden - schuin + d, laag[0] * h * 0.5, kleur)
		_doek.draw_circle(midden + schuin + d, laag[0] * h * 0.5, kleur)
	_doek.draw_rect(Rect2(p + Vector2(-0.3, 0.06) * h, Vector2(0.6, 0.1) * h), Color(0.75, 0.72, 0.82, a))
	_doek.draw_rect(Rect2(p + Vector2(-0.22, 0.16) * h, Vector2(0.44, 0.3) * h), Color(0.55, 0.52, 0.65, a))


# ---------------------------------------------------------------- een poppetje van voren (maten in meters, net als Poppetje3D)

func _popje(id: String, voet: Vector2, schaal: float, plat: bool, loopt := false) -> void:
	var d: Dictionary = Team.LEDEN[id]
	var haar := Color(d.uiterlijk.haar)
	var shirt := Color(d.uiterlijk.shirt)
	var broek := Color(d.uiterlijk.broek)
	var huid: Color = d.huid
	var kapsel: int = d.uiterlijk.kapsel
	var donker := Color(0.08, 0.08, 0.1)
	var t := _tijd + id.length() * 0.7
	_plat = plat
	_basis = Transform2D(0.0, Vector2(d.vorm.z, d.vorm.y) * schaal, 0.0, voet)
	_doek.draw_set_transform_matrix(_basis)
	_doek.draw_colored_polygon([Vector2(-0.42, 0), Vector2(-0.3, -0.04), Vector2(0.3, -0.04), Vector2(0.42, 0), Vector2(0.3, 0.05), Vector2(-0.3, 0.05)], Color(0, 0, 0, 0.3))
	for kant: float in [-1.0, 1.0]:
		var stap := maxf(0.0, sin(t * 9.0) * kant) * 0.12 if loopt else 0.0
		_blok(Vector2(kant * 0.12, -0.46 - stap), Vector2(0.19, 0.76), broek)
		_blok(Vector2(kant * 0.13, -0.05 - stap), Vector2(0.22, 0.1), donker)
	var wip := absf(sin(t * (9.0 if loopt else 4.0))) * 0.025
	_doek.draw_set_transform_matrix(_basis * Transform2D(0.0, Vector2(0, -wip)))
	if kapsel == 1:                              # lang haar hangt achter de rug
		_blok(Vector2(0, -1.5), Vector2(0.44, 0.58), haar.darkened(0.15))
	elif kapsel == 3:
		_blok(Vector2(0, -1.7), Vector2(0.52, 0.42), haar.darkened(0.1))
	_blok(Vector2(0, -1.12), Vector2(0.48, 0.62), shirt)
	# armen: hoek 0 = naar beneden, PI = omhoog
	var zwaai := sin(t * 9.0) * 0.3 if loopt else 0.12
	var links := zwaai
	var rechts := -zwaai if loopt else 0.12
	if not loopt:
		match id:
			"tim":
				links = -0.35
				rechts = -0.35
			"pien":
				rechts = 2.7
			"kees", "sanne":
				rechts = 2.6 if plat else 1.75 + sin(t * 3.0) * 0.08
			"bas":
				links = 2.85
				rechts = 2.85
			"oma":
				links = 2.5 + sin(t * 9.0) * 0.3
				rechts = 0.5
	var hand := _arm(1.0, rechts, wip, shirt, huid)
	_arm(-1.0, links, wip, shirt, huid)
	_doek.draw_set_transform_matrix(_basis * Transform2D(0.0, Vector2(0, -wip)))
	# hoofd
	_blok(Vector2(0, -1.6), Vector2(0.32, 0.33), huid)
	match kapsel:
		0, 1:
			_blok(Vector2(0, -1.78), Vector2(0.35, 0.1), haar)
			_doek.draw_rect(Rect2(-0.175, -1.76, 0.05, 0.16 if kapsel == 0 else 0.4), haar)
			if kapsel == 1:
				_doek.draw_rect(Rect2(0.125, -1.76, 0.05, 0.4), haar)
		2:
			_blok(Vector2(0, -1.86), Vector2(0.07, 0.2), haar)
		3:
			_blok(Vector2(0, -1.82), Vector2(0.44, 0.17), haar)
		4:
			_blok(Vector2(0, -1.8), Vector2(0.35, 0.13), shirt.darkened(0.2))
			_doek.draw_rect(Rect2(-0.17, -1.745, 0.34, 0.045), shirt.darkened(0.45))
	match d.extra as String:
		"baard":
			_doek.draw_rect(Rect2(-0.16, -1.55, 0.32, 0.17), haar)
		"bril":
			_blok(Vector2(0, -2.0), Vector2(0.18, 0.18), haar)
			_doek.draw_line(Vector2(-0.13, -1.62), Vector2(0.13, -1.62), donker, 0.018)
			for kant: float in [-1.0, 1.0]:
				_doek.draw_rect(Rect2(kant * 0.075 - 0.055, -1.67, 0.11, 0.1), Color(0.8, 0.9, 1.0))
		"pilotenbril":
			_doek.draw_rect(Rect2(-0.175, -1.76, 0.35, 0.05), donker)
			for kant: float in [-1.0, 1.0]:
				_doek.draw_rect(Rect2(kant * 0.08 - 0.065, -1.79, 0.13, 0.1), Color(0.45, 0.75, 0.9))
			_blok(Vector2(0, -1.41), Vector2(0.44, 0.1), Color(0.9, 0.3, 0.2))
			_doek.draw_rect(Rect2(0.08, -1.38, 0.1, 0.32), Color(0.8, 0.25, 0.17))
		"masker":
			_doek.draw_rect(Rect2(-0.165, -1.68, 0.33, 0.11), donker)
	var dicht := fmod(t, 2.7) < 0.12               # knipperen
	for kant: float in [-1.0, 1.0]:
		_doek.draw_rect(Rect2(kant * 0.075 - 0.02, -1.65 if not dicht else -1.625, 0.04, 0.06 if not dicht else 0.015), donker if d.extra != "masker" else Color.WHITE)
	_doek.draw_arc(Vector2(0, -1.535), 0.055, 0.25, PI - 0.25, 6, Color(0.45, 0.12, 0.12), 0.022)
	if not plat:
		_spullen(id, hand, wip, t)
	_doek.draw_set_transform_matrix(Transform2D())


## Tekent een arm en geeft de plek van de hand.
func _arm(kant: float, hoek: float, wip: float, shirt: Color, huid: Color) -> Vector2:
	var schouder := Transform2D(-kant * hoek, Vector2(kant * 0.31, -1.37 - wip))
	_doek.draw_set_transform_matrix(_basis * schouder)
	_blok(Vector2(0, 0.41), Vector2(0.12, 0.34), huid)
	_blok(Vector2(0, 0.12), Vector2(0.15, 0.32), shirt.darkened(0.08))
	return schouder * Vector2(0, 0.56)


## Een blok: van voren, met een donkere zijkant en een lichte bovenkant.
func _blok(midden: Vector2, maat: Vector2, kleur: Color) -> void:
	var r := Rect2(midden - maat * 0.5, maat)
	_doek.draw_rect(r, kleur)
	if _plat:
		return
	var d := Vector2(0.045, -0.03)
	var rb := Vector2(r.end.x, r.position.y)
	_doek.draw_colored_polygon([rb, rb + d, r.end + d, r.end], kleur.darkened(0.35))
	_doek.draw_colored_polygon([r.position, r.position + d, rb + d, rb], kleur.lightened(0.22))


## Wat iemand vasthoudt als die groot in beeld staat.
func _spullen(id: String, hand: Vector2, wip: float, t: float) -> void:
	var donker := Color(0.12, 0.12, 0.15)
	var staal := Color(0.72, 0.75, 0.82)
	match id:
		"tim":                                   # een stuur, zonder auto
			_doek.draw_set_transform_matrix(_basis * Transform2D(sin(t * 2.5) * 0.5, Vector2(0, -0.9 - wip)))
			_doek.draw_arc(Vector2.ZERO, 0.22, 0, TAU, 28, donker, 0.055)
			_doek.draw_line(Vector2(-0.2, 0), Vector2(0.2, 0), donker, 0.045)
			_doek.draw_line(Vector2.ZERO, Vector2(0, 0.2), donker, 0.045)
			_doek.draw_circle(Vector2.ZERO, 0.06, Color(0.85, 0.2, 0.15))
		"pien":                                  # een vliegtuigje dat rondjes draait
			var p := Vector2(0.15 + cos(t * 2.0) * 0.75, -2.12 + sin(t * 4.0) * 0.06)
			var kant := -1.0 if sin(t * 2.0) > 0.0 else 1.0
			_doek.draw_set_transform_matrix(_basis * Transform2D(0.0, Vector2(kant, 1.0) * 0.8, 0.0, p))
			_doek.draw_colored_polygon([Vector2(-0.3, -0.13), Vector2(-0.2, -0.13), Vector2(-0.12, -0.04), Vector2(0.2, -0.06), Vector2(0.27, 0.0), Vector2(0.2, 0.06), Vector2(-0.24, 0.03)], Color(0.92, 0.3, 0.22))
			_doek.draw_rect(Rect2(-0.08, -0.01, 0.2, 0.035), Color(1, 0.9, 0.5))
			_doek.draw_line(Vector2(0.29, -0.12 * sin(t * 40.0)), Vector2(0.29, 0.12 * sin(t * 40.0)), staal, 0.02)
		"kees":                                  # een spartelende kabeljauw
			_doek.draw_set_transform_matrix(_basis * Transform2D(sin(t * 11.0) * 0.18, hand))
			var vis := Color(0.55, 0.68, 0.72)
			_doek.draw_colored_polygon([Vector2(0, -0.04), Vector2(0.1, 0.12), Vector2(0.12, 0.3), Vector2(0.03, 0.55), Vector2(0.13, 0.7), Vector2(-0.13, 0.7), Vector2(-0.03, 0.55), Vector2(-0.12, 0.3), Vector2(-0.1, 0.12)], vis)
			_doek.draw_colored_polygon([Vector2(-0.12, 0.28), Vector2(-0.2, 0.42), Vector2(-0.07, 0.42)], vis.darkened(0.25))
			_doek.draw_circle(Vector2(0.045, 0.1), 0.03, Color.WHITE)
			_doek.draw_circle(Vector2(0.045, 0.1), 0.014, donker)
		"sanne":                                 # een veel te grote sleutel
			_doek.draw_set_transform_matrix(_basis * Transform2D(0.25 + sin(t * 3.0) * 0.12, hand))
			_doek.draw_line(Vector2(0, 0.1), Vector2(0, -0.6), GOUD, 0.06)
			_doek.draw_line(Vector2(0, -0.56), Vector2(0.17, -0.56), GOUD, 0.06)
			_doek.draw_line(Vector2(0, -0.42), Vector2(0.13, -0.42), GOUD, 0.06)
			_doek.draw_arc(Vector2(0, 0.2), 0.1, 0, TAU, 20, GOUD, 0.055)
		"bas":                                   # een halter, met één vinger als het moet
			_doek.draw_set_transform_matrix(_basis * Transform2D(sin(t * 2.0) * 0.04, Vector2(0, hand.y)))
			_doek.draw_line(Vector2(-0.8, 0), Vector2(0.8, 0), staal, 0.05)
			for kant: float in [-1.0, 1.0]:
				_blok(Vector2(kant * 0.62, 0), Vector2(0.09, 0.46), donker.lightened(0.12))
				_blok(Vector2(kant * 0.73, 0), Vector2(0.08, 0.32), donker.lightened(0.2))
		"oma":                                   # haar handtas
			_doek.draw_set_transform_matrix(_basis * Transform2D(sin(t * 4.0) * 0.1, hand))
			_doek.draw_arc(Vector2(0, 0.14), 0.11, PI, TAU, 10, donker, 0.025)
			_blok(Vector2(0, 0.26), Vector2(0.36, 0.25), Color(0.55, 0.16, 0.24))
			_doek.draw_circle(Vector2(0, 0.17), 0.028, GOUD)
