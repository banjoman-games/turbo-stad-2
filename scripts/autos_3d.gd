class_name Autos3D
extends Node3D
## Alle auto's in de buurt in 3D. Elke auto is één mesh (één tekenopdracht), gemaakt in code.
## Of een mesh uit assets/autos (`Auto.model()`, gemaakt met gereedschap/maak_autos.gd) met een materiaal per lakkleur.

const GLAS := Color(0.35, 0.5, 0.65)
const ZWART := Color(0.08, 0.08, 0.09)
const UITLAAT := Vector3(0.66, 2.0, 0.16)   ## van de tractor
const WIELEN_TOT := 45.0    ## verder weg zie je niet of ze draaien (m)

var spel: Spel
var _nodes := {}            ## Auto -> Node3D
var _rol := {}              ## Auto -> Rol: hoe ver zijn wielen gedraaid zijn
var _meshes := {}           ## [soort, kleur] -> Mesh
var _materiaal := StandardMaterial3D.new()
static var _lak := {}       ## kleur -> ShaderMaterial
static var _roet: StandardMaterial3D
var _wrakken := {}          ## Auto -> het materiaal dat hij had voor de knal


class Rol:
	var pos: Vector2
	var hoek: float
	var meters := 0.0
	var stuur := 0.0


func start(s: Spel) -> void:
	spel = s
	if s.bezit and not s.bezit.overgespoten.is_connected(_andere_kleur):
		s.bezit.overgespoten.connect(_andere_kleur)
	_materiaal.vertex_color_use_as_albedo = true
	_materiaal.vertex_color_is_srgb = true
	_materiaal.roughness = 0.7


## De node van een auto; wordt gemaakt als die er nog niet is.
func node(a: Auto) -> Node3D:
	if not _nodes.has(a):
		var n := _maak(a)
		_nodes[a] = n
		add_child(n)
		_zet_neer(a, n)
	return _nodes[a]


## Zwartgeblakerd na een ontploffing, en weer gewoon als hij gemaakt is.
func _blaker(a: Auto, n: Node3D) -> void:
	if a.wrak:
		if _roet == null:
			_roet = StandardMaterial3D.new()
			_roet.albedo_color = Color(0.07, 0.065, 0.06)
			_roet.roughness = 0.9
		_wrakken[a] = (n as MeshInstance3D).material_override
		(n as MeshInstance3D).material_override = _roet
	else:
		(n as MeshInstance3D).material_override = _wrakken[a]
		_wrakken.erase(a)


func _andere_kleur(a: Auto) -> void:
	if _nodes.get(a) is MeshInstance3D:
		var nieuw := _maak(a) as MeshInstance3D
		(_nodes[a] as MeshInstance3D).mesh = nieuw.mesh
		(_nodes[a] as MeshInstance3D).material_override = nieuw.material_override
		nieuw.free()
		_wrakken.erase(a)


func _process(dt: float) -> void:
	if spel == null:
		return
	for a in _nodes.keys():
		if a != spel.auto and not spel.zichtbaar.has(a):
			_nodes[a].queue_free()
			_nodes.erase(a)
			_rol.erase(a)
			_wrakken.erase(a)
	for a: Auto in spel.zichtbaar:
		var n := node(a)
		if a.wrak != _wrakken.has(a):
			_blaker(a, n)
		if a.heeft_sirene():
			_zwaai(n, a)
		elif a.vliegt:
			_rotor(n, a, dt)
		elif a.vaart:
			_zog(n, a)
		elif a.soort == Auto.Soort.TRACTOR or a.soort == Auto.Soort.HOBBELSLAK:
			_pufjes(n, a)
		# De auto van de speler zet Wereld3D zelf neer (veren, kantelen in de lucht).
		if a != spel.auto and not is_nan(a.hoogte) and n.position != Vector3(a.pos.x, a.hoogte, a.pos.y):
			_zet_neer(a, n)
		_draai_wielen(a, n, dt)


## Rollen en sturen volgt uit hoe de auto beweegt, dus het werkt ook voor het verkeer. De shader (lak.gdshader) draait ze.
func _draai_wielen(a: Auto, n: Node3D, dt: float) -> void:
	var r: Rol = _rol.get(a)
	if r and r.pos == a.pos and a != spel.auto:              # geparkeerd: dat zijn de meeste
		return
	if a.vaart or a.soort == Auto.Soort.HELI or a.soort == Auto.Soort.SNEEUWSCOOTER:
		return
	if r == null:
		r = Rol.new()
		r.pos = a.pos
		r.hoek = a.hoek
		_rol[a] = r
	var stap := a.pos - r.pos
	var bocht := angle_difference(r.hoek, a.hoek)
	r.pos = a.pos
	r.hoek = a.hoek
	if a.pos.distance_squared_to(spel.speler_pos()) > WIELEN_TOT * WIELEN_TOT or stap.length_squared() > 25.0:
		return
	var ds := stap.dot(a.vooruit())
	var wens := r.stuur
	if a == spel.auto and not spel.te_voet:
		wens = a.stuur * 0.5
	elif absf(ds) > 0.01:
		wens = clampf(atan(a.lengte * 0.6 * bocht / ds), -0.55, 0.55)
	if ds == 0.0 and absf(wens - r.stuur) < 0.002:
		return                                               # staat stil: niets te doen
	if not (a.vliegt and a.in_lucht):
		r.meters = fposmod(r.meters + ds, 4000.0)
	r.stuur = lerpf(r.stuur, wens, minf(1.0, dt * 10.0))
	(n as GeometryInstance3D).set_instance_shader_parameter("rollen", Vector3(r.meters, r.stuur, smoothstep(7.0, 16.0, absf(a.snelheid))))


## Propeller of rotor: draait als jij erin zit. Een passagiersvliegtuig heeft alleen zijn naam op de romp.
func _rotor(n: Node3D, a: Auto, dt: float) -> void:
	if a.soort == Auto.Soort.PASSAGIER:
		if n.get_node_or_null("Naam0") == null:
			for i in 2:
				var l := Label3D.new()
				l.name = "Naam%d" % i
				l.text = a.maatschappij()
				l.font_size = 96
				l.pixel_size = 0.0105
				l.modulate = a.kleur.darkened(0.15)
				l.outline_size = 0
				l.double_sided = false
				l.position = Vector3(5.6 if i == 0 else 5.6, 3.95, 1.5 if i == 0 else -1.5)
				l.rotation = Vector3(-0.72, 0.0, 0.0) if i == 0 else Vector3(-0.72, PI, 0.0)
				n.add_child(l)
		return
	var r := n.get_node_or_null("Rotor") as MeshInstance3D
	if r == null:
		r = MeshInstance3D.new()
		r.name = "Rotor"
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if a.soort == Auto.Soort.HELI:
			_kist(st, 0.0, 0.07, Vector4(-4.6, 4.6, -4.6, 4.6), 0.14, 0.14, ZWART, ZWART)
			_kist(st, 0.0, 0.07, Vector4(-0.14, 0.14, -0.14, 0.14), 4.6, 4.6, ZWART, ZWART)
			r.position = Vector3(0.1, 2.85, 0.0)
		else:
			_kist(st, -1.05, 1.05, Vector4(0.0, 0.07, 0.0, 0.07), 0.11, 0.11, ZWART, ZWART)
			r.position = Vector3(4.12, 1.2, 0.0)
		r.mesh = st.commit()
		r.mesh.surface_set_material(0, _materiaal)
		n.add_child(r)
	if a.zwaailicht or (a == spel.auto and not spel.te_voet):
		if a.soort == Auto.Soort.HELI:
			r.rotation.y = wrapf(r.rotation.y + dt * 23.0, 0.0, TAU)
		else:
			r.rotation.x = wrapf(r.rotation.x + dt * 31.0, 0.0, TAU)


## Grijze wolkjes uit de uitlaat van een rijdende tractor.
func _pufjes(n: Node3D, a: Auto) -> void:
	var z := n.get_node_or_null("Pufjes") as CPUParticles3D
	if z == null:
		z = CPUParticles3D.new()
		z.name = "Pufjes"
		z.amount = 7
		z.lifetime = 1.3
		z.local_coords = false
		z.direction = Vector3.UP
		z.spread = 12.0
		z.initial_velocity_min = 0.9
		z.initial_velocity_max = 1.4
		z.gravity = Vector3(0, 0.3, 0)
		z.scale_amount_min = 0.5
		z.scale_amount_max = 1.2
		var wolk := SphereMesh.new()
		wolk.radius = 0.13
		wolk.height = 0.26
		wolk.radial_segments = 6
		wolk.rings = 3
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.45, 0.47)
		wolk.material = mat
		z.mesh = wolk
		z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z.position = UITLAAT
		if a.soort == Auto.Soort.HOBBELSLAK:                 # dikke witte stoomwolken
			z.position = Vector3(1.05, 2.45, 0.0)
			z.lifetime = 1.8
			z.scale_amount_min = 0.9
			z.scale_amount_max = 2.2
			mat.albedo_color = Color(0.93, 0.93, 0.95)
		z.emitting = false
		n.add_child(z)
	z.emitting = absf(a.snelheid) > 0.4 and not (a.soort == Auto.Soort.HOBBELSLAK and spel.treinroof.op_dak())      # anders vliegt de rook in je gezicht


## Wit schuim achter een varende boot.
func _zog(n: Node3D, a: Auto) -> void:
	var z := n.get_node_or_null("Zog") as CPUParticles3D
	if z == null:
		z = CPUParticles3D.new()
		z.name = "Zog"
		z.amount = 70
		z.randomness = 0.6
		z.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		z.emission_box_extents = Vector3(0.7, 0.02, 0.8)
		z.lifetime = 1.4
		z.local_coords = false
		z.direction = Vector3(-0.4, 1, 0)
		z.spread = 70.0
		z.initial_velocity_min = 0.6
		z.initial_velocity_max = 1.6
		z.gravity = Vector3(0, -2.2, 0)
		z.scale_amount_min = 0.3
		z.scale_amount_max = 1.1
		var vlok := BoxMesh.new()
		vlok.size = Vector3(0.4, 0.1, 0.4)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.92, 0.97, 1.0)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		vlok.material = mat
		z.mesh = vlok
		z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z.position = Vector3(-3.3, 0.0, 0.0)
		n.add_child(z)
	z.emitting = absf(a.snelheid) > 4.0


## Blauwe lampen op het dak: links en rechts lichten om de beurt op.
func _zwaai(n: Node3D, a: Auto) -> void:
	if n.get_node_or_null("Zwaai") == null:
		var houder := Node3D.new()
		houder.name = "Zwaai"
		n.add_child(houder)
		for zij: float in [-1.0, 1.0]:
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.vertex_color_use_as_albedo = false
			var st := SurfaceTool.new()                          # alle lampen van een kant samen: één tekenopdracht
			for lamp: Array in Auto.ZWAAILAMPEN[a.soort]:
				var box := BoxMesh.new()
				box.size = lamp[1]
				st.append_from(box, 0, Transform3D(Basis(), lamp[0] * Vector3(1, 1, zij)))
			st.set_material(mat)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			houder.add_child(mi)
		if a.soort == Auto.Soort.BOEVENBUS:
			for zij: float in [-1.0, 1.0]:
				var l := Label3D.new()
				l.text = "POLITIE"
				l.font_size = 64
				l.pixel_size = 0.0075
				l.outline_size = 0
				l.double_sided = false
				l.position = Vector3(-0.75, 1.6, zij * (a.breedte * 0.5 + 0.02))
				l.rotation.y = 0.0 if zij > 0.0 else PI
				houder.add_child(l)
	var links := Time.get_ticks_msec() % 360 < 180
	for i in 2:
		var mat: StandardMaterial3D = (n.get_node("Zwaai").get_child(i) as MeshInstance3D).mesh.surface_get_material(0)
		mat.albedo_color = Color(0.3, 0.55, 1.0) if a.zwaailicht and links == (i == 0) else Color(0.03, 0.06, 0.3)


func _zet_neer(a: Auto, n: Node3D) -> void:
	var omhoog := spel.terrein.normaal(a.pos) if a.hoogte < spel.terrein.hoogte(a.pos) + 0.5 else Garage.normaal(a.pos)
	var voor := Vector3(cos(a.hoek), 0.0, sin(a.hoek))
	var x := (voor - omhoog * voor.dot(omhoog)).normalized()
	n.basis = Basis(x, omhoog, x.cross(omhoog))
	if a.vliegt and a.in_lucht:                  # neus in de vliegrichting; een wrak tolt om zijn as
		n.basis = n.basis * Basis(Vector3.BACK, atan2(a.vz * 0.6, maxf(a.snelheid, 1.0))) * Basis(Vector3.RIGHT, a.hoogte * 0.05 if a.wrak else 0.0)
	n.position = Vector3(a.pos.x, a.hoogte, a.pos.y)


func _maak(a: Auto) -> Node3D:
	if a.model() != "":
		var auto := MeshInstance3D.new()
		if not _meshes.has(a.model()):
			_meshes[a.model()] = load("res://assets/autos/%s.res" % a.model())
		auto.mesh = _meshes[a.model()]
		auto.material_override = lak(a.kleur)
		auto.lod_bias = 0.5                                  # iets eerder de eenvoudige versie
		return auto
	var sleutel := [a.soort, a.kleur]
	if not _meshes.has(sleutel):
		_meshes[sleutel] = _bouw(a)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[sleutel]
	mi.material_override = lak(Color.WHITE)               # de kleur zit al in de mesh; dit materiaal laat de wielen draaien
	return mi


static func lak(kleur: Color) -> ShaderMaterial:
	if not _lak.has(kleur):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/autos/lak.gdshader")
		m.set_shader_parameter("lak", kleur)
		_lak[kleur] = m
	return _lak[kleur]


# ---------------------------------------------------------------- modellen

func _bouw(a: Auto) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_geen_wiel(st)
	var l := a.lengte * 0.5
	var b := a.breedte * 0.5
	var k := a.kleur
	if a.tweewieler:
		if a.soort == Auto.Soort.FIETS:
			_bouw_fiets(st, k)
		elif a.soort == Auto.Soort.SNEEUWSCOOTER:
			_bouw_sneeuwscooter(st, k)
		else:
			_bouw_scooter(st, k)
		var twee := st.commit()
		twee.surface_set_material(0, _materiaal)
		return twee
	if a.soort == Auto.Soort.BUGGY:
		_bouw_buggy(st, k)
		var buggy := st.commit()
		buggy.surface_set_material(0, _materiaal)
		return buggy
	if a.soort == Auto.Soort.HOBBELSLAK or a.soort == Auto.Soort.WAGON:
		if a.soort == Auto.Soort.WAGON:
			_bouw_wagon(st, k)
		else:
			_bouw_hobbelslak(st, k)
		var stoom := st.commit()
		stoom.surface_set_material(0, _materiaal)
		return stoom
	if a.soort == Auto.Soort.RACEAUTO:
		_bouw_raceauto(st, k)
		var race := st.commit()
		race.surface_set_material(0, _materiaal)
		return race
	if a.vaart:
		_bouw_boot(st, k)
		var boot := st.commit()
		boot.surface_set_material(0, _materiaal)
		return boot
	if a.vliegt:
		if a.soort == Auto.Soort.HELI:
			_bouw_heli(st, k)
		elif a.soort == Auto.Soort.PASSAGIER:
			_bouw_passagier(st, k)
		else:
			_bouw_vliegtuig(st, k)
		var m := st.commit()
		m.surface_set_material(0, _materiaal)
		return m
	_bouw_bus(st, l, b, k)
	var mesh := st.commit()
	mesh.surface_set_material(0, _materiaal)
	return mesh


## De stadsbus (die zit niet in de Car Kit): grote ramen, deuren rechts, een lijnbord en spiegels.
func _bouw_bus(st: SurfaceTool, l: float, b: float, k: Color) -> void:
	var grijs := Color(0.27, 0.28, 0.32)
	var dak := Color(0.94, 0.94, 0.92)
	var assen: Array[float] = [-l * 0.58, l * 0.6]
	_kist(st, 0.3, 0.55, Vector4(-l + 0.05, l - 0.05, -l, l), b * 0.96, b, grijs, grijs)                 # bumperrand
	var vanaf := -l
	for as_x: float in [assen[0], assen[1], INF]:                                                          # zijkant met wielkasten
		var tot := minf(as_x - 0.62, l)
		_kist(st, 0.55, 1.15, Vector4(vanaf, tot, vanaf, tot), b, b, k, k)
		if as_x < l:
			_kist(st, 0.95, 1.15, Vector4(as_x - 0.62, as_x + 0.62, as_x - 0.62, as_x + 0.62), b, b, k, k)
			_kist(st, 0.3, 0.95, Vector4(as_x - 0.62, as_x + 0.62, as_x - 0.62, as_x + 0.62), b * 0.72, b * 0.72, ZWART, ZWART)
			for zij: float in [-1.0, 1.0]:
				_wiel(st, Vector3(as_x, 0.46, zij * (b - 0.13)), zij, 0.46)
		vanaf = as_x + 0.62
	_kist(st, 1.15, 1.27, Vector4(-l, l, -l, l), b * 1.005, b * 1.005, dak, dak)                         # witte bies
	_kist(st, 1.27, 2.3, Vector4(-l + 0.03, l - 0.03, -l + 0.06, l - 0.16), b * 0.975, b * 0.95, GLAS, k)
	for i in 7:                                                                                             # stijlen tussen de ramen
		var x := -l + 0.14 + i * (l * 2.0 - 0.75) / 6.0
		_kist(st, 1.27, 2.3, Vector4(x - 0.08, x + 0.08, x - 0.08, x + 0.08), b, b * 0.975, k, k)
	_kist(st, 2.3, 2.62, Vector4(-l, l, -l, l - 0.05), b, b * 0.98, k, k)
	_kist(st, 2.62, 2.78, Vector4(-l, l - 0.05, -l + 0.2, l - 0.3), b * 0.98, b * 0.84, dak, dak)        # rond dak
	for x: float in [-l * 0.5, l * 0.25]:
		_kist(st, 2.78, 2.94, Vector4(x - 0.75, x + 0.75, x - 0.65, x + 0.65), 0.6, 0.52, grijs.lightened(0.45), grijs.lightened(0.55))
	_kist(st, 2.34, 2.62, Vector4(l - 0.02, l + 0.03, l - 0.04, l + 0.01), b * 0.68, b * 0.68, Color(1.0, 0.65, 0.1), ZWART)   # lijnbord
	for x: float in [l * 0.83, -l * 0.08]:                                                                 # deuren, rechts
		_kist(st, 0.5, 2.25, Vector4(x - 0.52, x + 0.52, x - 0.52, x + 0.52), 0.02, 0.02, grijs, grijs, b * 1.0)
		for d: float in [-0.25, 0.25]:
			_kist(st, 0.68, 2.12, Vector4(x + d - 0.2, x + d + 0.2, x + d - 0.2, x + d + 0.2), 0.02, 0.02, GLAS.lightened(0.15), GLAS, b + 0.02)
	for zij: float in [-1.0, 1.0]:
		_kist(st, 1.7, 2.2, Vector4(l + 0.05, l + 0.15, l + 0.05, l + 0.15), 0.12, 0.12, ZWART, ZWART, zij * (b + 0.1))   # spiegels
		_kist(st, 2.18, 2.24, Vector4(l - 0.15, l + 0.14, l - 0.15, l + 0.14), 0.05, 0.05, ZWART, ZWART, zij * (b + 0.0))
		_kist(st, 0.64, 0.86, Vector4(l - 0.05, l + 0.03, l - 0.05, l + 0.02), 0.24, 0.24, LAMP, LAMP, zij * b * 0.7)
		_kist(st, 0.66, 0.98, Vector4(-l - 0.03, -l + 0.05, -l - 0.02, -l + 0.05), 0.12, 0.12, ACHTERLICHT, ACHTERLICHT, zij * b * 0.8)
	_kist(st, 0.36, 0.52, Vector4(l - 0.02, l + 0.03, l - 0.02, l + 0.03), 0.3, 0.3, Color(0.98, 0.8, 0.2), ZWART)   # nummerbord


const WIT := Color(0.93, 0.93, 0.91)

## Sportvliegtuigje met hoge vleugels: 8,5 m lang, 11 m breed.
func _bouw_vliegtuig(st: SurfaceTool, k: Color) -> void:
	_romp(st, [[-4.25, 1.6, 0.1, 0.16], [-2.2, 1.45, 0.42, 0.46], [-0.7, 1.4, 0.66, 0.7], [1.3, 1.35, 0.68, 0.68],
			[2.9, 1.25, 0.56, 0.52], [3.85, 1.2, 0.34, 0.34]], k, WIT)
	_romp(st, [[3.85, 1.2, 0.22, 0.22], [4.3, 1.2, 0.03, 0.03]], ZWART, ZWART)                         # neuskegel
	_kist(st, 1.8, 2.4, Vector4(-1.3, 1.7, -0.9, 0.85), 0.6, 0.46, GLAS, k)                           # cockpit
	_kist(st, 2.4, 2.56, Vector4(-0.75, 1.0, -0.7, 0.8), 5.5, 5.4, WIT, k)                            # vleugels
	for zij: float in [-1.0, 1.0]:
		_kist(st, 2.38, 2.6, Vector4(-0.7, 0.95, -0.65, 0.75), 0.35, 0.35, k, WIT, zij * 5.2)          # vleugelpunten
		_kist(st, 0.9, 2.4, Vector4(0.25, 0.37, 0.25, 0.37), 0.04, 0.04, WIT, WIT, zij * 0.72)
		_kist(st, 0.4, 1.1, Vector4(-0.1, 0.1, -0.2, 0.2), 0.05, 0.05, WIT, WIT, zij * 0.72)           # poten
		_wiel(st, Vector3(0.0, 0.35, zij * 0.88), zij)
	_wiel(st, Vector3(2.9, 0.35, 0.0), 1.0)
	_kist(st, 0.4, 0.95, Vector4(2.82, 2.98, 2.82, 2.98), 0.05, 0.05, WIT, WIT, -0.2)
	_kist(st, 1.62, 1.72, Vector4(-4.3, -3.2, -4.25, -3.35), 1.8, 1.75, WIT, k)                       # staart
	_kist(st, 1.7, 3.0, Vector4(-4.3, -2.9, -4.45, -3.85), 0.07, 0.05, k, k)


## Een plat stuk vleugel van wortel naar punt. Elk: Vector4(achter, voor, hoogte, z); dik in het midden.
func _vleugel(st: SurfaceTool, a: Vector4, b: Vector4, dik: float, kleur: Color) -> void:
	var p: Array[Vector3] = []
	for q: Vector4 in [a, b]:
		var d := dik if q == a else dik * 0.4
		p.append_array([Vector3(q.x, q.z, q.w), Vector3(q.y, q.z, q.w), Vector3(lerpf(q.x, q.y, 0.65), q.z + d, q.w)] as Array[Vector3])
	var m := (p[0] + p[1] + p[2] + p[3] + p[4] + p[5]) / 6.0
	_vlak(st, [p[0], p[1], p[4], p[3]], m, kleur.darkened(0.12))
	_vlak(st, [p[1], p[2], p[5], p[4]], m, kleur)
	_vlak(st, [p[2], p[0], p[3], p[5]], m, kleur)
	_vlak(st, [p[3], p[4], p[5]], m, kleur)


## Passagiersvliegtuig: 26 m lang en 25 m breed, met twee straalmotoren en een rij raampjes.
func _bouw_passagier(st: SurfaceTool, k: Color) -> void:
	var grijs := Color(0.72, 0.74, 0.78)
	_romp(st, [[-13.0, 4.0, 0.15, 0.2], [-10.0, 3.6, 0.85, 0.95], [-6.5, 3.15, 1.6, 1.65], [-3.0, 3.05, 1.72, 1.75], [8.6, 3.05, 1.72, 1.75],
			[10.8, 2.95, 1.5, 1.5], [12.2, 2.75, 0.95, 0.95], [13.0, 2.6, 0.25, 0.3]], WIT, grijs)
	for zij: float in [-1.0, 1.0]:
		_kist(st, 2.45, 2.75, Vector4(-8.3, 10.6, -8.3, 10.6), 0.06, 0.06, k, k, zij * 1.58)                          # streep
		for i in 13:
			var x := -5.6 + i * 1.12
			_kist(st, 3.12, 3.56, Vector4(x - 0.18, x + 0.18, x - 0.16, x + 0.16), 0.05, 0.05, GLAS, GLAS, zij * 1.62)
		for x: float in [9.35, -7.0]:                                                                               # deuren
			_kist(st, 2.15, 3.75, Vector4(x - 0.42, x + 0.42, x - 0.42, x + 0.42), 0.05, 0.05, grijs.darkened(0.2), grijs, zij * (1.58 if x > 0.0 else 1.42))
		_vleugel(st, Vector4(-2.6, 3.2, 2.0, zij * 1.3), Vector4(-4.6, -2.9, 2.75, zij * 12.0), 0.5, grijs)
		_vleugel(st, Vector4(-4.6, -2.9, 2.75, zij * 12.0), Vector4(-5.3, -4.4, 4.2, zij * 12.5), 0.16, k)            # punt omhoog
		_vleugel(st, Vector4(-12.4, -9.8, 4.1, zij * 0.4), Vector4(-13.3, -12.2, 4.4, zij * 4.6), 0.22, grijs)        # staartvleugel
		_motor(st, Vector3(1.2, 1.35, zij * 4.4), k)
		_kist(st, 0.5, 2.0, Vector4(-1.6, -1.3, -1.6, -1.3), 0.12, 0.12, grijs, grijs, zij * 2.1)                    # poten
		for x: float in [-2.05, -0.85]:
			_wiel(st, Vector3(x, 0.5, zij * 2.3), zij, 0.5)
		_wiel(st, Vector3(9.4, 0.42, zij * 0.28), zij, 0.42)
	_kist(st, 0.4, 1.7, Vector4(9.3, 9.5, 9.3, 9.5), 0.1, 0.1, grijs, grijs)
	_kist(st, 4.2, 8.0, Vector4(-12.9, -8.6, -13.6, -11.7), 0.16, 0.07, k, k)                                       # staart
	_kist(st, 3.3, 3.95, Vector4(11.0, 12.15, 10.7, 11.35), 1.12, 0.8, GLAS, GLAS)                                  # cockpit


## Straalmotor onder de vleugel: een buis met een donkere mond.
func _motor(st: SurfaceTool, m: Vector3, k: Color) -> void:
	var ringen := [[-1.7, 0.42], [-0.9, 0.78], [1.3, 0.85], [1.7, 0.74]]
	for j in 3:
		for i in 10:
			var h0 := i * TAU / 10.0
			var h1 := (i + 1) * TAU / 10.0
			var p: Array[Vector3] = []
			for q: Array in [[ringen[j], h0], [ringen[j], h1], [ringen[j + 1], h1], [ringen[j + 1], h0]]:
				p.append(m + Vector3(q[0][0], sin(q[1]) * q[0][1], cos(q[1]) * q[0][1]))
			_vlak(st, p, m, WIT if j == 2 else k)
	for eind: Array in [[1.55, 0.72], [-1.6, 0.44]]:
		var rond: Array[Vector3] = []
		for i in 10:
			rond.append(m + Vector3(eind[0], sin(i * TAU / 10.0) * eind[1], cos(i * TAU / 10.0) * eind[1]))
		_vlak(st, rond, m, ZWART)
	_kist(st, m.y + 0.6, m.y + 1.0, Vector4(-1.1, 1.0, -1.3, 0.6), 0.1, 0.1, k, k, m.z)


func _bouw_boot(st: SurfaceTool, k: Color) -> void:
	_kist(st, -0.5, 0.35, Vector4(-3.1, 1.0, -3.2, 1.0), 0.75, 1.08, WIT, WIT)
	_kist(st, 0.35, 0.75, Vector4(-3.2, 1.0, -3.2, 1.0), 1.08, 1.15, k, WIT)
	var m := Vector3(1.4, 0.1, 0.0)
	for z: float in [-1.0, 1.0]:                                                                        # de boeg
		_vlak(st, [Vector3(1.0, 0.35, z * 1.08), Vector3(3.3, 0.6, 0.0), Vector3(2.4, -0.45, 0.0), Vector3(1.0, -0.5, z * 0.75)], m, WIT)
		_vlak(st, [Vector3(1.0, 0.75, z * 1.15), Vector3(3.45, 0.95, 0.0), Vector3(3.3, 0.6, 0.0), Vector3(1.0, 0.35, z * 1.08)], m, k)
		_kist(st, 0.76, 1.15, Vector4(-1.0, -0.3, -1.1, -0.45), 0.36, 0.36, k, k, z * 0.5)               # stoelen
	_vlak(st, [Vector3(1.0, 0.75, -1.15), Vector3(3.45, 0.95, 0.0), Vector3(1.0, 0.75, 1.15)], m, WIT)
	_kist(st, 0.75, 1.35, Vector4(0.35, 0.95, 0.2, 0.35), 1.0, 0.85, GLAS, GLAS)                         # voorruit
	_kist(st, 0.1, 1.15, Vector4(-3.6, -3.1, -3.6, -3.15), 0.28, 0.24, ZWART, ZWART)                     # motor


func _bouw_fiets(st: SurfaceTool, k: Color) -> void:
	var trap := Vector2(-0.05, 0.3)
	for x: float in [-0.55, 0.55]:
		_dun_wiel(st, Vector2(x, 0.34), 0.34, 0.27, 0.022)
	_buis(st, trap, Vector2(-0.22, 0.88), 0.022, k)
	_buis(st, trap, Vector2(0.36, 0.78), 0.025, k)
	_buis(st, Vector2(-0.19, 0.76), Vector2(0.35, 0.82), 0.022, k)
	_buis(st, Vector2(-0.55, 0.34), trap, 0.018, k)
	_buis(st, Vector2(-0.55, 0.34), Vector2(-0.19, 0.76), 0.016, k)
	_buis(st, Vector2(0.55, 0.34), Vector2(0.33, 1.02), 0.022, WIT)
	_kist(st, 1.0, 1.04, Vector4(0.28, 0.33, 0.28, 0.33), 0.27, 0.27, ZWART, ZWART)          # stuur
	_kist(st, 0.88, 0.94, Vector4(-0.36, -0.1, -0.36, -0.08), 0.09, 0.08, ZWART, ZWART)      # zadel
	_kist(st, 0.28, 0.32, Vector4(-0.11, 0.01, -0.11, 0.01), 0.16, 0.16, ZWART, ZWART)       # trappers
	_kist(st, 0.7, 0.73, Vector4(-0.8, -0.3, -0.8, -0.3), 0.07, 0.07, ZWART, ZWART)          # bagagedrager
	_kist(st, 0.84, 0.92, Vector4(0.42, 0.48, 0.42, 0.48), 0.04, 0.04, LAMP, LAMP)
	_kist(st, 0.6, 0.66, Vector4(-0.84, -0.8, -0.84, -0.8), 0.03, 0.03, ACHTERLICHT, ACHTERLICHT)


func _bouw_scooter(st: SurfaceTool, k: Color) -> void:
	for x: float in [-0.58, 0.6]:
		_dun_wiel(st, Vector2(x, 0.24), 0.24, 0.0, 0.06)
	_kist(st, 0.24, 0.34, Vector4(-0.4, 0.42, -0.4, 0.42), 0.17, 0.17, k.darkened(0.3), ZWART)     # treeplank
	_kist(st, 0.34, 0.74, Vector4(-0.82, -0.12, -0.86, -0.2), 0.19, 0.16, k, k)                     # kont
	_kist(st, 0.74, 0.82, Vector4(-0.8, -0.16, -0.76, -0.2), 0.15, 0.13, ZWART, ZWART)              # zadel
	_kist(st, 0.3, 0.95, Vector4(0.38, 0.52, 0.28, 0.36), 0.24, 0.17, k, k)                         # beenschild
	_kist(st, 0.42, 0.5, Vector4(0.42, 0.8, 0.44, 0.76), 0.09, 0.08, k, k)                          # spatbord
	_kist(st, 0.95, 1.08, Vector4(0.24, 0.42, 0.24, 0.38), 0.11, 0.09, k, k)
	_kist(st, 1.0, 1.04, Vector4(0.24, 0.29, 0.24, 0.29), 0.3, 0.3, ZWART, ZWART)                   # stuur
	_kist(st, 0.97, 1.05, Vector4(0.4, 0.43, 0.4, 0.41), 0.06, 0.06, LAMP, LAMP)
	_kist(st, 0.56, 0.64, Vector4(-0.87, -0.84, -0.88, -0.85), 0.08, 0.08, ACHTERLICHT, ACHTERLICHT)
	for zij: float in [-1.0, 1.0]:                                                                    # spiegels
		_kist(st, 1.04, 1.2, Vector4(0.27, 0.29, 0.27, 0.29), 0.01, 0.01, ZWART, ZWART, zij * 0.22)
		_kist(st, 1.18, 1.27, Vector4(0.27, 0.29, 0.27, 0.29), 0.06, 0.06, ZWART, ZWART, zij * 0.24)


func _bouw_sneeuwscooter(st: SurfaceTool, k: Color) -> void:
	_kist(st, 0.0, 0.32, Vector4(-1.15, 0.25, -1.3, 0.35), 0.26, 0.26, ZWART, ZWART)                 # rupsband
	_kist(st, 0.32, 0.66, Vector4(-1.25, 0.2, -1.2, 0.1), 0.3, 0.22, k.darkened(0.25), k)
	_kist(st, 0.66, 0.8, Vector4(-1.15, 0.0, -1.1, -0.1), 0.2, 0.17, ZWART, ZWART)                   # zadel
	_kist(st, 0.24, 0.72, Vector4(0.1, 1.2, 0.15, 0.85), 0.42, 0.3, k, k)                            # motorkap
	_kist(st, 0.72, 1.12, Vector4(0.42, 0.62, 0.26, 0.34), 0.28, 0.22, GLAS, GLAS)                   # ruitje
	_kist(st, 0.94, 0.99, Vector4(0.12, 0.18, 0.12, 0.18), 0.36, 0.36, ZWART, ZWART)                 # stuur
	_kist(st, 0.48, 0.6, Vector4(1.02, 1.1, 0.94, 1.0), 0.16, 0.14, LAMP, LAMP)
	_kist(st, 0.52, 0.62, Vector4(-1.28, -1.22, -1.26, -1.2), 0.14, 0.14, ACHTERLICHT, ACHTERLICHT)
	for zij: float in [-1.0, 1.0]:
		_kist(st, 0.0, 0.06, Vector4(0.25, 1.35, 0.25, 1.5), 0.09, 0.09, k, k, zij * 0.46)            # ski's
		_kist(st, 0.06, 0.2, Vector4(1.36, 1.44, 1.44, 1.52), 0.08, 0.08, k, k, zij * 0.46)
		_kist(st, 0.06, 0.42, Vector4(0.72, 0.8, 0.62, 0.7), 0.03, 0.03, ZWART, ZWART, zij * 0.42)


## Open buggy: een lage bak met een rolkooi en dikke wielen.
func _bouw_buggy(st: SurfaceTool, k: Color) -> void:
	_kist(st, 0.38, 0.62, Vector4(-1.4, 1.3, -1.45, 1.35), 0.55, 0.62, ZWART, ZWART)
	_kist(st, 0.62, 0.92, Vector4(0.55, 1.6, 0.5, 1.2), 0.52, 0.42, k, k)                            # neus
	_kist(st, 0.62, 1.0, Vector4(-1.55, -0.75, -1.45, -0.8), 0.45, 0.38, Color(0.35, 0.36, 0.4), ZWART)   # motor
	_kist(st, 0.62, 0.7, Vector4(-0.6, 0.0, -0.6, 0.0), 0.5, 0.5, ZWART, ZWART)                      # stoelen
	_kist(st, 0.7, 1.25, Vector4(-0.72, -0.6, -0.86, -0.76), 0.5, 0.45, k.darkened(0.3), ZWART)
	_kist(st, 0.92, 1.0, Vector4(0.28, 0.34, 0.24, 0.3), 0.2, 0.2, ZWART, ZWART)                     # stuur
	for z: float in [-0.68, 0.68]:                                                                     # rolkooi
		_kist(st, 0.55, 1.95, Vector4(-0.95, -0.86, -0.75, -0.66), 0.045, 0.045, k, k, z)
		_kist(st, 0.55, 1.95, Vector4(0.78, 0.87, 0.18, 0.27), 0.045, 0.045, k, k, z)
		_kist(st, 1.9, 1.98, Vector4(-0.75, 0.27, -0.75, 0.27), 0.045, 0.045, k, k, z)
		_kist(st, 0.55, 0.63, Vector4(-0.95, 0.85, -0.95, 0.85), 0.045, 0.045, k, k, z)
		_kist(st, 1.98, 2.12, Vector4(0.1, 0.22, 0.1, 0.22), 0.1, 0.1, LAMP, LAMP, z * 0.55)
		_kist(st, 0.7, 0.82, Vector4(1.42, 1.52, 1.36, 1.42), 0.09, 0.09, LAMP, LAMP, z * 0.5)
		_kist(st, 0.8, 0.9, Vector4(-1.56, -1.5, -1.54, -1.48), 0.09, 0.09, ACHTERLICHT, ACHTERLICHT, z * 0.5)
	for x: float in [-0.71, 0.22]:
		_kist(st, 1.9, 1.98, Vector4(x - 0.045, x + 0.045, x - 0.045, x + 0.045), 0.68, 0.68, k, k)
	for x: float in [-1.12, 1.15]:
		_kist(st, 0.42, 0.5, Vector4(x - 0.05, x + 0.05, x - 0.05, x + 0.05), 0.8, 0.8, Color(0.35, 0.36, 0.4), ZWART)
		for zij: float in [-1.0, 1.0]:
			_wiel(st, Vector3(x, 0.46, zij * 0.86), zij, 0.46)


## Open wielen, vleugels voor en achter, en een donkere kap over de bestuurder.
func _bouw_raceauto(st: SurfaceTool, k: Color) -> void:
	var wit := Color(0.94, 0.94, 0.92)
	_kist(st, 0.1, 0.2, Vector4(-1.95, 1.6, -1.95, 1.6), 0.72, 0.66, ZWART, ZWART)                     # vloer
	_kist(st, 0.18, 0.52, Vector4(0.5, 2.15, 0.5, 1.95), 0.3, 0.2, k, k)                             # neus
	_kist(st, 0.18, 0.62, Vector4(-1.9, 0.6, -1.7, 0.5), 0.42, 0.32, k, k)                           # romp
	for z: float in [-0.52, 0.52]:                                                                     # zijkanten
		_kist(st, 0.18, 0.5, Vector4(-1.35, 0.35, -1.2, 0.1), 0.2, 0.16, wit, k, z)
	_kist(st, 0.6, 0.86, Vector4(-0.55, 0.42, -0.4, 0.05), 0.24, 0.17, Color(0.08, 0.1, 0.14), Color(0.08, 0.1, 0.14))    # kap
	_kist(st, 0.6, 1.08, Vector4(-1.35, -0.5, -0.95, -0.55), 0.17, 0.12, k, wit)                      # luchthapper
	_kist(st, 0.12, 0.2, Vector4(1.85, 2.3, 1.85, 2.3), 0.96, 0.96, wit, wit)                          # voorvleugel
	_kist(st, 0.9, 0.98, Vector4(-2.3, -1.75, -2.3, -1.8), 0.82, 0.82, wit, k)                         # achtervleugel
	for z: float in [-1.0, 1.0]:
		_kist(st, 0.12, 0.38, Vector4(1.85, 2.3, 1.9, 2.3), 0.03, 0.03, k, k, z * 0.96)
		_kist(st, 0.55, 1.05, Vector4(-2.3, -1.75, -2.3, -1.8), 0.03, 0.03, k, k, z * 0.82)
		_kist(st, 0.3, 0.92, Vector4(-1.95, -1.85, -2.05, -1.95), 0.03, 0.03, ZWART, ZWART, z * 0.3)
	_kist(st, 0.36, 0.46, Vector4(-2.05, -1.95, -2.05, -1.95), 0.1, 0.1, ACHTERLICHT, ACHTERLICHT)
	for x: float in [-1.4, 1.4]:
		_kist(st, 0.3, 0.36, Vector4(x - 0.04, x + 0.04, x - 0.04, x + 0.04), 0.75, 0.75, ZWART, ZWART)
		for zij: float in [-1.0, 1.0]:
			_wiel(st, Vector3(x, 0.37, zij * 0.84), zij, 0.37)
			_wiel(st, Vector3(x, 0.37, zij * 0.72), zij, 0.37)
			_geen_wiel(st)


const GOUD := Color(0.98, 0.78, 0.25)
const SLAK := Color(0.55, 0.8, 0.35)

## De locomotief van het pretparktreintje: een groene stoomketel met de kop van een slak, en een slakkenhuis op het dak.
func _bouw_hobbelslak(st: SurfaceTool, k: Color) -> void:
	var donker := k.darkened(0.45)
	_kist(st, 0.28, 0.62, Vector4(-2.1, 2.0, -2.1, 2.0), 0.8, 0.84, donker, donker)                        # onderstel
	_kist(st, 0.14, 0.5, Vector4(1.95, 2.3, 1.9, 2.0), 0.85, 0.6, ROOD, ROOD)                                # baanschuiver
	_romp(st, [[-0.5, 1.18, 0.62, 0.62], [1.75, 1.18, 0.62, 0.62]], k, k)                                  # ketel
	for x: float in [-0.1, 0.75, 1.55]:
		_romp(st, [[x - 0.06, 1.18, 0.65, 0.65], [x + 0.06, 1.18, 0.65, 0.65]], GOUD, GOUD)
	_romp(st, [[1.72, 1.15, 0.6, 0.58], [2.02, 1.12, 0.5, 0.48], [2.16, 1.1, 0.28, 0.26]], SLAK, SLAK)       # slakkenkop
	_kist(st, 0.9, 0.97, Vector4(2.0, 2.2, 2.0, 2.2), 0.2, 0.22, ZWART, ZWART)                               # lachende mond
	for z: float in [-0.25, 0.25]:
		_kist(st, 0.95, 1.05, Vector4(2.0, 2.18, 2.0, 2.18), 0.05, 0.05, ZWART, ZWART, z)
	for z: float in [-0.3, 0.3]:
		_kist(st, 1.55, 2.0, Vector4(1.82, 1.9, 1.9, 1.98), 0.05, 0.05, SLAK, SLAK, z)                     # ogen op steeltjes
		_kist(st, 1.96, 2.24, Vector4(1.8, 2.08, 1.8, 2.08), 0.14, 0.14, Color(0.97, 0.97, 0.97), Color(0.97, 0.97, 0.97), z)
		_kist(st, 2.03, 2.17, Vector4(2.07, 2.11, 2.07, 2.11), 0.07, 0.07, ZWART, ZWART, z)
		_kist(st, 0.66, 0.84, Vector4(1.98, 2.06, 1.98, 2.06), 0.11, 0.11, LAMP, LAMP, z * 1.9)
	_kist(st, 1.7, 2.3, Vector4(0.93, 1.17, 0.88, 1.22), 0.12, 0.17, ZWART, ZWART)                           # schoorsteen
	_kist(st, 2.3, 2.42, Vector4(0.84, 1.26, 0.84, 1.26), 0.21, 0.21, GOUD, ZWART)
	_kist(st, 1.7, 1.98, Vector4(0.15, 0.45, 0.2, 0.4), 0.15, 0.1, GOUD, GOUD)                              # stoomdom
	_kist(st, 0.5, 1.3, Vector4(-2.1, -0.5, -2.1, -0.5), 0.88, 0.9, k, k)                                  # cabine
	_kist(st, 1.3, 1.38, Vector4(-2.12, -0.48, -2.12, -0.48), 0.92, 0.92, GOUD, GOUD)
	for x: float in [-2.02, -0.58]:
		for z: float in [-0.82, 0.82]:
			_kist(st, 1.38, 2.2, Vector4(x - 0.06, x + 0.06, x - 0.06, x + 0.06), 0.06, 0.06, k, k, z)
	_kist(st, 2.2, 2.32, Vector4(-2.25, -0.3, -2.2, -0.4), 1.0, 0.95, ROOD, ROOD)
	_romp(st, [[-1.3, 2.75, 0.001, 0.001], [-1.299, 2.75, 0.3, 0.3], [-1.05, 2.75, 0.3, 0.3], [-1.049, 2.75, 0.001, 0.001]], GOUD, GOUD)
	for r: Array in [[0.56, 0.24, GOUD], [0.38, 0.3, Color(0.75, 0.42, 0.15)], [0.2, 0.36, GOUD]]:        # het huisje: schijven in elkaar, plat op de zijkant
		_schijf(st, Vector3(-1.25, 2.84, 0.0), r[0], r[1], r[2])
	for x: float in [-1.45, 1.35]:
		for zij: float in [-1.0, 1.0]:
			_wiel(st, Vector3(x, 0.36, zij * 0.84), zij, 0.36)


## Een ronde schijf met de as langs z (half zo dik als `half` naar elke kant).
func _schijf(st: SurfaceTool, m: Vector3, straal: float, half: float, kleur: Color) -> void:
	var voor: Array[Vector3] = []
	var achter: Array[Vector3] = []
	for i in 10:
		var r := Vector3(cos(i * TAU / 10.0), sin(i * TAU / 10.0), 0.0) * straal
		voor.append(m + r + Vector3(0, 0, half))
		achter.append(m + r - Vector3(0, 0, half))
	for i in 10:
		var j := (i + 1) % 10
		_vlak(st, [voor[i], voor[j], achter[j], achter[i]], m, kleur)
	_vlak(st, voor, m, kleur)
	_vlak(st, achter, m, kleur)


## Een open wagon: de mensen staan erin tot hun middel (de rest van hun benen zie je niet).
func _bouw_wagon(st: SurfaceTool, k: Color) -> void:
	var wit := Color(0.96, 0.94, 0.88)
	_kist(st, 0.24, 0.5, Vector4(-1.9, 1.9, -1.95, 1.95), 0.78, 0.84, ZWART, ZWART)
	_kist(st, 0.3, 0.42, Vector4(1.9, 2.5, 1.9, 2.5), 0.06, 0.06, Color(0.4, 0.41, 0.46), ZWART)            # dissel
	_kist(st, 0.5, 1.1, Vector4(-1.95, 1.95, -2.0, 2.0), 0.88, 0.94, k, HOUTBRUIN)
	_kist(st, 1.1, 1.18, Vector4(-2.0, 2.0, -2.0, 2.0), 0.96, 0.96, GOUD, HOUTBRUIN)
	for x: float in [-1.72, -0.58, 0.58]:                                                                       # rugleuningen
		_kist(st, 1.18, 1.58, Vector4(x - 0.04, x + 0.04, x - 0.08, x), 0.82, 0.82, k.darkened(0.15), k)
	for x: float in [-1.9, 1.9]:
		for z: float in [-0.86, 0.86]:
			_kist(st, 1.18, 2.42, Vector4(x - 0.04, x + 0.04, x - 0.04, x + 0.04), 0.04, 0.04, GOUD, GOUD, z)
	for i in 8:                                                                                                  # gestreept zonnedak
		var x := -2.1 + i * 0.525
		_kist(st, 2.42, 2.54, Vector4(x, x + 0.525, x, x + 0.525), 1.02, 0.9, k if i % 2 == 0 else wit, k if i % 2 == 0 else wit)
	for x: float in [-1.2, 1.2]:
		for zij: float in [-1.0, 1.0]:
			_wiel(st, Vector3(x, 0.3, zij * 0.84), zij, 0.3)


const ROOD := Color(0.82, 0.14, 0.12)
const HOUTBRUIN := Color(0.5, 0.34, 0.2)
const LAMP := Color(1, 0.95, 0.7)
const ACHTERLICHT := Color(0.75, 0.04, 0.04)

## Een vierkante buis van a naar b (x = vooruit, y = omhoog), in het midden van de fiets.
func _buis(st: SurfaceTool, a: Vector2, b: Vector2, dik: float, kleur: Color) -> void:
	var n := (b - a).normalized().orthogonal() * dik
	var hoeken: Array[Vector2] = [a - n, b - n, b + n, a + n]
	var m := Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.0)
	for z: float in [-dik, dik]:
		_vlak(st, [_in3(hoeken[0], z), _in3(hoeken[1], z), _in3(hoeken[2], z), _in3(hoeken[3], z)], m, kleur)
	for i in [0, 2]:
		_vlak(st, [_in3(hoeken[i], -dik), _in3(hoeken[i + 1], -dik), _in3(hoeken[i + 1], dik), _in3(hoeken[i], dik)], m, kleur)


static func _in3(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


## Een smalle band; binnen > 0 laat het midden open (spaken zie je toch niet).
func _dun_wiel(st: SurfaceTool, m: Vector2, straal: float, binnen: float, half: float) -> void:
	_is_wiel(st, Vector3(m.x, m.y, 0.0), false)
	if binnen > 0.0:                                       # spaken
		for i in 5:
			var d := Vector2.from_angle(i * PI / 5.0) * binnen
			var o := d.orthogonal().normalized() * 0.006
			for z: float in [-1.0, 1.0]:
				_vlak(st, [_in3(m - d - o, 0.0), _in3(m + d - o, 0.0), _in3(m + d + o, 0.0), _in3(m - d + o, 0.0)], _in3(m, -z), Color(0.75, 0.76, 0.8))
	for i in 12:
		var a := Vector2.from_angle(i * TAU / 12.0)
		var b := Vector2.from_angle((i + 1) * TAU / 12.0)
		var c := (a + b) * 0.5
		var kern := _in3(m + c * (straal + binnen) * 0.5, 0.0)
		for z: float in [-half, half]:
			var kant: Array[Vector3] = [_in3(m + a * straal, z), _in3(m + b * straal, z), _in3(m + b * binnen, z)]
			if binnen > 0.0:
				kant.append(_in3(m + a * binnen, z))
			_vlak(st, kant, kern, ZWART)
			if binnen == 0.0:
				_vlak(st, [_in3(m + a * straal * 0.55, z * 1.05), _in3(m + b * straal * 0.55, z * 1.05), _in3(m, z * 1.05)], kern, Color(0.7, 0.7, 0.72))
		_vlak(st, [_in3(m + a * straal, -half), _in3(m + b * straal, -half), _in3(m + b * straal, half), _in3(m + a * straal, half)], kern, ZWART)
		if binnen > 0.0:
			_vlak(st, [_in3(m + a * binnen, -half), _in3(m + b * binnen, -half), _in3(m + b * binnen, half), _in3(m + a * binnen, half)], kern, ZWART)
	_geen_wiel(st)


func _bouw_heli(st: SurfaceTool, k: Color) -> void:
	_romp(st, [[-1.7, 1.65, 0.3, 0.4], [-0.9, 1.5, 0.85, 0.92], [0.7, 1.45, 0.95, 0.98]], k, WIT)
	_romp(st, [[0.7, 1.45, 0.95, 0.98], [1.9, 1.3, 0.74, 0.78], [2.75, 1.08, 0.28, 0.32]], GLAS, k)    # glazen neus
	_romp(st, [[-4.75, 2.0, 0.08, 0.09], [-1.4, 1.8, 0.24, 0.28]], k, k)                               # staartboom
	_kist(st, 1.9, 3.0, Vector4(-4.8, -4.1, -5.0, -4.6), 0.05, 0.04, WIT, WIT)
	_kist(st, 1.98, 2.04, Vector4(-4.2, -3.7, -4.2, -3.75), 0.8, 0.8, WIT, WIT)
	_kist(st, 1.35, 2.65, Vector4(-4.62, -4.52, -4.62, -4.52), 0.02, 0.02, ZWART, ZWART, 0.16)         # staartrotor
	_kist(st, 2.3, 2.6, Vector4(-0.9, 0.7, -0.6, 0.45), 0.42, 0.3, WIT, WIT)
	_kist(st, 2.55, 2.88, Vector4(0.02, 0.18, 0.02, 0.18), 0.08, 0.08, ZWART, ZWART)
	for zij: float in [-1.0, 1.0]:
		_kist(st, 0.04, 0.14, Vector4(-1.5, 2.1, -1.5, 2.25), 0.05, 0.05, ZWART, ZWART, zij * 1.0)     # ski's
		for x: float in [-0.7, 1.1]:
			_kist(st, 0.1, 0.8, Vector4(x - 0.05, x + 0.05, x - 0.05, x + 0.05), 0.04, 0.04, ZWART, ZWART, zij * 0.9)


## Een ronde romp van achthoekige ringen: [x, midden y, halve breedte, halve hoogte], van achter naar voor.
static func _romp(st: SurfaceTool, ringen: Array, boven: Color, onder: Color) -> void:
	var punten := []
	for r in ringen:
		var ring: Array[Vector3] = []
		for i in 8:
			var h := (i + 0.5) * TAU / 8.0
			ring.append(Vector3(r[0], r[1] + sin(h) * r[3], cos(h) * r[2]))
		punten.append(ring)
	for j in ringen.size() - 1:
		var m := Vector3((ringen[j][0] + ringen[j + 1][0]) * 0.5, (ringen[j][1] + ringen[j + 1][1]) * 0.5, 0.0)
		for i in 8:
			var i2 := (i + 1) % 8
			_vlak(st, [punten[j][i], punten[j][i2], punten[j + 1][i2], punten[j + 1][i]], m, boven if i < 4 or i == 7 else onder)
	var binnen := Vector3((ringen[0][0] + ringen[-1][0]) * 0.5, ringen[0][1], 0.0)
	_vlak(st, punten[0], binnen, onder)
	_vlak(st, punten[-1], binnen, onder)


## Een kist die naar boven smaller kan worden. x = (achter onder, voor onder, achter boven, voor boven).
static func _kist(st: SurfaceTool, y0: float, y1: float, x: Vector4, z_onder: float, z_boven: float,
		zijkant: Color, dak: Color, z := 0.0) -> void:
	var p: Array[Vector3] = [
		Vector3(x.x, y0, z - z_onder), Vector3(x.y, y0, z - z_onder), Vector3(x.y, y0, z + z_onder), Vector3(x.x, y0, z + z_onder),
		Vector3(x.z, y1, z - z_boven), Vector3(x.w, y1, z - z_boven), Vector3(x.w, y1, z + z_boven), Vector3(x.z, y1, z + z_boven)]
	var m := Vector3.ZERO
	for q in p:
		m += q / 8.0
	for i in 4:
		var j := (i + 1) % 4
		_vlak(st, [p[i], p[j], p[j + 4], p[i + 4]], m, zijkant)
	_vlak(st, [p[4], p[5], p[6], p[7]], m, dak)


## Alles hierna hoort bij een wiel met as `m` (zie lak.gdshader), tot _geen_wiel().
static func _is_wiel(st: SurfaceTool, m: Vector3, stuurt: bool) -> void:
	st.set_uv(Vector2(m.x, m.y))
	st.set_uv2(Vector2(m.z, 2.0 if stuurt else 1.0))


static func _geen_wiel(st: SurfaceTool) -> void:
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)


func _wiel(st: SurfaceTool, m: Vector3, zij: float, straal := 0.35) -> void:
	_is_wiel(st, m, m.x > 0.5)
	var rand: Array[Vector3] = []
	for i in 12:
		rand.append(Vector3(cos(i * TAU / 12.0), sin(i * TAU / 12.0), 0.0) * straal)
	var buiten := m + Vector3(0, 0, zij * 0.14)
	var binnen := m - Vector3(0, 0, zij * 0.14)
	var band: Array[Vector3] = []
	var velg: Array[Vector3] = []
	for i in 12:
		var j := (i + 1) % 12
		_vlak(st, [binnen + rand[i], binnen + rand[j], buiten + rand[j], buiten + rand[i]], m, ZWART)
		band.append(buiten + rand[i])
		velg.append(buiten + rand[i] * 0.6 + Vector3(0, 0, zij * 0.01))
	_vlak(st, band, m, ZWART)
	_vlak(st, velg, m, Color(0.7, 0.71, 0.76))
	_kist(st, m.y - straal * 0.16, m.y + straal * 0.16, Vector4(m.x - straal * 0.16, m.x + straal * 0.16, m.x - straal * 0.16, m.x + straal * 0.16), 0.02, 0.02, Color(0.4, 0.41, 0.46), ZWART, m.z + zij * 0.16)
	_geen_wiel(st)


## Een plat vlak met de voorkant van `midden` af, dus de volgorde van de punten maakt niet uit.
static func _vlak(st: SurfaceTool, p: Array[Vector3], midden: Vector3, kleur: Color) -> void:
	var n := (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	if n.dot(p[0] - midden) < 0.0:
		p = p.duplicate()
		p.reverse()
		n = -n
	st.set_normal(n)
	st.set_color(kleur)
	for i in range(1, p.size() - 1):
		for q in [p[0], p[i], p[i + 1]]:
			st.add_vertex(q)
