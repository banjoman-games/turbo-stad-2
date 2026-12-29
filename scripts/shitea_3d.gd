class_name Shitea3D
extends Node3D
## De parkeerplaats, vlaggen, logo's en reclamezuil van Shitea.

const VLAG_SHADER := """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	VERTEX.z += sin(TIME * 4.0 - VERTEX.x * 2.2) * 0.22 * UV.x;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
}
"""


func start(spel: Spel) -> void:
	position = Vector3(Shitea.MIDDEN.x, Shitea.VLOER, Shitea.MIDDEN.y)
	rotation.y = -Shitea.HOEK
	var baan := Vliegveld3D.maak_baan(Shitea.vlakken())
	baan.position.y = -Vliegveld.HOOGTE
	baan.visibility_range_end = 400.0
	add_child(baan)
	_oprit(spel, baan.mesh.surface_get_material(0))
	# Een gele rand langs het dak, gele hoeken en winkelwagentjes.
	var h := Shitea.HAL
	var m := h.get_center()
	var hoog := Shitea.HOOG
	var d := []
	for z: float in [h.position.y, h.end.y]:
		d.append([Vector3(m.x, hoog - 0.5, z), Vector3(h.size.x + 0.4, 1.1, 0.4), Shitea.GEEL])
	for x: float in [h.position.x, h.end.x]:
		d.append([Vector3(x, hoog - 0.5, m.y), Vector3(0.4, 1.1, h.size.y + 0.4), Shitea.GEEL])
	d.append([Vector3(-9.0, hoog + 0.8, m.y), Vector3(4.0, 1.6, 3.0), Color(0.7, 0.72, 0.75)])
	d.append([Vector3(11.0, hoog + 0.6, m.y - 3.0), Vector3(3.0, 1.2, 3.0), Color(0.7, 0.72, 0.75)])
	d.append([Vector3(0, 3.0, Shitea.INGANG.end.y + 1.3), Vector3(9.0, 0.25, 2.8), Shitea.BLAUW])
	d.append([Vector3(0, 5.3, Shitea.INGANG.end.y), Vector3(11.0, 2.2, 0.3), Shitea.GEEL])
	var e := Shitea.INGANG.end.y
	d.append([Vector3(0, 1.4, e), Vector3(5.2, 2.8, 0.14), Color(0.9, 0.9, 0.92)])      # schuifdeuren van glas
	for x: float in [-1.23, 1.23]:
		d.append([Vector3(x, 1.35, e + 0.05), Vector3(2.3, 2.5, 0.12), Color(0.3, 0.45, 0.58)])
	for i in 9:                                              # de karretjes
		d.append([Vector3(10.0 + i * 0.55, 0.75, -4.2), Vector3(0.45, 0.5, 0.7), Color(0.75, 0.78, 0.82) if i % 2 else Color(0.62, 0.65, 0.7)])
		d.append([Vector3(10.0 + i * 0.55, 1.05, -3.8), Vector3(0.45, 0.07, 0.07), Shitea.GEEL])
	var z := Shitea.ZUIL
	_mast(d, z)
	_golfplaat(d, h, hoog - 1.05)
	add_child(_doos(d))
	_logo(Vector3(-16.5, 6.0, h.end.y + 0.14), Vector2(15.0, 5.6), 0.0)
	_logo(Vector3(16.5, 6.0, h.end.y + 0.14), Vector2(15.0, 5.6), 0.0)
	_logo(Vector3(z.x, 17.6, z.y + 1.36), Vector2(8.2, 3.2), 0.0)
	_logo(Vector3(z.x, 17.6, z.y - 1.36), Vector2(8.2, 3.2), PI)
	_logo(Vector3(m.x, 6.0, h.position.y - 0.14), Vector2(18.0, 6.6), PI)
	_label("INGANG", Vector3(0, 5.65, Shitea.INGANG.end.y + 0.2), 1.1, Shitea.BLAUW)
	_label("Hej! Je komt er zo weer uit. Zeggen ze.", Vector3(0, 4.7, Shitea.INGANG.end.y + 0.2), 0.42, Shitea.BLAUW)
	_vlaggen()
	var garage := Garage3D.new()
	garage.name = "Garage"
	add_child(garage)
	garage.start(spel, self)


## De reclamemast: vier stalen poten met schoren en twee rijen borden boven elkaar.
func _mast(d: Array, z: Vector2) -> void:
	var staal := Color(0.8, 0.82, 0.85)
	var r := Shitea.MAST * 0.5 - 0.1
	for x: float in [-r, r]:
		for y: float in [-r, r]:
			d.append([Vector3(z.x + x, 9.8, z.y + y), Vector3(0.2, 19.6, 0.2), staal])
	for i in 9:
		var y := 1.0 + i * 1.5
		for k: float in [-r, r]:
			d.append([Vector3(z.x, y, z.y + k), Vector3(r * 2.0, 0.1, 0.1), staal])
			d.append([Vector3(z.x + k, y, z.y), Vector3(0.1, 0.1, r * 2.0), staal])
			var schuin := Vector2(r * 2.0, 1.5)
			d.append([Vector3(z.x, y + 0.75, z.y + k), Vector3(schuin.length(), 0.08, 0.08), staal, Vector3(0, 0, schuin.angle() * (1.0 if i % 2 else -1.0))])
			d.append([Vector3(z.x + k, y + 0.75, z.y), Vector3(0.08, 0.08, schuin.length()), staal, Vector3(schuin.angle() * (1.0 if i % 2 else -1.0), 0, 0)])
	d.append([Vector3(z.x, 17.6, z.y), Vector3(9.4, 3.6, 2.6), Shitea.BLAUW])
	d.append([Vector3(z.x, 14.2, z.y), Vector3(9.4, 2.0, 2.6), Color(0.85, 0.86, 0.88)])
	for k: float in [-1.0, 1.0]:
		var l := _label("VERDWALEN SINDS 1996", Vector3(z.x, 14.2, z.y + 1.36 * k), 0.72, Shitea.BLAUW)
		l.rotation.y = 0.0 if k > 0.0 else PI


## Staande ribbels op de gevels van de hal.
func _golfplaat(d: Array, h: Rect2, hoog: float) -> void:
	var licht := Shitea.GOLF.lightened(0.1)
	var x := h.position.x + 0.6
	while x < h.end.x:
		for z: float in [h.position.y, h.end.y]:
			d.append([Vector3(x, hoog * 0.5, z), Vector3(0.45, hoog, 0.12), licht])
		x += 1.2
	var y := h.position.y + 0.6
	while y < h.end.y:
		for q: float in [h.position.x, h.end.x]:
			d.append([Vector3(q, hoog * 0.5, y), Vector3(0.12, hoog, 0.45), licht])
		y += 1.2


## De oprit volgt de grond, van het parkeerterrein omlaag naar de weg.
func _oprit(spel: Spel, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Shitea.ASFALT)
	st.set_uv2(Vector2.ZERO)
	var r := Shitea.OPRIT
	var ry := roundi(r.size.y + 2.5)
	for i in roundi(r.size.x):
		for j in ry:
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := r.position + Vector2(i, j - 2.5) + k
				var w := Shitea.plek(p)
				st.add_vertex(Vector3(p.x, spel.terrein.hoogte(w) - Shitea.VLOER + 0.05, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 400.0
	add_child(mi)


## Een gele ovaal met blauwe letters.
func _logo(plek: Vector3, maat: Vector2, hoek: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	st.set_color(Shitea.GEEL)
	for i in 28:
		st.add_vertex(Vector3.ZERO)
		for k: int in [i + 1, i]:                            # met de klok mee
			var a := k * TAU / 28.0
			st.add_vertex(Vector3(cos(a) * maat.x, sin(a) * maat.y, 0.0) * 0.5)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _materiaal()
	mi.position = plek
	mi.rotation.y = hoek
	add_child(mi)
	var l := _label("SHITEA", plek + Vector3(0, 0, 0.06).rotated(Vector3.UP, hoek), maat.y * 0.62, Shitea.BLAUW)
	l.rotation.y = hoek


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 96
	l.outline_size = 10
	l.pixel_size = groot / 96.0
	l.modulate = kleur
	l.outline_modulate = kleur
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 350.0
	add_child(l)
	return l


func _vlaggen() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var nr := 0
	for p in Shitea.masten():
		for i in 6:
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var u := (i + k.x) / 6.0
				st.set_color(Shitea.GEEL if nr % 2 else Shitea.BLAUW)
				st.set_uv(Vector2(u, k.y))
				st.add_vertex(Vector3(p.x + 0.1 + u * 2.6, 8.8 - k.y * 1.8, p.y))
		nr += 1
	var sh := Shader.new()
	sh.code = VLAG_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 250.0
	add_child(mi)


func _materiaal() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.8
	return mat


## Losse blokken [midden, maat, kleur] in één mesh; met een vierde waarde (Vector3) staan ze schuin.
func _doos(blokken: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kubus := BoxMesh.new().get_mesh_arrays()
	for b: Array in blokken:
		st.set_color(b[2])
		var draai := Basis.from_euler(b[3]) if b.size() > 3 else Basis.IDENTITY
		for i: int in kubus[Mesh.ARRAY_INDEX]:
			st.set_normal(draai * kubus[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(b[0] + draai * (kubus[Mesh.ARRAY_VERTEX][i] * b[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _materiaal()
	mi.visibility_range_end = 450.0
	return mi
