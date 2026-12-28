class_name Spoor3D
extends Node3D
## Het viaduct (één profiel dat langs de lijn wordt getrokken, in stukken van ~60 m), de stations en de treinen.

const BETON := Color(0.62, 0.61, 0.58)
const GRIND := Color(0.4, 0.36, 0.32)
const RAIL := Color(0.72, 0.74, 0.78)
const GEEL := Color(1.0, 0.78, 0.1)
const BLAUW := Color(0.1, 0.22, 0.55)

var spel: Spel
var _mat := StandardMaterial3D.new()
var _ruit := StandardMaterial3D.new()
var _wagons := []                ## per trein een rij MeshInstance3D's


func start(s: Spel) -> void:
	spel = s
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.roughness = 0.85
	_ruit.albedo_color = Color(0.22, 0.32, 0.42)
	_ruit.roughness = 0.3
	_ruit.emission_enabled = true
	_ruit.emission = Color(1.0, 0.85, 0.55)
	_bouw_viaduct()
	for i in spel.spoor.stations.size():
		_bouw_station(i)
	var kop := _bouw_wagon(true)
	var midden := _bouw_wagon(false)
	for t in spel.spoor.treinen:
		var rij := []
		for k in Spoor.WAGENS:
			var mi := MeshInstance3D.new()
			mi.mesh = midden if k > 0 and k < Spoor.WAGENS - 1 else kop
			mi.visibility_range_end = 700.0
			add_child(mi)
			rij.append(mi)
		_wagons.append(rij)


func _process(_dt: float) -> void:
	if spel == null:
		return
	_ruit.emission_energy_multiplier = spel.klimaat.nacht() * 0.9
	var sp := spel.spoor
	for i in sp.treinen.size():
		var t := sp.treinen[i]
		for k in Spoor.WAGENS:
			var s := sp.wagon_s(t, k)
			if not t.knopen.is_empty():
				_los(_wagons[i][k], t.knopen[k], t.knopen[k + 1], k)
				continue
			var a := sp.pos(s - 5.0, sp.opzij(s - 5.0, t.richting))
			var b := sp.pos(s + 5.0, sp.opzij(s + 5.0, t.richting))
			var va := Vector3(a.x, sp.hoogte(s - 5.0), a.y)
			var vb := Vector3(b.x, sp.hoogte(s + 5.0), b.y)
			var x := (vb - va).normalized() * (-1.0 if k == 0 else 1.0)      # de achterste kijkt achteruit
			var z := x.cross(Vector3.UP).normalized()
			(_wagons[i][k] as MeshInstance3D).transform = Transform3D(Basis(x, z.cross(x), z), (va + vb) * 0.5)


## Een wagon aan de magneet of op de grond: tussen twee knopen, ook als hij recht naar beneden hangt.
func _los(n: MeshInstance3D, a: Vector3, b: Vector3, k: int) -> void:
	var x := (b - a).normalized() * (-1.0 if k == 0 else 1.0)
	var z := x.cross(Vector3.UP)
	z = z.normalized() if z.length() > 0.15 else (n.basis.z - x * n.basis.z.dot(x)).normalized()
	if z.dot(n.basis.z) < 0.0 and absf(x.y) > 0.8:
		z = -z                                       # niet omklappen als hij bijna recht hangt
	n.transform = Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5)


## Het profiel van opzij gezien: [y, hoogte], de kleur hoort bij het stuk naar het volgende punt.
func _profiel() -> Array:
	var h := Spoor.HALF
	var uit := [[-h, -Spoor.DIK, BETON], [-h, 0.35, BETON], [-h + 0.3, 0.35, BETON], [-h + 0.3, 0.0, BETON]]
	for m: float in [-Spoor.SPOOR, Spoor.SPOOR]:
		uit.append([m - 1.3, 0.0, GRIND])
		for r: float in [m - 0.72, m + 0.72]:
			uit.append([r - 0.07, 0.0, RAIL])
			uit.append([r - 0.07, 0.16, RAIL])
			uit.append([r + 0.07, 0.16, RAIL])
			uit.append([r + 0.07, 0.0, GRIND])
		uit.append([m + 1.3, 0.0, BETON])
	uit.append_array([[h - 0.3, 0.0, BETON], [h - 0.3, 0.35, BETON], [h, 0.35, BETON], [h, -Spoor.DIK, BETON.darkened(0.3)], [-h, -Spoor.DIK, BETON]])
	return uit


func _bouw_viaduct() -> void:
	var sp := spel.spoor
	var profiel := _profiel()
	var kaal := []                                   # bij een perron geen opstaande rand
	for p in profiel:
		kaal.append([p[0], minf(p[1], 0.16) if absf(p[0]) < 4.0 else minf(p[1], 0.0), p[2]])
	var s := 0.0
	while s < sp.lengte() - 1.0:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var eind := minf(s + 60.0, sp.lengte())
		var midden := sp.pos((s + eind) * 0.5)
		var nul := Vector3(midden.x, sp.hoogte((s + eind) * 0.5), midden.y)
		var a := s
		while a < eind - 0.1:
			var b := minf(a + 5.0, eind)
			var bij_station := sp.stations.any(func(x): return absf((a + b) * 0.5 - x.s) < Spoor.PERRON_HALF + 2.0)
			var pr: Array = kaal if bij_station else profiel
			for i in pr.size() - 1:
				if pr[i][0] == pr[i + 1][0] and pr[i][1] == pr[i + 1][1]:
					continue
				_strook(st, _punt(a, pr[i]) - nul, _punt(a, pr[i + 1]) - nul, _punt(b, pr[i + 1]) - nul, _punt(b, pr[i]) - nul, pr[i][2])
			# De wissels bij de eindstations.
			for r in [1, -1]:
				var y0 := sp.opzij(a, r)
				var y1 := sp.opzij(b, r)
				if absf(y0 - y1) > 0.02 or absf(absf(y0) - Spoor.SPOOR) > 0.02:
					for d: float in [-0.72, 0.72]:
						_strook(st, _punt(a, [y0 + d - 0.07, 0.14]) - nul, _punt(a, [y0 + d + 0.07, 0.14]) - nul, _punt(b, [y1 + d + 0.07, 0.14]) - nul, _punt(b, [y1 + d - 0.07, 0.14]) - nul, RAIL)
			a = b
		for l in sp.pijlers:
			var d := sp.dichtste_s(l.pos)
			if d >= s and d < eind:
				_doos(st, l, nul, BETON.darkened(0.12))
		_klaar(st, nul, 900.0)
		s = eind


func _punt(s: float, p: Array) -> Vector3:
	var q := spel.spoor.pos(s, p[0])
	return Vector3(q.x, spel.spoor.hoogte(s) + p[1], q.y)


func _strook(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, kleur: Color) -> void:
	st.set_normal((c - a).cross(b - a).normalized())
	st.set_color(kleur)
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


func _klaar(st: SurfaceTool, plek: Vector3, tot: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.mesh.surface_set_material(0, _mat)
	mi.position = plek
	mi.visibility_range_end = tot
	add_child(mi)


func _doos(st: SurfaceTool, l: Gebouwen.Laag, nul: Vector3, kleur: Color) -> void:
	var p: Array[Vector3] = []
	for h: float in [l.bodem, l.top]:
		for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			var w := l.pos + (q * l.maat).rotated(l.hoek)
			p.append(Vector3(w.x, h, w.y) - nul)
	var m := Vector3(l.pos.x, (l.bodem + l.top) * 0.5, l.pos.y) - nul
	for i in 4:
		var j := (i + 1) % 4
		Autos3D._vlak(st, [p[i], p[j], p[j + 4], p[i + 4]], m, kleur)
	Autos3D._vlak(st, [p[4], p[5], p[6], p[7]], m, kleur)
	Autos3D._vlak(st, [p[0], p[1], p[2], p[3]], m, kleur.darkened(0.3))


func _bouw_station(nr: int) -> void:
	var sp := spel.spoor
	var station := sp.stations[nr]
	var midden := sp.pos(station.s)
	var top := sp.hoogte(station.s)
	var nul := Vector3(midden.x, top, midden.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in sp.station_lagen:
		if l.pos.distance_to(midden) < 60.0:
			_doos(st, l, nul, l.kleur)
	_klaar(st, nul, 500.0)
	for kant: float in [-1.0, 1.0]:
		var bord := Label3D.new()
		bord.text = station.naam
		bord.font_size = 96
		bord.outline_size = 26
		bord.pixel_size = 0.011
		bord.outline_modulate = BLAUW
		bord.double_sided = false
		var p := sp.pos(station.s - 9.0, kant * (Spoor.PERRON + 0.6))
		bord.position = Vector3(p.x, top + 3.95, p.y)
		bord.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		bord.visibility_range_end = 160.0
		add_child(bord)


## Een wagon met zijn neus naar +x (alleen de kop heeft een schuine neus).
func _bouw_wagon(kop: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := Spoor.WAGEN.x * 0.5
	var b := Spoor.WAGEN.y * 0.5
	var voor := l - 1.3 if kop else l
	var grijs := Color(0.3, 0.31, 0.34)
	Autos3D._kist(st, 0.45, 0.95, Vector4(-l + 0.6, l - 0.6, -l + 0.6, l - 0.6), b * 0.8, b * 0.8, Color(0.12, 0.12, 0.14), grijs)
	for x: float in [-l + 2.4, l - 3.0]:
		for d: float in [-0.9, 0.9]:
			Autos3D._kist(st, 0.16, 0.75, Vector4(x + d - 0.35, x + d + 0.35, x + d - 0.35, x + d + 0.35), 0.85, 0.85, Color(0.2, 0.2, 0.22), grijs)
	Autos3D._kist(st, 0.9, 1.25, Vector4(-l, l, -l, l), b, b, BLAUW, BLAUW)
	Autos3D._kist(st, 1.25, 1.85, Vector4(-l, l, -l, l - 0.25 if kop else l), b, b, GEEL, GEEL)
	Autos3D._kist(st, 2.7, 3.15, Vector4(-l, voor + 0.15 if kop else voor, -l, voor), b, b * 0.94, GEEL, GEEL)
	Autos3D._kist(st, 3.15, 3.4, Vector4(-l, voor, -l + 0.2, voor - 0.3), b * 0.94, b * 0.7, grijs, grijs)
	for i in 6:                                      # stijlen tussen de ramen
		var x := lerpf(-l + 0.15, voor - 0.15, i / 5.0)
		Autos3D._kist(st, 1.85, 2.7, Vector4(x - 0.15, x + 0.15, x - 0.15, x + 0.15), b, b, GEEL, GEEL)
	for x: float in [-3.4, 3.4]:                     # deuren
		for zij: float in [-1.0, 1.0]:
			Autos3D._kist(st, 1.0, 2.75, Vector4(x - 0.75, x + 0.75, x - 0.75, x + 0.75), 0.02, 0.02, BLAUW.lightened(0.25), BLAUW, zij * (b + 0.01))
	if kop:
		for z: float in [-0.85, 0.85]:
			Autos3D._kist(st, 1.35, 1.6, Vector4(l - 0.2, l + 0.03, l - 0.2, l - 0.03), 0.18, 0.18, Color(1, 0.96, 0.8), GEEL, z)
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Autos3D._kist(st, 1.85, 2.7, Vector4(-l + 0.02, l - 0.3 if kop else l - 0.02, -l + 0.02, voor + 0.1 if kop else l - 0.02), b * 0.985, b * 0.985, Color.WHITE, Color.WHITE)
	st.commit(mesh)
	mesh.surface_set_material(1, _ruit)
	return mesh
