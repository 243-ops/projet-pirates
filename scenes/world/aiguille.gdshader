shader_type spatial;
// Roche de l'aiguille du Récif (modèle sans dépliage, fait par outils/aiguille.py) : texture projetée sur trois faces,
// bancs de couleur, creux sombres (couleur des sommets), fientes blanches sur les corniches, algues et sel en bas.

uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 teinte = vec3(0.6, 0.585, 0.56);
varying vec3 lieu;
varying vec3 debout;

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	debout = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 trois(sampler2D t, vec3 p, vec3 k) {
	return texture(t, p.zy).rgb * k.x + texture(t, p.xz).rgb * k.y + texture(t, p.xy).rgb * k.z;
}

// Relief des trois faces, remis dans le repère du monde.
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
	vec3 loin = trois(couleur, lieu * 0.085, k);
	vec3 pres = trois(couleur, lieu * 0.42, k);
	vec3 c = mix(loin, pres, 0.55);
	// Contraste de la pierre, puis coulures sombres de pluie.
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.6);
	c = pow(c, vec3(1.3)) * 1.55 * teinte;
	c *= mix(0.72, 1.0, smoothstep(0.35, 0.65, texture(couleur, vec2(lieu.x - lieu.z, lieu.y * 0.3) * 0.07).r));
	// Bancs : ocre, gris, brun, selon la hauteur (même pente que dans la sculpture).
	float banc = lieu.y + 0.3 * lieu.x - 0.16 * lieu.z + loin.g * 1.2;
	float b1 = 0.5 + 0.5 * sin(banc * 1.9);
	float b2 = 0.5 + 0.5 * sin(banc * 0.63 + 1.4);
	c *= mix(vec3(0.62, 0.62, 0.64), vec3(1.12, 1.0, 0.84), b1 * 0.6 + b2 * 0.4);
	float creux = COLOR.r;
	c *= mix(0.32, 1.12, smoothstep(0.1, 0.95, creux));
	// Lichen orangé et mousse sèche sur les faces abritées.
	float tache = texture(couleur, lieu.xz * 0.05 + lieu.y * 0.03).r;
	c = mix(c, vec3(0.30, 0.24, 0.08), smoothstep(0.52, 0.72, tache + n.y * 0.12 - n.x * 0.1) * 0.35);
	// Fientes : sur les corniches du haut, avec des coulures en dessous.
	float coulure = texture(couleur, vec2(lieu.x + lieu.z, lieu.y * 0.3) * 0.16).g;
	float blanc = smoothstep(0.45, 0.85, n.y + (pres.g - 0.5) * 0.5) + smoothstep(0.56, 0.72, coulure) * 0.55 * smoothstep(-0.2, 0.4, n.y);
	blanc *= smoothstep(4.0, 11.0, lieu.y) * creux;
	c = mix(c, vec3(0.78, 0.76, 0.7), clamp(blanc, 0.0, 1.0) * 0.75);
	// Pied : pierre assombrie par les embruns.
	float bas = 1.0 - smoothstep(1.0, 2.6, lieu.y + pres.g);
	c = mix(c, c * vec3(0.55, 0.56, 0.5), bas * 0.8);
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(bosses(lieu * 0.42, k, bosses(lieu * 0.085, k, n, 0.7), 0.8), 0.0)).xyz);
	AO = mix(0.35, 1.0, creux);
	ROUGHNESS = mix(0.95, 0.7, bas);
	SPECULAR = 0.3;
}
