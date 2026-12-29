class_name Winkels3D
extends Node3D
## Naambordjes boven de deuren, een ring op de stoep en de briefjes geld (één MultiMesh, draait in de shader).

const BRIEF_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() {
	float t = TIME * 2.5 + MODEL_MATRIX[3].x;
	float c = cos(t);
	float s = sin(t);
	VERTEX.xz = vec2(VERTEX.x * c - VERTEX.z * s, VERTEX.x * s + VERTEX.z * c);
	VERTEX.y += sin(TIME * 2.0 + MODEL_MATRIX[3].z) * 0.12;
}
void fragment() {
	vec2 d = abs(UV - 0.5);
	float rand = step(0.43, max(d.x, d.y));
	float rondje = 1.0 - step(0.2, length(vec2(d.x * 1.8, d.y)));
	ALBEDO = mix(vec3(0.12, 0.62, 0.25), vec3(0.75, 0.95, 0.7), max(rand, rondje));
}
"""

const ZICHT := 160.0
const STANDEN := 36                 ## zoveel standen proberen we per bord

var spel: Spel
var _briefjes := MultiMeshInstance3D.new()
var _stand := -1
var _bereik := {}                   ## bord -> [midden, hoever hij naar links en rechts mag draaien, plek]
var _tekens := {}                   ## Winkel -> [bord, materiaal van de ring]


func start(s: Spel) -> void:
	spel = s
	for w in spel.winkels.winkels:
		var h := spel.terrein.bereken(w.pos.x, w.pos.y)
		var naam := bord("" if w.soort == Winkels.Soort.MEUBELS else w.naam, Vector3(w.pos.x, h + 3.4, w.pos.y), w.kleur, 0.006)      # Shitea heeft zijn eigen letters op de gevel
		add_child(naam)
		var ring := TorusMesh.new()
		ring.inner_radius = 1.0
		ring.outer_radius = 1.2
		ring.rings = 20
		ring.ring_segments = 4
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = w.kleur.lightened(0.3)
		ring.material = mat
		_tekens[w] = [naam, mat]
		var mi := MeshInstance3D.new()
		mi.mesh = ring
		mi.position = Vector3(w.pos.x, h + 0.08, w.pos.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 90.0
		add_child(mi)
	spel.bezit.veranderd.connect(_kleur)
	_kleur()
	for w: Winkels.Winkel in _tekens:
		_meet(_tekens[w][0])
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.42)
	var sh := Shader.new()
	sh.code = BRIEF_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = spel.winkels.briefjes.size()
	_briefjes.multimesh = mm
	_briefjes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_briefjes.custom_aabb = AABB(Vector3(0, -50, 0), Vector3(Terrein.GROOTTE, 300, Terrein.GROOTTE))
	add_child(_briefjes)


## Een huis dat van jou is krijgt een groen bord, dat van een teamgenoot een blauw.
func _kleur() -> void:
	for w: Winkels.Winkel in _tekens:
		if w.soort == Winkels.Soort.HUIS:
			_tekens[w][0].text = "%s\n(%s)" % [w.naam, spel.team.naam(spel.bezit.huizen[w.id])] if spel.bezit.verkocht(w) else "Te koop: %s\n%s" % [Winkels.euro(w.prijs), w.naam]
			if not _bereik.is_empty():             # andere tekst, dus misschien breder
				_meet(_tekens[w][0])
			_tekens[w][0].outline_modulate = w.kleur.darkened(0.35)
			_tekens[w][1].albedo_color = w.kleur.lightened(0.3)


func _process(_dt: float) -> void:
	if spel == null:
		return
	_draai_borden()
	if _stand == spel.winkels.stand:
		return
	_stand = spel.winkels.stand
	var k := 0
	for b in spel.winkels.briefjes:
		if b.weg <= 0.0:
			_briefjes.multimesh.set_instance_transform(k, Transform3D(Basis(), Vector3(b.pos.x, b.hoogte + 0.9, b.pos.y)))
			k += 1
	_briefjes.multimesh.visible_instance_count = k


## Hoever mag dit bord draaien voordat een rand de muur in gaat?
func _meet(l: Label3D) -> void:
	var letter := l.font if l.font else ThemeDB.fallback_font
	var breed := letter.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size).x + l.outline_size
	var straal := breed * l.pixel_size * 0.5
	var p := Vector2(l.position.x, l.position.z)
	var vrij: Array[bool] = []
	for i in STANDEN:                              # een halve cirkel: daarna ligt het bord weer hetzelfde
		vrij.append(_past(p, Vector2.from_angle(PI * i / STANDEN), straal, l.position.y))
	if not vrij.has(false):
		_bereik[l] = [0.0, PI, p]
		return
	# Het langste stuk vrije standen achter elkaar.
	var beste := 0
	var begin := 0
	for i in STANDEN:
		var n := 0
		while n < STANDEN and vrij[(i + n) % STANDEN]:
			n += 1
		if n > beste:
			beste = n
			begin = i
	if beste == 0:                                 # nergens plek: dan maar vlak langs de muur
		var duw := spel.gebouwen.botsing(p, 3.0, l.position.y)
		_bereik[l] = [duw.angle() if duw != Vector2.ZERO else 0.0, 0.0, p]
		return
	var langs := PI * (begin + (beste - 1) * 0.5) / STANDEN
	var voor := Vector2.from_angle(langs + PI * 0.5)
	if spel.gebouwen.botsing(p + voor * 2.5, 0.3, l.position.y) != Vector2.ZERO:
		voor = -voor                               # die kant op zit de muur
	_bereik[l] = [voor.angle(), PI * (beste - 1) * 0.5 / STANDEN, p]


func _past(p: Vector2, langs: Vector2, straal: float, h: float) -> bool:
	for kant: float in [-1.0, 1.0]:
		var d := straal
		while d > 0.0:
			if spel.gebouwen.botsing(p + langs * d * kant, 0.15, h) != Vector2.ZERO:
				return false
			d -= 0.6
	return true


## De borden kijken naar de camera, maar draaien nooit een muur in.
func _draai_borden() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var c := Vector2(camera.global_position.x, camera.global_position.z)
	for l: Label3D in _bereik:
		var b: Array = _bereik[l]
		var naar: Vector2 = c - b[2]
		if naar.length_squared() < ZICHT * ZICHT:
			var hoek: float = b[0] + clampf(angle_difference(b[0], naar.angle()), -b[1], b[1])
			l.rotation.y = PI * 0.5 - hoek


## Een zwevend naambord boven een deur.
static func bord(tekst: String, plek: Vector3, kleur: Color, grootte: float) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 120
	l.outline_size = 28
	l.pixel_size = grootte
	l.modulate = Color.WHITE
	l.outline_modulate = kleur.darkened(0.35)
	l.double_sided = false
	l.position = plek
	l.visibility_range_end = ZICHT
	return l
