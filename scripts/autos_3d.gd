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


func _process(_dt: float) -> void:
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
		# De auto van de speler zet Wereld3D zelf neer (veren, kantelen in de lucht).
		if a != spel.auto and (n.position.x != a.pos.x or n.position.z != a.pos.y or n.position.y != a.hoogte):
			_zet_neer(a, n)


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


## Een kist die naar boven smaller kan worden. x = (achter onder, voor onder, achter boven, voor boven).
func _kist(st: SurfaceTool, y0: float, y1: float, x: Vector4, z_onder: float, z_boven: float,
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


func _wiel(st: SurfaceTool, m: Vector3, zij: float) -> void:
	var rand: Array[Vector3] = []
	for i in 8:
		rand.append(Vector3(cos(i * TAU / 8.0), sin(i * TAU / 8.0), 0.0) * 0.35)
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
func _vlak(st: SurfaceTool, p: Array[Vector3], midden: Vector3, kleur: Color) -> void:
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
