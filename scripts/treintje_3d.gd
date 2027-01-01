class_name Treintje3D
extends Node3D
## De haltes van de Hobbelslak: perron, afdakje, bord en het gele vak. De trein zelf tekent Autos3D, de mensen Voetgangers3D.

const GOUD := Color(1.0, 0.8, 0.25)
const HOUT := Color(0.52, 0.35, 0.2)
const ZIE := 220.0

var spel: Spel
var _zuil: MeshInstance3D                    ## licht boven het station waar je heen rijdt


func start(s: Spel) -> void:
	spel = s
	for st in spel.treintje.stations:
		_halte(st)
	_zuil = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.6
	c.bottom_radius = 1.6
	c.height = 60.0
	c.radial_segments = 12
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	_zuil.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.85, 0.2, 0.25)
	_zuil.material_override = m
	_zuil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_zuil.visible = false
	add_child(_zuil)


func _process(_dt: float) -> void:
	if spel == null:
		return
	var t := spel.treintje
	_zuil.visible = t.rijdt_zelf()
	if _zuil.visible:
		var p := t.stations[t.doel].pos
		_zuil.position = Vector3(p.x, spel.terrein.hoogte(p) + 28.0, p.y)


func _mesh(d: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ZIE
	add_child(mi)
	return mi


func _halte(st: Treintje.Station) -> void:
	# x = langs de weg (vooruit), z = van de weg af.
	var groen := Treintje.LETTER
	var d := [[Vector3(0, -0.3, 0.2), Vector3(9.0, 0.74, 2.2), Color(0.72, 0.66, 0.55)], [Vector3(0, 0.075, -0.84), Vector3(9.0, 0.02, 0.14), Color(0.95, 0.93, 0.88)]]
	for x: float in [-3.6, 3.6]:
		d.append([Vector3(x, 1.25, 1.0), Vector3(0.14, 2.5, 0.14), groen])
	for i in 9:                                   # gestreept dakje
		d.append([Vector3(-3.84 + i * 0.96, 2.6, 0.55), Vector3(0.96, 0.1, 2.0), groen if i % 2 == 0 else Color(0.96, 0.94, 0.88), Vector3(0.12, 0, 0)])
	d.append_array([[Vector3(0, 0.5, 1.0), Vector3(3.4, 0.1, 0.45), HOUT], [Vector3(0, 0.85, 1.2), Vector3(3.4, 0.35, 0.07), HOUT],
		[Vector3(-1.4, 0.25, 1.0), Vector3(0.12, 0.45, 0.35), groen], [Vector3(1.4, 0.25, 1.0), Vector3(0.12, 0.45, 0.35), groen],
		[Vector3(0, 3.1, 0.5), Vector3(4.6, 0.75, 0.12), groen], [Vector3(0, 3.5, 0.5), Vector3(4.7, 0.08, 0.18), GOUD], [Vector3(0, 2.72, 0.5), Vector3(4.7, 0.08, 0.18), GOUD]])
	# Op het dak een slak van blokjes.
	for k in 3:
		d.append([Vector3(-0.2, 3.95, 0.5), Vector3(1.0, 1.0, 0.5 - k * 0.02) * (1.0 - k * 0.02), [GOUD, GOUD.darkened(0.12), GOUD.darkened(0.06)][k], Vector3(0, 0, k * PI / 6.0)])
	d.append_array([[Vector3(0.1, 3.62, 0.5), Vector3(1.9, 0.24, 0.4), Color(0.55, 0.8, 0.35)], [Vector3(0.95, 3.95, 0.5), Vector3(0.3, 0.6, 0.34), Color(0.55, 0.8, 0.35)]])
	for z: float in [0.38, 0.62]:
		d.append([Vector3(1.0, 4.38, z), Vector3(0.05, 0.3, 0.05), Color(0.55, 0.8, 0.35)])
		d.append([Vector3(1.0, 4.55, z), Vector3(0.13, 0.13, 0.13), Color(0.98, 0.98, 0.98)])
	var h := _mesh(d)
	h.position = Vector3(st.perron.x, spel.terrein.hoogte(st.perron), st.perron.y)
	h.rotation.y = -st.hoek
	for kant: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "HALTE " + st.naam.to_upper()
		l.font_size = 72
		l.pixel_size = 0.0062
		l.outline_size = 0
		l.modulate = Color(1.0, 0.95, 0.75)
		l.double_sided = false
		l.position = Vector3(0, 3.1, 0.5 + kant * 0.075)
		l.rotation.y = 0.0 if kant > 0.0 else PI
		l.visibility_range_end = 120.0
		h.add_child(l)
	# Het gele vak waar de locomotief moet staan.
	var v := _mesh([[Vector3(0, 0, -1.25), Vector3(5.2, 0.03, 0.14), GOUD], [Vector3(0, 0, 1.25), Vector3(5.2, 0.03, 0.14), GOUD], [Vector3(-2.6, 0, 0), Vector3(0.14, 0.03, 2.64), GOUD], [Vector3(2.6, 0, 0), Vector3(0.14, 0.03, 2.64), GOUD]])
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := spel.terrein.normaal(st.pos)
	var voor := Vector3(cos(st.hoek), 0, sin(st.hoek))
	var x := (voor - n * voor.dot(n)).normalized()
	v.transform = Transform3D(Basis(x, n, x.cross(n)), Vector3(st.pos.x, spel.terrein.hoogte(st.pos) + 0.07, st.pos.y))
