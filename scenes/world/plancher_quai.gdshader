shader_type spatial;
render_mode diffuse_burley;
// Plancher de l'Escale : longues planches usées posées en couronnes autour du phare, joints, clous, réparations, passage poli
// par les pas, flaques, bords mouillés et verdis. La jupe (faces debout) est en planches verticales. Repère : centre de l'île.
uniform sampler2D bois : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec4 canal_bord = vec4(12.5, 17.5, 39.0, 28.0); // rives du canal, bord de la cité, changement de sens des planches
uniform vec2 port = vec2(-0.989, 0.145); // direction du bassin
uniform vec2 port_taille = vec2(7.5, 26.5);
varying vec3 lieu;
varying vec3 n0;

void vertex() {
	lieu = VERTEX;
	n0 = NORMAL;
	if (abs(NORMAL.y) > 0.5) {
		TANGENT = vec3(1.0, 0.0, 0.0);
		BINORMAL = vec3(0.0, 0.0, 1.0);
	} else {
		TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
		BINORMAL = vec3(0.0, 1.0, 0.0);
	}
}

float h(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

// Ligne sombre au bord d'une planche, qui s'efface de loin.
float fente(float d, float large, float fin) {
	return (1.0 - smoothstep(large, large + fin + 0.004, d)) * clamp(large * 2.6 / (large + fin), 0.15, 1.0);
}

void fragment() {
	bool dessus = abs(n0.y) > 0.5;
	float r = length(lieu.xz);
	vec2 q;       // x le long des planches, y en travers
	float cadre = 1.0; // distance à une poutre d'encadrement
	float zone = 0.0;
	vec2 travers = vec2(1.0, 0.0); // sens de la largeur des planches, dans le repère des tangentes
	if (dessus) {
		float secteurs = r < 15.0 ? 8.0 : 16.0;
		float w = 6.2831853 / secteurs;
		float a = atan(lieu.z, lieu.x);
		float k = floor(a / w + 0.5);
		vec2 e = vec2(cos(k * w), sin(k * w));
		q = vec2(dot(lieu.xz, vec2(-e.y, e.x)), dot(lieu.xz, e));
		cadre = (tan(w * 0.5) * q.y - abs(q.x)) * cos(w * 0.5) - 0.09;
		zone = k + secteurs;
		travers = e;
		if (q.y > canal_bord.w) {
			cadre = min(cadre, q.y - canal_bord.w - 0.12);
			q = q.yx;
			travers = vec2(-e.y, e.x);
			zone += 40.0;
		}
	} else {
		q = vec2(lieu.y, abs(n0.x) > abs(n0.z) ? lieu.z : lieu.x);
	}
	const float LARGE = 0.27;
	float rang = floor(q.y / LARGE);
	float cle = h(vec2(rang, zone));
	float longueur = dessus ? 3.4 + 2.2 * cle : 12.0;
	float x = q.x + cle * 9.0;
	float bout = floor(x / longueur);
	float id = h(vec2(rang + zone * 7.0, bout));
	vec2 uv = vec2(q.y * 0.55 + id * 7.0, x * 0.4 + id * 3.0);
	bool poutre = cadre < 0.0;
	if (poutre) {
		uv = lieu.xz * 0.4;
		id = 0.25;
	}
	vec3 c = texture(bois, uv).rgb;
	float fil = c.g;
	float fin = fwidth(q.y);
	float jy = LARGE * 0.5 - abs(fract(q.y / LARGE) - 0.5) * LARGE;
	float jx = longueur * 0.5 - abs(fract(x / longueur) - 0.5) * longueur;
	float joint = poutre ? 0.0 : max(fente(jy, 0.0025 + 0.0055 * id * id, fin) * (0.55 + 0.45 * id), fente(jx, 0.0035, fin) * 0.8);
	joint = max(joint, fente(abs(cadre), 0.005, fin));
	// Vieux bois gris, planches changées plus claires, d'autres presque noires.
	float gris = dot(c, vec3(0.33));
	c = mix(c, gris * vec3(1.06, 1.0, 0.9), 0.62);
	c *= 0.62 + 0.5 * id;
	if (id > 0.93) c *= vec3(1.35, 1.18, 0.95);
	if (id < 0.07) c *= 0.55;
	float grand = texture(bruit, lieu.xz * 0.021).r;
	float moyen = texture(bruit, lieu.xz * 0.11 + 0.4).r;
	float menu = texture(bruit, lieu.xz * 0.63).r;
	c *= mix(0.62, 1.2, smoothstep(0.35, 0.9, grand)) * mix(0.8, 1.08, moyen);
	// Clous rouillés sur les solives, et leur coulure.
	vec2 clou = vec2(abs(fract(q.x / 1.3) - 0.5) * 1.3, abs(jy - 0.055));
	float t = (1.0 - smoothstep(0.008, 0.012 + fin, length(clou))) * clamp(1.0 - fin * 30.0, 0.0, 1.0);
	c = mix(c, vec3(0.055, 0.035, 0.025), t * 0.9);
	c = mix(c, c * vec3(0.7, 0.5, 0.38), (1.0 - smoothstep(0.0, 0.09, length(clou * vec2(0.4, 1.0)))) * 0.45);
	float rugueux = 0.86 - 0.12 * fil;
	float eau = 0.0;
	if (dessus) {
		// Marqueterie sombre au pied du phare : une rose des vents goudronnée.
		float s = abs(fract(atan(lieu.z, lieu.x) / 0.785398 + 0.105) - 0.5) * 2.0;
		float pointe = mix(8.6, 5.7, s);
		float rose = smoothstep(pointe + 0.03, pointe - 0.03, r);
		float lisere = 1.0 - smoothstep(0.05, 0.09, abs(r - 9.1));
		c *= mix(vec3(1.0), vec3(0.42, 0.36, 0.33), max(rose, lisere) * mix(0.55, 1.0, smoothstep(0.5, 0.75, moyen)));
		// Là où tout le monde marche : plus clair, plus lisse, un peu de sable dans les fentes.
		float passage = max(1.0 - smoothstep(0.6, 2.6, abs(r - 19.4)), 1.0 - smoothstep(0.8, 3.0, abs(r - 10.4)));
		c *= 1.0 + 0.22 * passage * smoothstep(0.45, 0.8, menu);
		c = mix(c, vec3(0.42, 0.36, 0.27) * (0.7 + fil), smoothstep(0.8, 0.3, menu) * (1.0 - joint) * 0.16 * (1.0 - passage * 0.5));
		// Bords mouillés.
		float dp = dot(lieu.xz, port) > port_taille.y - 2.0 ? abs(abs(dot(lieu.xz, vec2(-port.y, port.x))) - port_taille.x) : 9.0;
		float quai = min(min(abs(r - canal_bord.x), abs(r - canal_bord.y)), min(canal_bord.z - r, dp));
		float humide = 1.0 - smoothstep(0.15, 1.5, quai + (moyen - 0.65) * 2.2);
		eau = smoothstep(0.875, 0.93, grand * 0.45 + moyen * 0.55 + (0.35 - fil) * 0.12);
		c = mix(c, c * vec3(0.52, 0.58, 0.42), humide * 0.75);
		c *= 1.0 - 0.5 * max(eau, humide * 0.4);
		rugueux = mix(mix(rugueux, 0.55, humide), 0.1, eau);
	} else {
		float algue = 1.0 - smoothstep(-0.1, 0.75, lieu.y + (menu - 0.65) * 1.3);
		float mouille = 1.0 - smoothstep(0.35, 0.95, lieu.y + (moyen - 0.65) * 0.8);
		c *= 0.62;
		c = mix(c, vec3(0.045, 0.07, 0.022) * (0.5 + menu), algue * 0.85);
		c *= 1.0 - 0.4 * mouille;
		rugueux = mix(rugueux, 0.42, mouille);
	}
	ALBEDO = c * (1.0 - 0.88 * joint);
	vec3 nm = texture(relief, uv).rgb;
	vec2 pente = nm.xy * 2.0 - 1.0;
	NORMAL_MAP = vec3((pente.x * travers + pente.y * vec2(-travers.y, travers.x)) * 0.5 + 0.5, nm.z);
	NORMAL_MAP_DEPTH = mix(1.25, 0.12, eau);
	ROUGHNESS = rugueux;
	SPECULAR = 0.4 * (1.0 - joint);
	AO = 1.0 - joint * 0.8;
}
