class_name Wereld3D
extends Node3D
## De 3D-weergave. 1 meter in de simulatie = 1 meter in 3D.
## Simulatie (x, y) met hoogte h wordt in 3D (x, h, y). De auto-modellen kijken met hun neus naar +x.

const ZON_KRACHT := 0.9
const ZON_SCHADUW_CORRECTIE := 0.33

var spel: Spel
var _autos: Autos3D
var _auto_model: Node3D              ## het model van spel.auto
var _speler_model: Poppetje3D
var trilling: Trilling
var _camera: Camera3D
var _cam_hoek := 0.0
var kijken: Kijken
var _gedraaid := 0.0                 ## tot hier is kijken.totaal al verwerkt
var _zon: DirectionalLight3D
var _env: Environment
var _lucht: ProceduralSkyMaterial
var _gebouwen: Gebouwen3D
var _lucht_was := Color.TRANSPARENT
var _licht_tijd := 0.0               ## de lucht wordt twee keer per seconde bijgewerkt
var _schaduwvlek: MeshInstance3D   ## nep-schaduw onder de auto als echte schaduwen uit staan
var _grond: Grond3D
var _natuur: Natuur3D
var _auto_normaal := Vector3.UP      ## vloeiend bijgewerkte kanteling van de auto
var _veer := 0.0                     ## naveren na een landing (meters omlaag/omhoog)
var _veer_v := 0.0
var _kantel := 0.0                   ## vliegtuig en heli hangen schuin in de bocht
var _duik := 0.0                     ## de heli buigt voorover als hij vooruit vliegt
var _klap_gezien := 0
var _ver := 0.0                      ## 0..1: de camera verder weg, als er een trein aan de magneet hangt
var camera_vast := Vector3.INF       ## voor de fotostand: de camera staat hier en kijkt naar de auto


func start(s: Spel) -> void:
	spel = s
	_maak_omgeving()
	_grond = Grond3D.new()
	_grond.name = "Grond"
	add_child(_grond)
	_grond.start(spel.terrein)
	var wegen_3d := Wegen3D.new()
	wegen_3d.name = "Wegen"
	add_child(wegen_3d)
	wegen_3d.start(spel.wegen)
	var gebouwen_3d := Gebouwen3D.new()
	gebouwen_3d.name = "Gebouwen"
	add_child(gebouwen_3d)
	gebouwen_3d.start(spel.gebouwen)
	_gebouwen = gebouwen_3d
	var magneet := Magneet3D.new()
	magneet.name = "Magneet"
	add_child(magneet)
	magneet.start(spel, gebouwen_3d._materiaal)
	var vliegveld := Vliegveld3D.new()
	vliegveld.name = "Vliegveld"
	add_child(vliegveld)
	vliegveld.start(spel)
	var boerderijen := Boerderijen3D.new()
	boerderijen.name = "Boerderijen"
	add_child(boerderijen)
	boerderijen.start(spel)
	var eilanden := Eilanden3D.new()
	eilanden.name = "Eilanden"
	add_child(eilanden)
	eilanden.start(spel)
	_natuur = Natuur3D.new()
	_natuur.name = "Natuur"
	add_child(_natuur)
	_natuur.start(spel.natuur)
	var bureaus := Politiebureaus3D.new()
	bureaus.name = "Politiebureaus"
	add_child(bureaus)
	bureaus.start(spel)
	_naambord("ZIEKENHUIS", spel.gezond.ziekenhuis, Color(1.0, 0.95, 0.95), Color(0.75, 0.08, 0.1))
	var deur := _naambord("✚ ZIEKENHUIS", spel.gezond.ziekenhuis, Color(1.0, 0.95, 0.95), Color(0.75, 0.08, 0.1))
	deur.pixel_size = 0.007                  # nog een, klein, boven de deur
	var d := spel.gezond.ziekenhuis_pos
	deur.position = Vector3(d.x, spel.terrein.hoogte(d) + 3.6, d.y)
	var winkels := Winkels3D.new()
	winkels.name = "Winkels"
	add_child(winkels)
	winkels.start(spel)
	var doel := Doel3D.new()
	doel.name = "MissieDoel"
	add_child(doel)
	doel.start(spel)
	_autos = Autos3D.new()
	_autos.name = "Autos"
	add_child(_autos)
	_autos.start(spel)
	var neerslag := Neerslag3D.new()
	neerslag.name = "Neerslag"
	add_child(neerslag)
	neerslag.start(spel)
	var lampen := Lichten3D.new()
	lampen.name = "Lichten"
	add_child(lampen)
	lampen.start(spel, _autos)
	var spoor := Spoor3D.new()
	spoor.name = "Spoor"
	add_child(spoor)
	spoor.start(spel)
	var haltes := Haltes3D.new()
	haltes.name = "Haltes"
	add_child(haltes)
	haltes.start(spel)
	var lichten := Stoplichten3D.new()
	lichten.name = "Stoplichten"
	add_child(lichten)
	lichten.start(spel)
	var mensen := Voetgangers3D.new()
	mensen.name = "Voetgangers"
	add_child(mensen)
	mensen.start(spel)
	var politie := Politie3D.new()
	politie.name = "Politie"
	add_child(politie)
	politie.start(spel)
	var gadgets := Gadgets3D.new()
	gadgets.name = "Gadgets"
	add_child(gadgets)
	gadgets.start(spel)
	var bezorg := Bezorg3D.new()
	bezorg.name = "Bezorgdienst"
	add_child(bezorg)
	bezorg.start(spel)
	var shitea := Shitea3D.new()
	shitea.name = "Shitea"
	add_child(shitea)
	shitea.start(spel)
	var zwembad := Zwembad3D.new()
	zwembad.name = "Zwembad"
	add_child(zwembad)
	zwembad.start(spel)
	var achtbaan := Achtbaan3D.new()
	achtbaan.name = "Achtbaan"
	add_child(achtbaan)
	achtbaan.start(spel)
	var circuit := Circuit3D.new()
	circuit.name = "Circuit"
	add_child(circuit)
	circuit.start(spel)
	var dierentuin := Dierentuin3D.new()
	dierentuin.name = "Dierentuin"
	add_child(dierentuin)
	dierentuin.start(spel)
	var slakhaltes := Treintje3D.new()
	slakhaltes.name = "Treintje"
	add_child(slakhaltes)
	slakhaltes.start(spel)
	var school := Hondenschool3D.new()
	school.name = "Hondenschool"
	add_child(school)
	school.start(spel)
	var schat := Schatjacht3D.new()
	schat.name = "Schatjacht"
	add_child(schat)
	schat.start(spel)
	var tempel := Tempel3D.new()
	tempel.name = "Geheim"
	add_child(tempel)
	tempel.start(spel)
	var zaak := Frikandelzaak3D.new()
	zaak.name = "Frikandelzaak"
	add_child(zaak)
	zaak.start(spel)
	var ontsnapt := Ontsnapping3D.new()
	ontsnapt.name = "Ontsnapping"
	add_child(ontsnapt)
	ontsnapt.start(spel)
	var kraam := Kraam3D.new()
	kraam.name = "Kraam"
	add_child(kraam)
	kraam.start(spel)
	var zeepkist := Zeepkist3D.new()
	zeepkist.name = "Zeepkist"
	add_child(zeepkist)
	zeepkist.start(spel)
	var boomhut := Boomhut3D.new()
	boomhut.name = "Boomhut"
	add_child(boomhut)
	boomhut.start(spel)
	var roof := Treinroof3D.new()
	roof.name = "Treinroof"
	add_child(roof)
	roof.spel = spel
	var optocht := Optocht3D.new()
	optocht.name = "Optocht"
	add_child(optocht)
	optocht.start(spel)
	var oudjaar := Oudjaar3D.new()
	oudjaar.name = "Oudjaar"
	add_child(oudjaar)
	oudjaar.start(spel)
	var kamelen := Kamelen3D.new()
	kamelen.name = "Kamelen"
	add_child(kamelen)
	kamelen.start(spel)
	var slee := Slee3D.new()
	slee.name = "Slee"
	add_child(slee)
	slee.start(spel)
	var skipiste := Skipiste3D.new()
	skipiste.name = "Skipiste"
	add_child(skipiste)
	skipiste.start(spel)
	var camping := Camping3D.new()
	camping.name = "Camping"
	add_child(camping)
	camping.start(spel)
	var hondenshow := Hondenshow3D.new()
	hondenshow.name = "Hondenshow"
	add_child(hondenshow)
	hondenshow.start(spel)
	var kermis := Kermis3D.new()
	kermis.name = "Kermis"
	add_child(kermis)
	kermis.start(spel)
	var kazerne := Kazerne3D.new()
	kazerne.name = "Kazerne"
	add_child(kazerne)
	kazerne.start(spel)
	var cellen := Gevangenis3D.new()
	cellen.name = "Gevangenis"
	add_child(cellen)
	cellen.start(spel)
	var rook := Rook3D.new()
	rook.name = "Rook"
	add_child(rook)
	rook.start(spel)
	var knal := Knal3D.new()
	knal.name = "Knal"
	add_child(knal)
	knal.start(spel)
	var lucht := Lucht3D.new()
	lucht.name = "Lucht"
	add_child(lucht)
	lucht.start(spel)
	var hulp := Hulp3D.new()
	hulp.name = "Hulp"
	add_child(hulp)
	hulp.start(spel)
	var kraak := Kraak3D.new()
	kraak.name = "Kraak"
	add_child(kraak)
	kraak.start(spel)
	var dieren := Dieren3D.new()
	dieren.name = "Dieren"
	add_child(dieren)
	dieren.start(spel)
	_speler_model = Poppetje3D.new()
	_speler_model.name = "Speler"
	add_child(_speler_model)
	_speler_model.start(spel.speler)
	_schaduwvlek = _maak_schaduwvlek()
	_autos.add_child(_schaduwvlek)
	_camera = Camera3D.new()
	_camera.fov = 70.0
	add_child(_camera)
	_cam_hoek = spel.auto.hoek
	Instellingen.veranderd.connect(_pas_instellingen_toe)
	_pas_instellingen_toe()


## Kwaliteitsstand toepassen: schaduwen en kijkafstand.
func _pas_instellingen_toe() -> void:
	_zon.shadow_enabled = Instellingen.schaduwen
	# De Compatibility-renderer maakt een zon mét schaduw veel feller (gemeten ~2,6x).
	# Daarom de zon dan zwakker, zodat alle kwaliteitsstanden dezelfde kleuren hebben.
	_werk_licht_bij()
	_schaduwvlek.visible = not Instellingen.schaduwen
	_camera.far = Instellingen.kijkafstand
	_zon.directional_shadow_max_distance = minf(120.0, Instellingen.kijkafstand)
	_zon.directional_shadow_mode = {
		1: DirectionalLight3D.SHADOW_ORTHOGONAL,
		2: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		4: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS}[Instellingen.schaduw_lagen]


var _schijn := Color.WHITE              ## het gewone licht van de omgeving
var _schijn_sterk := 0.45
var _flitst := false
var _opkijken := 0.0


func zet_actief(aan: bool) -> void:
	visible = aan
	_camera.current = aan
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	if aan:
		_cam_hoek = spel.speler.hoek if spel.te_voet else spel.auto.hoek
		_cam_hoek += spel.kijk
		_gedraaid = kijken.totaal
		_grond.focus = spel.speler_pos()
		_grond.laad_alles()
		_process(1.0)
		_natuur.laad_dichtbij()


## Zon, maan, lucht en ramen volgens de klok.
func _werk_licht_bij() -> void:
	var k := spel.klimaat
	var n := k.nacht()
	var rood := k.schemer()
	var hoog := k.zon()
	var kracht: float
	if hoog > 0.0:                             # de zon: van oost naar west, 's middags op zijn hoogst
		_zon.rotation_degrees = Vector3(-lerpf(8.0, 50.0, hoog), -35.0 - (k.uur - 12.0) * 13.0, 0)
		_zon.light_color = Color.WHITE.lerp(Color(1.0, 0.62, 0.36), rood)
		kracht = smoothstep(0.0, 0.3, hoog)
	else:                                      # de maan: zwak en blauw
		_zon.rotation_degrees = Vector3(-55, 40, 0)
		_zon.light_color = Color(0.55, 0.68, 1.0)
		kracht = 0.16 * smoothstep(0.0, 0.3, -hoog)
	var grijs := k.bewolking * 0.85
	_zon.light_energy = ZON_KRACHT * kracht * (1.0 - 0.75 * grijs) * (ZON_SCHADUW_CORRECTIE if Instellingen.schaduwen else 1.0)
	_schijn = Color(0.75, 0.8, 0.9).lerp(Color(0.4, 0.5, 0.85), n)
	_schijn_sterk = lerpf(0.45 + 0.17 * grijs, 0.3, n)
	_env.ambient_light_color = _schijn
	_env.ambient_light_energy = _schijn_sterk
	var horizon := Color(0.7, 0.8, 0.9).lerp(Color(0.98, 0.6, 0.38), rood * 0.75).lerp(Color(0.05, 0.07, 0.16), n * (1.0 - rood * 0.4))
	horizon = horizon.lerp(Color(0.62, 0.66, 0.7).lerp(Color(0.06, 0.07, 0.11), n), grijs)
	if k.land == VerreLanden.Land.ZANDBAK:       # daar is mist een zandstorm
		horizon = horizon.lerp(Color(0.8, 0.62, 0.38).lerp(Color(0.08, 0.06, 0.05), n), k.mist * 0.85)
	var boven := Color(0.35, 0.55, 0.85).lerp(Color(0.5, 0.55, 0.61), grijs).lerp(Color(0.015, 0.025, 0.08), n)
	_env.fog_light_color = horizon
	_env.fog_sky_affect = k.mist
	# Mist vanaf 60% van de kijkafstand, zodat de wereld niet abrupt ophoudt; bij mistig weer veel eerder.
	_env.fog_depth_begin = lerpf(Instellingen.kijkafstand * 0.6, 4.0, sqrt(k.mist))
	_env.fog_depth_end = lerpf(Instellingen.kijkafstand, 95.0, sqrt(k.mist))
	_gebouwen.zet_nacht(maxf(n, 0.5 * k.mist))
	# Een andere luchtkleur kost de videokaart werk: alleen als je het verschil kunt zien.
	var nu := Color(horizon.r + boven.r, horizon.g + boven.g, horizon.b + boven.b)
	if absf(nu.r - _lucht_was.r) + absf(nu.g - _lucht_was.g) + absf(nu.b - _lucht_was.b) < 0.015:
		return
	_lucht_was = nu
	_lucht.sky_top_color = boven
	_lucht.sky_horizon_color = horizon
	_lucht.ground_horizon_color = horizon
	_lucht.ground_bottom_color = Color(0.2, 0.42, 0.6).lerp(Color(0.02, 0.05, 0.1), n)


## Na laden of een nieuw spel is spel.speler een ander poppetje.
func nieuwe_speler() -> void:
	_speler_model.queue_free()
	_speler_model = Poppetje3D.new()
	_speler_model.name = "Speler"
	add_child(_speler_model)
	_speler_model.start(spel.speler)


func _process(dt: float) -> void:
	if spel == null:
		return
	_licht_tijd -= dt
	if _licht_tijd <= 0.0:
		_licht_tijd = 0.5
		_werk_licht_bij()
	if spel.oudjaar.flits > 0.0 or _flitst:       # vuurwerk kleurt de straat
		_flitst = spel.oudjaar.flits > 0.0
		_env.ambient_light_color = _schijn.lerp(spel.oudjaar.flits_kleur, spel.oudjaar.flits * 0.7)
		_env.ambient_light_energy = _schijn_sterk + 0.55 * spel.oudjaar.flits * spel.klimaat.nacht()
	_opkijken = move_toward(_opkijken, 1.0 if spel.te_voet and (spel.oudjaar.fase == Oudjaar.Fase.SHOW and spel.oudjaar.op_plein(32.0) or spel.optocht.fase == Optocht.Fase.FEEST) else 0.0, dt * 0.6)
	var a := spel.auto
	var volg_pos := spel.speler_pos()
	var volg_hoogte := spel.speler.hoogte if spel.te_voet else a.hoogte
	_grond.focus = volg_pos
	_natuur.focus = volg_pos
	_speler_model.visible = spel.treinroof.op_dak() and (spel.treinroof.veilig_tijd <= 0.0 or Time.get_ticks_msec() % 200 < 130) or spel.optocht.op_wagen or spel.treintje.mee or spel.skien.rit > 0 and spel.skien.bal <= 0.0 or spel.slee.rit > 0 or spel.kamelen.rit > 0 or spel.sneeuwballen.fase != Sneeuwballen.Fase.POP and (spel.attracties.rit > 0 or spel.zwempret.rit > 0 or spel.achtrit.mee or not spel.reist() and not spel.hondenles.bezig() and (spel.te_voet or a.open))
	if spel.boomhut.glijdt() or spel.zeepkist.in_kist():
		_speler_model.visible = true
	elif spel.boomhut.doet == Boomhut.Doet.KIJK:      # je kijkt door zijn ogen
		_speler_model.visible = false
	_natuur.camera_pos = _camera.position

	_auto_model = _autos.node(a)
	_speler_model.op = _auto_model if a.open and not spel.te_voet else null
	_speler_model.op_auto = a
	if _schaduwvlek.get_parent() != _auto_model:     # van auto gewisseld
		_schaduwvlek.reparent(_auto_model, false)
		_auto_normaal = spel.terrein.normaal(a.pos)

	# Op de grond kantelt de auto mee met de helling; in de lucht wijst de neus in de vliegrichting.
	var vooruit := Vector3(cos(a.hoek), 0.0, sin(a.hoek))
	var op_dak := a.hoogte > spel.terrein.hoogte(a.pos) + 0.5
	var doel_normaal := Garage.normaal(a.pos) if op_dak else spel.terrein.normaal(a.pos)
	if a.in_lucht and a.soort != Auto.Soort.HELI:
		var vlucht := (vooruit * maxf(absf(a.snelheid), 1.0) + Vector3(0, a.vz * 0.6, 0)).normalized()
		doel_normaal = vlucht.cross(vooruit.cross(Vector3.UP)).normalized() * -1.0
	_auto_normaal = _auto_normaal.lerp(doel_normaal, minf(1.0, dt * (4.0 if a.in_lucht else 8.0))).normalized()
	var x := (vooruit - _auto_normaal * vooruit.dot(_auto_normaal)).normalized()
	_auto_model.basis = Basis(x, _auto_normaal, x.cross(_auto_normaal))
	var vliegt := a.vliegt and a.in_lucht
	_kantel = lerpf(_kantel, a.stuur * (0.3 if a.soort == Auto.Soort.HELI else 0.65) if vliegt
			else a.stuur * clampf(a.snelheid / 12.0, 0.0, 1.0) * 0.45 if a.tweewieler and not a.in_lucht else 0.0, minf(1.0, dt * 5.0))
	if not a.vaart:
		_duik = lerpf(_duik, a.snelheid * 0.007 if vliegt and a.soort == Auto.Soort.HELI else 0.0, minf(1.0, dt * 4.0))
	if a.vliegt or a.tweewieler:
		_auto_model.basis = _auto_model.basis * Basis(Vector3.RIGHT, _kantel) * Basis(Vector3.BACK, -_duik)

	# Naveren: bij een landing zakt de auto even in en veert terug (een gedempte veer).
	if a.klap_teller != _klap_gezien:
		_klap_gezien = a.klap_teller
		_veer_v -= minf(a.klap, 20.0) * 0.12
	_veer_v += (-_veer * 180.0 - _veer_v * 14.0) * minf(dt, 0.05)
	_veer += _veer_v * minf(dt, 0.05)
	_auto_model.position = Vector3(a.pos.x, a.hoogte + _veer, a.pos.y)

	if a.vaart:                                # deinen op de golven, en met vaart de neus omhoog
		var t := Time.get_ticks_msec() * 0.001
		_duik = lerpf(_duik, clampf(a.snelheid, 0.0, 34.0) * -0.004, minf(1.0, dt * 3.0))
		_auto_model.basis = _auto_model.basis * Basis(Vector3.RIGHT, a.stuur * clampf(a.snelheid / 30.0, 0.0, 1.0) * 0.25 + sin(t * 1.3) * 0.025) * Basis(Vector3.BACK, -_duik + sin(t * 1.7) * 0.015)
		_auto_model.position.y += sin(t * 1.5) * 0.06

	# De nepschaduw van een vlieger blijft op de grond: zo zie je waar je landt.
	if a.vliegt:
		_schaduwvlek.global_transform = Transform3D(Basis(Vector3.UP, -a.hoek).scaled(Vector3.ONE * (4.5 if a.soort == Auto.Soort.PASSAGIER else 1.6)), Vector3(a.pos.x, spel.grond(a.pos) + 0.12, a.pos.y))
	else:
		_schaduwvlek.transform = Transform3D(Basis.from_scale(Vector3(0.45, 1, 0.4)) if a.tweewieler else Basis.IDENTITY, Vector3(0, 0.03, 0))

	# Camera: draait rustig mee met de auto en hangt erachter en erboven, maar nooit in een heuvel.
	# Draait de speler zelf (Kijken), dan gaat de camera daar meteen in mee.
	var zelf := kijken.totaal - _gedraaid
	_gedraaid = kijken.totaal
	var achter := spel.speler.hoek + (PI if spel.speler.slaapt else 0.0) if spel.te_voet else a.hoek
	if spel.skien.racet():                         # een rondje in de lucht: de camera draait niet mee
		achter = spel.skien.richting
	_cam_hoek = lerp_angle(_cam_hoek + zelf, achter + spel.kijk, minf(1.0, dt * 4.0))
	if camera_vast != Vector3.INF:
		_camera.position = camera_vast
		_camera.look_at(Vector3(a.pos.x, a.hoogte + 1.0, a.pos.y))
		return

	if spel.achtrit.mee:                       # achter de trein aan, ook over de kop
		var r := spel.achtrit
		var achterin := r.s - (Achtbaan.WAGENS - 1) * Achtbaan.WAGEN
		var t := Achtbaan.stand(achterin - 4.6)
		var v := Achtbaan.stand(achterin + 5.0)
		_camera.position = t.origin + t.basis.y * 2.7
		var naar := v.origin + v.basis.y * 1.1 - _camera.position
		var op := (t.basis.y + v.basis.y).normalized()
		_camera.look_at(_camera.position + naar.rotated(op, -spel.kijk), op)
		return

	if spel.kraam.bakt:                              # achter de toonbank
		var oog := Kraam.op(Vector2(0.0, -1.55))
		var naar := Kraam.op(Vector2(0.0, 1.9))
		_camera.position = Vector3(oog.x, Kraam.VLOER + 2.25, oog.y)
		_camera.look_at(Vector3(naar.x, Kraam.VLOER + 1.62, naar.y))
		_camera.fov = 68.0
		return
	if spel.zeepkist.rit in [Zeepkist.Rit.KIES, Zeepkist.Rit.IN]:      # de kist op het podium
		var podium := Zeepkist.plek(Zeepkist.PODIUM)
		var oog := Zeepkist.plek(Zeepkist.PODIUM + Vector2(1.2, 4.6))
		_camera.position = Vector3(oog.x, Zeepkist.VLOER + 2.3, oog.y)
		_camera.look_at(Vector3(podium.x, Zeepkist.VLOER + 0.9, podium.y))
		return
	if spel.boomhut.doet == Boomhut.Doet.KIJK:       # door de verrekijker
		_camera.position = Vector3(volg_pos.x, volg_hoogte + 1.65, volg_pos.y) + Vector3(cos(spel.speler.hoek), 0, sin(spel.speler.hoek)) * 0.5
		_camera.look_at(_camera.position + Vector3(cos(spel.speler.hoek), spel.boomhut.kantel, sin(spel.speler.hoek)))
		_camera.fov = lerpf(_camera.fov, 24.0, minf(1.0, dt * 4.0))
		return

	# Staat er een gebouw tussen de auto en de camera? Dan komt de camera dichterbij.
	# Te voet hangt de camera dichterbij en lager.
	var groot := a.lengte - 4.4                 # achter een bus hangt de camera verder weg
	var zweeft := spel.te_voet and spel.speler.parachute
	var rit := spel.attracties.rit
	var normaal := 13.0 if rit == Attracties.Rit.SHOW else 9.0 if rit == Attracties.Rit.RAD else 6.0 if rit == Attracties.Rit.BOTS else 20.0 if spel.trein else 15.0 if spel.bus or spel.meerit else 10.0 if zweeft else 4.5 if spel.te_voet else 9.0 + groot * 0.9
	var omhoog := 2.0 if rit == Attracties.Rit.SHOW else 3.0 if rit == Attracties.Rit.RAD else 3.4 if rit == Attracties.Rit.BOTS else 7.0 if spel.trein else 6.5 if spel.bus or spel.meerit else 6.0 if zweeft else 2.0 if spel.te_voet else 4.2 + groot * 0.35
	if spel.zwempret.rit == Zwempret.Rit.GLIJ:
		normaal = 5.5
		omhoog = 2.6
	elif spel.skien.rit != Skien.Rit.NIETS:
		normaal = 6.5
		omhoog = 2.9
	elif spel.hondenles.zweeft():                # naar beneden kijken: daar zijn de ringen
		normaal = 9.0 if spel.hondenles.fase == Hondenles.Fase.AF else 8.0 if spel.hondenles.scherm else 4.5
		omhoog = 1.5 if spel.hondenles.fase == Hondenles.Fase.AF else 10.0 if spel.hondenles.scherm else 11.0
	elif spel.hondenles.bezig():                 # laag achter de staart
		normaal = 4.6
		omhoog = 1.7
	elif spel.ontsnapping.in_heli():             # hoger: dan zie je je lichtvlek
		normaal = 4.5
		omhoog = 12.5
	elif spel.zeepkist.in_kist():
		normaal = 6.2 + spel.zeepkist.snelheid() * 0.06
		omhoog = 2.7
	elif spel.boomhut.glijdt():
		normaal = 5.5
		omhoog = 2.8
	elif spel.treinroof.op_dak():
		normaal = 5.4
		omhoog = 3.7
	elif spel.treintje.mee:
		normaal = 6.8
		omhoog = 2.3
	elif spel.treintje.rijdt_zelf():             # de hele trein in beeld
		normaal = 13.0
		omhoog = 7.0
	elif spel.optocht.op_wagen:
		normaal = 7.5
		omhoog = 3.6
	elif spel.kamelen.rit != Kamelen.Rit.NIETS:
		normaal = 7.5
		omhoog = 2.6
	elif spel.slee.rit != Slee.Rit.NIETS:
		normaal = 7.0
		omhoog = 3.4
	elif spel.speler.duikt and spel.te_voet:
		normaal = 8.0
		omhoog = 3.4
	var kijk_hoogte := 1.4 if spel.te_voet else 1.0
	_ver = lerpf(_ver, 1.0 if spel.magneet.kraan.hangt else 0.0, minf(1.0, dt * 1.5))      # een trein is lang
	normaal += _ver * 20.0
	omhoog += _ver * 5.0
	kijk_hoogte -= _ver * 12.0
	var gewoon := normaal
	var plek := kijken.plaats(normaal, omhoog + 0.8 - kijk_hoogte)
	normaal = plek.x
	omhoog = plek.y + kijk_hoogte - 0.8
	var afstand := normaal
	var achteruit := Vector2.from_angle(_cam_hoek) * -1.0
	# Zit er een vloer boven je (of achter je, als je net naar buiten rijdt), dan blijft de camera daaronder.
	var overdekt := false
	for ver: float in [0.0, normaal * 0.5, normaal]:
		var q := volg_pos + achteruit * ver
		overdekt = overdekt or Garage.binnen(q, volg_hoogte) or Shitea.onder(q, volg_hoogte)
	var toets := volg_hoogte + (minf(omhoog * 0.7, 1.9) if overdekt else omhoog * 0.7)
	for i in range(2, int(normaal * 2.0) + 1):
		var q := volg_pos + achteruit * (i * 0.5)
		if spel.gebouwen.botsing(q, 0.6, toets) != Vector2.ZERO:
			afstand = maxf(i * 0.5 - 0.8, 1.0)
			break
	var kijk := Vector3(volg_pos.x, volg_hoogte + kijk_hoogte, volg_pos.y)
	if spel.te_voet and spel.speler.slaapt:        # in bed: van het voeteneind naar het kussen kijken
		kijk = Vector3(volg_pos.x - achteruit.x, volg_hoogte, volg_pos.y - achteruit.y)
	var cam_xy := volg_pos + achteruit * afstand
	var cam_y := maxf(volg_hoogte + omhoog * minf(1.0, afstand * gewoon / normaal / 6.0) + 0.8, spel.terrein.hoogte(cam_xy) + (1.0 if spel.te_voet else 1.5))
	if overdekt:
		cam_y = minf(cam_y, volg_hoogte + 2.45)
	var doel := Vector3(cam_xy.x, cam_y, cam_xy.y)
	if zelf != 0.0:
		var midden := Vector3(volg_pos.x, 0.0, volg_pos.y)
		_camera.position = midden + (_camera.position - midden).rotated(Vector3.UP, -zelf)
	if dt >= 1.0 or afstand < normaal and doel.distance_to(kijk) < _camera.position.distance_to(kijk):
		_camera.position = doel        # meteen ervoor, nooit even door de muur heen
	else:
		_camera.position = _camera.position.lerp(doel, minf(1.0, dt * 10.0))
	_camera.position.y = maxf(_camera.position.y, spel.terrein.hoogte(Vector2(_camera.position.x, _camera.position.z)) + 1.0)
	_camera.look_at(kijk + Vector3.UP * (plek.z + 2.2 * smoothstep(0.0, 1.0, _opkijken)))      # op het Knalplein kijk je naar boven
	var zoekt := spel.ontsnapping.in_heli()
	_camera.fov = lerpf(_camera.fov, 46.0 if zoekt else 70.0, minf(1.0, dt * 4.0))
	if zoekt:                                      # kijk naar de lichtvlek, met de heli onderin beeld
		var l := spel.ontsnapping.licht
		_camera.look_at(Vector3(l.x, maxf(0.0, spel.terrein.hoogte(l)) + 1.0, l.y))
	# De vulkaan barst uit: alles schudt een beetje.
	var schud := spel.kraak.uitbarsting * clampf(1.0 - volg_pos.distance_to(Eilanden.HOED) / 350.0, 0.0, 1.0) * 0.12
	var t2 := Time.get_ticks_msec() * 0.001
	var duw := trilling.duw() * (0.15 if spel.te_voet else 0.3)      # meters
	_camera.h_offset = sin(t2 * 31.0) * schud + duw.x
	_camera.v_offset = sin(t2 * 37.0 + 1.0) * schud + duw.y


func _maak_omgeving() -> void:
	var lucht := ProceduralSkyMaterial.new()
	lucht.sky_top_color = Color(0.35, 0.55, 0.85)
	lucht.sky_horizon_color = Color(0.7, 0.8, 0.9)
	lucht.ground_horizon_color = Color(0.7, 0.8, 0.9)
	lucht.ground_bottom_color = Color(0.2, 0.42, 0.6)   # onder de horizon: zeekleur, niet donkerbruin
	_lucht = lucht
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_32    # de lucht verandert steeds: klein houden
	sky.sky_material = lucht
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = lucht.sky_horizon_color
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	_zon = DirectionalLight3D.new()
	_zon.rotation_degrees = Vector3(-50, -35, 0)
	_zon.directional_shadow_max_distance = 70.0
	add_child(_zon)


## Een donkere, zachte vlek onder de auto. Kost bijna niets, ook op de zwakke laptop.
func _maak_schaduwvlek() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(5.5, 2.8)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var grad := GradientTexture2D.new()
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(1.0, 0.5)
	grad.gradient = Gradient.new()
	grad.gradient.set_color(0, Color(0, 0, 0, 0.55))
	grad.gradient.set_color(1, Color(0, 0, 0, 0))
	mat.albedo_texture = grad
	plane.material = mat
	var m := MeshInstance3D.new()
	m.mesh = plane
	m.position.y = 0.03
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## De naam boven op een gebouw; draait met de camera mee.
func _naambord(tekst: String, g: Gebouwen.Gebouw, kleur: Color, rand: Color) -> Label3D:
	var l := Label3D.new()
	l.name = "Bord" + tekst.capitalize()
	l.text = tekst
	l.font_size = 120
	l.outline_size = 24
	l.pixel_size = 0.018
	l.modulate = kleur
	l.outline_modulate = rand
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = Vector3(g.pos.x, g.lagen[0].top + 1.6, g.pos.y)
	l.visibility_range_end = 160.0
	add_child(l)
	return l
