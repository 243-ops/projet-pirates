shader_type spatial;
// Peau de la Vieille Dormeuse (assets/fabrique/dormeuse.glb, fait par outils/dormeuse.py). Couleur des sommets : rouge creux, vert joints, bleu
// hasard de l'écaille. `respire` (0 à 1) : le cou et la gorge se gonflent. `paupiere` : même peau, sans les couleurs de sommets.
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float respire = 0.0;
uniform bool paupiere = false;
varying vec3 lieu;
varying vec3 debout;

void vertex() {
	if (!paupiere) {
		float gorge = smoothstep(27.0, 36.0, VERTEX.x) * (1.0 - smoothstep(46.0, 53.0, VERTEX.x));
		VERTEX += NORMAL * respire * 0.22 * gorge;
	}
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	debout = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 trois(sampler2D t, vec3 p, vec3 k) {
	return texture(t, p.zy).rgb * k.x + texture(t, p.xz).rgb * k.y + texture(t, p.xy).rgb * k.z;
}

float trois_b(sampler2D t, vec3 p, vec3 k) {
	return texture(t, p.zy).r * k.x + texture(t, p.xz).r * k.y + texture(t, p.xy).r * k.z;
}

vec3 bosses(vec3 p, vec3 k, vec3 n, float force) {
	vec2 a = (texture(relief, p.zy).xy * 2.0 - 1.0) * force;
	vec2 b = (texture(relief, p.xz).xy * 2.0 - 1.0) * force;
	vec2 c = (texture(relief, p.xy).xy * 2.0 - 1.0) * force;
	return normalize(n + vec3(0.0, a.y, a.x) * k.x + vec3(b.x, 0.0, b.y) * k.y + vec3(c.x, c.y, 0.0) * k.z);
}

void fragment() {
	vec3 n = normalize(debout);
	vec3 k = pow(abs(n), vec3(4.0));
	k /= k.x + k.y + k.z;
	float g = trois(grain, lieu * 0.45, k).g;
	float tache = trois_b(bruit, lieu * 0.06, k);
	float menu = trois_b(bruit, lieu * 0.7, k);
	float creux = paupiere ? 0.85 : COLOR.r;
	float joint = paupiere ? 0.35 * smoothstep(0.55, 0.75, menu) : COLOR.g;
	float hasard = paupiere ? 0.4 : COLOR.b;
	// Écailles : gris-olive à brun, chacune la sienne ; entre elles, la peau plus claire, puis sombre au fond.
	vec3 c = mix(vec3(0.085, 0.09, 0.062), vec3(0.2, 0.17, 0.1), hasard * 0.7 + tache * 0.3);
	c = mix(c, vec3(0.27, 0.235, 0.15), smoothstep(0.5, 0.7, tache) * 0.45);
	c *= mix(0.55, 1.35, smoothstep(0.12, 0.5, g));
	c = mix(c, vec3(0.30, 0.255, 0.175) * mix(0.6, 1.1, menu), joint * 0.62);
	c *= mix(0.35, 1.12, smoothstep(0.15, 0.95, creux));
	// Lichens et mousse sur le dessus, algues au ras de l'eau.
	vec3 vert = trois(mousse, lieu * 0.35, k) * vec3(0.52, 0.55, 0.22);
	float prise = smoothstep(0.62, 0.8, n.y * 0.42 + tache * 0.55 + (menu - 0.5) * 0.35) * (paupiere ? 0.0 : 1.0);
	c = mix(c, vert, prise * 0.8);
	c = mix(c, vec3(0.44, 0.42, 0.36), smoothstep(0.66, 0.78, menu * 0.6 + tache * 0.4) * 0.45);
	float bas = 1.0 - smoothstep(0.5, 1.5, lieu.y + (menu - 0.5) * 0.9);
	c = mix(c, vec3(0.035, 0.045, 0.02), bas * 0.75);
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(bosses(lieu * 0.9, k, bosses(lieu * 0.3, k, n, 0.35), 0.55), 0.0)).xyz);
	AO = mix(0.35, 1.0, creux);
	ROUGHNESS = mix(mix(0.78, 0.95, prise), 0.42, bas);
	SPECULAR = 0.4;
}
