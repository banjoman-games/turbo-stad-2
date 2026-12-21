class_name Wereld3D
extends Node3D
## De 3D-weergave. 1 meter in de simulatie = 1 meter in 3D.
## Simulatie (x, y) wordt in 3D (x, 0, y). De auto-modellen kijken met hun neus naar +x.

## Kenney-automodel. Bestaat het bestand niet, dan bouwen we een eenvoudige auto in code.
const AUTO_MODEL := "res://assets/autos/auto.glb"
const AUTO_MODEL_DRAAI := 0.0   ## extra draaiing als het model niet naar +x kijkt
const ZON_KRACHT := 0.9
const ZON_SCHADUW_CORRECTIE := 0.33

var spel: Spel
var _auto_model: Node3D
var _camera: Camera3D
var _cam_hoek := 0.0
var _zon: DirectionalLight3D
var _env: Environment
var _schaduwvlek: MeshInstance3D   ## nep-schaduw onder de auto als echte schaduwen uit staan


func start(s: Spel) -> void:
	spel = s
	_maak_omgeving()
	_maak_veld()
	_auto_model = _maak_auto()
	add_child(_auto_model)
	_schaduwvlek = _maak_schaduwvlek()
	_auto_model.add_child(_schaduwvlek)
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
	_zon.light_energy = ZON_KRACHT * (ZON_SCHADUW_CORRECTIE if Instellingen.schaduwen else 1.0)
	_schaduwvlek.visible = not Instellingen.schaduwen
	_camera.far = Instellingen.kijkafstand
	# Mist vanaf 60% van de kijkafstand, zodat de wereld niet abrupt ophoudt.
	_env.fog_depth_begin = Instellingen.kijkafstand * 0.6
	_env.fog_depth_end = Instellingen.kijkafstand


func zet_actief(aan: bool) -> void:
	visible = aan
	_camera.current = aan
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	if aan:
		_cam_hoek = spel.auto.hoek
		_process(1.0)


func _process(dt: float) -> void:
	if spel == null:
		return
	var a := spel.auto
	_auto_model.position = Vector3(a.pos.x, 0.0, a.pos.y)
	_auto_model.rotation.y = -a.hoek

	# Camera: draait rustig mee met de auto en hangt erachter en erboven.
	_cam_hoek = lerp_angle(_cam_hoek, a.hoek, minf(1.0, dt * 4.0))
	var achter := Vector2.from_angle(_cam_hoek) * -9.0
	var doel := Vector3(a.pos.x + achter.x, 4.2, a.pos.y + achter.y)
	_camera.position = _camera.position.lerp(doel, minf(1.0, dt * 10.0)) if dt < 1.0 else doel
	_camera.look_at(Vector3(a.pos.x, 1.0, a.pos.y))


func _maak_omgeving() -> void:
	var lucht := ProceduralSkyMaterial.new()
	lucht.sky_top_color = Color(0.35, 0.55, 0.85)
	lucht.sky_horizon_color = Color(0.7, 0.8, 0.9)
	lucht.ground_horizon_color = Color(0.7, 0.8, 0.9)
	var sky := Sky.new()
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


func _maak_veld() -> void:
	var veld := Testveld.VELD
	# gras: een grote vlakte, het veld zelf iets lichter
	_vlak(veld.grow(300), -0.02, Testveld.KLEUR_GRAS.darkened(0.25))
	_vlak(veld, -0.01, Testveld.KLEUR_GRAS)
	for r in Testveld.ASFALT:
		_vlak(r.grow(0.6), 0.0, Color(0.6, 0.6, 0.6))
	for r in Testveld.ASFALT:
		_vlak(r, 0.01, Testveld.KLEUR_ASFALT)
	for s in Testveld.streepjes():
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var r := Rect2(a, Vector2.ZERO).expand(b).grow(0.15)
		_vlak(r, 0.02, Testveld.KLEUR_LIJN)

	# pionnen: één gedeelde mesh
	var pion := CylinderMesh.new()
	pion.top_radius = 0.04
	pion.bottom_radius = 0.3
	pion.height = 0.75
	pion.radial_segments = 10
	pion.material = _materiaal(Testveld.KLEUR_PION)
	for p in Testveld.pionnen():
		var m := MeshInstance3D.new()
		m.mesh = pion
		m.position = Vector3(p.x, 0.375, p.y)
		add_child(m)

	# hek rondom
	var hek := _materiaal(Testveld.KLEUR_HEK)
	for r in [Rect2(veld.position.x, veld.position.y - 0.1, veld.size.x, 0.2),
			Rect2(veld.position.x, veld.end.y - 0.1, veld.size.x, 0.2),
			Rect2(veld.position.x - 0.1, veld.position.y, 0.2, veld.size.y),
			Rect2(veld.end.x - 0.1, veld.position.y, 0.2, veld.size.y)]:
		var box := BoxMesh.new()
		box.size = Vector3(r.size.x, 1.2, r.size.y)
		box.material = hek
		var m := MeshInstance3D.new()
		m.mesh = box
		m.position = Vector3(r.get_center().x, 0.6, r.get_center().y)
		add_child(m)


## Een plat vlak op hoogte y.
func _vlak(r: Rect2, y: float, kleur: Color) -> void:
	var plane := PlaneMesh.new()
	plane.size = r.size
	plane.material = _materiaal(kleur)
	var m := MeshInstance3D.new()
	m.mesh = plane
	m.position = Vector3(r.get_center().x, y, r.get_center().y)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _materiaal(kleur: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = kleur
	mat.roughness = 0.9
	return mat


## Een donkere, zachte vlek onder de auto. Kost bijna niets, ook op de zwakke laptop.
func _maak_schaduwvlek() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(Auto.LENGTE * 1.25, Auto.BREEDTE * 1.4)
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


func _maak_auto() -> Node3D:
	if ResourceLoader.exists(AUTO_MODEL):
		var houder := Node3D.new()
		var model: Node3D = (load(AUTO_MODEL) as PackedScene).instantiate()
		model.rotation.y = AUTO_MODEL_DRAAI
		houder.add_child(model)
		return houder
	return _reserve_auto()


## Eenvoudige auto van blokjes, zolang er geen Kenney-model is.
func _reserve_auto() -> Node3D:
	var auto := Node3D.new()
	var l := Auto.LENGTE
	var b := Auto.BREEDTE
	var kleur := spel.auto.kleur
	_blok(auto, Vector3(l, 0.7, b), Vector3(0, 0.6, 0), kleur)                          # onderkant
	_blok(auto, Vector3(l * 0.5, 0.55, b * 0.85), Vector3(-l * 0.05, 1.2, 0), kleur.darkened(0.1))   # cabine
	_blok(auto, Vector3(0.05, 0.45, b * 0.75), Vector3(l * 0.2 + 0.01, 1.2, 0), Color(0.5, 0.7, 0.9))  # voorruit
	_blok(auto, Vector3(0.05, 0.45, b * 0.75), Vector3(-l * 0.3 - 0.01, 1.2, 0), Color(0.4, 0.55, 0.7)) # achterruit
	for z in [-b * 0.35, b * 0.35]:
		_blok(auto, Vector3(0.05, 0.15, 0.3), Vector3(l / 2, 0.7, z), Color(1, 0.95, 0.7))   # koplamp
		_blok(auto, Vector3(0.05, 0.15, 0.3), Vector3(-l / 2, 0.7, z), Color(0.8, 0.05, 0.05)) # achterlicht
	var wiel := CylinderMesh.new()
	wiel.top_radius = 0.35
	wiel.bottom_radius = 0.35
	wiel.height = 0.28
	wiel.radial_segments = 12
	wiel.material = _materiaal(Color(0.08, 0.08, 0.08))
	for x in [-l * 0.3, l * 0.3]:
		for z in [-b / 2, b / 2]:
			var m := MeshInstance3D.new()
			m.mesh = wiel
			m.position = Vector3(x, 0.35, z)
			m.rotation.x = PI / 2
			auto.add_child(m)
	return auto


func _blok(ouder: Node3D, maat: Vector3, pos: Vector3, kleur: Color) -> void:
	var box := BoxMesh.new()
	box.size = maat
	box.material = _materiaal(kleur)
	var m := MeshInstance3D.new()
	m.mesh = box
	m.position = pos
	ouder.add_child(m)
