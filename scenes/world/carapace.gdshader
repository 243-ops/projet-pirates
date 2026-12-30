shader_type spatial;
// Sol de la Vieille Dormeuse (scripts/relief.gd + carapace.gd) : sable, prés maigres, et la carapace : écailles de vieille corne cernées
// d'anneaux de croissance, mousse dans les joints, corne à vif couleur de miel là où les écailleurs ont scié.
// Plans vus de dessus (outils/masque_dormeuse.py) : `plan` rouge sentiers, vert verdure, bleu algues, alpha plaie ; `ecailles` rouge distance
// au joint, vert hasard, bleu cernes, alpha carapace.
uniform sampler2D sable : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sable_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D boue : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D boue_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plan : filter_linear, repeat_disable;
uniform sampler2D ecailles : filter_linear, repeat_disable;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float cote_plan = 136.0;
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

vec3 trois_n(sampler2D s, vec3 q, vec3 p) {
	return texture(s, q.zy).rgb * p.x + texture(s, q.xz).rgb * p.y + texture(s, q.xy).rgb * p.z;
}

void fragment() {
	vec2 lieu = local.xz / cote_plan + 0.5;
	vec4 m = texture(plan, lieu);
	vec4 e = texture(ecailles, lieu);
	vec2 u = monde.xz;
	vec2 v = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * u;
	float grand = texture(bruit, u * 0.031).r;
	float grain = texture(bruit, u * 0.21).r;
	float fin = texture(bruit, u * 0.9).r;
	float k = smoothstep(0.35, 0.6, grand);
	vec3 c = mix(texture(sable, u * 0.17).rgb, texture(sable, v * 0.11).rgb, k) * vec3(1.5, 1.34, 1.2);
	vec3 rel = texture(sable_relief, u * 0.17).rgb;
	float force = 1.0;
	float r = 0.92;
	float brillant = 0.35;

	vec3 poids = pow(abs(normale), vec3(5.0));
	poids /= poids.x + poids.y + poids.z;
	vec3 q = monde * vec3(1.0, -1.0, 1.0);

	// La vieille corne : brune au cœur, miel et olive vers les joints, cernes en creux, polie par le vent et les pieds.
	float peau = smoothstep(0.35, 0.65, e.a);
	float joint = e.r * 5.0;
	float large = max(fwidth(joint), 0.0001);
	float cerne = mix(e.b, 0.5, smoothstep(0.12, 0.4, large));
	float use = smoothstep(0.3, 0.7, grand * 0.6 + grain * 0.4);
	vec3 corne = mix(vec3(0.115, 0.072, 0.036), vec3(0.27, 0.165, 0.07), smoothstep(0.5, 4.5, joint) * 0.45 + e.g * 0.55);
	corne = mix(corne, vec3(0.36, 0.25, 0.12), smoothstep(0.35, 0.95, cerne) * 0.45);
	// Flammes claires qui rayonnent du germe, comme sur l'écaille polie.
	corne = mix(corne, vec3(0.44, 0.29, 0.11), smoothstep(0.52, 0.72, texture(bruit, u * 0.075 + e.g * 7.0).r) * 0.5);
	corne *= mix(0.72, 1.18, smoothstep(0.25, 0.7, texture(bruit, u * 0.42).r));
	vec3 rr = trois_n(roche_relief, q * 0.3, poids);
	corne *= mix(0.6, 1.15, smoothstep(0.15, 0.5, trois(roche, q * 0.3, poids).g));
	corne = mix(corne, vec3(0.42, 0.4, 0.34), smoothstep(0.6, 0.78, grain * 0.7 + fin * 0.3 + (1.0 - use) * 0.12) * 0.5); // lichen gris, sel
	corne *= mix(0.3, 1.0, smoothstep(0.0, 0.55, joint + (grain - 0.5) * 0.3));
	c = mix(c, corne, peau);
	vec3 rc = vec3(0.5, 0.5, 1.0);
	rc.xy += (rr.xy - 0.5) * 0.7;
	rel = mix(rel, rc, peau);
	r = mix(r, mix(0.66, 0.86, use), peau);
	force = mix(force, 1.3, peau);

	// La plaie : couches de corne fraîche, miel et ambre, rayées par la scie.
	float vif = smoothstep(0.35, 0.65, m.a + (grain - 0.5) * 0.35);
	float couche = texture(bruit, vec2((u.x + u.y) * 0.02, monde.y * 0.55 + grand * 0.5)).r;
	vec3 miel = mix(vec3(0.42, 0.17, 0.035), vec3(0.86, 0.55, 0.2), smoothstep(0.3, 0.68, couche));
	miel = mix(miel, vec3(0.95, 0.76, 0.46), smoothstep(0.62, 0.74, texture(bruit, vec2((u.x - u.y) * 0.05, monde.y * 1.7)).r) * 0.6);
	miel *= mix(0.62, 1.1, smoothstep(0.3, 0.55, texture(bruit, vec2((u.x + u.y) * 0.9, monde.y * 0.12)).r));
	miel = mix(miel, miel * vec3(0.5, 0.36, 0.3), smoothstep(0.55, 0.8, grain));
	c = mix(c, miel, vif);
	r = mix(r, 0.6, vif);
	brillant = mix(brillant, 0.4, vif);
	rel = mix(rel, rr, vif * 0.6);
	EMISSION = miel * vec3(0.12, 0.07, 0.03) * vif;

	// Verdure : mousse et herbe rase, accrochées aux joints et au haut de la plage.
	vec3 vert = mix(texture(mousse, u * 0.33).rgb, texture(mousse, v * 0.19).rgb, k);
	float km = smoothstep(0.38, 0.66, m.g + peau * 0.2 * smoothstep(0.42, 0.62, grand) + (vert.g - 0.38) * 0.9 + (grain - 0.45) * 0.6) * (1.0 - vif);
	vec3 tapis = vert * mix(vec3(0.4, 0.56, 0.17), vec3(0.72, 0.78, 0.27), smoothstep(0.3, 0.65, texture(bruit, u * 0.057).r));
	c = mix(c, tapis, km);
	rel = mix(rel, texture(mousse_relief, u * 0.33).rgb, km);
	r = mix(r, 0.95, km);
	force = mix(force, 1.7, km);
	// Sentiers : terre battue sur la plage, corne lustrée par les pas sur le dos.
	vec3 b = mix(texture(boue, u * 0.24).rgb, texture(boue, v * 0.13).rgb, 0.4);
	float ks = smoothstep(0.35, 0.75, m.r + (b.g - 0.3) * 0.8) * (1.0 - vif);
	c = mix(c, mix(b * vec3(1.5, 1.25, 1.0), corne * 1.15 + b * 0.35, peau), ks * 0.85);
	rel = mix(rel, texture(boue_relief, u * 0.24).rgb, ks * 0.7);
	r = mix(r, mix(0.92, 0.8, peau), ks);

	// Pied de la carapace : algues sèches, sable humide.
	float algue = smoothstep(0.4, 0.8, m.b + (grain - 0.5) * 0.8);
	c = mix(c, mix(vec3(0.045, 0.05, 0.022), vec3(0.16, 0.12, 0.05), fin), algue * 0.85);
	c *= mix(0.5, 1.2, COLOR.g);
	float mouille = 1.0 - smoothstep(0.10, 0.6, monde.y + (grain - 0.45) * 0.3);
	c *= mix(1.0, 0.52, mouille);
	r = mix(r, 0.36, mouille);
	ALBEDO = c;
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = force;
	ROUGHNESS = r;
	SPECULAR = brillant;
	AO = mix(0.5, 1.0, smoothstep(0.1, 0.5, COLOR.g));
}
