class_name Gevangenis3D
extends Node3D
## De tralies van de cellen en de poort, en het naambord. De muren tekent Gebouwen3D.

var spel: Spel
var _hekken: Array[MeshInstance3D] = []
var _licht := ImmediateMesh.new()        ## wat de bewakers zien, als vlek op de grond


func start(s: Spel) -> void:
	spel = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.24, 0.26, 0.3)
	m.metallic = 0.3
	m.roughness = 0.6
	for d in spel.gevangenis.deuren:
		var hoog := d.laag.top - d.laag.bodem
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var staaf := BoxMesh.new()
		staaf.size = Vector3(0.09, hoog, 0.09)
		var n := roundi(d.laag.maat.x / 0.4)
		for i in n + 1:
			st.append_from(staaf, 0, Transform3D(Basis(), Vector3((float(i) / n - 0.5) * d.laag.maat.x, hoog * 0.5, 0)))
		var balk := BoxMesh.new()
		balk.size = Vector3(d.laag.maat.x, 0.14, 0.14)
		for y: float in [0.1, hoog * 0.5, hoog - 0.1]:
			st.append_from(balk, 0, Transform3D(Basis(), Vector3(0, y, 0)))
		var hek := MeshInstance3D.new()
		hek.mesh = st.commit()
		hek.material_override = m
		hek.visibility_range_end = 150.0
		add_child(hek)
		_hekken.append(hek)
	var licht := MeshInstance3D.new()
	licht.mesh = _licht
	licht.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ml := StandardMaterial3D.new()
	ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ml.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ml.vertex_color_use_as_albedo = true
	ml.vertex_color_is_srgb = true
	ml.cull_mode = BaseMaterial3D.CULL_DISABLED
	licht.material_override = ml
	add_child(licht)
	var bord := Label3D.new()
	bord.text = "GEVANGENIS\nDe Kromme Tralie"
	bord.font_size = 96
	bord.outline_size = 22
	bord.pixel_size = 0.011
	bord.double_sided = false                # van binnenuit zou hij in spiegelbeeld staan
	bord.modulate = Color(1.0, 0.9, 0.6)
	bord.outline_modulate = Color(0.1, 0.1, 0.12)
	var p := Gevangenis.plek(Vector2(0, Gevangenis.MAAT.y * 0.5 + 0.1))
	bord.position = Vector3(p.x, Gevangenis.VLOER + 6.2, p.y)
	bord.visibility_range_end = 160.0
	add_child(bord)


func _process(_dt: float) -> void:
	if spel == null:
		return
	visible = spel.speler_pos().distance_to(Gevangenis.MIDDEN) < 180.0
	if not visible:
		return
	_licht.clear_surfaces()
	var wacht := spel.gevangenis.bewakers
	if spel.gevangenis.zit and not wacht.mensen.is_empty():
		_licht.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in wacht.mensen.size():
			var p := wacht.kegel(i)
			var kleur := wacht.kleur(i)
			kleur.a = minf(1.0, kleur.a * 1.7)
			var rand := Color(kleur, kleur.a * 0.45)
			for k in range(1, p.size() - 1):
				for hoek: int in [0, k, k + 1]:
					_licht.surface_set_color(kleur if hoek == 0 else rand)
					_licht.surface_add_vertex(Vector3(p[hoek].x, Gevangenis.VLOER + 0.06, p[hoek].y))
		_licht.surface_end()
	for i in _hekken.size():
		var d := spel.gevangenis.deuren[i]
		_hekken[i].position = Vector3(d.laag.pos.x + d.open * d.laag.maat.x * 0.92, d.laag.bodem, d.laag.pos.y)
