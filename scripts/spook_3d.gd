class_name Spook3D
extends Node3D
## De binnenkant van het spookhuis in 3D: een donkere gang met een lamp op het karretje en een gekleurde lamp bij het spook
## dat net tevoorschijn springt. Wordt pas gebouwd als je er voor het eerst in gaat. Leest alleen uit Spookrit.

const S := Spookrit.Soort
const WIT := Color(0.93, 0.95, 1.0)
const ZWART := Color(0.05, 0.04, 0.07)
const BOT := Color(0.93, 0.9, 0.8)
const HOUT := Color(0.36, 0.22, 0.13)
const GROEN := Color(0.45, 0.68, 0.4)

var spel: Spel
var kijken: Kijken
var trilling: Trilling
var _camera := Camera3D.new()
var _lamp := OmniLight3D.new()
var _spot := OmniLight3D.new()
var _kar: Node3D
var _hoofd: Node3D
var _schedel: Node3D                 ## het hoofd als het weer op het skelet zit
var _ik: Poppetje3D
var _spoken: Array[Node3D] = []
var _deuren: Array = []              ## per deur: [linkerhelft, rechterhelft]
var _deksel: Node3D
var _roep: Label3D
var _skelet_roep: Array[Label3D] = []
var _arm: Node3D
var _gloei := StandardMaterial3D.new()
var _gebouwd := false


func start(s: Spel) -> void:
	spel = s
	for n: Node in [_camera, _lamp, _spot]:
		add_child(n)
	zet_actief(false)


func zet_actief(aan: bool) -> void:
	visible = aan
	process_mode = Node.PROCESS_MODE_INHERIT if aan else Node.PROCESS_MODE_DISABLED
	if not aan:
		_camera.current = false
		if _ik:
			_ik.queue_free()
			_ik = null
		return
	if not _gebouwd:
		_gebouwd = true
		_bouw()
	if _ik:
		_ik.queue_free()
	_ik = Poppetje3D.new()
	add_child(_ik)
	_ik.start(spel.spook.loper)
	_camera.current = true
	_process(0.0)


# ---------------------------------------------------------------- hulpjes

## Plek langs de gang: m = meters, opzij (rechts is plus), hoog boven de vloer.
static func _bij(m: float, opzij: float, hoog: float) -> Vector3:
	var t := Spookrit.stand(m)
	return t.origin + t.basis.z * opzij + Vector3.UP * hoog


## Een stand die rechtop staat en met zijn neus (+x) naar `naar` kijkt.
static func _kijk(plek: Vector3, naar: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-naar.z, naar.x)), plek)


## Een blok langs de gang: maat = (langs, hoog, opzij).
static func _blok(d: Array, m: float, opzij: float, hoog: float, maat: Vector3, kleur: Color, kantel := 0.0) -> void:
	var voor := Spookrit.stand(m).basis.x
	d.append([_bij(m, opzij, hoog), maat, kleur, Vector3(kantel, atan2(-voor.z, voor.x), asin(voor.y))])


func _mesh(d: Array, gloeit := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = _gloei if gloeit else Kermis3D.verf()
	return mi


func _wezen(d: Array, licht: Array = []) -> Node3D:
	var n := Node3D.new()
	n.add_child(_mesh(d))
	if not licht.is_empty():
		n.add_child(_mesh(licht, true))
	add_child(n)
	return n


func _label(groot: float) -> Label3D:
	var l := Label3D.new()
	l.font_size = 72
	l.outline_size = 20
	l.pixel_size = groot / 72.0
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_modulate = Color(0.1, 0.02, 0.15)
	add_child(l)
	return l


# ---------------------------------------------------------------- bouwen

func _bouw() -> void:
	_gloei.vertex_color_use_as_albedo = true
	_gloei.vertex_color_is_srgb = true
	_gloei.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.4, 0.75)
	env.ambient_light_energy = 0.3
	_camera.environment = env
	_camera.fov = 68.0
	_camera.near = 0.1
	_camera.far = 45.0
	_lamp.light_color = Color(1.0, 0.85, 0.6)
	_lamp.omni_range = 11.0
	_lamp.light_energy = 1.6
	_spot.omni_range = 6.0
	_gang()
	_aankleding()
	_maak_deuren()
	_maak_spoken()
	_maak_skeletten()
	_maak_kar()
	_roep = _label(0.34)


static func kamer(m: float) -> int:
	return 0 if m < Spookrit.KAMERS[0] else 1 if m < Spookrit.KAMERS[1] else 2


static func muurkleur(m: float) -> Color:
	var i := floori(m)
	match kamer(m):
		0: return Color(0.42, 0.16, 0.45) if posmod(i, 2) else Color(0.52, 0.24, 0.5)          # gestreept behang
		1: return Color(0.33, 0.37, 0.33).darkened(0.12 * posmod(i * 7, 3))                       # keldersteen
	return Color(0.12, 0.15, 0.3).lightened(0.03 * posmod(i, 3))                                  # nacht


static func vloerkleur(m: float) -> Color:
	match kamer(m):
		0: return Color(0.33, 0.2, 0.13).darkened(0.12 * posmod(floori(m), 2))
		1: return Color(0.25, 0.26, 0.27).darkened(0.12 * posmod(floori(m), 2))
	return Color(0.2, 0.3, 0.17).darkened(0.1 * posmod(floori(m), 2))


## Vloer, muren en plafond, in stukken van 20 m: de lampen hoeven dan maar op een paar stukken te schijnen.
func _gang() -> void:
	const B := Spookrit.BREED
	const H := Spookrit.HOOG
	for deel in 7:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 20:
			var m := -5.0 + deel * 20.0 + i
			if m >= 127.0:
				break
			var k := kamer(m + 0.5)
			var boven := Color(0.2, 0.12, 0.22) if k == 0 else Color(0.22, 0.23, 0.22) if k == 1 else Color(0.03, 0.04, 0.12)
			_plaat(st, m, [[-B, 0.0], [B, 0.0]], vloerkleur(m + 0.5), Vector3.UP)
			_plaat(st, m, [[-B, H], [B, H]], boven, Vector3.DOWN)
			for kant: float in [-1.0, 1.0]:
				var naar := Spookrit.stand(m + 0.5).basis.z * -kant
				_plaat(st, m, [[B * kant, 0.0], [B * kant, 1.1]], muurkleur(m + 0.5) if k > 0 else HOUT, naar)
				_plaat(st, m, [[B * kant, 1.1], [B * kant, H]], muurkleur(m + 0.5), naar)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = Kermis3D.verf()
		add_child(mi)
	var einden := []
	_blok(einden, -5.0, 0.0, H * 0.5, Vector3(0.2, H, B * 2.0), ZWART)
	_blok(einden, 126.0, 0.0, H * 0.5, Vector3(0.2, H, B * 2.0), Color(0.75, 0.85, 1.0))
	add_child(_mesh(einden))


func _plaat(st: SurfaceTool, m: float, rand: Array, kleur: Color, naar: Vector3) -> void:
	var p := [_bij(m, rand[0][0], rand[0][1]), _bij(m + 1.0, rand[0][0], rand[0][1]), _bij(m + 1.0, rand[1][0], rand[1][1]), _bij(m, rand[1][0], rand[1][1])]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(naar) > 0.0:       # met de klok mee van binnen gezien
		p.reverse()
	st.set_color(kleur)
	st.set_normal(naar)
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(p[i])


func _aankleding() -> void:
	var d := []
	var l := []
	for i in 126:                                              # de rails
		for kant: float in [-0.4, 0.4]:
			_blok(d, i - 3.5, kant, 0.05, Vector3(1.04, 0.08, 0.08), Color(0.5, 0.5, 0.55))
		if i % 2:
			_blok(d, i - 3.5, 0.0, 0.02, Vector3(0.2, 0.05, 1.2), HOUT.darkened(0.3))
	for i in 20:                                               # kaarsen en fakkels
		var m := 2.0 + i * 6.0
		var kant := 1.0 if i % 2 else -1.0
		_blok(d, m, kant * 2.8, 1.75, Vector3(0.12, 0.35, 0.12), BOT if kamer(m) == 0 else HOUT)
		_blok(d, m, kant * 2.86, 1.55, Vector3(0.3, 0.06, 0.28), Color(0.5, 0.42, 0.2))
		_blok(l, m, kant * 2.8, 2.02, Vector3(0.1, 0.2, 0.1), Color(1.0, 0.7, 0.2) if kamer(m) < 2 else Color(0.4, 1.0, 0.6))
	for i in 5:                                                # schilderijen met ogen die gloeien
		var m := 6.5 + i * 6.2
		var kant := 1.0 if i % 2 == 0 else -1.0
		_blok(d, m, kant * 2.94, 2.1, Vector3(1.2, 1.4, 0.08), Color(0.7, 0.55, 0.2))
		_blok(d, m, kant * 2.9, 2.1, Vector3(0.95, 1.15, 0.08), Color(0.15, 0.2, 0.22))
		_blok(d, m, kant * 2.86, 1.8, Vector3(0.6, 0.5, 0.06), Kermis.KLEUREN[i].darkened(0.4))
		_blok(d, m, kant * 2.85, 2.25, Vector3(0.36, 0.42, 0.06), GROEN if i % 2 else Color(0.85, 0.75, 0.65))
		for x: float in [-0.09, 0.09]:
			_blok(l, m + x, kant * 2.8, 2.3, Vector3(0.07, 0.05, 0.03), Color(1.0, 0.9, 0.3))
	for i in 10:                                               # spinnenwebben in de hoeken
		var m := 4.0 + i * 8.3
		for k in 4:
			_blok(d, m, (2.7 - k * 0.22) * (1.0 if i % 2 else -1.0), 3.5 - k * 0.08, Vector3(0.02, 0.02, 0.9 - k * 0.1), Color(0.75, 0.75, 0.8), (0.8 - k * 0.12) * (-1.0 if i % 2 else 1.0))
	for m: float in [40.5, 42.0, 55.0, 64.0, 71.5]:            # tonnen met groene drab in de kelder
		_blok(d, m, 2.35, 0.5, Vector3(0.8, 1.0, 0.8), HOUT)
		_blok(d, m, 2.35, 0.75, Vector3(0.84, 0.08, 0.84), Color(0.4, 0.4, 0.42))
		_blok(l, m, 2.35, 1.02, Vector3(0.6, 0.06, 0.6), Color(0.4, 0.9, 0.2))
	for i in 7:                                                # kettingen aan het plafond
		for k in 5:
			_blok(d, 42.0 + i * 5.0, -2.2 if i % 2 else 1.7, 3.6 - k * 0.2, Vector3(0.05 if k % 2 else 0.12, 0.18, 0.12 if k % 2 else 0.05), Color(0.45, 0.45, 0.5))
	for i in 9:                                                # grafstenen
		var m := 82.5 + i * 3.7
		var kant := -1.0 if i % 2 else 1.0
		_blok(d, m, kant * 2.3, 0.5, Vector3(0.22, 1.1, 0.7), Color(0.5, 0.52, 0.55), 0.12 * (i % 3 - 1))
		_blok(d, m, kant * 2.3, 1.1, Vector3(0.2, 0.2, 0.45), Color(0.5, 0.52, 0.55), 0.12 * (i % 3 - 1))
	for i in 6:                                                # pompoenen met een lachend gezicht
		var m := 83.8 + i * 5.6
		var z := 1.9 if i % 2 else -1.9
		var uit := signf(z)
		_blok(d, m, z, 0.28, Vector3(0.6, 0.5, 0.6), Color(0.95, 0.45, 0.08))
		_blok(d, m, z, 0.58, Vector3(0.1, 0.16, 0.1), Color(0.25, 0.4, 0.12))
		for x: float in [-0.14, 0.14]:
			_blok(l, m + x, z - uit * 0.31, 0.36, Vector3(0.11, 0.11, 0.02), Color(1.0, 0.9, 0.3))
		_blok(l, m, z - uit * 0.31, 0.18, Vector3(0.34, 0.08, 0.02), Color(1.0, 0.9, 0.3))
	for i in 60:                                               # sterren, en een maan met een gezicht
		_blok(l, 81.0 + fposmod(i * 7.3, 38.0), fposmod(i * 2.7, 5.4) - 2.7, 3.66, Vector3(0.05, 0.02, 0.05), Color(0.9, 0.95, 1.0))
	_blok(l, 104.0, 2.9, 2.75, Vector3(1.1, 1.1, 0.05), Color(1.0, 0.95, 0.7))
	for m: float in Spookrit.HOOFD_OP:                         # planken waar het hoofd kan liggen
		_blok(d, m, -2.5, 1.0, Vector3(1.1, 0.08, 0.9), HOUT.lightened(0.15))
		_blok(d, m - 0.35, -2.6, 1.2, Vector3(0.16, 0.32, 0.16), Color(0.3, 0.6, 0.4))
		_blok(d, m + 0.38, -2.6, 1.14, Vector3(0.2, 0.2, 0.2), Color(0.6, 0.3, 0.5))
	# De dingen waar een paar spoken in wonen.
	var kist := Color(0.25, 0.13, 0.1)
	_blok(d, 67.0, 2.75, 1.25, Vector3(1.3, 2.5, 0.4), kist)
	_blok(d, 67.0, 2.52, 1.25, Vector3(1.05, 2.25, 0.06), Color(0.6, 0.08, 0.12))
	_blok(d, 27.0, -2.93, 2.0, Vector3(1.6, 1.9, 0.1), Color(0.85, 0.65, 0.2))
	_blok(d, 27.0, -2.87, 2.0, Vector3(1.3, 1.6, 0.06), ZWART)
	_blok(d, 90.5, 1.7, 0.08, Vector3(1.5, 0.2, 1.3), Color(0.3, 0.2, 0.12))
	_blok(d, 90.5, 2.6, 0.8, Vector3(1.0, 1.6, 0.2), Color(0.5, 0.52, 0.55))
	add_child(_mesh(d))
	add_child(_mesh(l, true))


func _maak_deuren() -> void:
	for m: float in Spookrit.DEUREN:
		var paar := []
		for kant: float in [-1.0, 1.0]:
			var n := Node3D.new()
			var d := [[Vector3(0, 1.8, -kant * 1.45), Vector3(0.12, 3.6, 2.9), Color(0.3, 0.1, 0.12)], [Vector3(-0.08, 2.5, -kant * 1.45), Vector3(0.06, 1.1, 1.9), Color(0.42, 0.16, 0.16)],
				[Vector3(-0.08, 1.0, -kant * 1.45), Vector3(0.06, 1.1, 1.9), Color(0.42, 0.16, 0.16)]]
			var oog := [[Vector3(-0.12, 2.5, -kant * 1.9), Vector3(0.04, 0.4, 0.5), Color(1.0, 0.75, 0.1)], [Vector3(-0.15, 2.5, -kant * 2.0), Vector3(0.03, 0.3, 0.14), ZWART]]
			n.add_child(_mesh(d))
			n.add_child(_mesh(oog, true))
			n.position = _bij(m, kant * 2.95, 0.0)
			add_child(n)
			paar.append(n)
		_deuren.append(paar)


## Alle spoken kijken naar +x en staan met hun voeten op 0.
func _maak_spoken() -> void:
	var ogen := func(x: float, h: float, z: float, groot: float, kleur: Color) -> Array:
		return [[Vector3(x, h, z), Vector3(0.04, groot, groot), kleur], [Vector3(x, h, -z), Vector3(0.04, groot, groot), kleur]]
	for q: Array in Spookrit.SPOKEN:
		var n: Node3D
		match q[0]:
			S.SPOOK:
				n = _wezen(_laken(1.0), ogen.call(0.36, 1.45, 0.15, 0.17, ZWART) + [[Vector3(0.37, 1.1, 0), Vector3(0.04, 0.3, 0.22), ZWART]])
			S.REUS:
				n = _wezen(_laken(1.55), ogen.call(0.56, 2.3, 0.26, 0.3, ZWART) + [[Vector3(0.57, 1.65, 0), Vector3(0.04, 0.55, 0.7), Color(0.5, 0.05, 0.1)], [Vector3(0.6, 1.86, 0), Vector3(0.03, 0.12, 0.6), WIT]])
			S.PORTRET:                                         # een hoofd op een veer
				var d := []
				for i in 7:
					d.append([Vector3(-1.5 + i * 0.2, 0.02, 0), Vector3(0.05, 0.34, 0.34), Color(0.7, 0.7, 0.75), Vector3(0, 0, 0.35 if i % 2 else -0.35)])
				d.append([Vector3(0.1, 0.05, 0), Vector3(0.45, 0.6, 0.5), GROEN])
				d.append([Vector3(0.05, 0.4, 0), Vector3(0.55, 0.16, 0.6), Color(0.85, 0.85, 0.9)])
				d.append([Vector3(-0.1, 0.62, 0), Vector3(0.3, 0.4, 0.4), Color(0.85, 0.85, 0.9)])
				d.append([Vector3(0.36, 0.02, 0), Vector3(0.18, 0.2, 0.12), GROEN.lightened(0.2)])
				d.append([Vector3(0.34, -0.15, 0), Vector3(0.06, 0.1, 0.34), Color(0.8, 0.1, 0.2)])
				n = _wezen(d, ogen.call(0.34, 0.16, 0.13, 0.15, Color(1.0, 0.95, 0.5)) + ogen.call(0.37, 0.16, 0.11, 0.06, ZWART))
			S.SPIN:
				var d := [[Vector3(0, 0, 0), Vector3(0.75, 0.6, 0.75), Color(0.2, 0.12, 0.25)], [Vector3(0.5, -0.05, 0), Vector3(0.45, 0.42, 0.5), Color(0.28, 0.17, 0.33)], [Vector3(-0.1, 3.0, 0), Vector3(0.03, 5.5, 0.03), WIT]]
				for i in 4:
					for kant: float in [-1.0, 1.0]:
						d.append([Vector3(0.3 - i * 0.2, 0.2, kant * 0.6), Vector3(0.08, 0.08, 0.7), Color(0.2, 0.12, 0.25), Vector3(-kant * 0.6, kant * (i - 1.5) * 0.3, 0)])
						d.append([Vector3(0.36 - i * 0.24, 0.05, kant * 1.05), Vector3(0.07, 0.75, 0.07), Color(0.9, 0.3, 0.5)])
				n = _wezen(d, ogen.call(0.74, 0.05, 0.13, 0.14, Color(1.0, 0.2, 0.2)) + ogen.call(0.74, 0.2, 0.06, 0.07, Color(1.0, 0.2, 0.2)))
			S.VAMPIER:
				var d := [[Vector3(-0.08, 0.95, 0), Vector3(0.2, 1.5, 0.95), Color(0.1, 0.06, 0.12)], [Vector3(0.06, 0.95, 0), Vector3(0.22, 1.1, 0.5), Color(0.15, 0.12, 0.17)], [Vector3(0.18, 1.2, 0), Vector3(0.03, 0.5, 0.2), WIT],
					[Vector3(0.2, 1.4, 0), Vector3(0.05, 0.1, 0.22), Color(0.85, 0.1, 0.15)], [Vector3(0.06, 1.72, 0), Vector3(0.3, 0.36, 0.3), Color(0.82, 0.85, 0.9)], [Vector3(0.03, 1.92, 0), Vector3(0.34, 0.12, 0.34), ZWART],
					[Vector3(0.21, 1.86, 0), Vector3(0.04, 0.1, 0.08), ZWART], [Vector3(-0.1, 1.55, 0), Vector3(0.1, 0.4, 0.7), Color(0.6, 0.05, 0.1)]]
				for kant: float in [-1.0, 1.0]:
					d.append([Vector3(0.3, 1.35, kant * 0.36), Vector3(0.7, 0.14, 0.14), Color(0.15, 0.12, 0.17), Vector3(0, 0, 0.3)])
					d.append([Vector3(0.68, 1.48, kant * 0.36), Vector3(0.14, 0.14, 0.14), Color(0.82, 0.85, 0.9)])
					d.append([Vector3(0.22, 1.56, kant * 0.06), Vector3(0.03, 0.11, 0.04), Color.WHITE])
				n = _wezen(d, ogen.call(0.22, 1.76, 0.07, 0.06, Color(1.0, 0.15, 0.15)))
			S.MUMMIE:
				var d := []
				for i in 12:
					d.append([Vector3(0.02 * (i % 2), 0.08 + i * 0.155, 0), Vector3(0.3 + 0.02 * (i % 3), 0.14, 0.3 if i > 9 else 0.48 - 0.04 * (i % 2)), Color(0.9, 0.87, 0.76).darkened(0.1 * (i % 2)), Vector3(0.09 * (i % 3 - 1), 0, 0)])
				for kant: float in [-1.0, 1.0]:
					d.append([Vector3(0.38, 1.3, kant * 0.28), Vector3(0.75, 0.15, 0.15), Color(0.88, 0.85, 0.74)])
				d.append([Vector3(0.8, 1.3, 0.28), Vector3(0.24, 0.24, 0.26), WIT])       # een lege wc-rol
				d.append([Vector3(0.93, 1.3, 0.28), Vector3(0.02, 0.1, 0.1), HOUT])
				d.append([Vector3(-0.15, 0.7, 0.2), Vector3(0.03, 0.9, 0.12), WIT])
				n = _wezen(d, ogen.call(0.2, 1.72, 0.07, 0.08, Color(1.0, 0.95, 0.4)))
			S.ZOMBIE:
				var d := [[Vector3(0, 0.95, 0), Vector3(0.26, 0.7, 0.46), Color(0.45, 0.3, 0.2)], [Vector3(0, 0.4, 0.12), Vector3(0.18, 0.8, 0.17), Color(0.25, 0.28, 0.4)], [Vector3(0, 0.4, -0.12), Vector3(0.18, 0.8, 0.17), Color(0.25, 0.28, 0.4)],
					[Vector3(0.03, 1.5, 0), Vector3(0.32, 0.38, 0.32), GROEN, Vector3(0.25, 0, 0)], [Vector3(0, 1.72, 0.03), Vector3(0.2, 0.1, 0.24), Color(0.95, 0.6, 0.65), Vector3(0.25, 0, 0)], [Vector3(0.2, 1.38, 0), Vector3(0.03, 0.08, 0.2), ZWART]]
				for kant: float in [-1.0, 1.0]:
					d.append([Vector3(0.4, 1.2 + kant * 0.06, kant * 0.27), Vector3(0.75, 0.13, 0.13), GROEN])
				n = _wezen(d, ogen.call(0.2, 1.54, 0.08, 0.1, Color(1.0, 1.0, 0.7)))
			_:                                                 # zeven vleermuizen
				var d := []
				var l := []
				for i in 7:
					var c := Vector3(-i * 0.5, sin(i * 2.1) * 0.45, sin(i * 1.3 + 0.4) * 1.5)
					d.append([c, Vector3(0.24, 0.26, 0.2), Color(0.3, 0.2, 0.38)])
					for kant: float in [-1.0, 1.0]:
						d.append([c + Vector3(0, 0.12, kant * 0.32), Vector3(0.24, 0.04, 0.5), Color(0.22, 0.14, 0.28), Vector3(-kant * 0.5, 0, 0)])
						d.append([c + Vector3(0.04, 0.18, kant * 0.07), Vector3(0.05, 0.12, 0.05), Color(0.3, 0.2, 0.38)])
						l.append([c + Vector3(0.13, 0.03, kant * 0.05), Vector3(0.02, 0.05, 0.05), Color(1.0, 0.8, 0.2)])
				n = _wezen(d, l)
		_spoken.append(n)
	_deksel = _wezen([[Vector3(0, 1.25, 0), Vector3(0.12, 2.5, 1.3), Color(0.3, 0.16, 0.12)], [Vector3(0.07, 1.6, 0), Vector3(0.04, 0.9, 0.14), Color(0.8, 0.65, 0.2)], [Vector3(0.07, 1.75, 0), Vector3(0.04, 0.14, 0.5), Color(0.8, 0.65, 0.2)]])


## Een laken met een golvende onderkant en twee armpjes.
static func _laken(k: float) -> Array:
	var d := []
	for r: Array in [[0.25, 0.86, 0.3], [0.6, 0.78, 0.5], [1.0, 0.68, 0.5], [1.4, 0.6, 0.5], [1.7, 0.42, 0.2]]:
		for draai in 2:
			d.append([Vector3(0, r[0], 0) * k, Vector3(r[1], r[2], r[1]) * k, WIT if draai else WIT.darkened(0.06), Vector3(0, draai * PI * 0.25, 0)])
	for kant: float in [-1.0, 1.0]:
		d.append([Vector3(0.3, 1.15, kant * 0.45) * k, Vector3(0.6, 0.22, 0.24) * k, WIT, Vector3(0, -kant * 0.3, 0.35)])
	return d


static func _hoofd_blokken() -> Array:
	return [[Vector3(0, 0.2, 0), Vector3(0.32, 0.3, 0.3), BOT], [Vector3(0.06, 0.05, 0), Vector3(0.22, 0.1, 0.22), BOT.darkened(0.08)], [Vector3(0.165, 0.2, 0.075), Vector3(0.02, 0.1, 0.09), ZWART], [Vector3(0.165, 0.2, -0.075), Vector3(0.02, 0.1, 0.09), ZWART],
		[Vector3(0.165, 0.12, 0), Vector3(0.02, 0.05, 0.04), ZWART], [Vector3(0.175, 0.055, 0), Vector3(0.01, 0.02, 0.2), ZWART]]


## Twee keer hetzelfde skelet: bij het begin zonder hoofd, en aan het eind (hij wist een kortere weg).
func _maak_skeletten() -> void:
	for m: float in [Spookrit.SKELET, Spookrit.SKELET_TERUG]:
		var d := [[Vector3(0, 0.95, 0), Vector3(0.1, 0.7, 0.1), BOT], [Vector3(0, 0.62, 0), Vector3(0.2, 0.14, 0.34), BOT], [Vector3(0, 1.42, 0), Vector3(0.12, 0.08, 0.56), BOT]]
		for i in 4:
			d.append([Vector3(0.05, 0.86 + i * 0.13, 0), Vector3(0.2, 0.05, 0.4), BOT])
		for kant: float in [-1.0, 1.0]:
			d.append([Vector3(0, 0.3, kant * 0.12), Vector3(0.09, 0.6, 0.09), BOT])
			d.append([Vector3(0.07, 0.04, kant * 0.12), Vector3(0.26, 0.07, 0.1), BOT])
		d.append([Vector3(0.0, 1.08, -0.3), Vector3(0.08, 0.7, 0.08), BOT])
		d.append([Vector3(0.0, 1.5, 0), Vector3(0.12, 0.12, 0.16), Color(0.85, 0.15, 0.2)])        # een strikje, voor de sier
		var n := _wezen(d)
		var t := Spookrit.stand(m)
		n.transform = _kijk(_bij(m, -1.9, 0.0), t.basis.z - t.basis.x * 1.2)
		var l := _label(0.24)
		l.position = n.position + Vector3.UP * 2.35
		_skelet_roep.append(l)
		if m == Spookrit.SKELET:                               # die zwaait
			_arm = Node3D.new()
			_arm.position = Vector3(0, 1.4, 0.3)
			_arm.add_child(_mesh([[Vector3(0, 0.36, 0), Vector3(0.08, 0.7, 0.08), BOT], [Vector3(0, 0.75, 0), Vector3(0.08, 0.16, 0.2), BOT]]))
			n.add_child(_arm)
		else:
			_schedel = Node3D.new()
			_schedel.position = Vector3(0, 1.5, 0)
			_schedel.add_child(_mesh(_hoofd_blokken()))
			n.add_child(_schedel)
	_hoofd = _wezen(_hoofd_blokken())


func _maak_kar() -> void:
	_kar = _wezen(kar(), [[Vector3(0.93, 0.55, 0.3), Vector3(0.05, 0.16, 0.2), Color(1.0, 0.9, 0.5)], [Vector3(0.93, 0.55, -0.3), Vector3(0.05, 0.16, 0.2), Color(1.0, 0.9, 0.5)]])


## Het karretje, neus naar +x (staat ook buiten voor de deur).
static func kar() -> Array:
	var paars := Color(0.45, 0.15, 0.6)
	var d := [[Vector3(0, 0.25, 0), Vector3(1.8, 0.2, 1.2), ZWART], [Vector3(0.6, 0.52, 0), Vector3(0.6, 0.5, 1.2), paars], [Vector3(-0.72, 0.66, 0), Vector3(0.2, 0.72, 1.2), paars],
		[Vector3(-0.35, 0.5, 0), Vector3(0.6, 0.35, 0.9), Color(0.7, 0.1, 0.2)], [Vector3(0.05, 0.98, 0), Vector3(0.08, 0.08, 1.2), Color(0.9, 0.75, 0.2)]]
	for kant: float in [-1.0, 1.0]:
		d.append([Vector3(-0.1, 0.52, kant * 0.56), Vector3(1.3, 0.45, 0.1), paars.darkened(0.15)])
		d.append([Vector3(-0.72, 1.12, kant * 0.45), Vector3(0.14, 0.3, 0.2), paars])              # vleermuisoren
		for x: float in [-0.55, 0.55]:
			d.append([Vector3(x, 0.14, kant * 0.45), Vector3(0.28, 0.26, 0.12), Color(0.35, 0.35, 0.4)])
	return d


# ---------------------------------------------------------------- bewegen

func _process(dt: float) -> void:
	var r := spel.spook
	if not r.bezig or not _gebouwd:
		return
	var nu := Time.get_ticks_msec() * 0.001
	var t := Spookrit.stand(r.s)
	_kar.transform = t
	_lamp.position = t * Vector3(1.6, 1.7, 0)
	_lamp.light_energy = 1.6 + sin(nu * 13.0) * 0.12 + sin(nu * 31.0) * 0.1
	for i in _deuren.size():
		var m: float = Spookrit.DEUREN[i]
		var open := clampf((r.s + 1.9 - m) / 0.8, 0.0, 1.0) * (1.0 - smoothstep(m + 3.0, m + 6.0, r.s))
		var voor := Spookrit.stand(m).basis.x
		for k in 2:
			_deuren[i][k].rotation.y = atan2(-voor.z, voor.x) + (1.0 if k == 0 else -1.0) * -open * 1.45
	for i in _spoken.size():
		_zet_spook(i, r, nu)
	_toon_roep(r)
	_toon_hoofd(r, nu)
	# De camera hangt achter het karretje aan.
	var achter := Spookrit.stand(r.s - 2.9)
	var naar := _bij(r.s + 3.2, 0.0, 1.25)
	var kant := achter.basis.z * trilling.duw().x * 0.12
	_camera.position = achter.origin + Vector3.UP * (2.35 + trilling.duw().y * 0.12) + kant
	_camera.look_at(_camera.position + (naar - _camera.position).rotated(Vector3.UP, -spel.kijk) - Vector3.UP * kijken.kantel * 3.0)


func _zet_spook(i: int, r: Spookrit, nu: float) -> void:
	var q: Array = Spookrit.SPOKEN[i]
	var n := _spoken[i]
	var m: float = q[1]
	var kant: float = q[2]
	var t := r.tijd - r.op[i]
	var u := r.tijd - r.weg[i] if r.weg[i] >= 0.0 else -1.0
	var kist: bool = q[0] == S.VAMPIER
	if kist:                                                   # het deksel van de kist zwaait open
		var o := clampf(t / 0.25, 0.0, 1.0) if r.op[i] >= 0.0 else 0.0
		if u > 0.5:
			o = clampf(1.0 - (u - 0.5) / 0.25, 0.0, 1.0)
		var b := _kijk(_bij(m, 2.42, 0.0), -Spookrit.stand(m).basis.z)
		_deksel.transform = b * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.65)) * Transform3D(Basis(Vector3.UP, -o * 1.9), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.65))
	n.visible = r.op[i] >= 0.0 and r.s < m + 9.0 and u < 1.1 and not (q[0] == S.REUS and u < 0.0 and r.s > m - 1.3)
	if not n.visible:
		return
	var p := clampf(t / 0.3, 0.0, 1.0)
	p = 1.0 + 2.7 * pow(p - 1.0, 3.0) + 1.7 * pow(p - 1.0, 2.0)            # schiet even door
	var bang := clampf(u / 0.9, 0.0, 1.0)                      # 0 .. 1: hij vlucht
	var plek: Vector3
	match q[0]:
		S.SPIN:
			plek = _bij(m, 0.0, lerpf(5.0, 2.5 + sin(nu * 3.0) * 0.12, p) + bang * 3.0)
		S.VLEERMUIS:
			plek = _bij(m + 3.5 - t * 2.6 + bang * 6.0, sin(nu * 2.0) * 0.4, 2.55 + bang * 1.2)
		S.REUS:
			plek = _bij(m, 0.0, sin(nu * 2.0) * 0.08 + bang * 1.5)
		S.PORTRET:
			plek = _bij(m, lerpf(3.4, 1.55 + sin(nu * 9.0) * 0.08, p) * kant + bang * kant * 1.9, 1.95)
		S.ZOMBIE:
			plek = _bij(m, 1.7 * kant, lerpf(-1.9, 0.0, p) - bang * 2.0)
		_:
			plek = _bij(m, lerpf(3.6, 1.6, p) * kant + bang * kant * 2.2, (0.3 + sin(nu * 3.0) * 0.1) if q[0] == S.SPOOK else 0.0)
	if u >= 0.0:
		plek.y += maxf(0.0, sin(minf(u * 9.0, PI))) * 0.45     # een sprong van schrik
	var mijn := _bij(r.s, 0.0, 0.0)
	n.transform = _kijk(plek, (mijn - plek) * Vector3(1, 0, 1) + Spookrit.stand(m).basis.x * -0.01)
	n.rotate_object_local(Vector3.UP, bang * 9.0 + sin(nu * 8.0) * 0.06)
	n.scale = Vector3.ONE * (1.0 - bang * 0.75)
	if q[0] == S.REUS:
		n.scale *= clampf(p, 0.05, 1.2)
	if q[0] == S.VLEERMUIS:
		n.scale.y *= 0.4 + 0.9 * absf(sin(nu * 14.0))


func _toon_roep(r: Spookrit) -> void:
	_roep.visible = false
	_spot.visible = false
	for i in _spoken.size():
		if not _spoken[i].visible:
			continue
		var q: Array = Spookrit.SPOKEN[i]
		var bang := r.weg[i] >= 0.0
		_roep.visible = r.s < q[1] + 1.0 or bang
		_roep.text = q[5] if bang else q[4]
		_roep.modulate = Color(1.0, 0.9, 0.3) if bang else q[3].lightened(0.3)
		var hoog: float = {S.PORTRET: 1.0, S.SPIN: 0.0, S.REUS: 1.2, S.VLEERMUIS: 0.6}.get(q[0], 2.05)
		_roep.position = _spoken[i].position * Vector3(1, 0, 1) + Vector3.UP * minf(_spoken[i].position.y + hoog, Spookrit.hoogte(q[1]) + 2.75)
		_spot.visible = true
		_spot.light_color = q[3]
		_spot.light_energy = 2.2
		_spot.position = _spoken[i].position.lerp(_bij(r.s, 0.0, 0.0), 0.4) + Vector3.UP * 1.3
		if q[0] == S.SPIN or q[0] == S.VLEERMUIS:
			_spot.position.y -= 1.6
		return


func _toon_hoofd(r: Spookrit, nu: float) -> void:
	_arm.rotation.x = 0.5 + sin(nu * 7.0) * 0.45
	for k in 2:
		var m := Spookrit.SKELET if k == 0 else Spookrit.SKELET_TERUG
		_skelet_roep[k].visible = r.s > m - 7.5 and r.s < m + 0.5
		_skelet_roep[k].text = r.skelet_zegt(k == 0)
	_schedel.visible = r.terug
	_hoofd.visible = not r.terug
	if r.hoofd:                                                # het rijdt mee, op de motorkap
		_hoofd.transform = _kar.transform * Transform3D(Basis(Vector3.UP, 0.5 + sin(nu * 2.0) * 0.4), Vector3(0.62, 0.78, 0.3))
		return
	var p := _bij(r.hoofd_op, -2.35, 1.05 + absf(sin(nu * 5.0)) * (0.12 if r.bij_hoofd() else 0.0))
	_hoofd.transform = _kijk(p, _bij(r.s, 0.0, 0.0) - p)
