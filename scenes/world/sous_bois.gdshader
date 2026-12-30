shader_type spatial;
// Sol sculpté de Mycélia (scripts/relief.gd) : sable gris, terre noire, mousse, litière, sentiers de boue, falaises couvertes de lichens.
// Plan vu de dessus (outils/masque_mycelia.py) : rouge = sentier, vert = mousse, bleu = terre noire et litière sous les géants.
uniform sampler2D sable : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sable_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D humus : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D humus_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D boue : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D boue_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pierre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plan : filter_linear, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float cote_plan = 92.0;
uniform float gris = 0.0;  // 1 = roche et sentiers sans couleur, tirant vers le bleu (Caillou-du-Phare)
varying vec3 monde;
varying vec3 local;
varying vec3 normale;

void vertex() {
	local = VERTEX;
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

vec3 trois(sampler2D s, vec3 q, vec3 p) {
	return texture(s, q.zy).rgb * p.x + texture(s, q.xz).rgb * p.y + texture(s, q.xy).rgb * p.z;
}

vec3 griser(vec3 c) {
	return mix(c, vec3(0.94, 1.02, 1.08) * dot(c, vec3(0.42, 0.42, 0.16)), gris);
}

void fragment() {
	vec3 m = texture(plan, local.xz / cote_plan + 0.5).rgb;
	vec2 u = monde.xz;
	vec2 v = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * u;
	float grand = texture(bruit, u * 0.031).r;
	float grain = texture(bruit, u * 0.21).r;
	float k = smoothstep(0.35, 0.6, grand);
	vec3 c = mix(texture(sable, u * 0.17).rgb, texture(sable, v * 0.11).rgb, k) * vec3(1.35, 1.24, 1.12);
	vec3 rel = texture(sable_relief, u * 0.17).rgb;
	float force = 1.0;
	float r = 0.92;

	c = griser(c) * (1.0 - 0.45 * gris);
	// La terre noire couvre tout le plateau ; la mousse s'y étend.
	vec3 h = mix(texture(humus, u * 0.29).rgb, texture(humus, v * 0.17).rgb, k);
	float terre = smoothstep(0.35, 0.65, max(m.b, m.g) + (h.g * 2.0 - 0.3) * 0.5 + (grain - 0.45) * 0.4);
	c = mix(c, h * vec3(1.75, 1.6, 1.35), terre);
	rel = mix(rel, texture(humus_relief, u * 0.29).rgb, terre);
	vec3 vert = mix(texture(mousse, u * 0.33).rgb, texture(mousse, v * 0.19).rgb, k);
	float km = smoothstep(0.42, 0.66, m.g + (vert.g - 0.38) * 0.9 + (grain - 0.45) * 0.5);
	vec3 tapis = vert * mix(vec3(0.42, 0.52, 0.2), vec3(0.62, 0.62, 0.25), smoothstep(0.3, 0.65, texture(bruit, u * 0.057).r));
	c = mix(c, tapis, km);
	rel = mix(rel, texture(mousse_relief, u * 0.33).rgb, km);
	force = mix(force, 1.7, max(km, terre));
	// Sentiers : boue tassée, flaques luisantes.
	vec3 b = mix(texture(boue, u * 0.24).rgb, texture(boue, v * 0.13).rgb, 0.4);
	b = griser(b);
	float ks = smoothstep(0.35, 0.7, m.r + (b.g - 0.3) * 0.9);
	c = mix(c, b * vec3(1.05, 0.9, 0.74), ks);
	rel = mix(rel, texture(boue_relief, u * 0.24).rgb, ks);
	float flaque = ks * smoothstep(0.76, 0.88, texture(bruit, u * 0.11 + 0.4).r * 0.8 + (0.5 - b.g) * 0.35) * smoothstep(0.75, 0.95, m.r);
	c *= 1.0 - 0.45 * flaque;
	r = mix(r, 0.3, flaque);
	force *= 1.0 - 0.6 * flaque;

	// Falaises : roche fendue, lichens, coulures sombres, mousse sur chaque replat.
	vec3 poids = pow(abs(normale), vec3(5.0));
	poids /= poids.x + poids.y + poids.z;
	vec3 q = monde * vec3(1.0, -1.0, 1.0);
	vec3 p1 = trois(roche, q * 0.21, poids);
	p1 = griser(p1) * (1.0 - 0.4 * gris);
	vec3 p2 = trois(pierre, q * 0.075 + 0.3, poids);
	vec3 falaise = p1 * (0.35 + 1.5 * vec3(dot(p2, vec3(0.34)))) * vec3(1.02, 0.98, 0.9);
	float coulure = texture(bruit, vec2((u.x + u.y) * 0.13, monde.y * 0.018)).r;
	falaise *= mix(0.5, 1.15, smoothstep(0.25, 0.6, coulure));
	vec3 rr = trois(roche_relief, q * 0.21, poids);
	float raide = 1.0 - smoothstep(0.62, 0.82, normale.y + (grain - 0.45) * 0.45 + (rr.y - 0.5) * 0.5);
	float prise = smoothstep(0.5, 0.64, coulure * 0.35 + grain * 0.45 + normale.y * 0.34);
	vec3 pendue = trois(mousse, q * 0.36, poids) * vec3(0.42, 0.52, 0.2);
	falaise = mix(falaise, pendue, prise * 0.85);
	c = mix(c, falaise, raide);
	rel = mix(rel, rr, raide);
	force = mix(force, 1.9, raide);

	c *= mix(0.5, 1.22, COLOR.g);
	float mouille = 1.0 - smoothstep(0.10, 0.6, monde.y + (grain - 0.45) * 0.3);
	c *= mix(1.0, 0.52, mouille);
	r = mix(r, 0.36, mouille);
	ALBEDO = c;
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = force;
	ROUGHNESS = r;
	SPECULAR = 0.35;
	AO = mix(0.5, 1.0, smoothstep(0.1, 0.5, COLOR.g));
}
