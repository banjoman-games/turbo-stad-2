extends Node
## Meetstand: start het spel met  godot --path . -- --meten
## De auto rijdt vanzelf een rondje door de stad en de heuvels; elke kwaliteitsstand wordt 5 seconden gemeten in 3D (en daarna 2D).
## De uitkomst komt in de terminal. Met  -- --meten --foto  komt er per meting ook een screenshot in user://.
## Je eigen instelling wordt daarna teruggezet.
## Met  -- --meten --pos=x,y[,hoek]  wordt alleen een 3D- en 2D-foto op die plek gemaakt (voor testen).
## Met  --uur=22  staat de klok vast op die tijd (anders 10 uur).
## Met  --weer=2  is het steeds dat weer (0 zon, 1 bewolkt, 2 regen, 3 mist, 4 sneeuw).
## Met  --haven  rijdt hij het rondje op het haveneiland.
## Met  --lopen  erbij stapt het poppetje eerst uit.
## Met  --cam=x,y,hoogte  erbij kijkt de 3D-camera vanaf die plek naar de auto.

const MEET_TIJD := 5.0
const OPWARMEN := 1.5

var main: Node
var _oude_kwaliteit: int
var _stappen := []      # [weergave_3d, kwaliteit]
var _stap := -1
var _tijd := 0.0
var _frames := 0
var _traagste := 0.0


var _foto_pos := Vector2.INF   ## met --pos=x,y: alleen een 3D- en 2D-foto op die plek maken


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--uur="):                # klok vastzetten
			main.spel.klimaat.uur = float(arg.trim_prefix("--uur="))
		elif arg.begins_with("--weer="):             # 0 zon, 1 bewolkt, 2 regen, 3 mist, 4 sneeuw
			main.spel.klimaat.zet_weer(int(arg.trim_prefix("--weer=")) as Klimaat.Weer)
	main.spel.klimaat.stilstaan = true
	main.spel.botsen = false   # de testauto rijdt een vast rondje, dwars door alles heen
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for arg in OS.get_cmdline_user_args():
		if arg == "--pos=start":
			_foto_pos = main.spel.wegen.start_pos
			_maak_fotos(rad_to_deg(main.spel.wegen.start_hoek))
			return
		if arg.begins_with("--pos="):
			var d := arg.trim_prefix("--pos=").split(",")
			_foto_pos = Vector2(float(d[0]), float(d[1]))
			_maak_fotos(float(d[2]) if d.size() > 2 else 0.0)
			return
	_oude_kwaliteit = Instellingen.kwaliteit
	for k in 3:
		_stappen.append([true, k])
	_stappen.append([false, Instellingen.Kwaliteit.MIDDEL])
	print("Meten op: ", RenderingServer.get_video_adapter_name())
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_volgende()


func _maak_fotos(hoek_graden: float) -> void:
	set_process(false)
	var a: Auto = main.spel.auto
	a.pos = _foto_pos
	a.hoek = deg_to_rad(hoek_graden)
	a.hoogte = main.spel.terrein.hoogte(a.pos)
	if "--lopen" in OS.get_cmdline_user_args():
		main.spel.wissel_in_uit()
	main.spel.zoek_zichtbare()
	main.spel.voetgangers.vul()
	main.spel.verkeer.vul()
	main.spel.zoek_zichtbare()
	main.wereld_3d.zet_actief(true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cam="):
			# Vrije camera op (x, y, hoogte) die naar de auto kijkt.
			var c := arg.substr(6).split_floats(",")
			main.wereld_3d.camera_vast = Vector3(c[0], c[2], c[1])
	for i in 60:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://foto_3d.png")
	main.in_3d = false
	main._toon_weergave()
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://foto_2d.png")
	print("fotos: ", ProjectSettings.globalize_path("user://"))
	get_tree().quit()


func _volgende() -> void:
	_stap += 1
	if _stap >= _stappen.size():
		Instellingen.zet_kwaliteit(_oude_kwaliteit as Instellingen.Kwaliteit)
		get_tree().quit()
		return
	main.in_3d = _stappen[_stap][0]
	main._toon_weergave()
	Instellingen.kwaliteit = _stappen[_stap][1]
	Instellingen._pas_toe()
	main.spel.auto.pos = ROUTE[0]
	main.spel.auto.hoek = (ROUTE[1] - ROUTE[0]).angle()
	_doel = 1
	main.spel.auto.snelheid = 0.0
	_tijd = -OPWARMEN
	_frames = 0
	_traagste = 0.0


func _process(dt: float) -> void:
	_rij_rondje()
	_tijd += dt
	if _tijd < 0.0:
		return
	_frames += 1
	_traagste = maxf(_traagste, dt)
	if _tijd >= MEET_TIJD:
		print("%s %-6s gem. %4d fps   traagste %5.1f ms   %6d driehoeken   %4d tekenopdr.   geheugen %4.0f MB   video %4.0f MB" % [
			"3D" if main.in_3d else "2D", Instellingen.naam(), roundi(_frames / _tijd), _traagste * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		var vp := get_viewport().get_viewport_rid()
		print("      tijd per beeldje: scripts %.1f ms, physics %.1f ms, tekenen CPU %.1f ms, videokaart %.1f ms" % [
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(),
			RenderingServer.viewport_get_measured_render_time_gpu(vp)])
		if "--foto" in OS.get_cmdline_user_args():
			var pad := "user://meten_%d_%s_%s.png" % [_stap, "3d" if main.in_3d else "2d", Instellingen.naam()]
			get_viewport().get_texture().get_image().save_png(pad)
			print("   foto: ", ProjectSettings.globalize_path(pad))
		_volgende()


## Rondje van 12 punten rond het stadsgebied, deels de heuvels in.
var ROUTE := range(12).map(func(i): return (Terrein.HAVENSTAD if "--haven" in OS.get_cmdline_user_args() else Terrein.STAD_MIDDEN) + Vector2.from_angle(i * TAU / 12.0) * 230.0)
var _doel := 0

func _rij_rondje() -> void:
	var a: Auto = main.spel.auto
	if a.pos.distance_to(ROUTE[_doel]) < 12.0:
		_doel = (_doel + 1) % ROUTE.size()
	var verschil := angle_difference(a.hoek, (ROUTE[_doel] - a.pos).angle())
	var sturen := clampf(verschil * 2.5, -1.0, 1.0)
	Input.action_release("links")
	Input.action_release("rechts")
	if sturen > 0.0:
		Input.action_press("rechts", sturen)
	elif sturen < 0.0:
		Input.action_press("links", -sturen)
	Input.action_press("gas", 1.0 if absf(verschil) < 0.6 else 0.5)
