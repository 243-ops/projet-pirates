shader_type spatial;
render_mode cull_back;
// Matières scannées (Poly Haven) sur les murs, tuiles et poutres du kit de maisons.
// genre : 0 enduit · 1 pierre · 2 tuiles · 3 bois · 4 pierre taillée (garde les joints du modèle).
// La texture d'origine ne sert plus que de carte : sa version très floue donne la teinte de chaque morceau.

uniform int genre = 0;
uniform vec4 teinte : source_color = vec4(1.0);
uniform sampler2D origine : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_origine : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D taches : source_color, repeat_enable, filter_linear_mipmap;
uniform float echelle = 0.4;

// Demi-largeur, hauteur et demi-profondeur de la pièce : ses murs, vus du dedans, sont enfumés (0 : pas de pièce).
instance uniform vec3 piece = vec3(0.0);

varying vec3 lieu;
varying vec3 face;

void vertex() {
	lieu = VERTEX;
	face = NORMAL;
}

float gris(vec3 c) { return dot(c, vec3(0.3, 0.55, 0.15)); }
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

void fragment() {
	vec3 a = abs(face);
	if (genre < 2) {
		// Repère à plat sur le mur : u à l'horizontale, v vers le bas. Calculé ici : entre deux sommets opposés il s'annulait
		// et donnait un pixel infiniment brillant.
		vec3 droite = a.y > max(a.x, a.z) ? vec3(1.0, 0.0, 0.0) : cross(vec3(0.0, 1.0, 0.0), face);
		TANGENT = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(droite + vec3(1e-4, 0.0, 1e-4), 0.0)).xyz);
		BINORMAL = normalize(cross(NORMAL, TANGENT) + 1e-5);
	}
	vec2 plat = a.y > max(a.x, a.z) ? lieu.xz : (a.x > a.z ? vec2(-lieu.z * sign(face.x), -lieu.y) : vec2(lieu.x * sign(face.z), -lieu.y));
	float grand = gris(texture(taches, plat * 0.09 + 0.3).rgb) * 3.4;
	float moyen = gris(texture(taches, plat.yx * 0.31).rgb) * 3.4;
	vec3 c;
	vec3 n;
	float rugosite = 0.9;
	float creux = 1.0;
	if (genre == 0) {
		vec2 uv = plat * echelle;
		float g = gris(texture(couleur, uv).rgb) * 3.3;
		c = vec3(0.74, 0.665, 0.55) * mix(1.0, g, 0.6) * mix(0.82, 1.08, clamp(grand, 0.0, 1.0));
		c *= teinte.rgb;
		// Pluie et terre : le bas des murs est plus sombre, avec des coulures.
		float coulure = gris(texture(taches, vec2(plat.x * 0.9, plat.y * 0.07)).rgb) * 3.4;
		c *= mix(vec3(1.0), vec3(0.72, 0.66, 0.55), smoothstep(1.7, 0.2, lieu.y + moyen * 0.7) * 0.75);
		c *= 1.0 - 0.16 * smoothstep(0.95, 1.35, coulure);
		n = texture(relief, uv).rgb;
		NORMAL_MAP_DEPTH = 1.3;
	} else if (genre == 1) {
		vec2 uv = plat * echelle;
		c = texture(couleur, uv).rgb * vec3(1.3, 1.22, 1.1) * mix(0.8, 1.1, clamp(grand, 0.0, 1.0));
		float mousse = smoothstep(0.75, 0.2, lieu.y) * smoothstep(0.9, 1.25, moyen);
		c = mix(c, vec3(0.11, 0.14, 0.05), mousse * 0.55);
		n = texture(relief, uv).rgb;
		NORMAL_MAP_DEPTH = 1.6;
	} else {
		vec3 base = textureLod(origine, UV, genre == 2 ? 7.0 : 5.5).rgb;
		float trait = gris(texture(origine, UV).rgb) / max(gris(base), 0.02);
		n = texture(relief_origine, UV).rgb;
		if (genre == 2) {
			// Chaque tuile a sa cuisson, le toit entier ses traces de pluie et de lichen.
			vec2 tuile = floor(UV * vec2(4.0, 4.0));
			float cuisson = h(tuile + floor(lieu.xz * 0.5));
			float g = gris(texture(couleur, UV * 1.7 + cuisson).rgb) * 3.3;
			c = mix(vec3(0.40, 0.145, 0.075), vec3(0.52, 0.25, 0.135), cuisson) * mix(1.0, g, 0.75);
			c *= mix(1.0, clamp(trait, 0.45, 1.2), 0.55) * mix(0.72, 1.08, clamp(grand, 0.0, 1.0));
			c = mix(c, vec3(0.33, 0.32, 0.21), smoothstep(1.0, 1.4, moyen) * 0.4);
			rugosite = 0.8;
		} else if (genre == 3) {
			// Fil du bois le long de la poutre (u), décalé d'une pièce à l'autre.
			vec2 uv = vec2(UV.y * 1.6 + h(floor(lieu.xz)) , UV.x * 0.5);
			float g = gris(texture(couleur, uv).rgb) * 4.2;
			c = mix(base, vec3(gris(base)), 0.35) * vec3(0.72, 0.62, 0.53) * mix(0.55, 1.15, clamp(g, 0.0, 1.4)) * mix(1.0, clamp(trait, 0.5, 1.15), 0.3);
			c *= mix(0.8, 1.05, clamp(grand, 0.0, 1.0));
			vec3 grain = texture(relief, uv).rgb;
			n = mix(n, vec3(grain.y, grain.x, grain.z), 0.6);
			rugosite = 0.78;
		} else {
			float g = gris(texture(couleur, plat * 0.45).rgb) * 3.0;
			c = mix(base, vec3(gris(base)), 0.3) * vec3(0.8, 0.75, 0.66) * mix(0.7, 1.15, clamp(g, 0.0, 1.3)) * mix(1.0, clamp(trait, 0.5, 1.2), 0.6);
			c *= mix(0.78, 1.05, clamp(grand, 0.0, 1.0));
		}
		NORMAL_MAP_DEPTH = 1.2;
	}
	if (piece.x > 0.0 && abs(lieu.x) < piece.x + 0.12 && abs(lieu.z) < piece.z + 0.12 && lieu.y < piece.y + 0.1
			&& (a.x > a.z ? face.x * lieu.x : face.z * lieu.z) < 0.0) {
		vec2 q = a.x > a.z ? lieu.zy : lieu.xy;
		float suie = smoothstep(piece.y - 1.3, piece.y, lieu.y + (moyen - 0.8) * 0.5);
		if (genre == 0) {
			float g = gris(texture(couleur, q * 0.5).rgb) * 3.3;
			c = mix(vec3(0.17, 0.11, 0.064), vec3(0.27, 0.19, 0.115), clamp(grand * 0.8, 0.0, 1.0)) * mix(0.75, 1.1, clamp(g, 0.0, 1.0));
			c *= mix(1.0, 0.72, smoothstep(0.85, 1.25, moyen));
		} else {
			c *= 0.55;
		}
		c *= mix(1.0, 0.42, suie) * mix(0.6, 1.0, smoothstep(0.0, 1.5, lieu.y));
	}
	ALBEDO = c;
	NORMAL_MAP = n;
	ROUGHNESS = rugosite;
	SPECULAR = 0.35;
	AO = creux;
}
