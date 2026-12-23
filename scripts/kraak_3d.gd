class_name Kraak3D
extends Node3D
## De eindmissie in 3D: de grot (stenen, fakkels, kluis), de uitbarsting, het team en het feest.
## Leest alleen uit spel.kraak. Vuur, rook en confetti bewegen helemaal in shaders: dat kost de
## processor niets. Alles wat te ver weg is of niets te doen heeft, staat uit.

const GROT_ZICHT := 170.0            ## tot hier zie je de spullen in de grot (m)
const SCHERVEN := 14                 ## brokjes per gebroken steen
const STUK_TIJD := 1.5
const MAX_BROKKEN := 16
const KLUIS_STRAAL := 2.05
const FAKKELS: Array[Vector3] = [Vector3(-5.0, 0.0, -3.4), Vector3(5.0, 0.0, -3.4), Vector3(-3.5, 0.0, 8.4), Vector3(3.5, 0.0, 8.4)]   ## vanaf GROT; y = omhoog
const FAKKEL_HOOG := 2.1
const CONFETTI := 130
const CONFETTI_TIJD := 4.0           ## een snipper is zo lang onderweg (s)
const CONFETTI_KLEUREN: Array[Color] = [Color(0.95, 0.2, 0.25), Color(1.0, 0.8, 0.1), Color(0.2, 0.65, 0.95), Color(0.3, 0.8, 0.35), Color(0.95, 0.45, 0.8), Color(1.0, 0.55, 0.15)]
const STAAL := Color(0.5, 0.53, 0.57)
const GOUD := Color(1.0, 0.75, 0.18)

## Vuurballen die met een boog uit de krater vliegen. INSTANCE_CUSTOM = fase, richting, wijdte, kracht;
## kracht < 0 is de grote gloed erachter.
const VUUR := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never, cull_disabled, skip_vertex_transform;
uniform float sterkte = 0.0;
uniform float zweef = 0.0;      // 1 = heel ver weg: niets onder de kraterrand laten zien
varying float heet;
varying float gloed;
varying float hoog;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 p; vec3 v; vec2 maat;
	gloed = c.w < 0.0 ? 1.0 : 0.0;
	if (gloed > 0.5) {
		p = vec3(0.0, 26.0, 0.0);
		v = vec3(0.0, 1.0, 0.0);
		maat = vec2(175.0) * (0.94 + 0.06 * sin(TIME * 5.0) * sin(TIME * 3.1)) * sterkte;
		heet = 0.0;
	} else {
		float g = 15.0;
		float v0 = mix(27.0, 50.0, c.w) * (0.35 + 0.65 * sterkte);
		float duur = 2.0 * v0 / g;
		float f = fract(TIME / (2.0 * mix(27.0, 50.0, c.w) / g) + c.x);
		float t = f * duur;
		vec3 opzij = vec3(cos(c.y * TAU), 0.0, sin(c.y * TAU)) * c.z * 12.0;
		p = opzij * (t + 0.4) + vec3(0.0, v0 * t - 0.5 * g * t * t, 0.0);
		v = opzij + vec3(0.0, v0 - g * t, 0.0);
		float d = mix(13.0, 5.0, f) * (0.75 + 0.5 * fract(c.x * 7.3)) * sterkte;
		maat = vec2(d * (1.0 + length(v) * 0.02), d);
		heet = 1.0 - f;
	}
	hoog = p.y;
	vec3 m = (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec2 r = (VIEW_MATRIX * MODEL_MATRIX * vec4(v, 0.0)).xy;
	r = normalize(r + vec2(0.0001, 0.0));
	VERTEX = m + vec3(r * VERTEX.x * maat.x + vec2(-r.y, r.x) * VERTEX.y * maat.y, 0.0) * s;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	if (gloed > 0.5) {
		ALBEDO = vec3(1.0, 0.36, 0.06);
		ALPHA = pow(clamp(1.0 - d, 0.0, 1.0), 1.6) * 0.75 * sterkte;
	} else {
		vec3 kern = mix(vec3(1.0, 0.55, 0.08), vec3(1.0, 0.93, 0.5), heet);
		vec3 rand = mix(vec3(0.75, 0.08, 0.02), vec3(1.0, 0.4, 0.04), heet);
		ALBEDO = mix(kern, rand, smoothstep(0.25, 0.75, d));
		ALPHA = 1.0 - smoothstep(0.7, 1.0, d);
		ALPHA *= mix(1.0, smoothstep(15.0, 21.0, hoog), zweef);
	}
}
"""

## Dikke donkere rookwolken; onderaan verlicht door het vuur. INSTANCE_CUSTOM = fase, richting, wijdte, maat.
const ROOK := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never, cull_disabled, skip_vertex_transform;
uniform float sterkte = 0.0;
uniform float licht = 1.0;
varying float oud;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float s = length(MODEL_MATRIX[0].xyz);
	oud = fract(TIME / 13.0 + c.x);
	float h = 24.0 + 150.0 * pow(oud, 0.8) * (0.3 + 0.7 * sterkte);
	vec3 p = vec3(cos(c.y * TAU), 0.0, sin(c.y * TAU)) * c.z * (6.0 + 22.0 * oud);
	p += vec3(45.0 * oud * oud, h, 0.0);
	float maat = mix(28.0, 80.0, oud) * (0.75 + 0.5 * c.w) * sqrt(sterkte);
	float a = c.y * TAU + TIME * 0.15 * (c.w - 0.5);
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz + vec3(q * maat * s, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 q = UV - 0.5;
	float bobbel = 0.06 * sin(atan(q.y, q.x) * 5.0) + 0.04 * sin(atan(q.y, q.x) * 3.0 + 1.0);
	float d = length(q) * 2.0 + bobbel;
	vec3 grijs = mix(vec3(0.13, 0.11, 0.11), vec3(0.3, 0.28, 0.28), oud) * licht;
	ALBEDO = mix(grijs + vec3(0.75, 0.22, 0.03) * pow(1.0 - oud, 5.0), grijs * 0.75, smoothstep(0.2, 0.9, d));
	ALPHA = (1.0 - smoothstep(0.55, 0.9, d)) * 0.8 * smoothstep(0.0, 0.06, oud) * (1.0 - smoothstep(0.55, 1.0, oud)) * sterkte;
}
"""

## De vulkaan voorbij de kijkafstand, in nevel. Wat te ver weg is schuift naar de camera toe (op het beeld
## blijft het op zijn plek), zodat het vuur niet boven een lege zee zweeft. Dichtbij wint de echte berg.
const BERG := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_always, skip_vertex_transform;
uniform float ver = 400.0;
uniform vec3 nevel : source_color;
uniform float licht = 1.0;
uniform float sterkte = 1.0;
varying float d;
varying float hoog;
void vertex() {
	hoog = VERTEX.y;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	d = length(VERTEX);
	VERTEX *= min(1.0, ver * 0.93 / d);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	if (d < ver * 0.95) discard;             // hier staat de echte berg
	vec3 k = mix(vec3(0.16, 0.3, 0.12), vec3(0.17, 0.14, 0.14), smoothstep(-45.0, -25.0, hoog)) * licht;
	ALBEDO = mix(nevel, k, 0.55 * smoothstep(ver * 0.95, ver * 1.12, d));
	ALPHA = smoothstep(0.0, 0.3, sterkte);
}
"""

## Het vlammetje van een fakkel: draait om zijn as naar de camera toe.
const VLAM := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, skip_vertex_transform;
varying float fase;
void vertex() {
	fase = float(INSTANCE_ID) * 1.7;
	vec3 m = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 op = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	VERTEX = m + vec3(1.0, 0.0, 0.0) * VERTEX.x + op * (VERTEX.y + 0.45);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0 + sin(y * 6.0 - TIME * 9.0 + fase) * 0.22 * y;
	float lengte = 0.82 + 0.14 * sin(TIME * 11.0 + fase) * sin(TIME * 7.0 + fase * 2.0);
	float vorm = 0.72 * pow(clamp(1.0 - y / lengte, 0.0, 1.0), 0.75) * smoothstep(-0.12, 0.22, y);
	float d = abs(x) / max(vorm, 0.001);
	ALBEDO = mix(vec3(1.0, 0.95, 0.55), vec3(1.0, 0.42, 0.05), smoothstep(0.25, 0.85, d + y * 0.45));
	ALPHA = (1.0 - smoothstep(0.75, 1.0, d)) * step(y, lengte);
}
"""

## Nep-licht: optellende vlekken op vloer en muur, en een gloed die naar de camera kijkt (custom.x = 1).
const SCHIJNSEL := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform;
uniform float sterkte = 1.0;
varying float flakker;
varying vec3 kl;
void vertex() {
	flakker = 0.88 + 0.12 * sin(TIME * 8.0 + INSTANCE_CUSTOM.y * 9.0) * sin(TIME * 5.3 + INSTANCE_CUSTOM.y * 4.0);
	kl = COLOR.rgb;
	if (INSTANCE_CUSTOM.x > 0.5) {
		VERTEX = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
		VERTEX *= 1.0 - min(2.5 / length(VERTEX), 0.6);     // naar je toe: dan snijdt de muur er geen hap uit
	} else {
		VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.996;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = kl * d * d * sterkte * flakker;
}
"""

## De waarschuwing: een vaste rand (daarbinnen word je geraakt) en een vlek die groeit tot de klap.
## COLOR.r = hoe ver de brok is (0..1), COLOR.g = nagloeien (1..0).
const VLEK := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never, cull_disabled, skip_vertex_transform;
varying vec2 stand;
void vertex() {
	stand = COLOR.rg;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX *= 0.985;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	if (stand.g > 0.0) {
		ALBEDO = mix(vec3(1.0, 0.65, 0.15), vec3(0.9, 0.15, 0.02), smoothstep(0.0, 0.7, d));
		ALPHA = (1.0 - smoothstep(0.35, 1.0, d)) * stand.g * 0.85;
	} else {
		float knipper = 0.75 + 0.25 * sin(stand.r * stand.r * 50.0);
		float rand = smoothstep(0.84, 0.88, d) * (1.0 - smoothstep(0.96, 1.0, d));
		float vol = 1.0 - smoothstep(stand.r - 0.04, stand.r, d);
		ALBEDO = mix(vec3(0.95, 0.06, 0.03), vec3(1.0, 0.3, 0.1), rand);
		ALPHA = max(rand * knipper, max(vol * 0.72, 0.22 * (1.0 - step(0.98, d))));
	}
}
"""

## De snippers: uit het midden omhoog geschoten, daarna dwarrelend naar beneden.
## Dezelfde som staat in confetti_plek() voor 2D.
const SNIPPERS := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float tijd = 0.0;
uniform float einde = 0.0;
uniform float licht = 1.0;
varying vec3 kl;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	kl = COLOR.rgb * licht;
	float n = tijd / 4.0 - c.x;
	float f = fract(n);
	float begin = (floor(n) + c.x) * 4.0;
	float aan = step(0.0, n) * step(begin, einde - 4.0);
	float weg = c.z * 9.0 * (1.0 - exp(-f * 5.0));
	vec3 p = vec3(cos(c.y * TAU) * weg, 0.0, sin(c.y * TAU) * weg);
	p.x += sin(f * 14.0 + c.w * 20.0) * 0.5;
	p.y = (3.0 + 6.5 * c.w) * (1.0 - exp(-f * 9.0)) * (1.0 - f * f) + 1.2 * (1.0 - f);
	float a = f * (22.0 + 20.0 * c.w) + c.x * 30.0;
	float b = c.y * TAU;
	vec3 u = vec3(cos(b), 0.0, sin(b));
	vec3 v = vec3(-sin(b) * cos(a), sin(a), cos(b) * cos(a));
	VERTEX = p + (u * VERTEX.x + v * VERTEX.y) * aan;
	kl *= 0.8 + 0.25 * sin(a);
}
void fragment() { ALBEDO = kl; }
"""

## Goud dat altijd glimt: licht en donker volgen uit de kant waar het vlak heen kijkt, niet uit de lampen.
const GLANS := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
varying vec3 n;
void vertex() { n = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 w = normalize(n);
	float l = w.y * 0.5 + 0.5;
	vec3 k = mix(vec3(0.45, 0.2, 0.02), vec3(0.95, 0.58, 0.08), smoothstep(0.1, 0.6, l));
	k = mix(k, vec3(1.0, 0.8, 0.28), smoothstep(0.62, 0.85, l));
	vec3 half_ = normalize(normalize(vec3(0.3, 1.0, 0.2)) + (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	k += vec3(1.0, 0.95, 0.75) * pow(max(dot(w, half_), 0.0), 30.0);
	k += vec3(0.5, 0.3, 0.05) * smoothstep(0.3, 0.0, l);                 // weerkaatsing van onderen
	ALBEDO = k;
}
"""

## Twinkelende sterretjes rond het goud.
const TWINKEL := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform;
uniform float sterkte = 1.0;
float ster(vec2 p, vec2 m, float fase) {
	p = abs(p - m);
	float aan = max(0.0, sin(TIME * 2.6 + fase));
	return aan * aan * (0.0035 / (p.x * p.y * 22.0 + 0.0022 + (p.x + p.y) * 0.03)) * smoothstep(0.24, 0.0, max(p.x, p.y));
}
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	VERTEX = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(VERTEX.xy, 0.45) * s;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 p = UV - 0.5;
	float l = ster(p, vec2(-0.2, -0.1), 0.0) + ster(p, vec2(0.17, 0.07), 2.1) + ster(p, vec2(0.05, -0.17), 4.2);
	float d = clamp(1.0 - length(p) * 2.0, 0.0, 1.0);
	ALBEDO = (vec3(1.0, 0.92, 0.6) * min(l, 1.0) + vec3(1.0, 0.6, 0.1) * d * d * 0.75) * sterkte;
}
"""

var spel: Spel
var _grot := Node3D.new()                    ## alles wat vast in en bij de grot staat
var _stenen: MultiMeshInstance3D
var _scherven: MultiMeshInstance3D
var _standen := {}                           ## Steen -> [gerold, Basis]
var _stenen_was := ""
var _deur := Node3D.new()
var _wiel := Node3D.new()
var _frikandel := Node3D.new()               ## voetstuk, frikandel en sterretjes
var _worst := MeshInstance3D.new()
var _vulkaan := Node3D.new()
var _berg := MeshInstance3D.new()            ## silhouet van de vulkaan voorbij de kijkafstand
var _vlekken: MultiMeshInstance3D
var _ballen: MultiMeshInstance3D
var _confetti: MultiMeshInstance3D
var _feest_was := 0.0
var _feest_tijd := 0.0
var _team: Array[Poppetje3D] = []
var _vuur_mat: ShaderMaterial
var _rook_mat: ShaderMaterial
var _berg_mat: ShaderMaterial
var _schijn_mat: ShaderMaterial
var _confetti_mat: ShaderMaterial
var _twinkel_mat: ShaderMaterial
var _steen_mat := _kleur_materiaal()         ## alles in de grot; 's nachts een beetje opgewarmd door de fakkels


func start(s: Spel) -> void:
	spel = s
	_maak_grot()
	_maak_frikandel()
	_maak_vulkaan()
	_maak_brokken()
	_maak_confetti()


func _process(dt: float) -> void:
	if spel == null:
		return
	var k := spel.kraak
	var cam := get_viewport().get_camera_3d()
	var oog := cam.global_position if cam else Vector3.ZERO
	_grot.visible = oog.distance_squared_to(_in3(Kraak.GROT, Kraak.HOOGTE)) < GROT_ZICHT * GROT_ZICHT
	if _grot.visible:
		_werk_grot_bij(k)
	_werk_frikandel_bij(k, oog, dt)
	_werk_vulkaan_bij(k, oog, cam)
	_werk_brokken_bij(k)
	_werk_team_bij(k, oog)
	_werk_feest_bij(k, oog, dt)


static func _in3(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, h, p.y)


# ---------------------------------------------------------------- de grot

func _maak_grot() -> void:
	_grot.name = "Grot"
	_grot.visible = false
	add_child(_grot)
	_stenen = _multi(_grot, rots(80, 1.0), 3, _steen_mat)
	_scherven = _multi(_grot, rots(20, 1.0), 3 * SCHERVEN, _steen_mat)
	_scherven.visible = false

	# De kluis: een stalen ring tegen de rots met een donker gat erin.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var midden := _in3(Kraak.KLUIS, Kraak.HOOGTE + KLUIS_STRAAL)
	var diep := 1910.0 - Kraak.KLUIS.y - 0.02         # tot net voor de achterwand
	_buis(st, -0.6, diep, KLUIS_STRAAL, KLUIS_STRAAL + 0.55, 18)
	_schijf(st, diep - 0.01, KLUIS_STRAAL, 18, Color(0.06, 0.05, 0.06))
	for i in 12:                                      # klinknagels
		var r := Vector2.from_angle((i + 0.5) * TAU / 12.0) * (KLUIS_STRAAL + 0.28)
		Autos3D._kist(st, r.y - 0.08, r.y + 0.08, Vector4(r.x - 0.08, r.x + 0.08, r.x - 0.08, r.x + 0.08), 0.06, 0.06, STAAL.lightened(0.3), STAAL.lightened(0.4), -0.62)
	_mesh(_grot, st, midden)

	# De fakkels: een paal met een korf.
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in FAKKELS:
		var hout := Color(0.36, 0.23, 0.13)
		var x := f.x
		Autos3D._kist(st, 0.0, FAKKEL_HOOG - 0.3, Vector4(x - 0.09, x + 0.09, x - 0.07, x + 0.07), 0.09, 0.07, hout, hout, f.z)
		Autos3D._kist(st, FAKKEL_HOOG - 0.35, FAKKEL_HOOG, Vector4(x - 0.1, x + 0.1, x - 0.24, x + 0.24), 0.1, 0.24, Color(0.2, 0.2, 0.22), Color(0.95, 0.4, 0.08), f.z)
	_mesh(_grot, st, _in3(Kraak.GROT, Kraak.HOOGTE))
	var vlam := QuadMesh.new()
	vlam.size = Vector2(0.75, 1.15)
	var vlammen := _multi(_grot, vlam, FAKKELS.size(), _shader(VLAM))
	_schijn_mat = _shader(SCHIJNSEL)
	var schijn := _multi(_grot, QuadMesh.new(), FAKKELS.size() * 2 + 2, _schijn_mat, true)
	var warm := Color(1.0, 0.55, 0.2)
	for i in FAKKELS.size():
		var f := _in3(Kraak.GROT, Kraak.HOOGTE) + FAKKELS[i]
		vlammen.multimesh.set_instance_transform(i, Transform3D(Basis(), f + Vector3(0, FAKKEL_HOOG, 0)))
		_zet(schijn, i * 2, Transform3D(Basis.from_scale(Vector3.ONE * 4.5), f + Vector3(0, FAKKEL_HOOG + 0.3, 0)), warm * 0.6, Color(1, i * 0.37, 0, 0))
		_zet(schijn, i * 2 + 1, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(9, 1, 9)), f + Vector3(0, 0.08, 0)), warm * 0.7, Color(0, i * 0.37, 0, 0))
	for i in 2:                                       # licht op de zijwanden, achterin
		var kant := -1.0 if i == 0 else 1.0
		var g := _in3(Kraak.GROT, Kraak.HOOGTE) + Vector3(kant * (Kraak.GANG_BREED * 0.5 - 0.05), 2.6, 8.4)
		_zet(schijn, FAKKELS.size() * 2 + i, Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(1, 6.5, 8)), g), warm * 0.75, Color(0, (i + 2) * 0.37, 0, 0))

	# De deur draait om zijn scharnier (rechts van het gat); het wiel zit erop.
	_deur.position = midden + Vector3(KLUIS_STRAAL + 0.1, 0, -0.62)
	_grot.add_child(_deur)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_plaat(st, -0.32, 0.0, KLUIS_STRAAL, 18, STAAL.darkened(0.25), STAAL)
	_plaat(st, -0.4, -0.3, KLUIS_STRAAL * 0.74, 18, STAAL.darkened(0.35), STAAL.lightened(0.18))
	_plaat(st, 0.0, 0.14, KLUIS_STRAAL * 0.88, 18, STAAL.darkened(0.2), STAAL.lightened(0.1))
	for i in 8:                                       # de grendels
		var r := Vector2.from_angle(i * TAU / 8.0) * KLUIS_STRAAL * 0.87
		Autos3D._kist(st, r.y - 0.11, r.y + 0.11, Vector4(r.x - 0.11, r.x + 0.11, r.x - 0.11, r.x + 0.11), 0.05, 0.05, STAAL.darkened(0.45), STAAL, -0.36)
	for y: float in [-1.0, 1.0]:                      # de scharnieren
		Autos3D._kist(st, y - 0.22, y + 0.22, Vector4(KLUIS_STRAAL - 0.45, KLUIS_STRAAL + 0.25, KLUIS_STRAAL - 0.45, KLUIS_STRAAL + 0.25), 0.12, 0.12, STAAL.darkened(0.4), STAAL.darkened(0.3), -0.26)
	_mesh(_deur, st, Vector3(-KLUIS_STRAAL - 0.1, 0, 0))
	_wiel.position = Vector3(-KLUIS_STRAAL - 0.1, 0, -0.62)
	_deur.add_child(_wiel)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var messing := Color(0.85, 0.62, 0.22)
	for i in 10:
		var a := Vector2.from_angle(i * TAU / 10.0) * 0.72
		var b := Vector2.from_angle((i + 1) * TAU / 10.0) * 0.72
		_staaf(st, Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), 0.06, messing)
	for i in 5:
		var a := Vector2.from_angle(i * TAU / 5.0) * 0.92
		_staaf(st, Vector3.ZERO, Vector3(a.x, a.y, 0), 0.05, messing)
	_staaf(st, Vector3(0, 0, 0.3), Vector3(0, 0, -0.1), 0.14, messing.darkened(0.2))
	_mesh(_wiel, st, Vector3.ZERO)


func _werk_grot_bij(k: Kraak) -> void:
	_steen_mat.emission = Color(1.0, 0.5, 0.2) * (0.09 * spel.klimaat.nacht())
	_schijn_mat.set_shader_parameter("sterkte", lerpf(0.45, 1.0, spel.klimaat.nacht()))
	# Eerst draait het wiel, dan zwaait de deur open.
	_wiel.rotation.z = minf(k.kluis_open / 0.35, 1.0) * TAU * 1.25
	_deur.rotation.y = -deur_hoek(k.kluis_open)

	# De stenen: alleen iets doen als er iets rolt of breekt.
	var nu := ""
	for s in k.stenen:
		nu += "%d %.3f %.3f %.3f|" % [s.get_instance_id(), s.rol, s.stuk, s.pos.x + s.pos.y]
	if nu == _stenen_was:
		return
	_stenen_was = nu
	var n := 0
	var m := 0
	for s in k.stenen.slice(0, 3):
		if s.stuk <= 0.0:
			_zet(_stenen, n, Transform3D(rolstand(_standen, s).scaled(Vector3.ONE * s.straal), _in3(s.pos, s.hoogte + s.straal * 0.93)), Color.WHITE)
			n += 1
			continue
		for i in SCHERVEN:
			var c := scherf(s, i)
			_zet(_scherven, m, Transform3D(Basis(Vector3(sin(i * 2.0), cos(i * 3.0), 0.5).normalized(), i + s.stuk * (5.0 + i % 4)).scaled(Vector3.ONE * c.w), Vector3(c.x, c.y, c.z)), Color.WHITE)
			m += 1
	_stenen.visible = n > 0
	_scherven.visible = m > 0
	_stenen.multimesh.visible_instance_count = n
	_scherven.multimesh.visible_instance_count = m
	if k.stenen.is_empty():
		_standen.clear()


## Hoe ver de kluisdeur opengezwaaid is (rad). Ook voor 2D.
static func deur_hoek(open: float) -> float:
	return smoothstep(0.3, 1.0, open) * 1.95


## De stand van een rollende steen. `standen` onthoudt per steen hoe hij lag, want hij kan van richting veranderen.
static func rolstand(standen: Dictionary, s: Kraak.Steen) -> Basis:
	if not standen.has(s):
		standen[s] = [s.rol, Basis(Vector3(0.4, 1, 0.2).normalized(), s.pos.x * 1.3)]
	var d: Array = standen[s]
	if s.rol != d[0]:
		var as_ := Vector3.UP.cross(Vector3(s.richting.x, 0, s.richting.y)).normalized()
		d[1] = (Basis(as_, (s.rol - d[0]) / s.straal) * (d[1] as Basis)).orthonormalized()
		d[0] = s.rol
	return d[1]


## Waar scherf i van een gebroken steen nu is (x, y = omhoog, z) en hoe groot (w). Ook voor 2D.
static func scherf(s: Kraak.Steen, i: int) -> Vector4:
	var t := s.stuk
	var los := fposmod(sin(i * 12.9 + 1.0) * 437.5, 1.0)             # "toeval" dat elke keer hetzelfde is
	var los2 := fposmod(sin(i * 78.2 + 2.0) * 437.5, 1.0)
	var uit := Vector2.from_angle(i * TAU / SCHERVEN * 3.0 + los) * (0.4 + los2 * 0.6)
	var p := s.pos + uit * s.straal * 0.7 + uit * 4.2 * (1.0 - exp(-t * 2.2)) / 1.4
	var maat := s.straal * (0.24 + 0.24 * los) * (1.0 - smoothstep(0.75, STUK_TIJD, t))
	var h := s.straal * (0.4 + 1.3 * los2) + (2.5 + 3.5 * los) * t - 9.0 * t * t
	return Vector4(p.x, s.hoogte + maxf(h, maat * 0.6), p.y, maat)


## Een hoekige kei met straal 1, van 20 of 80 driehoeken.
static func rots(driehoeken: int, straal: float, donker := Color(0.4, 0.34, 0.33), licht := Color(0.55, 0.47, 0.44)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in rots_vlakken(driehoeken):
		var grijs := 0.5 + 0.5 * sin(d[0].x * 7.0 + d[1].y * 11.0 + d[2].z * 5.0)
		Autos3D._vlak(st, [d[0] * straal, d[1] * straal, d[2] * straal], Vector3.ZERO, donker.lerp(licht, grijs))
	return st.commit()


## De driehoeken van zo'n kei. (2D tekent ze zelf, van bovenaf.)
static func rots_vlakken(driehoeken: int) -> Array:
	var g := (1.0 + sqrt(5.0)) / 2.0
	var p: Array[Vector3] = []
	for v: Vector3 in [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g),
			Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]:
		p.append(v.normalized())
	var hoeken := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
			3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var uit := []
	for i in range(0, 60, 3):
		var a := p[hoeken[i]]
		var b := p[hoeken[i + 1]]
		var c := p[hoeken[i + 2]]
		if driehoeken <= 20:
			uit.append([_deuk(a), _deuk(b), _deuk(c)])
			continue
		var ab := (a + b).normalized()
		var bc := (b + c).normalized()
		var ca := (c + a).normalized()
		for d in [[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]]:
			uit.append([_deuk(d[0]), _deuk(d[1]), _deuk(d[2])])
	return uit


static func _deuk(v: Vector3) -> Vector3:
	return v * (0.95 + 0.09 * sin(v.x * 5.0 + v.y * 3.0) + 0.06 * sin(v.z * 7.0 + v.y * 4.0))


# ---------------------------------------------------------------- de Gouden Frikandel

func _maak_frikandel() -> void:
	_frikandel.name = "GoudenFrikandel"
	_frikandel.visible = false
	add_child(_frikandel)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steen := Color(0.86, 0.84, 0.8)
	var rood := Color(0.62, 0.1, 0.16)
	Autos3D._kist(st, 0.0, 0.14, Vector4(-0.36, 0.36, -0.36, 0.36), 0.36, 0.36, steen, steen)
	Autos3D._kist(st, 0.14, 0.86, Vector4(-0.25, 0.25, -0.21, 0.21), 0.25, 0.21, steen.darkened(0.08), steen)
	Autos3D._kist(st, 0.86, 0.98, Vector4(-0.32, 0.32, -0.32, 0.32), 0.32, 0.32, steen, steen)
	Autos3D._kist(st, 0.98, 1.06, Vector4(-0.27, 0.27, -0.22, 0.22), 0.27, 0.22, rood, rood)     # fluwelen kussentje
	_mesh(_frikandel, st, Vector3.ZERO)
	_worst.mesh = _worst_model()
	_worst.position.y = 1.42
	_worst.rotation.z = 0.35
	_worst.rotation_order = EULER_ORDER_YXZ
	_frikandel.add_child(_worst)
	var q := QuadMesh.new()
	q.size = Vector2(2.2, 2.2)
	_twinkel_mat = _shader(TWINKEL)
	q.material = _twinkel_mat
	var ster := MeshInstance3D.new()
	ster.mesh = q
	ster.position.y = 1.42
	ster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frikandel.add_child(ster)


## Een frikandel van 1,2 m langs x: recht, met stompe uiteinden (krom is het een banaan).
func _worst_model() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var ringen := [[-0.6, 0.0], [-0.6, 0.1], [-0.57, 0.145], [-0.5, 0.16], [-0.17, 0.16], [0.17, 0.16], [0.5, 0.16], [0.57, 0.145], [0.6, 0.1], [0.6, 0.0]]
	var n := 10
	for i in ringen.size() - 1:
		for j in n:
			var h: Array[Vector3] = []
			for q in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
				var x: float = ringen[q[0]][0]
				var r: float = ringen[q[0]][1]
				var a: float = q[1] * TAU / n
				h.append(Vector3(x, -x * x * 0.1 + cos(a) * r, sin(a) * r))
			for v in h:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	st.set_material(_shader(GLANS))
	return st.commit()


func _werk_frikandel_bij(k: Kraak, oog: Vector3, dt: float) -> void:
	var plek := Vector3.INF
	var maat := 1.0
	var zicht := 90.0
	if k.schat == 0 and k.kluis_open > 0.3:
		plek = _in3(Kraak.KLUIS + Vector2(0, -0.12), Kraak.HOOGTE + 0.55)
	elif k.schat == 2:
		plek = _in3(k.feest_plek, k.feest_hoogte)
		maat = 3.4
		zicht = 260.0
	_frikandel.visible = plek != Vector3.INF and oog.distance_squared_to(plek) < zicht * zicht
	if _frikandel.visible:
		_frikandel.position = plek
		_frikandel.scale = Vector3.ONE * maat
		_twinkel_mat.set_shader_parameter("sterkte", 1.0 if k.schat == 0 else lerpf(0.4, 0.8, spel.klimaat.nacht()))
		_worst.rotation.y = fposmod(_worst.rotation.y + dt * 0.9, TAU)


# ---------------------------------------------------------------- de uitbarsting

func _maak_vulkaan() -> void:
	_vulkaan.name = "Uitbarsting"
	_vulkaan.visible = false
	add_child(_vulkaan)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ruim := AABB(Vector3(-150, -10, -150), Vector3(350, 300, 300))
	_rook_mat = _shader(ROOK)
	_rook_mat.render_priority = -1             # het vuur komt voor de rook
	var rook := _multi(_vulkaan, QuadMesh.new(), 18, _rook_mat, true)
	rook.custom_aabb = ruim
	for i in 18:
		_zet(rook, i, Transform3D(), Color.WHITE, Color(i / 18.0, rng.randf(), rng.randf(), rng.randf()))
	_vuur_mat = _shader(VUUR)
	var vuur := _multi(_vulkaan, QuadMesh.new(), 57, _vuur_mat, true)
	vuur.custom_aabb = ruim
	_zet(vuur, 0, Transform3D(), Color.WHITE, Color(0, 0, 0, -1))
	for i in range(1, 57):
		_zet(vuur, i, Transform3D(), Color.WHITE, Color(rng.randf(), rng.randf(), rng.randf_range(0.1, 1.0) if i % 3 else 0.12, rng.randf()))

	# De berg als simpel silhouet (dezelfde lijn als Eilanden.hoogte), vanaf de krater gerekend.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ringen := [34.0, 70.0, 120.0, 190.0, 290.0]
	for i in ringen.size() - 1:
		for j in 20:
			var p: Array[Vector3] = []
			for q in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var r: float = ringen[q[0]]
				var uit := Vector2.from_angle(q[1] * TAU / 20.0) * r
				p.append(Vector3(uit.x, 1.6 + 92.0 * pow(maxf(0.0, 1.0 - r / 285.0), 1.25) - Eilanden.LAVA_HOOGTE, uit.y))
			Autos3D._vlak(st, p, Vector3(0, -200, 0), Color.WHITE)
	_berg.mesh = st.commit()
	_berg_mat = _shader(BERG)
	_berg_mat.render_priority = -2
	_berg.name = "VerreBerg"
	_berg.material_override = _berg_mat
	_berg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_berg.extra_cull_margin = 1000.0           # anders valt hij buiten het beeld voordat de shader hem naar voren haalt
	_berg.position = _in3(Eilanden.HOED, Eilanden.LAVA_HOOGTE - 4.0)
	_berg.visible = false
	add_child(_berg)


## Voorbij de kijkafstand tekent de camera niets meer. Daarom schuift de uitbarsting dan naar je toe en
## krimpt hij evenveel: op het beeld is dat precies hetzelfde.
func _werk_vulkaan_bij(k: Kraak, oog: Vector3, cam: Camera3D) -> void:
	var midden := _in3(Eilanden.HOED, Eilanden.LAVA_HOOGTE)
	var d := oog.distance_to(midden)
	_vulkaan.visible = k.uitbarsting > 0.01 and cam != null and d < 1000.0
	_berg.visible = _vulkaan.visible and d > cam.far * 0.7
	if not _vulkaan.visible:
		return
	var grens := cam.far * 0.72
	var s := minf(1.0, grens / d)
	_vulkaan.transform = Transform3D(Basis.from_scale(Vector3.ONE * s), oog + (midden - oog) * s)
	_vuur_mat.set_shader_parameter("sterkte", k.uitbarsting)
	_vuur_mat.set_shader_parameter("zweef", 1.0 if s < 1.0 else 0.0)
	_rook_mat.set_shader_parameter("sterkte", k.uitbarsting)
	_rook_mat.set_shader_parameter("licht", lerpf(1.0, 0.4, spel.klimaat.nacht()))
	if _berg.visible:
		var env := get_world_3d().environment
		_berg_mat.set_shader_parameter("nevel", env.fog_light_color if env else Color.GRAY)
		_berg_mat.set_shader_parameter("ver", cam.far)
		_berg_mat.set_shader_parameter("licht", lerpf(1.0, 0.2, spel.klimaat.nacht()))
		_berg_mat.set_shader_parameter("sterkte", k.uitbarsting)


# ---------------------------------------------------------------- vallende brokken

func _maak_brokken() -> void:
	var vlak := PlaneMesh.new()
	vlak.size = Vector2(2, 2)
	_vlekken = _multi(self, vlak, MAX_BROKKEN, _shader(VLEK))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	_ballen = _multi(self, rots(20, 1.0, Color(1.0, 0.72, 0.6), Color.WHITE), MAX_BROKKEN * 3, mat)
	for mi: MultiMeshInstance3D in [_vlekken, _ballen]:
		mi.visible = false


func _werk_brokken_bij(k: Kraak) -> void:
	var aan := not k.brokken.is_empty()
	_vlekken.visible = aan
	_ballen.visible = aan
	if not aan:
		return
	var n := 0
	var m := 0
	for b in k.brokken.slice(0, MAX_BROKKEN):
		var f := minf(b.tijd / Kraak.VAL_TIJD, 1.0)
		var na := clampf((b.tijd - Kraak.VAL_TIJD) / 2.5, 0.0, 1.0)
		var op := spel.terrein.normaal(b.pos)
		var x := Vector3.RIGHT.slide(op).normalized()
		var grond := _in3(b.pos, b.hoogte)
		_zet(_vlekken, n, Transform3D(Basis(x, op, x.cross(op)).scaled_local(Vector3.ONE * Kraak.RAAK), grond + op * 0.12), Color(f, 0.0 if f < 1.0 else maxf(1.0 - na, 0.004), 0))
		n += 1
		# De brok zelf met een staart van twee kleinere, schuin uit de richting van de krater.
		var van := val_richting(b)
		for i in 3 if f < 1.0 else 1:
			var g := maxf(0.0, 1.0 - f + i * 0.045)
			var plek := grond + Vector3(van.x * g * 16.0, 0.35 + g * 42.0, van.y * g * 16.0)
			var maat := [0.85, 0.6, 0.38][i] * (1.0 - smoothstep(0.35, 1.0, na)) as float
			var kleur: Color = [Color(1.0, 0.58, 0.1), Color(1.0, 0.74, 0.2), Color(1.0, 0.9, 0.45)][i]
			_zet(_ballen, m, Transform3D(Basis(Vector3(0.6, 0.3, 0.7).normalized(), f * 9.0 + n).scaled(Vector3.ONE * maat), plek), kleur.lerp(Color(0.35, 0.07, 0.04), smoothstep(0.0, 0.7, na)))
			m += 1
	_vlekken.multimesh.visible_instance_count = n
	_ballen.multimesh.visible_instance_count = m


## Van welke kant een brok komt: uit de krater. Ook voor 2D.
static func val_richting(b: Kraak.Brok) -> Vector2:
	return (Eilanden.HOED - b.pos).normalized()


# ---------------------------------------------------------------- het team en het feest

func _werk_team_bij(k: Kraak, oog: Vector3) -> void:
	var zelfde := _team.size() == k.maats.size()
	for i in _team.size():
		zelfde = zelfde and _team[i].pop == k.maats[i]
	if not zelfde:
		for t in _team:
			t.queue_free()
		_team.clear()
		for m in k.maats:
			var t := Poppetje3D.new()
			add_child(t)
			t.start(m)
			for b: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
				var maat := (b.mesh as BoxMesh).size
				if maat.x * maat.y * maat.z < 0.012:       # neuzen en schoenen: geen schaduw, dat scheelt veel tekenwerk
					b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_team.append(t)
	var zicht := Instellingen.mensen_afstand
	for t in _team:
		t.visible = oog.distance_squared_to(_in3(t.pop.pos, t.pop.hoogte)) < zicht * zicht


func _maak_confetti() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.24)
	_confetti_mat = _shader(SNIPPERS)
	_confetti = _multi(self, q, CONFETTI, _confetti_mat, true)
	_confetti.custom_aabb = AABB(Vector3(-11, -1, -11), Vector3(22, 14, 22))
	_confetti.visible = false
	for i in CONFETTI:
		_zet(_confetti, i, Transform3D(), CONFETTI_KLEUREN[i % CONFETTI_KLEUREN.size()], confetti_getallen(i))


## Vier vaste "toevalsgetallen" per snipper: fase, richting, wijdte, hoogte.
static func confetti_getallen(i: int) -> Color:
	return Color(pow(fposmod(i * 0.6180, 1.0), 1.6) * 0.999, fposmod(i * 0.7549, 1.0), sqrt(fposmod(i * 0.5698, 1.0)), fposmod(i * 0.3247, 1.0))


## Waar een snipper is: x, y opzij, z = omhoog, w = draaiing; INF = nog niet of niet meer in de lucht.
static func confetti_plek(c: Color, tijd: float, einde: float) -> Vector4:
	var n := tijd / CONFETTI_TIJD - c.r
	if n < 0.0 or (floorf(n) + c.r) * CONFETTI_TIJD > einde - CONFETTI_TIJD:
		return Vector4.INF
	var f := n - floorf(n)
	var weg := Vector2.from_angle(c.g * TAU) * c.b * 9.0 * (1.0 - exp(-f * 5.0))
	return Vector4(weg.x + sin(f * 14.0 + c.a * 20.0) * 0.5, weg.y, (3.0 + 6.5 * c.a) * (1.0 - exp(-f * 9.0)) * (1.0 - f * f) + 1.2 * (1.0 - f), f * (22.0 + 20.0 * c.a) + c.r * 30.0)


func _werk_feest_bij(k: Kraak, oog: Vector3, dt: float) -> void:
	if k.feest > _feest_was + 0.5:             # een nieuw feestje
		_feest_tijd = 0.0
	_feest_was = k.feest
	var plek := _in3(k.feest_plek, k.feest_hoogte)
	_confetti.visible = k.feest > 0.0 and oog.distance_squared_to(plek) < 40000.0
	if k.feest <= 0.0:
		return
	_feest_tijd += dt
	_confetti.position = plek
	_confetti_mat.set_shader_parameter("tijd", _feest_tijd)
	_confetti_mat.set_shader_parameter("einde", _feest_tijd + k.feest)
	_confetti_mat.set_shader_parameter("licht", lerpf(1.0, 0.7, spel.klimaat.nacht()))


# ---------------------------------------------------------------- gereedschap

func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _kleur_materiaal() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	m.emission_enabled = true
	m.emission = Color.BLACK
	return m


func _mesh(ouder: Node3D, st: SurfaceTool, plek: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _steen_mat
	m.position = plek
	ouder.add_child(m)


func _multi(ouder: Node3D, mesh: Mesh, aantal: int, mat: Material, getallen := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = getallen
	mm.mesh = mesh
	mm.instance_count = aantal
	for i in aantal:
		mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	if mat is ShaderMaterial or (mat as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ouder.add_child(mi)
	return mi


func _zet(mi: MultiMeshInstance3D, i: int, t: Transform3D, kleur: Color, getallen := Color.BLACK) -> void:
	mi.multimesh.set_instance_transform(i, t)
	mi.multimesh.set_instance_color(i, kleur)
	if mi.multimesh.use_custom_data:
		mi.multimesh.set_instance_custom_data(i, getallen)


## Een ronde plaat rechtop, van z0 (voorkant, -z) tot z1.
func _plaat(st: SurfaceTool, z0: float, z1: float, r: float, n: int, zij: Color, voor: Color) -> void:
	var m := Vector3(0, 0, (z0 + z1) * 0.5)
	var v: Array[Vector3] = []
	var a: Array[Vector3] = []
	for i in n:
		var q := Vector2.from_angle(i * TAU / n) * r
		v.append(Vector3(q.x, q.y, z0))
		a.append(Vector3(q.x, q.y, z1))
	for i in n:
		var j := (i + 1) % n
		Autos3D._vlak(st, [v[i], v[j], a[j], a[i]], m, zij)
	Autos3D._vlak(st, v, m, voor)
	Autos3D._vlak(st, a, m, voor)


## Alleen het rondje, kijkend naar -z.
func _schijf(st: SurfaceTool, z: float, r: float, n: int, kleur: Color) -> void:
	var v: Array[Vector3] = []
	for i in n:
		var q := Vector2.from_angle(i * TAU / n) * r
		v.append(Vector3(q.x, q.y, z))
	Autos3D._vlak(st, v, Vector3(0, 0, z + 1.0), kleur)


## Een dikke ring: voorkant, buitenkant en binnenkant.
func _buis(st: SurfaceTool, z0: float, z1: float, r_in: float, r_uit: float, n: int) -> void:
	for i in n:
		var a := Vector2.from_angle(i * TAU / n)
		var b := Vector2.from_angle((i + 1) * TAU / n)
		Autos3D._vlak(st, [_rand(a, r_in, z0), _rand(b, r_in, z0), _rand(b, r_uit, z0), _rand(a, r_uit, z0)], Vector3(0, 0, z1), STAAL.darkened(0.12 if i % 2 else 0.2))
		Autos3D._vlak(st, [_rand(a, r_uit, z0), _rand(b, r_uit, z0), _rand(b, r_uit, z1), _rand(a, r_uit, z1)], Vector3(0, 0, (z0 + z1) * 0.5), STAAL.darkened(0.3))
		var m := (a + b) * r_uit                       # de binnenkant kijkt naar het midden toe
		Autos3D._vlak(st, [_rand(a, r_in, z0), _rand(b, r_in, z0), _rand(b, r_in, z1), _rand(a, r_in, z1)], Vector3(m.x, m.y, 0), Color(0.22, 0.2, 0.2))


static func _rand(q: Vector2, r: float, z: float) -> Vector3:
	return Vector3(q.x * r, q.y * r, z)


## Een vierkante staaf van a naar b.
func _staaf(st: SurfaceTool, a: Vector3, b: Vector3, dik: float, kleur: Color) -> void:
	var l := (b - a).normalized()
	var x := l.cross(Vector3.FORWARD if absf(l.z) < 0.9 else Vector3.UP).normalized() * dik
	var y := l.cross(x)
	var h: Array[Vector3] = [x + y, x - y, -x - y, -x + y]
	for i in 4:
		var j := (i + 1) % 4
		Autos3D._vlak(st, [a + h[i], a + h[j], b + h[j], b + h[i]], (a + b) * 0.5, kleur)
	Autos3D._vlak(st, [b + h[0], b + h[1], b + h[2], b + h[3]], a, kleur)
