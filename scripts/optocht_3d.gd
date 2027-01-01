class_name Optocht3D
extends Node3D
## De grote optocht in 3D: wagens, spullen van de lopers, ballonnen en hoedjes, snoep en confetti.
## De lopers zelf tekent Voetgangers3D; Oma, de mummie en het team zijn echte Poppetje3D's.

const CONFETTI := 420
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
// VERTEX = vaste plek in de doos (0..1), UV = hoek van het snippertje, UV2.x = toeval
uniform float licht = 1.0;
const vec3 DOOS = vec3(30.0, 13.0, 30.0);
void vertex() {
	float t = TIME;
	vec3 val = vec3(0.3, -1.3 - UV2.x * 0.8, 0.2) * t + vec3(sin(t * 1.3 + UV2.x * 40.0), 0.0, cos(t * 1.1 + UV2.x * 60.0)) * 0.5;
	vec3 p = (fract(VERTEX + (val - CAMERA_POSITION_WORLD) / DOOS) - 0.5) * DOOS;
	float a = t * (3.0 + UV2.x * 5.0) + UV2.x * 90.0;
	vec3 x = vec3(cos(a), sin(a * 0.7) * 0.6, sin(a));
	vec3 y = vec3(-sin(a) * 0.5, 1.0, cos(a) * 0.5);
	vec3 v = (VIEW_MATRIX * vec4(p, 0.0)).xyz;
	float maat = 0.075 * smoothstep(1.5, 5.0, -v.z);
	v += (VIEW_MATRIX * vec4((x * UV.x + y * UV.y) * maat, 0.0)).xyz;
	VERTEX = v;
}
void fragment() {
	ALBEDO = COLOR.rgb * licht;
}
"""
const ROZE := Color(0.98, 0.6, 0.75)
const ROOM := Color(0.99, 0.95, 0.86)
const PAARS := Color(0.5, 0.25, 0.7)
const GOUD := Color(1.0, 0.8, 0.25)
const KAAS := Color(0.98, 0.78, 0.25)
const KOPER := Color(0.9, 0.65, 0.2)

var spel: Spel
var _wagens := {}                           ## onderdeel -> Node3D
var _spullen := []                          ## [Node3D, onderdeel, hoeveelste loper]: loopt mee met een loper
var _modellen := {}                         ## Poppetje -> Poppetje3D
var _gemaakt := false
var _kaas: Node3D
var _rol := 0.0
var _vlam: MeshInstance3D
var _papier: MeshInstance3D
var _hoeden: MultiMeshInstance3D
var _ballonnen: MultiMeshInstance3D
var _snoep: MultiMeshInstance3D
var _confetti: MeshInstance3D
var _verf_confetti: ShaderMaterial
var _pech: Label3D
var _hoed: MeshInstance3D                   ## van de burgemeester
var _licht: StandardMaterial3D
var _gloed: StandardMaterial3D              ## 's nachts over de wagens heen: een lichtjesoptocht
var _gloeit := false


func start(s: Spel) -> void:
	spel = s
	_licht = StandardMaterial3D.new()
	_licht.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_licht.vertex_color_use_as_albedo = true
	_licht.vertex_color_is_srgb = true
	_gloed = _licht.duplicate()
	_gloed.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_hoed = _mesh(_hoge_hoed())
	_hoed.visible = false
	add_child(_hoed)
	var p := Knalplein.plek(Optocht.STAAT + Vector2(1.6, -0.9))      # een bord naast de burgemeester
	var b := _mesh([[Vector3(0, 0.9, 0), Vector3(0.12, 1.8, 0.12), Color(0.3, 0.3, 0.33)], [Vector3(-0.08, 1.9, 0), Vector3(0.1, 1.1, 2.6), Optocht.LETTER.darkened(0.25)], [Vector3(-0.08, 2.5, 0), Vector3(0.14, 0.12, 2.8), GOUD], [Vector3(-0.08, 1.3, 0), Vector3(0.14, 0.12, 2.8), GOUD]])
	b.position = Vector3(p.x, Knalplein.VLOER, p.y)
	add_child(b)
	_tekst(b, "DE GROTE\nOPTOCHT", Vector3(-0.15, 1.9, 0), 0.42, -PI * 0.5)


func _mesh(d: Array, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Kermis3D.blokken(d)
	mi.material_override = mat if mat else Kermis3D.verf()
	mi.visibility_range_end = 150.0
	if mat:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _tekst(bij: Node3D, tekst: String, waar: Vector3, groot: float, draai: float, kleur := Color(1.0, 0.95, 0.75)) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 80
	l.outline_size = 14
	l.pixel_size = groot / 80.0
	l.modulate = kleur
	l.outline_modulate = Color(0.25, 0.05, 0.2)
	l.double_sided = false
	l.position = waar
	l.rotation.y = draai
	l.visibility_range_end = 90.0
	bij.add_child(l)
	return l


func _veel(m: Mesh, mat: Material, aantal: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = aantal
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-100, -50, -100), Vector3(3000, 300, 3000))
	add_child(mi)
	return mi


# ---------------------------------------------------------------- modellen (pas maken bij de eerste optocht)

func _hoge_hoed() -> Array:
	var zwart := Color(0.07, 0.07, 0.09)
	return [[Vector3(-0.01, 1.84, 0), Vector3(0.46, 0.05, 0.46), zwart], [Vector3(-0.01, 2.06, 0), Vector3(0.28, 0.42, 0.28), zwart], [Vector3(-0.01, 1.92, 0), Vector3(0.3, 0.08, 0.3), Color(0.8, 0.15, 0.2)],
		[Vector3(0.16, 1.28, 0.1), Vector3(0.05, 0.36, 0.06), GOUD, Vector3(0.4, 0, 0)], [Vector3(0.16, 1.28, -0.1), Vector3(0.05, 0.36, 0.06), GOUD, Vector3(-0.4, 0, 0)], [Vector3(0.18, 1.1, 0), Vector3(0.06, 0.16, 0.16), GOUD]]


## Een rond blok van drie gedraaide kubussen.
func _rond(d: Array, m: Vector3, straal: float, hoog: float, kleur: Color) -> void:
	for k in 3:
		d.append([m, Vector3(straal * 1.93, hoog, straal * 0.52 * 2.0), kleur, Vector3(0, k * PI / 3.0, 0)])


func _bak(d: Array, l: Array, half: float, kleur: Color, rand: Color) -> void:
	d.append([Vector3(0, 0.78, 0), Vector3(half * 2.0, 0.3, 2.4), kleur])
	for i in int(half * 4.0):                       # gestreept rokje: je ziet geen wielen
		d.append([Vector3(-half + 0.25 + i * 0.5, 0.38, 0), Vector3(0.5, 0.6, 2.3), rand if i % 2 == 0 else ROOM])
		for z: float in [-1.22, 1.22]:
			l.append([Vector3(-half + 0.25 + i * 0.5, 0.8, z), Vector3.ONE * 0.13, Oudjaar.KLEUREN[i % 6]])
	for z: float in [-0.8, 0.0, 0.8]:
		l.append([Vector3(-half - 0.02, 0.8, z), Vector3.ONE * 0.13, Oudjaar.KLEUREN[int(z * 3.0 + 3.0) % 6]])


func _maak_wagen(deel: String, d: Array, l: Array) -> Node3D:
	var n := Node3D.new()
	n.name = deel.capitalize()
	n.add_child(_mesh(d))
	if not l.is_empty():
		n.add_child(_mesh(l, _licht))
	add_child(n)
	_wagens[deel] = n
	return n


func _maak() -> void:
	_gemaakt = true
	# De taartwagen: een badeend voorop, de jubileumtaart in het midden en achterop staat de speler.
	var d := []
	var l := []
	_bak(d, l, 3.6, PAARS, ROZE)
	d.append_array([[Vector3(2.75, 1.35, 0), Vector3(1.5, 0.9, 1.3), Color(1.0, 0.85, 0.15)], [Vector3(3.1, 2.15, 0), Vector3(0.85, 0.85, 0.85), Color(1.0, 0.85, 0.15)], [Vector3(3.65, 2.05, 0), Vector3(0.5, 0.18, 0.5), Color(1.0, 0.5, 0.1)],
		[Vector3(2.0, 1.75, 0), Vector3(0.4, 0.4, 0.7), Color(1.0, 0.85, 0.15), Vector3(0, 0, 0.5)]])
	for z: float in [-0.3, 0.3]:
		d.append([Vector3(3.45, 2.32, z), Vector3(0.16, 0.18, 0.12), Color(0.05, 0.05, 0.08)])
		d.append([Vector3(2.6, 1.5, z * 2.3), Vector3(0.8, 0.45, 0.15), Color(0.95, 0.75, 0.1)])
	for i in 3:
		var r := 1.08 - i * 0.28
		var y := 1.18 + i * 0.52
		_rond(d, Vector3(0.2, y, 0), r, 0.44, [ROZE, ROOM, ROZE][i])
		_rond(d, Vector3(0.2, y + 0.25, 0), r + 0.03, 0.08, [ROOM, Color(0.55, 0.3, 0.18), ROOM][i])
		for k in 8 - i * 2:
			var h := k * TAU / (8 - i * 2)
			d.append([Vector3(0.2 + cos(h) * r, y + 0.33, sin(h) * r), Vector3.ONE * 0.13, Color(0.85, 0.08, 0.15), Vector3(h, h, 0)])
	for k in 5:
		var h := k * TAU / 5.0
		d.append([Vector3(0.2 + cos(h) * 0.34, 2.7, sin(h) * 0.34), Vector3(0.06, 0.36, 0.06), [Color(0.3, 0.6, 1.0), ROOM][k % 2]])
		l.append([Vector3(0.2 + cos(h) * 0.34, 2.95, sin(h) * 0.34), Vector3(0.08, 0.15, 0.08), Color(1.0, 0.8, 0.3)])
	d.append_array([[Vector3(-2.5, 1.2, 0), Vector3(1.6, 0.5, 1.9), Color(0.25, 0.5, 0.85)], [Vector3(-2.5, 1.42, 0), Vector3(1.64, 0.08, 1.94), GOUD]])
	for z: float in [-0.9, 0.9]:
		d.append([Vector3(-2.1, 1.95, z), Vector3(0.9, 0.07, 0.07), GOUD])
		for x: float in [-2.5, -1.7]:
			d.append([Vector3(x, 1.7, z), Vector3(0.07, 0.55, 0.07), GOUD])
		d.append([Vector3(-1.55, 1.62, z * 0.6), Vector3(0.35, 0.36, 0.45), Color(0.6, 0.4, 0.2)])      # manden met snoep
		for k in 5:
			d.append([Vector3(-1.65 + (k % 3) * 0.1, 1.83, z * 0.6 - 0.12 + (k / 2) * 0.12), Vector3.ONE * 0.1, Oudjaar.KLEUREN[k], Vector3(k, k, 0)])
	var t := _maak_wagen("taart", d, l)
	for z: float in [-1.0, 1.0]:
		_tekst(t, "100", Vector3(0.2, 3.35, z * 0.02), 1.0, 0.0 if z > 0.0 else PI, GOUD)
		_tekst(t, "HOERA! STAP 100", Vector3(0.0, 0.4, z * 1.18), 0.42, 0.0 if z > 0.0 else PI, Color(1.0, 0.85, 0.3))
	_tekst(t, "100", Vector3(0.18, 3.35, 0), 1.0, -PI * 0.5, GOUD)
	_tekst(t, "100", Vector3(0.22, 3.35, 0), 1.0, PI * 0.5, GOUD)
	# Het Monster van Vlog Ness in een bad.
	d = []
	l = []
	_bak(d, l, 4.2, Color(0.15, 0.35, 0.65), Color(0.3, 0.7, 0.85))
	for z: float in [-1.1, 1.1]:
		d.append([Vector3(0, 1.4, z), Vector3(8.2, 1.0, 0.16), Color(0.85, 0.9, 0.95)])
	for x: float in [-4.05, 4.05]:
		d.append([Vector3(x, 1.4, 0), Vector3(0.16, 1.0, 2.3), Color(0.85, 0.9, 0.95)])
	d.append([Vector3(0, 1.3, 0), Vector3(8.0, 0.9, 2.1), Color(0.3, 0.65, 0.85)])
	for i in 12:
		d.append([Vector3(-3.6 + i * 0.65, 1.78, sin(i * 2.3) * 0.7), Vector3(0.4, 0.14, 0.4), Color(0.97, 0.98, 1.0), Vector3(0, i, 0)])
	var m := _maak_wagen("monster", d, l)
	var nes := Camping3D.maak_monster()
	nes.name = "Nes"
	nes.scale = Vector3.ONE * 0.5
	nes.rotation.y = PI * 0.5                      # zijn neus naar voren
	nes.position = Vector3(1.4, 1.5, 0)
	m.add_child(nes)
	for z: float in [-1.0, 1.0]:
		_tekst(m, "VLOG NESS  -  LIKE EN ABONNEER", Vector3(0.0, 0.4, z * 1.18), 0.36, 0.0 if z > 0.0 else PI)
	# De wagen van het Turbo Team.
	d = []
	l = []
	_bak(d, l, 3.6, Color(0.8, 0.15, 0.15), Color(0.95, 0.75, 0.1))
	for i in 2:
		d.append([Vector3(-3.3, 2.1, -1.0 + i * 2.0), Vector3(0.14, 2.6, 0.14), Color(0.3, 0.3, 0.33)])
	d.append([Vector3(-3.3, 3.5, 0), Vector3(0.16, 1.1, 3.4), Color(0.1, 0.1, 0.14)])
	for i in 9:
		for y: float in [2.92, 4.08]:
			l.append([Vector3(-3.3, y, -1.6 + i * 0.4), Vector3.ONE * 0.13, Oudjaar.KLEUREN[i % 6]])
	t = _maak_wagen("team", d, l)
	_tekst(t, "TURBO\nTEAM", Vector3(-3.2, 3.5, 0), 0.5, PI * 0.5, GOUD)
	_tekst(t, "TURBO\nTEAM", Vector3(-3.4, 3.5, 0), 0.5, -PI * 0.5, GOUD)
	# De reuzenkaas rolt echt.
	d = []
	for k in 4:
		d.append([Vector3.ZERO, Vector3(2.42, 1.0, 0.9), KAAS, Vector3(0, 0, k * PI * 0.25)])
		d.append([Vector3.ZERO, Vector3(1.6, 0.66, 0.96), Color(0.95, 0.2, 0.15) if k == 0 else Color(1.0, 0.86, 0.4), Vector3(0, 0, k * PI * 0.25)])
	for k in 7:
		var h := k * TAU / 7.0
		for z: float in [-0.46, 0.46]:
			d.append([Vector3(cos(h) * (0.95 - 0.14 * (k % 2)), sin(h) * (0.95 - 0.14 * (k % 2)), z), Vector3(0.24, 0.24, 0.03), Color(0.78, 0.55, 0.12), Vector3(0, 0, h)])
	_kaas = Node3D.new()
	_kaas.add_child(_mesh(d))
	add_child(_kaas)
	# Spullen die met een loper meelopen: [blokken, onderdeel, de hoeveelste van dat onderdeel].
	var toeter := [[Vector3(0.62, 1.42, 0), Vector3(0.7, 0.07, 0.07), KOPER], [Vector3(1.0, 1.42, 0), Vector3(0.12, 0.26, 0.26), KOPER], [Vector3(0.55, 1.34, 0), Vector3(0.28, 0.14, 0.05), KOPER.darkened(0.2)]]
	var tuba := [[Vector3(0.36, 1.2, 0), Vector3(0.3, 0.8, 0.36), KOPER], [Vector3(0.36, 1.85, 0.12), Vector3(0.3, 0.6, 0.3), KOPER.darkened(0.1)], [Vector3(0.36, 2.2, 0.12), Vector3(0.72, 0.16, 0.72), KOPER], [Vector3(0.36, 2.29, 0.12), Vector3(0.5, 0.03, 0.5), Color(0.2, 0.12, 0.05)]]
	var trom := [[Vector3(0.5, 1.05, 0), Vector3(0.5, 0.62, 0.95), Color(0.95, 0.94, 0.9)], [Vector3(0.5, 1.05, 0), Vector3(0.5, 0.95, 0.62), Color(0.95, 0.94, 0.9)], [Vector3(0.5, 1.05, 0), Vector3(0.44, 0.98, 0.98), Color(0.75, 0.1, 0.15), Vector3(PI * 0.25, 0, 0)]]
	var pet := [[Vector3(-0.01, 1.88, 0), Vector3(0.3, 0.14, 0.3), Color(0.75, 0.1, 0.15)], [Vector3(0.16, 1.83, 0), Vector3(0.14, 0.03, 0.28), Color(0.1, 0.1, 0.12)], [Vector3(0.1, 2.05, 0), Vector3(0.05, 0.24, 0.05), ROOM]]
	var gleuf := [[Vector3(-0.01, 1.84, 0), Vector3(0.5, 0.05, 0.46), Color(0.1, 0.1, 0.12)], [Vector3(-0.01, 1.94, 0), Vector3(0.3, 0.18, 0.28), Color(0.1, 0.1, 0.12)], [Vector3(-0.01, 1.88, 0), Vector3(0.32, 0.05, 0.3), KAAS]]
	for w: Array in [[_hoge_hoed() + [[Vector3(0.34, 1.0, -0.3), Vector3(0.05, 1.9, 0.05), Color(0.35, 0.2, 0.1)], [Vector3(0.34, 2.0, -0.3), Vector3.ONE * 0.16, GOUD]], "baas", 0],
			[pet + toeter, "fanfare", 0], [pet + toeter, "fanfare", 1], [pet + trom, "fanfare", 2], [pet + toeter, "fanfare", 3], [pet + tuba, "fanfare", 4], [pet + tuba, "fanfare", 5],
			[[[Vector3(1.5, 0.95, 0), Vector3(1.5, 0.5, 0.5), Color(0.2, 0.2, 0.25), Vector3(0, 0, 0.45)], [Vector3(2.15, 1.27, 0), Vector3(0.3, 0.62, 0.62), GOUD, Vector3(0, 0, 0.45)], [Vector3(1.2, 0.42, 0.42), Vector3(0.84, 0.84, 0.1), Color(0.75, 0.15, 0.2)], [Vector3(1.2, 0.42, -0.42), Vector3(0.84, 0.84, 0.1), Color(0.75, 0.15, 0.2)], [Vector3(0.62, 0.9, 0), Vector3(0.8, 0.07, 0.6), Color(0.4, 0.25, 0.12)]], "kanon", 0],
			[gleuf, "kaas", 0], [gleuf, "kaas", 1],
			[[[Vector3(-0.01, 1.86, 0), Vector3(0.36, 0.16, 0.36), ROOM], [Vector3(-0.01, 1.95, 0), Vector3(0.26, 0.1, 0.26), Color(0.75, 0.2, 0.2)]], "kameel", 0],
			[[[Vector3(0.5, 0.8, 0.18), Vector3(0.06, 1.5, 0.06), Color(0.55, 0.38, 0.2), Vector3(0, 0, 0.45)], [Vector3(0.84, 0.12, 0.18), Vector3(0.24, 0.24, 0.6), Color(0.4, 0.6, 0.2)], [Vector3(-0.01, 1.87, 0), Vector3(0.32, 0.12, 0.3), Color(0.15, 0.5, 0.25)], [Vector3(0.18, 1.83, 0), Vector3(0.16, 0.03, 0.26), Color(0.15, 0.5, 0.25)]], "bezem", 0],
			[[[Vector3(0.5, 0.62, 0.24), Vector3(0.05, 0.75, 0.05), Color(0.7, 0.72, 0.78)], [Vector3(0.5, 0.62, -0.24), Vector3(0.05, 0.75, 0.05), Color(0.7, 0.72, 0.78)], [Vector3(0.45, 0.98, 0), Vector3(0.1, 0.06, 0.56), Color(0.1, 0.1, 0.12)], [Vector3(0.6, 0.6, 0), Vector3(0.34, 0.26, 0.46), Color(0.85, 0.2, 0.3)],
				[Vector3(0.5, 0.14, 0.26), Vector3(0.28, 0.28, 0.07), Color(0.12, 0.12, 0.14)], [Vector3(0.5, 0.14, -0.26), Vector3(0.28, 0.28, 0.07), Color(0.12, 0.12, 0.14)], [Vector3(0.3, 0.42, 0.36), Vector3(0.9, 0.24, 0.24), Color(0.95, 0.95, 0.97)], [Vector3(0.8, 0.42, 0.36), Vector3(0.16, 0.18, 0.18), Color(0.9, 0.15, 0.1)]], "oma", 0]]:
		var mi := _mesh(w[0])
		mi.visibility_range_end = 75.0
		add_child(mi)
		_spullen.append([mi, w[1], w[2]])
	_vlam = _mesh([[Vector3(-0.4, 0, 0), Vector3(0.6, 0.18, 0.18), Color(1.0, 0.6, 0.1)], [Vector3(-0.3, 0, 0), Vector3(0.4, 0.1, 0.24), Color(1.0, 0.95, 0.5)]], _licht)
	add_child(_vlam)
	d = []
	for i in 14:                                   # de mummie verliest zijn wc-papier
		d.append([Vector3(-0.5 - i * 0.4, 0.05 + maxf(0.0, 0.5 - i * 0.22), sin(i * 0.9) * 0.14), Vector3(0.44, 0.02, 0.16), Color(0.96, 0.95, 0.9).darkened(0.05 * (i % 2)), Vector3(0, cos(i * 0.9) * 0.3, 0.9 if i < 2 else 0.0)])
	_papier = _mesh(d)
	add_child(_papier)
	_hoeden = _veel(_kegel(0.13, 0.34), Kermis3D.verf(), 64)
	_ballonnen = _veel(_ballon(), _licht, 48)
	_snoep = _veel(Kermis3D.blokken([[Vector3.ZERO, Vector3(0.17, 0.13, 0.13), Color.WHITE], [Vector3(0.14, 0, 0), Vector3(0.1, 0.15, 0.03), Color(0.9, 0.9, 0.9)], [Vector3(-0.14, 0, 0), Vector3(0.1, 0.15, 0.03), Color(0.9, 0.9, 0.9)]]), _licht, 12)
	_maak_confetti()
	_pech = Label3D.new()
	_pech.text = "!"
	_pech.font_size = 160
	_pech.outline_size = 40
	_pech.pixel_size = 0.011
	_pech.modulate = Color(1.0, 0.85, 0.15)
	_pech.outline_modulate = Color(0.7, 0.05, 0.05)
	_pech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_pech.no_depth_test = true
	add_child(_pech)


func _kegel(straal: float, hoog: float) -> Mesh:
	var d := []
	for i in 4:
		var r := straal * (1.0 - i * 0.24)
		d.append([Vector3(0, hoog * (i + 0.5) / 4.0, 0), Vector3(r * 2.0, hoog / 4.0, r * 2.0), Color.WHITE if i % 2 == 0 else Color(0.75, 0.75, 0.75)])
	d.append([Vector3(0, hoog + 0.03, 0), Vector3.ONE * 0.09, Color.WHITE])
	return Kermis3D.blokken(d)


func _ballon() -> Mesh:
	return Kermis3D.blokken([[Vector3(0, 0, 0), Vector3(0.46, 0.44, 0.3), Color.WHITE], [Vector3(0, 0, 0), Vector3(0.3, 0.44, 0.46), Color(0.94, 0.94, 0.94)], [Vector3(0, 0, 0), Vector3(0.32, 0.6, 0.32), Color(0.97, 0.97, 0.97)], [Vector3(0, -0.34, 0), Vector3(0.1, 0.1, 0.1), Color(0.8, 0.8, 0.8)], [Vector3(0, -0.72, 0), Vector3(0.02, 0.7, 0.02), Color(0.6, 0.6, 0.6)]])


func _maak_confetti() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in CONFETTI:
		var plek := Vector3(rng.randf(), rng.randf(), rng.randf())
		var toeval := Vector2(rng.randf(), 0)
		var kleur: Color = Oudjaar.KLEUREN[i % 6]
		for h: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(kleur.srgb_to_linear() if not RenderingServer.get_current_rendering_method() == "gl_compatibility" else kleur)
			st.set_uv(h)
			st.set_uv2(toeval)
			st.add_vertex(plek)
	_verf_confetti = ShaderMaterial.new()
	_verf_confetti.shader = Shader.new()
	_verf_confetti.shader.code = SHADER
	_confetti = MeshInstance3D.new()
	_confetti.mesh = st.commit()
	_confetti.material_override = _verf_confetti
	_confetti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_confetti.custom_aabb = AABB(Vector3(-100, -50, -100), Vector3(3000, 300, 3000))
	add_child(_confetti)


# ---------------------------------------------------------------- elk beeldje

func _process(dt: float) -> void:
	if spel == null:
		return
	var o := spel.optocht
	var b := o.baas
	_hoed.visible = b != null and b.staat != Voetganger.Staat.LIGT
	if b:
		_hoed.position = Vector3(b.pos.x, b.hoogte, b.pos.y)
		_hoed.rotation.y = -b.hoek
	if not o.te_zien():
		if _gemaakt and _confetti.visible:
			_verberg()
		return
	if not _gemaakt:
		_maak()
	_confetti.visible = true
	var nacht := spel.klimaat.nacht()
	_gloed.albedo_color = Color(0.5, 0.47, 0.42) * nacht
	if _gloeit != (nacht > 0.02):
		_gloeit = not _gloeit
		for n: Node3D in _wagens.values() + [_kaas]:
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				mi.material_overlay = _gloed if _gloeit else null
	for deel: String in _wagens:
		var w := o.wagen(deel)
		var n: Node3D = _wagens[deel]
		n.visible = true
		n.position = Vector3(w[0].x, w[2] + absf(sin(o.gelopen * 1.5)) * 0.03, w[0].y)
		n.rotation.y = -w[1]
	var nu := Time.get_ticks_msec() * 0.001
	var nes: Node3D = _wagens.monster.get_node("Nes")
	nes.rotation.y = PI * 0.5 + sin(nu * 0.8) * 0.25
	nes.position.y = 1.5 + sin(nu * 1.7) * 0.06
	_werk_modellen_bij(o)
	var tel := {}
	var van := {}
	for l in o.stoet:
		van["%s%d" % [l.deel, tel.get(l.deel, 0)]] = l.pop
		tel[l.deel] = tel.get(l.deel, 0) + 1
	for w: Array in _spullen:
		var p: Poppetje = van["%s%d" % [w[1], w[2]]]
		var mi: MeshInstance3D = w[0]
		mi.visible = true
		mi.position = Vector3(p.pos.x, p.hoogte, p.pos.y)
		mi.rotation.y = -p.hoek
	var s := o.waar("kaas")
	var k := o.op(s, o.kaas_kant())
	_kaas.visible = true
	_rol = s / 1.2
	_kaas.transform = Transform3D(Basis(Vector3.UP, -o.richting(s)) * Basis(Vector3.BACK, -_rol), Vector3(k.x, o.hoog(s) + 1.2, k.y))
	var oma: Poppetje = van["oma0"]
	_vlam.visible = o.pech != "oma" and o.v > 0.5
	_vlam.transform = Transform3D(Basis(Vector3.UP, -oma.hoek).scaled(Vector3.ONE * (0.8 + 0.3 * sin(nu * 40.0))), Vector3(oma.pos.x, oma.hoogte + 0.42, oma.pos.y) + Basis(Vector3.UP, -oma.hoek) * Vector3(-0.2, 0, 0.36))
	var moes: Poppetje = van["mummie0"]
	_papier.visible = true
	_papier.transform = Transform3D(Basis(Vector3.UP, -moes.hoek) * Basis.from_scale(Vector3(1.0 if o.pech != "mummie" else 1.7 * (1.0 - float(o.pech_keer) / 9.0) + 0.1, 1, 1)), Vector3(moes.pos.x, moes.hoogte, moes.pos.y))
	_werk_publiek_bij(o, nu)
	_snoep.multimesh.visible_instance_count = mini(o.snoep.size(), 12)
	for i in _snoep.multimesh.visible_instance_count:
		var q := o.snoep[i]
		_snoep.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(q.t * 9.0, q.t * 7.0, 0)), q.van.lerp(q.naar, q.t) + Vector3(0, sin(q.t * PI) * 0.9, 0)))
		_snoep.multimesh.set_instance_color(i, q.kleur)
	_verf_confetti.set_shader_parameter("licht", lerpf(1.0, 0.75, spel.klimaat.nacht()))
	_pech.visible = o.pech != ""
	if _pech.visible:
		var p := o.pechplek()
		_pech.position = Vector3(p.x, o.hoog(o.waar(o.pech)) + (5.9 if o.pech == "monster" else 3.4) + absf(sin(nu * 4.0)) * 0.5, p.y)
		_pech.pixel_size = 0.011 * clampf(p.distance_to(spel.speler_pos()) / 16.0, 1.0, 4.0)


## Oma, de mummie en het team: gemaakt bij het begin van de stoet, weg aan het eind.
func _werk_modellen_bij(o: Optocht) -> void:
	for l in o.stoet:
		if l.pop is Voetganger:
			continue
		if not _modellen.has(l.pop):
			for oud: Poppetje in _modellen.keys():           # nog van de vorige optocht
				if o.stoet.all(func(x): return x.pop != oud):
					_modellen[oud].queue_free()
					_modellen.erase(oud)
			var m := Poppetje3D.new()
			add_child(m)
			m.start(l.pop)
			_modellen[l.pop] = m
		_modellen[l.pop].visible = l.pop.pos.distance_squared_to(spel.speler_pos()) < 6400.0


func _werk_publiek_bij(o: Optocht, nu: float) -> void:
	var n := 0
	var m := 0
	for q in o.publiek:
		var w := q.wie
		if w == null or w.staat != Voetganger.Staat.WACHT:
			continue
		if n < 64:
			_hoeden.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * w.maat), Vector3(w.pos.x, w.hoogte + 1.8 * w.maat, w.pos.y)))
			_hoeden.multimesh.set_instance_color(n, q.hoed)
			n += 1
		if q.wil and m < 48:
			var wieg := sin(nu * 2.0 + q.s) * 0.14
			_ballonnen.multimesh.set_instance_transform(m, Transform3D(Basis(Vector3.BACK, wieg), Vector3(w.pos.x + cos(w.hoek) * 0.2 - wieg, w.hoogte + 2.75, w.pos.y + sin(w.hoek) * 0.2)))
			_ballonnen.multimesh.set_instance_color(m, Color(1.0, 0.2, 0.25))
			m += 1
	_hoeden.multimesh.visible_instance_count = n
	_ballonnen.multimesh.visible_instance_count = m


func _verberg() -> void:
	_confetti.visible = false
	for deel: String in _wagens:
		_wagens[deel].visible = false
	for w: Array in _spullen:
		w[0].visible = false
	for p: Poppetje in _modellen:
		_modellen[p].queue_free()
	_modellen.clear()
	for n: Node3D in [_kaas, _vlam, _papier, _pech]:
		n.visible = false
	for mm: MultiMeshInstance3D in [_hoeden, _ballonnen, _snoep]:
		mm.multimesh.visible_instance_count = 0
