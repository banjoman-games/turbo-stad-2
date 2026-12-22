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
const PRIJS := {"haar": 25, "kapsel": 40, "shirt": 30, "broek": 30}

signal veranderd                    ## de speler ziet er anders uit

var spel: Spel
var _winkel: Winkels.Winkel
var _pop := Poppetje.new()          ## het voorbeeld
var _model: Poppetje3D
var _kijker := SubViewport.new()
var _titel := Label.new()
var _lijst := VBoxContainer.new()
var _koop: Button
var _beeld := TextureRect.new()


func start(s: Spel) -> void:
	spel = s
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
	_pop = Poppetje.new()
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
		if _winkel.soort == Winkels.Soort.SPORTSCHOOL:       # op de loopband
			_pop.snelheid = _pop.ren_snelheid
			_pop.stap += dt * _pop.ren_snelheid


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pauze") or event.is_action_pressed("ui_cancel")):
		sluit()
		get_viewport().set_input_as_handled()


func _vul() -> void:
	_nieuw_model()
	for k in _lijst.get_children():
		_lijst.remove_child(k)
		k.queue_free()
	_titel.text = _winkel.naam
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
				_koop.text = "Trainen (€ %d)" % prijs
				_koop.disabled = spel.geld < prijs
	_tekst("Je hebt € %d" % spel.geld)
	var weg := _knop("Naar buiten", sluit)
	(func(): if weg.is_inside_tree(): (weg if _koop.disabled else _koop).grab_focus()).call_deferred()


func _train() -> void:
	if spel.betaal(Winkels.training_prijs(spel.speler.conditie)):
		spel.speler.zet_conditie(spel.speler.conditie + 1)
		_pop.zet_conditie(spel.speler.conditie)
	_vul()


## Een rij met  <  waarde  >  om door de keuzes te bladeren.
func _keuze(tekst: String, veld: String, keuzes: Array) -> void:
	var rij := HBoxContainer.new()
	var l := Label.new()
	l.text = "%s (€ %d)" % [tekst, PRIJS[veld]]
	l.custom_minimum_size.x = 170.0
	l.add_theme_font_size_override("font_size", 22)
	rij.add_child(l)
	var waarde := Label.new()
	waarde.custom_minimum_size.x = 150.0
	waarde.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	waarde.add_theme_font_size_override("font_size", 22)
	var nr := [0]
	for i in keuzes.size():
		if _gelijk(keuzes[i][1], _pop.get(veld)):
			nr[0] = i
	waarde.text = keuzes[nr[0]][0]
	var blader := func(stap: int):
		nr[0] = posmod(nr[0] + stap, keuzes.size())
		waarde.text = keuzes[nr[0]][0]
		_pop.set(veld, keuzes[nr[0]][1])
		_nieuw_model()
		_werk_prijs_bij()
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
	for veld: String in PRIJS:
		if not _gelijk(_pop.get(veld), spel.speler.get(veld)):
			som += PRIJS[veld]
	return som


func _koop_knop() -> void:
	_koop = _knop("", func():
		if prijs() > 0 and spel.betaal(prijs()):
			spel.speler.zet_uiterlijk(_pop.uiterlijk())
			veranderd.emit()
			_vul())
	_werk_prijs_bij()


func _werk_prijs_bij() -> void:
	var p := prijs()
	_koop.text = "Kies iets nieuws" if p == 0 else ("Kopen (€ %d)" % p if p <= spel.geld else "Te duur (€ %d)" % p)
	_koop.disabled = p == 0 or p > spel.geld


func _nieuw_model() -> void:
	if _model:
		_model.queue_free()
	_model = Poppetje3D.new()
	_kijker.add_child(_model)
	_model.start(_pop)


func _knop(tekst: String, actie: Callable) -> Button:
	var b := Button.new()
	b.text = tekst
	b.add_theme_font_size_override("font_size", 24)
	b.custom_minimum_size.y = 46.0
	b.pressed.connect(actie)
	_lijst.add_child(b)
	return b


func _tekst(tekst: String) -> void:
	var l := Label.new()
	l.text = tekst
	l.add_theme_font_size_override("font_size", 22)
	_lijst.add_child(l)
