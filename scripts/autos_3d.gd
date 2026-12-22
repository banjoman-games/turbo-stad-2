class_name Autos3D
extends Node3D
## Alle auto's in de buurt in 3D. Elke auto is één mesh (één tekenopdracht), gemaakt in code.
## Bestaat er een model in res://assets/autos/ (bv. taxi.glb, neus naar +x), dan gebruiken we dat.

const GLAS := Color(0.35, 0.5, 0.65)
const ZWART := Color(0.08, 0.08, 0.09)

var spel: Spel
var _nodes := {}            ## Auto -> Node3D
var _meshes := {}           ## [soort, kleur] -> Mesh
var _materiaal := StandardMaterial3D.new()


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


func _andere_kleur(a: Auto) -> void:
	if _nodes.get(a) is MeshInstance3D:
		var nieuw := _maak(a) as MeshInstance3D
		(_nodes[a] as MeshInstance3D).mesh = nieuw.mesh
		nieuw.free()


func _process(dt: float) -> void:
	if spel == null:
		return
	for a in _nodes.keys():
		if a != spel.auto and not spel.zichtbaar.has(a):
			_nodes[a].queue_free()
			_nodes.erase(a)
	for a: Auto in spel.zichtbaar:
		var n := node(a)
		if a.soort == Auto.Soort.POLITIE:
			_zwaai(n, a.zwaailicht)
		elif a.vliegt:
			_rotor(n, a, dt)
		elif a.vaart:
			_zog(n, a)
		# De auto van de speler zet Wereld3D zelf neer (veren, kantelen in de lucht).
		if a != spel.auto and (n.position.x != a.pos.x or n.position.z != a.pos.y or n.position.y != a.hoogte):
			_zet_neer(a, n)


## Propeller of rotor: draait als jij erin zit.
func _rotor(n: Node3D, a: Auto, dt: float) -> void:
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


## Twee blauwe lampen op het dak die om de beurt oplichten.
func _zwaai(n: Node3D, aan: bool) -> void:
	if n.get_node_or_null("Zwaai") == null:
		var houder := Node3D.new()
		houder.name = "Zwaai"
		n.add_child(houder)
		for z: float in [-0.38, 0.38]:
			var box := BoxMesh.new()
			box.size = Vector3(0.3, 0.16, 0.42)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			box.material = mat
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.position = Vector3(-0.45, 1.64, z)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			houder.add_child(mi)
	var links := Time.get_ticks_msec() % 360 < 180
	for i in 2:
		var mat: StandardMaterial3D = (n.get_node("Zwaai").get_child(i) as MeshInstance3D).mesh.surface_get_material(0)
		mat.albedo_color = Color(0.3, 0.55, 1.0) if aan and links == (i == 0) else Color(0.03, 0.06, 0.3)


func _zet_neer(a: Auto, n: Node3D) -> void:
	var omhoog := spel.terrein.normaal(a.pos) if a.hoogte < spel.terrein.hoogte(a.pos) + 0.5 else Vector3.UP
	var voor := Vector3(cos(a.hoek), 0.0, sin(a.hoek))
	var x := (voor - omhoog * voor.dot(omhoog)).normalized()
	n.basis = Basis(x, omhoog, x.cross(omhoog))
	n.position = Vector3(a.pos.x, a.hoogte, a.pos.y)


func _maak(a: Auto) -> Node3D:
	var pad := "res://assets/autos/%s.glb" % a.naam()
	if ResourceLoader.exists(pad):
		return (load(pad) as PackedScene).instantiate()
	var sleutel := [a.soort, a.kleur]
	if not _meshes.has(sleutel):
		_meshes[sleutel] = _bouw(a)
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[sleutel]
	return mi


# ---------------------------------------------------------------- modellen

func _bouw(a: Auto) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := a.lengte * 0.5
	var b := a.breedte * 0.5
	var k := a.kleur
	var licht_y := 0.72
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
	if a.vaart:
		_bouw_boot(st, k)
		var boot := st.commit()
		boot.surface_set_material(0, _materiaal)
		return boot
	if a.vliegt:
		if a.soort == Auto.Soort.HELI:
			_bouw_heli(st, k)
		else:
			_bouw_vliegtuig(st, k)
		var m := st.commit()
		m.surface_set_material(0, _materiaal)
		return m
	match a.soort:
		Auto.Soort.SPORT:
			_kist(st, 0.25, 0.8, Vector4(-l, l, -l, l * 0.92), b, b * 0.95, k, k)
			_kist(st, 0.8, 1.18, Vector4(-l * 0.65, l * 0.35, -l * 0.4, l * 0.02), b * 0.85, b * 0.68, GLAS, k)
			_kist(st, 1.02, 1.08, Vector4(-l, -l * 0.84, -l, -l * 0.84), b * 0.9, b * 0.9, ZWART, ZWART)   # spoiler
			for z: float in [-0.6, 0.6]:
				_kist(st, 0.78, 1.03, Vector4(-l * 0.95, -l * 0.9, -l * 0.95, -l * 0.9), 0.04, 0.04, ZWART, ZWART, z)
			licht_y = 0.58
		Auto.Soort.BESTEL:
			_kist(st, 0.3, 1.1, Vector4(-l, l, -l, l), b, b, k, k)
			_kist(st, 1.1, 2.25, Vector4(-l, l * 0.35, -l, l * 0.35), b, b * 0.95, k, k.lightened(0.1))      # laadruimte
			_kist(st, 1.1, 1.95, Vector4(l * 0.35, l * 0.82, l * 0.35, l * 0.5), b * 0.96, b * 0.88, GLAS, k)
		Auto.Soort.BUS:
			_kist(st, 0.35, 1.25, Vector4(-l, l, -l, l), b, b, k, k)
			_kist(st, 1.25, 2.3, Vector4(-l, l, -l, l * 0.985), b * 0.985, b * 0.97, GLAS, k)
			for i in 6:                                                           # stijlen tussen de ramen
				var x := -l + 0.1 + i * (l * 2.0 - 0.5) / 5.0
				_kist(st, 1.25, 2.3, Vector4(x - 0.09, x + 0.09, x - 0.09, x + 0.09), b, b * 0.98, k, k)
			_kist(st, 2.3, 2.75, Vector4(-l, l, -l, l), b, b * 0.96, k, Color(0.92, 0.92, 0.92))
			_kist(st, 2.36, 2.68, Vector4(l, l + 0.03, l, l + 0.03), b * 0.6, b * 0.6, Color(1.0, 0.65, 0.1), ZWART)   # lijnbord
		_:
			_kist(st, 0.28, 0.95, Vector4(-l, l, -l, l * 0.96), b, b * 0.96, k, k)
			_kist(st, 0.95, 1.5, Vector4(-l * 0.75, l * 0.4, -l * 0.55, l * 0.12), b * 0.9, b * 0.74, GLAS, k)
			if a.soort == Auto.Soort.POLITIE:
				_kist(st, 1.5, 1.56, Vector4(-0.65, -0.25, -0.65, -0.25), 0.62, 0.62, ZWART, ZWART)
				for zij: float in [-1.0, 1.0]:                                        # blauwe en rode streep
					_kist(st, 0.62, 0.8, Vector4(-l * 0.95, l * 0.92, -l * 0.95, l * 0.92), 0.015, 0.015, Color(0.1, 0.25, 0.75), ZWART, zij * b)
					_kist(st, 0.5, 0.58, Vector4(-l * 0.95, l * 0.92, -l * 0.95, l * 0.92), 0.015, 0.015, Color(0.85, 0.15, 0.1), ZWART, zij * b)
			if a.soort == Auto.Soort.TAXI:
				_kist(st, 1.5, 1.72, Vector4(-0.65, -0.2, -0.6, -0.25), 0.42, 0.38, Color.WHITE, Color.WHITE)
				for zij: float in [-1.0, 1.0]:                                        # zwarte band
					_kist(st, 0.58, 0.72, Vector4(-l * 0.9, l * 0.9, -l * 0.9, l * 0.9), 0.012, 0.012, ZWART, ZWART, zij * b)
	for z: float in [-b * 0.68, b * 0.68]:
		_kist(st, licht_y - 0.08, licht_y + 0.08, Vector4(l - 0.1, l + 0.02, l - 0.1, l + 0.02), 0.18, 0.18, Color(1, 0.95, 0.7), Color(1, 0.95, 0.7), z)
		_kist(st, licht_y - 0.08, licht_y + 0.08, Vector4(-l - 0.02, -l + 0.1, -l - 0.02, -l + 0.1), 0.18, 0.18, Color(0.75, 0.04, 0.04), Color(0.75, 0.04, 0.04), z)
	for x: float in [-l * 0.62, l * 0.62]:
		for zij: float in [-1.0, 1.0]:
			_wiel(st, Vector3(x, 0.35, zij * (b - 0.12)), zij)
	var mesh := st.commit()
	mesh.surface_set_material(0, _materiaal)
	return mesh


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


func _wiel(st: SurfaceTool, m: Vector3, zij: float, straal := 0.35) -> void:
	var rand: Array[Vector3] = []
	for i in 8:
		rand.append(Vector3(cos(i * TAU / 8.0), sin(i * TAU / 8.0), 0.0) * straal)
	var buiten := m + Vector3(0, 0, zij * 0.14)
	var binnen := m - Vector3(0, 0, zij * 0.14)
	var velg: Array[Vector3] = []
	for i in 8:
		var j := (i + 1) % 8
		_vlak(st, [binnen + rand[i], binnen + rand[j], buiten + rand[j], buiten + rand[i]], m, ZWART)
		velg.append(buiten + rand[i])
	_vlak(st, velg, m, ZWART)
	var klein: Array[Vector3] = []
	for i in [0, 2, 4, 6]:
		klein.append(buiten + rand[i] * 0.55 + Vector3(0, 0, zij * 0.01))
	_vlak(st, klein, m, Color(0.7, 0.7, 0.72))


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
