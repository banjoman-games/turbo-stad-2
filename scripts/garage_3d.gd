class_name Garage3D
extends Node3D
## De parkeergarage van Shitea met de voetbalvelden erop (zie Garage). Hangt onder Shitea3D, dus in eigen meters.

var spel: Spel
var _ballen: Array[MeshInstance3D] = []
var _bak: Shitea3D


func start(s: Spel, bouwer: Shitea3D) -> void:
	spel = s
	_bak = bouwer
	var blauw := Shitea.BLAUW
	var d := []
	for v in Garage.vloeren():
		d.append(_blok(v[0], v[1] - Garage.DIK, v[1], Garage.BETON))
	for m in Garage.muren():
		d.append(_blok(m[0], m[1], m[2], [Garage.BETON.darkened(0.12), blauw, Shitea.GOLF][m[3]]))
	# Gele strepen op de buitenkant, het dak van de kantine, en de doelen.
	var v := Garage.VLAK
	for i in range(1, Garage.LAGEN + 1):
		var y := i * Garage.ETAGE - 0.15
		d.append(_blok(Rect2(v.position.x - 0.1, v.position.y - 0.1, v.size.x + 0.2, 0.15), y - 0.2, y + 0.2, Shitea.GEEL))
		d.append(_blok(Rect2(v.position.x - 0.1, v.end.y - 0.05, v.size.x + 0.2, 0.15), y - 0.2, y + 0.2, Shitea.GEEL))
		d.append(_blok(Rect2(v.position.x - 0.1, v.position.y, 0.15, v.size.y), y - 0.2, y + 0.2, Shitea.GEEL))
		d.append(_blok(Rect2(v.end.x - 0.05, v.position.y, 0.15, v.size.y), y - 0.2, y + 0.2, Shitea.GEEL))
	var k := Garage.KANTINE
	var dak := Garage.DAK
	d.append(_blok(k.grow(0.3), dak + 3.0, dak + 3.25, Shitea.GEEL))
	d.append(_blok(Rect2(k.position.x + 0.5, k.position.y - 0.05, 2.6, 0.1), dak + 0.9, dak + 2.3, Color(0.45, 0.65, 0.8)))
	d.append(_blok(Rect2(k.position.x + 4.0, k.position.y - 0.05, 1.1, 0.1), dak, dak + 2.2, Color(0.3, 0.2, 0.15)))
	var wit := Color(0.95, 0.95, 0.95)
	for r in Garage.VELDEN:
		var m := r.get_center().y
		for x: float in [r.position.x + 0.65, r.end.x - 0.65]:
			for z: float in [-0.5, 0.5]:
				d.append(_blok(Rect2(x - 0.06, m + z * Garage.DOEL.x - 0.06, 0.12, 0.12), dak, dak + Garage.DOEL.y, wit))
			d.append(_blok(Rect2(x - 0.06, m - Garage.DOEL.x * 0.5, 0.12, Garage.DOEL.x), dak + Garage.DOEL.y, dak + Garage.DOEL.y + 0.12, wit))
		for x: float in [r.position.x, r.end.x]:                     # lichtmasten
			d.append(_blok(Rect2(x - 0.08, r.position.y - 0.4, 0.16, 0.16), dak, dak + 8.0, Color(0.6, 0.62, 0.65)))
			d.append(_blok(Rect2(x - 0.7, r.position.y - 0.5, 1.4, 0.35), dak + 7.6, dak + 8.3, Color(1.0, 0.98, 0.85)))
	# De blauwe wand: ribbels, een witte rand, en per veld een witte dubbele deur en een spandoek.
	var wand := dak + Garage.WAND
	for i in int(v.size.y / 1.2):
		d.append(_blok(Rect2(v.position.x + 0.28, v.position.y + 0.4 + i * 1.2, 0.1, 0.45), dak, wand, Shitea.GOLF.lightened(0.1)))
	d.append(_blok(Rect2(v.position.x - 0.05, v.position.y, 0.5, v.size.y), wand, wand + 0.3, wit))
	for r in Garage.VELDEN:
		var m := r.get_center().y
		d.append(_blok(Rect2(v.position.x + 0.3, m + 5.6, 0.14, 2.2), dak, dak + 2.4, wit))
		d.append(_blok(Rect2(v.position.x + 0.42, m + 6.68, 0.04, 0.04), dak, dak + 2.4, Color(0.4, 0.4, 0.42)))
		d.append(_blok(Rect2(v.position.x + 0.36, m - 8.6, 0.06, 4.6), dak + 1.1, dak + 2.9, Color(0.96, 0.72, 0.76)))
		_bord("Samen op\nhoog niveau", Vector3(v.position.x + 0.45, dak + 2.0, m - 6.3), 0.62, Color(0.75, 0.1, 0.2), PI * 0.5)
	# De overdekte loopgang naar de ingang.
	d.append(_blok(Rect2(7.0, -6.0, 25.0, 4.0), 3.15, 3.35, blauw))
	d.append(_blok(Rect2(7.0, -2.1, 25.0, 0.15), 3.05, 3.45, Shitea.GEEL))
	for x: float in [16.5, 22.0, 27.5, 31.5]:
		d.append(_blok(Rect2(x - 0.08, -2.4, 0.16, 0.16), 0.0, 3.15, Color(0.8, 0.8, 0.82)))
	var doos := bouwer._doos(d)
	doos.visibility_range_end = 600.0
	add_child(doos)
	_hellingen()
	for i in Garage.LAGEN:
		var vloer := Vliegveld3D.maak_baan(Garage.strepen() + ([[Rect2(29.0, Garage.INRIT.x, 3.2, Garage.INRIT.y - Garage.INRIT.x), Shitea.ASFALT, 0], [Garage.VLAK.grow(-0.25), Color(0.4, 0.41, 0.43), 0]] if i == 0 else []))
		vloer.position.y = i * Garage.ETAGE - Vliegveld.HOOGTE - (0.0 if i == 0 else 0.03)
		vloer.visibility_range_end = 110.0
		add_child(vloer)
	var gras := Vliegveld3D.maak_baan(Garage.lijnen().slice(1))
	gras.position.y = dak - Vliegveld.HOOGTE - 0.02
	gras.visibility_range_end = 400.0
	add_child(gras)
	var hek := Vliegveld3D.maak_hek(Garage.hek_lijnen())
	hek.scale.y = Garage.NET
	hek.position.y = dak - Vliegveld.HOOGTE * Garage.NET
	hek.visibility_range_end = 200.0
	add_child(hek)
	_bord("P", Vector3(v.position.x - 0.2, 7.0, 11.2), 3.4, Shitea.GEEL, -PI * 0.5)
	_bord("INRIT   max. 2,70 m\nBus? Nee. Echt niet, Henk.", Vector3(v.position.x - 0.2, 3.95, 11.2), 0.5, Color.WHITE, -PI * 0.5)
	_bord("P", Vector3(40.0, 5.0, v.end.y + 0.15), 3.4, Shitea.GEEL, 0.0)
	_bord("VOETBAL OP HET DAK", Vector3(51.0, 9.95, v.end.y + 0.15), 1.0, Color.WHITE, 0.0)
	_bord("KANTINE DE DERDE HELFT", Vector3(k.get_center().x, dak + 2.65, k.position.y - 0.1), 0.42, Shitea.GEEL, PI)
	for i in Garage.LAGEN:
		_bord("%d\n%s" % [i, ["Onthoud waar je staat!", "Hier stond je auto niet.", "Nee, hier ook niet."][i]], Vector3(Garage.HELLING.position.x - 0.25, i * Garage.ETAGE + 1.9, 0.0), 0.5, Shitea.GEEL, -PI * 0.5)
	for b in spel.gebouwen.garage.ballen:
		var bol := SphereMesh.new()
		bol.radius = 0.28
		bol.height = 0.56
		bol.radial_segments = 10
		bol.rings = 6
		var mi := MeshInstance3D.new()
		mi.mesh = bol
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _vlekken()
		mi.material_override = mat
		mi.visibility_range_end = 90.0
		add_child(mi)
		_ballen.append(mi)


func _process(_dt: float) -> void:
	for i in _ballen.size():
		var b := spel.gebouwen.garage.ballen[i]
		_ballen[i].position = Vector3(b.pos.x, Garage.DAK + 0.28 + b.hoogte, b.pos.y)
		if b.v != Vector2.ZERO:
			var as_ := Vector3(b.v.y, 0.0, -b.v.x).normalized()
			_ballen[i].basis = Basis(as_, fmod(b.rol / 0.28, TAU))


func _blok(r: Rect2, onder: float, boven: float, kleur: Color) -> Array:
	var c := r.get_center()
	return [Vector3(c.x, (onder + boven) * 0.5, c.y), Vector3(r.size.x, boven - onder, r.size.y), kleur]


func _hellingen() -> void:
	var h := Garage.HELLING
	var lang := Vector2(h.size.y, Garage.ETAGE).length()
	for i in Garage.LAGEN:
		var d := [[Vector3(0, -0.15, 0), Vector3(h.size.x, 0.3, lang), Color(0.5, 0.51, 0.53)]]
		for k in 5:                                  # pijlen omhoog
			for kant: float in [-1.0, 1.0]:
				d.append([Vector3(kant * 0.35, 0.01, 6.0 - k * 3.0), Vector3(0.7, 0.02, 0.35), Shitea.GEEL])
		var mi := _bak._doos(d)
		mi.position = Vector3(h.get_center().x, (i + 0.5) * Garage.ETAGE, h.get_center().y)
		mi.rotation.x = atan(Garage.ETAGE / h.size.y)
		add_child(mi)


func _bord(tekst: String, plek: Vector3, groot: float, kleur: Color, hoek: float) -> void:
	var l := _bak._label(tekst, plek, groot, kleur)
	l.rotation.y = hoek
	l.reparent.call_deferred(self)


static func _vlekken() -> ImageTexture:
	var img := Image.create(16, 8, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 8:
			img.set_pixel(x, y, Color(0.1, 0.1, 0.12) if (x / 2 + (y / 2) * 2) % 4 == 0 else Color(0.96, 0.96, 0.96))
	return ImageTexture.create_from_image(img)
