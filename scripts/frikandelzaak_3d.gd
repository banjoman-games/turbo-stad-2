class_name Frikandelzaak3D
extends Node3D
## De Frikandellenroof in 3D: sausplassen, teruggevonden dozen en tekens boven de verdachten. De rest tekent Hondenschool3D
## (geurspoor, helm) en Voetgangers3D. Alles wordt pas gemaakt bij de eerste keer.

var spel: Spel
var _plassen: Array[MeshInstance3D] = []
var _verf: Array[StandardMaterial3D] = []
var _dozen: Array[MeshInstance3D] = []
var _tekens: Array[Label3D] = []


func start(s: Spel) -> void:
	spel = s


func _maak() -> void:
	var rond := CylinderMesh.new()
	rond.top_radius = 1.0
	rond.bottom_radius = 1.0
	rond.height = 0.05
	rond.radial_segments = 12
	rond.rings = 0
	for i in 8:
		var mi := MeshInstance3D.new()
		var v := StandardMaterial3D.new()
		v.roughness = 0.25
		mi.mesh = rond
		mi.material_override = v
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_plassen.append(mi)
		_verf.append(v)
	var d := [[Vector3(0, 0.22, 0), Vector3(0.7, 0.44, 0.5), Color(0.95, 0.93, 0.88)], [Vector3(0, 0.3, 0), Vector3(0.72, 0.1, 0.52), Color(0.85, 0.15, 0.12)]]
	for i in 5:                                    # frikandellen steken eruit
		d.append([Vector3(i * 0.13 - 0.26, 0.55, (i % 2) * 0.16 - 0.08), Vector3(0.1, 0.42, 0.1), Color(0.45, 0.24, 0.12), Vector3(0.15 * (i % 3 - 1), 0, 0.12 * (i - 2))])
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = Kermis3D.blokken(d)
		mi.material_override = Kermis3D.verf()
		add_child(mi)
		_dozen.append(mi)
	for i in 5:
		var l := Label3D.new()
		l.font_size = 96
		l.pixel_size = 0.007
		l.outline_size = 22
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(l)
		_tekens.append(l)


func _process(_dt: float) -> void:
	if spel == null:
		return
	var z := spel.hondenles.zaak
	var nu := z.bezig()
	if _plassen.is_empty():
		if not nu:
			return
		_maak()
	visible = nu
	if not nu:
		return
	for i in _plassen.size():
		_plassen[i].visible = i < z.plassen.size()
		if _plassen[i].visible:
			var q := z.plassen[i]
			_plassen[i].position = Vector3(q.pos.x, q.hoogte + 0.05, q.pos.y)
			_plassen[i].scale = Vector3(1, 1, 0.8) * clampf(q.tijd * 4.0, 0.1, 1.0)
			_verf[i].albedo_color = q.kleur
	for i in 3:
		_dozen[i].visible = i < z.dozen.size()
		if _dozen[i].visible:
			_dozen[i].position = Vector3(z.dozen[i].pos.x, z.dozen[i].hoogte, z.dozen[i].pos.y)
	var wip := absf(sin(Time.get_ticks_msec() * 0.005)) * 0.15
	for i in _tekens.size():
		var l := _tekens[i]
		var v: Voetganger = null
		if z.deel == Frikandelzaak.Deel.RIJ and i < z.rij.size():
			v = z.rij[i]
			l.text = "✗" if z.geroken[i] else "?"
			l.modulate = Color(0.75, 0.75, 0.75) if z.geroken[i] else Color(1.0, 0.85, 0.3)
		elif i == 0 and z.rover:
			v = z.rover
			l.text = "!"
			l.modulate = Color(1.0, 0.3, 0.2)
		l.visible = v != null
		if v:
			l.position = Vector3(v.pos.x, v.hoogte + 2.35 + wip, v.pos.y)
