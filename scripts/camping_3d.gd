class_name Camping3D
extends Node3D
## De camping in 3D. Alles wat stilstaat is één mesh; los zijn het vuur, jouw tent, de hengel met dobber, de
## marshmallow, de vangst en het Monster van Vlog Ness. De mensen tekent Voetgangers3D.

const ZIE := 330.0
const DRAAI := [0.0, 0.0, PI]                         ## de ingang van je tent, per plek

var spel: Spel
var _vlammen: MeshInstance3D
var _gloed: MeshInstance3D
var _gloed_verf := StandardMaterial3D.new()
var _tenten: Array[Node3D] = []                        ## jouw tent, in drie kleuren (per plek)
var _hengel: MeshInstance3D
var _lijn: MeshInstance3D
var _dobber: MeshInstance3D
var _stok: MeshInstance3D
var _marsh: MeshInstance3D
var _marsh_verf := StandardMaterial3D.new()
var _vangst := {}                                      ## vorm -> MeshInstance3D
var _vangst_verf := StandardMaterial3D.new()
var _monster: Node3D


func start(s: Spel) -> void:
	spel = s
	position = Vector3(Camping.MIDDEN.x, Camping.VLOER, Camping.MIDDEN.y)
	rotation.y = -Camping.HOEK
	var vloer := Vliegveld3D.maak_baan(Camping.vlakken())
	vloer.position.y = -Vliegveld.HOOGTE
	vloer.visibility_range_end = ZIE
	add_child(vloer)
	_pad(vloer.mesh.surface_get_material(0))
	var d := []
	_steiger(d)
	_spullen(d)
	_gebouwtjes(d)
	add_child(_mesh(d))
	for i in Camping.BUREN.size():
		var t := _mesh(tent([Color(0.35, 0.6, 0.35), Color(0.65, 0.4, 0.7)][i]))
		t.position = _p(Camping.BUREN[i], 0.0)
		t.rotation.y = PI if i == 0 else 0.0
		add_child(t)
	_losse_delen()


static func _p(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, h, p.y)


func _mesh(d: Array, mat: Material = Kermis3D.verf()) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	return mi


## Een tentje met de ingang aan de +x-kant.
static func tent(kleur: Color) -> Array:
	var d := []
	for kant: float in [-1.0, 1.0]:
		d.append([Vector3(0, 0.76, kant * 0.6), Vector3(3.0, 0.06, 1.96), kleur.darkened(0.12 if kant < 0.0 else 0.0), Vector3(kant * 0.896, 0, 0)])
	for i in 6:                                    # achterkant en ingang: een trapje van stroken
		var b := 2.3 * (1.0 - (i + 0.5) / 6.0)
		var y := 0.125 + i * 0.25
		d.append([Vector3(-1.36, y, 0), Vector3(0.05, 0.25, b), kleur.darkened(0.2)])
		d.append([Vector3(1.2, y, 0), Vector3(0.05, 0.25, b), Color(0.1, 0.09, 0.12)])
		if i < 5:
			for kant: float in [-1.0, 1.0]:
				d.append([Vector3(1.38, y, kant * b * 0.36), Vector3(0.04, 0.25, b * 0.24), kleur.lightened(0.2)])
	d.append([Vector3(0, 1.53, 0), Vector3(3.2, 0.07, 0.07), Color(0.85, 0.85, 0.82)])
	for x: float in [-1.4, 1.4]:                   # touwtjes en haringen
		for kant: float in [-1.0, 1.0]:
			d.append([Vector3(x, 0.08, kant * 1.62), Vector3(0.06, 0.2, 0.06), Color(0.75, 0.75, 0.78)])
			d.append([Vector3(x, 0.38, kant * 1.28), Vector3(0.025, 0.95, 0.025), Color(0.95, 0.95, 0.9), Vector3(-kant * 0.8, 0, 0)])
	return d


func _steiger(d: Array) -> void:
	var r := Camping.STEIGER
	var n := roundi(r.size.y / 0.6)
	for i in n:
		d.append([_p(Vector2(r.get_center().x, r.position.y + (i + 0.5) * r.size.y / n), 0.02), Vector3(r.size.x, 0.08, r.size.y / n - 0.05), Camping.HOUT.lightened(0.08 + (i * 7 % 3) * 0.05)])
	for x: float in [r.position.x + 0.15, r.end.x - 0.15]:
		d.append([_p(Vector2(x, r.get_center().y), -0.12), Vector3(0.15, 0.2, r.size.y), Camping.HOUT.darkened(0.2)])
		for i in 6:
			d.append([_p(Vector2(x, r.position.y + 0.3 + i * (r.size.y - 3.0) / 5.0), -2.2), Vector3(0.24, 5.2, 0.24), Camping.HOUT.darkened(0.3)])
	# Een roeibootje aan een touw, een emmer en een kruk.
	var b := Vector2(7.2, -19.0)
	d.append([_p(b, -1.42), Vector3(1.3, 0.12, 3.2), Camping.HOUT.darkened(0.1)])
	for kant: float in [-0.66, 0.66]:
		d.append([_p(b + Vector2(kant, 0), -1.2), Vector3(0.09, 0.5, 3.2), Color(0.2, 0.5, 0.75)])
	for kant: float in [-1.6, 1.6]:
		d.append([_p(b + Vector2(0, kant), -1.2), Vector3(1.38, 0.5, 0.09), Color(0.2, 0.5, 0.75)])
	d.append([_p(b, -1.05), Vector3(1.3, 0.07, 0.4), Camping.HOUT.lightened(0.1)])
	d.append([_p(Vector2(6.0, -18.0), -0.6), Vector3(1.6, 0.03, 0.03), Color(0.9, 0.88, 0.8), Vector3(0, 0, -0.5)])
	d.append([_p(Vector2(3.35, -28.2), 0.22), Vector3(0.32, 0.34, 0.32), Color(0.3, 0.5, 0.85)])


func _spullen(d: Array) -> void:
	for b: Vector2 in Camping.BANKEN:              # boomstammen
		var m := Camping.bank_maat(b)
		d.append([_p(b, 0.21), Vector3(m.x, 0.42, m.y), Camping.HOUT.darkened(0.15)])
		d.append([_p(b, 0.4), Vector3(m.x * 0.8, 0.06, m.y * 0.96), Camping.HOUT.lightened(0.15)])
	for k in 9:                                    # stenen om het vuur
		d.append([_p(Camping.VUUR + Vector2.from_angle(k * TAU / 9.0) * 0.72, 0.1), Vector3(0.32, 0.24, 0.28), Color(0.5, 0.49, 0.47).lightened((k % 3) * 0.06), Vector3(0, k * 0.8, 0)])
	for k in 3:
		d.append([_p(Camping.VUUR, 0.17), Vector3(1.0, 0.14, 0.14), Camping.HOUT.darkened(0.45), Vector3(0, k * PI / 3.0, 0.12)])
	var t := Camping.TAFEL
	d.append([_p(t, 0.74), Vector3(2.0, 0.08, 0.9), Camping.HOUT.lightened(0.12)])
	for y: float in [-0.8, 0.8]:
		d.append([_p(t + Vector2(0, y), 0.42), Vector3(2.0, 0.07, 0.3), Camping.HOUT])
	for x: float in [-0.75, 0.75]:
		d.append([_p(t + Vector2(x, 0), 0.36), Vector3(0.1, 0.72, 0.7), Camping.HOUT.darkened(0.2)])
		d.append([_p(t + Vector2(x, 0), 0.34), Vector3(0.1, 0.08, 1.8), Camping.HOUT.darkened(0.2)])
	d.append([_p(t + Vector2(-0.4, 0.1), 0.86), Vector3(0.3, 0.18, 0.3), Color(0.75, 0.2, 0.2)])
	d.append([_p(t + Vector2(0.4, -0.1), 0.83), Vector3(0.5, 0.1, 0.26), Color(0.85, 0.65, 0.35)])
	for h: Array in Camping.hekken():
		var n := roundi((h[0] as Vector2).distance_to(h[1]) / 2.2)
		for i in n + 1:
			d.append([_p((h[0] as Vector2).lerp(h[1], float(i) / n), 0.45), Vector3(0.14, 0.95, 0.14), Camping.HOUT])
		for y: float in [0.4, 0.8]:
			d.append([_p((h[0] + h[1]) * 0.5, y), Vector3((h[0] as Vector2).distance_to(h[1]), 0.1, 0.07), Camping.HOUT.lightened(0.1)])
	var v := Camping.VISBORD                       # het visbord bij de steiger
	for x: float in [-0.7, 0.7]:
		d.append([_p(v + Vector2(x, -0.5), 0.9), Vector3(0.12, 1.8, 0.12), Camping.HOUT.darkened(0.2)])
	d.append([_p(v + Vector2(0, -0.5), 1.45), Vector3(1.7, 1.0, 0.08), Camping.HOUT.lightened(0.2)])
	_label("VISBORD", _p(v + Vector2(0, -0.45), 1.74), 0.26, Camping.WIT)
	for i in 3:
		d.append([_p(v + Vector2(-0.45 + i * 0.45, -0.44), 1.3), Vector3(0.3, 0.14, 0.04), [Color(0.6, 0.7, 0.8), Color(0.5, 0.65, 0.3), Color(1.0, 0.6, 0.1)][i]])
	# Waslijn met een onderbroek waar je u tegen zegt.
	for x: float in [8.0, 12.0]:
		d.append([_p(Vector2(x, -3.2), 1.0), Vector3(0.1, 2.0, 0.1), Camping.HOUT])
	d.append([_p(Vector2(10.0, -3.2), 1.95), Vector3(4.0, 0.03, 0.03), Camping.WIT])
	for i in 4:
		var kleur: Color = [Color(0.9, 0.3, 0.3), Color(0.95, 0.95, 0.92), Color(0.3, 0.55, 0.85), Color(0.95, 0.8, 0.3)][i]
		d.append([_p(Vector2(8.6 + i * 0.92, -3.2), 1.62), Vector3(0.62, 0.62 if i != 1 else 0.36, 0.05), kleur])
	d.append([_p(Vector2(9.36, -3.2), 1.36), Vector3(0.22, 0.2, 0.05), Color(0.95, 0.95, 0.92)])
	d.append([_p(Vector2(9.68, -3.2), 1.36), Vector3(0.22, 0.2, 0.05), Color(0.95, 0.95, 0.92)])


func _gebouwtjes(d: Array) -> void:
	var r := Camping.HUTJE
	var m := r.get_center()
	for i in 7:                                    # boomstammenhut
		d.append([_p(m, 0.18 + i * 0.36), Vector3(r.size.x + (i % 2) * 0.16, 0.34, r.size.y + (i % 2) * 0.16), Camping.HOUT.lightened((i % 2) * 0.09)])
	for kant: float in [-1.0, 1.0]:
		d.append([_p(m + Vector2(0, kant * 0.92), 2.98), Vector3(r.size.x + 0.8, 0.12, 2.25), Color(0.2, 0.42, 0.25), Vector3(kant * 0.5, 0, 0)])
	d.append([_p(Vector2(r.position.x + 1.3, r.position.y - 0.1), 1.0), Vector3(1.0, 2.0, 0.1), Color(0.35, 0.22, 0.13)])
	d.append([_p(Vector2(r.position.x + 3.0, r.position.y - 0.1), 1.5), Vector3(1.2, 0.8, 0.1), Color(0.65, 0.85, 0.95)])
	_label("RECEPTIE", _p(Vector2(m.x, r.position.y - 0.18), 2.25), 0.42, Color(1.0, 0.9, 0.55)).rotation.y = PI
	var w := Camping.WC                            # de wc, met een hartje in de deur
	var q := w.get_center()
	d.append([_p(q, 1.2), Vector3(w.size.x, 2.4, w.size.y), Camping.HOUT.lightened(0.12)])
	d.append([_p(q, 2.48), Vector3(w.size.x + 0.4, 0.12, w.size.y + 0.5), Color(0.6, 0.2, 0.2), Vector3(-0.12, 0, 0)])
	d.append([_p(Vector2(q.x, w.position.y - 0.03), 1.05), Vector3(0.9, 1.9, 0.06), Camping.HOUT.darkened(0.12)])
	for x: float in [-0.08, 0.08]:
		d.append([_p(Vector2(q.x + x, w.position.y - 0.07), 1.62), Vector3(0.16, 0.16, 0.04), Color(0.1, 0.08, 0.06), Vector3(0, 0, PI * 0.25)])
	var c := Camping.CARAVAN
	d.append([_p(c, 1.45), Vector3(2.4, 1.9, 5.0), Camping.WIT])
	d.append([_p(c, 1.2), Vector3(2.44, 0.3, 5.04), Camping.ORANJE])
	d.append([_p(c, 2.44), Vector3(2.1, 0.14, 4.6), Color(0.85, 0.85, 0.83)])
	for y: float in [-0.35, 0.35]:
		d.append([_p(c + Vector2(0, y), 0.36), Vector3(2.46, 0.7, 0.62), Color(0.13, 0.13, 0.14)])
	d.append([_p(c + Vector2(-1.2, 1.5), 1.35), Vector3(0.08, 1.7, 0.8), Color(0.7, 0.72, 0.7)])
	d.append([_p(c + Vector2(-1.2, -1.0), 1.8), Vector3(0.08, 0.7, 1.7), Color(0.45, 0.65, 0.8)])
	for k in 6:                                    # luifel met strepen
		d.append([_p(c + Vector2(-2.1, -2.0 + k * 0.7), 2.25), Vector3(1.9, 0.06, 0.7), Camping.ORANJE if k % 2 == 0 else Camping.WIT, Vector3(0, 0, 0.12)])
	for y: float in [-2.2, 1.7]:
		d.append([_p(c + Vector2(-2.95, y), 1.05), Vector3(0.07, 2.1, 0.07), Color(0.7, 0.7, 0.72)])
	for x: float in [-2.6, 2.6]:                   # de poort aan het pad
		d.append([_p(Vector2(x, 12.1), 1.8), Vector3(0.36, 3.6, 0.36), Camping.HOUT])
	d.append([_p(Vector2(0, 12.1), 3.7), Vector3(6.2, 1.0, 0.25), Camping.HOUT.lightened(0.12)])
	_label("CAMPING", _p(Vector2(0, 12.24), 3.88), 0.5, Color(1.0, 0.9, 0.55))
	_label("DE NATTE SLAAPZAK", _p(Vector2(0, 12.24), 3.42), 0.33, Camping.WIT)
	_label("TOT ZIENS! (je sok hangt hier nog)", _p(Vector2(0, 11.96), 3.7), 0.27, Color(1.0, 0.9, 0.55)).rotation.y = PI


func _losse_delen() -> void:
	var fel := StandardMaterial3D.new()
	fel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fel.vertex_color_use_as_albedo = true
	fel.vertex_color_is_srgb = true
	var v := []
	for k in 7:
		var a := k * TAU / 6.0
		var ver := 0.26 if k < 6 else 0.0
		v.append([Vector3(cos(a) * ver, 0.3 if k < 6 else 0.5, sin(a) * ver), Vector3(0.24, 0.5 if k < 6 else 0.95, 0.24), Color(1.0, 0.45, 0.08) if k % 2 == 0 and k < 6 else Color(1.0, 0.8, 0.2), Vector3(sin(a) * -0.3, a, cos(a) * 0.3) if k < 6 else Vector3.ZERO])
	_vlammen = _mesh(v, fel)
	_vlammen.position = _p(Camping.VUUR, 0.15)
	add_child(_vlammen)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.6, 0.25), Color(0, 0, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	_gloed_verf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_gloed_verf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gloed_verf.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_gloed_verf.albedo_texture = tex
	_gloed = MeshInstance3D.new()
	var vlak := PlaneMesh.new()
	vlak.size = Vector2(15, 15)
	_gloed.mesh = vlak
	_gloed.material_override = _gloed_verf
	_gloed.position = _p(Camping.VUUR, 0.12)
	_gloed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gloed.visible = false
	add_child(_gloed)
	for i in 3:
		var t := _mesh(tent(Camping.TENTEN[i]))
		t.position = _p(Camping.PLEKKEN[i], 0.0)
		t.rotation.y = DRAAI[i]
		t.visible = false
		add_child(t)
		_tenten.append(t)
	# De hengel: de hand zit op (0, 0, 0), de top schuin omhoog.
	_hengel = _mesh([[Vector3(1.05, 0.75, 0), Vector3(2.6, 0.04, 0.04), Color(0.3, 0.2, 0.12), Vector3(0, 0, 0.62)], [Vector3(0.1, 0.06, 0), Vector3(0.16, 0.16, 0.14), Color(0.75, 0.75, 0.8)]])
	_lijn = _mesh([[Vector3(0, 0, 0), Vector3(1.0, 0.012, 0.012), Color(0.95, 0.95, 0.95)]], fel)
	_dobber = _mesh([[Vector3(0, 0.05, 0), Vector3(0.2, 0.16, 0.2), Color.WHITE], [Vector3(0, 0.2, 0), Vector3(0.2, 0.16, 0.2), Color(0.95, 0.15, 0.12)], [Vector3(0, 0.36, 0), Vector3(0.05, 0.2, 0.05), Color(0.95, 0.15, 0.12)]])
	_stok = _mesh([[Vector3(0.5, 0, 0), Vector3(1.0, 0.03, 0.03), Camping.HOUT.lightened(0.2)]])
	_marsh_verf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # ook in het donker zie je hoe bruin hij is
	_marsh = _mesh([[Vector3(1.0, 0, 0), Vector3(0.24, 0.19, 0.19), Color.WHITE]], _marsh_verf)
	for n: Node3D in [_hengel, _lijn, _dobber, _stok, _marsh]:
		n.visible = false
		add_child(n)
	var vormen := {
		"vis": [[Vector3(0, 0, 0), Vector3(0.16, 0.6, 0.26), Color.WHITE], [Vector3(0, 0.34, 0), Vector3(0.13, 0.16, 0.18), Color(0.85, 0.85, 0.85)], [Vector3(0, -0.4, 0), Vector3(0.05, 0.26, 0.42), Color(0.75, 0.75, 0.75)], [Vector3(0, 0, 0.2), Vector3(0.05, 0.24, 0.2), Color(0.75, 0.75, 0.75)], [Vector3(0.0, 0.32, 0.05), Vector3(0.18, 0.06, 0.06), Color(0.02, 0.02, 0.02)]],
		"schoen": [[Vector3(0, 0.1, -0.1), Vector3(0.24, 0.36, 0.26), Color.WHITE], [Vector3(0, -0.06, 0.12), Vector3(0.24, 0.18, 0.5), Color(0.85, 0.85, 0.85)], [Vector3(0, -0.17, 0.08), Vector3(0.26, 0.06, 0.62), Color(0.2, 0.2, 0.2)]],
		"kist": [[Vector3(0, 0, 0), Vector3(0.36, 0.3, 0.52), Color.WHITE], [Vector3(0, 0.2, 0), Vector3(0.38, 0.14, 0.54), Color(0.8, 0.8, 0.8)], [Vector3(0.2, 0.1, 0), Vector3(0.04, 0.12, 0.1), Color(0.4, 0.4, 0.3)]],
		"doek": [[Vector3(0, 0.1, 0), Vector3(0.05, 0.26, 0.6), Color.WHITE], [Vector3(0, -0.1, -0.18), Vector3(0.05, 0.2, 0.22), Color(0.92, 0.92, 0.92)], [Vector3(0, -0.1, 0.18), Vector3(0.05, 0.2, 0.22), Color(0.92, 0.92, 0.92)]],
		"ring": []}
	for k in 10:
		var a := k * TAU / 10.0
		vormen.ring.append([Vector3(0, sin(a), cos(a)) * 0.34, Vector3(0.14, 0.24, 0.14), Color.WHITE if k % 2 == 0 else Color(0.88, 0.88, 0.88), Vector3(-a, 0, 0)])
	_vangst_verf.vertex_color_use_as_albedo = true
	for naam: String in vormen:
		var n := _mesh(vormen[naam], _vangst_verf)
		n.visible = false
		add_child(n)
		_vangst[naam] = n
	_monster = maak_monster()
	_monster.visible = false
	add_child(_monster)


## Het Monster van Vlog Ness met zijn selfiestick (neus naar +z). Rijdt ook mee in de Optocht.
static func maak_monster() -> Node3D:
	var m := Node3D.new()
	var groen := Color(0.25, 0.6, 0.42)
	var l := []
	for i in 7:                                    # een lange nek, een vriendelijke kop en twee bulten
		l.append([Vector3(sin(i * 0.5) * 0.35, 0.3 + i * 0.75, 0), Vector3(1.2 - i * 0.07, 0.85, 1.1 - i * 0.07), groen.lightened((i % 2) * 0.06)])
	l.append_array([[Vector3(0.3, 5.75, 0.5), Vector3(1.3, 0.95, 2.0), groen.lightened(0.05)], [Vector3(0.3, 5.5, 1.55), Vector3(1.1, 0.4, 0.4), Color(0.95, 0.6, 0.65)],
		[Vector3(0.0, 0.0, -2.6), Vector3(1.4, 1.5, 1.8), groen], [Vector3(0.0, -0.2, -5.0), Vector3(1.2, 1.1, 1.5), groen.darkened(0.06)]])
	for x: float in [-0.12, 0.72]:
		l.append([Vector3(x, 6.4, 0.6), Vector3(0.42, 0.5, 0.42), Color.WHITE])
		l.append([Vector3(x, 6.42, 0.83), Vector3(0.18, 0.24, 0.06), Color(0.05, 0.05, 0.08)])
	# Een petje achterstevoren, en een vin met een selfiestick. Op het scherm zie je hem zelf, met jou achter zich.
	l.append_array([[Vector3(0.3, 6.84, 0.1), Vector3(1.4, 0.45, 1.5), Color(0.85, 0.15, 0.2)], [Vector3(0.3, 6.68, -0.95), Vector3(1.0, 0.1, 0.8), Color(0.85, 0.15, 0.2)],
		[Vector3(-1.0, 3.5, 0.6), Vector3(1.5, 0.45, 0.6), groen, Vector3(0, 0, -0.5)], [Vector3(-2.0, 4.75, 1.45), Vector3(0.12, 2.6, 0.12), Color(0.15, 0.15, 0.17), Vector3(0.6, 0, 0.25)],
		[Vector3(-2.3, 6.3, 2.2), Vector3(2.5, 1.6, 0.14), Color(0.08, 0.08, 0.1)]])
	m.add_child(_deel(l, Kermis3D.verf()))
	l = []
	l.append_array([[Vector3(-2.3, 6.3, 2.11), Vector3(2.3, 1.4, 0.06), Color(0.45, 0.75, 0.95)],
		[Vector3(-2.3, 5.85, 2.07), Vector3(2.3, 0.5, 0.05), Color(0.2, 0.4, 0.75)],
		[Vector3(-1.85, 6.1, 2.04), Vector3(0.55, 1.0, 0.05), groen], [Vector3(-1.85, 6.65, 2.04), Vector3(0.6, 0.18, 0.05), Color(0.85, 0.15, 0.2)],
		[Vector3(-1.98, 6.42, 2.01), Vector3(0.13, 0.15, 0.05), Color.WHITE], [Vector3(-1.72, 6.42, 2.01), Vector3(0.13, 0.15, 0.05), Color.WHITE],
		[Vector3(-2.85, 5.95, 2.03), Vector3(0.24, 0.32, 0.05), Color(0.98, 0.78, 0.15)], [Vector3(-2.85, 6.2, 2.03), Vector3(0.2, 0.2, 0.05), Color(0.95, 0.78, 0.65)],
		[Vector3(-3.25, 6.85, 2.03), Vector3(0.16, 0.16, 0.05), Color(1.0, 0.1, 0.1)]])
	var fel := StandardMaterial3D.new()            # het scherm geeft zelf licht
	fel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fel.vertex_color_use_as_albedo = true
	fel.vertex_color_is_srgb = true
	m.add_child(_deel(l, fel))
	return m


static func _deel(d: Array, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = mat
	return mi


func _label(tekst: String, plek: Vector3, groot: float, kleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 80
	l.outline_size = 12
	l.pixel_size = groot / 80.0
	l.modulate = kleur
	l.outline_modulate = Color(0.12, 0.07, 0.03)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = 120.0
	add_child(l)
	return l


func _process(_dt: float) -> void:
	if spel == null or spel.speler_pos().distance_to(Camping.MIDDEN) > 200.0:
		return
	var k := spel.kamperen
	var nu := Time.get_ticks_msec() * 0.001
	_vlammen.scale = Vector3(1.0 + sin(nu * 9.0) * 0.08, 1.0 + sin(nu * 13.0) * 0.16 + sin(nu * 7.3) * 0.08, 1.0 + cos(nu * 11.0) * 0.08)
	_vlammen.rotation.y = nu * 0.7
	var nacht := spel.klimaat.nacht()
	_gloed.visible = nacht > 0.05
	_gloed_verf.albedo_color = Color(1, 1, 1) * nacht * (0.85 + sin(nu * 9.0) * 0.05)
	for i in 3:
		_tenten[i].visible = k.tent == i
		if k.tent == i:                            # hij gaat steeds een stukje verder overeind
			var af := float(k.slagen) / Kamperen.SLAGEN
			_tenten[i].scale = Vector3(1.0, 0.18 + 0.82 * af, 1.0)
			_tenten[i].rotation.z = (1.0 - af) * 0.12 * sin(k.slagen * 2.0) + k.klop * 0.12
	var s := spel.speler
	var h := s.pos + s.vooruit() * 0.3 + s.vooruit().orthogonal() * -0.32      # in zijn rechterhand
	var hand := to_local(Vector3(h.x, s.hoogte + 1.0, h.y))
	var vist := k.vist()
	var draai := -((Camping.DOBBER if vist else Camping.VUUR) - Vector2(hand.x, hand.z)).angle()
	_hengel.visible = vist
	_lijn.visible = vist
	_dobber.visible = vist and k.fase != Kamperen.Fase.TOON
	var top := hand
	if vist:
		_hengel.position = hand
		var buig := 0.0 if k.fase == Kamperen.Fase.WACHT else 0.25 + (0.25 if k.trekt else 0.0)
		_hengel.rotation = Vector3(0, draai, -buig + (sin(nu * 30.0) * 0.03 if k.trekt else 0.0))
		top = _hengel.transform * Vector3(2.1, 1.5, 0)
	var eind := _p(Camping.DOBBER, 0.0)
	if _dobber.visible:
		var y := -Camping.VLOER - 0.04 + sin(nu * 2.0) * 0.03
		if k.fase == Kamperen.Fase.WACHT and fmod(nu, 2.7) < 0.25:
			y -= 0.08                              # hij knabbelt er alleen maar aan
		elif k.fase == Kamperen.Fase.BEET:
			y -= 0.32 + sin(nu * 25.0) * 0.06
		eind = eind.lerp(_p(Camping.VISPLEK + Vector2(0, -1.8), 0.0), k.binnen)
		if k.trekt:
			eind.x += sin(nu * 14.0) * 0.5
		eind.y = y
		_dobber.position = eind
	for naam: String in _vangst:
		_vangst[naam].visible = false
	if k.fase == Kamperen.Fase.TOON:
		var v: Array = Kamperen.VANGST[k.vis]
		var n: MeshInstance3D = _vangst[v[1]]
		n.visible = true
		eind = top - Vector3(0, 0.75, 0)
		n.scale = Vector3.ONE * (clampf(0.7 + sqrt(k.kilo) * 0.38, 0.8, 2.2) if v[1] == "vis" else 1.3)
		n.position = eind - Vector3(0, 0.4 * n.scale.y, 0)
		n.rotation.y = draai + sin(nu * 6.0) * 0.5
		_vangst_verf.albedo_color = v[2]
	if vist:
		_lijn.position = (top + eind) * 0.5
		_lijn.scale = Vector3(top.distance_to(eind), 1, 1)
		var naar := (eind - top).normalized()
		var zij := naar.cross(Vector3.UP if absf(naar.y) < 0.95 else Vector3.RIGHT).normalized()
		_lijn.basis = Basis(naar * top.distance_to(eind), zij.cross(naar), zij)
	var bakt := k.fase == Kamperen.Fase.BAK
	_stok.visible = bakt
	_marsh.visible = bakt
	if bakt:
		for n: Node3D in [_stok, _marsh]:
			n.position = hand
			n.rotation = Vector3(0, draai, 0.28)
		_marsh_verf.albedo_color = Color(1.0, 0.98, 0.94).lerp(Color(0.85, 0.55, 0.2), clampf(k.gaar, 0.0, 1.0)).lerp(Color(0.08, 0.06, 0.05), clampf((k.gaar - 1.0) * 3.5, 0.0, 1.0))
		_marsh_verf.emission_enabled = k.brandt
		_marsh_verf.emission = Color(1.0, 0.45, 0.1) * (1.0 + sin(nu * 20.0) * 0.3)
	_monster.visible = k.fase == Kamperen.Fase.MONSTER
	if _monster.visible:
		var op := smoothstep(0.0, 1.6, k.tijd) * (1.0 - smoothstep(Kamperen.VLOG_TIJD - 0.9, Kamperen.VLOG_TIJD, k.tijd))
		_monster.position = _p(Camping.VISPLEK + Vector2(-0.4, -8.0), -Camping.VLOER - 3.0 - 7.5 * (1.0 - op) + sin(nu * 1.7) * 0.08)
		var om := smoothstep(Kamperen.OMDRAAI - 0.6, Kamperen.OMDRAAI + 0.2, k.tijd)      # eerst zie je alleen zijn rug
		_monster.rotation = Vector3(0, PI * (1.0 - om) + sin(nu * 1.5) * 0.1, 0)


## Het pad van de weg naar de poort volgt de grond.
func _pad(mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(Camping.PADKLEUR)
	st.set_uv2(Vector2.ZERO)
	var r := Camping.PAD
	var nx := 3
	var ny := roundi(r.size.y)
	for i in nx:
		for j in ny:
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := r.position + (Vector2(i, j) + k) * r.size / Vector2(nx, ny)
				var w := Camping.plek(p)
				st.add_vertex(Vector3(p.x, spel.terrein.bereken(w.x, w.y) - Camping.VLOER + 0.07, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.visibility_range_end = ZIE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
