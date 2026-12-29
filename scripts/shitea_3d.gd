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
	# De gevels, nagemaakt van foto's van IKEA Utrecht (Street View).
	var h := Shitea.HAL
	var hoog := Shitea.HOOG
	var d := []
	var m := h.get_center()
	d.append([Vector3(-14.0, hoog + 0.8, m.y), Vector3(4.0, 1.6, 3.0), Color(0.7, 0.72, 0.75)])
	d.append([Vector3(15.0, hoog + 0.6, m.y - 3.0), Vector3(3.0, 1.2, 3.0), Color(0.7, 0.72, 0.75)])
	for i in 9:                                              # de karretjes
		d.append([Vector3(19.6 + i * 0.55, 0.75, -7.0), Vector3(0.45, 0.5, 0.7), Color(0.75, 0.78, 0.82) if i % 2 else Color(0.62, 0.65, 0.7)])
		d.append([Vector3(19.6 + i * 0.55, 1.05, -6.6), Vector3(0.45, 0.07, 0.07), Shitea.GEEL])
	var z := Shitea.ZUIL
	_mast(d, z)
	_golfplaat(d, h, hoog)
	_gevel(d, h)
	_ingang(d, Shitea.INGANG)
	_onderdoor(d)
	_brug(d)
	_groen(d)
	add_child(_doos(d))
	_logo(Vector3(z.x, Shitea.MAST_HOOG + 0.6, z.y + 1.36), Vector2(8.2, 3.2), 0.0)
	_logo(Vector3(z.x, Shitea.MAST_HOOG + 0.6, z.y - 1.36), Vector2(8.2, 3.2), PI)
	_label("SHITEA", Vector3(17.2, 12.0, h.end.y + 0.16), 4.6, Shitea.GEEL)
	_label("SHITEA", Vector3(m.x, 11.5, h.position.y - 0.16), 6.0, Shitea.GEEL).rotation.y = PI
	var e := Shitea.INGANG.end.y
	_label("Ingang", Vector3(3.4, 4.35, e + 1.04), 1.35, Color(0.78, 0.13, 0.12))
	_label("SHITEA", Vector3(-5.6, 1.75, e + 0.24), 0.85, Shitea.GEEL)
	_label("Je komt er zo weer uit.\nZeggen ze.", Vector3(-5.6, 0.95, e + 0.24), 0.24, Color.WHITE)
	var poster := 0
	for x: float in [-22.7, -16.2, -9.7, 20.6, 23.9]:
		_label(["ZITTEN\nvanaf € 19", "LIGGEN\nin een kist\n€ 444", "BALLETJES\n€ 7", "GOUDEN WC\n€ 7.500", "KWIJT:\nKevin (4)"][poster], Vector3(x, 1.75, h.end.y + 0.3), 0.36, Color(0.75, 0.15, 0.1))
		poster += 1
	_label("P  ONDER DE WINKEL DOOR   max. 3,50 m", Vector3(14.0, 3.95, h.end.y + 0.52), 0.5, Shitea.BLAUW)
	_label("LET OP: BOVEN U WORDT GEZETEN", Vector3(14.0, 3.95, h.position.y - 0.52), 0.5, Shitea.BLAUW).rotation.y = PI
	_label("VERDIEPING 2", Vector3(h.end.x + 0.16, Shitea.BRUG_HOOG + 2.62, Shitea.BRUGDEUR.y), 0.36, Shitea.GEEL).rotation.y = PI * 0.5
	_vlaggen()
	var garage := Garage3D.new()
	garage.name = "Garage"
	add_child(garage)
	garage.start(spel, self)


## De reclamemast: vier stalen poten met schoren en twee rijen borden boven elkaar.
func _mast(d: Array, z: Vector2) -> void:
	var staal := Color(0.8, 0.82, 0.85)
	var r := Shitea.MAST * 0.5 - 0.1
	var top := Shitea.MAST_HOOG + 2.6
	for x: float in [-r, r]:
		for y: float in [-r, r]:
			d.append([Vector3(z.x + x, top * 0.5, z.y + y), Vector3(0.2, top, 0.2), staal])
	for i in 13:
		var y := 1.0 + i * 1.5
		for k: float in [-r, r]:
			d.append([Vector3(z.x, y, z.y + k), Vector3(r * 2.0, 0.1, 0.1), staal])
			d.append([Vector3(z.x + k, y, z.y), Vector3(0.1, 0.1, r * 2.0), staal])
			var schuin := Vector2(r * 2.0, 1.5)
			d.append([Vector3(z.x, y + 0.75, z.y + k), Vector3(schuin.length(), 0.08, 0.08), staal, Vector3(0, 0, schuin.angle() * (1.0 if i % 2 else -1.0))])
			d.append([Vector3(z.x + k, y + 0.75, z.y), Vector3(0.08, 0.08, schuin.length()), staal, Vector3(schuin.angle() * (1.0 if i % 2 else -1.0), 0, 0)])
	d.append([Vector3(z.x, top - 2.0, z.y), Vector3(9.4, 3.6, 2.6), Shitea.BLAUW])
	d.append([Vector3(z.x, top - 5.4, z.y), Vector3(9.4, 2.0, 2.6), Color(0.85, 0.86, 0.88)])
	for k: float in [-1.0, 1.0]:
		var l := _label("VERDWALEN SINDS 1996", Vector3(z.x, top - 5.4, z.y + 1.36 * k), 0.72, Shitea.BLAUW)
		l.rotation.y = 0.0 if k > 0.0 else PI


## Staande ribbels op de blauwe delen van de gevels. Voor begint het blauw pas boven de strook ramen.
func _golfplaat(d: Array, h: Rect2, hoog: float) -> void:
	var licht := Shitea.GOLF.lightened(0.1)
	var x := h.position.x + 0.6
	while x < h.end.x:
		var laag := 4.3 if x > Shitea.POORT.x - 0.3 and x < Shitea.POORT.y + 0.3 else 0.0      # daar komt de weg eruit
		d.append([Vector3(x, (laag + hoog) * 0.5, h.position.y), Vector3(0.45, hoog - laag, 0.12), licht])
		if not absf(x) < 8.0:
			d.append([Vector3(x, (6.3 + hoog) * 0.5, h.end.y), Vector3(0.45, hoog - 6.3, 0.12), licht])
		x += 1.2
	var y := h.position.y + 0.6
	while y < h.end.y:
		for q: float in [h.position.x, h.end.x]:
			d.append([Vector3(q, hoog * 0.5, y), Vector3(0.12, hoog, 0.45), licht])
		y += 1.2


## De voorgevel naast de ingang: roosters met posters tussen betonnen palen, een betonnen rand en een strook ramen.
func _gevel(d: Array, h: Rect2) -> void:
	var beton := Color(0.7, 0.69, 0.66)
	var glas := Color(0.32, 0.47, 0.62)
	var e := h.end.y
	for kant: float in [-1.0, 1.0]:
		var m := kant * 17.0
		var dicht := Vector2(-26.0, -8.0) if kant < 0.0 else Vector2(Shitea.POORT.y, 26.0)      # rechts zit de onderdoorgang
		var lang := dicht.y - dicht.x
		d.append([Vector3(dicht.x + lang * 0.5, 1.8, e + 0.05), Vector3(lang, 3.6, 0.1), Color(0.09, 0.1, 0.13)])
		d.append([Vector3(m, 3.95, e + 0.2), Vector3(18.0, 0.7, 0.6), beton])
		d.append([Vector3(m, 5.3, e + 0.05), Vector3(18.0, 2.0, 0.1), glas])
		d.append([Vector3(m, 6.3, e + 0.08), Vector3(18.0, 0.1, 0.2), beton])
		for i in 13:                                         # spijlen tussen de ramen
			d.append([Vector3(m - 9.0 + i * 1.5, 5.3, e + 0.1), Vector3(0.07, 2.0, 0.1), Color(0.75, 0.78, 0.82)])
		for x: float in ([-25.7, -19.9, -14.1, -8.3] if kant < 0.0 else [8.9, 18.8, 25.7]):      # betonnen palen
			d.append([Vector3(x, 1.8, e + 0.25), Vector3(0.6, 3.6, 0.5), beton.darkened(0.08)])
		for i in 8:                                          # de roosters
			d.append([Vector3(dicht.x + lang * 0.5, 0.4 + i * 0.42, e + 0.11), Vector3(lang, 0.04, 0.04), Color(0.2, 0.21, 0.25)])
	for y: float in [8.9, 12.1, 15.3]:                       # een strook ramen per verdieping
		d.append([Vector3(-17.5, y, e + 0.08), Vector3(14.0, 1.15, 0.1), glas.lightened(0.15)])
		for i in 10:
			d.append([Vector3(-24.5 + i * 1.555, y, e + 0.12), Vector3(0.07, 1.15, 0.1), Color(0.75, 0.78, 0.82)])
	for x: float in [-22.7, -16.2, -9.7, 20.6, 23.9]:            # posters
		d.append([Vector3(x, 1.75, e + 0.24), Vector3(2.5, 1.8, 0.06), Color(0.93, 0.92, 0.88)])
	for i in 4:                                              # lampen op armen boven de letters
		var x := 11.0 + i * 4.1
		d.append([Vector3(x, 15.85, e + 0.8), Vector3(0.07, 0.07, 1.9), Color(0.75, 0.77, 0.8), Vector3(-0.35, 0, 0)])
		d.append([Vector3(x, 16.15, e + 1.7), Vector3(0.4, 0.2, 0.3), Color(0.85, 0.86, 0.88)])


## De goudgele ingang: panelen met naden, blauw glas op de bovenhoek, een luifel met "Ingang" en een draaideur.
func _ingang(d: Array, r: Rect2) -> void:
	var goud := Shitea.GOUD
	var naad := goud.darkened(0.22)
	var glas := Color(0.2, 0.36, 0.68)
	var spijl := Color(0.62, 0.72, 0.86)
	var e := r.end.y
	var top := Shitea.INGANG_HOOG
	for i in 17:
		d.append([Vector3(0, 5.2 + i * 0.8, e), Vector3(r.size.x + 0.06, 0.05, 0.06), naad])
		for x: float in [r.position.x, r.end.x]:
			d.append([Vector3(x, 5.2 + i * 0.8, r.get_center().y), Vector3(0.06, 0.05, r.size.y), naad])
	for x: float in [-4.0, 0.0]:
		d.append([Vector3(x, (5.0 + top) * 0.5, e), Vector3(0.05, top - 5.0, 0.06), naad])
	for q: Array in [[-4.6, 7.0, 3.2], [-4.6, 13.6, 4.4], [4.6, 11.8, 10.4]]:      # ramen: [x, midden, hoogte]; rechts loopt het glas de hoek om
		d.append([Vector3(q[0], q[1], e + 0.04), Vector3(6.8, q[2], 0.1), glas])
		for i in 5:
			d.append([Vector3(q[0] - 3.4 + i * 1.7, q[1], e + 0.1), Vector3(0.08, q[2], 0.08), spijl])
		for i in range(1, roundi(q[2] / 2.0)):
			d.append([Vector3(q[0], q[1] - q[2] * 0.5 + i * 2.0, e + 0.1), Vector3(6.8, 0.07, 0.08), spijl])
	d.append([Vector3(r.end.x + 0.04, 11.8, e - 1.9), Vector3(0.1, 10.4, 3.8), glas])
	for i in 3:
		d.append([Vector3(0, top - 0.75 + i * 0.25, e + 0.1), Vector3(r.size.x + 0.5, 0.12, 0.3), goud.darkened(0.35 if i < 2 else 0.0)])
	# De luifel en wat eronder zit.
	d.append([Vector3(0, 4.15, e + 0.5), Vector3(r.size.x + 0.2, 1.9, 1.0), goud])
	d.append([Vector3(0, 4.15, e + 1.0), Vector3(r.size.x + 0.2, 0.05, 0.04), naad])
	d.append([Vector3(0, 1.6, e + 0.04), Vector3(r.size.x, 3.2, 0.08), Color(0.12, 0.15, 0.2)])
	d.append([Vector3(-5.6, 1.45, e + 0.15), Vector3(3.8, 2.5, 0.14), Color(0.07, 0.12, 0.34)])                  # blauw paneel met het logo
	for x: float in [-7.7, -3.3, 7.7]:
		d.append([Vector3(x, 1.6, e + 0.5), Vector3(0.6, 3.2, 0.6), Color(0.68, 0.68, 0.66)])
	for x: float in [3.6, 4.9, 6.2]:                             # de schuifdeur ernaast
		d.append([Vector3(x, 1.3, e + 0.14), Vector3(0.14, 2.6, 0.14), Shitea.GEEL])
	d.append([Vector3(4.9, 2.6, e + 0.14), Vector3(2.74, 0.16, 0.14), Shitea.GEEL])
	d.append([Vector3(4.9, 1.3, e + 0.1), Vector3(2.5, 2.5, 0.06), Color(0.35, 0.5, 0.62)])
	var midden := Vector3(0, 0, e + 0.05)                        # de draaideur
	d.append([midden + Vector3(0, 2.75, 0.35), Vector3(3.6, 0.4, 1.1), Shitea.GEEL])
	for i in 7:
		var a := PI * i / 6.0
		d.append([midden + Vector3(cos(a) * 1.7, 1.3, sin(a) * 0.85), Vector3(0.1, 2.6, 0.1), Shitea.GEEL])
	for a: float in [0.4, -0.4]:
		d.append([midden + Vector3(0, 1.3, 0.35), Vector3(3.0, 2.4, 0.05), Color(0.4, 0.56, 0.68), Vector3(0, a, 0)])


## De weg onder de winkel door: palen, roosters, betonnen randen en lampen.
func _onderdoor(d: Array) -> void:
	for m in Shitea.muren():
		if m[3] < 2:
			var c: Vector2 = m[0].get_center()
			d.append([Vector3(c.x, (m[1] + m[2]) * 0.5, c.y), Vector3(m[0].size.x, m[2] - m[1], m[0].size.y), [Color(0.62, 0.61, 0.58), Color(0.1, 0.11, 0.14)][m[3]]])
	var o := Shitea.ONDER
	d.append([Vector3(o.get_center().x, 3.95, o.position.y - 0.2), Vector3(o.size.x, 0.7, 0.6), Color(0.7, 0.69, 0.66)])
	for y: float in [-24.4, -18.4, -12.4]:                   # balken onder de vloer
		d.append([Vector3(o.get_center().x, 3.5, y), Vector3(o.size.x, 0.2, 0.5), Color(0.55, 0.54, 0.52)])
	var licht := []
	for x: float in [11.5, 16.5, 23.0]:
		for i in 4:
			licht.append([Vector3(x, 3.54, -27.8 + i * 6.1), Vector3(0.14, 0.07, 4.6), Color(1.0, 1.0, 0.94)])
	add_child(_licht(licht))


## De loopbrug van de garage naar verdieping 2: glas met witte schuine balken, en een schuifdeur aan het eind.
func _brug(d: Array) -> void:
	var b := Shitea.BRUG
	var c := b.get_center()
	var v := Shitea.BRUG_HOOG
	var wit := Color(0.9, 0.91, 0.92)
	d.append([Vector3(c.x, v - 0.15, c.y), Vector3(b.size.x, 0.3, b.size.y + 0.4), Color(0.7, 0.69, 0.66)])
	d.append([Vector3(c.x, v + 3.05, c.y), Vector3(b.size.x, 0.3, b.size.y + 0.4), Color(0.7, 0.69, 0.66)])
	for y: float in [b.position.y - 0.1, b.end.y + 0.1]:
		d.append([Vector3(c.x, v + 0.5, y), Vector3(b.size.x, 1.0, 0.16), Shitea.BLAUW])
		for i in 4:
			var hoek := Vector2(1.55, 1.9).angle() * (1.0 if i % 2 else -1.0)
			d.append([Vector3(b.position.x + 0.775 + i * 1.55, v + 1.95, y), Vector3(2.45, 0.16, 0.12), wit, Vector3(0, 0, hoek)])
			d.append([Vector3(b.position.x + i * 1.55, v + 1.95, y), Vector3(0.08, 1.9, 0.08), wit])
	var x := b.position.x
	d.append([Vector3(x + 0.05, v + 1.45, c.y), Vector3(0.1, 2.9, b.size.y), Shitea.GOUD])
	d.append([Vector3(x + 0.1, v + 2.62, c.y), Vector3(0.1, 0.5, b.size.y), Shitea.BLAUW])
	for k: float in [-0.55, 0.55]:                           # de schuifdeur
		d.append([Vector3(x + 0.12, v + 1.15, c.y + k), Vector3(0.08, 2.2, 0.98), Color(0.4, 0.56, 0.68)])
		d.append([Vector3(x + 0.14, v + 1.15, c.y + k * 1.95), Vector3(0.1, 2.3, 0.1), Shitea.GEEL])
	add_child(_licht([[Vector3(c.x, v + 2.86, c.y), Vector3(5.0, 0.07, 0.14), Color(1.0, 1.0, 0.94)]]))


## Lampen die altijd aan zijn: één mesh zonder licht of schaduw.
func _licht(d: Array) -> MeshInstance3D:
	var mi := _doos(d)
	(mi.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 120.0
	return mi


## Bomen en heggen voor de gevel.
func _groen(d: Array) -> void:
	for r in Shitea.heggen():
		var c := r.get_center()
		d.append([Vector3(c.x, 0.45, c.y), Vector3(r.size.x, 0.9, r.size.y), Color(0.2, 0.38, 0.16)])
		d.append([Vector3(c.x + 0.4, 0.5, c.y), Vector3(r.size.x * 0.5, 0.95, r.size.y + 0.1), Color(0.27, 0.45, 0.2)])
	var nr := 0
	for x in Shitea.BOMEN:
		var y := Shitea.BOOM_Y
		d.append([Vector3(x, 1.7, y), Vector3(0.26, 3.4, 0.26), Color(0.38, 0.3, 0.22)])
		for q: Array in [[Vector3(0, 4.2, 0), 2.7, 0.3], [Vector3(0.7, 4.9, 0.4), 1.9, 0.9], [Vector3(-0.7, 5.0, -0.2), 1.9, 1.4], [Vector3(0.1, 5.9, 0.1), 1.5, 0.6]]:
			d.append([Vector3(x, 0, y) + q[0], Vector3(q[1], q[1] * 0.75, q[1]), Color(0.36, 0.56, 0.2).darkened(0.08 * ((nr + int(q[1] * 3.0)) % 3)), Vector3(0.2, q[2] + nr, 0.15)])
		nr += 1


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
