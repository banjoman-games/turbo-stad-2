class_name Neerslag2D
extends CanvasLayer
## Regen, sneeuw en mist over het 2D-beeld heen: één vlak met een shader, onder de HUD.

const SHADER := """
shader_type canvas_item;
uniform float regen = 0.0;
uniform float sneeuw = 0.0;
uniform float mist = 0.0;
uniform vec3 mist_kleur = vec3(0.8, 0.83, 0.86);
uniform float licht = 1.0;
uniform vec2 camera;            // in schermpixels, zodat de neerslag aan de grond vast lijkt te zitten

float toeval(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruis(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(toeval(i), toeval(i + vec2(1.0, 0.0)), f.x), mix(toeval(i + vec2(0.0, 1.0)), toeval(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = FRAGCOORD.xy + camera;
	vec4 uit = vec4(0.0);
	if (mist > 0.01) {
		float r = ruis(p / 260.0 + vec2(TIME * 0.05, 0.0)) * 0.6 + ruis(p / 90.0 - vec2(TIME * 0.08, 0.0)) * 0.4;
		uit = vec4(mist_kleur * licht, mist * (0.35 + 0.4 * r));
	}
	if (regen > 0.01) {
		vec2 q = vec2(p.x + p.y * 0.18, p.y);
		float kolom = floor(q.x / 9.0);
		q.y -= TIME * (700.0 + 250.0 * toeval(vec2(kolom, 3.0)));
		vec2 cel = vec2(kolom, floor(q.y / 130.0));
		vec2 f = vec2(fract(q.x / 9.0), fract(q.y / 130.0));
		float streep = step(toeval(cel), regen * 0.3) * step(abs(f.x - 0.5), 0.09) * step(f.y, 0.2);
		uit = mix(uit, vec4(vec3(0.8, 0.88, 1.0) * licht, 0.5), streep);
	}
	if (sneeuw > 0.01) {
		for (int i = 0; i < 2; i++) {
			float maat = i == 0 ? 38.0 : 64.0;
			vec2 q = p + vec2(sin(TIME * 0.6 + float(i)) * 14.0, -TIME * maat * 0.9);
			vec2 cel = floor(q / maat);
			vec2 plek = 0.2 + 0.6 * vec2(toeval(cel + 7.0), toeval(cel + 19.0));
			float vlok = step(toeval(cel), sneeuw * 0.6) * (1.0 - smoothstep(1.4, 2.6, distance(fract(q / maat), plek) * maat));
			uit = mix(uit, vec4(vec3(1.0) * licht, 0.95), vlok);
		}
	}
	COLOR = uit;
}
"""

var spel: Spel
var _mat := ShaderMaterial.new()
var _vlak := ColorRect.new()


func start(s: Spel) -> void:
	spel = s
	layer = 1
	var sh := Shader.new()
	sh.code = SHADER
	_mat.shader = sh
	_vlak.material = _mat
	_vlak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vlak)
	_vlak.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Wereld2D roept dit elk beeldje aan met de plek van de camera (in pixels op het scherm).
func werk_bij(camera: Vector2) -> void:
	var k := spel.klimaat
	_vlak.visible = maxf(maxf(k.regen, k.sneeuw), k.mist) > 0.02
	if _vlak.visible:
		_mat.set_shader_parameter("regen", k.regen)
		_mat.set_shader_parameter("sneeuw", k.sneeuw)
		_mat.set_shader_parameter("mist", k.mist)
		_mat.set_shader_parameter("mist_kleur", Vector3(0.85, 0.66, 0.4) if k.land == VerreLanden.Land.ZANDBAK else Vector3(0.8, 0.83, 0.86))
		_mat.set_shader_parameter("licht", 1.0 - 0.6 * k.nacht())
		_mat.set_shader_parameter("camera", camera.posmod(100000.0))
