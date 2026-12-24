shader_type spatial;
// Auto's uit de Kenney Car Kit: vertexkleur met alpha 1 = lak (grijs x lakkleur), alpha 0 = vaste kleur.
render_mode cull_back;
uniform vec3 lak : source_color = vec3(0.8, 0.1, 0.1);

void vertex() {
	vec3 k = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));      // Compatibility rekent in srgb
	COLOR.rgb = COLOR.a > 0.5 ? k * lak : k;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}
