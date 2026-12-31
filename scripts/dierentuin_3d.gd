class_name Dierentuin3D
extends Node3D
## De dierentuin in 3D: alles wat stilstaat is één mesh. De dieren zelf tekent Dieren3D.

const ZIE := 400.0

var spel: Spel


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Dierentuin.MIDDEN.x, Dierentuin.VLOER, Dierentuin.MIDDEN.y)
	rotation.y = -Dierentuin.HOEK
	var vloer := Vliegveld3D.maak_baan(Dierentuin.vlakken())
	vloer.position.y = -Vliegveld.HOOGTE
	vloer.visibility_range_end = ZIE
	add_child(vloer)
	_pad(vloer.mesh.surface_get_material(0))
	var d := []
	for h: Array in Dierentuin.hekken():
		_hek(d, h[0], h[1])
	for r: Array in Dierentuin.ROTSEN:
		var q: Rect2 = r[0]
		var m := q.get_center()
		d.append([Vector3(m.x, r[1] * 0.5, m.y), Vector3(q.size.x, r[1], q.size.y), Dierentuin.ROTS if q.position.x > -40.0 else Color(0.8, 0.88, 0.93) if m.y > 0.0 else Dierentuin.ROTS])
	for i in Dierentuin.BOMEN.size():
		_boom(d, Dierentuin.BOMEN[i], i)
	_klimrek(d)
	_poort(d)
	for i in Dierentuin.HOKKEN.size():             # een bord met de naam, op het hek
		var h: Dictionary = Dierentuin.HOKKEN[i]
		var kant := 1.0 if h.voer.y > h.plek.get_center().y else -1.0
		var y: float = h.plek.end.y if kant > 0.0 else h.plek.position.y
		var x: float = h.voer.x + 5.0
		d.append([Vector3(x, 1.5, y), Vector3(3.6, 0.8, 0.12), Color(0.2, 0.36, 0.15)])
		var l := _label(h.bord, Vector3(x, 1.5, y + kant * 0.08), 0.5)
		l.rotation.y = 0.0 if kant > 0.0 else PI
		d.append([Vector3(h.voer.x + 2.6, 0.55, h.voer.y - kant * 0.9), Vector3(0.6, 1.1, 0.5), Color(0.85, 0.25, 0.2)])      # de voerautomaat
		d.append([Vector3(h.voer.x + 2.6, 0.8, h.voer.y - kant * 0.63), Vector3(0.36, 0.3, 0.06), Color(0.95, 0.85, 0.4)])
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = ZIE
	add_child(mi)


func _hek(d: Array, a: Vector2, b: Vector2) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / 2.5))
	var hoek := Vector3(0, -(b - a).angle(), 0)
	for i in n:
		var p := a.lerp(b, float(i) / n)
		d.append([Vector3(p.x, Dierentuin.HEK * 0.5, p.y), Vector3(0.18, Dierentuin.HEK + 0.1, 0.18), Dierentuin.HOUT.darkened(0.15)])
	var m := (a + b) * 0.5
	for h: float in [0.45, 0.85, 1.22]:
		d.append([Vector3(m.x, h, m.y), Vector3(a.distance_to(b), 0.13, 0.08), Dierentuin.HOUT, hoek])


## Bij de giraffen en leeuwen platte acacia's, verder gewone bolle bomen.
func _boom(d: Array, p: Vector2, i: int) -> void:
	var plat := i < 4
	var h := 4.6 if plat else 3.0
	d.append([Vector3(p.x, h * 0.5, p.y), Vector3(0.45, h, 0.45), Color(0.4, 0.28, 0.17)])
	if plat:
		for k in 3:
			d.append([Vector3(p.x + (k - 1) * 0.9, h + 0.1 + (k % 2) * 0.35, p.y + (k % 2) * 0.6), Vector3(3.0, 0.45, 2.6), Dierentuin.BLAD.lightened(k * 0.07), Vector3(0, k * 0.9, 0)])
	else:
		for k in 3:
			d.append([Vector3(p.x, h + 0.2 + k * 0.6, p.y), Vector3.ONE * (2.5 - k * 0.45), Dierentuin.BLAD.lightened(k * 0.08), Vector3(k * 0.4, k * 0.8 + i, 0)])


func _klimrek(d: Array) -> void:
	var r := Dierentuin.KLIMREK
	for x: float in [r.position.x, r.get_center().x, r.end.x]:
		for y: float in [r.position.y, r.end.y]:
			d.append([Vector3(x, 2.0, y), Vector3(0.22, 4.0, 0.22), Dierentuin.HOUT])
	for y: float in [r.position.y, r.end.y]:
		d.append([Vector3(r.get_center().x, 3.9, y), Vector3(r.size.x, 0.2, 0.2), Dierentuin.HOUT.lightened(0.1)])
	for i in 9:
		d.append([Vector3(r.position.x + 0.6 + i * 1.1, 3.9, r.get_center().y), Vector3(0.1, 0.1, r.size.y), Color(0.9, 0.75, 0.2)])
	for i in 2:                                    # autobanden aan een touw
		var x := r.position.x + 2.5 + i * 5.0
		d.append([Vector3(x, 2.7, r.get_center().y), Vector3(0.06, 2.3, 0.06), Color(0.75, 0.68, 0.5)])
		for k in 4:
			d.append([Vector3(x, 1.25, r.get_center().y) + Vector3(sin(k * PI * 0.5), cos(k * PI * 0.5), 0) * 0.36, Vector3(0.75, 0.2, 0.24), Color(0.12, 0.12, 0.13), Vector3(0, 0, -k * PI * 0.5)])


func _poort(d: Array) -> void:
	var z := Dierentuin.POORT
	for x: float in [-5.0, 5.0]:
		d.append([Vector3(x, 2.5, z), Vector3(0.9, 5.0, 0.9), Dierentuin.HOUT])
		d.append([Vector3(x, 4.55, z), Vector3(1.3, 0.35, 1.3), Dierentuin.BLAD])
		for k in 3:                                # zebrastrepen
			d.append([Vector3(x, 0.8 + k * 1.4, z), Vector3(0.94, 0.4, 0.94), Color(0.95, 0.94, 0.9)])
	d.append([Vector3(0, 5.6, z), Vector3(11.6, 1.7, 0.4), Color(0.2, 0.36, 0.15)])
	d.append([Vector3(0, 6.5, z), Vector3(12.2, 0.25, 0.7), Dierentuin.HOUT])
	_label("DE BEESTENBOEL", Vector3(0, 5.6, z + 0.24), 1.25)
	_label("NIEMAND VERGETEN?", Vector3(0, 5.6, z - 0.24), 0.9).rotation.y = PI
	# Een giraf van hout kijkt over het bord heen.
	var geel := Color(0.95, 0.75, 0.3)
	d.append([Vector3(3.6, 7.6, z), Vector3(0.4, 2.2, 0.3), geel])
	d.append([Vector3(3.3, 8.8, z), Vector3(1.1, 0.5, 0.35), geel])
	d.append([Vector3(3.6, 7.8, z), Vector3(0.42, 0.4, 0.32), Color(0.5, 0.3, 0.15)])
	d.append([Vector3(3.7, 9.2, z), Vector3(0.1, 0.4, 0.1), Color(0.5, 0.3, 0.15)])
	d.append([Vector3(3.05, 8.92, z + 0.18), Vector3(0.1, 0.12, 0.04), Color(0.1, 0.1, 0.1)])


func _label(tekst: String, plek: Vector3, groot: float) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 96
	l.outline_size = 14
	l.pixel_size = groot / 96.0
	l.modulate = Color(1.0, 0.92, 0.55)
	l.outline_modulate = Color(0.1, 0.18, 0.06)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 220.0
	add_child(l)
	return l


## Het pad van de weg naar de poort volgt de grond.
func _pad(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Dierentuin.TEGELS)
	st.set_uv2(Vector2.ZERO)
	var r := Dierentuin.PAD
	for i in roundi(r.size.x):
		for j in roundi(r.size.y):
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := r.position + Vector2(i, j) + k
				var w := Dierentuin.plek(p)
				st.add_vertex(Vector3(p.x, spel.terrein.bereken(w.x, w.y) - Dierentuin.VLOER + 0.05, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
