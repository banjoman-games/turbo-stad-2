class_name Haltes3D
extends Node3D
## Bushokjes met een bordje. Alle hokjes samen zijn twee MultiMeshes.

func start(spel: Spel) -> void:
	var n := spel.buslijn.haltes.size()
	var st := SurfaceTool.new()
	var stukken := [                                   # [maat, plek]; de open kant (weg) is -z
		[Vector3(3.6, 0.1, 1.5), Vector3(0, 2.4, 0.05)],
		[Vector3(0.08, 2.4, 0.08), Vector3(-1.7, 1.2, 0.7)], [Vector3(0.08, 2.4, 0.08), Vector3(1.7, 1.2, 0.7)],
		[Vector3(2.4, 0.08, 0.35), Vector3(0, 0.5, 0.5)],
		[Vector3(0.08, 2.9, 0.08), Vector3(2.4, 1.45, -0.5)]]
	for s in stukken:
		var box := BoxMesh.new()
		box.size = s[0]
		st.append_from(box, 0, Transform3D(Basis(), s[1]))
	st.set_material(_mat(Color(0.2, 0.22, 0.26)))
	var glas := SurfaceTool.new()
	for s in [[Vector3(3.4, 1.7, 0.05), Vector3(0, 1.4, 0.72)], [Vector3(0.7, 0.55, 0.06), Vector3(2.4, 2.75, -0.5)]]:
		var box := BoxMesh.new()
		box.size = s[0]
		glas.append_from(box, 0, Transform3D(Basis(), s[1]))
	glas.set_material(_mat(Buslijn.KLEUR.lightened(0.25)))
	for mesh: Mesh in [st.commit(), glas.commit()]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = n
		for i in n:
			mm.set_instance_transform(i, _plek(spel, spel.buslijn.haltes[i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)
	for h in spel.buslijn.haltes:
		var l := Label3D.new()
		l.text = "BUS 1\n" + h.naam
		l.font_size = 40
		l.outline_size = 10
		l.pixel_size = 0.007
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.position = _plek(spel, h) * Vector3(2.4, 3.4, -0.5)
		l.visibility_range_end = 45.0
		add_child(l)


func _plek(spel: Spel, h: Buslijn.Halte) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -h.hoek), Vector3(h.pos.x, spel.terrein.bereken(h.pos.x, h.pos.y), h.pos.y))


func _mat(kleur: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = kleur
	return m
