class_name Doel3D
extends MeshInstance3D
## De lichtzuil op de plek waar je voor de missie heen moet.

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec3 kleur : source_color = vec3(1.0, 0.8, 0.1);
void fragment() {
	float omhoog = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);   // 0 = onder, 1 = boven (de zijkant gebruikt UV.y tot 0,5)
	float golf = 0.75 + 0.25 * sin(omhoog * 40.0 - TIME * 5.0);
	ALBEDO = kleur;
	ALPHA = pow(1.0 - omhoog, 1.6) * 0.65 * golf;
}
"""

var spel: Spel


func start(s: Spel) -> void:
	spel = s
	var zuil := CylinderMesh.new()
	zuil.top_radius = 1.0
	zuil.bottom_radius = 1.0
	zuil.height = 30.0
	zuil.radial_segments = 20
	zuil.rings = 0
	zuil.cap_top = false
	zuil.cap_bottom = false
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	zuil.material = mat
	mesh = zuil
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	spel.missies.veranderd.connect(_werk_bij)
	_werk_bij()


func _process(_dt: float) -> void:
	var s := spel.missies.stap() if spel else {}
	if s.has("ram") or s.has("volg") or s.has("schaduw") or s.has("doelen") or s.has("aai") or s.has("wijs") or s.has("rit") or s.has("bak") or s.has("knal") or s.has("til") or s.has("til_trein") or s.has("draag") or spel.missies.boef or spel.missies.nood.totaal > 0:
		_werk_bij()                    # dit doel verandert steeds


func _werk_bij() -> void:
	var s := spel.missies.stap()
	var p := spel.missies.wijs() if not s.is_empty() else Vector2.INF
	visible = p != Vector2.INF
	if spel.missies.nood.nog() > 0 and spel.missies.in_goede_auto() and p.distance_to(spel.speler_pos()) < Noodklus.WERK_VER:
		visible = false                # je bent er: anders zie je het vuur of je maat niet
	if visible:
		var r: float = (3.0 if s.has("aai") or not (s.has("doel") or s.has("doelen")) else s.get("straal", 6.0)) * 0.6
		if spel.missies.boef:
			r = 0.35
		scale = Vector3(r, 1.0, r)
		var h := spel.terrein.hoogte(p) if spel.terrein.is_klaar(p) else spel.terrein.bereken(p.x, p.y)
		position = Vector3(p.x, maxf(s.get("boven", 0.0), h) + 14.5 + (3.0 if spel.missies.boef else 0.0), p.y)      # boven zijn hoofd
