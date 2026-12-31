class_name Zwembad3D
extends Node3D
## Zwembad Lekker Nat in 3D. Alles wat stilstaat is één mesh, plus de glijbanen (één mesh, van twee kanten te zien) en het
## water (één mesh met een eigen shader). De badeendjes zijn één MultiMesh. Leest alleen uit Spel.

const ZIE := 420.0
const STAAL := Color(0.82, 0.85, 0.9)
const HOUT := Color(0.72, 0.5, 0.3)

const WATER_SHADER := "shader_type spatial;
render_mode cull_back, depth_draw_never, specular_disabled, shadows_disabled;
void vertex() { UV = VERTEX.xz; }
void fragment() {
	vec2 p = UV * 1.7;
	float t = TIME * 0.9;
	float g = sin(p.x + sin(p.y * 1.3 + t) * 1.1) + sin(p.y * 1.2 - t * 0.7 + sin(p.x * 0.9 - t) * 1.2);
	float glans = smoothstep(1.25, 1.9, abs(g));
	ALBEDO = mix(vec3(0.1, 0.62, 0.85), vec3(0.85, 0.98, 1.0), glans * 0.55);
	ALPHA = 0.5 + glans * 0.25;
}
"

var spel: Spel
var _eendjes: MultiMesh
var _band: MeshInstance3D              ## de zwemband waar je op glijdt
var _spat: CPUParticles3D
var _spetters := 0


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Zwembad.MIDDEN.x, Zwembad.VLOER, Zwembad.MIDDEN.y)
	rotation.y = -Zwembad.HOEK
	var tegels := Vliegveld3D.maak_baan(Zwembad.vlakken())
	tegels.position.y = -Vliegveld.HOOGTE - 0.05       # de bovenkant ligt precies op de vloer
	tegels.visibility_range_end = ZIE
	add_child(tegels)
	_pad(tegels.mesh.surface_get_material(0))
	var d := []
	_baden(d)
	_hek(d)
	_gebouwtjes(d)
	_toren(d)
	_planken(d)
	_spullen(d)
	add_child(_mesh(Kermis3D.blokken(d), Kermis3D.verf()))
	_glijbanen()
	_water()
	_label("ZWEMBAD LEKKER NAT", Vector3(8, 4.6, Zwembad.TERREIN.position.y - 0.25), 0.95, Zwembad.GEEL).rotation.y = PI
	_label("DOEI! (Je sok ligt nog binnen)", Vector3(8, 4.6, Zwembad.TERREIN.position.y + 0.45), 0.55, Zwembad.GEEL)
	_label("KLEEDHOKJES", Vector3(-14, 3.45, Zwembad.KLEEDHOK.end.y + 0.16), 0.9, Zwembad.WIT)
	_label("PATAT (droog)", Vector3(20, 3.35, Zwembad.KRAAM.end.y + 0.66), 0.75, Zwembad.WIT)
	_label("STRAFBANKJE", _v3(Zwembad.BANK + Vector2(-0.55, 0), 1.35), 0.4, Zwembad.GEEL).rotation.y = PI * 0.5
	for b in 2:
		var p := Zwembad.IN[b]
		var n := _label(Zwembad.NAMEN[b].to_upper(), Vector3(Zwembad.TOREN.position.x + 0.2, p.y + 2.75, p.z) if b == 0 else Vector3(p.x, p.y + 2.75, Zwembad.TOREN.end.y - 0.2), 0.42, Zwembad.GEEL)
		n.double_sided = true
		n.rotation.y = PI * 0.5 if b == 0 else PI
	_eendjes = MultiMesh.new()
	_eendjes.transform_format = MultiMesh.TRANSFORM_3D
	_eendjes.mesh = Kermis3D.blokken([[Vector3(0, 0.12, 0), Vector3(0.36, 0.22, 0.26), Color(1.0, 0.83, 0.15)], [Vector3(0.13, 0.32, 0), Vector3(0.2, 0.2, 0.19), Color(1.0, 0.83, 0.15)],
		[Vector3(0.27, 0.3, 0), Vector3(0.1, 0.06, 0.14), Color(0.95, 0.4, 0.1)], [Vector3(-0.2, 0.22, 0), Vector3(0.1, 0.1, 0.12), Color(1.0, 0.83, 0.15)]])
	_eendjes.instance_count = Zwembad.EENDEN
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _eendjes
	mi.material_override = Kermis3D.verf()
	mi.custom_aabb = AABB(Vector3(-20, 0, -30), Vector3(56, 14, 62))
	mi.visibility_range_end = 120.0
	add_child(mi)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.26
	ring.outer_radius = 0.56
	ring.rings = 14
	ring.ring_segments = 7
	var geel := StandardMaterial3D.new()
	geel.albedo_color = Zwembad.GEEL
	_band = _mesh(ring, geel)
	add_child(_band)
	_maak_spat()


static func _v3(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, h, p.y)


func _process(_dt: float) -> void:
	if spel == null or spel.speler_pos().distance_to(Zwembad.MIDDEN) > 130.0:
		return
	var z := spel.zwempret
	var t := Time.get_ticks_msec() * 0.001
	for i in Zwembad.EENDEN:
		var e := Zwembad.eendje(i)
		var plek := Zwembad.in_goot(Zwembad.Baan.WILD, e.x, e.y)
		plek = plek * Transform3D(Basis(Vector3.RIGHT, sin(t * 2.0 + i) * 0.15), Vector3(0, 0.05 + sin(t * 3.0 + i) * 0.03, 0))
		_eendjes.set_instance_transform(i, plek if z.eenden[i] else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -6, 0)))
	_band.visible = z.rit == Zwempret.Rit.GLIJ and z.baan == Zwembad.Baan.WILD
	if _band.visible:
		_band.transform = Zwembad.in_goot(z.baan, z.s, z.kant) * Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0))
	if _spetters != z.spetters:
		_spetters = z.spetters
		_spat.global_position = Vector3(z.spetter.x, z.spetter.z + 0.05, z.spetter.y)
		_spat.initial_velocity_min = 1.5 + 3.0 * z.spetter_hard
		_spat.initial_velocity_max = 3.0 + 6.0 * z.spetter_hard
		_spat.restart()


# ---------------------------------------------------------------- bouwen

func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	return mi


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 96
	l.outline_size = 18
	l.pixel_size = groot / 96.0
	l.modulate = kleur
	l.outline_modulate = Color(0.03, 0.15, 0.35)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 200.0
	add_child(l)
	return l


func _maak_spat() -> void:
	_spat = CPUParticles3D.new()
	var druppel := BoxMesh.new()
	druppel.size = Vector3.ONE * 0.13
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.8, 0.95, 1.0)
	druppel.material = m
	_spat.mesh = druppel
	_spat.amount = 46
	_spat.lifetime = 1.1
	_spat.one_shot = true
	_spat.explosiveness = 0.95
	_spat.emitting = false
	_spat.local_coords = false
	_spat.direction = Vector3.UP
	_spat.spread = 38.0
	_spat.gravity = Vector3(0, -13, 0)
	_spat.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spat.emission_sphere_radius = 0.4
	add_child(_spat)


## Het pad van de weg naar de poort volgt de grond.
func _pad(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Zwembad.TEGEL)
	st.set_uv2(Vector2.ZERO)
	var r := Zwembad.PAD
	for i in roundi(r.size.x):
		for j in ceili(r.size.y):
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := r.position + Vector2(i, j) + k
				var w := Zwembad.plek(p)
				st.add_vertex(Vector3(p.x, minf(spel.terrein.bereken(w.x, w.y) - Zwembad.VLOER + 0.05, 0.0), p.y))
	var mi := _mesh(st.commit(), mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Een blok boven een rechthoek van bovenaf gezien.
func _op(d: Array, r: Rect2, onder: float, boven: float, kleur: Color) -> void:
	var m := r.get_center()
	d.append([Vector3(m.x, (onder + boven) * 0.5, m.y), Vector3(r.size.x, boven - onder, r.size.y), kleur])


## Een balk van a naar b.
func _balk(d: Array, a: Vector3, b: Vector3, dik: float, kleur: Color) -> void:
	var r := b - a
	d.append([(a + b) * 0.5, Vector3(dik, r.length(), dik), kleur, Vector3(atan2(r.z, r.y), 0.0, -atan2(r.x, Vector2(r.y, r.z).length()))])


func _baden(d: Array) -> void:
	var t := Zwembad.TERREIN
	for k: Rect2 in [Rect2(t.position, Vector2(t.size.x, 0.3)), Rect2(t.position.x, t.end.y - 0.3, t.size.x, 0.3), Rect2(t.position, Vector2(0.3, t.size.y)), Rect2(t.end.x - 0.3, t.position.y, 0.3, t.size.y)]:
		_op(d, k, -3.0, -0.02, Color(0.7, 0.67, 0.6))       # de rand van het terrein
	for i in Zwembad.BADEN.size():
		var r: Rect2 = Zwembad.BADEN[i][0]
		var diep: float = Zwembad.BADEN[i][1]
		_op(d, r, -diep - 0.2, -diep, Zwembad.BODEM.darkened(0.05 * diep))
		var w := 0.2
		for k: Rect2 in [Rect2(r.position - Vector2(w, w), Vector2(r.size.x + w * 2, w)), Rect2(r.position.x - w, r.end.y, r.size.x + w * 2, w), Rect2(r.position.x - w, r.position.y, w, r.size.y), Rect2(r.end.x, r.position.y, w, r.size.y)]:
			var tussen: bool = i == Zwembad.Bad.GROOT and k.position.x < 0.0 and k.size.x < 1.0
			if i == Zwembad.Bad.ONDIEP and k.position.x > -0.1 and k.size.x < 1.0:
				continue                                    # daar loopt het door in het diepe
			_op(d, k, -diep - 0.2, -Zwembad.BADEN[Zwembad.Bad.ONDIEP][1] - 0.01 if tussen else -0.03, Zwembad.BODEM)
	for i in 3:                                             # lijnen in het diepe
		_op(d, Rect2(1.5, -8.2 + i * 4.0, 17.0, 0.3), -2.4, -2.38, Zwembad.BLAUW)
	for i in 21:                                            # drijflijn tussen diep en ondiep
		_op(d, Rect2(-0.12, -11.8 + i * 0.76, 0.24, 0.5), -0.33, -0.15, Zwembad.ROOD if i % 2 else Zwembad.WIT)
	for q: Array in [[Vector2(20.0, -4.0), 1.0], [Vector2(-22.0, -7.0), 1.0], [Vector2(-10.0, -4.0), -1.0]]:      # trapjes
		for y: float in [-0.35, 0.35]:
			_op(d, Rect2(q[0].x - 0.05 - q[1] * 0.15, q[0].y + y - 0.04, 0.08, 0.08), -1.2, 0.8, STAAL)
		for k in 4:
			_op(d, Rect2(q[0].x - 0.05 - q[1] * 0.15, q[0].y - 0.35, 0.1, 0.7), -1.1 + k * 0.35, -1.04 + k * 0.35, STAAL)


func _hek(d: Array) -> void:
	for h in Zwembad.hek():
		_op(d, h, 1.35, 1.5, Zwembad.WIT)
		_op(d, h, 0.3, 0.42, Zwembad.WIT)
		var n := roundi(maxf(h.size.x, h.size.y) / 0.8)
		for i in n:
			var p := h.position + h.size * Vector2((i + 0.5) / n if h.size.x > 1.0 else 0.5, (i + 0.5) / n if h.size.y > 1.0 else 0.5)
			_op(d, Rect2(p - Vector2(0.06, 0.06), Vector2(0.12, 0.12)), 0.0, 1.4, Zwembad.RAND if i % 2 else Zwembad.WIT)
	var y := Zwembad.TERREIN.position.y + 0.1
	for x: float in [Zwembad.POORT.x - 0.3, Zwembad.POORT.y + 0.3]:
		_op(d, Rect2(x - 0.3, y - 0.3, 0.6, 0.6), 0.0, 5.4, Zwembad.RAND)
	d.append([Vector3(8, 4.6, y), Vector3(12.4, 1.6, 0.5), Zwembad.BLAUW])
	for i in 13:                                            # golfjes bovenop
		d.append([Vector3(2.0 + i, 5.45, y), Vector3(0.75, 0.75, 0.45), Color(0.5, 0.85, 0.95), Vector3(0, 0, PI * 0.25)])
	for x: float in [6.0, 8.0, 10.0]:
		_op(d, Rect2(x - 0.15, y - 0.1, 0.3, 0.3), 0.0, 1.0, Zwembad.ROOD)
		_op(d, Rect2(x - 0.17, y - 0.12, 0.34, 0.34), 0.6, 0.8, Zwembad.WIT)


func _gebouwtjes(d: Array) -> void:
	var k := Zwembad.KLEEDHOK
	_op(d, k, 0.0, 3.0, Color(0.93, 0.93, 0.88))
	_op(d, k.grow(0.5), 3.0, 3.25, Zwembad.BLAUW)
	for i in 8:
		var x := k.position.x + 1.4 + i * 2.45
		_op(d, Rect2(x - 0.75, k.end.y, 1.5, 0.08), 0.25, 2.3, Zwembad.KLEUREN[i % 3])
		_op(d, Rect2(x + 0.45, k.end.y + 0.06, 0.12, 0.08), 1.15, 1.27, Zwembad.GEEL)
	_op(d, Rect2(-19.0, k.end.y + 0.02, 10.0, 0.12), 2.95, 3.95, Zwembad.BLAUW)
	var p := Zwembad.KRAAM
	_op(d, p, 0.0, 1.1, Zwembad.ORANJE)
	_op(d, Rect2(p.position, Vector2(p.size.x, 0.3)), 1.1, 3.0, Zwembad.WIT)
	_op(d, Rect2(p.position.x, p.position.y, 0.3, p.size.y), 1.1, 3.0, Zwembad.WIT)
	_op(d, Rect2(p.end.x - 0.3, p.position.y, 0.3, p.size.y), 1.1, 3.0, Zwembad.WIT)
	_op(d, Rect2(p.position.x, p.end.y - 0.3, p.size.x, 0.6), 1.1, 1.2, HOUT)
	for i in 8:
		_op(d, Rect2(p.position.x + i, p.position.y - 0.1, 1.0, p.size.y + 0.9), 3.0, 3.12, Zwembad.ORANJE if i % 2 else Zwembad.WIT)
	_op(d, Rect2(16.5, p.end.y + 0.5, 7.0, 0.1), 2.9, 3.8, Zwembad.BLAUW)
	d.append([Vector3(22.6, 3.9, p.position.y + 1.4), Vector3(0.9, 1.5, 0.6), Zwembad.ROOD])
	for i in 6:
		d.append([Vector3(22.27 + (i % 3) * 0.32, 4.85 + (i * 7 % 4) * 0.12, p.position.y + 1.27 + (i / 3) * 0.28), Vector3(0.16, 0.9, 0.16), Zwembad.GEEL, Vector3(0, 0, (i % 3 - 1) * -0.16)])


func _toren(d: Array) -> void:
	var t := Zwembad.TOREN
	var h := Zwembad.TOREN_HOOG
	_op(d, t, h - 0.3, h, HOUT)
	var hoeken: Array[Vector2] = [t.position + Vector2(0.3, 0.3), Vector2(t.end.x - 0.3, t.position.y + 0.3), t.end - Vector2(0.3, 0.3), Vector2(t.position.x + 0.3, t.end.y - 0.3)]
	for q in hoeken:
		_op(d, Rect2(q - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), 0.0, h + 3.2, Zwembad.RAND)
	for i in 4:                                             # kruisbalken
		var a := hoeken[i]
		var b := hoeken[(i + 1) % 4]
		if i == 2:
			continue                                        # daar is de trap
		for v in 2:
			_balk(d, _v3(a, 0.4 + v * 5.0), _v3(b, 5.2 + v * 5.0), 0.18, STAAL)
			_balk(d, _v3(b, 0.4 + v * 5.0), _v3(a, 5.2 + v * 5.0), 0.18, STAAL)
	for i in 5:                                             # een puntdak in trapjes
		_op(d, t.grow(0.6 - i * 0.85), h + 3.2 + i * 0.4, h + 3.6 + i * 0.4, Zwembad.ORANJE if i % 2 else Zwembad.GEEL)
	var r := Zwembad.TRAP
	for i in 40:
		_op(d, Rect2(r.position.x, r.end.y - (i + 1) * 0.5, r.size.x, 0.56), (i + 0.5) * 0.275 - 0.14, (i + 0.5) * 0.275, HOUT if i % 2 else HOUT.lightened(0.12))
	for x: float in [r.position.x, r.end.x]:
		var onder := Vector3(x, 0.0, r.end.y)
		var boven := Vector3(x, h, r.position.y)
		_balk(d, onder + Vector3(0, -0.15, 0), boven + Vector3(0, -0.15, 0), 0.2, Zwembad.RAND)
		_balk(d, onder + Vector3(0, 1.0, 0), boven + Vector3(0, 1.0, 0), 0.09, STAAL)
		for i in 11:
			var p := onder.lerp(boven, i / 10.0)
			d.append([p + Vector3(0, 0.45, 0), Vector3(0.08, 1.1, 0.08), STAAL])
		for i in [4, 7]:
			var p := onder.lerp(boven, i / 10.0)
			d.append([Vector3(p.x, p.y * 0.5, p.z), Vector3(0.25, p.y, 0.25), Zwembad.RAND])
	_leuning(d, Rect2(t.position, Vector2(t.size.x, 0.0)), h)
	_leuning(d, Rect2(Vector2(t.end.x, t.position.y), Vector2(0.0, t.size.y)), h)
	_leuning(d, Rect2(t.position, Vector2(0.0, 2.8)), h)
	_leuning(d, Rect2(t.position + Vector2(0, 5.2), Vector2(0.0, t.size.y - 5.2)), h)
	_leuning(d, Rect2(Vector2(t.position.x, t.end.y), Vector2(r.position.x - t.position.x, 0.0)), h)


func _leuning(d: Array, r: Rect2, h: float) -> void:
	for k: float in [0.5, 1.05]:
		d.append([_v3(r.get_center(), h + k), Vector3(r.size.x + 0.08, 0.08, r.size.y + 0.08), STAAL])
	var n := maxi(1, roundi((r.size.x + r.size.y) / 1.2))
	for i in n + 1:
		d.append([_v3(r.position + r.size * i / n, h + 0.52), Vector3(0.08, 1.05, 0.08), STAAL])


func _planken(d: Array) -> void:
	for i in 2:
		var p: Array = Zwembad.PLANKEN[i]
		var r: Rect2 = p[0]
		var h: float = p[2]
		_op(d, r, h - 0.25, h, Zwembad.WIT)
		_op(d, p[1], h - 0.15, h, Zwembad.RAND if i == 0 else Zwembad.WIT)
		_op(d, Rect2(p[1].end.x - 0.4, p[1].position.y, 0.4, p[1].size.y), h - 0.14, h + 0.01, Zwembad.ROOD)
		for q: Vector2 in [r.position + Vector2(0.3, 0.3), r.end - Vector2(0.3, 0.3), Vector2(r.position.x + 0.3, r.end.y - 0.3), Vector2(r.end.x - 0.3, r.position.y + 0.3)]:
			_op(d, Rect2(q - Vector2(0.18, 0.18), Vector2(0.36, 0.36)), 0.0, h - 0.2, Zwembad.BLAUW)
		if i == 1:
			for v in 3:
				_op(d, r.grow(-0.2), 2.4 + v * 2.4, 2.6 + v * 2.4, Zwembad.RAND)
		_leuning(d, Rect2(r.position + Vector2(0, 0.05), Vector2(r.size.x, 0.0)), h)
		_leuning(d, Rect2(Vector2(r.position.x, r.end.y - 0.05), Vector2(r.size.x, 0.0)), h)
		var x := r.position.x - 0.15                        # de ladder
		for z: float in [-0.45, 0.45]:
			_op(d, Rect2(x - 0.05, r.get_center().y + z - 0.05, 0.1, 0.1), 0.0, h + 0.9, STAAL)
		for k in roundi(h / 0.35):
			_op(d, Rect2(x - 0.04, r.get_center().y - 0.45, 0.08, 0.9), k * 0.35 + 0.25, k * 0.35 + 0.31, STAAL)


func _spullen(d: Array) -> void:
	var s := Zwembad.STOEL                                  # de stoel van Bob: hij staat erop
	for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]:
		_op(d, Rect2(s + q - Vector2(0.07, 0.07), Vector2(0.14, 0.14)), 0.0, Zwembad.STOEL_HOOG, Zwembad.WIT)
	_op(d, Rect2(s - Vector2(0.6, 0.6), Vector2(1.2, 1.2)), Zwembad.STOEL_HOOG - 0.12, Zwembad.STOEL_HOOG, Zwembad.ROOD)
	for k in 4:
		_op(d, Rect2(s.x - 0.62, s.y - 0.5, 0.08, 1.0), 0.35 + k * 0.42, 0.42 + k * 0.42, Zwembad.WIT)
	_parasol(d, s + Vector2(-0.45, 0), 4.6, Zwembad.ROOD)
	var b := Zwembad.BANK
	_op(d, Rect2(b - Vector2(0.3, 1.0), Vector2(0.6, 2.0)), 0.45, 0.55, HOUT)
	_op(d, Rect2(b - Vector2(0.4, 1.0), Vector2(0.1, 2.0)), 0.55, 1.1, HOUT)
	for y: float in [-0.8, 0.8]:
		_op(d, Rect2(b + Vector2(-0.3, y - 0.08), Vector2(0.6, 0.16)), 0.0, 0.45, STAAL)
	for i in Zwembad.BEDDEN.size():                         # ligbedden met een handdoek
		var q := Zwembad.BEDDEN[i]
		_op(d, Rect2(q - Vector2(0.4, 1.0), Vector2(0.8, 2.0)), 0.28, 0.36, Zwembad.WIT)
		_op(d, Rect2(q - Vector2(0.33, 0.6), Vector2(0.66, 1.5)), 0.36, 0.4, Zwembad.KLEUREN[i % 3])
		for y: float in [-0.8, 0.8]:
			_op(d, Rect2(q + Vector2(-0.38, y - 0.04), Vector2(0.76, 0.08)), 0.0, 0.28, STAAL)
		if i % 2 == 0:
			_parasol(d, q + Vector2(1.2, -0.6), 2.6, Zwembad.KLEUREN[(i / 2) % 3])
	for p in Zwembad.PALMEN:                                # palmen in een bak
		_op(d, Rect2(p - Vector2(0.7, 0.7), Vector2(1.4, 1.4)), 0.0, 0.5, Zwembad.RAND)
		for k in 4:
			d.append([Vector3(p.x + k * k * 0.05, 0.9 + k * 1.1, p.y), Vector3(0.36 - k * 0.03, 1.15, 0.36 - k * 0.03), Color(0.55, 0.4, 0.25).lightened(0.08 * (k % 2)), Vector3(0, 0, -0.05 * k)])
		for k in 7:
			var h := k * TAU / 7.0
			for u in 2:
				d.append([Vector3(p.x + 0.5 + cos(h) * (0.75 + u * 1.15), 4.95 - u * 0.45, p.y + sin(h) * (0.75 + u * 1.15)), Vector3(1.35, 0.08, 0.5 - u * 0.15), Color(0.2, 0.55 + 0.05 * (k % 2), 0.22), Vector3(0, -h, -0.15 - u * 0.5)])
	var o := Zwembad.OLIFANT                                # de olifant: zijn slurf is de glijbaan
	var m := o.get_center()
	var grijs := Color(0.55, 0.65, 0.8)
	_op(d, Rect2(o.position.x + 0.3, o.position.y, 2.1, o.size.y), 0.7, 2.1, grijs)
	for q: Vector2 in [Vector2(0.4, 0.1), Vector2(1.8, 0.1), Vector2(0.4, 1.6), Vector2(1.8, 1.6)]:
		_op(d, Rect2(o.position + q, Vector2(0.5, 0.5)), 0.0, 0.8, grijs.darkened(0.1))
	for y: float in [-1.0, 1.0]:
		d.append([Vector3(19.4, 2.3, m.y + y * 1.35), Vector3(0.15, 1.5, 1.1), grijs.lightened(0.12), Vector3(0, y * 0.35, 0)])
		d.append([Vector3(18.95, 2.55, m.y + y * 0.85), Vector3(0.12, 0.3, 0.26), Color(0.08, 0.08, 0.1)])
		d.append([Vector3(19.05, 2.3, m.y + y * 0.85), Vector3(0.2, 1.1, 0.4), grijs])
	for k in 6:                                             # trapje op zijn rug
		_op(d, Rect2(o.end.x + 0.75 - k * 0.15, m.y - 0.5, 0.2, 1.0), 0.0, 0.35 * (k + 1), Zwembad.GEEL)


func _parasol(d: Array, p: Vector2, h: float, kleur: Color) -> void:
	_op(d, Rect2(p - Vector2(0.04, 0.04), Vector2(0.08, 0.08)), 0.0, h, Zwembad.WIT)
	_op(d, Rect2(p - Vector2(1.2, 1.2), Vector2(2.4, 2.4)), h - 0.25, h - 0.15, kleur)
	_op(d, Rect2(p - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), h - 0.15, h - 0.05, Zwembad.WIT)
	_op(d, Rect2(p - Vector2(0.3, 0.3), Vector2(0.6, 0.6)), h - 0.05, h + 0.06, kleur)


# ---------------------------------------------------------------- glijbanen en water

func _glijbanen() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palen := []
	for b in 3:
		var lang := Zwembad.lang(b)
		var n := ceili(lang / 0.8)
		var r := Zwembad.BREED[b]
		var ringen := []
		for i in n + 1:
			ringen.append(Zwembad.goot(b, lang * i / n))
		var streep: Color = Zwembad.KLEUREN[b]
		for i in n:
			var kleur := streep if (i / 5) % 2 == 0 else streep.lightened(0.45)
			_ring(st, ringen[i], ringen[i + 1], r, -1.75, 1.75, 8, kleur, 0.0)
			_ring(st, ringen[i], ringen[i + 1], r, -0.5, 0.5, 2, Color(0.6, 0.9, 1.0), 0.03)      # het stromende water
			var s := lang * i / n
			if b == Zwembad.Baan.WILD and s > Zwembad.BOGEN.x and s < Zwembad.BOGEN.y and i % 2 == 0:
				var half: Transform3D = Zwembad.goot(b, s + 0.35)
				_ring(st, ringen[i], half, r * 1.02, 1.6, TAU - 1.6, 8, Color.from_hsv(fposmod(s * 0.07, 1.0), 0.75, 1.0), 0.0)
		var s := 5.0
		while s < lang - 3.0 and b < 2:                     # palen eronder
			var p := Zwembad.kromme(b).sample_baked(s, true)
			if p.y > 1.2:
				palen.append([Vector3(p.x, p.y * 0.5 - 1.2, p.z), Vector3(0.28, p.y + 2.4, 0.28) if Zwembad.bad(Zwembad.plek(Vector2(p.x, p.z))) >= 0 else Vector3(0.28, p.y, 0.28), STAAL])
				if palen[-1][1].y == p.y:
					palen[-1][0].y = p.y * 0.5
			s += 7.0
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.5
	st.index()
	add_child(_mesh(st.commit(), m))
	add_child(_mesh(Kermis3D.blokken(palen), Kermis3D.verf()))


## Een stukje goot tussen twee doorsneden, van hoek `van` tot `tot` (0 = onderin).
func _ring(st: SurfaceTool, a: Transform3D, b: Transform3D, r: float, van: float, tot: float, n: int, kleur: Color, op: float) -> void:
	st.set_color(kleur)
	var punt := func(t: Transform3D, h: float) -> Array:
		var naar := Vector3(0, cos(h), -sin(h))              # naar het midden van de buis
		return [t * (Vector3(0, r, 0) - naar * (r - op)), t.basis * naar]
	for i in n:
		var h0 := lerpf(van, tot, float(i) / n)
		var h1 := lerpf(van, tot, float(i + 1) / n)
		var q := [punt.call(a, h0), punt.call(b, h0), punt.call(b, h1), punt.call(a, h0), punt.call(b, h1), punt.call(a, h1)]
		for v: Array in q:
			st.set_normal(v[1])
			st.add_vertex(v[0])


func _water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for b: Array in Zwembad.BADEN:
		var r: Rect2 = b[0]
		for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, r.position, r.end, Vector2(r.position.x, r.end.y)]:
			st.add_vertex(Vector3(p.x, Zwembad.WATER, p.y))
	var sh := Shader.new()
	sh.code = WATER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var mi := _mesh(st.commit(), mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
