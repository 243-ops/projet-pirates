shader_type spatial;
// Pitons du Haut-Perchoir (scripts/pitons.gd) : pierre pâle en grands lits, coulures sombres sous les corniches, mousse au pied et sur les
// replats, pré ras au sommet.
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vert : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vert_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pre_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 monde;
varying vec3 normale;

float clair(vec3 c) {
	return dot(c, vec3(0.3, 0.55, 0.15));
}

vec3 trois(sampler2D s, vec3 q, vec3 p) {
	return texture(s, q.zy).rgb * p.x + texture(s, q.xz).rgb * p.y + texture(s, q.xy).rgb * p.z;
}

vec3 trois_n(sampler2D s, vec3 q, vec3 p) {
	return texture(s, q.zy).rgb * p.x + texture(s, q.xz).rgb * p.y + texture(s, q.xy).rgb * p.z;
}

vec3 trois_b(sampler2D s, vec3 q, vec3 p) {
	return texture(s, q.zy).rgb * p.x + texture(s, q.xz).rgb * p.y + texture(s, q.xy).rgb * p.z;
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize(vec3(normale.z, 0.0, -normale.x) + vec3(0.001, 0.0, 0.0));
	BINORMAL = cross(normale, TANGENT);
}

void fragment() {
	vec3 p = pow(max(abs(normale), vec3(0.0001)), vec3(5.0));
	p /= p.x + p.y + p.z;
	float grand = trois_b(bruit, monde * vec3(0.05, 0.035, 0.05), p).r;
	float fin = trois_b(bruit, monde * 0.31, p).r;
	float g = clair(trois(roche, monde * vec3(0.16, 0.16, 0.16), p));
	float h = clair(trois(grain, monde * vec3(0.42, 0.55, 0.42), p));
	// Lits : crème, gris perle, une bande rousse par endroits.
	float y = monde.y + 1.4 * grand + 0.05 * monde.x;
	float lit = texture(bruit, vec2(y * 0.045, 0.37)).r;
	vec3 teinte = mix(vec3(0.31, 0.3, 0.275), vec3(0.56, 0.5, 0.405), smoothstep(0.34, 0.62, lit));
	teinte = mix(teinte, vec3(0.47, 0.33, 0.23), smoothstep(0.62, 0.72, texture(bruit, vec2(y * 0.021, 0.81)).r) * 0.7);
	vec3 c = teinte * (0.42 + 0.95 * g) * (0.66 + 0.62 * h);
	// Coulures : l'eau descend tout droit.
	float cote = dot(monde.xz, normalize(vec2(normale.z, -normale.x) + vec2(0.0001)));
	float coule = texture(bruit, vec2(cote * 0.13, monde.y * 0.012)).r * 0.6 + texture(bruit, vec2(cote * 0.47, monde.y * 0.02 + 0.3)).r * 0.4;
	c *= mix(1.0, 0.45, smoothstep(0.5, 0.68, coule) * (1.0 - p.y));
	float plat = smoothstep(0.5, 0.78, normale.y + (fin - 0.45) * 0.55);
	// Mousse : au pied, sur les replats, à l'ombre.
	float mousse = max(plat, (1.0 - smoothstep(0.5, 6.5, monde.y + (fin - 0.45) * 7.0)) * 0.75);
	mousse = max(mousse, smoothstep(0.48, 0.64, grand + 0.12 * normale.z) * 0.75);
	vec3 mv = trois(vert, monde * 0.36, p) * vec3(0.78, 0.86, 0.5);
	c = mix(c, mv, clamp(mousse * (0.55 + 0.9 * fin), 0.0, 1.0));
	// Sommet : pré ras, usé par endroits jusqu'à la terre.
	float dessus = smoothstep(0.82, 0.95, normale.y + (fin - 0.45) * 0.2) * step(5.0, monde.y);
	vec3 pr = mix(texture(pre, monde.xz * 0.33).rgb, texture(pre, monde.zx * 0.19 + 0.4).rgb, smoothstep(0.35, 0.6, grand));
	pr *= mix(vec3(0.62, 0.68, 0.46), vec3(0.48, 0.72, 0.32), smoothstep(0.36, 0.56, texture(bruit, monde.xz * 0.06).r));
	c = mix(c, pr, dessus);
	ALBEDO = min(c, vec3(0.85));
	vec3 rel = trois_n(roche_relief, monde * 0.16, p);
	rel = mix(rel, trois_n(grain_relief, monde * vec3(0.42, 0.55, 0.42), p), 0.4);
	rel = mix(rel, trois_n(vert_relief, monde * 0.36, p), mousse * 0.6);
	NORMAL_MAP = mix(rel, texture(pre_relief, monde.xz * 0.33).rgb, dessus);
	NORMAL_MAP_DEPTH = mix(2.0, 0.8, dessus);
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;
	AO = mix(0.6, 1.0, smoothstep(-0.5, 5.0, monde.y));
}
