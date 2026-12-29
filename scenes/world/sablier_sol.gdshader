shader_type spatial;
// Sol de l'Île Sablier (scripts/relief.gd) : dunes d'ocre ridées, reg de cailloux entre les dunes, terre humide et herbe autour de l'oasis,
// buttes de grès en strates. COLOR.g = creux (sombre) ou crête (clair), COLOR.b = roche.
// Plan vu de dessus (outils/masque_sablier.py) : rouge = piste et dalles enfouies, vert = oasis, bleu = reg.
#include "res://scenes/world/gres.gdshaderinc"
uniform sampler2D sable : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sable_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herbe : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herbe_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D reg : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D reg_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plan : filter_linear, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float cote_plan = 160.0;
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

void fragment() {
	vec3 m = texture(plan, local.xz / cote_plan + 0.5).rgb;
	vec2 u = monde.xz;
	vec2 v = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * u;
	float grand = texture(bruit, u * 0.023).r;
	float grain = texture(bruit, u * 0.21).r;
	float k = smoothstep(0.35, 0.6, grand);
	float loin = length(VERTEX);

	// Sable : ocre clair sur les crêtes, plus rouge dans les creux ; rides en travers du vent, larges puis fines.
	float s = clair(mix(texture(sable, u * 0.19).rgb, texture(sable, v * 0.12).rgb, k));
	vec3 c = mix(vec3(1.02, 0.6, 0.31), vec3(1.32, 0.88, 0.52), smoothstep(0.3, 0.65, grand + (COLOR.g - 0.6) * 0.8)) * (0.35 + 0.85 * s);
	float tord = texture(bruit, u * 0.019 + 0.4).r;
	float serre = texture(bruit, u * 0.06 + 0.2).r;
	float phase = dot(u, vec2(0.86, 0.5)) * 21.0 + 24.0 * tord + 7.0 * serre;
	float net = (1.0 - smoothstep(12.0, 42.0, loin)) * smoothstep(0.86, 0.95, normale.y + 0.05 * grain) * (1.0 - m.b * 0.8) * (1.0 - m.g);
	float ride = sin(phase + 0.7 * sin(phase)) * net;
	c *= 1.0 + 0.07 * ride;
	// De loin, il reste de grandes vagues douces.
	float vague = sin(dot(u, vec2(0.86, 0.5)) * 2.3 + 14.0 * tord);
	c *= 1.0 + 0.045 * vague * smoothstep(14.0, 50.0, loin) * (1.0 - m.g);
	vec3 rel = texture(sable_relief, u * 0.19).rgb;
	rel.xy += cos(phase + 0.7 * sin(phase)) * net * vec2(0.17, -0.10);
	float force = 0.9;
	float r = 0.93;

	// Reg : cailloux bruns balayés par le vent.
	vec3 g = mix(texture(reg, u * 0.24).rgb, texture(reg, v * 0.13).rgb, k);
	float kr = smoothstep(0.42, 0.66, m.b + (clair(g) - 0.4) * 0.8 + (grain - 0.45) * 0.7);
	c = mix(c, clair(g) * vec3(1.15, 0.78, 0.5) * mix(0.8, 1.15, grand), kr * 0.8);
	rel = mix(rel, texture(reg_relief, u * 0.24).rgb, kr);
	force = mix(force, 1.3, kr);

	// Pistes tassées, dalles qui affleurent par endroits.
	float kt = smoothstep(0.35, 0.75, m.r + (s - 0.45) * 0.6);
	c = mix(c, vec3(0.78, 0.5, 0.29) * (0.45 + 0.7 * s) * mix(0.85, 1.1, grain), kt * 0.7);

	// Oasis : terre sombre près de l'eau, puis herbe courte.
	vec3 h = mix(texture(herbe, u * 0.31).rgb, texture(herbe, v * 0.18).rgb, k);
	float kh = smoothstep(0.42, 0.72, m.g + (clair(h) - 0.35) * 0.8 + (grain - 0.45) * 0.5) * (1.0 - kt * 0.8);
	c = mix(c, h * vec3(0.78, 0.86, 0.46), kh * 0.85);
	rel = mix(rel, texture(herbe_relief, u * 0.31).rgb, kh);
	r = mix(r, 0.85, kh);

	// Buttes de grès.
	vec3 p = poids_faces(normale);
	float raide = COLOR.b * (1.0 - smoothstep(0.74, 0.9, normale.y + (grain - 0.45) * 0.35));
	c = mix(c, gres(monde, p, roche, bruit), raide);
	rel = mix(rel, trois(roche_relief, monde * vec3(0.17, 0.3, 0.17), p), raide);
	force = mix(force, 1.8, raide);

	c *= mix(0.62, 1.16, COLOR.g);
	float mouille = 1.0 - smoothstep(0.10, 0.6, monde.y + (grain - 0.45) * 0.3);
	mouille = max(mouille, m.g * (1.0 - smoothstep(0.72, 1.0, monde.y)));
	c *= mix(1.0, 0.5, mouille);
	r = mix(r, 0.25, mouille);
	ALBEDO = c;
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = force;
	ROUGHNESS = r;
	SPECULAR = mix(0.3, 0.5, mouille);
	AO = mix(0.55, 1.0, smoothstep(0.1, 0.5, COLOR.g));
}
