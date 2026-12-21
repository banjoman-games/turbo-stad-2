extends Node
## Meetstand: start het spel met  godot --path . -- --meten
## De auto rijdt vanzelf rondjes over de rondweg; elke kwaliteitsstand wordt 5 seconden gemeten in 3D (en daarna 2D).
## De uitkomst komt in de terminal. Met  -- --meten --foto  komt er per meting ook een screenshot in user://.
## Je eigen instelling wordt daarna teruggezet.

const MEET_TIJD := 5.0
const OPWARMEN := 1.5

var main: Node
var _oude_kwaliteit: int
var _stappen := []      # [weergave_3d, kwaliteit]
var _stap := -1
var _tijd := 0.0
var _frames := 0
var _traagste := 0.0


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_oude_kwaliteit = Instellingen.kwaliteit
	for k in 3:
		_stappen.append([true, k])
	_stappen.append([false, Instellingen.Kwaliteit.MIDDEL])
	print("Meten op: ", RenderingServer.get_video_adapter_name())
	_volgende()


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
	main.spel.auto.pos = Testveld.START_POS
	main.spel.auto.hoek = Testveld.START_HOEK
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
		print("%s %-6s gem. %4d fps   traagste beeldje %5.1f ms   geheugen %4.0f MB   video %4.0f MB" % [
			"3D" if main.in_3d else "2D", Instellingen.naam(), roundi(_frames / _tijd), _traagste * 1000.0,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		if "--foto" in OS.get_cmdline_user_args():
			var pad := "user://meten_%d_%s_%s.png" % [_stap, "3d" if main.in_3d else "2d", Instellingen.naam()]
			get_viewport().get_texture().get_image().save_png(pad)
			print("   foto: ", ProjectSettings.globalize_path(pad))
		_volgende()


## Stuur naar het volgende punt op de rondweg (met de klok mee).
const ROUTE := [Vector2(200, 26), Vector2(214, 40), Vector2(214, 120), Vector2(200, 134),
		Vector2(40, 134), Vector2(26, 120), Vector2(26, 40), Vector2(40, 26)]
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
