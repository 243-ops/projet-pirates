shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Feuilles des arbres, buissons et fleurs : vent (rafales + frémissement) et lumière au travers.

uniform vec4 couleur : source_color = vec4(1.0);
uniform sampler2D motif : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool decoupe = true;
// Neige posée sur les branches (0 à 1).
uniform float neige = 0.0;
// Couleur de remplacement (alpha = force) : garde seulement les ombres du dessin.
uniform vec4 repeint : source_color = vec4(0.0);
varying float nuance;
varying float ciel_vu;

void vertex() {
	vec3 origine = MODEL_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float haut = max(p.y - origine.y, 0.0);
	float rafale = sin(origine.x * 0.18 + origine.z * 0.11 - TIME * 1.7) * 0.6 + 0.5;
	p.xz += vec2(0.016, 0.009) * haut * rafale * min(haut, 6.0) * 0.6;
	p += vec3(sin(p.x * 2.3 + TIME * 3.3), sin(p.z * 2.9 + TIME * 4.1) * 0.6, sin(p.y * 2.7 + TIME * 3.7)) * 0.022 * min(haut, 1.5);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	ciel_vu = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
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
	ALBEDO = mix(ALBEDO, repeint.rgb * (0.35 + 1.5 * dot(ALBEDO, vec3(0.45, 0.4, 0.15))), repeint.a);
	if (neige > 0.0) {
		ALBEDO = mix(ALBEDO * 0.7, vec3(0.86, 0.92, 1.0), smoothstep(0.0, 0.45, abs(ciel_vu)) * neige);
	}
	BACKLIGHT = t.rgb * 0.45;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
}
