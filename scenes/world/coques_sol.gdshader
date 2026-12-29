shader_type spatial;
// Sol du Cimetière des Coques (scripts/relief.gd) : sable gris ridé par le vent, vase noire et mouillée au pied des épaves, laisse d'algues,
// dunes à oyats, aiguilles de roche sombre coiffées de fientes et cernées de varech. COLOR.g = creux (sombre) ou crête (clair).
// Plan vu de dessus (outils/masque_coques.py) : rouge = sentier, vert = oyats, bleu = vase et algues.
uniform sampler2D sable : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sable_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herbe : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herbe_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vase : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vase_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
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

void fragment() {
	vec3 m = texture(plan, local.xz / cote_plan + 0.5).rgb;
	vec2 u = monde.xz;
	vec2 v = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * u;
	float grand = texture(bruit, u * 0.031).r;
	float grain = texture(bruit, u * 0.21).r;
	float k = smoothstep(0.35, 0.6, grand);

	// Sable gris, rides fines que le vent creuse en travers.
	float s = clair(mix(texture(sable, u * 0.19).rgb, texture(sable, v * 0.12).rgb, k));
	vec2 w = u + 0.5 * vec2(grand, texture(bruit, u * 0.027 + 0.4).r);
	float phase = dot(w, vec2(0.86, 0.5)) * 34.0 + 5.0 * texture(bruit, u * 0.05 + 0.2).r;
	float net = (1.0 - smoothstep(9.0, 26.0, length(VERTEX))) * smoothstep(0.35, 0.6, texture(bruit, u * 0.043 + 0.6).r);
	float ride = 0.5 + 0.5 * sin(phase) * net;
	vec3 c = mix(vec3(0.62, 0.59, 0.54), vec3(0.98, 0.92, 0.82), grand) * s * mix(0.95, 1.05, ride);
	vec3 rel = texture(sable_relief, u * 0.19).rgb;
	rel.xy += cos(phase) * net * vec2(0.075, -0.045);
	float force = 1.0;
	float r = 0.9;

	// Dunes : sable et litière d'herbes sèches entre les touffes.
	vec3 h = mix(texture(herbe, u * 0.31).rgb, texture(herbe, v * 0.18).rgb, k);
	float kh = smoothstep(0.45, 0.75, m.g + (h.g - 0.35) * 0.9 + (grain - 0.45) * 0.6);
	c = mix(c, h * vec3(0.92, 0.84, 0.6), kh * 0.8);
	rel = mix(rel, texture(herbe_relief, u * 0.31).rgb, kh);

	// Vase et algues noires, flaques dans les creux.
	vec3 b = mix(texture(vase, u * 0.26).rgb, texture(vase, v * 0.15).rgb, 0.45);
	float kv = smoothstep(0.35, 0.68, m.b + (0.35 - clair(b)) * 0.8 + (grain - 0.45) * 0.7);
	vec3 boue = clair(b) * mix(vec3(0.42, 0.38, 0.31), vec3(0.32, 0.37, 0.22), smoothstep(0.4, 0.62, texture(bruit, u * 0.024 + 0.4).r));
	float flaque = kv * smoothstep(0.5, 0.56, texture(bruit, u * 0.017 + 0.7).r * 0.7 + (0.5 - clair(b)) * 0.45 + 0.1 * grain) * smoothstep(0.96, 0.995, normale.y);
	c = mix(c, boue, kv * 0.92);
	c = mix(c, vec3(0.045, 0.048, 0.042), flaque * 0.75);
	rel = mix(rel, texture(vase_relief, u * 0.26).rgb, kv);
	rel = mix(rel, vec3(0.5, 0.5, 1.0), flaque * 0.92);
	r = mix(mix(r, 0.52, kv), 0.07, flaque);

	// Sentiers : sable tassé, un peu plus sombre.
	float kt = smoothstep(0.35, 0.75, m.r + (s - 0.45) * 0.6);
	c = mix(c, s * vec3(0.66, 0.61, 0.53) * mix(0.85, 1.1, grain), kt * 0.85);
	r = mix(r, 0.88, kt);

	// Aiguilles de roche : schiste noir debout, fendu, traînées de fientes en haut, varech en bas.
	vec3 poids = pow(abs(normale), vec3(5.0));
	poids /= poids.x + poids.y + poids.z;
	vec3 q = monde * vec3(1.0, -1.0, 1.0);
	float p1 = clair(trois(roche, q * 0.2, poids));
	float p2 = clair(trois(pierre, q * 0.075 + 0.3, poids));
	vec3 rr = trois(roche_relief, q * 0.2, poids);
	// Grandes failles debout et bancs inclinés, lisibles de loin.
	float cap = dot(monde.xz, vec2(0.7, 0.7)) + dot(monde.xz, vec2(-0.45, 0.6)) * 0.5;
	float faille = clair(trois(pierre, q * vec3(0.05, 0.016, 0.05), poids));
	float banc = clair(trois(roche, q * vec3(0.045, 0.09, 0.045) + 0.2, poids));
	vec3 falaise = mix(vec3(0.27, 0.29, 0.31), vec3(0.5, 0.44, 0.37), smoothstep(0.3, 0.6, banc)) * (0.25 + 1.5 * p1) * (0.3 + 1.6 * p2) * mix(0.45, 1.35, smoothstep(0.2, 0.5, faille));
	float fientes = smoothstep(9.0, 17.0, monde.y) * smoothstep(0.52, 0.7, texture(bruit, vec2(cap * 0.11, monde.y * 0.02)).r);
	falaise = mix(falaise, vec3(0.6, 0.59, 0.54) * (0.5 + p1), fientes * 0.45);
	float varech = 1.0 - smoothstep(1.4, 3.0, monde.y + (grain - 0.45) * 2.0);
	falaise = mix(falaise, vec3(0.1, 0.12, 0.06) * (0.5 + 1.6 * p1), varech * 0.75);
	float raide = 1.0 - smoothstep(0.72, 0.88, normale.y + (grain - 0.45) * 0.3 + (rr.y - 0.5) * 0.4);
	c = mix(c, falaise, raide);
	rel = mix(rel, rr, raide);
	force = mix(force, 1.9, raide);
	r = mix(r, mix(0.85, 0.5, varech), raide);

	c *= mix(0.55, 1.2, COLOR.g);
	float mouille = 1.0 - smoothstep(0.10, 0.65, monde.y + (grain - 0.45) * 0.3);
	c *= mix(1.0, 0.52, mouille);
	r = mix(r, min(r, 0.25), mouille);
	ALBEDO = c;
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = force;
	ROUGHNESS = r;
	SPECULAR = mix(0.35, 0.5, max(mouille, kv));
	AO = mix(0.5, 1.0, smoothstep(0.1, 0.5, COLOR.g));
}
