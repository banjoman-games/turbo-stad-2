shader_type spatial;
// Alle auto's: vertexkleur met alpha 1 = lak (grijs x lakkleur), alpha 0 = vaste kleur.
// Wielen draaien hier ook: UV = midden van het wiel (x, y), UV2 = (z, 0 geen wiel / 1 rolt / 2 rolt en stuurt).
render_mode cull_back;
uniform vec3 lak : source_color = vec3(0.8, 0.1, 0.1);
instance uniform vec3 rollen = vec3(0.0);        // gereden meters, stuurhoek, 0..1 = zo snel dat de spaken vervagen
varying vec3 wiel;                                // plek in het wiel (1 = de rand) en: is dit een wiel?

void vertex() {
	vec3 k = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));      // Compatibility rekent in srgb
	COLOR.rgb = COLOR.a > 0.5 ? k * lak : k;
	wiel = vec3(0.0);
	if (UV2.y > 0.5) {
		vec3 as_plek = vec3(UV, UV2.x);
		vec3 p = VERTEX - as_plek;
		wiel = vec3(p.xy / UV.y, 1.0);                 // het wiel staat op de grond, dus hoogte van de as = straal
		float h = -rollen.x / UV.y;
		mat2 d = mat2(vec2(cos(h), sin(h)), vec2(-sin(h), cos(h)));
		p.xy = d * p.xy;
		NORMAL.xy = d * NORMAL.xy;
		if (UV2.y > 1.5) {
			mat2 s = mat2(vec2(cos(rollen.y), sin(rollen.y)), vec2(-sin(rollen.y), cos(rollen.y)));
			p.xz = s * p.xz;
			NORMAL.xz = s * NORMAL.xz;
		}
		VERTEX = as_plek + p;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	if (wiel.z > 0.5) {                                // vijf donkere gaten in de velg
		float r = dot(wiel.xy, wiel.xy);
		if (r > 0.04 && r < 0.27 && COLOR.g > 0.3) {
			float gat = smoothstep(0.1, 0.3, cos(atan(wiel.y, wiel.x) * 5.0));
			ALBEDO *= 1.0 - 0.65 * mix(gat, 0.45, rollen.z);
		}
	}
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}
