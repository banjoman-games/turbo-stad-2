class_name Magneet3D
extends Node3D
## Alle containers (een MultiMesh, met het materiaal van de gebouwen) en de magneet aan zijn kabel.

const MEER := 6                       ## zoveel containers kunnen er tegelijk bewegen

var spel: Spel
var _stil := MultiMeshInstance3D.new()
var _los := MultiMeshInstance3D.new()
var _magneet := Node3D.new()
var _kabel := MeshInstance3D.new()
var _vak := Node3D.new()              ## het gele vak van de havendienst
var _stand := -1
var _midden := Vector2.INF


func start(s: Spel, materiaal: Material) -> void:
	spel = s
	var m := Gebouwen3D._Bouwer.new()
	var c := Gebouwen.CONTAINER
	var h := Vector2(c.x, c.y) * 0.5
	m.kist(Vector2.ZERO, h * 2.0, 0.0, 0.0, c.z, Color.WHITE)
	m.vlak([Vector3(-h.x, 0, -h.y), Vector3(-h.x, 0, h.y), Vector3(h.x, 0, h.y), Vector3(h.x, 0, -h.y)], Color(0.6, 0.6, 0.6))
	var mesh := m.mesh(materiaal)
	for mi: MultiMeshInstance3D in [_stil, _los]:
		mi.multimesh = MultiMesh.new()
		mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mi.multimesh.use_colors = true
		mi.multimesh.mesh = mesh
		mi.multimesh.instance_count = spel.magneet.bakken.size() if mi == _stil else MEER
		add_child(mi)
	var staal := StandardMaterial3D.new()
	staal.albedo_color = Color(0.2, 0.21, 0.24)
	var rood := StandardMaterial3D.new()
	rood.albedo_color = Color(0.85, 0.15, 0.12)
	for d: Array in [[1.0, 0.3, 0.15, staal], [0.8, 0.25, 0.42, rood], [0.25, 0.3, 0.65, staal]]:
		var schijf := CylinderMesh.new()
		schijf.top_radius = d[0]
		schijf.bottom_radius = d[0]
		schijf.height = d[1]
		schijf.radial_segments = 14
		schijf.rings = 1
		schijf.material = d[3]
		var mi := MeshInstance3D.new()
		mi.mesh = schijf
		mi.position.y = d[2]
		_magneet.add_child(mi)
	add_child(_magneet)
	var draad := BoxMesh.new()
	draad.size = Vector3(0.07, 1.0, 0.07)
	draad.material = staal
	_kabel.mesh = draad
	add_child(_kabel)
	var geel := StandardMaterial3D.new()
	geel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	geel.albedo_color = Color(1.0, 0.8, 0.1)
	for r: Array in [[Vector2(0, -h.y - 0.4), Vector2(c.x + 1.2, 0.35)], [Vector2(0, h.y + 0.4), Vector2(c.x + 1.2, 0.35)],
			[Vector2(-h.x - 0.4, 0), Vector2(0.35, c.y + 1.2)], [Vector2(h.x + 0.4, 0), Vector2(0.35, c.y + 1.2)]]:
		var rand := BoxMesh.new()
		rand.size = Vector3(r[1].x, 0.12, r[1].y)
		rand.material = geel
		var mi := MeshInstance3D.new()
		mi.mesh = rand
		mi.position = Vector3(r[0].x, 0.08, r[0].y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vak.add_child(mi)
	add_child(_vak)
	Instellingen.veranderd.connect(func(): _stand = -1)


func _process(_dt: float) -> void:
	if spel == null or not is_visible_in_tree():
		return
	var g := spel.magneet
	var p := spel.speler_pos()
	var vlak := spel.havendienst.vlak
	_vak.visible = not vlak.is_empty()
	if _vak.visible:
		_vak.position = Vector3(vlak.pos.x, vlak.hoogte, vlak.pos.y)
		_vak.rotation.y = -vlak.hoek
	if g.stand != _stand or p.distance_to(_midden) > 40.0:
		_stand = g.stand
		_midden = p
		var n := 0
		for b in g.bakken:
			if not g.beweegt.has(b) and b.laag.pos.distance_to(p) < Instellingen.kijkafstand + 40.0:
				_zet(_stil.multimesh, n, b.laag)
				n += 1
		_stil.multimesh.visible_instance_count = n
		_stil.visible = n > 0
		for mi: MultiMeshInstance3D in [_stil, _los]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Instellingen.schaduwen else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var los := 0
	for b in g.beweegt:
		if b.auto == null and los < MEER:             # de auto's tekent Autos3D
			_zet(_los.multimesh, los, b.laag)
			los += 1
	_los.multimesh.visible_instance_count = los
	_los.visible = los > 0
	_magneet.visible = g.kabel > 0.15
	_kabel.visible = _magneet.visible
	if _magneet.visible:
		var q := g.plek()
		_magneet.position = Vector3(q.x, g.hoogte(), q.y)
		var onder := _magneet.position + Vector3(0, 0.75, 0)
		var boven := Vector3(spel.auto.pos.x, spel.auto.hoogte + 0.6, spel.auto.pos.y)
		var langs := boven - onder
		_kabel.visible = langs.y > 0.05
		if _kabel.visible:
			_kabel.transform = Transform3D(Basis(Quaternion(Vector3.UP, langs.normalized())) * Basis.from_scale(Vector3(1, langs.length(), 1)), (onder + boven) * 0.5)


static func _zet(mm: MultiMesh, i: int, l: Gebouwen.Laag) -> void:
	mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -l.hoek) * Basis.from_scale(Vector3(1, (l.top - l.bodem) / Gebouwen.CONTAINER.z, 1)), Vector3(l.pos.x, l.bodem, l.pos.y)))
	mm.set_instance_color(i, l.kleur)
