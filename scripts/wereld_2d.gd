class_name Wereld2D
extends Node2D
## De 2D-weergave: alles van bovenaf. De grond komt uit Grond2D (chunks met een shader),
## de auto wordt in code getekend.

const PX := 10.0   ## pixels per meter

var spel: Spel
var _autos: Autos2D
var _schaduw_node: Node2D
var _schaduw_van: Auto
var _speler_node: Node2D
var _mensen: Voetgangers2D
var _dieren := Dieren2D.new()
var trilling: Trilling
var _camera: Camera2D
var _grond: Grond2D
var _natuur: Natuur2D
var _winkels: Winkels2D
var _neerslag := Neerslag2D.new()


func start(s: Spel) -> void:
	spel = s
	_grond = Grond2D.new()
	_grond.name = "Grond"
	add_child(_grond)
	_grond.start(spel.terrein, spel.gebouwen)

	var vliegveld := Vliegveld2D.new()
	vliegveld.hekken = spel.gebouwen.hekken
	vliegveld.name = "Vliegveld"
	add_child(vliegveld)
	var shitea := Shitea2D.new()
	shitea.spel = spel
	add_child(shitea)
	add_child(Dierentuin2D.new())
	var oudjaar := Oudjaar2D.new()
	oudjaar.spel = spel
	add_child(oudjaar)
	var kamelen := Kamelen2D.new()
	kamelen.spel = spel
	add_child(kamelen)
	var slee := Slee2D.new()
	slee.spel = spel
	add_child(slee)
	var skipiste := Skipiste2D.new()
	skipiste.spel = spel
	add_child(skipiste)
	var camping := Camping2D.new()
	camping.spel = spel
	add_child(camping)
	var hondenshow := Hondenshow2D.new()
	hondenshow.spel = spel
	add_child(hondenshow)
	var zwembad := Zwembad2D.new()
	zwembad.spel = spel
	add_child(zwembad)
	var achtbaan := Achtbaan2D.new()
	achtbaan.spel = spel
	add_child(achtbaan)
	var circuit := Circuit2D.new()
	circuit.spel = spel
	add_child(circuit)
	var kermis := Kermis2D.new()
	kermis.spel = spel
	add_child(kermis)
	var boerderijen := Boerderijen2D.new()
	boerderijen.name = "Boerderijen"
	add_child(boerderijen)
	boerderijen.start(spel)
	var eilanden := Eilanden2D.new()
	eilanden.name = "Eilanden"
	add_child(eilanden)
	eilanden.start(spel)

	# City Platzak en het politiebureau: de naam op het dak.
	if spel.gebouwen.winkelcentrum:
		_naam_op_dak("City Platzak", spel.gebouwen.winkelcentrum.pos, 64, Color(0.9, 0.2, 0.35))
	_naam_op_dak("ZIEKENHUIS", spel.gezond.ziekenhuis.pos, 34, Color(0.85, 0.12, 0.15))
	for b in spel.bureaus.lijst:
		_naam_op_dak("POLITIE", b.gebouw.pos, 40 if b == spel.bureaus.lijst[0] else 26, Color(0.15, 0.3, 0.8))

	var winkels := Winkels2D.new()
	winkels.name = "Winkels"
	add_child(winkels)
	winkels.start(spel)
	_winkels = winkels
	var doel := Doel2D.new()
	doel.name = "MissieDoel"
	add_child(doel)
	doel.start(spel)
	var haltes := Haltes2D.new()
	haltes.name = "Haltes"
	add_child(haltes)
	haltes.start(spel)

	_maak_magneet(false)
	_schaduw_node = Node2D.new()
	_schaduw_node.name = "AutoSchaduw"
	_schaduw_node.draw.connect(func():
		for r in Autos2D.vorm(spel.auto):
			_schaduw_node.draw_rect(Rect2(r.position * PX, r.size * PX), Color(0, 0, 0, 0.28)))
	add_child(_schaduw_node)

	_autos = Autos2D.new()
	_autos.name = "Autos"
	add_child(_autos)
	_autos.start(spel)

	var lichten := Stoplichten2D.new()
	lichten.name = "Stoplichten"
	add_child(lichten)
	lichten.start(spel)
	_mensen = Voetgangers2D.new()
	var slakhaltes := Treintje2D.new()
	slakhaltes.spel = spel
	add_child(slakhaltes)
	move_child(slakhaltes, _autos.get_index())
	_mensen.name = "Voetgangers"
	var optocht := Optocht2D.new()
	optocht.spel = spel
	add_child(optocht)
	add_child(_mensen)
	_mensen.start(spel)
	var school := Hondenschool2D.new()
	school.spel = spel
	add_child(school)
	var schat := Schatjacht2D.new()
	schat.spel = spel
	add_child(schat)
	var tempel := Tempel2D.new()
	tempel.spel = spel
	add_child(tempel)
	var zaak := Frikandelzaak2D.new()
	zaak.spel = spel
	add_child(zaak)
	var ontsnapt := Ontsnapping2D.new()
	ontsnapt.spel = spel
	add_child(ontsnapt)
	var roof := Treinroof2D.new()
	roof.spel = spel
	roof.z_index = 1
	add_child(roof)
	var kraam := Kraam2D.new()
	kraam.spel = spel
	add_child(kraam)
	var zeepkist := Zeepkist2D.new()
	zeepkist.spel = spel
	add_child(zeepkist)
	var boomhut := Boomhut2D.new()
	boomhut.spel = spel
	add_child(boomhut)
	_dieren.name = "Dieren"
	add_child(_dieren)
	_dieren.start(spel)
	var politie := Politie2D.new()
	politie.name = "Politie"
	add_child(politie)
	politie.start(spel)
	var gadgets := Gadgets2D.new()
	gadgets.name = "Gadgets"
	add_child(gadgets)
	gadgets.start(spel)
	var bezorg := Bezorg2D.new()
	bezorg.name = "Bezorgdienst"
	add_child(bezorg)
	bezorg.start(spel)
	var cellen := Gevangenis2D.new()
	cellen.name = "Gevangenis"
	add_child(cellen)
	cellen.start(spel)
	var rook := Rook2D.new()
	rook.name = "Rook"
	add_child(rook)
	rook.start(spel)
	var knal := Knal2D.new()
	knal.name = "Knal"
	add_child(knal)
	knal.start(spel)
	var lucht := Lucht2D.new()
	lucht.name = "Lucht"
	add_child(lucht)
	lucht.start(spel)
	var hulp := Hulp2D.new()
	hulp.name = "Hulp"
	add_child(hulp)
	hulp.start(spel)
	var kraak := Kraak2D.new()
	kraak.name = "Kraak"
	add_child(kraak)
	kraak.start(spel)

	_maak_magneet(true)
	_speler_node = Node2D.new()
	_speler_node.name = "Speler"
	_speler_node.draw.connect(func(): _teken_speler())
	add_child(_speler_node)

	# Boomkruinen komen over de auto heen; hun schaduwen eronder.
	_natuur = Natuur2D.new()
	_natuur.name = "Natuur"
	add_child(_natuur)
	_natuur.start(spel.natuur)
	move_child(_natuur.schaduw_laag, _grond.get_index() + 1)

	var spoor := Spoor2D.new()
	spoor.name = "Spoor"
	add_child(spoor)
	move_child(spoor, _autos.get_index())      # onder de auto's; z_index tilt het viaduct eroverheen
	spoor.start(spel)
	var kazerne := Kazerne2D.new()
	kazerne.name = "Kazerne"
	add_child(kazerne)
	move_child(kazerne, _autos.get_index())    # de vloer onder de auto's, het dak eroverheen
	kazerne.start(spel)
	add_child(kazerne.boven)                    # de slaapkamer: over de wagens, maar onder de mensen
	move_child(kazerne.boven, _autos.get_index() + 1)

	var licht := Lichten2D.new()
	licht.name = "Lichten"
	add_child(licht)
	licht.start(spel)

	_neerslag.name = "Neerslag"
	add_child(_neerslag)
	_neerslag.start(spel)

	_camera = Camera2D.new()
	_camera.zoom = Vector2(1.2, 1.2)
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = 6.0
	add_child(_camera)


func zet_actief(aan: bool) -> void:
	visible = aan
	_camera.enabled = aan
	_neerslag.visible = aan            # een CanvasLayer verstopt zich niet vanzelf mee
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	if aan:
		_process(1.0)      # 1 seconde: de zoom staat meteen goed
		_camera.reset_smoothing()
		_grond.laad_alles()
		_natuur.laad_alles()


func _process(dt: float) -> void:
	if spel == null:
		return
	var a := spel.auto
	# Hoe hoger boven de grond, hoe groter de auto en hoe verder de schaduw weg schuift.
	var lucht := maxf(0.0, a.hoogte - maxf(Terrein.WATER, spel.terrein.hoogte(a.pos)))   # op een dak: groter, want dichterbij
	var auto_node := _autos.node(a)
	auto_node.position = a.pos * PX
	auto_node.rotation = a.hoek
	auto_node.scale = Vector2.ONE * (1.0 + minf(lucht, 15.0) * 0.04)
	_schaduw_node.position = a.pos * PX + Vector2(3, 3) + Vector2(1, 1) * minf(lucht, 28.0) * PX * 0.5
	auto_node.z_index = 1 if a.vliegt and lucht > 4.0 else 0       # over de boomkruinen heen
	_schaduw_node.rotation = a.hoek
	if a != _schaduw_van:
		_schaduw_van = a
		_schaduw_node.queue_redraw()
	_speler_node.visible = spel.optocht.op_wagen or spel.treintje.mee or spel.te_voet and not spel.reist() and not spel.hondenles.bezig() and spel.sneeuwballen.fase != Sneeuwballen.Fase.POP or spel.skien.racet() and spel.skien.bal <= 0.0 or spel.slee.rit > 0 or spel.kamelen.rit > 0
	if spel.te_voet:
		_speler_node.position = spel.speler.pos * PX
		_speler_node.rotation = spel.speler.hoek
		_speler_node.queue_redraw()
		var hoog := spel.gadgets.ruimte() if spel.speler.in_lucht else 0.0
		_speler_node.scale = Vector2.ONE * (1.0 + minf(hoog, 40.0) * 0.02 + (minf(hoog, 1.5) * 0.25 if spel.speler.springt else 0.0))
		_speler_node.z_index = 1 if hoog > 4.0 else 0
	# De camera kijkt een stukje vooruit, zodat je ziet waar je heen rijdt. Te voet zoomt hij in.
	_camera.position = (spel.speler.pos if spel.te_voet else a.pos + a.vooruit() * a.snelheid * 0.5) * PX
	if spel.ontsnapping.in_heli():                 # de lichtvlek is waar het om gaat
		_camera.position = a.pos.lerp(spel.ontsnapping.licht, 0.8) * PX
	if spel.oudjaar.fase == Oudjaar.Fase.SHOW and spel.oudjaar.op_plein():
		_camera.position.y += 17.0 * PX            # het vuurwerk knalt achter de klok
	_camera.zoom = _camera.zoom.lerp(Vector2.ONE * (3.3 if spel.treinroof.op_dak() else 5.0 if spel.kraam.bakt else 1.5 if spel.ontsnapping.in_heli() else (1.8 if spel.hondenles.zweeft() else 2.0) if spel.hondenles.bezig() else 1.4 if spel.oudjaar.fase == Oudjaar.Fase.SHOW and spel.oudjaar.op_plein() else 1.9 if spel.attracties.rit == Attracties.Rit.BOTS else 1.4 if spel.attracties.rit == Attracties.Rit.RAD else 1.3 if spel.attracties.rit == Attracties.Rit.SHOW else 1.5 if spel.zeepkist.in_kist() or spel.skien.racet() or spel.slee.rit > 0 or spel.kamelen.rit > 0 or spel.optocht.op_wagen or spel.treintje.mee else 0.85 if spel.reist() else 1.1 if spel.te_voet and _speler_node.z_index == 1 else 2.4 if spel.te_voet else 0.85 if a.vliegt and a.in_lucht else 1.2), minf(1.0, dt * 4.0))
	_camera.offset = trilling.duw() * 12.0 / _camera.zoom.x             # 12 pixels op het scherm
	_grond.zet_weer(spel.klimaat.nat, spel.klimaat.sneeuw_dek)
	_neerslag.werk_bij(_camera.get_screen_center_position() * _camera.zoom.x)
	_grond.focus = _camera.position / PX
	_grond.bereik = get_viewport_rect().size.length() * 0.5 / (PX * _camera.zoom.x)
	_natuur.focus = _grond.focus
	_winkels.focus = _grond.focus
	_winkels.bereik = _grond.bereik
	_mensen.focus = _grond.focus
	_dieren.focus = _grond.focus
	_dieren.bereik = _grond.bereik + 5.0
	_mensen.bereik = _grond.bereik + 5.0
	_natuur.bereik = _grond.bereik
	_natuur.zet_auto(spel.speler_pos())


func _teken_speler() -> void:
	var slaapt := spel.speler.slaapt
	if spel.speler.duikt:                      # recht is van boven klein, plat is lang
		var sp := spel.speler
		var lang := lerpf(0.35 + 0.65 * absf(sin(sp.salto)), 0.4, sp.opgerold)
		Voetgangers2D.teken(_speler_node, sp, Vector2.ZERO, PI if sin(sp.salto) >= 0.0 else 0.0, true, Vector2(lang, 0.6 + 0.5 * absf(cos(sp.schroef))))
		return
	if spel.speler.rolt:                       # van boven: lang, kort, lang, kort...
		var lang := cos(spel.speler.rol_hoek)
		for i in 5:
			_speler_node.draw_circle(Vector2(-6.0 - i * 5.0, sin(i * 2.4 + spel.speler.rol_hoek) * 4.0), 2.0 + i, Color(0.75, 0.7, 0.6, 0.35 - i * 0.06))
		Voetgangers2D.teken(_speler_node, spel.speler, Vector2.ZERO, 0.0 if lang < 0.0 else PI, true, Vector2(0.45 + 0.4 * absf(lang), 1.1))
		return
	if spel.slee.rit > 0:
		Slee2D.teken_slee(_speler_node, Color(0.85, 0.2, 0.2))
	if spel.speler.skiet:
		Skipiste2D.teken_skis(_speler_node)
	Voetgangers2D.teken(_speler_node, spel.speler, Vector2(-9.5, 0.0) if slaapt else Vector2.ZERO, 0.0, slaapt)
	if spel.hulp.dienst.helm():
		_speler_node.draw_circle(Vector2.ZERO, 2.9, Color(0.85, 0.14, 0.08))
		_speler_node.draw_line(Vector2(-2.6, 0.0), Vector2(2.6, 0.0), Color(0.98, 0.85, 0.3), 1.0)


func _naam_op_dak(tekst: String, plek: Vector2, grootte: int, kleur: Color) -> void:
	var naam := Label.new()
	naam.name = tekst.replace(" ", "")
	naam.text = tekst
	naam.add_theme_font_size_override("font_size", grootte)
	naam.add_theme_color_override("font_color", kleur)
	naam.add_theme_color_override("font_outline_color", Color.WHITE)
	naam.add_theme_constant_override("outline_size", 14)
	add_child(naam)
	naam.position = plek * PX - naam.get_combined_minimum_size() * 0.5


## De containers: wat stilstaat onder de auto's, wat aan de magneet hangt erboven.
func _maak_magneet(beweegt: bool) -> void:
	var m := Magneet2D.new()
	m.name = "Magneet" if beweegt else "Containers"
	m.spel = spel
	m.beweegt = beweegt
	add_child(m)
