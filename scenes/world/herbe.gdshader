shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Brins d'herbe : dégradé du pied à la pointe, vent, et ils s'écartent quand le pirate passe.

uniform vec3 pied : source_color = vec3(0.13, 0.24, 0.07);
uniform vec3 pointe : source_color = vec3(0.52, 0.68, 0.24);
uniform vec3 joueur = vec3(0.0, -100.0, 0.0);
varying float haut;
varying float nuance;

void vertex() {
	vec3 origine = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	haut = UV.y;
	nuance = sin(origine.x * 0.21 + 1.1 * sin(origine.z * 0.17)) * 0.5 + 0.5;
	float rafale = sin(origine.x * 0.18 + origine.z * 0.11 - TIME * 1.7) * 0.6 + sin(origine.x * 0.9 + origine.z * 1.3 + TIME * 3.1) * 0.25;
	vec3 decalage = vec3(0.16, 0.0, 0.09) * (rafale + 0.5) * haut * haut;
	vec3 vers = origine - joueur;
	float pres = (1.0 - smoothstep(0.2, 1.1, length(vers.xz))) * (1.0 - smoothstep(0.8, 1.6, abs(vers.y)));
	decalage += vec3(normalize(vers.xz + 0.001).x, -0.5, normalize(vers.xz + 0.001).y) * pres * 0.4 * haut;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + decalage;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = normalize(vec3(NORMAL.x * 0.3, 1.0, NORMAL.z * 0.3));
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + NORMAL * 0.4);
	ALBEDO = mix(pied, pointe * mix(vec3(0.78, 0.95, 0.8), vec3(1.15, 1.03, 0.85), nuance), haut);
	BACKLIGHT = pointe * 0.35 * haut;
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}
