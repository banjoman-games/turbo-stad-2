class_name Kermis3D
extends Node3D
## De kermis in 3D. Alles wat stilstaat is één mesh; het rad draait als geheel, en de bakjes, botsauto's en mensen
## daarin zijn samen vier MultiMeshes. De lampjes zijn felle blokjes (geen echte lampen: te zwaar).

const ZIE := 450.0
const STAAL := Color(0.86, 0.88, 0.92)

var spel: Spel
var _wiel := Node3D.new()
var _slinger := Node3D.new()           ## de Show Time...
var _schijf := Node3D.new()            ## ...en wat daar onderaan draait
var _dakspook: MeshInstance3D           ## zweeft boven het spookhuis
var _knipper: Array[Node3D] = []       ## twee keer dezelfde lampjes: om en om aan
var _bakjes: MultiMesh
var _gasten: MultiMesh
var _autos: MultiMesh
var _rijders: MultiMesh
var _lampen: StandardMaterial3D
static var _verf: StandardMaterial3D


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Kermis.MIDDEN.x, Kermis.VLOER, Kermis.MIDDEN.y)
	rotation.y = -Kermis.HOEK
	_lampen = StandardMaterial3D.new()
	_lampen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lampen.vertex_color_use_as_albedo = true
	_lampen.vertex_color_is_srgb = true
	var tegels := Vliegveld3D.maak_baan(Kermis.vlakken())
	tegels.position.y = -Vliegveld.HOOGTE
	tegels.visibility_range_end = ZIE
	add_child(tegels)
	_pad(tegels.mesh.surface_get_material(0))
	var d := []
	var l := []                                    # de lampjes
	_poort(d, l)
	_poten(d)
	_baan(d, l)
	_kraam(d, l, Kermis.SCHIET, 1.0, Kermis.ROOD, 3.2)
	_kraam(d, l, Kermis.SPIN, -1.0, Kermis.ROZE, 3.0)
	_spullen(d)
	_spookhuis(d, l)
	add_child(_mesh(blokken(d), verf()))
	add_child(_mesh(blokken(l), _lampen))
	_label("KERMIS", Vector3(0, 6.75, Kermis.POORT + 0.36), 1.5, Kermis.GEEL)
	_label("TOT ZIENS! (Je knuffel ook)", Vector3(0, 6.7, Kermis.POORT - 0.36), 0.6, Kermis.GEEL).rotation.y = PI
	_label("EENDJES SCHIETEN", Vector3(Kermis.SCHIET.end.x + 1.15, 3.45, Kermis.SCHIET.get_center().y), 0.75, Kermis.WIT).rotation.y = PI * 0.5
	_label("SUIKERSPIN", Vector3(Kermis.SPIN.position.x - 1.15, 3.25, Kermis.SPIN.get_center().y), 0.75, Kermis.WIT).rotation.y = -PI * 0.5
	_label("BOTSAUTO'S", Vector3(Kermis.BAAN_IN.x, 4.75, Kermis.BAAN.end.y + 0.25), 1.1, Kermis.GEEL)
	_maak_wiel()
	_maak_show()
	_bakjes = _multi(_bakje(), Kermis.BAKJES)
	_gasten = _multi(_poppetje(), Kermis.BAKJES)
	_autos = _multi(_botsauto(), Attracties.AANTAL)
	_rijders = _multi(_poppetje(), Attracties.AANTAL)
	for i in Kermis.BAKJES:
		_bakjes.set_instance_color(i, Kermis.KLEUREN[i % Kermis.KLEUREN.size()])
		_gasten.set_instance_color(i, Voetganger.SHIRTS[(i * 3) % Voetganger.SHIRTS.size()])
	for i in Attracties.AANTAL:
		_autos.set_instance_color(i, Kermis.KLEUREN[i])
		_rijders.set_instance_color(i, Voetganger.SHIRTS[(i * 5 + 1) % Voetganger.SHIRTS.size()])


func _process(_dt: float) -> void:
	if spel == null or spel.speler_pos().distance_to(Kermis.MIDDEN) > ZIE:
		return
	var s := spel.attracties
	_wiel.rotation.z = s.draai
	_slinger.rotation.z = s.slinger()
	var nu := Time.get_ticks_msec() * 0.001
	_dakspook.position.y = 9.3 + sin(nu * 1.3) * 0.5
	_dakspook.rotation.y = PI + sin(nu * 0.7) * 0.5
	_schijf.rotation.y = s.schijf()
	var knip := int(Time.get_ticks_msec() / 350.0) % 2
	for i in _knipper.size():
		_knipper[i].visible = i % 2 == knip
	var weg := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5, 0))
	for i in Kermis.BAKJES:
		var b := Kermis.bakje(s.bakje_hoek(i))
		var wiebel := sin(s.draai * 9.0 + i) * 0.04
		var t := Transform3D(Basis(Vector3.BACK, wiebel), Vector3(b.x, b.z, b.y))
		_bakjes.set_instance_transform(i, t)
		var leeg := i % 3 == 0 or s.rit == Attracties.Rit.RAD and s.bakje == i
		_gasten.set_instance_transform(i, weg if leeg else Transform3D(Basis(Vector3.UP, -PI * 0.5), t.origin + Vector3(0.35, 0.45, 0)))
	if spel.speler_pos().distance_to(Kermis.MIDDEN) > 130.0:
		return                                     # de botsauto's staan dan stil
	for i in Attracties.AANTAL:
		var a := s.autos[i]
		var t := Transform3D(Basis(Vector3.UP, -a.hoek), Vector3(a.pos.x, 0.08, a.pos.y))
		_autos.set_instance_transform(i, t)
		_rijders.set_instance_transform(i, weg if i == 0 else t * Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.35, 0)))


# ---------------------------------------------------------------- bouwen

static func verf() -> StandardMaterial3D:
	if _verf == null:
		_verf = StandardMaterial3D.new()
		_verf.vertex_color_use_as_albedo = true
		_verf.vertex_color_is_srgb = true
		_verf.roughness = 0.75
	return _verf


## Blokken [midden, maat, kleur] in één mesh; met een vierde waarde (Vector3) staan ze schuin.
static func blokken(lijst: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kubus := BoxMesh.new().get_mesh_arrays()
	for b: Array in lijst:
		st.set_color(b[2])
		var draai := Basis.from_euler(b[3]) if b.size() > 3 else Basis.IDENTITY
		for i: int in kubus[Mesh.ARRAY_INDEX]:
			st.set_normal(draai * kubus[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(b[0] + draai * (kubus[Mesh.ARRAY_VERTEX][i] * b[1]))
	st.index()
	return st.commit()


func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	return mi


func _multi(m: Mesh, aantal: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = aantal
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = verf()
	mi.custom_aabb = AABB(Vector3(-32, -1, -28), Vector3(64, 36, 56))
	mi.visibility_range_end = ZIE
	add_child(mi)
	return mm


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 96
	l.outline_size = 18
	l.pixel_size = groot / 96.0
	l.modulate = kleur
	l.outline_modulate = Color(0.3, 0.05, 0.1)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 250.0
	add_child(l)
	return l


## Het pad van de weg naar de poort volgt de grond.
func _pad(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Kermis.TEGELS)
	st.set_uv2(Vector2.ZERO)
	var r := Kermis.PAD
	for i in roundi(r.size.x):
		for j in roundi(r.size.y):
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := r.position + Vector2(i, j) + k
				var w := Kermis.plek(p)
				st.add_vertex(Vector3(p.x, spel.terrein.bereken(w.x, w.y) - Kermis.VLOER + 0.05, p.y))
	var mi := _mesh(st.commit(), mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _lamp(l: Array, p: Vector3, nr: int) -> void:
	l.append([p, Vector3.ONE * 0.24, [Color(1.0, 0.9, 0.5), Color(1.0, 0.35, 0.3), Color(0.4, 0.85, 1.0), Color(0.6, 1.0, 0.5)][nr % 4]])


func _poort(d: Array, l: Array) -> void:
	var z := Kermis.POORT
	for x: float in [-5.0, 5.0]:
		for i in 6:                                # gestreepte palen
			d.append([Vector3(x, 0.5 + i, z), Vector3(0.6, 1.0, 0.6), Kermis.ROOD if i % 2 else Kermis.WIT])
	d.append([Vector3(0, 6.9, z), Vector3(11.4, 1.9, 0.6), Color(0.55, 0.1, 0.3)])
	for i in 13:
		_lamp(l, Vector3(-5.6 + i * 0.933, 7.95, z), i)
		_lamp(l, Vector3(-5.6 + i * 0.933, 5.85, z), i + 2)


func _poten(d: Array) -> void:
	var m := Vector3(Kermis.RAD.x, Kermis.RAD_AS, Kermis.RAD.y)
	for v in Kermis.voeten():
		var onder := Vector3(v.x, 0.0, v.y)
		var boven := m + Vector3(0, 0, signf(v.y - Kermis.RAD.y) * 1.5)
		var r := boven - onder
		d.append([(onder + boven) * 0.5, Vector3(0.55, r.length(), 0.55), Kermis.BLAUW, Vector3(atan2(r.z, r.y), 0.0, -atan2(r.x, Vector2(r.y, r.z).length()))])
		d.append([onder + Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 1.6), Color(0.55, 0.56, 0.58)])
	d.append([m, Vector3(1.5, 1.5, 3.8), Kermis.GEEL])
	# het hokje van Wielemien
	d.append([Vector3(Kermis.RAD_IN.x + 5.4, 1.2, Kermis.RAD_IN.y - 1.2), Vector3(1.6, 2.4, 1.4), Kermis.BLAUW])
	d.append([Vector3(Kermis.RAD_IN.x + 5.4, 2.55, Kermis.RAD_IN.y - 1.2), Vector3(2.0, 0.3, 1.8), Kermis.GEEL])
	d.append([Vector3(Kermis.RAD_IN.x + 5.4, 1.6, Kermis.RAD_IN.y - 0.48), Vector3(1.0, 0.8, 0.06), Color(0.6, 0.8, 0.95)])


func _baan(d: Array, l: Array) -> void:
	var b := Kermis.BAAN
	var m := b.get_center()
	for k: float in [-1.0, 1.0]:                   # de rand, met rubber erbovenop
		for i in 12:
			d.append([Vector3(b.position.x + 1.0 + i * 2.0, 0.35, m.y + k * (b.size.y * 0.5 + 0.2)), Vector3(2.0, 0.7, 0.4), Kermis.GEEL if i % 2 else Kermis.BLAUW])
		for i in 8:
			d.append([Vector3(m.x + k * (b.size.x * 0.5 + 0.2), 0.35, b.position.y + 1.0 + i * 2.0), Vector3(0.4, 0.7, 2.0), Kermis.GEEL if i % 2 else Kermis.BLAUW])
	for x: float in [b.position.x - 0.2, b.end.x + 0.2]:
		for y: float in [b.position.y - 0.2, b.end.y + 0.2]:
			d.append([Vector3(x, 2.6, y), Vector3(0.35, 5.2, 0.35), Kermis.ROOD])
	for k: float in [-1.0, 1.0]:                   # balken met lampjes
		d.append([Vector3(m.x, 5.2, m.y + k * (b.size.y * 0.5 + 0.2)), Vector3(b.size.x + 0.8, 0.25, 0.25), Kermis.WIT])
		d.append([Vector3(m.x + k * (b.size.x * 0.5 + 0.2), 5.2, m.y), Vector3(0.25, 0.25, b.size.y + 0.8), Kermis.WIT])
		for i in 17:
			_lamp(l, Vector3(b.position.x + i * 1.5, 5.0, m.y + k * (b.size.y * 0.5 + 0.2)), i)
	d.append([Vector3(Kermis.BAAN_IN.x, 4.75, b.end.y + 0.2), Vector3(9.0, 1.4, 0.08), Color(0.55, 0.1, 0.3)])


## Een kraam met een open kant (naar +x of -x), een toonbank en een gestreept zeil.
func _kraam(d: Array, l: Array, r: Rect2, kant: float, kleur: Color, hoog: float) -> void:
	var m := r.get_center()
	var achter := m.x - kant * r.size.x * 0.5
	var voor := m.x + kant * r.size.x * 0.5
	d.append([Vector3(achter + kant * 0.1, hoog * 0.5, m.y), Vector3(0.2, hoog, r.size.y), Color(0.35, 0.6, 0.8)])
	for y: float in [r.position.y + 0.1, r.end.y - 0.1]:
		d.append([Vector3(m.x, hoog * 0.5, y), Vector3(r.size.x, hoog, 0.2), kleur.darkened(0.15)])
	d.append([Vector3(voor - kant * 0.3, 0.5, m.y), Vector3(0.6, 1.0, r.size.y), Color(0.6, 0.38, 0.2)])
	d.append([Vector3(voor - kant * 0.3, 1.03, m.y), Vector3(0.8, 0.08, r.size.y), Color(0.75, 0.52, 0.3)])
	var n := roundi(r.size.y)
	for i in n:
		var k := kleur if i % 2 else Kermis.WIT
		var y := r.position.y + 0.5 + i
		d.append([Vector3(m.x, hoog + 0.1, y), Vector3(r.size.x + 0.2, 0.12, 1.0), k])
		d.append([Vector3(voor + kant * 0.55, hoog - 0.15, y), Vector3(1.25, 0.1, 1.0), k, Vector3(0, 0, -kant * 0.42)])
		_lamp(l, Vector3(voor + kant * 1.1, hoog - 0.55, y), i)
	d.append([Vector3(voor + kant * 1.1, hoog + 0.55, m.y), Vector3(0.08, 1.1, r.size.y - 0.4), Color(0.55, 0.1, 0.3)])


## Een scheef paars huis met ogen, tanden en een groot spook op het dak. De voorkant kijkt naar -x.
func _spookhuis(d: Array, l: Array) -> void:
	var r := Kermis.SPOOK
	var m := r.get_center()
	var x := r.position.x
	var paars := Color(0.3, 0.17, 0.38)
	var donker := Color(0.13, 0.09, 0.18)
	var oranje := Color(1.0, 0.6, 0.12)
	d.append([Vector3(m.x, 3.0, m.y), Vector3(r.size.x, 6.0, r.size.y), paars])
	for i in 9:                                    # planken op de gevel, niet allemaal even recht
		d.append([Vector3(x - 0.06, 3.0, r.position.y + 0.48 + i * 0.955), Vector3(0.1, 6.0, 0.86), paars.lightened(0.05 * (i % 3)), Vector3(0.012 * (i % 3 - 1), 0, 0)])
	for i in 7:
		d.append([Vector3(r.position.x + 1.0 + i * 2.0, 3.0, r.position.y - 0.05), Vector3(1.8, 6.0, 0.1), paars.lightened(0.05 * (i % 3))])
		d.append([Vector3(r.position.x + 1.0 + i * 2.0, 3.0, r.end.y + 0.05), Vector3(1.8, 6.0, 0.1), paars.lightened(0.05 * (i % 3))])
	for i in 5:                                    # het dak
		d.append([Vector3(m.x, 6.25 + i * 0.5, m.y), Vector3(r.size.x + 0.8 - i * 0.9, 0.55, r.size.y + 0.8 - i * 1.7), donker.lightened(0.04 * (i % 2))])
	for z: float in [r.position.y + 0.9, r.end.y - 0.9]:      # twee torentjes, een beetje scheef
		var k := signf(z - m.y) * 0.05
		d.append([Vector3(x + 0.7, 4.2, z), Vector3(1.9, 8.4, 1.9), paars.darkened(0.15), Vector3(k, 0, 0)])
		for i in 5:
			d.append([Vector3(x + 0.7, 8.6 + i * 0.55, z + k * 4.0), Vector3(2.4 - i * 0.48, 0.6, 2.4 - i * 0.48), donker, Vector3(k, 0, 0)])
		l.append([Vector3(x - 0.3, 7.0, z), Vector3(0.1, 0.9, 0.6), oranje])
		d.append([Vector3(x - 0.36, 7.0, z), Vector3(0.05, 0.95, 0.08), donker])
	for kant: float in [-1.0, 1.0]:                # twee boze ogen
		l.append([Vector3(x - 0.14, 5.0, m.y + kant * 1.45), Vector3(0.08, 0.8, 1.3), oranje, Vector3(kant * 0.3, 0, 0)])
		d.append([Vector3(x - 0.2, 4.95, m.y + kant * 1.2), Vector3(0.06, 0.6, 0.3), Color.BLACK])
	for z: float in [Kermis.SPOOK_IN.y, Kermis.SPOOK_UIT.y]:  # in en uit, met tanden
		d.append([Vector3(x - 0.13, 1.35, z), Vector3(0.12, 2.7, 2.2), Color(0.04, 0.02, 0.05)])
		for i in 5:
			d.append([Vector3(x - 0.24, 2.5, z - 0.88 + i * 0.44), Vector3(0.1, 0.5, 0.26), Kermis.WIT])
		_lamp(l, Vector3(x - 0.3, 3.0, z - 1.2), 1)
		_lamp(l, Vector3(x - 0.3, 3.0, z + 1.2), 3)
	d.append([Vector3(x - 0.3, 3.65, m.y), Vector3(0.12, 1.1, 7.2), donker])
	var t := Transform3D(Basis(Vector3.UP, PI), Vector3(x - 1.3, 0.1, Kermis.SPOOK_IN.y))         # een karretje staat klaar
	for b: Array in Spook3D.kar():
		d.append([t * b[0], b[1], b[2], Vector3(0, PI, 0)])
	for z: float in [r.position.y + 0.3, m.y]:     # pompoenen
		d.append([Vector3(x - 0.7, 0.3, z), Vector3(0.7, 0.6, 0.7), Color(0.95, 0.45, 0.08)])
		l.append([Vector3(x - 1.06, 0.25, z), Vector3(0.03, 0.12, 0.4), Color(1.0, 0.9, 0.3)])
		for kant: float in [-0.16, 0.16]:
			l.append([Vector3(x - 1.06, 0.42, z + kant), Vector3(0.03, 0.12, 0.12), Color(1.0, 0.9, 0.3)])
	_label("SPOOKHUIS", Vector3(x - 0.38, 3.65, m.y), 1.15, Color(0.6, 1.0, 0.4)).rotation.y = -PI * 0.5
	var spook := Spook3D._laken(1.5)
	for kant: float in [-1.0, 1.0]:
		spook.append([Vector3(0.55, 2.2, kant * 0.25), Vector3(0.05, 0.36, 0.26), Color.BLACK])
	spook.append([Vector3(0.56, 1.6, 0), Vector3(0.05, 0.5, 0.36), Color.BLACK])
	_dakspook = _mesh(blokken(spook), verf())
	_dakspook.position = Vector3(m.x - 1.0, 9.3, m.y)
	add_child(_dakspook)


func _spullen(d: Array) -> void:
	var s := Kermis.SCHIET
	for rij in 3:                                  # planken met eendjes
		var x := s.position.x + 0.5 + rij * 0.6
		var h := 2.3 - rij * 0.45
		d.append([Vector3(x, h - 0.2, s.get_center().y), Vector3(0.4, 0.06, s.size.y - 0.6), Color(0.15, 0.42, 0.72)])
		for i in 7:
			var y := s.position.y + 1.0 + i * 1.3 + rij * 0.3
			d.append([Vector3(x, h, y), Vector3(0.16, 0.22, 0.36), Color(1.0, 0.83, 0.18)])
			d.append([Vector3(x, h + 0.18, y + 0.14), Vector3(0.14, 0.17, 0.17), Color(1.0, 0.83, 0.18)])
			d.append([Vector3(x, h + 0.16, y + 0.27), Vector3(0.1, 0.05, 0.12), Color(0.95, 0.4, 0.1)])
	for i in 3:                                    # kurkgeweren op de toonbank
		var y := s.position.y + 2.5 + i * 2.5
		d.append([Vector3(s.end.x - 0.5, 1.13, y), Vector3(0.9, 0.08, 0.08), Color(0.25, 0.27, 0.32)])
		d.append([Vector3(s.end.x + 0.05, 1.12, y), Vector3(0.35, 0.12, 0.09), Color(0.42, 0.24, 0.12)])
	var p := Kermis.SPIN
	d.append([Vector3(p.get_center().x, 1.0, p.get_center().y), Vector3(1.1, 0.9, 1.1), STAAL])
	for i in 6:                                    # suikerspinnen
		var y := p.position.y + 0.8 + i * 0.88
		d.append([Vector3(p.position.x + 0.4, 1.3, y), Vector3(0.05, 0.5, 0.05), Kermis.WIT])
		for k in 2:
			d.append([Vector3(p.position.x + 0.4, 1.68, y), Vector3(0.42, 0.42, 0.42), Kermis.ROZE.lightened(k * 0.2) if i % 2 else Color(0.6, 0.85, 1.0), Vector3(k * 0.7, k * 0.8, 0)])
	for q in Kermis.TAFELS:      # tafeltjes met een parasol
		d.append([Vector3(q.x, 0.75, q.y), Vector3(1.2, 0.08, 1.2), Kermis.WIT])
		d.append([Vector3(q.x, 1.2, q.y), Vector3(0.08, 2.4, 0.08), STAAL])
		for k in 2:
			d.append([Vector3(q.x, 2.4 + k * 0.14, q.y), Vector3(2.4 - k * 0.9, 0.14, 2.4 - k * 0.9), Kermis.ROOD if k == 0 else Kermis.GEEL])


## Twee ringen met spaken en lampjes; draait om de as (z).
func _maak_wiel() -> void:
	var d := []
	var l := []
	var n := Kermis.BAKJES * 2
	for kant: float in [-1.1, 1.1]:
		for i in n:
			var a := (i + 0.5) * TAU / n
			var r := Kermis.RAD_STRAAL
			d.append([Vector3(sin(a) * r, -cos(a) * r, kant) * Vector3(0.995, 0.995, 1), Vector3(TAU * r / n + 0.1, 0.22, 0.16), Kermis.WIT, Vector3(0, 0, a)])
			d.append([Vector3(sin(a) * r * 0.55, -cos(a) * r * 0.55, kant), Vector3(TAU * r * 0.55 / n + 0.1, 0.12, 0.1), Kermis.WIT, Vector3(0, 0, a)])
		for i in Kermis.BAKJES:
			var a := i * TAU / Kermis.BAKJES
			d.append([Vector3(sin(a), -cos(a), 0) * Kermis.RAD_STRAAL * 0.5 + Vector3(0, 0, kant), Vector3(0.14, Kermis.RAD_STRAAL, 0.12), Kermis.KLEUREN[i % Kermis.KLEUREN.size()], Vector3(0, 0, a)])
			for k in 4:
				_lamp(l, Vector3(sin(a), -cos(a), 0) * (4.0 + k * 3.0) + Vector3(0, 0, kant * 1.12), k)
			_lamp(l, Vector3(sin(a + 0.13), -cos(a + 0.13), 0) * Kermis.RAD_STRAAL + Vector3(0, 0, kant * 1.12), i)
			_lamp(l, Vector3(sin(a - 0.13), -cos(a - 0.13), 0) * Kermis.RAD_STRAAL + Vector3(0, 0, kant * 1.12), i + 1)
	for i in Kermis.BAKJES:                        # de assen waar de bakjes aan hangen
		var a := i * TAU / Kermis.BAKJES
		d.append([Vector3(sin(a), -cos(a), 0) * Kermis.RAD_STRAAL, Vector3(0.14, 0.14, 2.3), STAAL])
	_wiel.position = Vector3(Kermis.RAD.x, Kermis.RAD_AS, Kermis.RAD.y)
	_wiel.add_child(_mesh(blokken(d), verf()))
	_wiel.add_child(_mesh(blokken(l), _lampen))
	add_child(_wiel)


## Lampjes die om en om aan zijn: twee meshes, waarvan er steeds één zichtbaar is.
func _knipperlampen(op: Node3D, plekken: Array[Vector3]) -> void:
	for k in 2:
		var l := []
		for i in plekken.size():
			l.append([plekken[i], Vector3.ONE * 0.26, Color(1.0, 0.92, 0.55) if i % 2 == k else Color(0.75, 0.25, 0.9)])
		var m := _mesh(blokken(l), _lampen)
		op.add_child(m)
		_knipper.append(m)


## De Show Time: vier poten, een slinger, en onderaan een schijf met zes groepjes van vier stoelen.
func _maak_show() -> void:
	var paars := Color(0.4, 0.12, 0.62)
	var donker := Color(0.13, 0.1, 0.2)
	var top := Vector3(Kermis.SHOW.x, Kermis.SHOW_AS, Kermis.SHOW.y)
	var d := []
	var lampen: Array[Vector3] = []
	for z: float in [-1.0, 1.0]:
		for x: float in [-1.0, 1.0]:
			var onder := Vector3(top.x + x * 6.8, 0.0, top.z + z * 5.6)
			var r := top + Vector3(0, 0, z * 5.0) - onder
			d.append([onder + r * 0.5, Vector3(0.8, r.length(), 0.8), paars, Vector3(atan2(r.z, r.y), 0.0, -atan2(r.x, Vector2(r.y, r.z).length()))])
			d.append([onder + Vector3(0, 0.3, 0), Vector3(2.0, 0.6, 1.6), donker])
			for i in 9:
				lampen.append(onder + r * (0.12 + i * 0.1) + Vector3(0, 0, z * 0.5))
		d.append([top + Vector3(0, 0, z * 5.0), Vector3(1.8, 1.8, 1.0), Kermis.GEEL])
	d.append([top, Vector3(0.7, 0.7, 10.0), STAAL])
	# Het hek, met een opening die alleen Sjors open kan doen.
	var h := Kermis.SHOW_HEK
	for y: float in [h.position.y + 0.15, h.end.y - 0.15]:
		d.append([Vector3(top.x, 1.05, y), Vector3(h.size.x, 0.08, 0.08), STAAL])
		for i in 17:
			d.append([Vector3(h.position.x + 0.05 + i * (h.size.x - 0.1) / 16.0, 0.52, y), Vector3(0.07, 1.05, 0.07), STAAL])
	for x: float in [h.position.x + 0.15, h.end.x - 0.15]:
		d.append([Vector3(x, 1.05, h.get_center().y), Vector3(0.08, 0.08, h.size.y), STAAL])
		for i in 13:
			d.append([Vector3(x, 0.52, h.position.y + 0.15 + i * (h.size.y - 0.3) / 12.0), Vector3(0.07, 1.05, 0.07), STAAL])
	d.append([Vector3(top.x, 0.6, h.end.y - 0.1), Vector3(3.0, 1.1, 0.14), Kermis.GEEL])
	# De achterwand: in het midden het hoogst.
	for i in 9:
		var x := (i - 4) * 2.0
		var hoog := 9.0 - absf(i - 4) * 0.9
		d.append([Vector3(top.x + x, hoog * 0.5, -9.8), Vector3(2.0, hoog, 0.7), paars if i % 2 else donker])
		for k in 3:
			lampen.append(Vector3(top.x + x - 0.66 + k * 0.66, hoog, -9.4))
	d.append([Vector3(top.x, 4.5, -9.4), Vector3(15.0, 3.2, 0.2), Color(0.08, 0.05, 0.14)])
	for i in 21:
		for y: float in [2.9, 6.1]:
			lampen.append(Vector3(top.x - 7.5 + i * 0.75, y, -9.25))
	add_child(_mesh(blokken(d), verf()))
	_knipperlampen(self, lampen)
	_label("SHOW TIME", Vector3(top.x, 4.5, -9.25), 2.7, Kermis.GEEL)
	# De slinger.
	d = [[Vector3(0, -Kermis.SHOW_ARM * 0.5, 0), Vector3(1.0, Kermis.SHOW_ARM, 1.0), Kermis.WIT], [Vector3.ZERO, Vector3(1.7, 1.7, 1.7), paars],
		[Vector3(0, 2.2, 0), Vector3(0.9, 3.2, 0.9), Kermis.WIT], [Vector3(0, 3.9, 0), Vector3(2.4, 1.2, 2.0), donker]]
	lampen = []
	for i in 12:
		for z: float in [-0.55, 0.55]:
			lampen.append(Vector3(0, -1.5 - i * 0.9, z))
	_slinger.position = top
	_slinger.add_child(_mesh(blokken(d), verf()))
	_knipperlampen(_slinger, lampen)
	# De schijf.
	d = [[Vector3(0, 0.1, 0), Vector3(2.4, 0.9, 2.4), Kermis.GEEL], [Vector3(0, 0.1, 0), Vector3(2.4, 0.88, 2.4), Kermis.GEEL, Vector3(0, PI * 0.25, 0)]]
	lampen = []
	for g in 6:
		var b := Basis(Vector3.UP, g * TAU / 6.0)
		var a := Vector3(0, g * TAU / 6.0, 0)
		var kleur := Kermis.KLEUREN[g]
		d.append([b * Vector3(1.9, 0.15, 0), Vector3(2.4, 0.4, 0.5), kleur, a])
		d.append([b * Vector3(2.9, -0.75, 0), Vector3(0.3, 2.2, 2.6), kleur, a])
		d.append([b * Vector3(3.3, -1.78, 0), Vector3(0.8, 0.16, 2.9), donker, a])
		for i in 5:
			lampen.append(b * Vector3(2.9, 0.42, -1.1 + i * 0.55))
	for i in Kermis.STOELEN:
		var a := Kermis.stoel_hoek(i)
		var t := Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(Kermis.SHOW_STRAAL, -1.7, 0))
		var e := Vector3(0, a, 0)
		for k: float in [-0.14, 0.14]:                         # de beugel
			d.append([t * Vector3(0.24, 0.42, k), Vector3(0.09, 0.75, 0.07), Kermis.GEEL, e])
		if i == spel.attracties.stoel:                         # vrij voor de speler
			continue
		d.append([t * Vector3(0, 0.32, 0), Vector3(0.24, 0.6, 0.4), Voetganger.SHIRTS[(i * 5) % Voetganger.SHIRTS.size()], e])
		d.append([t * Vector3(0, 0.78, 0), Vector3(0.25, 0.27, 0.25), Color(1.0, 0.8, 0.66).darkened((i % 4) * 0.13), e])
		d.append([t * Vector3(-0.02, 0.95, 0), Vector3(0.29, 0.12, 0.29), [Color(0.25, 0.18, 0.12), Color(0.85, 0.65, 0.25), Color(0.6, 0.25, 0.1)][i % 3], e])
		for k: float in [-0.1, 0.1]:                           # benen bungelen naar beneden
			d.append([t * Vector3(0.24, 0.02, k), Vector3(0.4, 0.14, 0.14), Color(0.2, 0.25, 0.45), e])
			d.append([t * Vector3(0.42, -0.25, k), Vector3(0.13, 0.5, 0.13), Color(0.2, 0.25, 0.45), e])
	_schijf.position.y = -Kermis.SHOW_ARM
	_schijf.add_child(_mesh(blokken(d), verf()))
	_knipperlampen(_schijf, lampen)
	_slinger.add_child(_schijf)
	add_child(_slinger)


## Een bakje, met de vloer op 0 en de haak op HANGT. Wit wordt de kleur van dit bakje.
func _bakje() -> ArrayMesh:
	var w := Color.WHITE
	var g := Color(0.6, 0.6, 0.6)
	var d := [[Vector3(0, 0.0, 0), Vector3(1.8, 0.12, 1.5), g], [Vector3(0, 0.4, 0.75), Vector3(1.8, 0.75, 0.08), w], [Vector3(0, 0.4, -0.75), Vector3(1.8, 0.75, 0.08), w],
		[Vector3(0.9, 0.4, 0), Vector3(0.08, 0.75, 1.5), w], [Vector3(-0.9, 0.4, 0), Vector3(0.08, 0.75, 1.5), w], [Vector3(0, 0.25, -0.5), Vector3(1.6, 0.4, 0.4), g],
		[Vector3(0, Kermis.HANGT - 0.15, 0), Vector3(2.0, 0.14, 1.7), w], [Vector3(0, Kermis.HANGT, 0), Vector3(1.1, 0.16, 1.0), w]]
	for x: float in [-0.85, 0.85]:
		d.append([Vector3(x, 1.4, 0), Vector3(0.07, 1.4, 0.07), g])
	return blokken(d)


## Neus naar +x. Wit wordt de kleur van deze auto.
func _botsauto() -> ArrayMesh:
	var w := Color.WHITE
	var g := Color(0.22, 0.22, 0.22)
	return blokken([[Vector3(0, 0.2, 0), Vector3(1.9, 0.24, 1.35), g], [Vector3(0.55, 0.45, 0), Vector3(0.7, 0.4, 1.1), w], [Vector3(-0.75, 0.55, 0), Vector3(0.25, 0.65, 1.1), w],
		[Vector3(0, 0.42, 0.52), Vector3(1.5, 0.3, 0.14), w], [Vector3(0, 0.42, -0.52), Vector3(1.5, 0.3, 0.14), w], [Vector3(-0.35, 0.36, 0), Vector3(0.6, 0.12, 0.9), g],
		[Vector3(0.32, 0.78, 0), Vector3(0.06, 0.06, 0.4), g, Vector3(0, 0, 0.5)], [Vector3(-0.8, 1.7, 0.4), Vector3(0.05, 2.6, 0.05), g],
		[Vector3(0.92, 0.42, 0.35), Vector3(0.06, 0.16, 0.2), Color(2, 2, 1.6)], [Vector3(0.92, 0.42, -0.35), Vector3(0.06, 0.16, 0.2), Color(2, 2, 1.6)]])


## Iemand die zit, neus naar +x. De kleur van de instantie is zijn shirt; de rest kleurt een beetje mee.
func _poppetje() -> ArrayMesh:
	var huid := Color(1.0, 0.8, 0.66)
	return blokken([[Vector3(0, 0.45, 0), Vector3(0.24, 0.5, 0.4), Color.WHITE], [Vector3(0, 0.86, 0), Vector3(0.24, 0.26, 0.24), huid], [Vector3(-0.02, 1.02, 0), Vector3(0.28, 0.1, 0.28), Color(0.25, 0.18, 0.12)],
		[Vector3(0.2, 0.55, 0.22), Vector3(0.4, 0.1, 0.1), Color(0.9, 0.9, 0.9)], [Vector3(0.2, 0.55, -0.22), Vector3(0.4, 0.1, 0.1), Color(0.9, 0.9, 0.9)]])
