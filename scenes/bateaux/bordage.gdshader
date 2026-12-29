shader_type spatial;
render_mode cull_disabled;
// Bois de navire : bordés (planches) dessinés d'après les UV en mètres (x = longueur, y = largeur).
// Coque : UV2.x = hauteur au-dessus de l'eau, UV2.y = hauteur par rapport à la lisse. Pont : planches nues.
uniform sampler2D bois : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform bool pont = false;
uniform float planche = 0.24;
uniform vec3 teinte_bois : source_color = vec3(0.62, 0.42, 0.26);
uniform vec3 peinture : source_color = vec3(0.12, 0.2, 0.32);
uniform vec3 bande : source_color = vec3(0.85, 0.72, 0.42);
uniform vec3 carene : source_color = vec3(0.16, 0.2, 0.17);
uniform float usure = 0.35;
uniform float algues = 0.3;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() {
	TANGENT = normalize(abs(NORMAL.y) > 0.9 ? vec3(0.0, 0.0, 1.0) : cross(vec3(0.0, 1.0, 0.0), NORMAL));
	BINORMAL = cross(NORMAL, TANGENT);
}
void fragment() {
	float rang = floor(UV.y / planche);
	float decale = UV.x + h(vec2(rang, 3.0)) * 3.2;
	float bout = floor(decale / 3.2);
	float id = h(vec2(rang, bout));
	// Le fil du bois de la texture court selon v : on la couche dans le sens de la planche.
	vec2 uv = vec2(UV.y * 0.3 + id * 3.0, decale * 0.35 + id * 7.0);
	vec3 grain = texture(bois, uv).rgb;
	float fin = fwidth(UV.y) * 1.2;
	float bord = abs(fract(UV.y / planche) - 0.5) * planche;
	float bout_d = abs(fract(decale / 3.2) - 0.5) * 3.2;
	float demi = planche * 0.5;
	// Plancher : joints fins ; coque : joints de calfatage, plus larges.
	float large = pont ? 0.008 : 0.018;
	float joint = max(smoothstep(demi - large - fin, demi - large * 0.3, bord), smoothstep(1.586 - fin, 1.597, bout_d));
	joint *= clamp(1.0 - fin * 5.0, 0.2, 1.0);
	float clou = 1.0 - smoothstep(0.010, 0.016, length(vec2(bout_d - 1.52, bord - demi * 0.5)));
	float gros = texture(bruit, UV * vec2(0.06, 0.13)).r;
	float menu = texture(bruit, uv.yx * vec2(0.3, 1.1)).r;
	float gris = dot(grain, vec3(0.33));
	vec3 nu = mix(grain, vec3(gris), 0.35) * teinte_bois * (pont ? 2.9 : 3.6) * (0.78 + 0.44 * id) * (0.7 + 0.5 * gros);
	vec3 c = nu;
	float rugueux = 0.82;
	if (!pont) {
		// De bas en haut : carène sombre, muraille peinte, liseré clair, préceintes de bois.
		float y = UV2.x + (menu - 0.5) * 0.05;
		float d = UV2.y;
		vec3 peint = peinture;
		peint = mix(peint, bande, step(-0.34, d) * step(d, -0.16));
		peint *= 0.72 + 0.5 * gris * 2.0 * (0.8 + 0.4 * id);
		float ecaille = smoothstep(1.0 - usure - 0.06, 1.0 - usure + 0.06, menu * 0.55 + gros * 0.55 + joint * 0.12);
		c = mix(peint, nu, ecaille);
		rugueux = mix(0.55, 0.85, ecaille);
		float bas = 1.0 - smoothstep(0.1, 0.14, y);
		vec3 fond = carene * (0.6 + 0.8 * gris);
		c = mix(c, fond, bas);
		// Algues et sel à la ligne de flottaison, coulures sous les sabords.
		float ligne = exp(-pow((y - 0.16) * 6.0, 2.0));
		c = mix(c, vec3(0.13, 0.2, 0.08), ligne * algues * smoothstep(0.3, 0.7, menu));
		c = mix(c, vec3(0.62, 0.64, 0.6), exp(-pow((y - 0.5) * 5.0, 2.0)) * 0.22 * smoothstep(0.45, 0.75, menu));
		rugueux = mix(rugueux, 0.3, (1.0 - smoothstep(0.1, 0.45, y)) * 0.8);
	}
	ALBEDO = c * (1.0 - (pont ? 0.6 : 0.72) * joint) * (1.0 - (pont ? 0.35 : 0.6) * clou);
	NORMAL_MAP = texture(relief, uv).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	ROUGHNESS = rugueux;
	SPECULAR = 0.4;
	AO = 1.0 - 0.7 * joint;
}
