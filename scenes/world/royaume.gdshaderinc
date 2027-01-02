// Sol d'un royaume (scripts/terrain_royaume.gd), partagé par les deux rendus :
// royaume_terrain3d.gdshader (extension Terrain3D) et royaume_simple.gdshader (grilles de secours).
// hauteurs : altitudes en mètres, 1 pixel = 1 m. masques : R route (0,5 = terre, 1 = pavés), G champ
// (0,4 à 0,8 selon la culture), B forêt, A creux (sombre) ou crête (clair).

uniform highp sampler2D hauteurs : repeat_disable, filter_linear;
uniform sampler2D masques : repeat_disable, filter_linear_mipmap;
uniform vec2 centre = vec2(0.0);
uniform sampler2D sable : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sable_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herbe : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herbe_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sousbois : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terre_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paves : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paves_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float altitude_neige = 84.0;
// Propres à chaque royaume (constante TERRAIN de ses données).
uniform vec3 pre_teinte = vec3(1.0);
uniform vec3 sable_teinte = vec3(1.0);
uniform vec3 roche_teinte = vec3(1.0);
// Cendre et scories au-dessus de cette altitude (volcans).
uniform float altitude_cendre = 1000.0;
// 1 = les champs sont des terrasses : murs de pierre sèche, et rizières inondées quand G dépasse 0,85.
uniform float terrasses = 0.0;

vec2 vers_carte(vec2 p) {
	return (p - centre + 512.5) / 1024.0;
}

float hauteur_sol(vec2 p) {
	return textureLod(hauteurs, vers_carte(p), 0.0).r;
}

vec3 normale_sol(vec2 p, float pas) {
	return normalize(vec3(hauteur_sol(p - vec2(pas, 0.0)) - hauteur_sol(p + vec2(pas, 0.0)), 2.0 * pas,
		hauteur_sol(p - vec2(0.0, pas)) - hauteur_sol(p + vec2(0.0, pas))));
}

// Même formule que dans les autres sols du jeu.
float verdure(vec2 p) {
	return (sin(p.x * 0.11 + 1.3 * sin(p.y * 0.07)) + sin(p.y * 0.13 + 1.7 * sin(p.x * 0.09)) + 0.5 * sin(p.x * 0.31 + p.y * 0.27)) / 2.5;
}

// Couleur de l'herbe (sol et brins) : trois verts qui se relaient, plus secs sur les bosses et en altitude.
vec3 teinte_prairie(vec2 p, float y, float bosse) {
	float grand = texture(bruit, p * 0.0061).r;
	float moyen = texture(bruit, p * 0.021 + 0.37).r;
	vec3 vert = mix(vec3(0.27, 0.36, 0.13), vec3(0.42, 0.45, 0.19), smoothstep(0.3, 0.7, grand));
	vert = mix(vert, vec3(0.20, 0.30, 0.12), smoothstep(0.5, 0.75, moyen) * 0.8);
	vert = mix(vert, vec3(0.58, 0.55, 0.26), smoothstep(0.56, 0.78, bosse) * 0.4);
	vert = mix(vert, mix(vec3(0.46, 0.45, 0.27), vec3(0.29, 0.3, 0.17), terrasses), smoothstep(42.0, 78.0, y + (moyen - 0.5) * 24.0));
	return vert * pre_teinte;
}

// n = normale du sol dans le monde. relief = normale fine, en repère tangent.
void sol_royaume(vec3 monde, vec3 n, float distance_vue, out vec3 couleur, out vec3 relief, out float force, out float rugosite, out float ombre) {
	vec2 p = monde.xz;
	vec4 m = texture(masques, vers_carte(p));
	float loin = smoothstep(60.0, 320.0, distance_vue);
	float melange = smoothstep(-0.3, 0.3, verdure(p * 1.9));
	vec2 uv = p * 0.17;
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.63;
	float grain = texture(bruit, p * 0.09).r;
	float fin = texture(bruit, p * 0.41).r;
	float moyen = texture(bruit, p * 0.021 + 0.37).r;

	// Sable de la côte.
	vec3 c = mix(texture(sable, uv).rgb, texture(sable, uv2).rgb, melange) * 1.65 * vec3(1.0, 0.95, 0.86) * sable_teinte;
	relief = mix(texture(sable_relief, uv).rgb, texture(sable_relief, uv2).rgb, melange);
	force = 1.0;
	rugosite = 0.92;

	// Prairie.
	vec3 motif = mix(texture(herbe, uv * 1.7).rgb, texture(herbe, uv2 * 1.4).rgb, melange);
	vec3 vert = teinte_prairie(p, monde.y, m.a);
	vec3 prairie = mix(motif * 1.75, vec3(0.34) + (motif - vec3(0.22, 0.24, 0.1)) * 0.4, loin * 0.55) * vert * 1.12;
	float bas = 2.6 + (grain - 0.45) * 2.2 + (moyen - 0.5) * 2.0;
	float verte = smoothstep(bas - 0.35, bas + 0.55, monde.y);
	c = mix(c, prairie, verte);
	relief = mix(relief, texture(herbe_relief, uv * 1.7).rgb, verte);

	// Sous-bois : mousse, feuilles mortes, plus sombre.
	float bois = smoothstep(0.2, 0.75, m.b + (grain - 0.45) * 0.6) * verte;
	vec3 mousse = mix(texture(sousbois, uv * 1.1).rgb, texture(sousbois, uv2 * 1.3).rgb, melange) * vec3(0.72, 0.74, 0.5);
	c = mix(c, mousse * mix(0.75, 1.1, fin), bois);

	// Champs : sillons et couleur de la culture.
	float champ = smoothstep(0.12, 0.34, m.g);
	if (champ > 0.0) {
		float culture = clamp((m.g - 0.4) / 0.4, 0.0, 1.0);
		float angle = floor(culture * 4.0 + 0.5) * 0.55 + 0.3;
		float sillon = dot(p, vec2(cos(angle), sin(angle))) * 5.2;
		float onde = 0.5 + 0.5 * sin(sillon) * (1.0 - smoothstep(35.0, 110.0, distance_vue));
		vec3 labour = mix(texture(terre, uv * 1.3).rgb, texture(terre, uv2 * 1.5).rgb, melange) * vec3(1.75, 1.35, 1.0);
		vec3 pousse = mix(mix(vec3(0.62, 0.46, 0.15), vec3(0.42, 0.36, 0.12), terrasses), vec3(0.22, 0.34, 0.09), smoothstep(0.25, 0.75, culture));
		vec3 culture_c = mix(labour * mix(0.6, 1.15, onde), pousse * (0.65 + 0.7 * fin), (0.35 + 0.4 * onde) * mix(1.0, 1.5, loin));
		float inonde = terrasses * smoothstep(0.83, 0.87, m.g);
		if (inonde > 0.0) {
			// Rizière : un miroir d'eau sombre, percé de rangs de jeunes pousses.
			vec2 rang = fract(p * vec2(2.2, 2.9)) - 0.5;
			float brin = (1.0 - smoothstep(0.03, 0.12, length(rang))) * smoothstep(0.35, 0.6, moyen + fin * 0.3);
			vec3 eau_c = mix(vec3(0.035, 0.06, 0.06), vec3(0.10, 0.09, 0.06), fin * 0.5);
			culture_c = mix(culture_c, mix(eau_c, vec3(0.2, 0.34, 0.08), brin * (1.0 - loin) * 0.8 + loin * 0.06), inonde);
			rugosite = mix(rugosite, 0.06 + 0.5 * brin, inonde * champ);
			c = mix(c, culture_c, champ);
			force = mix(force, 0.0, inonde * champ);
		}
		c = mix(c, culture_c, champ);
		relief = mix(relief, vec3(0.5 - 0.22 * cos(sillon) * cos(angle) * (1.0 - loin), 0.5, 1.0), champ * 0.8);
	}

	// Routes : terre battue avec ses ornières, ou pavés près de la capitale.
	float bord = (grain - 0.45) * 0.35 + (fin - 0.45) * 0.2;
	float chemin = smoothstep(0.20, 0.42, m.r + bord);
	if (chemin > 0.0) {
		vec3 battue = mix(texture(terre, uv * 1.5).rgb, texture(terre, uv2 * 1.7).rgb, melange) * vec3(2.75, 2.25, 1.75);
		battue = mix(battue, vec3(0.46, 0.38, 0.28), 0.35) * mix(0.82, 1.12, moyen);
		c = mix(c, battue, chemin * 0.94);
		relief = mix(relief, texture(terre_relief, uv * 1.5).rgb, chemin);
		float pave = smoothstep(0.62, 0.8, m.r + bord * 0.6);
		vec3 dalle = texture(paves, p * 0.35).rgb;
		c = mix(c, dalle * vec3(0.85, 0.8, 0.72) * mix(0.75, 1.15, moyen), pave);
		relief = mix(relief, texture(paves_relief, p * 0.35).rgb, pave);
		rugosite = mix(rugosite, 0.8, pave);
	}

	// Roche sur tout ce qui est raide, projetée sur trois côtés, à deux échelles, avec ses strates.
	float raide = 1.0 - smoothstep(0.68, 0.83, n.y + (grain - 0.45) * 0.28 + (fin - 0.45) * 0.12);
	raide = max(raide, smoothstep(0.62, 0.8, moyen + smoothstep(30.0, 90.0, monde.y) * 0.22) * 0.85 * smoothstep(20.0, 45.0, monde.y));
	raide *= 1.0 - chemin;
	if (raide > 0.0) {
		vec3 poids = pow(abs(n), vec3(5.0));
		poids /= poids.x + poids.y + poids.z;
		vec3 q = monde * 0.15;
		vec3 r1 = texture(roche, q.zy).rgb * poids.x + texture(roche, q.xz).rgb * poids.y + texture(roche, q.xy).rgb * poids.z;
		vec3 r2 = texture(roche, q.zy * 0.21).rgb * poids.x + texture(roche, q.xz * 0.21).rgb * poids.y + texture(roche, q.xy * 0.21).rgb * poids.z;
		vec3 rr = texture(roche_relief, q.zy).rgb * poids.x + texture(roche_relief, q.xz).rgb * poids.y + texture(roche_relief, q.xy).rgb * poids.z;
		r1 = mix(r1, vec3(dot(r1, vec3(0.4, 0.4, 0.2))) * 1.45, 0.45);
		r2 = mix(r2, vec3(dot(r2, vec3(0.4, 0.4, 0.2))) * 1.45, 0.45);
		// De loin, la petite texture se répéterait : on garde surtout la grande.
		float recul = smoothstep(70.0, 260.0, distance_vue);
		r1 = mix(r1, vec3(0.2), recul * 0.8);
		r2 = mix(r2, vec3(0.13 + 0.16 * moyen), recul * 0.7);
		float strate = texture(bruit, vec2(monde.y * 0.055 + 0.03 * verdure(p * 2.0), 0.3)).r;
		vec3 pierre = r1 * (0.45 + 1.5 * r2) * vec3(1.95, 1.88, 1.78) * mix(0.7, 1.3, strate) * roche_teinte;
		// Mousse sur les replats de la roche, près du sol.
		pierre = mix(pierre, prairie * 0.8, smoothstep(0.55, 0.8, n.y + fin * 0.25) * (1.0 - smoothstep(20.0, 60.0, monde.y)) * 0.6);
		if (terrasses > 0.0) {
			// Mur de terrasse : pierres sèches empilées, mousse en haut.
			float mur = terrasses * smoothstep(0.08, 0.16, m.g);
			vec2 face = abs(n.x) > abs(n.z) ? monde.zy : monde.xy;
			vec3 seche = texture(paves, face * vec2(0.42, 0.6)).rgb * mix(vec3(1.0), roche_teinte, 0.45) * mix(0.75, 1.25, moyen);
			pierre = mix(pierre, mix(seche, prairie * 0.7, smoothstep(0.62, 0.9, fin) * 0.5), mur);
			rr = mix(rr, texture(paves_relief, face * vec2(0.42, 0.6)).rgb, mur);
		}
		c = mix(c, pierre, raide);
		relief = mix(relief, rr, raide);
		force = mix(force, 1.7, raide);
	}

	// Cendre noire, scories rousses et croûtes de soufre, vers le sommet des volcans.
	if (monde.y > altitude_cendre - 40.0) {
		float suie = smoothstep(-10.0, 14.0, monde.y - altitude_cendre + (moyen - 0.5) * 42.0 + (grain - 0.45) * 14.0) * (1.0 - chemin * 0.8);
		float scorie = dot(texture(roche, monde.xz * 0.11 + monde.y * 0.04).rgb, vec3(0.45, 0.4, 0.15)) * 1.3 + dot(texture(roche, monde.xz * 0.019).rgb, vec3(0.45, 0.4, 0.15));
		vec3 cendres = mix(vec3(0.03, 0.027, 0.027), vec3(0.072, 0.063, 0.058), smoothstep(0.3, 0.8, grain)) * (0.25 + 1.7 * scorie) * (0.75 + 0.5 * fin);
		cendres = mix(cendres, vec3(0.105, 0.04, 0.025) * (0.35 + 1.5 * scorie), smoothstep(0.5, 0.82, texture(bruit, p * 0.0137 + 0.2).r + (fin - 0.45) * 0.3) * 0.75);
		cendres = mix(cendres, vec3(0.3, 0.26, 0.09) * (0.5 + 0.8 * fin), smoothstep(0.62, 0.82, texture(bruit, p * 0.033 + 0.61).r + (fin - 0.45) * 0.25) * 0.8 * smoothstep(20.0, 60.0, monde.y - altitude_cendre));
		c = mix(c, cendres, suie * mix(0.95, 0.82, raide));
	}

	// Neige : sur ce qui est assez plat, de plus en plus en montant.
	float tient = monde.y - altitude_neige + (moyen - 0.5) * 34.0 + (grain - 0.45) * 12.0 + (n.y - 0.75) * 30.0;
	float neige = smoothstep(0.0, 5.0, tient) * (1.0 - chemin * 0.75);
	c = mix(c, vec3(0.80, 0.86, 0.94) * (0.92 + 0.12 * grain), neige);
	force = mix(force, 0.35, neige);
	rugosite = mix(rugosite, 0.62, neige);

	// Creux sombres, crêtes claires ; sable mouillé au bord de l'eau.
	c *= mix(0.62, 1.32, m.a);
	float mouille = 1.0 - smoothstep(0.10, 0.65, monde.y + 0.06 * verdure(p * 0.6));
	c *= mix(1.0, 0.5, mouille);
	rugosite = mix(rugosite, 0.35, mouille);
	couleur = c;
	ombre = mix(0.55, 1.0, smoothstep(0.15, 0.5, m.a));
	force *= 1.0 - loin * 0.6;
}
