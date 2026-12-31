class_name AchtbaanFoto
extends RefCounted
## Maakt van het recept van Achtbaanrit een echt plaatje: het poppetje in het wagentje, met een gek gezicht. Dat gaat één keer
## in een klein eigen 3D-wereldje; daarna blijft het plaatje bewaard.

const MAAT := Vector2i(480, 360)
static var _klaar := {}                ## recept -> ImageTexture


## Gebruik met await. Geeft null als er geen beeld is (testen zonder venster).
static func maak(ouder: Node, foto: Dictionary) -> Texture2D:
	var recept := JSON.stringify(foto)
	if _klaar.has(recept):
		return _klaar[recept]
	if DisplayServer.get_name() == "headless" or not ouder.is_inside_tree():
		return null
	var vp := SubViewport.new()
	vp.size = MAAT
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	ouder.get_tree().root.add_child(vp)
	_toneel(vp, foto)
	for i in 2:
		await RenderingServer.frame_post_draw
	var plaatje := ImageTexture.create_from_image(vp.get_texture().get_image())
	vp.queue_free()
	if _klaar.size() > 12:
		_klaar.clear()
	_klaar[recept] = plaatje
	return plaatje


static func materiaal(plaatje: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = plaatje
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _toneel(vp: SubViewport, foto: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.72, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	var cam := Camera3D.new()
	cam.environment = env
	cam.fov = 36.0
	vp.add_child(cam)
	cam.position = Vector3(3.1, 1.75, 0.55)
	cam.basis = Basis.looking_at(Vector3(0, 1.28, 0.3) - cam.position, Vector3(0, 1, 0.12))
	var zon := DirectionalLight3D.new()
	zon.rotation_degrees = Vector3(-35, 70, 0)
	zon.light_energy = 0.7
	vp.add_child(zon)
	var g: int = foto.gezicht
	# Het wagentje, de rails die steil omhoog lopen, en een gillende buur.
	var d := [[Vector3(0.78, 0.5, 0.4), Vector3(0.12, 0.8, 2.0), Achtbaan.PAARS], [Vector3(0.85, 0.72, 0.4), Vector3(0.02, 0.12, 2.0), Achtbaan.GEEL],
		[Vector3(0.24, 0.98, 0.4), Vector3(0.1, 0.1, 1.9), Achtbaan.GEEL], [Vector3(-0.35, 0.95, 0.0), Vector3(0.14, 1.3, 0.66), Color(0.16, 0.16, 0.2)], [Vector3(-0.35, 0.95, 0.84), Vector3(0.14, 1.3, 0.66), Color(0.16, 0.16, 0.2)]]
	for i in 9:
		d.append([Vector3(-3.0 - i * 0.5, 1.2 + i * 0.75, -0.6), Vector3(0.2, 0.14, 1.3), Achtbaan.ROOD])
	for kant: float in [-1.2, 0.0]:
		d.append([Vector3(-5.0, 4.2, kant), Vector3(9.0, 0.14, 0.14), Achtbaan.GEEL, Vector3(0, 0, -0.98)])
	for i in 7:                                                # wolkjes en strepen van de snelheid
		d.append([Vector3(-9.0, 0.2 + i * 0.8, -3.5 + fposmod(i * 2.9, 7.0)), Vector3(0.1, 0.12, 1.8), Color(0.9, 0.96, 1.0)])
	Achtbaan3D._passagier(d, Vector3(0, 0.75, 0.84), int(hash(foto.wie) % 7), true)
	var pop := Poppetje.new()
	var lid: Dictionary = Team.LEDEN[foto.wie]
	pop.huid = lid.huid
	pop.extra = lid.extra
	pop.vorm = lid.vorm
	pop.zet_uiterlijk(foto.kleren if not foto.kleren.is_empty() else lid.uiterlijk)
	var ik := Poppetje3D.new()
	vp.add_child(ik)
	ik.start(pop)
	ik.set_process(false)
	ik.position = Vector3(0, 0.75 - PopModel.HEUP * pop.vorm.y, 0)
	ik.rotation.x = [0.0, 0.0, 0.16, -0.14, 0.05][g]
	for i in 2:
		var kant := -1.0 if i == 0 else 1.0
		ik._benen[i].rotation.z = 1.5
		ik._knieen[i].rotation.z = -1.5
		match g:
			Achtbaanrit.Gezicht.GIL:
				ik._armen[i].rotation = Vector3(kant * 0.35, 0, 2.95)
				ik._ellebogen[i].rotation.z = 0.15
			Achtbaanrit.Gezicht.BANG:                          # handen voor je ogen
				ik._armen[i].rotation = Vector3(kant * -0.3, 0, 1.15)
				ik._ellebogen[i].rotation.z = 1.35
			_:
				ik._armen[i].rotation.z = 0.75
				ik._ellebogen[i].rotation.z = 0.5
	var f := []                                                # het gezicht komt over het gewone gezicht heen
	var wit := Color.WHITE
	var zwart := Color(0.05, 0.05, 0.07)
	var mond := Color(0.45, 0.05, 0.08)
	for kant: float in [-1.0, 1.0]:
		var oog := Vector3(0.172, 1.645, kant * 0.07)
		var pupil := Vector3(0.185, 1.645, kant * 0.07)
		var groot := 0.09
		match g:
			Achtbaanrit.Gezicht.GIL: groot = 0.115
			Achtbaanrit.Gezicht.SCHEEL: pupil.z -= kant * 0.028
			Achtbaanrit.Gezicht.TONG: pupil += Vector3(0, 0.02 * kant, 0.02 * kant)
			Achtbaanrit.Gezicht.STEEN: groot = 0.06
		f.append([oog, Vector3(0.02, groot, 0.1), wit])
		f.append([pupil, Vector3(0.02, 0.04, 0.04), zwart])
		if g == Achtbaanrit.Gezicht.STEEN:                     # half dichte ogen
			f.append([oog + Vector3(0.012, 0.03, 0), Vector3(0.025, 0.035, 0.11), (pop.huid as Color).darkened(0.12)])
	match g:
		Achtbaanrit.Gezicht.GIL:
			f.append([Vector3(0.165, 1.5, 0), Vector3(0.03, 0.15, 0.14), mond])
			f.append([Vector3(0.178, 1.565, 0), Vector3(0.02, 0.025, 0.12), wit])
		Achtbaanrit.Gezicht.TONG:
			f.append([Vector3(0.165, 1.54, 0), Vector3(0.03, 0.05, 0.16), mond])
			f.append([Vector3(0.2, 1.48, 0.02), Vector3(0.05, 0.14, 0.08), Color(0.95, 0.4, 0.5)])
		Achtbaanrit.Gezicht.SCHEEL:
			f.append([Vector3(0.165, 1.53, 0.02), Vector3(0.03, 0.035, 0.13), mond, Vector3(0.3, 0, 0)])
		Achtbaanrit.Gezicht.BANG:
			for i in 4:                                        # een mond als een zaagje
				f.append([Vector3(0.17, 1.52 + 0.012 * (1 if i % 2 else -1), (i - 1.5) * 0.045), Vector3(0.03, 0.03, 0.045), mond])
		_:
			f.append([Vector3(0.165, 1.53, 0), Vector3(0.03, 0.02, 0.1), mond])
	for lijst: Array in [[d, vp], [f, ik]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Kermis3D.blokken(lijst[0])
		mi.material_override = Kermis3D.verf()
		lijst[1].add_child(mi)
