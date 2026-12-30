shader_type spatial;
render_mode diffuse_burley;
// Fût de phare : assises de pierre taillée sous une chaux blanche à bandes rouges qui s'écaille. UV en mètres (tour, hauteur).
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float bas = 3.55;   // la chaux commence au-dessus du soubassement
uniform float bande = 3.4;  // hauteur d'une bande
uniform vec3 teinte_bande = vec3(0.36, 0.075, 0.05);

void vertex() {
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
	BINORMAL = vec3(0.0, 1.0, 0.0);
}

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	const vec2 BLOC = vec2(0.955, 0.44);
	float rang = floor(UV.y / BLOC.y);
	float x = UV.x / BLOC.x + 0.5 * mod(rang, 2.0) + 0.16 * h(vec2(rang, 4.0));
	float id = h(vec2(mod(floor(x), 1000.0), rang));
	vec2 f = vec2(fract(x), fract(UV.y / BLOC.y));
	vec2 d = min(f, 1.0 - f) * BLOC;
	float loin = clamp(1.0 - fwidth(UV.y) * 9.0, 0.0, 1.0);
	float joint = (1.0 - smoothstep(0.008, 0.026, min(d.x, d.y))) * loin;
	vec2 uv = UV * 0.42 + id * vec2(3.7, 1.9);
	vec3 pierre = texture(couleur, uv).rgb;
	float grain = pierre.g;
	pierre = mix(pierre, vec3(grain) * vec3(1.05, 1.0, 0.92), 0.7) * (1.35 + 0.6 * id);
	float n1 = texture(bruit, UV * 0.085).r;
	float n2 = texture(bruit, UV * 0.47 + 0.3).r;
	float coulure = texture(bruit, vec2(UV.x * 0.9, UV.y * 0.035)).r;
	// Chaux : bandes, écailles autour des joints, plus usée en bas.
	float etage = (UV.y - bas) / bande;
	float rouge = step(0.5, fract(etage * 0.5));
	vec3 chaux = mix(vec3(0.68, 0.65, 0.58), teinte_bande, rouge);
	chaux *= mix(0.74, 1.08, n2) * mix(0.72, 1.06, smoothstep(0.35, 0.85, coulure));
	chaux = mix(chaux, chaux * vec3(0.8, 0.74, 0.6), smoothstep(0.75, 0.3, coulure) * 0.7);
	float usure = n1 * 0.55 + n2 * 0.45 + 0.1 * joint + 0.12 * (1.0 - smoothstep(bas, bas + 4.0, UV.y)) + (grain - 0.3) * 0.12;
	float couvre = smoothstep(0.86, 0.80, usure) * smoothstep(bas - 0.04, bas + 0.06, UV.y + (n2 - 0.65) * 0.5);
	vec3 c = mix(pierre * (1.0 - 0.6 * joint), chaux * (1.0 - 0.34 * joint), couvre);
	// Le pied reste humide et verdit.
	float mousse = 1.0 - smoothstep(0.1, 1.7, UV.y + (n2 - 0.65) * 3.0);
	c = mix(c, vec3(0.07, 0.1, 0.035) * (0.6 + n2), mousse * 0.55 * (0.5 + 0.5 * joint));
	ALBEDO = c;
	vec3 nm = texture(relief, uv).rgb;
	// Arêtes des pierres arrondies.
	vec2 bord = vec2(f.x < 0.5 ? -1.0 : 1.0, f.y < 0.5 ? -1.0 : 1.0) * (1.0 - smoothstep(vec2(0.0), vec2(0.05), d)) * loin;
	nm.xy += bord * vec2(0.22, -0.22) * mix(1.0, 0.55, couvre);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = mix(1.1, 0.6, couvre);
	ROUGHNESS = 0.92;
	SPECULAR = 0.3;
}
