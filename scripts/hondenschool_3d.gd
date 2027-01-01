class_name Hondenschool3D
extends Node3D
## Hondenschool De Slimme Snuit in 3D. Deze node staat in het midden van het veld, in eigen meters (x, hoogte, y). Alles
## wat vaststaat is een mesh; latten, geurwolkjes, ringen, ballon, parachute, helm en cape zijn los.

const ZIE := 170.0
const WOLKJES := 48
const BRUIN := Color(0.52, 0.33, 0.18)

var spel: Spel
var _latten: Array[MeshInstance3D] = []
var _ballon: MeshInstance3D
var _pijl: MeshInstance3D
var _borden: Array[Label3D] = []
var _wolk: MultiMeshInstance3D              ## pas bij de eerste les
var _ringen: Array[MeshInstance3D] = []
var _ring_verf: Array[StandardMaterial3D] = []
var _scherm: MeshInstance3D
var _vondst := {}
var _worst: MeshInstance3D
var _jij: Poppetje3D
var _van: Poppetje
var _helm: MeshInstance3D
var _cape: MeshInstance3D
var _stand := ""


func _p(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, h, p.y)


func _mesh(d: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ZIE
	add_child(mi)
	return mi


## Los in de wereld (gewone wereldmeters), eerst onzichtbaar.
func _los(d: Array) -> MeshInstance3D:
	var mi := _mesh(d)
	mi.top_level = true
	mi.visible = false
	return mi


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 80
	l.outline_size = 12
	l.pixel_size = groot / 80.0
	l.modulate = kleur
	l.outline_modulate = Color(0.05, 0.1, 0.2)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 120.0
	add_child(l)
	return l


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Hondenschool.MIDDEN.x, Hondenschool.VLOER, Hondenschool.MIDDEN.y)
	rotation.y = -Hondenschool.HOEK
	var vloer := Vliegveld3D.maak_baan(Hondenschool.vlakken())
	vloer.position.y = -Vliegveld.HOOGTE
	vloer.visibility_range_end = ZIE
	add_child(vloer)
	_pad(vloer.mesh.surface_get_material(0))
	var d := []
	_hek(d)
	_school(d)
	_klas(d)
	_baan(d)
	_mesh(d)
	for i in 3:                                    # het doel voor de parachute
		var c := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = Hondenschool.DOEL_RINGEN[i]
		m.bottom_radius = m.top_radius
		m.height = 0.04
		m.rings = 0
		m.radial_segments = 28
		var verf := StandardMaterial3D.new()
		verf.albedo_color = [Hondenschool.WIT, Hondenschool.BLAUW, Hondenschool.ROOD][i]
		m.material = verf
		c.mesh = m
		c.position = _p(Hondenschool.DOEL, 0.07 + i * 0.04)
		c.visibility_range_end = ZIE
		add_child(c)
	for i in Hondenschool.PROEVEN.size():
		if Hondenschool.PROEVEN[i][0] == Hondenschool.Proef.LAT:
			var l := []
			for k in 7:
				l.append([Vector3(0, 0, (k - 3) * 0.72), Vector3(0.11, 0.11, 0.72), Hondenschool.ROOD if k % 2 == 0 else Hondenschool.WIT])
			var mi := _mesh(l)
			mi.position = _p(Hondenschool.plek_van(i), Hondenschool.LAT)
			mi.set_meta("nr", i)
			_latten.append(mi)
	_maak_ballon()
	_pijl = _mesh([[Vector3(0, 0.9, 0), Vector3(0.35, 1.0, 0.35), Hondenschool.GEEL], [Vector3(0.28, 0.25, 0), Vector3(0.9, 0.3, 0.36), Hondenschool.GEEL, Vector3(0, 0, 0.8)], [Vector3(-0.28, 0.25, 0), Vector3(0.9, 0.3, 0.36), Hondenschool.GEEL, Vector3(0, 0, -0.8)]])
	_pijl.visible = false


func _pad(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Hondenschool.TEGELS)
	st.set_uv2(Vector2.ZERO)
	var r := Hondenschool.PAD
	for i in roundi(r.size.x):
		for j in roundi(r.size.y):
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := r.position + Vector2(i, j) + k
				var w := Hondenschool.plek(p)
				st.add_vertex(Vector3(p.x, spel.terrein.bereken(w.x, w.y) - Hondenschool.VLOER + 0.06, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _hek(d: Array) -> void:
	for h: Array in Hondenschool.hekken():
		var van: Vector2 = h[0]
		var naar: Vector2 = h[1]
		var m := (van + naar) * 0.5
		var maat := (naar - van).abs()
		for y: float in [0.4, 0.78]:
			d.append([_p(m, y), Vector3(maxf(maat.x, 0.07), 0.12, maxf(maat.y, 0.07)), Hondenschool.WIT])
		var n := roundi(van.distance_to(naar) / 2.0)
		for i in n + 1:
			d.append([_p(van.lerp(naar, float(i) / n), 0.48), Vector3(0.14, 0.96, 0.14), Hondenschool.WIT])
	# De poort: twee palen met een enorm bot erop.
	var b := Hondenschool.POORT_BREED * 0.5
	for k: float in [-1.0, 1.0]:
		d.append([_p(Hondenschool.POORT + Vector2(k * b, 0), 1.8), Vector3(0.4, 3.6, 0.4), Hondenschool.BLAUW])
		for o: float in [-0.32, 0.32]:
			d.append([_p(Hondenschool.POORT + Vector2(k * (b + 0.3), 0), 3.9 + o), Vector3(0.75, 0.6, 0.5), Hondenschool.WIT])
	d.append([_p(Hondenschool.POORT, 3.9), Vector3(b * 2.0 + 0.5, 0.72, 0.4), Hondenschool.WIT])
	_label("HONDENSCHOOL", _p(Hondenschool.POORT, 3.9) + Vector3(0, 0, 0.22), 0.62, Hondenschool.BLAUW).outline_size = 0


## Een reusachtig hondenhok: rode planken, puntdak en een ronde deur.
func _school(d: Array) -> void:
	var r := Hondenschool.SCHOOL
	var m := r.get_center()
	var rood := Color(0.74, 0.26, 0.2)
	d.append([_p(m, 1.5), Vector3(r.size.x, 3.0, r.size.y), rood])
	for i in 6:                                    # de gevel onder het puntdak, in treden
		d.append([_p(m, 3.15 + i * 0.42), Vector3(r.size.x - 0.7 - i * 1.25, 0.43, r.size.y - 0.1), rood.darkened(0.03 * (i % 2))])
	for k: float in [-1.0, 1.0]:
		d.append([_p(m + Vector2(k * 2.25, 0), 4.3), Vector3(5.6, 0.22, r.size.y + 0.9), Color(0.25, 0.3, 0.38), Vector3(0, 0, -k * 0.6)])
	var v := r.end.y
	var z := Color(0.1, 0.08, 0.08)
	d.append([_p(Vector2(m.x, v + 0.02), 1.0), Vector3(2.0, 2.0, 0.06), z])
	for i in 4:
		d.append([_p(Vector2(m.x, v + 0.02), 2.05 + i * 0.14), Vector3(1.85 - i * i * 0.13, 0.15, 0.06), z])
	for k: float in [-1.0, 1.0]:
		d.append([_p(Vector2(m.x + k * 2.6, v + 0.02), 1.6), Vector3(1.2, 1.0, 0.06), Color(0.65, 0.85, 0.95)])
		d.append([_p(Vector2(m.x + k * 2.6, v + 0.06), 1.6), Vector3(0.08, 1.0, 0.06), Hondenschool.WIT])
	d.append([_p(Vector2(m.x, v + 0.05), 3.15), Vector3(4.6, 0.62, 0.1), Hondenschool.WIT])
	_label("DE SLIMME SNUIT", _p(Vector2(m.x, v + 0.11), 3.15), 0.46, Color(0.75, 0.2, 0.15)).outline_size = 0
	d.append([_p(Vector2(m.x, v - 0.4), 6.1), Vector3(0.12, 0.9, 0.12), BRUIN])      # de schoolbel
	d.append([_p(Vector2(m.x, v - 0.1), 6.3), Vector3(0.5, 0.5, 0.5), Hondenschool.GEEL])


## De buitenles: drie leerlingen achter hun tafeltje en een krijtbord.
func _klas(d: Array) -> void:
	var b := Hondenschool.KRIJTBORD
	d.append([_p(b, 1.35), Vector3(3.4, 1.7, 0.12), BRUIN])
	d.append([_p(b + Vector2(0, 0.05), 1.35), Vector3(3.1, 1.4, 0.1), Color(0.1, 0.25, 0.18)])
	for k: float in [-1.5, 1.5]:
		d.append([_p(b + Vector2(k, 0), 0.5), Vector3(0.14, 1.0, 0.14), BRUIN])
	_label("1 + 1 = WOEF\nbot + bot = 2 bot", _p(b + Vector2(0, 0.12), 1.35), 0.36, Color(0.95, 0.95, 0.9)).outline_size = 0
	var kleuren := [Color(0.9, 0.86, 0.78), Color(0.3, 0.24, 0.2), Color(0.82, 0.56, 0.28)]
	for i in 3:
		var p: Vector2 = Hondenschool.KLAS[i]
		var t := p - Vector2(0, 0.8)
		d.append([_p(t, 0.62), Vector3(1.2, 0.1, 0.6), Color(0.85, 0.65, 0.4)])
		for k: float in [-0.5, 0.5]:
			d.append([_p(t + Vector2(k, 0), 0.3), Vector3(0.08, 0.6, 0.5), BRUIN])
		d.append([_p(t + Vector2(0.25, 0), 0.69), Vector3(0.34, 0.04, 0.26), Hondenschool.WIT])
		var k: Color = kleuren[i]
		d.append([_p(p, 0.42), Vector3(0.34, 0.75, 0.4), k])
		d.append([_p(p - Vector2(0, 0.05), 0.95), Vector3(0.34, 0.34, 0.36), k.lightened(0.08)])
		d.append([_p(p - Vector2(0, 0.32), 0.88), Vector3(0.16, 0.15, 0.22), k])
		d.append([_p(p - Vector2(0, 0.44), 0.92), Vector3(0.08, 0.07, 0.05), Color(0.08, 0.08, 0.08)])
		for o: float in [-1.0, 1.0]:
			d.append([_p(p + Vector2(o * 0.2, 0.02), 0.96), Vector3(0.07, 0.3, 0.18), k.darkened(0.3)])
			d.append([_p(p + Vector2(o * 0.09, -0.235), 1.0), Vector3(0.06, 0.07, 0.02), Color(0.05, 0.05, 0.05)])
	d.append([_p(Hondenschool.KLAS[1], 1.2), Vector3(0.24, 0.3, 0.24), Color(0.95, 0.9, 0.5)])      # de ezelsmuts
	d.append([_p(Hondenschool.KLAS[1], 1.42), Vector3(0.12, 0.24, 0.12), Color(0.95, 0.9, 0.5)])


func _baan(d: Array) -> void:
	for i in Hondenschool.PROEVEN.size():
		var p := Hondenschool.plek_van(i)
		match Hondenschool.PROEVEN[i][0]:
			Hondenschool.Proef.LAT:
				for k: float in [-1.0, 1.0]:
					d.append([_p(p + Vector2(0, k * 2.65), 0.5), Vector3(0.22, 1.0, 0.22), Hondenschool.BLAUW])
			Hondenschool.Proef.PAAL:
				for k in 4:
					d.append([_p(p, 0.2 + k * 0.4), Vector3(0.13, 0.4, 0.13), Hondenschool.GEEL if k % 2 == 0 else Hondenschool.BLAUW])
	# De tunnel: bogen met doek.
	var t := Hondenschool.TUNNEL
	for i in 10:
		var x := t.x + (i + 0.5) * (t.y - t.x) / 10.0
		for k in 7:
			var a := k * PI / 6.0
			d.append([Vector3(x, 0.35 + sin(a) * 1.2, Hondenschool.RIJ_2 + cos(a) * 1.2), Vector3((t.y - t.x) / 10.0, 0.09, 0.68), Hondenschool.ROOD if i % 2 == 0 else Hondenschool.GEEL, Vector3(PI * 0.5 - a, 0, 0)])
	for r: Array in [["START", -20.4, Hondenschool.RIJ_1], ["FINISH", Hondenschool.FINISH, Hondenschool.RIJ_2]]:
		for k: float in [-3.0, 3.0]:
			d.append([Vector3(r[1], 1.5, r[2] + k), Vector3(0.16, 3.0, 0.16), Hondenschool.WIT])
		d.append([Vector3(r[1], 2.9, r[2]), Vector3(0.14, 0.7, 6.1), Hondenschool.BLAUW])
		for k: float in [-1.0, 1.0]:
			_label(r[0], Vector3(r[1] + k * 0.09, 2.9, r[2]), 0.5, Hondenschool.WIT).rotation.y = k * PI * 0.5
	for i in 3:                                    # de borden bij de drie tegels
		var p: Vector2 = Hondenschool.TEGEL[i] - Vector2(0, 1.5)
		var kleur: Color = [Hondenschool.PAARS, Hondenschool.ROOD, Hondenschool.BLAUW][i]
		for k: float in [-1.3, 1.3]:
			d.append([_p(p + Vector2(k, 0), 1.0), Vector3(0.1, 2.0, 0.1), BRUIN])
		d.append([_p(p, 1.75), Vector3(3.0, 1.0, 0.1), kleur.darkened(0.25)])
		_label(Hondenles.LESSEN[i], _p(p, 1.95) + Vector3(0, 0, 0.07), 0.34, Hondenschool.WIT)
		_borden.append(_label("○○○", _p(p, 1.5) + Vector3(0, 0, 0.07), 0.4, Hondenschool.GEEL))


func _maak_ballon() -> void:
	var d := []
	var lagen := [[0.0, 1.0], [0.8, 1.9], [1.7, 2.6], [2.7, 2.9], [3.7, 2.7], [4.6, 2.0], [5.3, 1.0]]
	for i in lagen.size():
		for k in 10:
			var a := k * TAU / 10.0
			var r: float = lagen[i][1]
			d.append([Vector3(cos(a) * r * 0.8, 2.6 + lagen[i][0], sin(a) * r * 0.8), Vector3(r * 0.55, 1.05, r * 0.62), [Hondenschool.ROOD, Hondenschool.GEEL][(k + i / 3) % 2], Vector3(0, -a, 0)])
	d.append([Vector3(0, 8.2, 0), Vector3(1.2, 0.25, 1.2), Hondenschool.BLAUW])
	for k: float in [-1.0, 1.0]:
		for o: float in [-1.0, 1.0]:
			d.append([Vector3(k * 0.55, 1.6, o * 0.55), Vector3(0.05, 1.9, 0.05), Color(0.2, 0.2, 0.2)])
		d.append([Vector3(k * 0.6, 0.45, 0), Vector3(0.1, 0.8, 1.3), BRUIN.lightened(0.15)])
		d.append([Vector3(0, 0.45, k * 0.6), Vector3(1.3, 0.8, 0.1), BRUIN.lightened(0.15)])
	d.append([Vector3(0, 0.05, 0), Vector3(1.3, 0.1, 1.3), BRUIN])
	_ballon = _mesh(d)
	var touw := _mesh([[Vector3(0, 3.0, 0), Vector3(0.06, 6.0, 0.06), Color(0.85, 0.8, 0.65)], [Vector3(0, 0.15, 0), Vector3(0.4, 0.3, 0.4), Color(0.4, 0.4, 0.42)]])
	touw.position = _p(Hondenschool.BALLON, 0.0)


func _maak_los() -> void:
	_wolk = MultiMeshInstance3D.new()
	var bol := SphereMesh.new()                    # geurwolkjes
	bol.radius = 0.26
	bol.height = 0.4
	bol.radial_segments = 8
	bol.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bol.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bol
	mm.instance_count = WOLKJES
	mm.visible_instance_count = 0
	_wolk.multimesh = mm
	_wolk.top_level = true
	_wolk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wolk.custom_aabb = AABB(Vector3(0, -20, 0), Vector3(Terrein.EILAND, 150, Terrein.EILAND))
	add_child(_wolk)
	for i in 6:
		var d := []
		for k in 16:
			var a := k * TAU / 16.0
			d.append([Vector3(cos(a), 0, sin(a)) * (Hondenles.RING + 0.2), Vector3(0.4, 0.4, 1.45), Color.WHITE, Vector3(0, -a, 0)])
		var mi := _los(d)
		var v := StandardMaterial3D.new()
		v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = v
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ringen.append(mi)
		_ring_verf.append(v)
	var s := []
	for i in 8:
		var h := i * TAU / 8.0
		s.append([Vector3(cos(h) * 0.9, 2.75, sin(h) * 0.9), Vector3(1.25, 0.07, 1.05), Hondenschool.ROOD if i % 2 == 0 else Hondenschool.GEEL, Vector3(0, -h, -0.5)])
	s.append([Vector3(0, 3.02, 0), Vector3(1.05, 0.07, 1.05), Hondenschool.BLAUW])
	for i in 4:
		var h := i * TAU / 4.0 + 0.4
		s.append([Vector3(cos(h) * 0.55, 1.65, sin(h) * 0.55), Vector3(0.03, 2.1, 0.03), Color(0.2, 0.2, 0.2), Vector3(sin(h) * 0.45, 0, -cos(h) * 0.45)])
	_scherm = _los(s)
	_vondst["sok"] = _los([[Vector3(0, 0.35, 0), Vector3(0.16, 0.5, 0.18), Hondenschool.WIT], [Vector3(0.12, 0.12, 0), Vector3(0.4, 0.16, 0.18), Hondenschool.WIT], [Vector3(0, 0.5, 0), Vector3(0.17, 0.08, 0.19), Hondenschool.ROOD], [Vector3(0, 0.34, 0), Vector3(0.17, 0.08, 0.19), Hondenschool.BLAUW]])
	_vondst["broodje"] = _los([[Vector3(0, 0.1, 0), Vector3(0.6, 0.12, 0.3), Color(0.85, 0.6, 0.3)], [Vector3(0, 0.19, 0), Vector3(0.64, 0.05, 0.36), Color(0.35, 0.7, 0.25)], [Vector3(0, 0.24, 0), Vector3(0.58, 0.05, 0.32), Color(1.0, 0.82, 0.3)], [Vector3(0.05, 0.33, 0), Vector3(0.5, 0.14, 0.3), Color(0.85, 0.6, 0.3)]])
	var groen := Color(0.2, 0.42, 0.16)
	_vondst["olaf"] = _los([[Vector3(0, 0.6, 0), Vector3(1.2, 1.1, 1.2), groen], [Vector3(0, 0.7, 0), Vector3(1.2, 1.1, 1.2), groen.lightened(0.08), Vector3(0.2, 0.78, 0.1)], [Vector3(0.1, 1.2, 0), Vector3(0.8, 0.6, 0.8), groen.lightened(0.15), Vector3(0.3, 0.4, 0.2)]])
	_worst = _los([[Vector3(0, 0.1, 0), Vector3(0.7, 0.15, 0.17), Color(0.7, 0.28, 0.16)], [Vector3(0.36, 0.14, 0), Vector3(0.12, 0.13, 0.13), Color(0.6, 0.22, 0.12), Vector3(0, 0, 0.5)], [Vector3(-0.36, 0.14, 0), Vector3(0.12, 0.13, 0.13), Color(0.6, 0.22, 0.12), Vector3(0, 0, -0.5)], [Vector3(0, 0.02, 0), Vector3(1.0, 0.04, 0.5), Hondenschool.WIT]])
	# De Woef-o-matic: een vergiet met flaporen en een antenne.
	_helm = _los([[Vector3(0, 1.72, 0), Vector3(0.36, 0.2, 0.36), Color(0.7, 0.73, 0.78)], [Vector3(0, 1.84, 0), Vector3(0.24, 0.08, 0.24), Color(0.8, 0.83, 0.88)], [Vector3(0, 1.62, 0.22), Vector3(0.16, 0.34, 0.06), BRUIN, Vector3(-0.3, 0, 0)], [Vector3(0, 1.62, -0.22), Vector3(0.16, 0.34, 0.06), BRUIN, Vector3(0.3, 0, 0)],
		[Vector3(0, 2.02, 0), Vector3(0.03, 0.32, 0.03), Color(0.3, 0.3, 0.3)], [Vector3(0, 2.2, 0), Vector3(0.11, 0.11, 0.11), Hondenschool.ROOD]])
	_cape = _los([[Vector3(-0.1, 0.62, 0), Vector3(0.62, 0.04, 0.38), Hondenschool.ROOD, Vector3(0, 0, 0.12)], [Vector3(-0.5, 0.5, 0), Vector3(0.34, 0.04, 0.46), Hondenschool.ROOD, Vector3(0, 0, 0.55)], [Vector3(0.22, 0.62, 0), Vector3(0.07, 0.1, 0.34), Hondenschool.GEEL]])


func _process(_dt: float) -> void:
	if spel == null:
		return
	var o := spel.hondenles
	var nu := Time.get_ticks_msec() * 0.001
	if _cape == null and (o.bezig() or o.cape()):  # pas maken als er les is (scheelt geheugen)
		_maak_los()
	if _cape:
		_toon_cape(o, nu)
	if not o.bezig() and spel.speler_pos().distance_to(Hondenschool.MIDDEN) > 300.0:
		if _stand != "weg":
			_stand = "weg"
			_toon_les(o, nu)
		return
	_toon_les(o, nu)
	var hoog := Hondenles.HOOG if o.zweeft() else 5.6
	_ballon.position = _p(Hondenschool.BALLON, hoog + sin(nu * 0.7) * 0.15)
	if o.zweeft() and not o.ringen.is_empty() and o.fase == Hondenles.Fase.AF:      # de springer hangt er net naast
		var q := Hondenschool.eigen(o.hond.pos)
		_ballon.position = Vector3(q.x, Hondenles.HOOG - 0.5, q.y) + Vector3(0, 0, 0.02)
	_ballon.visibility_range_end = 400.0 if o.zweeft() else ZIE
	_ballon.rotation.y = nu * 0.1
	var id := o.leerling()
	var stand := "%s%d%d%d" % [id, o.botjes(id, 0), o.botjes(id, 1), o.botjes(id, 2)]
	if stand != _stand:
		_stand = stand
		for i in 3:
			_borden[i].text = Hondenles.teken_botjes(o.botjes(id, i))
	for l in _latten:
		var eraf := o.bezig() and o.les == Hondenles.Les.BAAN and o.om.has(l.get_meta("nr"))
		l.position.y = move_toward(l.position.y, 0.07 if eraf else Hondenschool.LAT, _dt * 4.0)
		l.rotation.y = move_toward(l.rotation.y, 0.45 if eraf else 0.0, _dt * 4.0)


func _toon_cape(o: Hondenles, nu: float) -> void:
	_cape.visible = o.cape() and not spel.huisdier.dier.mee and spel.huisdier.dier.rol == 0.0
	if _cape.visible:
		var d := spel.huisdier.dier
		var maat: float = Dieren3D.HOOG[d.soort] / Dieren3D.HOOG[Dieren.Soort.HOND] * d.maat
		_cape.global_transform = Transform3D((Basis(Vector3.UP, -d.hoek) * Basis(Vector3.BACK, d.kantel + sin(nu * 9.0) * 0.05 * minf(d.snelheid, 1.0))).scaled(Vector3.ONE * maat), Vector3(d.pos.x, d.hoogte, d.pos.y))


func _toon_les(o: Hondenles, nu: float) -> void:
	if _cape == null:
		return
	var bezig := o.bezig()
	# Jij, met de helm op.
	if _van != o.lijf:
		_van = o.lijf
		if _jij:
			_jij.queue_free()
			_jij = null
		if _van:
			_jij = Poppetje3D.new()
			_jij.top_level = true
			add_child(_jij)
			_jij.start(_van)
	_helm.visible = bezig and _van != null
	if _helm.visible:
		_helm.global_transform = Transform3D(Basis(Vector3.UP, -_van.hoek).scaled(_van.vorm), Vector3(_van.pos.x, _van.hoogte + sin(nu * 30.0) * 0.008, _van.pos.y))
	var speurt := bezig and o.les in [Hondenles.Les.SPEUREN, Hondenles.Les.ZAAK] and not o.spoor.is_empty()
	_toon_geur(o, nu, speurt)
	for wat: String in _vondst:
		var mi: MeshInstance3D = _vondst[wat]
		mi.visible = speurt and o.les == Hondenles.Les.SPEUREN and Hondenles.VONDSTEN[o.vondst][0] == wat and not (wat == "olaf" and o.gevonden)
		if mi.visible:
			var q := o.spoor[-1]
			mi.position = Vector3(q.x, o.hoogtes[-1] + 0.02, q.y)
	_worst.visible = speurt and o.worst == 0 and not o.zijspoor.is_empty()
	if _worst.visible:
		var q := o.zijspoor[-1]
		_worst.position = Vector3(q.x, spel.terrein.hoogte(q) + 0.03, q.y)
	var v := o.volgende()
	_pijl.visible = v != Vector2.INF and o.fase != Hondenles.Fase.UIT
	if _pijl.visible:
		_pijl.position = _p(v, 2.3 + sin(nu * 5.0) * 0.15)
		_pijl.rotation.y = PI * 0.5
	for i in 6:
		_ringen[i].visible = bezig and i < o.ringen.size() and o.ringen[i][2] != 2
		if _ringen[i].visible:
			var r := o.ringen[i]
			_ringen[i].position = Vector3(r[0].x, r[1], r[0].y)
			_ring_verf[i].albedo_color = Color(0.3, 1.0, 0.4) if r[2] == 1 else Hondenschool.GEEL if i == 0 or o.ringen[i - 1][2] != 0 else Color(1.0, 0.6, 0.2)
	_scherm.visible = o.zweeft() and o.scherm and o.geland < 0.0
	if _scherm.visible:
		_scherm.position = Vector3(o.hond.pos.x, o.hond.hoogte + 0.3, o.hond.pos.y)
		_scherm.rotation = Vector3(sin(nu * 2.0) * 0.1, nu * 0.3, 0)


func _toon_geur(o: Hondenles, nu: float, aan: bool) -> void:
	var mm := _wolk.multimesh
	var n := 0
	if aan and o.fase != Hondenles.Fase.UIT and (o.les != Hondenles.Les.ZAAK or o.zaak.deel == Frikandelzaak.Deel.SPOOR):
		var sp := spel.speler.pos
		var ver := o.zicht()
		for i in range(o.nu + 1, mini(o.spoor.size(), o.nu + 32)):
			if n < WOLKJES and o.te_ruiken(i):
				_zet_wolk(mm, n, o.spoor[i], o.hoogtes[i], i, nu, o.geurkleur(), 1.0 - sp.distance_to(o.spoor[i]) / ver)
				n += 1
		if o.worst == 0:
			for i in o.zijspoor.size():
				var d := sp.distance_to(o.zijspoor[i])
				if n < WOLKJES and d < ver:
					_zet_wolk(mm, n, o.zijspoor[i], spel.terrein.hoogte(o.zijspoor[i]), i, nu, Color(1.0, 0.55, 0.15), 1.0 - d / ver)
					n += 1
	mm.visible_instance_count = n
	_wolk.visible = n > 0


func _zet_wolk(mm: MultiMesh, n: int, p: Vector2, h: float, i: int, nu: float, kleur: Color, sterk: float) -> void:
	var t := nu * 2.0 + i * 0.9
	mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * (0.8 + sin(t) * 0.25)), Vector3(p.x + sin(t * 0.7) * 0.15, h + 0.35 + sin(t) * 0.12, p.y)))
	mm.set_instance_color(n, Color(kleur, 0.3 + 0.55 * clampf(sterk * 2.0, 0.0, 1.0)))
