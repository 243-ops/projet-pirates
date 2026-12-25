shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Palmier : la couleur est dans les sommets ; COLOR.a = souplesse (0 tronc, 1 bout de palme).

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying float souple;

void vertex() {
	vec3 origine = MODEL_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float haut = max(p.y - origine.y, 0.0);
	souple = COLOR.a;
	float rafale = sin(origine.x * 0.18 + origine.z * 0.11 - TIME * 1.5) * 0.6 + 0.4;
	p.xz += vec2(0.0042, 0.0024) * haut * haut * rafale;
	float phase = UV2.x * 6.28 + origine.x;
	p.y += (sin(TIME * 1.9 + phase) * 0.13 + rafale * 0.10) * souple * souple;
	p.xz += vec2(sin(TIME * 2.6 + phase), cos(TIME * 2.2 + phase)) * 0.06 * souple;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}

void fragment() {
	float grain = texture(bruit, UV).r;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float feuille = step(0.01, souple);
	ALBEDO = COLOR.rgb * mix(0.62 + 0.76 * grain, 0.92 + 0.16 * grain, feuille);
	BACKLIGHT = COLOR.rgb * 0.55 * feuille;
	ROUGHNESS = mix(0.95, 0.42, feuille);
	SPECULAR = mix(0.1, 0.4, feuille);
}
