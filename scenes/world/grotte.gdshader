shader_type spatial;
// Roche des grottes et de leurs entrées (outils/grottes.py) : texture projetée sur trois faces, bancs, creux noirs
// (couleur des sommets), sol de terre battue, ruissellement qui brille, veines de minerai, mousse au-dehors.

uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terre_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte = vec3(0.6, 0.585, 0.56);
uniform vec3 banc_teinte = vec3(1.12, 1.0, 0.84);
uniform vec3 sol_teinte = vec3(0.5, 0.44, 0.38);
uniform vec3 mousse : source_color = vec3(0.1, 0.14, 0.03);
uniform float part_mousse = 0.0;
uniform float humide = 0.6;
uniform vec3 veine : source_color = vec3(0.6, 0.35, 0.15);
uniform float part_veine = 0.25;
uniform float glace = 0.0;
varying vec3 lieu;
varying vec3 debout;

void vertex() {
	lieu = VERTEX;
	debout = NORMAL;
}

vec3 trois(sampler2D t, vec3 p, vec3 k) {
	return texture(t, p.zy).rgb * k.x + texture(t, p.xz).rgb * k.y + texture(t, p.xy).rgb * k.z;
}

vec3 bosses(sampler2D t, vec3 p, vec3 k, vec3 n, float force) {
	vec2 a = (texture(t, p.zy).xy * 2.0 - 1.0) * force;
	vec2 b = (texture(t, p.xz).xy * 2.0 - 1.0) * force;
	vec2 c = (texture(t, p.xy).xy * 2.0 - 1.0) * force;
	return normalize(n + vec3(0.0, a.y, a.x) * k.x + vec3(b.x, 0.0, b.y) * k.y + vec3(c.x, c.y, 0.0) * k.z);
}

void fragment() {
	vec3 n = normalize(debout);
	vec3 k = pow(abs(n), vec3(5.0));
	k /= k.x + k.y + k.z;
	vec3 loin = trois(couleur, lieu * 0.11, k);
	vec3 pres = trois(couleur, lieu * 0.46, k);
	float gros = texture(bruit, lieu.xz * 0.045 + lieu.y * 0.07).r;
	float fin = texture(bruit, vec2(lieu.x + lieu.z, lieu.y * 0.35) * 0.19).r;
	vec3 c = mix(loin, pres, 0.55);
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.55);
	c = pow(c, vec3(1.25)) * 1.6 * teinte;
	// Bancs couchés, ondulés.
	float banc = lieu.y * 1.25 + 0.22 * lieu.x - 0.12 * lieu.z + gros * 3.2;
	c *= mix(vec3(0.68, 0.7, 0.74), banc_teinte, 0.5 + 0.5 * sin(banc * 2.1));
	// Veines de minerai : de minces rubans qui accrochent la lumière.
	float ruban = 1.0 - smoothstep(0.0, 0.022, abs(texture(bruit, vec2(lieu.x - lieu.z * 0.7, lieu.y * 1.7) * 0.06).r - 0.5));
	ruban *= smoothstep(0.52, 0.66, texture(bruit, lieu.zx * 0.031 + 0.37).r) * smoothstep(0.35, 0.6, pres.g) * part_veine * (1.0 - k.y);
	// Le sol : terre battue, plus sombre et luisante là où l'eau suinte.
	vec3 t = texture(terre, lieu.xz * 0.36).rgb * 0.6 + texture(terre, lieu.zx * 0.11).rgb * 0.4;
	float sol = smoothstep(0.72, 0.9, n.y + (pres.g - 0.4) * 0.35);
	c = mix(c, pow(t, vec3(1.15)) * 1.5 * sol_teinte, sol * (1.0 - glace * 0.7));
	float eau = humide * smoothstep(0.42, 0.68, mix(fin, gros, sol * 0.8 + 0.1));
	c *= mix(1.0, 0.52, eau * (1.0 - glace));
	vec3 bleu = mix(vec3(0.035, 0.16, 0.26), vec3(0.42, 0.66, 0.78), smoothstep(0.3, 0.75, loin.g * 0.7 + fin * 0.55));
	c = mix(c, bleu, glace * (1.0 - sol * 0.35));
	c = mix(c, vec3(0.8, 0.87, 0.93), glace * sol * 0.55 * smoothstep(0.35, 0.6, gros));
	float vert = part_mousse * smoothstep(0.25, 0.75, n.y + (pres.g - 0.35) * 0.9 + (gros - 0.5));
	c = mix(c, mousse * (0.55 + pres.g * 1.3), vert);
	float creux = COLOR.r;
	ALBEDO = mix(c, veine, ruban * 0.85) * smoothstep(0.0, 0.85, creux);
	NORMAL = normalize((mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * mix(bosses(relief, lieu * 0.46, k, bosses(relief, lieu * 0.11, k, n, 0.8), mix(0.95, 0.45, eau)),
		bosses(terre_relief, lieu * 0.36, vec3(0.0, 1.0, 0.0), n, 0.8 * (1.0 - eau * 0.6)), sol)));
	AO = mix(0.25, 1.0, creux);
	ROUGHNESS = mix(mix(0.93, 0.34, eau), 0.16 + 0.3 * pres.g, glace);
	ROUGHNESS = mix(ROUGHNESS, 0.3, ruban);
	METALLIC = ruban * 0.6;
	SPECULAR = mix(0.35, 0.6, glace);
	// Le jour traverse un peu la glace.
	EMISSION = glace * bleu * 0.05 * creux;
}
