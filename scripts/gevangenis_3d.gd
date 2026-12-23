class_name Gevangenis3D
extends Node3D
## De tralies van de cellen en de poort, en het naambord. De muren tekent Gebouwen3D.

var spel: Spel
var _hekken: Array[MeshInstance3D] = []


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
	for i in _hekken.size():
		var d := spel.gevangenis.deuren[i]
		_hekken[i].position = Vector3(d.laag.pos.x + d.open * d.laag.maat.x * 0.92, d.laag.bodem, d.laag.pos.y)
