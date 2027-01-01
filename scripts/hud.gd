class_name Hud
extends CanvasLayer
## Snelheidsmeter, hint, minikaart, grote kaart en de naam van het gebied. Ook geld en sterren.

var _knoppen := KnoppenInBeeld.new()
var _weergave := ""
var spel: Spel
var _snelheid: Label
var _info: Label
var _meter: Label
var _melding: Label
var _meter_tijd := 0.0
var _melding_tijd := 0.0
var _melding_sinds := 0.0
var _rij: Array[String] = []       ## meldingen die nog moeten komen
var _hint_tijd := 15.0           ## de uitleg bovenaan verdwijnt na een tijdje
var _gebied: Label
var _gebied_naam := ""
var _gebied_nieuw := ""
var _gebied_teller := 0.0       ## pas na even in een nieuw gebied komt de naam in beeld
var _gebied_tijd := 0.0
var grote_kaart: GroteKaart
var _kaarten := {}                 ## land -> Kaart
var _klok: Label
var _opdracht: Label              ## wat je voor de missie moet doen, met de klok
var _sms_tijd := 12.0             ## daarna een berichtje dat er een missie is
var _geld: Label
var _gepakt: Label
var _uitslag: Label                 ## MISSIE GESLAAGD! met eronder...
var _uitslag_klein: Label           ## ...de naam, of waarom het misging
var _uitslag_tijd := 0.0
var _flits: ColorRect
var _zwart: ColorRect             ## "GEPAKT!"


func start(s: Spel) -> void:
	spel = s
	_snelheid = _label(40, Vector2(-24, -24), HORIZONTAL_ALIGNMENT_RIGHT)
	_snelheid.anchor_left = 1.0
	_snelheid.anchor_right = 1.0
	_snelheid.anchor_top = 1.0
	_snelheid.anchor_bottom = 1.0
	_snelheid.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_snelheid.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info = _label(18, Vector2(16, 12), HORIZONTAL_ALIGNMENT_LEFT)

	# FPS-meter rechtsboven (F3)
	_meter = _label(16, Vector2(-16, 12), HORIZONTAL_ALIGNMENT_RIGHT)
	_meter.anchor_left = 1.0
	_meter.anchor_right = 1.0
	_meter.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	_geld = _label(30, Vector2(-24, 36), HORIZONTAL_ALIGNMENT_RIGHT)
	_geld.anchor_left = 1.0
	_geld.anchor_right = 1.0
	_geld.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_geld.add_theme_color_override("font_color", Color(0.55, 0.95, 0.5))

	_opdracht = _label(22, Vector2(16, 40), HORIZONTAL_ALIGNMENT_LEFT)
	_opdracht.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # niet door de sterren heen
	_opdracht.size.x = 520.0
	_opdracht.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))

	# Melding in het midden (bv. "Kwaliteit: Hoog")
	_melding = _label(28, Vector2(0, 150), HORIZONTAL_ALIGNMENT_CENTER)
	_melding.anchor_left = 0.5
	_melding.anchor_right = 0.5
	_melding.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_melding.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART       # lange zinnen over meer regels
	_melding.offset_left = -430.0
	_melding.offset_right = 430.0

	# Naam van het gebied, groot in beeld als je er binnenrijdt
	_gebied = _label(46, Vector2(0, -190), HORIZONTAL_ALIGNMENT_CENTER)
	_gebied.anchor_left = 0.5
	_gebied.anchor_right = 0.5
	_gebied.anchor_top = 1.0
	_gebied.anchor_bottom = 1.0
	_gebied.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_gebied.add_theme_color_override("font_color", Color(1.0, 0.92, 0.5))
	_gebied.modulate.a = 0.0

	_uitslag = _label(74, Vector2(0, 255), HORIZONTAL_ALIGNMENT_CENTER)
	_uitslag_klein = _label(30, Vector2(0, 350), HORIZONTAL_ALIGNMENT_CENTER)
	for l: Label in [_uitslag, _uitslag_klein]:
		l.anchor_left = 0.5
		l.anchor_right = 0.5
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		l.modulate.a = 0.0
	spel.missies.uitslag.connect(_toon_uitslag)

	var sterren := Sterren.new()
	sterren.name = "Sterren"
	add_child(sterren)
	sterren.start(spel)

	_klok = _label(22, Vector2(40, -214), HORIZONTAL_ALIGNMENT_LEFT)
	_klok.anchor_top = 1.0
	_klok.anchor_bottom = 1.0
	_klok.offset_top = -244.0
	_klok.offset_bottom = -212.0

	var mini := Minikaart.new()
	mini.name = "Minikaart"
	add_child(mini)
	mini.start(spel, self)
	grote_kaart = GroteKaart.new()
	grote_kaart.name = "GroteKaart"
	add_child(grote_kaart)
	grote_kaart.start(spel, self)

	_flits = ColorRect.new()                   # de camera van de achtbaan
	_flits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flits.visible = false
	add_child(_flits)
	_flits.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spel.achtrit.foto_klaar.connect(_toon_foto)
	_zwart = ColorRect.new()
	_zwart.color = Color(0.02, 0.03, 0.08)
	_zwart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zwart)
	_zwart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var balken := Balken.new()
	balken.name = "Balken"
	add_child(balken)
	move_child(balken, 0)
	balken.start(spel)
	var gepakt := Label.new()
	_gepakt = gepakt
	gepakt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gepakt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gepakt.add_theme_font_size_override("font_size", 90)
	gepakt.add_theme_color_override("font_color", Color(0.45, 0.65, 1.0))
	_zwart.add_child(gepakt)
	gepakt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zwart.visible = false

	Instellingen.veranderd.connect(_werk_meter_bij.bind(true))
	Instellingen.invoer_veranderd.connect(func(): zet_weergave(_weergave))
	add_child(_knoppen)
	move_child(_knoppen, 0)
	_werk_meter_bij(true)


## Korte melding in beeld. Staat er al een, dan wacht de nieuwe even op zijn beurt (behalve met `meteen`).
func melding(tekst: String, meteen := false) -> void:
	tekst = Instellingen.tekst(tekst)
	if _melding_tijd <= 0.0 or meteen or tekst == _melding.text:
		_toon_melding(tekst)
	elif not _rij.has(tekst):
		_rij.append(tekst)
		if _rij.size() > 4:
			_rij.pop_front()


func _toon_melding(tekst: String) -> void:
	_melding.text = tekst
	_melding.modulate.a = 1.0
	_melding_sinds = 0.0
	_melding_tijd = 2.0 + tekst.length() * 0.045      # lange tekst blijft langer staan


## Een ander spel begint: oude meldingen weg, en de uitleg bovenaan weer laten zien.
func opnieuw() -> void:
	_rij.clear()
	_melding_tijd = 0.0
	_melding.modulate.a = 0.0
	_hint_tijd = 15.0
	_uitslag_tijd = 0.0


func zet_weergave(naam: String) -> void:
	_weergave = naam
	var t := func(actie): return Instellingen.toets(actie)
	_info.text = "Weergave: %s   (%s = in/uitstappen,  %s = kaart,  %s = telefoon,  %s = radio,  %s = 2D/3D,  F3 = FPS-meter,  F4 = kwaliteit)" % [
		naam, t.call("in_uitstappen"), t.call("kaart"), t.call("telefoon"), t.call("radio"), t.call("wissel_weergave")]


func _process(dt: float) -> void:
	if spel == null:
		return
	_toon_gebied(dt)
	_geld.text = Winkels.euro(spel.geld)
	_opdracht.text = spel.arrest.tekst() if spel.arrest.bezig() else spel.gevangenis.tekst() if spel.gevangenis.zit else Instellingen.tekst(spel.missies.tekst()) if spel.missies.actief else spel.hondenles.tekst() if spel.hondenles.bezig() else spel.optreden.tekst() if spel.optreden.bezig() else spel.skien.tekst() if spel.skien.racet() else spel.sneeuwballen.tekst() if spel.sneeuwballen.bezig() else spel.kraam.tekst() if spel.kraam.bakt else spel.zeepkist.tekst() if spel.zeepkist.bezig() else spel.slee.tekst() if spel.slee.racet() else spel.kamelen.tekst() if spel.kamelen.racet() else spel.optocht.tekst() if spel.optocht.te_zien() else spel.oudjaar.tekst() if spel.oudjaar.bezig() else spel.treinroof.tekst() if spel.treinroof.op_dak() else spel.ontsnapping.tekst() if spel.ontsnapping.bezig() else spel.treintje.tekst() if spel.treintje.mee or spel.treintje.rijdt_zelf() else spel.piramide.tekst() if spel.piramide.binnen() else spel.boomhut.tekst() if spel.boomhut.tekst() != "" else spel.hulp.dienst.tekst()
	if spel.missies.tijd_over > 0.0:
		var t := ceili(spel.missies.tijd_over)
		_opdracht.text += "\nNog %d:%02d" % [t / 60, t % 60]
	# Al een tijdje niets te doen? Dan komt er een berichtje binnen.
	if spel.missies.actief or spel.hulp.dienst.bezig() or spel.optreden.bezig() or spel.skien.racet() or spel.sneeuwballen.bezig() or spel.slee.racet() or spel.zeepkist.bezig() or spel.kraam.bakt or spel.kamelen.racet() or spel.oudjaar.bezig() or spel.optocht.bezig() or spel.treinroof.bezig() or spel.ontsnapping.bezig() or spel.hondenles.bezig() or spel.treintje.mee or spel.treintje.rijdt_zelf() or spel.piramide.binnen() or spel.politie.sterren() > 0 or not spel.bediening:
		_sms_tijd = 45.0
	else:
		_sms_tijd -= dt
		if _sms_tijd <= 0.0:
			_sms_tijd = 180.0
			var m := spel.missies.volgende()
			if m:
				melding("Bericht van %s: %s?  (T = telefoon)" % [m.van, m.naam])
				spel.geluid.emit("klik", spel.speler_pos(), 0.8)
	_klok.text = "%s  %s" % [spel.klimaat.klok(), spel.klimaat.weer_naam()]
	var boeien := spel.arrest.houdt_vast()           # dan alleen de grote letters, zonder zwart
	_zwart.visible = spel.gepakt_tijd > 0.0 or boeien
	_zwart.self_modulate.a = 0.0 if boeien else 1.0
	_gepakt.text = "GEPAKT!" if boeien else spel.gepakt_tekst
	_zwart.modulate.a = 1.0 if boeien else clampf(minf(spel.gepakt_tijd, (3.0 - spel.gepakt_tijd) * 3.0), 0.0, 1.0)
	_tik_uitslag(dt)
	var donker := maxf(maxf(maxf(spel.kamperen.donker, maxf(spel.boomhut.donker, spel.zeepkist.donker)), spel.optocht.donker), maxf(spel.treinroof.donker, maxf(spel.ontsnapping.donker, spel.hondenles.donker)))      # slapen in je tent, of de optocht begint
	var wit := maxf(spel.achtrit.flits, spel.optocht.flits)
	_flits.visible = wit > 0.0 or donker > 0.0
	_flits.color = Color.BLACK if donker > 0.0 else Color.WHITE
	_flits.modulate.a = maxf(wit, donker)
	if spel.bediening:                 # in het startmenu nog niet aftellen
		_hint_tijd -= dt
	_info.modulate.a = clampf(_hint_tijd, 0.0, 1.0)
	_meter_tijd -= dt
	if _meter_tijd <= 0.0:
		_werk_meter_bij(false)
	if _zwart.visible and not boeien:
		pass                           # achter het zwarte beeld kun je niets lezen: wacht even
	elif not _rij.is_empty() and (_melding_tijd <= 0.0 or _melding_sinds > 1.3 + _melding.text.length() * 0.035):
		_toon_melding(_rij.pop_front())
	elif _melding_tijd > 0.0:
		_melding_tijd -= dt
		_melding_sinds += dt
		_melding.modulate.a = clampf(_melding_tijd / 0.5, 0.0, 1.0)
	var tekst := "%d km/u" % roundi(spel.auto.km_u())
	if spel.te_voet:
		var a := spel.instap_auto()
		var w := spel.winkels.bij(spel.speler.pos, spel.speler.hoogte)
		var klaar := spel.spoor.instap(spel.speler.pos, spel.speler.hoogte)
		var perron := spel.spoor.station_bij(spel.speler.pos, spel.speler.hoogte)
		var halte := spel.buslijn.halte_bij(spel.speler.pos)
		if spel.spook.bezig:
			tekst = spel.spook.hint()
		elif spel.binnen.kamer:
			tekst = spel.binnen.hint()
		elif spel.arrest.bezig():
			tekst = spel.arrest.hint()
		elif spel.speler.parachute:
			tekst = "Parachute   nog %d m" % roundi(spel.gadgets.ruimte())
		elif spel.gadgets.kan_openen():
			tekst = "%d m   %s" % [roundi(spel.gadgets.ruimte()), "E = parachute" if spel.gadgets.aantal("parachute") > 0 else "geen parachute!"]
		elif spel.speler.klimt:
			tekst = "Klimmen!   (blijf lopen)"
		elif spel.gevangenis.zit:
			tekst = spel.speler.naam if spel.gevangenis.vlucht else "E = borg betalen (%s)" % Winkels.euro(spel.gevangenis.borg())
		elif spel.hondenles.bezig() or spel.hondenles.hint() != "":
			tekst = spel.hondenles.hint()
		elif spel.tempel.hint() != "":
			tekst = spel.tempel.hint()
		elif spel.schatjacht.hint() != "":
			tekst = spel.schatjacht.hint()
		elif spel.boomhut.hint() != "":
			tekst = spel.boomhut.hint()
		elif spel.zeepkist.bezig() or spel.zeepkist.hint() != "":
			tekst = spel.zeepkist.hint()
		elif spel.kraam.bakt or spel.kraam.hint() != "":
			tekst = spel.kraam.hint()
		elif spel.hulp.dienst.hint() != "":
			tekst = spel.hulp.dienst.hint()
		elif spel.bezorgdienst.hint() != "":
			tekst = spel.bezorgdienst.hint()
		elif spel.dierendienst.hint() != "":
			tekst = spel.dierendienst.hint()
		elif spel.skien.rit != Skien.Rit.NIETS or spel.skien.hint() != "":
			tekst = spel.skien.hint()
		elif spel.optocht.hint() != "":
			tekst = spel.optocht.hint()
		elif spel.oudjaar.hint() != "":
			tekst = spel.oudjaar.hint()
		elif spel.kamelen.rit != Kamelen.Rit.NIETS or spel.kamelen.hint() != "":
			tekst = spel.kamelen.hint()
		elif spel.slee.rit != Slee.Rit.NIETS or spel.slee.hint() != "":
			tekst = spel.slee.hint()
		elif spel.sneeuwballen.bezig() or spel.sneeuwballen.hint() != "":
			tekst = spel.sneeuwballen.hint()
		elif spel.kamperen.vast() or spel.kamperen.hint() != "":
			tekst = spel.kamperen.hint()
		elif spel.treinroof.hint() != "":
			tekst = spel.treinroof.hint()
		elif spel.treintje.mee or spel.treintje.hint() != "":
			tekst = spel.treintje.hint()
		elif spel.optreden.hint() != "":
			tekst = spel.optreden.hint()
		elif spel.attracties.hint() != "":
			tekst = spel.attracties.hint()
		elif spel.zwempret.hint() != "":
			tekst = spel.zwempret.hint()
		elif spel.achtrit.hint() != "":
			tekst = spel.achtrit.hint()
		elif spel.trein and spel.treindienst.bezig():
			tekst = spel.treindienst.hint()
		elif spel.trein:
			tekst = "%s:  E = uitstappen" % spel.spoor.stations[spel.trein.station].naam if spel.trein.station >= 0 \
					else "Naar %s   %d km/u" % [spel.spoor.stations[spel.trein.doel].naam, roundi(spel.trein.v * 3.6)]
		elif spel.bus:
			tekst = "%s:  E = uitstappen" % spel.bus.gestopt.naam if spel.buslijn.staat_stil(spel.bus) \
					else "Lijn 1 naar %s   %d km/u" % [spel.buslijn.volgende_halte(spel.bus).naam, roundi(spel.bus.auto.km_u())]
		elif spel.open_bus():
			tekst = "E = meerijden met lijn 1 (%s)" % Winkels.euro(Buslijn.PRIJS)
		elif klaar:
			tekst = "E = trein naar %s (%s)" % [spel.spoor.stations[klaar.doel].naam, Winkels.euro(Spoor.PRIJS)]
		elif perron >= 0:
			tekst = "%s:  alle treinen zijn weggevlogen" % spel.spoor.stations[perron].naam if is_inf(spel.spoor.wachttijd(perron)) \
					else "%s:  trein over %d s" % [spel.spoor.stations[perron].naam, maxi(0, ceili(spel.spoor.wachttijd(perron) - Spoor.STOP_TIJD))]
		elif w and w.soort == Winkels.Soort.INBRAAK:
			tekst = spel.inbraak.hint(w)
		elif w:
			tekst = "E = %s in" % w.naam if w.soort != Winkels.Soort.HUIS or spel.bezit.van_mij(w) else "E = op bezoek bij %s" % spel.team.naam(spel.bezit.huizen[w.id]) if spel.bezit.verkocht(w) else "E = te koop, binnen kijken: %s (%s)" % [w.naam, Winkels.euro(w.prijs)]
		elif spel.bij_ziekenhuis():
			tekst = "E = dienst stoppen, ziekenhuis in" if spel.ambulancedienst.bezig() else "E = ziekenhuis in"
		elif spel.bij_bureau():
			tekst = "E = dienst stoppen, bureau in" if spel.politiedienst.bezig() else "E = politiebureau in"
		elif spel.vuilnisdienst.baas.naast():
			tekst = "E = vuilnisdienst rijden"
		elif spel.taxidienst.baas.naast():
			tekst = "E = taxidienst rijden"
		elif spel.hondenles.zaak.baas.naast():
			tekst = "E = de gestolen frikandellen zoeken met %s" % spel.hondenles.naam()
		elif spel.ontsnapping.baas.naast():
			tekst = "E = met de politieheli de Klunsbende zoeken"
		elif spel.havendienst.baas.naast():
			tekst = "E = havendienst vliegen"
		elif spel.bezorgdienst.baas.naast():
			tekst = "E = meubels bezorgen"
		elif spel.busdienst.baas.naast():
			tekst = "E = busdienst rijden (lijn 1)"
		elif spel.treindienst.baas.naast():
			tekst = "E = treindienst rijden"
		elif spel.dierendienst.baas.naast():
			tekst = "E = ontsnapte dieren vangen"
		elif spel.races.baas.naast():
			tekst = "E = racen om de %s" % spel.races.beker()[0]
		elif not a and spel.verblijven.hint() != "":
			tekst = spel.verblijven.hint()
		elif a:
			tekst = ("E = opstappen" if a.tweewieler else "E = instappen") if a.van_speler else "E = %s stelen" % a.naam()
		elif spel.gebouwen.klimbaar(spel.speler.pos + spel.speler.vooruit() * 1.2, spel.speler.hoogte):
			tekst = "Loop tegen het hek om te klimmen"
		elif spel.dieren.aaibaar():
			tekst = "E = %s aaien" % Dieren.GEGEVENS[spel.dieren.aaibaar().soort].naam
		elif spel.huisdier.hint() != "":
			tekst = spel.huisdier.hint()
		elif halte:
			tekst = "%s:  lijn 1 over %d s" % [halte.naam, ceili(spel.buslijn.wachttijd(halte))]
		elif spel.speler.zwemt:
			tekst = "Zwemmen   (E = reddingsboot roepen)"
		else:
			tekst = spel.speler.naam
	elif spel.ontsnapping.in_heli():
		tekst = spel.ontsnapping.hint()
	elif spel.auto.turbo_actief:
		tekst = ("Hard trappen!  " if spel.auto.soort == Auto.Soort.FIETS else "TURBO  ") + tekst
	elif spel.auto.vliegt and spel.auto.in_lucht:
		tekst = "%d m hoog   %s" % [roundi(maxf(0.0, spel.auto.hoogte - maxf(0.0, spel.terrein.hoogte(spel.auto.pos)))), tekst]
	if spel.in_bosje:
		tekst = "Verstopt!   " + tekst
	_knoppen.werk_bij(spel, tekst)
	_snelheid.text = Instellingen.tekst(tekst) if spel.te_voet or spel.ontsnapping.in_heli() else tekst


## Groot in beeld: een missie begint, is gelukt of mislukt.
func _toon_uitslag(titel: String, tekst: String, gelukt: bool) -> void:
	_uitslag.text = titel
	_uitslag_klein.text = Instellingen.tekst(tekst)
	_uitslag.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25) if gelukt else Color(0.95, 0.3, 0.25))
	_uitslag_tijd = 4.5


## De foto van de achtbaan: een plaatje met een witte rand dat scheef in beeld komt.
func _toon_foto(foto: Dictionary) -> void:
	var plaatje := await AchtbaanFoto.maak(self, foto)
	if plaatje == null:
		return
	var kaartje := Panel.new()
	var stijl := StyleBoxFlat.new()
	stijl.bg_color = Color(0.97, 0.96, 0.92)
	stijl.shadow_size = 12
	stijl.shadow_color = Color(0, 0, 0, 0.4)
	kaartje.add_theme_stylebox_override("panel", stijl)
	kaartje.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kaartje.size = Vector2(344, 306)
	var beeld := TextureRect.new()
	beeld.texture = plaatje
	beeld.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	beeld.position = Vector2(12, 12)
	beeld.size = Vector2(320, 240)
	kaartje.add_child(beeld)
	var tekst := Label.new()
	tekst.text = Achtbaanrit.TITELS[foto.gezicht]
	tekst.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tekst.add_theme_font_size_override("font_size", 22)
	tekst.add_theme_color_override("font_color", Achtbaan.PAARS)
	tekst.position = Vector2(12, 260)
	tekst.size = Vector2(320, 34)
	kaartje.add_child(tekst)
	add_child(kaartje)
	move_child(kaartje, grote_kaart.get_index())
	var ruim := get_viewport().get_visible_rect().size
	var plek := Vector2(ruim.x - 380.0, ruim.y * 0.5 - 130.0)
	kaartje.rotation = 0.05
	kaartje.position = Vector2(ruim.x + 20.0, plek.y)
	var tw := kaartje.create_tween()
	tw.tween_property(kaartje, "position", plek, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(7.0)
	tw.tween_property(kaartje, "modulate:a", 0.0, 0.6)
	tw.tween_callback(kaartje.queue_free)


func _tik_uitslag(dt: float) -> void:
	if _zwart.visible:                      # GEPAKT! staat er al
		_uitslag_tijd = 0.0
	_uitslag_tijd = maxf(0.0, _uitslag_tijd - dt)
	var a := clampf(minf(_uitslag_tijd * 1.5, (4.5 - _uitslag_tijd) * 5.0), 0.0, 1.0)
	_uitslag.modulate.a = a
	_uitslag_klein.modulate.a = a


func _toon_gebied(dt: float) -> void:
	var naam := Gebieden.naam(spel.speler_pos())
	if naam != _gebied_nieuw:
		_gebied_nieuw = naam
		_gebied_teller = 0.0
	_gebied_teller += dt
	if naam != _gebied_naam and _gebied_teller > 1.2:
		_gebied_naam = naam
		_gebied.text = naam
		_gebied_tijd = 3.5
	_gebied_tijd = maxf(0.0, _gebied_tijd - dt)
	_gebied.modulate.a = clampf(minf(_gebied_tijd, (3.5 - _gebied_tijd) * 3.0), 0.0, 1.0)


func _werk_meter_bij(_meteen: bool) -> void:
	_meter_tijd = 0.25
	_meter.visible = Instellingen.toon_fps
	_geld.position.y = 142.0 if _meter.visible else 36.0      # onder de FPS-meter
	if not _meter.visible:
		return
	var fps := Engine.get_frames_per_second()
	_meter.text = "%d FPS  (%.1f ms)\nGeheugen: %.0f MB\nVideo: %.0f MB\nTekenopdrachten: %d\nKwaliteit: %s" % [
		fps, 1000.0 / maxf(fps, 1.0),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Instellingen.naam()]
	_meter.add_theme_color_override("font_color",
		Color(0.5, 1, 0.5) if fps >= 55 else (Color(1, 0.9, 0.3) if fps >= 30 else Color(1, 0.4, 0.4)))


func _label(grootte: int, pos: Vector2, uitlijning: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = pos
	l.horizontal_alignment = uitlijning
	l.add_theme_font_size_override("font_size", grootte)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


## De kaart van een land; wordt pas gemaakt als je er voor het eerst bent.
func kaart(land: int) -> Kaart:
	if not _kaarten.has(land):
		var k := Kaart.new()
		k.name = "Kaart%d" % land
		add_child(k)
		k.start(spel, land)
		_kaarten[land] = k
	return _kaarten[land]
