class_name Boerderijen3D
extends Node3D
## De erven in 3D: per boerderij één mesh met het houten hek, de akker en het gewas, plus een naambord.
## De strohoeden en hooivorken van de boeren zitten in twee MultiMeshes. De schuren tekent Gebouwen3D.

const HOUT := Color(0.5, 0.37, 0.24)

var spel: Spel
var _hoed := MultiMeshInstance3D.new()
var _vork := MultiMeshInstance3D.new()


func start(s: Spel) -> void:
	spel = s
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	for e in spel.gebouwen.erven.lijst:
		add_child(_erf(e, mat))
		var bord := Label3D.new()
		bord.text = "Boerderij\n" + e.naam
		bord.font_size = 64
		bord.outline_size = 16
		bord.pixel_size = 0.009
		bord.modulate = Color(1.0, 0.93, 0.7)
		bord.outline_modulate = Color(0.25, 0.14, 0.08)
		bord.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		var p := e.schuur.pos
		bord.position = Vector3(p.x, spel.terrein.bereken(p.x, p.y) + 9.0, p.y)
		bord.visibility_range_end = 110.0
		add_child(bord)
	for paar: Array in [[_hoed, _maak_hoed()], [_vork, _maak_vork()]]:
		var mi: MultiMeshInstance3D = paar[0]
		mi.multimesh = MultiMesh.new()
		mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mi.multimesh.mesh = paar[1]
		mi.multimesh.instance_count = 16
		mi.multimesh.visible_instance_count = 0
		mi.material_override = mat
		mi.custom_aabb = AABB(Vector3(0, -50, 0), Vector3(Terrein.GROOTTE, 300, Terrein.GROOTTE))
		add_child(mi)


func _process(_dt: float) -> void:
	if spel == null:
		return
	var n := 0
	for v in spel.boeren.actief:
		if n >= 16 or v.staat == Voetganger.Staat.LIGT:
			continue
		var b := Basis(Vector3.UP, -v.hoek).scaled(Vector3.ONE * v.maat)
		var o := Vector3(v.pos.x, v.hoogte, v.pos.y)
		_hoed.multimesh.set_instance_transform(n, Transform3D(b, o + b * Vector3(0.0, 1.8, 0.0)))
		var vork := Transform3D(b, o + b * Vector3(0.12, 0.0, 0.42))         # rechtop naast hem
		if v.staat == Voetganger.Staat.BOER:                                 # vooruit, en bij een prik nog verder
			vork = Transform3D(b * Basis(Vector3.BACK, -PI * 0.5 + 0.12), o + b * Vector3(-0.35 + v.steek * 2.6, 1.05, 0.34))
		_vork.multimesh.set_instance_transform(n, vork)
		n += 1
	_hoed.multimesh.visible_instance_count = n
	_vork.multimesh.visible_instance_count = n


func _erf(e: Erven.Erf, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := Vector3(e.midden.x, 0.0, e.midden.y)
	for s: Array in e.hek:
		var a := _op_grond(s[0]) - o
		var b := _op_grond(s[1]) - o
		_balk(st, a - Vector3(0, 0.3, 0), a + Vector3(0, Erven.HEK, 0), 0.14, HOUT.darkened(0.15))
		_balk(st, b - Vector3(0, 0.3, 0), b + Vector3(0, Erven.HEK, 0), 0.14, HOUT.darkened(0.15))
		for h: float in [0.5, 0.95]:
			_balk(st, a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.09, HOUT.lightened(0.12))
	_akker(st, e, o)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = o
	mi.visibility_range_end = 170.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _akker(st: SurfaceTool, e: Erven.Erf, o: Vector3) -> void:
	var h := e.akker.maat * 0.5
	var aarde := Color(0.36, 0.25, 0.16)
	var nx := int(e.akker.maat.x / 2.0)
	var ny := int(e.akker.maat.y / 1.5)
	for j in ny:                                        # ruggen: om en om licht en donker
		for i in nx:
			var p: Array[Vector3] = []
			for q: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				p.append(_op_grond(e.akker.plek(Vector2(-h.x + q.x * 2.0, -h.y + q.y * 1.5))) - o + Vector3(0, 0.09, 0))
			_vlak(st, p, aarde if j % 2 == 0 else aarde.lightened(0.1))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(e.naam)
	for j in ny:
		for i in int(e.akker.maat.x / 1.1):
			if rng.randf() < 0.06:
				continue
			var q := Vector2(-h.x + 0.6 + i * 1.1 + rng.randf_range(-0.12, 0.12), -h.y + (j + 0.5) * 1.5)
			_plant(st, _op_grond(e.akker.plek(q)) - o, e.gewas, rng)


func _plant(st: SurfaceTool, p: Vector3, gewas: int, rng: RandomNumberGenerator) -> void:
	var m := rng.randf_range(0.85, 1.15)
	match gewas:
		Erven.Gewas.KOOL:
			var groen := Color(0.45, 0.68, 0.38).lerp(Color(0.55, 0.35, 0.6), 0.6 if rng.randf() < 0.3 else 0.0)
			_kegel(st, p, 0.34 * m, 0.34 * m, groen, 5)
		Erven.Gewas.MAIS:
			_kegel(st, p, 0.2 * m, 1.7 * m, Color(0.36, 0.56, 0.2).lightened(rng.randf() * 0.1), 3)
			_kegel(st, p + Vector3(0.12, 0.8 * m, 0), 0.09, 0.45, Color(0.95, 0.8, 0.25), 3)
		_:
			_kegel(st, p, 0.12 * m, 1.35 * m, Color(0.3, 0.52, 0.2), 3)
			var kop := p + Vector3(0, 1.4 * m, 0)
			_balk(st, kop - Vector3(0.03, 0, 0), kop + Vector3(0.03, 0, 0), 0.46, Color(0.98, 0.78, 0.12))
			_balk(st, kop - Vector3(0.06, 0, 0), kop + Vector3(0.06, 0, 0), 0.2, Color(0.32, 0.2, 0.1))


func _op_grond(p: Vector2) -> Vector3:
	return Vector3(p.x, spel.terrein.bereken(p.x, p.y), p.y)


# ---------------------------------------------------------------- vormen

static func _vlak(st: SurfaceTool, p: Array[Vector3], kleur: Color) -> void:
	st.set_color(kleur)
	st.set_smooth_group(-1)
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(p[i])


## Een vierkante balk van a naar b.
static func _balk(st: SurfaceTool, a: Vector3, b: Vector3, dik: float, kleur: Color) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * dik * 0.5
	var y := d.cross(x).normalized() * dik * 0.5
	var ring: Array[Vector3] = [-x - y, x - y, x + y, -x + y]
	for i in 4:
		var r := ring[i]
		var q := ring[(i + 1) % 4]
		_vlak(st, [a + r, a + q, b + q, b + r], kleur)
	_vlak(st, [a + ring[3], a + ring[2], a + ring[1], a + ring[0]], kleur)
	_vlak(st, [b + ring[0], b + ring[1], b + ring[2], b + ring[3]], kleur)


static func _kegel(st: SurfaceTool, p: Vector3, straal: float, hoog: float, kleur: Color, n: int) -> void:
	st.set_smooth_group(-1)
	st.set_color(kleur)
	for i in n:
		var a := Vector2.from_angle(i * TAU / n) * straal
		var b := Vector2.from_angle((i + 1) * TAU / n) * straal
		for q: Vector3 in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(0, hoog, 0)]:
			st.add_vertex(p + q)


func _maak_hoed() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stro := Color(0.9, 0.76, 0.38)
	_kegel(st, Vector3(0, -0.02, 0), 0.36, 0.12, stro, 10)
	_balk(st, Vector3(0, 0.0, 0), Vector3(0, 0.17, 0), 0.27, stro.darkened(0.08))
	_balk(st, Vector3(0, 0.03, 0), Vector3(0, 0.08, 0), 0.29, Color(0.7, 0.18, 0.15))
	st.generate_normals()
	return st.commit()


## Rechtop: de steel van de grond tot boven zijn hoofd, met drie tanden.
func _maak_vork() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ijzer := Color(0.4, 0.42, 0.46)
	_balk(st, Vector3(0, 0.02, 0), Vector3(0, 1.45, 0), 0.05, Color(0.6, 0.42, 0.24))
	_balk(st, Vector3(0, 1.45, -0.14), Vector3(0, 1.45, 0.14), 0.04, ijzer)
	for z: float in [-0.13, 0.0, 0.13]:
		_balk(st, Vector3(0, 1.45, z), Vector3(0, 1.88, z), 0.03, ijzer)
	st.generate_normals()
	return st.commit()
