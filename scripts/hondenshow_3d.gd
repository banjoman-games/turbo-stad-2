class_name Hondenshow3D
extends Node3D
## Het showveld van de hondenshow in 3D. Alles wat stilstaat is één mesh; los zijn de latten, de wip, de vlammen, de
## ring op het gras, het lekkers, de cijferborden en de confetti. De dieren en mensen tekenen Dieren3D en Voetgangers3D.

const ZIE := 330.0
const HORDES := [[8.0, 0.55], [101.5, 0.9]]          ## [plek op de baan, hoogte van de lat]
const HOEPELS := [13.6, 96.0]
const HOEPEL_HOOG := 1.25

var spel: Spel
var _latten: Array[MeshInstance3D] = []
var _wip: MeshInstance3D
var _vlammen: MeshInstance3D
var _ring: MeshInstance3D
var _ring_kleur := StandardMaterial3D.new()
var _lekkers: Array[MeshInstance3D] = []               ## hamburger, worst
var _borden: Array[Node3D] = []
var _bord_tekst: Array[Label3D] = []
var _confetti := CPUParticles3D.new()


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Hondenshow.MIDDEN.x, Hondenshow.VLOER, Hondenshow.MIDDEN.y)
	rotation.y = -Hondenshow.HOEK
	var vloer := Vliegveld3D.maak_baan(Hondenshow.vlakken())
	vloer.position.y = -Vliegveld.HOOGTE
	vloer.visibility_range_end = ZIE
	add_child(vloer)
	_pad(vloer.mesh.surface_get_material(0))
	var d := []
	_hek(d)
	_poort(d)
	_parcours(d)
	_podium(d)
	_tribune(d)
	add_child(_mesh(d, Kermis3D.verf()))
	_losse_delen()
	_maak_confetti()


func _process(dt: float) -> void:
	if spel == null or spel.speler_pos().distance_to(Hondenshow.MIDDEN) > 150.0:
		return
	var o := spel.optreden
	var nu := Time.get_ticks_msec() * 0.001
	var bezig := o.fase == Optreden.Fase.PARCOURS or o.fase == Optreden.Fase.NAAR_PODIUM
	for i in 2:                                    # een gemiste horde: de lat valt
		var om := bezig and o.proeven.any(func(p): return p.soort == Optreden.Proef.HORDE and p.get("mis", false) and absf(p.s - HORDES[i][0]) < 0.1)
		var y: float = 0.06 if om else HORDES[i][1]
		_latten[i].position.y = move_toward(_latten[i].position.y, y, dt * 4.0)
		_latten[i].rotation.y = move_toward(_latten[i].rotation.y, 0.5 if om else 0.0, dt * 4.0)
	_wip.rotation.z = atan(-o.wip * 0.25)
	_vlammen.scale = Vector3.ONE * (1.0 + sin(nu * 17.0) * 0.05)
	_vlammen.rotation.x = sin(nu * 11.0) * 0.12
	for i in 2:
		var s: float = [35.5, 72.5][i]
		_lekkers[i].visible = o.bezig() and o.stuurt() and (i == 1 or o.klasse.kat) and not (o.s > s and o.proeven.any(func(p): return absf(p.s - s) < 0.1 and p.get("mis", false)))
	var r := o.ring()
	_ring.visible = r != Vector2.INF
	if _ring.visible:
		_ring.position = Vector3(r.x, 0.09, r.y)
		var raak := o.raak()
		_ring_kleur.albedo_color = Color(0.2, 1.0, 0.3) if raak else Color(1.0, 0.95, 0.4)
		_ring.scale = Vector3.ONE * (1.25 if raak else 1.0 + clampf((r - Hondenshow.op(o.s)).length() - 1.0, 0.0, 6.0) * 0.12)
	for i in 3:
		var toon := i < o.getoond and i < o.cijfers.size() and (o.fase == Optreden.Fase.JURY or o.uitgaan > 0.0)
		_borden[i].visible = toon
		if toon:
			_bord_tekst[i].text = Optreden.komma(o.cijfers[i])
	_confetti.emitting = o.uitgaan > 0.0


func _mesh(d: Array, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	return mi


static func _p(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, h, p.y)


func _hek(d: Array) -> void:
	for h: Array in Hondenshow.hekken():
		var a: Vector2 = h[0]
		var b: Vector2 = h[1]
		var n := maxi(1, roundi(a.distance_to(b) / 2.0))
		for i in n + 1:
			d.append([_p(a.lerp(b, float(i) / n), 0.5), Vector3(0.14, 1.0, 0.14), Hondenshow.WIT])
		for y: float in [0.4, 0.8]:
			d.append([_p((a + b) * 0.5, y), Vector3(absf(b.x - a.x) + 0.08, 0.12, absf(b.y - a.y) + 0.08), Hondenshow.WIT])
		for i in n:                                # vlaggetjes langs het hek
			d.append([_p(a.lerp(b, (i + 0.5) / n), 0.98), Vector3(0.3, 0.26, 0.05) if absf(b.x - a.x) > 1.0 else Vector3(0.05, 0.26, 0.3), [Hondenshow.PAARS, Hondenshow.GOUD, Hondenshow.ROOD, Hondenshow.BLAUW][i % 4]])


func _poort(d: Array) -> void:
	var p := Hondenshow.POORT
	var half := Hondenshow.POORT_BREED * 0.5
	for kant: float in [-1.0, 1.0]:
		d.append([_p(p + Vector2(kant * half, 0), 2.0), Vector3(0.4, 4.0, 0.4), Hondenshow.PAARS])
	d.append([_p(p, 4.3), Vector3(6.4, 1.2, 0.35), Hondenshow.PAARS])
	d.append([_p(p, 4.96), Vector3(6.7, 0.14, 0.5), Hondenshow.GOUD])
	_bot(d, _p(p, 5.75), 1.0, Hondenshow.GOUD)
	_label("HONDENSHOW", _p(p, 4.45) + Vector3(0, 0, 0.19), 0.72, Hondenshow.GOUD)
	_label("DE GOUDEN BOT", _p(p, 3.94) + Vector3(0, 0, 0.19), 0.36, Hondenshow.WIT)
	_label("DAG! NEEM JE DROL MEE", _p(p, 4.3) + Vector3(0, 0, -0.19), 0.42, Hondenshow.GOUD).rotation.y = PI


## Een liggend bot, met vier knobbels.
func _bot(d: Array, m: Vector3, maat: float, kleur: Color) -> void:
	d.append([m, Vector3(2.0, 0.34, 0.34) * maat, kleur])
	for x: float in [-1.0, 1.0]:
		for y: float in [-0.24, 0.24]:
			d.append([m + Vector3(x * 1.05, y, 0) * maat, Vector3(0.52, 0.46, 0.42) * maat, kleur.lightened(0.12)])


func _parcours(d: Array) -> void:
	for h: Array in HORDES:                        # twee palen met gekleurde vleugels
		var p := Hondenshow.op(h[0])
		for kant: float in [-1.0, 1.0]:
			d.append([_p(p + Vector2(0, kant * 0.95), 0.65), Vector3(0.14, 1.3, 0.14), Hondenshow.WIT])
			d.append([_p(p + Vector2(0, kant * 1.4), 0.45), Vector3(0.08, 0.7, 0.8), Hondenshow.BLAUW if h[1] < 0.7 else Hondenshow.ROOD])
			d.append([_p(p + Vector2(0, kant * 1.4), 0.45), Vector3(0.1, 0.16, 0.8), Hondenshow.WIT])
	for i in 2:
		var p := Hondenshow.op(HOEPELS[i])
		var n := 14
		for k in n:
			var a := k * TAU / n
			d.append([_p(p, HOEPEL_HOOG) + Vector3(0, sin(a), cos(a)) * 0.82, Vector3(0.14, 0.4, 0.13), ([Hondenshow.ROOD, Hondenshow.WIT] if i == 0 else [Color(0.25, 0.22, 0.24), Color(0.35, 0.3, 0.3)])[k % 2], Vector3(-a, 0, 0)])
		for kant: float in [-1.0, 1.0]:
			d.append([_p(p + Vector2(0, kant * 0.98), 0.75), Vector3(0.12, 1.5, 0.12), Hondenshow.WIT])
			d.append([_p(p + Vector2(0, kant * 0.98), 0.05), Vector3(1.0, 0.1, 0.16), Hondenshow.WIT])
	# De wip: alleen de voet, de plank beweegt.
	var w := Hondenshow.op(Hondenshow.WIP_S)
	for kant: float in [-0.42, 0.42]:
		d.append([_p(w + Vector2(-0.16, kant), 0.24), Vector3(0.1, 0.56, 0.1), Hondenshow.ROOD, Vector3(0, 0, -0.5)])
		d.append([_p(w + Vector2(0.16, kant), 0.24), Vector3(0.1, 0.56, 0.1), Hondenshow.ROOD, Vector3(0, 0, 0.5)])
	# De tunnel: een gestreepte buis.
	var t := Hondenshow.TUNNEL_S
	var n_t := 12
	for i in n_t:
		var p := Hondenshow.op(t.x + (i + 0.5) * (t.y - t.x) / n_t)
		var r := 0.62 if i % 2 == 0 else 0.58
		for k in 8:
			var a := k * TAU / 8.0
			d.append([_p(p, 0.62) + Vector3(0, sin(a), cos(a)) * r, Vector3((t.y - t.x) / n_t, 0.08, 0.52), Hondenshow.BLAUW if i % 2 == 0 else Hondenshow.GOUD, Vector3(PI * 0.5 - a, 0, 0)])
	# De tafel.
	var q := Hondenshow.op(Hondenshow.TAFEL_S)
	d.append([_p(q, 0.45), Vector3(1.4, 0.1, 1.2), Hondenshow.GOUD])
	for x: float in [-0.58, 0.58]:
		for z: float in [-0.48, 0.48]:
			d.append([_p(q + Vector2(x, z), 0.2), Vector3(0.1, 0.4, 0.1), Hondenshow.PAARS])
	for i in Optreden.PALEN:                       # de slalom
		var p := Hondenshow.op(82.0 + i * Optreden.PAAL_AF)
		for k in 4:
			d.append([_p(p, 0.15 + k * 0.3), Vector3(0.09, 0.3, 0.09), Hondenshow.ROOD if k % 2 == 0 else Hondenshow.WIT])
		d.append([_p(p, 0.03), Vector3(0.3, 0.06, 0.3), Color(0.25, 0.25, 0.28)])
	for i in 2:                                    # bordjes START en FINISH
		var p := Hondenshow.op([1.2, Hondenshow.LENGTE - 1.4][i]) + Vector2(0, -2.2)
		d.append([_p(p, 0.8), Vector3(0.1, 1.6, 0.1), Hondenshow.WIT])
		d.append([_p(p, 1.65), Vector3(1.5, 0.46, 0.08), Hondenshow.PAARS])
		_label(["START", "FINISH"][i], _p(p, 1.65) + Vector3(0, 0, 0.05), 0.36, Hondenshow.WIT)
	for p: Vector2 in [Vector2(-19, -15), Vector2(19, -15), Vector2(19, 5.5), Vector2(-19, -4), Vector2(4.6, 14.8)]:      # bloembakken
		d.append([_p(p, 0.25), Vector3(1.3, 0.5, 0.8), Color(0.5, 0.34, 0.2)])
		for k in 5:
			d.append([_p(p + Vector2(k * 0.24 - 0.48, (k % 2) * 0.3 - 0.15), 0.6), Vector3(0.2, 0.26, 0.2), [Hondenshow.ROOD, Hondenshow.GOUD, Hondenshow.WIT][k % 3]])


func _podium(d: Array) -> void:
	var r := Hondenshow.PODIUM
	var m := r.get_center()
	d.append([_p(m, Hondenshow.PODIUM_HOOG * 0.5), Vector3(r.size.x, Hondenshow.PODIUM_HOOG, r.size.y), Hondenshow.PAARS])
	d.append([_p(m, Hondenshow.PODIUM_HOOG - 0.02), Vector3(r.size.x - 0.5, 0.07, r.size.y - 0.5), Color(0.8, 0.16, 0.24)])
	d.append([_p(m, Hondenshow.PODIUM_HOOG), Vector3(1.7, 0.05, 1.7), Hondenshow.GOUD, Vector3(0, PI * 0.25, 0)])
	var t := Hondenshow.JURYTAFEL
	d.append([_p(t.get_center(), 0.4), Vector3(t.size.x, 0.8, t.size.y), Color(0.95, 0.94, 0.9)])
	d.append([_p(t.get_center(), 0.82), Vector3(t.size.x + 0.15, 0.08, t.size.y + 0.15), Color(0.42, 0.26, 0.15)])
	_label("JURY", _p(Vector2(t.position.x - 0.02, m.y), 0.45), 0.5, Hondenshow.PAARS).rotation.y = -PI * 0.5
	for j: Vector2 in Hondenshow.JURY:
		d.append([_p(Vector2(t.position.x + 0.5, j.y + 0.5), 0.95), Vector3(0.12, 0.2, 0.12), Color(0.6, 0.85, 1.0)])
	var o := Hondenshow.OMROEPER + Vector2(-0.6, 0)
	d.append([_p(o, 0.65), Vector3(0.05, 1.3, 0.05), Color(0.2, 0.2, 0.22)])
	d.append([_p(o, 1.36), Vector3(0.12, 0.16, 0.12), Color(0.1, 0.1, 0.12)])


## Drie treden vol publiek. Sommige mensen hebben hun hond meegenomen.
func _tribune(d: Array) -> void:
	var t := Hondenshow.TRIBUNE
	for i in 3:
		var top := 0.4 * (i + 1)
		var z := t.position.y + 0.65 + i * 1.3
		d.append([Vector3(t.get_center().x, top * 0.5, z + 0.05), Vector3(t.size.x, top, 1.3 if i < 2 else 1.4), [Color(0.72, 0.52, 0.32), Color(0.66, 0.47, 0.28)][i % 2]])
		for k in 9:
			var gok := (k * 7 + i * 5) % 10
			if gok == 3 or gok == 7:
				continue
			var p := Vector3(t.position.x + 0.9 + k * 1.28, top, z + 0.15)
			var shirt := Color.from_hsv(fmod(k * 0.381 + i * 0.23, 1.0), 0.6, 0.88)
			var huid: Color = Voetganger.HUIDEN[(k + i * 2) % 5]
			d.append([p + Vector3(0, 0.1, -0.25), Vector3(0.36, 0.2, 0.55), Color(0.25, 0.3, 0.45)])
			d.append([p + Vector3(0, 0.45, 0), Vector3(0.44, 0.56, 0.28), shirt])
			d.append([p + Vector3(0, 0.88, 0), Vector3(0.26, 0.28, 0.26), huid])
			d.append([p + Vector3(0, 1.04, 0.03), Vector3(0.3, 0.1, 0.3), Voetganger.HAREN[(k * 3 + i) % 7]])
	d.append([_p(Vector2(t.get_center().x, t.position.y - 0.02), 0.2), Vector3(t.size.x, 0.38, 0.05), Hondenshow.PAARS])
	_label("HUP HONDJE HUP!", _p(Vector2(t.get_center().x, t.position.y - 0.06), 0.2), 0.32, Hondenshow.GOUD).rotation.y = PI


func _losse_delen() -> void:
	for i in 2:
		var l := []
		for k in 6:
			l.append([Vector3(0, 0, -0.75 + k * 0.3), Vector3(0.09, 0.09, 0.3), (Hondenshow.BLAUW if i == 0 else Hondenshow.ROOD) if k % 2 == 0 else Hondenshow.WIT])
		var lat := _mesh(l, Kermis3D.verf())
		lat.position = _p(Hondenshow.op(HORDES[i][0]), HORDES[i][1])
		add_child(lat)
		_latten.append(lat)
	_wip = _mesh([[Vector3(0, -0.04, 0), Vector3(4.1, 0.08, 0.6), Hondenshow.GOUD], [Vector3(-1.6, -0.03, 0), Vector3(0.8, 0.08, 0.61), Hondenshow.BLAUW], [Vector3(1.6, -0.03, 0), Vector3(0.8, 0.08, 0.61), Hondenshow.BLAUW]], Kermis3D.verf())
	_wip.position = _p(Hondenshow.op(Hondenshow.WIP_S), 0.55)
	add_child(_wip)
	var fel := StandardMaterial3D.new()
	fel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fel.vertex_color_use_as_albedo = true
	fel.vertex_color_is_srgb = true
	var v := []
	for k in 16:
		var a := k * TAU / 16.0 + 0.1
		v.append([Vector3(0, sin(a), cos(a)) * (0.92 + (k % 2) * 0.05), Vector3(0.16, 0.24, 0.14), Color(1.0, 0.55, 0.1) if k % 2 == 0 else Color(1.0, 0.85, 0.25), Vector3(0.7 - a, 0, 0)])
	_vlammen = _mesh(v, fel)
	_vlammen.position = _p(Hondenshow.op(HOEPELS[1]), HOEPEL_HOOG)
	add_child(_vlammen)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.8
	ring.rings = 24
	ring.ring_segments = 4
	_ring_kleur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring = MeshInstance3D.new()
	_ring.mesh = ring
	_ring.material_override = _ring_kleur
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	var broodje := Color(0.85, 0.58, 0.28)
	var lijsten := [[[Vector3(0, 0.08, 0), Vector3(0.44, 0.12, 0.44), broodje], [Vector3(0, 0.17, 0), Vector3(0.5, 0.07, 0.5), Color(0.35, 0.18, 0.1)], [Vector3(0, 0.22, 0), Vector3(0.54, 0.04, 0.54), Color(0.35, 0.75, 0.25)], [Vector3(0, 0.31, 0), Vector3(0.42, 0.16, 0.42), broodje.lightened(0.1)]],
		[[Vector3(0, 0.05, 0), Vector3(0.6, 0.03, 0.6), Color.WHITE], [Vector3(0, 0.13, 0), Vector3(0.16, 0.14, 0.62), Color(0.75, 0.25, 0.15)], [Vector3(0, 0.2, 0), Vector3(0.05, 0.03, 0.5), Hondenshow.GOUD]]]
	for i in 2:
		var l := _mesh(lijsten[i], Kermis3D.verf())
		var s: float = [35.5, 72.5][i]
		l.position = _p(Hondenshow.op(s) + Vector2.from_angle(Hondenshow.richting(s) + PI * 0.5) * 0.75, 0.0)
		l.scale = Vector3.ONE * 1.3
		l.visible = false
		add_child(l)
		_lekkers.append(l)
	for i in 3:                                    # de cijfers van de jury
		var n := Node3D.new()
		n.position = _p(Hondenshow.JURY[i] + Vector2(-0.9, 0), 2.65)
		n.add_child(_mesh([[Vector3.ZERO, Vector3(0.08, 0.95, 1.5), Hondenshow.WIT], [Vector3(0.03, 0, 0), Vector3(0.08, 1.07, 1.62), Hondenshow.PAARS], [Vector3(0.03, -0.9, 0), Vector3(0.06, 0.9, 0.08), Color(0.5, 0.34, 0.2)]], Kermis3D.verf()))
		var l := _label("", Vector3(-0.06, 0, 0), 0.72, Color(0.12, 0.1, 0.2))
		l.outline_size = 0
		l.rotation.y = -PI * 0.5
		l.reparent(n, false)
		n.visible = false
		add_child(n)
		_borden.append(n)
		_bord_tekst.append(l)


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 80
	l.outline_size = 12
	l.pixel_size = groot / 80.0
	l.modulate = kleur
	l.outline_modulate = Color(0.16, 0.05, 0.2) if kleur != Hondenshow.PAARS else Color(0, 0, 0, 0)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 130.0
	add_child(l)
	return l


## Het pad van de weg naar de poort volgt de grond.
func _pad(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Hondenshow.TEGELS)
	st.set_uv2(Vector2.ZERO)
	var r := Hondenshow.PAD
	for i in roundi(r.size.x):
		for j in roundi(r.size.y):
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := r.position + Vector2(i, j) + k
				var w := Hondenshow.plek(p)
				st.add_vertex(Vector3(p.x, spel.terrein.bereken(w.x, w.y) - Hondenshow.VLOER + 0.06, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _maak_confetti() -> void:
	var m := BoxMesh.new()
	m.size = Vector3(0.1, 0.02, 0.07)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	_confetti.mesh = m
	_confetti.amount = 80
	_confetti.lifetime = 4.0
	_confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_confetti.emission_box_extents = Vector3(5.0, 0.3, 4.0)
	_confetti.direction = Vector3.DOWN
	_confetti.initial_velocity_min = 0.4
	_confetti.initial_velocity_max = 1.3
	_confetti.gravity = Vector3(0, -0.6, 0)
	_confetti.particle_flag_rotate_y = true
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	g.colors = PackedColorArray([Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.3, 0.6, 1), Color(0.8, 0.4, 0.9)])
	_confetti.color_initial_ramp = g
	_confetti.position = _p(Hondenshow.PODIUM.get_center() - Vector2(1.5, 0), 5.5)
	_confetti.emitting = false
	add_child(_confetti)
