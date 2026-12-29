shader_type spatial;
// Sol des îles (sable, herbe…) : texture sans répétition visible, grandes taches de couleur,
// sable mouillé près de l'eau et plaques d'herbe qui se fondent dans le sable.
// La fonction verdure() est la même que dans scripts/herbe.gd (les brins poussent au même endroit).

uniform vec3 teinte : source_color = vec3(1.0);
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D couleur_herbe : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 teinte_herbe : source_color = vec3(0.55, 0.72, 0.36);
uniform float echelle = 0.17;
// Rayon (m) autour du centre de l'île où l'herbe se mêle au sable ; 0 = jamais.
uniform float rayon_vert = 0.0;
// Éclaircit la texture.
uniform float eclat = 1.0;
// 1 = efface la couleur de la texture (neige).
uniform float blancheur = 0.0;
uniform float force_relief = 1.0;

// Plan du sol vu de dessus (outils/masque_depart.py) : rouge = terre battue, vert = prairie, bleu = sous-bois.
// cote_plan = largeur couverte (m) ; 0 = pas de plan.
uniform sampler2D plan : filter_linear, repeat_disable;
uniform float cote_plan = 0.0;
uniform vec2 centre_plan = vec2(0.0);
uniform sampler2D couleur_terre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_terre : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D couleur_bois : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_bois : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_herbe : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 monde;
varying vec3 normale;
varying vec2 centre;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	centre = NODE_POSITION_WORLD.xz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

float verdure(vec2 p) {
	float v = sin(p.x * 0.11 + 1.3 * sin(p.y * 0.07)) + sin(p.y * 0.13 + 1.7 * sin(p.x * 0.09)) + 0.5 * sin(p.x * 0.31 + p.y * 0.27);
	return v / 2.5;
}

void fragment() {
	vec2 uv = monde.xz * echelle;
	if (abs(normale.y) < 0.55) {
		uv = (abs(normale.x) > abs(normale.z) ? monde.zy : monde.xy) * echelle;
	}
	float tache = verdure(monde.xz * 0.6 + 40.0);
	// Deux tailles de texture mélangées par taches : on ne voit plus le carrelage.
	float melange = smoothstep(-0.3, 0.3, verdure(monde.xz * 1.9));
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.63;
	vec3 brut = mix(texture(couleur, uv).rgb, texture(couleur, uv2).rgb, melange) * eclat;
	vec3 c = mix(brut, vec3(0.86 + 0.12 * brut.g), blancheur) * teinte;
	vec3 n = mix(texture(relief, uv).rgb, texture(relief, uv2).rgb, melange);
	c *= 1.0 + 0.16 * tache;
	float rugosite = 0.92;
	if (cote_plan > 0.0) {
		vec3 m = texture(plan, (monde.xz - centre_plan) / cote_plan + 0.5).rgb;
		vec2 u = monde.xz;
		float grain = texture(couleur_terre, u * 0.23).g;
		// Prairie : deux échelles d'herbe, des nuances sèches et fraîches.
		vec3 h = mix(texture(couleur_herbe, u * 0.31).rgb, texture(couleur_herbe, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * u * 0.19).rgb, melange);
		h *= mix(teinte_herbe, teinte_herbe * vec3(1.35, 1.08, 0.8), smoothstep(-0.4, 0.6, tache));
		float kh = smoothstep(0.25, 0.6, m.g + (h.g - 0.25) * 0.5);
		c = mix(c, h, kh);
		n = mix(n, texture(relief_herbe, u * 0.31).rgb, kh);
		float kb = smoothstep(0.2, 0.7, m.b + (grain - 0.4) * 0.4) * 0.85;
		c = mix(c, texture(couleur_bois, u * 0.27).rgb * 0.8, kb);
		n = mix(n, texture(relief_bois, u * 0.27).rgb, kb);
		// Terre battue : les cailloux dépassent d'abord sur les bords.
		vec3 terre = mix(texture(couleur_terre, u * 0.23).rgb, texture(couleur_terre, u.yx * 0.11).rgb, 0.4) * vec3(1.28, 1.16, 1.0);
		float kt = smoothstep(0.3, 0.75, m.r + (grain - 0.35) * 0.9);
		c = mix(c, terre * (1.0 + 0.14 * tache), kt * 0.92);
		n = mix(n, texture(relief_terre, u * 0.23).rgb, kt);
	} else if (rayon_vert > 0.0) {
		vec2 p = monde.xz - centre;
		float v = verdure(monde.xz) - smoothstep(rayon_vert * 0.72, rayon_vert, length(p)) * 1.6;
		vec3 h = texture(couleur_herbe, uv * 1.7).rgb * teinte_herbe * (1.0 + 0.2 * tache);
		float detail = texture(couleur_herbe, uv * 0.9).g - 0.3;
		c = mix(c, h, smoothstep(-0.12, 0.22, v + detail * 0.7) * 0.9);
	}
	// Sable mouillé : plus sombre et brillant près de l'eau.
	float mouille = 1.0 - smoothstep(0.10, 0.55, monde.y + 0.06 * tache);
	c *= mix(1.0, 0.56, mouille);
	rugosite = mix(rugosite, 0.38, mouille);
	ALBEDO = c;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = force_relief * (1.0 - 0.6 * mouille);
	ROUGHNESS = rugosite;
	SPECULAR = 0.35;
}
