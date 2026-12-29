shader_type spatial;
// Pierre des quais : pavés ou blocs posés d'après la position dans le monde, flaques, bas des murs mouillé et couvert d'algues.
render_mode diffuse_burley;
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float echelle = 0.4;
uniform float flaques = 0.0;
uniform float gris = 0.0; // part de couleur perdue
varying vec3 lieu;
varying vec2 pose;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Taches douces (creux du sol où l'eau reste).
float taches(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Repère de la texture : à plat sur le dessus, debout sur les côtés.
	if (abs(NORMAL.y) > 0.6) {
		pose = lieu.xz;
		TANGENT = vec3(1.0, 0.0, 0.0);
		BINORMAL = vec3(0.0, 0.0, -1.0);
	} else if (abs(NORMAL.x) > abs(NORMAL.z)) {
		pose = vec2(lieu.z, -lieu.y);
		TANGENT = vec3(0.0, 0.0, 1.0);
		BINORMAL = vec3(0.0, 1.0, 0.0);
	} else {
		pose = vec2(lieu.x, -lieu.y);
		TANGENT = vec3(1.0, 0.0, 0.0);
		BINORMAL = vec3(0.0, 1.0, 0.0);
	}
}

void fragment() {
	vec2 uv = pose * echelle;
	vec3 c = texture(couleur, uv).rgb;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))), gris) * teinte;
	float grand = texture(couleur, pose * 0.043).g;
	float moyen = texture(couleur, pose * 0.17 + 0.37).g;
	c *= 0.8 + 0.5 * grand;
	float humide = 1.0 - smoothstep(0.35, 0.75, lieu.y + (moyen - 0.4) * 0.5);
	float algue = 1.0 - smoothstep(0.0, 0.4, lieu.y + (moyen - 0.4) * 0.9);
	float eau = flaques * smoothstep(0.6, 0.72, taches(pose * 0.45) * 0.72 + taches(pose * 1.7) * 0.28 + (0.3 - c.g) * 0.25);
	c = mix(c, vec3(0.05, 0.085, 0.025) * (0.6 + moyen), algue * 0.8);
	c *= 1.0 - 0.45 * max(humide, eau);
	ALBEDO = c;
	NORMAL_MAP = texture(relief, uv).rgb;
	NORMAL_MAP_DEPTH = mix(1.3, 0.35, eau);
	ROUGHNESS = mix(mix(0.93, 0.5, humide), 0.14, eau);
	SPECULAR = 0.4;
}
