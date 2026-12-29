shader_type spatial;
// Pierre d'Aubemer (scripts/aubemer.gd), sortie de la mer après soixante ans : calcaire pâle en grandes dalles et en assises, joints pleins de vase,
// coulures d'algues, croûtes de balanes et de corail, flaques. `rond` = 1 : dalles et assises suivent les terrasses, autour de `centre`.
uniform sampler2D pierre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(0.86, 0.82, 0.72);
uniform vec2 centre = vec2(0.0);
uniform float rond = 0.0;
uniform float algues = 0.5;
uniform float taille = 1.0; // taille des blocs
varying vec3 lieu;
varying vec3 n;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 t = abs(n.y) > 0.6 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	TANGENT = (inverse(MODEL_MATRIX) * vec4(t, 0.0)).xyz;
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	bool plat = abs(n.y) > 0.6;
	vec2 d = lieu.xz - centre;
	float r = length(d);
	float a = atan(d.y, d.x);
	vec2 cote = normalize(vec2(n.z, -n.x) + vec2(1e-5, 0.0));
	vec2 pose = plat ? lieu.xz : vec2(mix(dot(lieu.xz, cote), a * floor(r + 0.5), rond), -lieu.y);
	// Blocs : p = position en blocs, d'où l'on tire le joint et la teinte de chacun.
	vec2 p;
	if (plat && rond > 0.5) {
		float rang = floor(r / (1.25 * taille));
		float nombre = max(6.0, floor(6.2832 * (rang + 0.5) * 1.25 / 1.9));
		p = vec2((a / 6.2832 + 0.5) * nombre + rang * 0.37, r / (1.25 * taille));
		p.x = mod(p.x, nombre);
	} else {
		vec2 g = plat ? vec2(1.1, 0.8) : vec2(1.15, 0.46);
		p = pose / (g * taille);
		p.x += 0.5 * mod(floor(p.y), 2.0);
	}
	vec2 f = fract(p);
	vec2 bord = min(f, 1.0 - f) * (plat ? vec2(1.7, 1.2) : vec2(1.15, 0.46)) * taille;
	float grain = texture(bruit, pose * 0.33).r;
	float grand = texture(bruit, pose * 0.021 + 0.3).r;
	float moyen = texture(bruit, pose * 0.09 + 0.6).r;
	float joint = 1.0 - smoothstep(0.004, 0.03, min(bord.x, bord.y) + (grain - 0.5) * 0.045);
	joint *= 1.0 - smoothstep(35.0, 90.0, length(VERTEX)) * 0.7;
	float h = hasard(floor(p));

	vec3 t = texture(pierre, pose * 0.33).rgb;
	float clair = dot(t, vec3(0.35, 0.5, 0.15));
	vec3 c = teinte * mix(vec3(1.0), vec3(1.05, 0.97, 0.86), h) * (0.42 + 1.35 * clair) * (0.8 + 0.3 * h) * (0.75 + 0.5 * grand);
	vec3 rel = texture(relief, pose * 0.33).rgb;
	float r1 = 0.88;

	// Coulures sombres le long des murs, sel blanc là où ça sèche déjà.
	float coule = plat ? 0.0 : smoothstep(0.52, 0.7, texture(bruit, vec2(pose.x * 0.32, pose.y * 0.022)).r * 0.75 + moyen * 0.3);
	c *= 1.0 - 0.4 * coule;
	c = mix(c, vec3(0.86, 0.85, 0.8) * (0.55 + 0.6 * clair), smoothstep(0.56, 0.74, grand * 0.6 + grain * 0.4) * 0.45);

	// Algues : dans les joints, au pied des murs, en plaques ; brunes, vertes ou rouille.
	float voile = smoothstep(0.62, 0.36, grand * 0.42 + moyen * 0.38 + grain * 0.2 + (0.5 - algues) * 0.34 - joint * 0.07 - coule * 0.05);
	vec3 vert = mix(vec3(0.13, 0.17, 0.055), vec3(0.055, 0.15, 0.1), smoothstep(0.4, 0.6, texture(bruit, pose * 0.013 + 0.1).r));
	vert = mix(vert, vec3(0.24, 0.12, 0.05), smoothstep(0.52, 0.66, texture(bruit, pose * 0.027 + 0.8).r) * 0.6);
	c = mix(c, vert * (0.5 + 1.3 * grain), voile * 0.82);
	r1 = mix(r1, 0.42, voile);

	// Corail encroûtant : rosettes rose orangé, et balanes en petits cratères blancs.
	float corail = smoothstep(0.63, 0.69, texture(bruit, pose * 0.12 + 0.17).r + (grain - 0.5) * 0.16) * smoothstep(0.42, 0.6, texture(bruit, pose * 0.011 + 0.55).r);
	c = mix(c, mix(vec3(0.62, 0.22, 0.16), vec3(0.72, 0.42, 0.2), h) * (0.5 + 0.9 * grain), corail * 0.55);
	// Trois tailles mêlées, serrées au cœur de la colonie, éparses au bord.
	vec2 b = (pose + 0.03 * vec2(grain, moyen)) * 24.0;
	vec2 cell = floor(b);
	float x = hasard(cell);
	float dist = length(fract(b) - 0.5 - 0.5 * vec2(x - 0.5, hasard(cell + 7.0) - 0.5)) / mix(0.35, 1.0, hasard(cell + 3.0));
	float dense = smoothstep(0.58, 0.8, texture(bruit, pose * 0.16 + 0.42).r + (grain - 0.5) * 0.3);
	float colonie = step(1.0 - dense * 0.8, x) * (1.0 - smoothstep(6.0, 16.0, length(VERTEX)));
	float balane = smoothstep(0.42, 0.34, dist) * colonie;
	c = mix(c, vec3(0.62, 0.6, 0.53) * mix(0.35, 1.0, smoothstep(0.08, 0.18, dist)), balane * 0.85);

	c = mix(c, mix(vert * 0.7, c * 0.45, 0.5), joint * 0.75);
	// Flaques dans les creux, et bas des quais trempé.
	float flaque = plat ? smoothstep(0.57, 0.62, texture(bruit, pose * 0.045 + 0.71).r * 0.8 + (0.5 - clair) * 0.25 + 0.06) * smoothstep(0.97, 0.995, n.y) : 0.0;
	float bas = 1.0 - smoothstep(0.3, 0.95, lieu.y + (moyen - 0.5) * 0.8);
	c = mix(c, c * vec3(0.4, 0.45, 0.45), max(flaque * 0.9, bas * 0.8));
	r1 = mix(mix(r1, 0.35, bas), 0.05, flaque);
	ALBEDO = c;
	NORMAL_MAP = mix(rel, vec3(0.5, 0.5, 1.0), flaque * 0.95);
	NORMAL_MAP_DEPTH = 1.3 + balane;
	ROUGHNESS = r1;
	SPECULAR = 0.45;
	AO = 1.0 - 0.45 * joint;
	AO_LIGHT_AFFECT = 0.4;
}
