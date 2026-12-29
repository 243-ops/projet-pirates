shader_type spatial;
// Sol sculpté de Braisebec (scripts/relief.gd) : sable noir, cendre, scories, rares herbes, falaises aux couches de cendre et de lave
// oxydée, soufre sur les lèvres du cratère. COLOR.r = lave, COLOR.g = creux (sombre) ou crête (clair).
// Plan vu de dessus (outils/masque_braisebec.py) : rouge = sentier, vert = herbes et mousses, bleu = scories et terre brûlée.
uniform sampler2D sable : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sable_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brule : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brule_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D boue : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D boue_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pierre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plan : filter_linear, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float cote_plan = 104.0;
uniform vec2 centre;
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

float clair(vec3 c) {
	return dot(c, vec3(0.3, 0.55, 0.15));
}

void fragment() {
	vec3 m = texture(plan, local.xz / cote_plan + 0.5).rgb;
	vec2 u = monde.xz;
	vec2 v = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * u;
	float grand = texture(bruit, u * 0.031).r;
	float grain = texture(bruit, u * 0.21).r;
	float k = smoothstep(0.35, 0.6, grand);
	vec2 du_centre = local.xz - centre;
	float loin = length(du_centre);

	// Sable noir de la grève, à peine brillant.
	float s = clair(mix(texture(sable, u * 0.17).rgb, texture(sable, v * 0.11).rgb, k));
	vec3 c = mix(vec3(0.105, 0.1, 0.102), vec3(0.2, 0.185, 0.175), grand) * (s * 2.6);
	vec3 rel = texture(sable_relief, u * 0.17).rgb;
	float force = 0.9;
	float r = 0.86;

	// Cendre grise du plateau, scories rousses autour du volcan.
	vec3 b1 = mix(texture(brule, u * 0.27).rgb, texture(brule, v * 0.16).rgb, k);
	float cendre = smoothstep(0.75, 1.15, monde.y + (grain - 0.45) * 0.5);
	c = mix(c, clair(b1) * mix(vec3(0.62, 0.59, 0.57), vec3(1.05, 0.98, 0.92), grand), cendre);
	rel = mix(rel, texture(brule_relief, u * 0.27).rgb, cendre);
	force = mix(force, 1.5, cendre);
	float ks = smoothstep(0.3, 0.7, m.b + (clair(b1) - 0.2) * 0.8 + (grain - 0.45) * 0.4);
	c = mix(c, clair(b1) * mix(vec3(0.5, 0.45, 0.44), vec3(1.0, 0.55, 0.4), smoothstep(0.4, 0.68, texture(bruit, u * 0.073 + 0.3).r)), ks);

	// Premières herbes et mousses, en plaques.
	vec3 vert = mix(texture(mousse, u * 0.33).rgb, texture(mousse, v * 0.19).rgb, k);
	float km = smoothstep(0.5, 0.75, m.g + (vert.g - 0.38) * 0.9 + (grain - 0.45) * 0.6);
	c = mix(c, vert * vec3(0.55, 0.56, 0.24), km * 0.85);
	rel = mix(rel, texture(mousse_relief, u * 0.33).rgb, km);

	// Sentiers de cendre tassée.
	vec3 b = mix(texture(boue, u * 0.24).rgb, texture(boue, v * 0.13).rgb, 0.4);
	float kt = smoothstep(0.35, 0.7, m.r + (b.g - 0.3) * 0.9);
	c = mix(c, clair(b) * vec3(1.0, 0.92, 0.84), kt);
	rel = mix(rel, texture(boue_relief, u * 0.24).rgb, kt);

	// Falaises et flancs : roche fendue, couches de cendre et de lave oxydée, éboulis noirs qui coulent dans la pente.
	vec3 poids = pow(abs(normale), vec3(5.0));
	poids /= poids.x + poids.y + poids.z;
	vec3 q = monde * vec3(1.0, -1.0, 1.0);
	float p1 = clair(trois(roche, q * 0.19, poids));
	float p2 = clair(trois(pierre, q * 0.07 + 0.3, poids));
	vec3 rr = trois(roche_relief, q * 0.19, poids);
	float rayon = atan(du_centre.y, du_centre.x) * 9.0;
	float lit = monde.y * 0.055 + 0.05 * texture(bruit, vec2(rayon * 0.05, 0.3)).r + 0.012 * p1;
	float couche = texture(bruit, vec2(0.37, lit)).r;
	float fine = texture(bruit, vec2(0.71, lit * 4.3)).r;
	vec3 teinte = mix(vec3(0.42, 0.4, 0.4), vec3(0.9, 0.42, 0.28), smoothstep(0.5, 0.6, couche));
	teinte = mix(teinte, vec3(1.05, 0.88, 0.68), smoothstep(0.56, 0.66, fine) * 0.55);
	vec3 falaise = teinte * p1 * (0.3 + 1.7 * p2) * 0.95;
	float coule = texture(bruit, vec2(rayon * 0.11, loin * 0.011)).r * 0.65 + texture(bruit, vec2(rayon * 0.37, loin * 0.03)).r * 0.35;
	float eboulis = smoothstep(0.42, 0.56, coule + (normale.y - 0.68) * 0.5);
	falaise = mix(falaise, clair(trois(brule, q * 0.23, poids)) * mix(vec3(0.42, 0.39, 0.385), vec3(0.62, 0.42, 0.34), smoothstep(0.55, 0.7, coule)), eboulis * 0.9);
	float raide = 1.0 - smoothstep(0.74, 0.9, normale.y + (grain - 0.45) * 0.3 + (rr.y - 0.5) * 0.4);
	c = mix(c, falaise, raide);
	rel = mix(rel, rr, raide);
	force = mix(force, mix(1.9, 1.2, eboulis), raide);

	// Soufre et cendre blanchie sur les lèvres du cratère.
	float levre = (1.0 - smoothstep(8.5, 13.5, loin + (grand - 0.45) * 7.0)) * smoothstep(17.0, 21.0, monde.y);
	float croute = levre * smoothstep(0.4, 0.62, texture(bruit, u * 0.13).r + (p1 - 0.3) * 0.5);
	c = mix(c, mix(vec3(0.42, 0.36, 0.3), vec3(0.62, 0.5, 0.13), smoothstep(0.45, 0.7, grain)) * (0.5 + 1.5 * p1), croute * 0.8);

	c *= mix(0.5, 1.25, COLOR.g);
	float mouille = 1.0 - smoothstep(0.10, 0.6, monde.y + (grain - 0.45) * 0.3);
	c *= mix(1.0, 0.5, mouille);
	r = mix(r, 0.3, mouille);

	// Lave : plaques de croûte qui dérivent sur un cœur brûlant, bords refroidis en bourrelets noirs.
	float lave = COLOR.r;
	vec3 lueur = vec3(0.0);
	if (lave > 0.02) {
		vec2 d = vec2(rayon * 0.16, loin * 0.1 - TIME * 0.012);
		float n = texture(bruit, d).r * 0.6 + texture(bruit, d * vec2(2.7, 2.1) + 0.4).r * 0.4;
		float fente = 1.0 - smoothstep(0.0, 0.055, abs(n - 0.47));
		float coeur = smoothstep(0.45, 0.85, lave + (n - 0.47) * 0.6);
		float chaud = coeur * max(fente, 1.0 - smoothstep(0.32, 0.43, n));
		c = mix(c, vec3(0.032, 0.028, 0.028) * (0.6 + 2.0 * p1), smoothstep(0.08, 0.45, lave));
		lueur = mix(vec3(0.7, 0.045, 0.0), vec3(1.0, 0.4, 0.05), chaud * chaud) * chaud * 5.0;
		lueur += vec3(0.5, 0.05, 0.005) * coeur * 0.35;
		r = mix(r, 0.55, coeur);
	}
	ALBEDO = c;
	EMISSION = lueur;
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = force;
	ROUGHNESS = r;
	SPECULAR = 0.35;
	AO = mix(0.5, 1.0, smoothstep(0.1, 0.5, COLOR.g));
}
