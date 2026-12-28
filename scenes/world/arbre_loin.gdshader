shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Arbre vu de loin : trois plans croisés avec sa photo (outils/photographier_arbres.gd).
// INSTANCE_CUSTOM : colonne, ligne dans la planche, nuance.

uniform sampler2D planche : source_color, filter_linear_mipmap;
uniform float pres = 76.0;
uniform vec2 cases = vec2(4.0, 3.0);
varying flat vec2 coin;
varying float nuance;
varying vec3 rondeur;

void vertex() {
	coin = INSTANCE_CUSTOM.xy;
	nuance = INSTANCE_CUSTOM.z;
	// Lumière d'une boule de feuilles, pas d'un plan.
	vec3 r = vec3(VERTEX.x * 1.6, (UV.y < 0.5 ? 0.9 : 0.1), VERTEX.z * 1.6);
	// De près, le vrai modèle prend le relais (scripts/foret_royaume.gd).
	vec3 origine = MODEL_MATRIX[3].xyz;
	if (distance(origine.xz, CAMERA_POSITION_WORLD.xz) < pres) { VERTEX = vec3(0.0, -2.0, 0.0); }
	rondeur = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * r);
}

void fragment() {
	vec2 uv = (coin + clamp(UV, 0.004, 0.996)) / cases;
	vec4 t = texture(planche, uv);
	if (coin.x > 2.5 && coin.y > 1.5) { t.rgb *= vec3(1.75, 1.6, 1.75); }  // rocher de granit clair
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	NORMAL = normalize(rondeur);
	ALBEDO = t.rgb * mix(vec3(0.82, 0.92, 0.86), vec3(1.08, 1.0, 0.88), nuance);
	BACKLIGHT = t.rgb * 0.35;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
