shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Plantes et arbres scannés (assets/polyhaven/nature, voir scripts/nature.gd) :
// découpe nette même de loin, vent, lumière qui traverse les feuilles.

uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 teinte = vec3(1.0);
// Feuilles et herbes : découpe et lumière au travers. Écorce : non.
uniform bool feuille = true;
// Amplitude du balancement (m par mètre de haut).
uniform float souple = 0.016;
uniform float seuil = 0.4;
// De combien la découpe regonfle de loin (feuillages serrés : peu, sinon la carte devient un rectangle).
uniform float regonfle = 0.55;
uniform vec3 joueur = vec3(0.0, -100.0, 0.0);
varying float nuance;

void vertex() {
	vec3 origine = MODEL_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float haut = max(p.y - origine.y, 0.0);
	float rafale = sin(origine.x * 0.18 + origine.z * 0.11 - TIME * 1.7) * 0.6 + 0.5;
	// Le tronc et ses feuilles suivent le même balancement.
	p.xz += vec2(1.0, 0.56) * souple * haut * rafale * min(haut, 6.0) * 0.35;
	if (feuille) {
		p += vec3(sin(p.x * 2.3 + TIME * 3.3), sin(p.z * 2.9 + TIME * 4.1) * 0.6, sin(p.y * 2.7 + TIME * 3.7)) * 0.018 * min(haut, 1.2);
		// Les petites plantes s'écartent quand le pirate passe.
		vec3 vers = origine - joueur;
		float pres = (1.0 - smoothstep(0.2, 1.0, length(vers.xz))) * (1.0 - smoothstep(0.8, 1.6, abs(vers.y)));
		p.xz += normalize(vers.xz + 0.001) * pres * 0.5 * min(haut, 0.6);
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	if (feuille) {
		vec3 ciel = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		NORMAL = normalize(mix(normalize(NORMAL), ciel, 0.35));
	}
	nuance = fract(sin(dot(origine.xz, vec2(12.9, 78.2))) * 43.7);
}

void fragment() {
	vec4 t = texture(couleur, UV);
	vec3 c = t.rgb * teinte;
	if (feuille) {
		// De loin, la découpe se vide : on la regonfle selon la taille de texture utilisée.
		vec2 taille = vec2(textureSize(couleur, 0));
		vec2 dx = dFdx(UV * taille);
		vec2 dy = dFdy(UV * taille);
		float niveau = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
		ALPHA = t.a * (1.0 + min(niveau, 5.0) * regonfle);
		ALPHA_SCISSOR_THRESHOLD = seuil;
		c *= mix(vec3(0.84, 0.94, 0.86), vec3(1.12, 1.03, 0.88), nuance);
		BACKLIGHT = c * 0.5;
	}
	ALBEDO = c;
	NORMAL_MAP = texture(relief, UV).rgb;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.82;
	SPECULAR = 0.22;
}
