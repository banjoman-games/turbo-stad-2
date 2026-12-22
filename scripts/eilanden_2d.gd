class_name Eilanden2D
extends Node2D
## De lava van Hete Hoed en de schatkist, van bovenaf.

const PX := Wereld2D.PX
const LAVA := """
shader_type canvas_item;
varying vec2 p;
void vertex() { p = VERTEX / 10.0; }
void fragment() {
	float g = sin(p.x * 0.55 + TIME * 0.5) + sin(p.y * 0.7 - TIME * 0.4) + sin((p.x + p.y) * 0.9 + TIME * 0.3);
	COLOR = vec4(mix(vec3(0.85, 0.16, 0.02), vec3(1.0, 0.75, 0.15), smoothstep(-0.4, 2.2, g)), 1.0);
}
"""

var _spel: Spel


func start(spel: Spel) -> void:
	_spel = spel
	var lava := Node2D.new()
	lava.name = "Lava"
	lava.position = Eilanden.HOED * PX
	var sh := Shader.new()
	sh.code = LAVA
	var mat := ShaderMaterial.new()
	mat.shader = sh
	lava.material = mat
	lava.draw.connect(func(): lava.draw_circle(Vector2.ZERO, (Eilanden.LAVA_STRAAL + 1.0) * PX, Color.WHITE))
	add_child(lava)
	spel.geheim_veranderd.connect(queue_redraw)


func _draw() -> void:
	if _spel and _spel.geheim < 2:
		var r := Rect2(Eilanden.GEHEIM * PX - Vector2(7, 5), Vector2(14, 10))
		draw_rect(r, Color(0.85, 0.6, 0.15))
		draw_rect(r, Color(0.4, 0.25, 0.05), false, 1.5)
