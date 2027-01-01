extends Node
## Hoofdscript: verbindt Spel met de weergaven en wisselt tussen 2D en 3D.

@onready var spel: Spel = $Spel
@onready var wereld_2d: Wereld2D = $Wereld2D
@onready var wereld_3d: Wereld3D = $Wereld3D
@onready var hud: Hud = $HUD

var in_3d := true
var _sneeuw := 0.0
var _nat := 0.0
var menu := Menu.new()
var geluid := Geluid.new()
var telefoon := Telefoon.new()
var winkelscherm := Winkelscherm.new()
var reisscherm := Reisscherm.new()
var einde := Einde.new()
var schiettent := Schiettent.new()
var trilling := Trilling.new()
var kijken := Kijken.new()
var binnen_3d := Binnen3D.new()
var binnen_2d := Binnen2D.new()
var spook_3d := Spook3D.new()          ## in het spookhuis
var spook_2d := Spook2D.new()


func _ready() -> void:
	Instellingen.veranderd.connect(_pas_instellingen_toe)
	_pas_instellingen_toe()
	wereld_2d.trilling = trilling
	wereld_3d.trilling = trilling
	wereld_3d.kijken = kijken
	binnen_3d.kijken = kijken
	kijken.name = "Kijken"
	add_child(kijken)
	kijken.start(spel)
	wereld_2d.start(spel)
	wereld_3d.start(spel)
	binnen_3d.name = "Binnen3D"
	add_child(binnen_3d)
	binnen_3d.start(spel)
	binnen_2d.name = "Binnen2D"
	add_child(binnen_2d)
	binnen_2d.start(spel)
	for n: Node in [spook_3d, spook_2d]:
		n.trilling = trilling
		add_child(n)
		n.start(spel)
	spook_3d.kijken = kijken
	hud.start(spel)
	spel.melding.connect(hud.melding)
	spel.verplaatst.connect(_toon_weergave)
	geluid.name = "Geluid"
	add_child(geluid)
	geluid.start(spel)
	geluid.zender_gekozen.connect(func(naam): hud.melding("♪ " + naam, true))
	trilling.name = "Trilling"
	add_child(trilling)
	trilling.start(spel)
	winkelscherm.name = "Winkelscherm"
	add_child(winkelscherm)
	winkelscherm.start(spel)
	winkelscherm.veranderd.connect(wereld_3d.nieuwe_speler)
	winkelscherm.veranderd.connect(spel.binnen.vernieuw)
	spel.team.gewisseld.connect(wereld_3d.nieuwe_speler)
	spel.zwempret.badpak_aan.connect(wereld_3d.nieuwe_speler)
	telefoon.name = "Telefoon"
	reisscherm.name = "Reisscherm"
	winkelscherm.op_reis.connect(reisscherm.vertrek)
	add_child(telefoon)
	menu.name = "Menu"
	add_child(menu)
	menu.start(self)
	telefoon.start(self)
	schiettent.name = "Schiettent"
	add_child(schiettent)
	schiettent.start(spel)
	var slot := Cijferslot.new()
	slot.name = "Cijferslot"
	add_child(slot)
	slot.start(spel)
	var schatkaart := Schatkaart.new()
	schatkaart.name = "Schatkaart"
	add_child(schatkaart)
	schatkaart.start(spel, hud)
	add_child(reisscherm)                # als laatste: dan krijgt hij de toetsen als eerste
	reisscherm.start(spel)
	einde.name = "Einde"
	add_child(einde)
	einde.start(spel)
	if "--start2d" in OS.get_cmdline_user_args():
		in_3d = false
	_toon_weergave()
	spel.voetgangers.vul()
	spel.dieren.opnieuw()
	spel.verkeer.vul()
	if "--meten" in OS.get_cmdline_user_args():
		var meter: Node = preload("res://scripts/meten.gd").new()
		meter.main = self
		add_child(meter)


func _pas_instellingen_toe() -> void:
	spel.auto_afstand = Instellingen.auto_afstand
	spel.zoek_zichtbare()
	spel.voetgangers.maximaal = roundi(40.0 * Instellingen.drukte)
	spel.verkeer.maximaal = roundi(24.0 * Instellingen.drukte)
	spel.dieren.maximaal = roundi(20.0 * Instellingen.drukte)
	spel.dieren.afstand = minf(110.0, Instellingen.mensen_afstand)
	spel.voetgangers.afstand = Instellingen.mensen_afstand


## Alle shaders lezen hoeveel sneeuw er ligt en hoe nat het is (zie Projectinstellingen > Shader Globals).
func _process(_dt: float) -> void:
	var k := spel.klimaat
	if absf(k.sneeuw_dek - _sneeuw) > 0.004 or absf(k.nat - _nat) > 0.004:
		_sneeuw = k.sneeuw_dek
		_nat = k.nat
		RenderingServer.global_shader_parameter_set("sneeuw_dek", _sneeuw)
		RenderingServer.global_shader_parameter_set("nat", _nat)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("wissel_weergave"):
		in_3d = not in_3d
		_toon_weergave()
	elif event.is_action_pressed("gadget") and not spel.te_voet and (spel.auto.heeft_sirene() or spel.auto.soort == Auto.Soort.HELI):
		pass                                       # RB op de controller is dan de sirene of de magneet (Spel), niet de radio
	elif event.is_action_pressed("radio") and not spel.te_voet:
		geluid.volgende_zender()
	elif event.is_action_pressed("toon_fps"):
		Instellingen.zet_toon_fps(not Instellingen.toon_fps)
	elif event.is_action_pressed("wissel_kwaliteit"):
		Instellingen.volgende_kwaliteit()
		hud.melding("Kwaliteit: " + Instellingen.naam(), true)


## Nieuw spel ({}) of een bewaard spel.
func begin(gegevens: Dictionary) -> void:
	spel.begin(gegevens)
	wereld_3d.nieuwe_speler()
	_toon_weergave()


func _toon_weergave() -> void:
	spel.van_boven = not in_3d
	kijken.in_3d = in_3d
	kijken.recht()
	var spook := spel.spook.bezig
	var binnen := spel.binnen.kamer != null and not spook      # binnen tekenen we de straat niet
	if binnen or spook:
		wereld_3d.zet_actief(false)
		wereld_2d.zet_actief(false)
	binnen_3d.zet_actief(in_3d and binnen)
	binnen_2d.zet_actief(not in_3d and binnen)
	spook_3d.zet_actief(in_3d and spook)
	spook_2d.zet_actief(not in_3d and spook)
	if not binnen and not spook:
		wereld_3d.zet_actief(in_3d)
		wereld_2d.zet_actief(not in_3d)
	hud.zet_weergave("3D" if in_3d else "2D")
