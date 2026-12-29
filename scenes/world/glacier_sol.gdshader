shader_type spatial;
// Sol sculpté de Dent-de-Givre (scripts/relief.gd) : grève de galets gris, neige soufflée et ridée par le vent, neige maigre, sentes
// piétinées, parois de roche noire où la neige tient sur les vires et la glace bleue coule dans les creux.
// COLOR.g = creux (sombre) ou crête (clair). Plan vu de dessus (outils/masque_givre.py) : rouge = piétiné, vert = profond, bleu = maigre.
uniform sampler2D greve : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D greve_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D neige : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D neige_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pas : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pas_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D maigre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D maigre_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pierre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plan : filter_linear, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float cote_plan = 92.0;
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

float ride(vec2 u) {
	// Sastrugi : longues rides couchées par le vent d'ouest.
	return texture(bruit, vec2(u.x * 0.045 + u.y * 0.02, u.y * 0.3 - u.x * 0.09)).r * 0.65 + texture(bruit, vec2(u.x * 0.12, u.y * 0.75 - u.x * 0.2)).r * 0.35;
}

void fragment() {
	vec3 m = texture(plan, local.xz / cote_plan + 0.5).rgb;
	vec2 u = monde.xz;
	vec2 v = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * u;
	float grand = texture(bruit, u * 0.031).r;
	float grain = texture(bruit, u * 0.21).r;
	float k = smoothstep(0.35, 0.6, grand);

	// Grève de galets gris, verglacée.
	vec3 g = mix(texture(greve, u * 0.24).rgb, texture(greve, v * 0.15).rgb, k);
	vec3 c = mix(vec3(clair(g)), g, 0.25) * mix(vec3(0.5, 0.55, 0.62), vec3(0.85, 0.9, 0.98), grand);
	vec3 rel = texture(greve_relief, u * 0.24).rgb;
	float force = 1.6;
	float r = 0.8;
	float blanc = 0.0;

	// Neige soufflée.
	float n = clair(mix(texture(neige, u * 0.22).rgb, texture(neige, v * 0.13).rgb, k));
	float r0 = ride(u);
	float creux = r0 - 0.5;
	vec3 neuve = vec3(0.80, 0.85, 0.92) * (0.62 + 0.85 * n) * (1.0 + creux * 0.28);
	vec2 pente_ride = vec2(ride(u + vec2(0.12, 0.0)) - r0, ride(u + vec2(0.0, 0.12)) - r0) * 2.6;
	vec3 rel_neige = texture(neige_relief, u * 0.22).rgb + vec3(-pente_ride.x, pente_ride.y, 0.0);
	float kn = smoothstep(0.42, 0.62, monde.y + (grain - 0.45) * 0.9 + (clair(g) - 0.35) * -0.35);

	// Neige maigre : l'herbe rase et les cailloux percent.
	vec3 mg = mix(texture(maigre, u * 0.26).rgb, texture(maigre, v * 0.17).rgb, k);
	float km = smoothstep(0.3, 0.65, m.b + (grain - 0.45) * 0.7);
	float perce = km * (1.0 - smoothstep(0.32, 0.55, clair(mg) + (grand - 0.45) * 0.5));
	neuve = mix(neuve, mix(mg, vec3(clair(mg)), 0.3) * vec3(0.92, 0.95, 1.02), max(perce, km * 0.35));
	rel_neige = mix(rel_neige, texture(maigre_relief, u * 0.26).rgb, km * 0.8);

	// Sentes : neige tassée, grisée, pleine de pas.
	vec3 ps = texture(pas, u * 0.3).rgb;
	float kt = smoothstep(0.3, 0.6, m.r + (grain - 0.45) * 0.3);
	neuve = mix(neuve, vec3(0.70, 0.74, 0.80) * (0.35 + 0.95 * clair(ps)), kt);
	rel_neige = mix(rel_neige, texture(pas_relief, u * 0.3).rgb, kt);

	c = mix(c, neuve, kn);
	rel = mix(rel, rel_neige, kn);
	force = mix(force, mix(0.9, 1.7, max(kt, km * 0.7)), kn);
	r = mix(r, 0.72, kn);
	blanc = kn * (1.0 - perce) * (1.0 - kt * 0.6);

	// Parois : roche sombre fendue, en bancs.
	vec3 poids = pow(abs(normale), vec3(5.0));
	poids /= poids.x + poids.y + poids.z;
	vec3 q = monde * vec3(1.0, -1.0, 1.0);
	float p1 = clair(trois(roche, q * 0.17, poids));
	float p2 = clair(trois(pierre, q * 0.06 + 0.3, poids));
	vec3 rr = trois(roche_relief, q * 0.17, poids);
	float banc = texture(bruit, vec2(0.37, monde.y * 0.05 + 0.004 * (monde.x - monde.z))).r + (p2 - 0.4) * 0.25;
	vec3 falaise = mix(vec3(0.34, 0.37, 0.43), vec3(0.62, 0.62, 0.64), smoothstep(0.42, 0.6, banc)) * p1 * (0.35 + 1.7 * p2);
	falaise *= mix(0.55, 1.25, COLOR.g);
	float dressee = texture(bruit, vec2((monde.x + monde.z) * 0.09, monde.y * 0.013)).r * 0.6 + texture(bruit, vec2((monde.x - monde.z) * 0.23, monde.y * 0.03)).r * 0.4;
	// Glace vive dans les couloirs : elle coule droit, bleue et luisante.
	float glace = smoothstep(0.48, 0.6, dressee + (0.42 - COLOR.g) * 0.28 + (p1 - 0.35) * 0.18) * (1.0 - smoothstep(0.78, 0.9, normale.y));
	float nappe = texture(bruit, vec2((monde.x + monde.z) * 0.4, monde.y * 0.05)).r;
	vec3 bleue = mix(vec3(0.16, 0.36, 0.5), vec3(0.66, 0.83, 0.92), smoothstep(0.3, 0.65, nappe));
	falaise = mix(falaise, bleue, glace * 0.88);
	float raide = 1.0 - smoothstep(0.66, 0.84, normale.y + (grain - 0.45) * 0.3 + (rr.y - 0.5) * 0.5);
	// La neige tient sur les vires, plus haut elle plâtre tout.
	float vire = smoothstep(0.6, 0.76, normale.y * 0.75 + rr.y * 0.42 + (texture(bruit, vec2((monde.x + monde.z) * 0.16, monde.y * 0.3)).r - 0.45) * 0.4 + (p1 - 0.35) * 0.45 + smoothstep(8.0, 44.0, monde.y) * 0.16 - glace * 0.12);
	falaise = mix(falaise, vec3(0.80, 0.86, 0.94), vire);
	float kr = raide * smoothstep(0.7, 1.4, monde.y);
	c = mix(c, falaise, kr);
	rel = mix(rel, mix(rr, vec3(0.5, 0.5, 1.0), max(glace * 0.6, vire * 0.5)), kr);
	force = mix(force, 1.9, kr);
	r = mix(r, mix(mix(0.8, 0.14, glace), 0.75, vire), kr);
	blanc = mix(blanc, vire, kr);

	c *= mix(vec3(0.68, 0.76, 0.9), vec3(1.04), smoothstep(0.1, 0.55, COLOR.g));
	float mouille = 1.0 - smoothstep(0.08, 0.42, monde.y + (grain - 0.45) * 0.3);
	c *= mix(1.0, 0.5, mouille);
	r = mix(r, 0.22, mouille);

	// Cristaux qui étincellent quand on bouge.
	float loin = length(VERTEX);
	if (loin < 16.0 && blanc > 0.1) {
		vec2 cel = floor(u * 38.0);
		vec2 h = fract(sin(vec2(dot(cel, vec2(12.7, 311.1)), dot(cel, vec2(269.5, 183.3)))) * 43758.5);
		vec3 oeil = normalize(CAMERA_POSITION_WORLD - monde);
		float eclat = smoothstep(0.992, 1.0, dot(normalize(vec3(h.x - 0.5, 0.45, h.y - 0.5)), normalize(oeil + vec3(0.2, 0.7, 0.1))));
		float rond = smoothstep(0.32, 0.1, length(fract(u * 38.0) - 0.5));
		c += eclat * rond * blanc * (1.0 - loin / 16.0) * 1.6;
	}
	ALBEDO = c;
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = force;
	ROUGHNESS = r;
	SPECULAR = mix(0.35, 0.6, glace * kr);
	AO = mix(0.6, 1.0, smoothstep(0.1, 0.5, COLOR.g));
}
