class_name Skipiste3D
extends Node3D
## De skipiste in 3D. Wat stilstaat is één mesh; de stoeltjes van de lift en de sneeuwballen zijn MultiMeshes. Los zijn
## Oma Rollator, de sneeuwbal waar jij in zit en de sneeuwpoppen. Plekken: x, hoogte boven zee, y in eigen meters.

const ZIE := 420.0
const PLOFJES := 6

var spel: Spel
var _stoelen := MultiMeshInstance3D.new()
var _gasten := MultiMeshInstance3D.new()
var _ballen := MultiMeshInstance3D.new()
var _bol := Node3D.new()
var _oma_pop := Poppetje.new()
var _oma := Poppetje3D.new()
var _poppen: Array[MeshInstance3D] = []
var _plof: Array[CPUParticles3D] = []
var _plof_nr := 0
var _stuif: CPUParticles3D


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Skipiste.O.x, 0.0, Skipiste.O.y)
	_piste()
	var d := []
	_lift(d)
	_plein(d)
	_borden(d)
	add_child(_mesh(d))
	_stoeltjes()
	_losse_delen()


func _mesh(d: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ZIE
	return mi


## Een balk van a naar b.
static func _balk(a: Vector3, b: Vector3, dik: float, kleur: Color) -> Array:
	var r := (b - a).normalized()
	return [(a + b) * 0.5, Vector3(a.distance_to(b), dik, dik), kleur, Vector3(0, -atan2(r.z, r.x), asin(r.y))]


## De geprepareerde sneeuw: een glad lint met lichte en donkere banen, en strepen bij start en finish.
func _piste() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_uv2(Vector2.ZERO)
	var n := int(Skipiste.lengte)
	var nx := 14
	var rij := func(i: int) -> Array:
		var uit := []
		for k in nx + 1:
			var kant := (float(k) / nx * 2.0 - 1.0) * Skipiste.HALF
			var q := Skipiste.op(i, kant)
			var w := Skipiste.plek(q)
			uit.append(Vector3(q.x, spel.terrein.bereken(w.x, w.y) + 0.06, q.y))
		return uit
	var oud: Array = rij.call(0)
	var eind := roundi(Skien.eind())
	for i in range(1, n + 1):
		var nieuw: Array = rij.call(i)
		for k in nx:
			var kleur := Skipiste.SNEEUW.darkened(0.05 if (k + i / 3) % 2 == 0 else 0.0)
			if i == 3 or i == eind:
				kleur = Skipiste.ROOD
			elif i == eind + 1:
				kleur = Color(0.1, 0.1, 0.12) if k % 2 == 0 else Color.WHITE
			elif i == eind + 2:
				kleur = Color(0.1, 0.1, 0.12) if k % 2 == 1 else Color.WHITE
			for x: float in Skipiste.SCHANSEN:
				if i > x and i <= x + Skipiste.SCHANS_LANG and absf((k + 0.5) / nx * 2.0 - 1.0) * Skipiste.HALF < Skipiste.SCHANS_HALF:
					kleur = Skipiste.BLAUW if (i - int(x)) % 3 == 0 else Color(0.6, 0.78, 1.0)
			st.set_color(kleur)
			for p: Vector3 in [oud[k], nieuw[k], nieuw[k + 1], oud[k], nieuw[k + 1], oud[k + 1]]:
				st.add_vertex(p)
		oud = nieuw
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var baan := Vliegveld3D.maak_baan([[Rect2(0, 0, 1, 1), Color.WHITE, 1]])      # alleen voor het materiaal
	mi.material_override = baan.mesh.surface_get_material(0)
	baan.free()
	mi.visibility_range_end = ZIE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _grond(q: Vector2) -> float:
	var w := Skipiste.plek(q)
	return spel.terrein.bereken(w.x, w.y)


func _lift(d: Array) -> void:
	var a := Skipiste.LIFT_A
	var b := Skipiste.LIFT_B
	var voor := Vector2(b.x - a.x, b.z - a.z).normalized()
	var opzij := -voor.orthogonal() * Skipiste.LIFT_OPZIJ
	var o3 := Vector3(opzij.x, 0, opzij.y)
	var staal := Color(0.55, 0.58, 0.63)
	for k: float in [-1.0, 1.0]:
		for i in 28:
			d.append(_balk(Skipiste.lift_op(i / 28.0) + o3 * k + Vector3(0, Skipiste.KABEL, 0), Skipiste.lift_op((i + 1) / 28.0) + o3 * k + Vector3(0, Skipiste.KABEL, 0), 0.07, Color(0.15, 0.15, 0.18)))
	for p in Skipiste.palen():
		var g := minf(p.y, _grond(Vector2(p.x, p.z)))
		var top := p.y + Skipiste.KABEL + 0.5
		d.append([Vector3(p.x, (g - 1.0 + top) * 0.5, p.z), Vector3(0.5, top - g + 1.0, 0.5), staal])
		d.append(_balk(Vector3(p.x, top - 0.2, p.z) - o3 * 1.25, Vector3(p.x, top - 0.2, p.z) + o3 * 1.25, 0.3, Skipiste.BLAUW))
	for q: Vector3 in [a, b]:                          # het grote wiel aan beide kanten
		for k in 10:
			var h := k * TAU / 10.0
			d.append([q + Vector3(cos(h) * 1.65, Skipiste.KABEL, sin(h) * 1.65), Vector3(1.1, 0.24, 0.2), Skipiste.ROOD, Vector3(0, -h - PI * 0.5, 0)])
	for q: Vector3 in [Vector3(a.x - 2.6, Skipiste.VLOER, a.z + 2.3), Vector3(b.x + 2.4, Skipiste.TOP.y, b.z - 2.6)]:
		d.append([q + Vector3(0, 1.2, 0), Vector3(2.4, 2.4, 2.4), Skipiste.HOUT.lightened(0.1)])
		d.append([q + Vector3(0, 2.6, 0), Vector3(3.0, 0.5, 3.0), Color(0.96, 0.98, 1.0)])
		d.append([q + Vector3(0, 1.5, 1.22), Vector3(1.3, 0.8, 0.06), Color(0.5, 0.72, 0.9)])


func _plein(d: Array) -> void:
	var v := Skipiste.VLOER
	var h := Skipiste.HUT
	var m := h.get_center()
	for i in 6:                                        # de hut van de chocolademelk, met een dik pak sneeuw
		d.append([Vector3(m.x, v + 0.2 + i * 0.42, m.y), Vector3(h.size.x + (i % 2) * 0.14, 0.4, h.size.y + (i % 2) * 0.14), Skipiste.HOUT.lightened((i % 2) * 0.1)])
	d.append([Vector3(m.x, v + 1.6, h.position.y - 0.08), Vector3(3.0, 1.1, 0.14), Color(0.16, 0.1, 0.08)])
	d.append([Vector3(m.x, v + 1.0, h.position.y - 0.3), Vector3(3.4, 0.12, 0.6), Skipiste.HOUT.lightened(0.3)])
	for k: float in [-1.0, 1.0]:
		d.append([Vector3(m.x, v + 3.05, m.y + k * 1.0), Vector3(h.size.x + 0.9, 0.34, 2.4), Color(0.96, 0.98, 1.0), Vector3(k * 0.5, 0, 0)])
	for x: float in [-1.1, 0.0, 1.1]:                 # bekers op de toonbank
		d.append([Vector3(m.x + x, v + 1.16, h.position.y - 0.3), Vector3(0.18, 0.22, 0.18), Skipiste.ROOD])
		d.append([Vector3(m.x + x, v + 1.3, h.position.y - 0.3), Vector3(0.16, 0.08, 0.16), Color.WHITE])
	_label("WARME CHOCO", Vector3(m.x, v + 2.42, h.position.y - 0.16), 0.5, Color(1.0, 0.9, 0.6), PI)
	for w: Array in Skipiste.MUREN:                    # muren van sneeuwblokken
		var p: Vector2 = w[0]
		var maat: Vector2 = w[1]
		for r in 3:
			var n := 4 if r % 2 == 0 else 3
			for k in n:
				d.append([Vector3(p.x + (k - (n - 1) * 0.5) * maat.x / 4.0, v + 0.18 + r * 0.35, p.y), Vector3(maat.x / 4.0 - 0.04, 0.33, maat.y - r * 0.08), Color(0.84, 0.91, 0.98).lightened(((k + r) % 3) * 0.2)])
	var r := Skipiste.VELD
	for q: Vector2 in [r.position, r.end, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y)]:
		d.append([Vector3(q.x, v + 1.3, q.y), Vector3(0.12, 2.6, 0.12), Skipiste.HOUT])
		d.append([Vector3(q.x + 0.5, v + 2.3, q.y), Vector3(0.9, 0.55, 0.05), Color(0.25, 0.75, 0.95)])
	for k in 12:                                       # de streep waar je niet overheen mag
		d.append([Vector3(r.position.x + 1.5 + k * 2.8, v + 0.03, Skipiste.STREEP - 0.5), Vector3(1.6, 0.06, 0.16), Skipiste.BLAUW])
	d.append([Vector3(-41, v + 2.6, -45.0), Vector3(8.0, 1.1, 0.16), Skipiste.HOUT.lightened(0.12)])
	for x: float in [-44.6, -37.4]:
		d.append([Vector3(x, v + 1.3, -45.0), Vector3(0.2, 2.8, 0.2), Skipiste.HOUT])
	_label("DE IJSBENDE", Vector3(-41, v + 2.62, -44.9), 0.75, Color(0.75, 0.95, 1.0))


func _borden(d: Array) -> void:
	var v := Skipiste.VLOER
	d.append([Vector3(-13.5, v + 1.9, -37.5), Vector3(5.6, 1.5, 0.14), Skipiste.BLAUW])
	for x: float in [-15.9, -11.1]:
		d.append([Vector3(x, v + 1.0, -37.6), Vector3(0.16, 2.2, 0.16), Skipiste.HOUT])
	_label("DE BLAUWE BIL", Vector3(-13.5, v + 2.15, -37.42), 0.62, Color.WHITE)
	_label("skipiste voor durfals", Vector3(-13.5, v + 1.6, -37.42), 0.36, Color(1.0, 0.95, 0.6))
	for s: float in [2.0, Skien.eind()]:               # de boog bij de start en de finish
		var a := Skipiste.op(s, -Skipiste.HALF)
		var b := Skipiste.op(s, Skipiste.HALF)
		var h := Skipiste.hoog(s)
		var kleur := Skipiste.BLAUW if s < 10.0 else Skipiste.ROOD
		for q: Vector2 in [a, b]:
			d.append([Vector3(q.x, h + 2.0, q.y), Vector3(0.35, 5.0, 0.35), kleur])
		var m := (a + b) * 0.5
		var draai := -(b - a).angle()
		d.append([Vector3(m.x, h + 4.2, m.y), Vector3(a.distance_to(b), 1.1, 0.25), kleur, Vector3(0, draai, 0)])
		var naar := Vector2.from_angle(Skipiste.richting(s)) * -0.16
		_label("START" if s < 10.0 else "FINISH", Vector3(m.x + naar.x, h + 4.2, m.y + naar.y), 0.95, Color.WHITE, -Skipiste.richting(s) - PI * 0.5)
	var nr := 0
	for p in Skipiste.poortjes():
		var kleur := Skipiste.ROOD if nr % 2 == 0 else Skipiste.BLAUW
		nr += 1
		for k: float in [-1.0, 1.0]:
			var q := Skipiste.op(p.x, p.y + k * Skien.POORT_HALF)
			var g := _grond(q)
			var draai := -Skipiste.richting(p.x) - PI * 0.5
			d.append([Vector3(q.x, g + 0.9, q.y), Vector3(0.09, 2.0, 0.09), kleur])
			var naar := Vector2.from_angle(Skipiste.richting(p.x) + PI * 0.5) * -0.45 * k
			d.append([Vector3(q.x + naar.x, g + 1.45, q.y + naar.y), Vector3(0.85, 0.7, 0.05), kleur, Vector3(0, draai, 0)])
	var s := 6.0
	while s < Skien.eind() - 6.0:                     # stokken langs de rand
		for k: float in [-1.0, 1.0]:
			var q := Skipiste.op(s, k * (Skipiste.HALF + 0.6))
			d.append([Vector3(q.x, _grond(q) + 0.5, q.y), Vector3(0.1, 1.3, 0.1), Color(1.0, 0.5, 0.1)])
		s += 9.0


func _stoeltjes() -> void:
	var d := [[Vector3(0, 0, 0), Vector3(0.5, 0.08, 1.5), Color(0.16, 0.17, 0.2)], [Vector3(-0.25, 0.35, 0), Vector3(0.08, 0.6, 1.5), Skipiste.ROOD],
		[Vector3(-0.3, 1.5, 0), Vector3(0.08, 3.0, 0.08), Color(0.6, 0.62, 0.66)], [Vector3(-0.15, 3.0, 0), Vector3(0.35, 0.08, 0.08), Color(0.6, 0.62, 0.66)],
		[Vector3(0.0, 4.2, 0), Vector3(0.08, 2.4, 0.08), Color(0.6, 0.62, 0.66)], [Vector3(0.32, 0.3, 0), Vector3(0.05, 0.05, 1.5), Color(0.9, 0.75, 0.2)]]
	var g := [[Vector3(0, 0.4, 0.3), Vector3(0.28, 0.6, 0.42), Color(0.25, 0.6, 0.85)], [Vector3(0.02, 0.88, 0.3), Vector3(0.27, 0.28, 0.27), Color(0.93, 0.75, 0.6)], [Vector3(0.0, 1.06, 0.3), Vector3(0.3, 0.16, 0.3), Skipiste.ROOD],
		[Vector3(0.25, 0.1, 0.3), Vector3(0.5, 0.16, 0.32), Color(0.2, 0.22, 0.35)], [Vector3(0.5, -0.2, 0.3), Vector3(0.16, 0.55, 0.32), Color(0.2, 0.22, 0.35)], [Vector3(0.55, -0.5, 0.3), Vector3(1.6, 0.05, 0.3), Color(0.95, 0.8, 0.2)]]
	var veel := [[_stoelen, d, Skipiste.STOELEN], [_gasten, g, Skipiste.STOELEN / 2]]
	for q: Array in veel:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Kermis3D.blokken(q[1])
		mm.instance_count = q[2]
		q[0].multimesh = mm
		q[0].material_override = Kermis3D.verf()
		q[0].custom_aabb = AABB(Vector3(-20, 0, -150), Vector3(140, 90, 130))
		add_child(q[0])


func _losse_delen() -> void:
	var wit := StandardMaterial3D.new()
	wit.albedo_color = Color(0.97, 0.98, 1.0)
	var bol := SphereMesh.new()
	bol.radius = 0.13
	bol.height = 0.26
	bol.radial_segments = 8
	bol.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bol
	mm.instance_count = 32
	mm.visible_instance_count = 0
	_ballen.multimesh = mm
	_ballen.material_override = wit
	_ballen.custom_aabb = AABB(Vector3(-80, 0, -70), Vector3(80, 30, 80))
	add_child(_ballen)
	# De grote sneeuwbal: een bol waar je ski's en handen nog uitsteken.
	var groot := SphereMesh.new()
	groot.radius = 1.0
	groot.height = 2.0
	groot.radial_segments = 14
	groot.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = groot
	mi.material_override = wit
	_bol.add_child(mi)
	_bol.add_child(_mesh([[Vector3(0.95, 0.2, 0.2), Vector3(0.9, 0.05, 0.12), Skipiste.ROOD], [Vector3(0.8, 0.65, -0.2), Vector3(0.9, 0.05, 0.12), Skipiste.ROOD, Vector3(0, 0, 0.6)],
		[Vector3(-0.9, 0.3, 0.3), Vector3(0.5, 0.14, 0.14), Color(0.93, 0.73, 0.58)], [Vector3(-0.6, -0.8, -0.2), Vector3(0.14, 0.6, 0.14), Color(0.93, 0.73, 0.58)], [Vector3(0.1, 0.2, 0.98), Vector3(0.3, 0.3, 0.2), Color(0.35, 0.2, 0.1)]]))
	_bol.visible = false
	add_child(_bol)
	_oma_pop.naam = "Oma Rollator"
	_oma_pop.haar = Color(0.85, 0.85, 0.88)
	_oma_pop.shirt = Color(0.6, 0.3, 0.7)
	_oma_pop.broek = Color(0.45, 0.4, 0.5)
	_oma_pop.kapsel = 3
	_oma_pop.extra = "bril"
	_oma_pop.skiet = true
	_oma_pop.vorm = Vector3(1.0, 0.9, 1.0)
	_oma.top_level = true
	add_child(_oma)
	_oma.start(_oma_pop)
	var grijs := Color(0.7, 0.72, 0.76)
	_oma.add_child(_mesh([[Vector3(0.55, 0.45, -0.28), Vector3(0.05, 0.9, 0.05), grijs], [Vector3(0.55, 0.45, 0.28), Vector3(0.05, 0.9, 0.05), grijs], [Vector3(0.5, 0.92, 0), Vector3(0.06, 0.06, 0.62), Color(0.15, 0.15, 0.17)],
		[Vector3(0.62, 0.5, 0), Vector3(0.3, 0.26, 0.5), Color(0.8, 0.3, 0.3)], [Vector3(0.6, 0.05, -0.28), Vector3(1.1, 0.05, 0.1), Skipiste.BLAUW], [Vector3(0.6, 0.05, 0.28), Vector3(1.1, 0.05, 0.1), Skipiste.BLAUW]]))
	_oma.visible = false
	for i in 6:                                        # vijf van de IJsbende, en jij
		var p := _mesh([[Vector3(0, 0.45, 0), Vector3(0.95, 0.9, 0.95), Color(0.95, 0.97, 1.0)], [Vector3(0, 1.15, 0), Vector3(0.72, 0.62, 0.72), Color(0.97, 0.98, 1.0)], [Vector3(0, 1.68, 0), Vector3(0.5, 0.48, 0.5), Color(0.95, 0.97, 1.0)],
			[Vector3(0.4, 1.66, 0), Vector3(0.4, 0.1, 0.1), Color(1.0, 0.5, 0.1)], [Vector3(0.26, 1.78, -0.12), Vector3(0.05, 0.08, 0.08), Color(0.05, 0.05, 0.05)], [Vector3(0.26, 1.78, 0.12), Vector3(0.05, 0.08, 0.08), Color(0.05, 0.05, 0.05)],
			[Vector3(0, 1.42, 0), Vector3(0.62, 0.14, 0.62), Skipiste.ROOD], [Vector3(0, 1.98, 0), Vector3(0.7, 0.06, 0.7), Color(0.12, 0.12, 0.14)], [Vector3(0, 2.16, 0), Vector3(0.44, 0.34, 0.44), Color(0.12, 0.12, 0.14)],
			[Vector3(0, 1.25, 0.65), Vector3(0.06, 0.06, 0.8), Skipiste.HOUT, Vector3(-0.5, 0, 0)], [Vector3(0, 1.25, -0.65), Vector3(0.06, 0.06, 0.8), Skipiste.HOUT, Vector3(0.5, 0, 0)]])
		p.visible = false
		add_child(p)
		_poppen.append(p)
	for i in PLOFJES:
		var c := _poeder(14, 0.5, true)
		_plof.append(c)
	_stuif = _poeder(26, 0.7, false)


func _poeder(aantal: int, duur: float, een_keer: bool) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	var k := BoxMesh.new()
	k.size = Vector3.ONE * 0.09
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.97, 0.98, 1.0)
	k.material = m
	c.mesh = k
	c.amount = aantal
	c.lifetime = duur
	c.one_shot = een_keer
	c.explosiveness = 1.0 if een_keer else 0.0
	c.emitting = false
	c.local_coords = false
	c.direction = Vector3.UP
	c.spread = 75.0 if een_keer else 40.0
	c.initial_velocity_min = 1.0
	c.initial_velocity_max = 3.5
	c.gravity = Vector3(0, -7, 0)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	return c


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color, draai := 0.0) -> void:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 80
	l.outline_size = 12
	l.pixel_size = groot / 80.0
	l.modulate = kleur
	l.outline_modulate = Color(0.06, 0.1, 0.2)
	l.double_sided = false
	l.position = plek
	l.rotation.y = draai
	l.visibility_range_end = 150.0
	add_child(l)


func _process(_dt: float) -> void:
	if spel == null:
		return
	visible = spel.speler_pos().distance_to(Skipiste.plek(Vector2(40, -80))) < 480.0
	if not visible:
		_oma.visible = false
		return
	var k := spel.skien
	for i in Skipiste.STOELEN:
		var t := Skipiste.stoel(k.stoel_u(i))
		_stoelen.multimesh.set_instance_transform(i, t)
		if i % 2 == 0 and i / 2 < _gasten.multimesh.instance_count:      # in de helft zit iemand, maar nooit bij jou
			_gasten.multimesh.set_instance_transform(i / 2, t if i != k.stoel_nr and k.stoel_u(i) < Skipiste.lift_lang() else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin))
	var sp := spel.speler
	var hier := Vector3(sp.pos.x, sp.hoogte, sp.pos.y) - position
	_bol.visible = k.bal > 0.0
	if _bol.visible:
		_bol.position = hier + Vector3(0, k.bal * 0.9, 0)
		_bol.scale = Vector3.ONE * k.bal
		_bol.rotation = Vector3(0, -k.richting, 0)
		_bol.rotate_object_local(Vector3.BACK, -k.tijd * 9.0)
	var skiet := k.rit == Skien.Rit.SKI or k.rit == Skien.Rit.UIT
	_stuif.emitting = (skiet and not k.in_lucht and (absf(k.stuur) > 0.3 or k.rit == Skien.Rit.UIT) and k.v > 4.0) or k.bal > 0.0
	_stuif.position = hier + Vector3(0, 0.1, 0)
	_oma.visible = k.racet()
	if _oma.visible:
		var o := k.oma()
		var q := Skipiste.op(o.x, o.y)
		_oma_pop.pos = Skipiste.plek(q)
		_oma_pop.hoogte = spel.terrein.hoogte(_oma_pop.pos)
		_oma_pop.hoek = Skipiste.richting(o.x) + (cos(o.x * 0.165) * 0.35 if o.x > 8.0 else 0.0)
	var b := spel.sneeuwballen
	var n := mini(b.ballen.size(), 32)
	_ballen.multimesh.visible_instance_count = n
	for i in n:
		var x := b.ballen[i]
		_ballen.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x.pos.x, x.hoogte, x.pos.y) - position))
	while not b.plofjes.is_empty():
		var p: Vector3 = b.plofjes.pop_back()
		var c := _plof[_plof_nr]
		_plof_nr = (_plof_nr + 1) % PLOFJES
		c.position = Vector3(p.x, p.z, p.y) - position
		c.restart()
	for i in 6:
		var pop: bool = b.fase == Sneeuwballen.Fase.POP if i == 5 else i < b.tegen.size() and b.tegen[i].pop
		_poppen[i].visible = pop
		if pop:
			var q := Skipiste.eigen(sp.pos if i == 5 else b.tegen[i].v.pos)
			_poppen[i].position = Vector3(q.x, Skipiste.VLOER, q.y)
			_poppen[i].rotation.y = -sp.hoek if i == 5 else -PI * 0.5
