shader_type spatial;
// Sol sculpté des îles à thème (scripts/relief.gd) : sable ou terre en bas, une couche (herbe, mousse,
// neige, cendre) sur ce qui est plat, de la roche en strates sur ce qui est raide.
// COLOR.r = lave, COLOR.g = creux (sombre) ou crête (clair).
// couche() est la même formule que dans scripts/relief.gd : l'herbe pousse au même endroit.

uniform sampler2D sable : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sable_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herbe : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte_sable : source_color = vec3(1.0);
uniform vec3 teinte_couche : source_color = vec3(0.5, 0.65, 0.35);
uniform vec3 teinte_roche : source_color = vec3(0.6);
// 1 = la couche est de la neige ou de la cendre (pas de motif d'herbe).
uniform float couche_unie = 0.0;
// Altitude où la couche commence, et importance des taches.
uniform float couche_bas = 1.4;
uniform float couche_taches = 1.0;
uniform float strates = 0.5;
uniform float eclat_sable = 1.7;
uniform float brillance = 0.0;

// Enlève le brun de la photo de roche (0 = brune, 1 = grise).
uniform float gris = 0.0;
// Neige ou cendre qui tient aussi sur les pentes raides.
uniform float accroche = 0.0;
uniform float gris_sable = 0.0;
varying vec3 monde;
varying vec3 normale;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

float verdure(vec2 p) {
	return (sin(p.x * 0.11 + 1.3 * sin(p.y * 0.07)) + sin(p.y * 0.13 + 1.7 * sin(p.x * 0.09)) + 0.5 * sin(p.x * 0.31 + p.y * 0.27)) / 2.5;
}

void fragment() {
	float tache = verdure(monde.xz * 0.6 + 40.0);
	float melange = smoothstep(-0.3, 0.3, verdure(monde.xz * 1.9));
	vec2 uv = monde.xz * 0.17;
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.63;
	vec3 base = mix(texture(sable, uv).rgb, texture(sable, uv2).rgb, melange) * eclat_sable;
	base = mix(base, vec3(dot(base, vec3(0.34))), gris_sable);
	vec3 c = base * teinte_sable;
	vec3 rel = mix(texture(sable_relief, uv).rgb, texture(sable_relief, uv2).rgb, melange);

	float grain = texture(bruit, monde.xz * 0.09).r;
	float couche = verdure(monde.xz) * couche_taches + (monde.y - couche_bas) * 0.55 + (grain - 0.4) * 0.8;
	couche = smoothstep(-0.1, 0.35, couche);
	vec3 motif = mix(texture(herbe, uv * 1.7).rgb, texture(herbe, uv2 * 1.4).rgb, melange);
	vec3 tapis = mix(motif * 1.5, vec3(0.8 + 0.25 * base.g), couche_unie) * teinte_couche;
	c = mix(c, tapis, couche);

	// Roche : projetée sur trois côtés, à deux échelles, avec des strates.
	vec3 poids = pow(abs(normale), vec3(5.0));
	poids /= poids.x + poids.y + poids.z;
	vec3 q = monde * 0.16;
	vec3 r1 = texture(roche, q.zy).rgb * poids.x + texture(roche, q.xz).rgb * poids.y + texture(roche, q.xy).rgb * poids.z;
	vec3 r2 = texture(roche, q.zy * 0.23).rgb * poids.x + texture(roche, q.xz * 0.23).rgb * poids.y + texture(roche, q.xy * 0.23).rgb * poids.z;
	vec3 rr = texture(roche_relief, q.zy).rgb * poids.x + texture(roche_relief, q.xz).rgb * poids.y + texture(roche_relief, q.xy).rgb * poids.z;
	float couches_roche = texture(bruit, vec2(monde.y * 0.11 + 0.02 * verdure(monde.xz * 3.0), 0.3)).r;
	r1 = mix(r1, vec3(dot(r1, vec3(0.4, 0.4, 0.2))) * 1.5, gris);
	r2 = mix(r2, vec3(dot(r2, vec3(0.4, 0.4, 0.2))) * 1.5, gris);
	vec3 pierre = r1 * (0.45 + 1.5 * r2) * teinte_roche * 2.0;
	pierre *= mix(1.0, 0.55 + 0.9 * couches_roche, strates);
	float prise = texture(bruit, monde.xz * 0.21 + monde.y * 0.02).r * 0.6 + texture(bruit, monde.xz * 0.83 + monde.y * 0.05).r * 0.4 - 0.4;
	float raide = 1.0 - smoothstep(0.66 - accroche, 0.84 - accroche, normale.y + (grain - 0.4) * 0.3 + prise * accroche * 1.8);
	c = mix(c, pierre, raide);
	rel = mix(rel, rr, raide);

	// Creux sombres, crêtes claires.
	c *= mix(0.45, 1.3, COLOR.g);

	float mouille = 1.0 - smoothstep(0.10, 0.6, monde.y + 0.06 * tache);
	c *= mix(1.0, 0.5, mouille);
	float rugosite = mix(mix(0.92, 0.6, brillance * couche * (1.0 - raide)), 0.35, mouille);

	// Lave : croûte noire qui dérive sur un cœur brûlant.
	float lave = COLOR.r;
	vec3 lueur = vec3(0.0);
	if (lave > 0.02) {
		float n = texture(bruit, monde.xz * 0.12 + vec2(0.0, TIME * 0.012) + monde.y * 0.05).r;
		float n2 = texture(bruit, monde.zx * 0.31 - vec2(TIME * 0.02, 0.0)).r;
		float coeur = smoothstep(0.35, 0.75, lave);
		float chaud = coeur * (1.0 - smoothstep(0.42, 0.62, n * 0.6 + n2 * 0.4) * 0.92);
		c = mix(c, vec3(0.03, 0.025, 0.025), smoothstep(0.1, 0.5, lave));
		lueur = mix(vec3(0.75, 0.05, 0.0), vec3(1.0, 0.42, 0.06), chaud * chaud) * chaud * 5.0;
		lueur += vec3(0.6, 0.08, 0.01) * smoothstep(0.05, 0.45, lave) * (1.0 - coeur) * 0.6;
	}
	ALBEDO = c;
	EMISSION = lueur;
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = mix(1.0, 1.7, raide) * mix(1.0, 0.4, couche * couche_unie * (1.0 - raide));
	ROUGHNESS = rugosite;
	SPECULAR = 0.35;
	AO = mix(0.5, 1.0, smoothstep(0.1, 0.5, COLOR.g));
}
