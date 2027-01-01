class_name Spookschip3D
extends Node3D
## Het spookschip in 3D: romp, zeilen, kapitein Zwartneus, de spoken en de ligstoel op het strand. Gemaakt als je voor het eerst in de buurt komt.

const ZIE := 420.0
const HOUT := Color(0.16, 0.3, 0.27)
const LICHT := Color(0.35, 0.95, 0.65)

var spel: Spel
var _schip: Node3D
var _lamp: OmniLight3D
var _kapitein: Poppetje3D
var _hoed: MeshInstance3D
var _muts: Node3D
var _spoken: Array[Node3D] = []
var _touw: MeshInstance3D
var _stoel: MeshInstance3D
var _tijd := 0.0


func start(s: Spel) -> void:
	spel = s


func _process(dt: float) -> void:
	_tijd += dt
	var k := spel.spookschip
	var waar := spel.speler_pos()
	var bij_stoel := waar.distance_to(k.stoel) < 90.0
	if bij_stoel and _stoel == null:
		_maak_stoel()
	if _stoel:
		_stoel.visible = bij_stoel
	var zie := k.er_is() and waar.distance_to(k.pos()) < minf(ZIE, Instellingen.kijkafstand)
	if zie and _schip == null:
		_maak()
	if _schip == null:
		return
	_schip.visible = zie
	if not zie:
		return
	var w := k.plaats(0.0, 0.0, 0.0)
	_schip.position = Vector3(w[0].x, w[1], w[0].y)
	_schip.rotation.y = -float(w[2])
	_lamp.visible = k.aan_dek()
	_touw.visible = k.boot != null
	# De kapitein zweeft; slaapt hij, dan hangt hij scheef.
	var p := k.kapitein
	_kapitein.visible = waar.distance_to(k.pos()) < 90.0
	p.pos = Spookschip.ZWARTNEUS
	p.hoogte = 0.16 + 0.1 * sin(_tijd * 1.6)
	p.hoek = 0.0
	if k.aan_dek() and not k.slaapt:
		p.hoek = (Vector2(k.u, k.y) - p.pos).angle()
	p.juicht = not k.slaapt and fposmod(_tijd, 7.0) < 1.3        # uitrekken en gapen
	_hoed.visible = not k.slaapt
	_muts.visible = k.slaapt
	_hoed.position = Vector3(p.pos.x, p.hoogte + 1.96, p.pos.y)
	_hoed.rotation.y = -p.hoek
	_muts.position = Vector3(p.pos.x, p.hoogte, p.pos.y)
	for i in _spoken.size():
		var m := _spoken[i]
		m.visible = i < k.spoken.size() and k.spoken[i].groot > 0.01
		if not m.visible:
			continue
		var s := k.spoken[i]
		m.position = Vector3(s.pos.x, 0.25 + 0.12 * sin(_tijd * 2.5 + i), s.pos.y)
		m.rotation = Vector3(0.0, -s.hoek, 0.25 * sin(_tijd * 14.0) if s.staat == Spookschip.Staat.LACH else 0.0)
		m.scale = Vector3.ONE * maxf(0.02, s.groot) * (1.35 if s.staat == Spookschip.Staat.LACH else 1.0)
		m.get_child(1).visible = s.staat != Spookschip.Staat.SCHAAM      # ogen
		m.get_child(2).visible = s.staat == Spookschip.Staat.SCHAAM      # handjes ervoor
		m.get_child(3).visible = s.ding == 0
		m.get_child(4).visible = s.ding == 1
		m.get_child(5).visible = s.ding == 2


static func _gloei(kleur: Color, doorzichtig := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = kleur
	if doorzichtig:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _mesh(mesh: Mesh, mat: Material, ouder: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ouder.add_child(mi)
	return mi


func _maak_stoel() -> void:
	var hout := Color(0.6, 0.42, 0.25)
	var d := []
	for i in 6:                                   # gestreept doek
		d.append([Vector3(0.0, 0.42, -0.3 + i * 0.12), Vector3(1.1, 0.05, 0.12), Color(0.95, 0.95, 0.9) if i % 2 else Color(0.85, 0.2, 0.2)])
		d.append([Vector3(-0.75, 0.72, -0.3 + i * 0.12), Vector3(0.75, 0.05, 0.12), Color(0.95, 0.95, 0.9) if i % 2 else Color(0.85, 0.2, 0.2), Vector3(0, 0, -0.95)])
	for z: float in [-0.38, 0.38]:
		d.append([Vector3(0, 0.38, z), Vector3(1.2, 0.07, 0.06), hout])
		d.append([Vector3(0.5, 0.18, z), Vector3(0.07, 0.4, 0.06), hout])
		d.append([Vector3(-0.5, 0.18, z), Vector3(0.07, 0.4, 0.06), hout])
	_stoel = _mesh(Kermis3D.blokken(d), Kermis3D.verf(), self)
	var k := spel.spookschip
	_stoel.position = Vector3(k.stoel.x, spel.terrein.hoogte(k.stoel), k.stoel.y)
	_stoel.rotation.y = -k._stoel_hoek


func _maak() -> void:
	_schip = Node3D.new()
	_schip.name = "Schip"
	add_child(_schip)
	var verf := StandardMaterial3D.new()          # hout dat zelf een beetje groen licht geeft
	verf.vertex_color_use_as_albedo = true
	verf.vertex_color_is_srgb = true
	verf.emission_enabled = true
	verf.emission = Color(0.03, 0.12, 0.09)
	_mesh(_romp(), verf, _schip)
	var d := []
	var donker := HOUT.darkened(0.35)
	for m: Array in [[4.5, 11.5, 4.3], [-4.0, 10.0, 3.8]]:          # masten met ra's
		d.append([Vector3(m[0], m[1] * 0.5, 0), Vector3(0.45, m[1], 0.45), donker])
		d.append([Vector3(m[0], m[1] - 1.2, 0), Vector3(0.2, 0.2, m[2] * 2.0), donker])
		d.append([Vector3(m[0], 3.6, 0), Vector3(0.2, 0.2, m[2] * 2.0 + 0.8), donker])
	d.append([Vector3(4.5, 9.0, 0), Vector3(1.3, 0.7, 1.3), HOUT])              # kraaiennest
	d.append([Vector3(14.6, 1.5, 0), Vector3(5.0, 0.3, 0.3), donker, Vector3(0, 0, 0.32)])      # boegspriet
	d.append([Vector3(0.3, 0.14, -0.2), Vector3(1.8, 0.28, 1.8), donker])       # het luik
	for i in 4:
		d.append([Vector3(-0.35 + i * 0.43, 0.3, -0.2), Vector3(0.1, 0.06, 1.7), HOUT.lightened(0.2)])
	for h: float in [0.0, 0.4]:                   # een ton
		d.append([Vector3(7.6, 0.45, 1.3), Vector3(0.95, 0.9, 0.95), HOUT.lightened(0.12), Vector3(0, h * 2.0, 0)])
	d.append([Vector3(7.6, 0.6, 1.3), Vector3(1.05, 0.1, 1.05), donker])
	for u: float in [-6.5, 2.2]:                  # kanonnen
		for kant: float in [-1.0, 1.0]:
			d.append([Vector3(u, 0.4, kant * 3.3), Vector3(0.4, 0.4, 1.5), Color(0.08, 0.12, 0.12)])
			d.append([Vector3(u, 0.15, kant * 3.1), Vector3(0.7, 0.3, 0.8), donker])
	for i in 8:                                   # het stuurrad, dwars op het schip
		var a := i * TAU / 8.0
		d.append([Vector3(-8.6, 1.15 + sin(a) * 0.36, cos(a) * 0.36), Vector3(0.08, 0.75, 0.07), HOUT.lightened(0.3), Vector3(PI * 0.5 - a, 0, 0)])
		d.append([Vector3(-8.6, 1.15 + sin(a) * 0.5, cos(a) * 0.5), Vector3(0.1, 0.42, 0.1), HOUT.lightened(0.15), Vector3(-a, 0, 0)])
	d.append([Vector3(-8.5, 0.55, 0), Vector3(0.3, 1.1, 0.3), donker])
	_mesh(Kermis3D.blokken(d), verf, _schip)
	# Lampen en een doodshoofd met slaapogen op het zeil: die geven licht.
	var l := []
	for q: Vector3 in [Vector3(-12.4, 2.2, 2.6), Vector3(-12.4, 2.2, -2.6), Vector3(4.5, 2.6, 0.45), Vector3(12.2, 1.6, 0.0)]:
		l.append([q, Vector3(0.28, 0.4, 0.28), LICHT])
	for i in 5:                                   # raampjes in de romp
		for kant: float in [-1.0, 1.0]:
			l.append([Vector3(-9.0 + i * 2.9, -1.2, kant * (Spookschip.BREED - 0.12)), Vector3(0.6, 0.45, 0.1), Color(0.5, 1.0, 0.55)])
	_mesh(Kermis3D.blokken(l), _gloei(Color.WHITE), _schip)
	var zeil := SurfaceTool.new()
	zeil.begin(Mesh.PRIMITIVE_TRIANGLES)
	_zeil(zeil, 4.7, 4.0, 10.1, 4.2)
	_zeil(zeil, -3.8, 4.0, 8.7, 3.7)
	_mesh(zeil.commit(), _gloei(Color(1, 1, 1, 0.5), true), _schip)
	var k := Color(0.03, 0.1, 0.09)
	var schedel := [[Vector3(6.1, 7.6, 0), Vector3(0.06, 1.7, 2.0), Color(0.8, 1.0, 0.9)], [Vector3(6.1, 6.5, 0), Vector3(0.06, 0.8, 1.2), Color(0.8, 1.0, 0.9)]]
	for kant: float in [-1.0, 1.0]:
		schedel.append([Vector3(6.1, 7.5, kant * 0.5), Vector3(0.1, 0.12, 0.6), k, Vector3(0.12 * kant, 0, 0)])      # dichte ogen
		schedel.append([Vector3(6.05, 6.0, 0), Vector3(0.05, 0.25, 3.4), Color(0.8, 1.0, 0.9), Vector3(0.4 * kant, 0, 0)])
	schedel.append([Vector3(6.1, 7.0, 0), Vector3(0.1, 0.3, 0.3), k])            # en een zwarte neus
	_mesh(Kermis3D.blokken(schedel), _gloei(Color.WHITE), _schip)
	_touw = _mesh(Kermis3D.blokken([[Vector3(Spookschip.TOUW.x - 0.4, -0.7, Spookschip.BREED + 0.5), Vector3(0.07, 3.1, 0.07), Color(0.8, 0.7, 0.45), Vector3(-0.35, 0, 0)]]), Kermis3D.verf(), _schip)
	var bij_touw := [[Vector3(Spookschip.TOUW.x, 0.65, Spookschip.BREED - 0.1), Vector3(0.5, 0.35, 0.35), Color(0.95, 0.85, 0.5)]]
	_mesh(Kermis3D.blokken(bij_touw), _gloei(Color.WHITE), _schip)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, 5.0, 0)
	_lamp.omni_range = 18.0
	_lamp.light_color = Color(0.6, 1.0, 0.8)
	_lamp.light_energy = 1.3
	_schip.add_child(_lamp)
	_maak_kapitein()
	for i in 6:
		_spoken.append(_maak_spook())


func _maak_kapitein() -> void:
	_kapitein = Poppetje3D.new()
	_schip.add_child(_kapitein)
	_kapitein.start(spel.spookschip.kapitein)
	var zwart := Color(0.06, 0.1, 0.12)
	_hoed = _mesh(Kermis3D.blokken([[Vector3.ZERO, Vector3(0.38, 0.1, 0.74), zwart], [Vector3(0, 0.13, 0), Vector3(0.28, 0.24, 0.42), zwart], [Vector3(0.16, 0.12, 0), Vector3(0.04, 0.14, 0.15), Color(0.8, 1, 0.9)],
		[Vector3(0.17, -0.19, 0), Vector3(0.12, 0.1, 0.1), Color(0.02, 0.02, 0.03)]]), Kermis3D.verf(), _schip)      # en zijn zwarte neus
	# Slaapmuts, inktvis onder zijn arm en het nachtlampje.
	var d := [[Vector3(0, 1.96, 0), Vector3(0.36, 0.16, 0.36), Color(0.9, 0.9, 1.0)], [Vector3(-0.08, 2.1, 0), Vector3(0.28, 0.2, 0.28), Color(0.3, 0.45, 0.9)], [Vector3(-0.24, 2.18, 0), Vector3(0.3, 0.14, 0.16), Color(0.3, 0.45, 0.9), Vector3(0, 0, 0.5)],
		[Vector3(-0.4, 2.06, 0), Vector3(0.13, 0.13, 0.13), Color.WHITE], [Vector3(0.17, 1.77, 0), Vector3(0.12, 0.1, 0.1), Color(0.02, 0.02, 0.03)]]
	d.append_array(_inktvis(Vector3(0.28, 1.15, 0.12)))
	_muts = Node3D.new()
	_schip.add_child(_muts)
	_mesh(Kermis3D.blokken(d), Kermis3D.verf(), _muts)
	_mesh(Kermis3D.blokken([[Vector3(0.5, 0.35, 0.8), Vector3(0.25, 0.3, 0.25), Color(1.0, 0.9, 0.45)]]), _gloei(Color.WHITE), _muts)
	var z := Label3D.new()
	z.text = "Z z z"
	z.font_size = 72
	z.pixel_size = 0.006
	z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	z.position = Vector3(0, 2.6, 0)
	z.modulate = Color(0.8, 1.0, 0.9)
	_muts.add_child(z)


static func _inktvis(p: Vector3) -> Array:
	var paars := Color(0.75, 0.35, 0.8)
	var d := [[p, Vector3(0.24, 0.26, 0.24), paars], [p + Vector3(0.13, 0.04, 0.06), Vector3(0.03, 0.06, 0.05), Color.WHITE], [p + Vector3(0.13, 0.04, -0.06), Vector3(0.03, 0.06, 0.05), Color.WHITE]]
	for i in 4:
		d.append([p + Vector3(0.06 if i % 2 else -0.06, -0.22, -0.09 + i * 0.06), Vector3(0.05, 0.24, 0.05), paars.lightened(0.15), Vector3(0.2 * (i - 1.5), 0, 0)])
	return d


## Een wit laken met een bol hoofd. Kinderen: laken, ogen, handjes, en de drie slaapspullen.
func _maak_spook() -> Node3D:
	var n := Node3D.new()
	n.visible = false
	_schip.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ringen := [[1.75, 0.0], [1.68, 0.2], [1.5, 0.33], [1.25, 0.38], [0.8, 0.42], [0.35, 0.5], [0.0, 0.58]]
	for i in ringen.size() - 1:
		for j in 12:
			var hoeken := [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]
			for h: Array in hoeken:
				var r: Array = ringen[h[0]]
				var a: float = h[1] * TAU / 12.0
				var golf := 0.1 * sin(a * 4.0) * float(h[0]) / 6.0
				st.set_color(Color(0.95, 1.0, 0.97).lerp(Color(0.35, 0.8, 0.65), 1.0 - float(r[0]) / 1.75 + 0.18 * absf(sin(a))))
				st.add_vertex(Vector3(cos(a) * (r[1] + golf), r[0], sin(a) * (r[1] + golf)))
	_mesh(st.commit(), _gloei(Color(1, 1, 1, 0.85), true), n)
	var zwart := Color(0.03, 0.06, 0.08)
	_mesh(Kermis3D.blokken([[Vector3(0.34, 1.42, 0.13), Vector3(0.06, 0.2, 0.12), zwart], [Vector3(0.34, 1.42, -0.13), Vector3(0.06, 0.2, 0.12), zwart], [Vector3(0.38, 1.12, 0), Vector3(0.06, 0.16, 0.16), zwart]]), _gloei(Color.WHITE), n)
	_mesh(Kermis3D.blokken([[Vector3(0.4, 1.4, 0.14), Vector3(0.12, 0.24, 0.22), Color(0.85, 1.0, 0.93)], [Vector3(0.4, 1.4, -0.14), Vector3(0.12, 0.24, 0.22), Color(0.85, 1.0, 0.93)],
		[Vector3(0.36, 1.18, 0.2), Vector3(0.06, 0.08, 0.12), Color(1.0, 0.55, 0.65)], [Vector3(0.36, 1.18, -0.2), Vector3(0.06, 0.08, 0.12), Color(1.0, 0.55, 0.65)]]), _gloei(Color.WHITE), n)
	_mesh(Kermis3D.blokken([[Vector3(0, 1.74, 0), Vector3(0.4, 0.14, 0.4), Color.WHITE], [Vector3(-0.08, 1.9, 0), Vector3(0.3, 0.24, 0.3), Color(0.3, 0.45, 0.9)], [Vector3(-0.3, 1.94, 0), Vector3(0.3, 0.14, 0.16), Color(0.3, 0.45, 0.9), Vector3(0, 0, 0.5)], [Vector3(-0.46, 1.84, 0), Vector3(0.14, 0.14, 0.14), Color.WHITE]]), _gloei(Color.WHITE), n)
	_mesh(Kermis3D.blokken(_inktvis(Vector3(0.5, 0.85, 0.3))), _gloei(Color.WHITE), n)
	_mesh(Kermis3D.blokken([[Vector3(0.5, 0.85, 0.3), Vector3(0.26, 0.3, 0.26), Color(1.0, 0.9, 0.4)], [Vector3(0.5, 0.66, 0.3), Vector3(0.14, 0.12, 0.14), Color(0.6, 0.4, 0.2)], [Vector3(0.5, 1.02, 0.3), Vector3(0.1, 0.08, 0.1), Color(0.6, 0.4, 0.2)]]), _gloei(Color.WHITE), n)
	return n


## Een bol zeil met scheuren aan de onderkant.
func _zeil(st: SurfaceTool, u: float, laag: float, hoog: float, half: float) -> void:
	const N := 8
	for i in N:
		for j in 4:
			for h: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var a := float(h[0]) / N
				var b := float(h[1]) / 4.0
				var onder := laag + (0.9 if h[0] % 2 == 1 else 0.0)
				st.set_color(Color(0.55, 0.95, 0.8).lerp(Color(0.25, 0.6, 0.5), b * 0.6 + 0.3 * (h[0] % 2)))
				st.add_vertex(Vector3(u + 1.3 * sin(a * PI) * sin(b * PI * 0.8 + 0.3), lerpf(onder, hoog, b), lerpf(-half, half, a)))


## De romp: doorsneden van achter naar voren, met een dek en een reling.
func _romp() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var us: Array[float] = [-13.0, -8.0, -3.0, 3.0, 6.0, 8.5, 10.5, 12.0, 13.0]
	var rijen := []
	for u in us:
		var b := maxf(0.05, Spookschip.halve(u))
		var boeg := smoothstep(5.0, 13.0, u) * 0.9 + smoothstep(-6.0, -13.0, u) * 0.7
		rijen.append([Vector3(u, 0.85 + boeg, b), Vector3(u, 0.0, b), Vector3(u - 0.1, -1.6, b * 0.96), Vector3(u - maxf(0.0, u - 6.0) * 0.2, -3.6, b * 0.55)])
	for i in us.size() - 1:
		for j in 3:
			for kant: float in [1.0, -1.0]:
				var a: Vector3 = rijen[i][j]
				var b: Vector3 = rijen[i + 1][j]
				var c: Vector3 = rijen[i + 1][j + 1]
				var d: Vector3 = rijen[i][j + 1]
				var kleur := HOUT.lightened(0.1) if j == 0 else HOUT.darkened(0.15 * j + 0.06 * (i % 2))
				var s := Vector3(1, 1, kant)
				_vlak(st, a * s, b * s, c * s, d * s, kleur, kant < 0.0)
				if j == 0:                                 # ook de binnenkant van de reling
					var dik := Vector3(0, 0, -0.14)
					_vlak(st, (a + dik) * s, (b + dik) * s, (c + dik) * s, (d + dik) * s, kleur.darkened(0.15), kant > 0.0)
					_vlak(st, (a + dik) * s, (b + dik) * s, b * s, a * s, kleur.lightened(0.2), kant < 0.0)
		for n in 6:                                        # planken
			var v0 := lerpf(-1.0, 1.0, n / 6.0)
			var v1 := lerpf(-1.0, 1.0, (n + 1) / 6.0)
			var p0: Vector3 = rijen[i][1]
			var p1: Vector3 = rijen[i + 1][1]
			_vlak(st, Vector3(p0.x, 0, p0.z * v0), Vector3(p1.x, 0, p1.z * v0), Vector3(p1.x, 0, p1.z * v1), Vector3(p0.x, 0, p0.z * v1), HOUT.lightened(0.16 if n % 2 else 0.24), false)
	var achter: Array = rijen[0]
	for j in 3:
		var a: Vector3 = achter[j]
		var d: Vector3 = achter[j + 1]
		var m := Vector3(1, 1, -1)
		_vlak(st, a * m, a, d, d * m, HOUT.darkened(0.1 * j), false)
		if j == 0:
			_vlak(st, a * m + Vector3(0.14, 0, 0), a + Vector3(0.14, 0, 0), d + Vector3(0.14, 0, 0), d * m + Vector3(0.14, 0, 0), HOUT, true)
	return st.commit()


## Een vierkant, met de klok mee van buiten gezien.
func _vlak(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, kleur: Color, om: bool) -> void:
	var n := (c - a).cross(b - a).normalized() * (-1.0 if om else 1.0)
	st.set_color(kleur)
	st.set_normal(n)
	for p: Vector3 in ([a, c, b, a, d, c] if om else [a, b, c, a, c, d]):
		st.add_vertex(p)
