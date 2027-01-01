class_name Oudjaar3D
extends Node3D
## Het Knalplein en al het vuurwerk in 3D. Elke knal is één plekje in een MultiMesh; de shader laat de sterren uitwaaieren,
## dus zelfs een lucht vol vuurwerk kost de processor bijna niets.

const ZIE := 260.0
const SPOOR := 4                             ## zoveel lichtjes achter elkaar per ster
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// INSTANCE_CUSTOM: leeftijd (s), 0 = bol en 1 = plaatje dat naar je toe kijkt, maat (m), 1 = wilg
varying vec3 kleur;
void vertex() {
	float oud = max(INSTANCE_CUSTOM.x - UV2.x * 0.08, 0.0);
	float wilg = INSTANCE_CUSTOM.w;
	float plat = step(0.5, INSTANCE_CUSTOM.y);
	vec3 rechts = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0001, INV_VIEW_MATRIX[0].z));
	vec3 weg = mix(VERTEX, rechts * VERTEX.x + vec3(0.0, VERTEX.y, 0.0), plat);
	vec3 p = MODEL_MATRIX[3].xyz + weg * INSTANCE_CUSTOM.z * (1.0 - exp(-oud * mix(2.4, 4.0, plat)));
	p.y -= oud * oud * mix(mix(0.9, 1.6, wilg), 0.12, plat);
	float duur = mix(mix(2.5, 3.1, plat), 3.9, wilg);
	float leeft = 1.0 - smoothstep(duur * 0.5, duur, INSTANCE_CUSTOM.x + UV2.y * 0.5);
	float glinster = 0.75 + 0.5 * sin(INSTANCE_CUSTOM.x * 38.0 + UV2.y * 90.0) * (1.0 - plat);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float groot = 0.8 * leeft * glinster * (1.0 - UV2.x * 0.2) * (1.0 - v.z * 0.011);
	v.xy += (UV - 0.5) * groot;
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	kleur = mix(COLOR.rgb, vec3(1.0), 0.55 * exp(-oud * 3.0)) * (1.0 - UV2.x * 0.2);
}
void fragment() {
	ALBEDO = kleur;
	ALPHA = 1.0 - smoothstep(0.15, 1.0, length(UV - 0.5) * 2.0);
}
"""
const CIJFERS := {"0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"], "2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "111", "001", "111"],
	"4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"], "6": ["111", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "111"]}

var spel: Spel
var _lucht: Array[MultiMeshInstance3D] = []  ## per Oudjaar.Soort
var _pijlen: MultiMeshInstance3D
var _plein := Node3D.new()
var _klok: Label3D
var _lampjes: MeshInstance3D
var _vonken: Array[MeshInstance3D] = []
var _bollen: MeshInstance3D


func start(s: Spel) -> void:
	spel = s
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	for soort in Oudjaar.Soort.size():
		_lucht.append(_veel(_vorm(soort), mat, Oudjaar.MAX_STERREN if soort < 3 else 8))
	var pijl := Kermis3D.blokken([[Vector3.ZERO, Vector3(0.16, 0.7, 0.16), Color(1.0, 0.9, 0.6)], [Vector3(0, -0.8, 0), Vector3(0.12, 1.0, 0.12), Color(1.0, 0.6, 0.2)], [Vector3(0, -1.8, 0), Vector3(0.07, 1.2, 0.07), Color(0.8, 0.35, 0.1)]])
	_pijlen = _veel(pijl, _licht(), Oudjaar.MAX_STERREN)
	_maak_plein()


func _licht() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_fog = true
	return m


func _veel(m: Mesh, mat: Material, aantal: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = aantal
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -100, -5000), Vector3(12000, 600, 12000))
	mi.visible = false
	add_child(mi)
	return mi


## De punten van een vuurwerkvorm, ongeveer 1 groot.
static func punten(soort: int) -> PackedVector3Array:
	var uit: PackedVector3Array = []
	match soort:
		Oudjaar.Soort.BOL, Oudjaar.Soort.WILG:
			for i in 64:
				var y := 1.0 - 2.0 * (i + 0.5) / 64.0
				uit.append(Vector3(cos(i * 2.39996) * sqrt(1.0 - y * y), y, sin(i * 2.39996) * sqrt(1.0 - y * y)) * (0.92 + 0.08 * sin(i * 7.0)))
		Oudjaar.Soort.RING:
			for i in 36:                                   # een schuine ring met een bolletje erin
				var h := i * TAU / 36.0
				uit.append(Vector3(cos(h), sin(h) * 0.35, sin(h) * 0.94))
			for i in 16:
				var y := 1.0 - 2.0 * (i + 0.5) / 16.0
				uit.append(Vector3(cos(i * 2.4) * sqrt(1.0 - y * y), y, sin(i * 2.4) * sqrt(1.0 - y * y)) * 0.4)
		Oudjaar.Soort.HART:
			for i in 44:
				var h := i * TAU / 44.0
				uit.append(Vector3(16.0 * pow(sin(h), 3.0), 13.0 * cos(h) - 5.0 * cos(2.0 * h) - 2.0 * cos(3.0 * h) - cos(4.0 * h), 0) / 16.0)
		Oudjaar.Soort.LACH:
			for i in 36:
				uit.append(Vector3(cos(i * TAU / 36.0), sin(i * TAU / 36.0), 0))
			for i in 11:
				var h := PI * (1.15 + 0.07 * i)
				uit.append(Vector3(cos(h), sin(h), 0) * 0.6)
			for k: float in [-0.35, 0.35]:
				for i in 4:
					uit.append(Vector3(k + (i % 2) * 0.09, 0.3 + (i / 2) * 0.12, 0))
		Oudjaar.Soort.JAAR, Oudjaar.Soort.HONDERD:
			var t := str(Oudjaar.jaar()) if soort == Oudjaar.Soort.JAAR else "100"
			for n in t.length():
				var r: Array = CIJFERS[t[n]]
				for y in 9:                                # halve stapjes: dan staan de punten dichter op elkaar
					for x in 5:
						var a := Vector2i(x / 2, y / 2)
						var b := Vector2i((x + 1) / 2, (y + 1) / 2)
						if r[a.y][a.x] == "1" and r[b.y][b.x] == "1" and (x % 2 == 0 or y % 2 == 0):
							uit.append(Vector3((n - (t.length() - 1) * 0.5) * 0.62 + (x - 2) * 0.105, (4 - y) * 0.12, 0))
	return uit


func _vorm(soort: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alle := punten(soort)
	var spoor := 2 if soort >= Oudjaar.Soort.JAAR else SPOOR
	for i in alle.size():
		var gok := fposmod(sin(i * 12.9898) * 43758.5, 1.0)
		for k in spoor:
			for hoek: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_color(Color.WHITE)
				st.set_uv(hoek)
				st.set_uv2(Vector2(k * 1.6 if soort == Oudjaar.Soort.WILG else float(k), gok))
				st.add_vertex(alle[i])
	return st.commit()


func _vast(d: Array, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = mat if mat else Kermis3D.verf()
	mi.visibility_range_end = ZIE
	_plein.add_child(mi)
	return mi


func _maak_plein() -> void:
	_plein.position = Vector3(Knalplein.MIDDEN.x, Knalplein.VLOER, Knalplein.MIDDEN.y)
	add_child(_plein)
	var d := []
	var t := Knalplein.TERREIN
	var tegel := Color(0.62, 0.56, 0.52)
	d.append([Vector3(0, -0.18, t.get_center().y), Vector3(t.size.x, 0.42, t.size.y), tegel])
	d.append([Vector3(Knalplein.PAD.get_center().x, -0.2, Knalplein.PAD.get_center().y), Vector3(Knalplein.PAD.size.x, 0.42, Knalplein.PAD.size.y), tegel.darkened(0.08)])
	for i in 6:                                        # een patroon van donkere en lichte banen
		d.append([Vector3(-12.5 + i * 5.0, -0.16, -6.5), Vector3(1.2, 0.42, 27.0), tegel.lightened(0.18)])
	d.append([Vector3(0, -0.155, 12.6), Vector3(28.0, 0.42, 10.6), Color(0.45, 0.42, 0.42)])
	for h: Array in Knalplein.hekken():
		var m: Vector2 = (h[0] + h[1]) * 0.5
		var lang: float = h[1].x - h[0].x
		for y: float in [0.45, 0.95]:
			d.append([Vector3(m.x, y, m.y), Vector3(lang, 0.12, 0.08), Color(0.95, 0.8, 0.15) if y > 0.5 else Color(0.85, 0.2, 0.15)])
		for i in 5:
			d.append([Vector3(h[0].x + lang * i / 4.0, 0.5, m.y), Vector3(0.12, 1.0, 0.12), Color(0.25, 0.25, 0.28)])
	for i in Knalplein.DOZEN.size():
		var p: Vector2 = Knalplein.DOZEN[i]
		var kleur: Color = Oudjaar.KLEUREN[i % 6].darkened(0.2)
		d.append([Vector3(p.x, 0.36, p.y), Vector3(1.2, 0.7, 0.9), kleur])
		d.append([Vector3(p.x, 0.4, p.y), Vector3(1.24, 0.2, 0.94), Color(1.0, 0.9, 0.3)])
		for k in 6:
			d.append([Vector3(p.x - 0.36 + (k % 3) * 0.36, 0.78, p.y - 0.2 + (k / 3) * 0.4), Vector3(0.22, 0.2, 0.22), Color(0.2, 0.18, 0.2)])
	# De klok: twee poten en een grote zwarte bak.
	var k := Knalplein.KLOK
	for x: float in [-1.2, 1.2]:
		d.append([Vector3(k.x + x, 3.0, k.y), Vector3(0.5, 6.0, 0.6), Knalplein.LETTER.darkened(0.2)])
	d.append([Vector3(k.x, 7.4, k.y), Vector3(7.4, 3.4, 0.9), Color(0.08, 0.07, 0.1)])
	d.append([Vector3(k.x, 9.25, k.y), Vector3(7.8, 0.3, 1.1), Knalplein.LETTER])
	d.append([Vector3(k.x, 5.6, k.y), Vector3(7.8, 0.3, 1.1), Knalplein.LETTER])
	# De oliebollenkraam van Ollie, open aan de kant van het plein.
	var r := Knalplein.KRAAM
	var c := r.get_center()
	d.append([Vector3(c.x, 0.55, c.y), Vector3(r.size.x, 1.1, r.size.y), Color(0.85, 0.25, 0.2)])
	d.append([Vector3(r.end.x + 0.1, 1.12, c.y), Vector3(0.7, 0.08, r.size.y), Color(0.95, 0.93, 0.88)])
	d.append([Vector3(r.position.x + 0.1, 1.7, c.y), Vector3(0.2, 2.2, r.size.y), Color(0.95, 0.9, 0.75)])
	for y: float in [r.position.y + 0.1, r.end.y - 0.1]:
		d.append([Vector3(c.x, 1.7, y), Vector3(r.size.x, 2.2, 0.2), Color(0.95, 0.9, 0.75)])
	for i in 7:
		d.append([Vector3(c.x + 0.4, 2.95 - 0.02 * (i % 2), r.position.y + (i + 0.5) * r.size.y / 7.0), Vector3(r.size.x + 1.4, 0.14, r.size.y / 7.0), Color(0.85, 0.25, 0.2) if i % 2 == 0 else Color(0.97, 0.95, 0.9), Vector3(0, 0, -0.08)])
	# De tafel van de eetwedstrijd.
	var e := Knalplein.TAFEL.get_center()
	d.append([Vector3(e.x, 0.72, e.y), Vector3(Knalplein.TAFEL.size.x, 0.1, 1.2), Color(0.97, 0.95, 0.9)])
	d.append([Vector3(e.x, 0.4, e.y), Vector3(5.8, 0.6, 1.0), Color(0.25, 0.4, 0.75)])
	for p: Vector2 in Knalplein.PALEN:
		d.append([Vector3(p.x, 2.5, p.y), Vector3(0.16, 5.0, 0.16), Color(0.3, 0.3, 0.33)])
	_vast(d)
	var b := []                                         # bergen oliebollen, met poedersuiker
	for q: Array in [[Vector3(r.end.x + 0.1, 1.2, c.y - 1.2), 9], [Vector3(r.end.x + 0.1, 1.2, c.y + 0.9), 9], [Vector3(e.x - 2.0, 0.82, e.y), 9], [Vector3(e.x, 0.82, e.y), 9], [Vector3(e.x + 1.8, 0.82, e.y), 9]]:
		for i in q[1]:
			var laag: int = 0 if i < 5 else 1 if i < 8 else 2
			var h: float = i * 1.35
			var p: Vector3 = q[0] + Vector3(cos(h) * (0.26 - laag * 0.09), 0.08 + laag * 0.17, sin(h) * (0.26 - laag * 0.09))
			b.append([p, Vector3(0.2, 0.19, 0.2), Color(0.68, 0.42, 0.18).darkened(0.1 * (i % 3)), Vector3(i, i * 0.7, 0.4)])
			b.append([p + Vector3(0, 0.09, 0), Vector3(0.13, 0.05, 0.13), Color(0.98, 0.97, 0.95), Vector3(0, i, 0)])
	_bollen = _vast(b)
	_bollen.visibility_range_end = 60.0
	var l := []                                         # snoeren met lampjes
	for q: Array in [[0, 3], [1, 2], [2, 5], [3, 4], [0, 1], [2, 3]]:
		var van: Vector2 = Knalplein.PALEN[q[0]]
		var naar: Vector2 = Knalplein.PALEN[q[1]]
		var n := roundi(van.distance_to(naar) / 1.5)
		for i in range(1, n):
			var u := float(i) / n
			var p := van.lerp(naar, u)
			l.append([Vector3(p.x, 4.9 - 1.3 * sin(u * PI), p.y), Vector3.ONE * 0.13, Oudjaar.KLEUREN[(i + q[0]) % 6]])
	_lampjes = _vast(l, _licht())
	_lampjes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p: Vector2 in Knalplein.DOZEN:                   # aan een vastgemaakte lont zit een groen lampje
		var v := _vast([[Vector3(p.x, 1.15, p.y - 0.5), Vector3.ONE * 0.26, Color(0.3, 1.0, 0.35), Vector3(0.6, 0.6, 0)], [Vector3(p.x, 0.75, p.y - 0.5), Vector3(0.05, 0.7, 0.05), Color(1.0, 0.7, 0.2)]], _licht())
		_vonken.append(v)
	_klok = _label("", Vector3(k.x, 7.2, k.y - 0.48), 2.7, Color(1.0, 0.35, 0.2), PI)
	_label("KNALPLEIN", Vector3(k.x, 8.75, k.y - 0.48), 0.7, Color(1.0, 0.85, 0.4), PI)
	_label("OLLIE'S OLIEBOLLEN", Vector3(r.end.x + 0.6, 3.3, c.y), 0.55, Color(1.0, 0.92, 0.7), PI * 0.5)
	_label("WIE EET DE MEESTE?", Vector3(e.x, 0.42, e.y + 0.52), 0.34, Color(1.0, 0.92, 0.7), 0.0)


func _label(tekst: String, waar: Vector3, groot: float, kleur: Color, draai: float) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 96
	l.outline_size = 10
	l.pixel_size = groot / 96.0
	l.modulate = kleur
	l.outline_modulate = Color(0.12, 0.04, 0.05)
	l.double_sided = false
	l.position = waar
	l.rotation.y = draai
	l.visibility_range_end = 160.0
	_plein.add_child(l)
	return l


func _process(_dt: float) -> void:
	if spel == null:
		return
	var o := spel.oudjaar
	var aantal := [0, 0, 0, 0, 0, 0, 0]
	for s in o.sterren:
		var mm := _lucht[s.soort].multimesh
		var n: int = aantal[s.soort]
		if n >= mm.instance_count:
			continue
		mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, s.p))
		mm.set_instance_color(n, s.kleur)
		mm.set_instance_custom_data(n, Color(s.t, 1.0 if s.soort >= Oudjaar.Soort.HART else 0.0, s.maat, 1.0 if s.soort == Oudjaar.Soort.WILG else 0.0))
		aantal[s.soort] += 1
	for i in _lucht.size():
		_lucht[i].multimesh.visible_instance_count = aantal[i]
		_lucht[i].visible = aantal[i] > 0
	_pijlen.visible = not o.pijlen.is_empty()
	_pijlen.multimesh.visible_instance_count = o.pijlen.size()
	for i in o.pijlen.size():
		var q := o.pijlen[i]
		_pijlen.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(q.p.x + sin(q.h * 0.9) * 0.25, q.h, q.p.y)))
		_pijlen.multimesh.set_instance_color(i, Color.WHITE)
	_plein.visible = spel.speler_pos().distance_to(Knalplein.MIDDEN) < ZIE + 20.0
	if not _plein.visible:
		return
	var t := o.klok()
	if _klok.text != t:
		_klok.text = t
	for i in _vonken.size():
		_vonken[i].visible = o.lonten[i] and o.fase == Oudjaar.Fase.AFTELLEN
