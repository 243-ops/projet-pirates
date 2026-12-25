shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Feuilles des arbres, buissons et fleurs : vent (rafales + frémissement) et lumière au travers.

uniform vec4 couleur : source_color = vec4(1.0);
uniform sampler2D motif : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool decoupe = true;
varying float nuance;

void vertex() {
	vec3 origine = MODEL_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float haut = max(p.y - origine.y, 0.0);
	float rafale = sin(origine.x * 0.18 + origine.z * 0.11 - TIME * 1.7) * 0.6 + 0.5;
	p.xz += vec2(0.016, 0.009) * haut * rafale * min(haut, 6.0) * 0.6;
	p += vec3(sin(p.x * 2.3 + TIME * 3.3), sin(p.z * 2.9 + TIME * 4.1) * 0.6, sin(p.y * 2.7 + TIME * 3.7)) * 0.022 * min(haut, 1.5);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	// Lumière plus douce : les feuilles regardent un peu vers le ciel.
	vec3 ciel = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(normalize(NORMAL), ciel, 0.4));
	nuance = sin(origine.x * 1.7 + origine.z * 2.3) * 0.5 + 0.5;
}

void fragment() {
	vec4 t = texture(motif, UV) * couleur;
	if (decoupe) {
		ALPHA = t.a;
		ALPHA_SCISSOR_THRESHOLD = 0.45;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = t.rgb * mix(vec3(0.82, 0.92, 0.86), vec3(1.08, 1.0, 0.88), nuance);
	BACKLIGHT = t.rgb * 0.45;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
}
