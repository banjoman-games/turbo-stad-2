class_name Achtbaan3D
extends Node3D
## De Maagomkeerder in 3D. De baan is in stukken van ~100 m gemaakt: van dichtbij met rails en dwarsbalken, van veraf alleen
## een dikke streep. Elke wagen heeft twee groepjes passagiers: rustig en gillend. Leest alleen uit Spel.

const DICHTBIJ := 170.0
const ZIE := 900.0
const DELEN := 8
const SPOOR := 0.5                    ## de rails liggen zover naast het midden
const HUID := [Color(0.93, 0.73, 0.58), Color(0.55, 0.37, 0.25), Color(0.96, 0.8, 0.68), Color(0.72, 0.5, 0.36)]

var spel: Spel
var _wagens: Array[Node3D] = []
var _rustig: Array[MeshInstance3D] = []
var _gil: Array[MeshInstance3D] = []
var _scherm: MeshInstance3D
var _toont := {}


func start(s: Spel) -> void:
	spel = s
	for i in DELEN:
		var a := Achtbaan.lengte * i / DELEN
		var b := Achtbaan.lengte * (i + 1) / DELEN
		var midden := Achtbaan.stand((a + b) * 0.5).origin
		_erbij(_baan(a, b, midden, true), midden, 0.0, DICHTBIJ)
		_erbij(_baan(a, b, midden, false), midden, DICHTBIJ, ZIE)
	var palen := []
	for p: Array in spel.gebouwen.achtbaan.palen:
		var dik := clampf((p[2] - p[1]) * 0.02, 0.45, 0.9)
		palen.append([Vector3(p[0].x, (p[1] + p[2]) * 0.5, p[0].y), Vector3(dik, p[2] - p[1], dik), Achtbaan.WIT])
	_erbij(Kermis3D.blokken(palen), Vector3.ZERO, 0.0, 0.0)
	_station()
	for i in Achtbaan.WAGENS:
		_maak_wagen(i)
	_process(0.0)


func _erbij(m: Mesh, plek: Vector3, van: float, tot: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Kermis3D.verf()
	mi.position = plek
	mi.visibility_range_begin = van
	mi.visibility_range_end = tot
	add_child(mi)
	return mi


# ---------------------------------------------------------------- de baan

## Een balk van a naar b met een vierkante doorsnede: plek (y omhoog, z opzij) en maat, meegedraaid met de baan.
static func _balk(st: SurfaceTool, a: Transform3D, b: Transform3D, mid: Vector2, maat: Vector2, kleur: Color) -> void:
	var h := maat * 0.5
	var hoeken := [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]
	var kanten := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	st.set_color(kleur)
	for i in 4:
		var p: Vector2 = mid + hoeken[i]
		var q: Vector2 = mid + hoeken[(i + 1) % 4]
		var n: Vector2 = kanten[i]
		var a1 := a * Vector3(0, p.x, p.y)
		var a2 := a * Vector3(0, q.x, q.y)
		var b1 := b * Vector3(0, p.x, p.y)
		var b2 := b * Vector3(0, q.x, q.y)
		var na := a.basis * Vector3(0, n.x, n.y)
		var nb := b.basis * Vector3(0, n.x, n.y)
		for v: Array in [[a1, na], [b2, nb], [b1, nb], [a1, na], [a2, na], [b2, nb]]:
			st.set_normal(v[1])
			st.add_vertex(v[0])


static func _baan(van: float, tot: float, midden: Vector3, mooi: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := roundi((tot - van) / (2.0 if mooi else 5.0))
	var min_midden := Transform3D(Basis.IDENTITY, -midden)
	for i in n:
		var s := lerpf(van, tot, float(i) / n)
		var a := min_midden * Achtbaan.stand(s)
		var b := min_midden * Achtbaan.stand(lerpf(van, tot, float(i + 1) / n))
		var paars := s < Achtbaan.top_s and s > 26.0          # de ketting omhoog is paars, de rest rood
		if not mooi:
			_balk(st, a, b, Vector2(-0.25, 0.0), Vector2(0.5, 1.1), Achtbaan.PAARS if paars else Achtbaan.ROOD)
			continue
		_balk(st, a, b, Vector2(-0.45, 0.0), Vector2(0.36, 0.36), Achtbaan.PAARS if paars else Achtbaan.ROOD)
		for kant: float in [-SPOOR, SPOOR]:
			_balk(st, a, b, Vector2(-0.06, kant), Vector2(0.12, 0.12), Achtbaan.GEEL)
		if paars:                                              # de ketting
			_balk(st, a, b, Vector2(-0.2, 0.0), Vector2(0.06, 0.1), Color(0.2, 0.2, 0.22))
		var d := Transform3D(a.basis, a * Vector3(-0.09, 0, 0))
		_balk(st, d, Transform3D(a.basis, a * Vector3(0.09, 0, 0)), Vector2(-0.18, 0.0), Vector2(0.14, SPOOR * 2.0), Achtbaan.ROOD.darkened(0.25))
	st.index()
	return st.commit()


# ---------------------------------------------------------------- de trein

func _maak_wagen(i: int) -> void:
	var n := Node3D.new()
	add_child(n)
	_wagens.append(n)
	var kleur := Achtbaan.PAARS if i % 2 else Achtbaan.ROOD
	var d := [[Vector3(0, 0.2, 0), Vector3(2.6, 0.2, 1.4), kleur.darkened(0.3)]]
	for kant: float in [-1.0, 1.0]:
		d.append([Vector3(0, 0.5, kant * 0.72), Vector3(2.6, 0.5, 0.1), kleur])
		d.append([Vector3(0, 0.55, kant * 0.775), Vector3(2.4, 0.12, 0.02), Achtbaan.GEEL])
		for x: float in [-0.9, 0.9]:
			d.append([Vector3(x, 0.02, kant * SPOOR), Vector3(0.36, 0.2, 0.16), Color(0.15, 0.15, 0.17)])
		d.append([Vector3(-0.35, 0.46, kant * 0.35), Vector3(0.6, 0.34, 0.6), Color(0.16, 0.16, 0.2)])       # zitting
		d.append([Vector3(-0.72, 0.95, kant * 0.35), Vector3(0.14, 1.1, 0.6), Color(0.16, 0.16, 0.2)])       # leuning
		d.append([Vector3(0.12, 0.98, kant * 0.35), Vector3(0.09, 0.09, 0.6), Achtbaan.GEEL])                # beugel
	if i == 0:                                                 # een neus met grote ogen en tanden
		d.append([Vector3(1.55, 0.45, 0), Vector3(0.7, 0.6, 1.5), kleur])
		d.append([Vector3(2.0, 0.38, 0), Vector3(0.3, 0.42, 1.2), kleur.lightened(0.1)])
		for kant: float in [-1.0, 1.0]:
			d.append([Vector3(1.7, 0.85, kant * 0.4), Vector3(0.3, 0.36, 0.4), Color.WHITE])
			d.append([Vector3(1.86, 0.86, kant * 0.36), Vector3(0.04, 0.16, 0.16), Color(0.05, 0.05, 0.05)])
		for k in 5:
			d.append([Vector3(2.16, 0.26, (k - 2) * 0.22), Vector3(0.04, 0.16, 0.14), Color.WHITE])
	else:
		d.append([Vector3(1.4, 0.22, 0), Vector3(0.5, 0.1, 0.16), Color(0.15, 0.15, 0.17)])
	n.add_child(_deel(d, 320.0))
	for gilt in 2:
		var mensen := []
		for kant: int in [-1, 1]:
			if i == Achtbaan.WAGENS - 1 and kant == -1:        # jouw stoel
				continue
			_passagier(mensen, Vector3(-0.35, 0.75, kant * 0.42), i * 2 + (kant + 1) / 2, gilt == 1)
		var mi := _deel(mensen, 160.0)
		n.add_child(mi)
		(_gil if gilt else _rustig).append(mi)


func _deel(d: Array, zie: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = Kermis3D.verf()
	mi.visibility_range_end = zie
	return mi


## Iemand die zit; p = de heup.
static func _passagier(d: Array, p: Vector3, nr: int, gilt: bool) -> void:
	var huid: Color = HUID[nr % 4]
	var shirt: Color = Voetganger.SHIRTS[(nr * 3 + 1) % Voetganger.SHIRTS.size()]
	var haar: Color = [Color(0.2, 0.13, 0.08), Color(0.9, 0.75, 0.35), Color(0.75, 0.3, 0.1), Color(0.1, 0.1, 0.1)][(nr * 5 + 2) % 4]
	d.append([p + Vector3(0.25, 0.0, 0), Vector3(0.55, 0.17, 0.32), Color(0.2, 0.25, 0.45)])
	d.append([p + Vector3(0, 0.3, 0), Vector3(0.24, 0.55, 0.38), shirt])
	d.append([p + Vector3(0.02, 0.76, 0), Vector3(0.28, 0.32, 0.27), huid])
	d.append([p + Vector3(-0.03, 0.95, 0) if not gilt else p + Vector3(-0.2, 0.9, 0), Vector3(0.32, 0.12, 0.3), haar])       # het haar waait weg
	for kant: float in [-1.0, 1.0]:
		d.append([p + Vector3(0.17, 0.83, kant * 0.07), Vector3(0.03, 0.06 if not gilt else 0.09, 0.05 if not gilt else 0.08), Color(0.08, 0.08, 0.1) if not gilt else Color.WHITE])
		if gilt:
			d.append([p + Vector3(0.05, 0.85, kant * 0.27), Vector3(0.11, 0.75, 0.11), huid, Vector3(kant * 0.18, 0, -0.1)])
		else:
			d.append([p + Vector3(0.24, 0.3, kant * 0.2), Vector3(0.5, 0.1, 0.1), huid])
	if gilt:
		d.append([p + Vector3(0.17, 0.68, 0), Vector3(0.03, 0.13, 0.12), Color(0.45, 0.05, 0.08)])


# ---------------------------------------------------------------- het station

func _station() -> void:
	var basis_punt := Node3D.new()
	basis_punt.position = Vector3(Achtbaan.MIDDEN.x, Achtbaan.VLOER, Achtbaan.MIDDEN.y)
	add_child(basis_punt)
	var tegels := Vliegveld3D.maak_baan(Achtbaan.vlakken())
	tegels.position.y = -Vliegveld.HOOGTE - 0.02
	tegels.visibility_range_end = 420.0
	basis_punt.add_child(tegels)
	_pad()
	var d := []
	var p := Achtbaan.PERRON
	var ph := Achtbaan.PERRON_HOOG
	d.append([Vector3(p.get_center().x, ph * 0.5 - 0.4, p.get_center().y), Vector3(p.size.x, ph + 0.8, p.size.y), Achtbaan.HOUT.darkened(0.2)])
	for i in int(p.size.x):                                    # planken
		d.append([Vector3(p.position.x + i + 0.5, ph + 0.01, p.get_center().y), Vector3(0.94, 0.05, p.size.y), Achtbaan.HOUT.darkened(0.08 * (i % 3))])
	d.append([Vector3(p.get_center().x, ph + 0.05, p.end.y - 0.35), Vector3(p.size.x, 0.02, 0.2), Achtbaan.GEEL])
	d.append([Vector3(Achtbaan.IN.x, ph + 0.05, Achtbaan.IN.y), Vector3(1.4, 0.02, 1.2), Achtbaan.GEEL])
	var h := Achtbaan.HELLING
	d.append([Vector3(h.get_center().x, ph * 0.5 - 0.1, h.get_center().y), Vector3(h.size.x, 0.2, Vector2(h.size.y, ph).length()), Achtbaan.HOUT, Vector3(-atan2(ph, h.size.y), 0, 0)])
	for m: Array in Achtbaan.muren():
		var r: Rect2 = m[0]
		if m[2] < 3.0:                                         # hekjes
			var lang := maxf(r.size.x, r.size.y)
			for k in ceili(lang) + 1:
				var t := minf(k, lang)
				d.append([Vector3(r.position.x + (t if r.size.x > r.size.y else 0.06), ph + 0.5, r.position.y + (0.06 if r.size.x > r.size.y else t)), Vector3(0.07, 1.0, 0.07), Achtbaan.PAARS])
			for hoog: float in [0.5, 1.0]:
				d.append([Vector3(r.get_center().x, ph + hoog, r.get_center().y), Vector3(r.size.x, 0.07, r.size.y), Achtbaan.GEEL])
		else:
			d.append([Vector3(r.get_center().x, (m[1] + m[2]) * 0.5, r.get_center().y), Vector3(r.size.x, m[2] - m[1], r.size.y), Achtbaan.PAARS if r != Achtbaan.FOTOHOK else Achtbaan.WIT])
	for i in 12:                                               # gestreept dak
		d.append([Vector3(-12.0 + i * 2.0, 5.15, 1.7), Vector3(2.0, 0.25, 8.6), Achtbaan.ROOD if i % 2 else Achtbaan.WIT])
	# De bediening van Loes: een kast met een heel grote rode knop.
	d.append([Vector3(-0.6, ph + 0.5, -1.4), Vector3(0.7, 1.0, 0.6), Color(0.3, 0.3, 0.35)])
	d.append([Vector3(-0.6, ph + 1.05, -1.4), Vector3(0.36, 0.14, 0.36), Color(1.0, 0.15, 0.1)])
	# De poort aan de weg, met een looping van blokjes erboven.
	var px := Achtbaan.PAD.get_center().x
	d.append([Vector3(px, 6.3, -12.4), Vector3(11.0, 1.3, 0.4), Achtbaan.PAARS])
	for k in 16:
		var a := k * TAU / 16.0
		d.append([Vector3(px + sin(a) * 1.6, 8.5 - cos(a) * 1.6, -12.4), Vector3(0.7, 0.24, 0.3), Achtbaan.GEEL if k % 2 else Achtbaan.ROOD, Vector3(0, 0, a)])
	# Het fotohok met een groot scherm.
	var f := Achtbaan.FOTOHOK
	d.append([Vector3(f.get_center().x, 3.3, f.get_center().y + 0.3), Vector3(f.size.x + 0.6, 0.25, f.size.y + 1.4), Achtbaan.ROOD])
	d.append([Vector3(f.get_center().x, 1.75, f.end.y + 0.04), Vector3(2.9, 2.2, 0.08), Color(0.1, 0.1, 0.12)])
	# Bloembakken, en een prullenbak voor broodjes.
	for x: float in [-16.0, -11.5, 2.0, 6.0, 20.0]:
		d.append([Vector3(x, 0.25, -11.6), Vector3(2.6, 0.5, 0.8), Achtbaan.HOUT])
		for k in 5:
			d.append([Vector3(x - 1.0 + k * 0.5, 0.65, -11.6 + 0.15 * (k % 2)), Vector3(0.28, 0.34, 0.28), [Achtbaan.ROOD, Achtbaan.GEEL, Color(0.95, 0.5, 0.75)][k % 3]])
	var mi := _deel(d, 420.0)
	basis_punt.add_child(mi)
	_label(basis_punt, "DE MAAGOMKEERDER", Vector3(px, 6.3, -12.62), 0.95, Achtbaan.GEEL).rotation.y = PI
	_label(basis_punt, "DOEI! (Kijk niet naar je broodje)", Vector3(px, 6.3, -12.18), 0.6, Achtbaan.GEEL)
	_label(basis_punt, "INSTAPPEN", Vector3(3.0, 4.6, -2.65), 0.8, Achtbaan.WIT).rotation.y = PI
	_label(basis_punt, "JE GEZICHT TE KOOP", Vector3(f.get_center().x, 3.75, f.end.y + 0.2), 0.62, Achtbaan.GEEL)
	_scherm = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.67, 2.0)
	_scherm.mesh = q
	_scherm.position = Vector3(f.get_center().x, 1.75, f.end.y + 0.1)
	_scherm.visible = false
	basis_punt.add_child(_scherm)


## Het pad van de weg naar de poort: het ligt precies op de driehoeken van de grond (om de 2 m).
func _pad() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Achtbaan.TEGELS)
	var van := Achtbaan.plek(Achtbaan.PAD.position)
	var tot := Achtbaan.plek(Achtbaan.PAD.end)
	for i in range(ceili(van.x / 2.0), floori(tot.x / 2.0)):
		for j in range(ceili(van.y / 2.0), floori(tot.y / 2.0) + 1):
			var p: Array[Vector3] = []
			for q: Vector2 in [Vector2(i, j) * 2.0, Vector2(i + 1, j) * 2.0, Vector2(i + 1, j + 1) * 2.0, Vector2(i, j + 1) * 2.0]:
				p.append(Vector3(q.x, spel.terrein.bereken(q.x, q.y) + 0.16, q.y))
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(p[k])
	st.generate_normals()
	_erbij(st.commit(), Vector3.ZERO, 0.0, 420.0)


func _label(ouder: Node3D, tekst: String, plek: Vector3, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 96
	l.outline_size = 18
	l.pixel_size = groot / 96.0
	l.modulate = kleur
	l.outline_modulate = Color(0.15, 0.05, 0.22)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 160.0
	ouder.add_child(l)
	return l


func _process(_dt: float) -> void:
	var r := spel.achtrit
	var gilt := r.gilt()
	for i in _wagens.size():
		_wagens[i].transform = r.wagen(i)
		_rustig[i].visible = not gilt
		_gil[i].visible = gilt
	if not is_same(_toont, r.laatste):
		_toont = r.laatste
		_scherm.visible = false
		if not _toont.is_empty():
			var wil := _toont
			var plaatje := await AchtbaanFoto.maak(self, wil)
			if plaatje and is_same(wil, _toont):
				_scherm.material_override = AchtbaanFoto.materiaal(plaatje)
				_scherm.visible = true
