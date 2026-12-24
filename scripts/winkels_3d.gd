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

var spel: Spel
var _briefjes := MultiMeshInstance3D.new()
var _stand := -1
var _tekens := {}                   ## Winkel -> [bord, materiaal van de ring]


func start(s: Spel) -> void:
	spel = s
	for w in spel.winkels.winkels:
		var h := spel.terrein.bereken(w.pos.x, w.pos.y)
		var naam := bord(w.naam, Vector3(w.pos.x, h + 3.4, w.pos.y), w.kleur, 0.006)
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
			_tekens[w][0].outline_modulate = w.kleur.darkened(0.35)
			_tekens[w][1].albedo_color = w.kleur.lightened(0.3)


func _process(_dt: float) -> void:
	if spel == null or _stand == spel.winkels.stand:
		return
	_stand = spel.winkels.stand
	var k := 0
	for b in spel.winkels.briefjes:
		if b.weg <= 0.0:
			_briefjes.multimesh.set_instance_transform(k, Transform3D(Basis(), Vector3(b.pos.x, b.hoogte + 0.9, b.pos.y)))
			k += 1
	_briefjes.multimesh.visible_instance_count = k


## Een zwevend naambord dat altijd naar je toe draait.
static func bord(tekst: String, plek: Vector3, kleur: Color, grootte: float) -> Label3D:
	var l := Label3D.new()
	l.text = tekst
	l.font_size = 120
	l.outline_size = 28
	l.pixel_size = grootte
	l.modulate = Color.WHITE
	l.outline_modulate = kleur.darkened(0.35)
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = plek
	l.visibility_range_end = 160.0
	return l
