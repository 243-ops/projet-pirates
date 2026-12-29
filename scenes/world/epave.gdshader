shader_type spatial;
// Bois d'épave (scripts/epave.gd) : gris et fendu par le soleil, noir et moussu là où la mer monte, coquillages, clous qui rouillent, sable
// resté sur le dessus. UV en mètres (x dans le fil du bois) ; UV2.x = tirage de la pièce ; UV2.y = 0 au bout cassé.
uniform sampler2D bois : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 peinture : source_color = vec3(0.3);
uniform float reste = 0.0;
varying vec3 monde;
varying vec3 normale;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 u = UV * vec2(0.42, 0.9) + vec2(UV2.x * 7.3, UV2.x * 3.7);
	vec3 b = texture(bois, u).rgb;
	float g = dot(b, vec3(0.3, 0.55, 0.15));
	vec2 q = (abs(normale.y) > 0.7 ? monde.xz : vec2(monde.x + monde.z, monde.y));
	float grand = texture(bruit, q * 0.09).r;
	float fin = texture(bruit, q * 0.61).r;
	// Fentes dans le fil du bois.
	float fente = texture(bruit, vec2(UV.x * 0.11 + UV2.x * 5.0, UV.y * 2.9 + UV2.x * 9.0)).r;
	fente = smoothstep(0.56, 0.66, fente);
	vec3 gris = mix(vec3(0.62, 0.6, 0.55), vec3(0.86, 0.76, 0.62), smoothstep(0.3, 0.7, grand)) * mix(0.62, 1.2, UV2.x);
	vec3 c = gris * (0.12 + g * 1.5);
	c *= 1.0 - 0.6 * fente;
	// Restes de peinture, écaillés.
	float ecaille = smoothstep(0.5, 0.58, grand * 0.55 + fin * 0.45 + 0.12 * UV2.x - fente * 0.2) * reste;
	c = mix(c, peinture * (0.35 + g * 1.6), ecaille * 0.8);
	// Bout cassé : bois plus clair et plus roux à cœur.
	float bout = 1.0 - smoothstep(0.0, 0.16, UV2.y + (g - 0.3) * 0.2);
	c = mix(c, vec3(0.42, 0.3, 0.2) * (0.3 + g * 1.7), bout * 0.55);
	// Clous qui pleurent la rouille, tous les 62 cm environ.
	vec2 n = vec2(abs(fract(UV.x / 0.62) - 0.5) * 0.62, abs(fract(UV.y / 0.29) - 0.5) * 0.29);
	float clou = smoothstep(0.03, 0.008, length(n - vec2(0.0, 0.05)));
	float pleure = smoothstep(0.035, 0.0, n.x) * smoothstep(0.35, 0.65, fin);
	c = mix(c, vec3(0.2, 0.075, 0.03) * (0.5 + g), max(clou, pleure * 0.45));
	// La mer monte jusque-là : bois noir, vert d'algue, colonies de coquillages.
	float h = monde.y + (grand - 0.5) * 1.5 + (fin - 0.5) * 0.5;
	float bas = 1.0 - smoothstep(1.5, 2.7, h);
	c *= mix(vec3(1.0), vec3(0.42, 0.4, 0.34), bas);
	float vert = smoothstep(0.42, 0.62, fin * 0.6 + grand * 0.4 + bas * 0.16) * (1.0 - smoothstep(1.7, 3.6, h));
	c = mix(c, vec3(0.115, 0.14, 0.045) * (0.4 + g * 1.8), vert * 0.8);
	vec2 cel = q * 17.0;
	vec2 id = floor(cel);
	vec2 de = texture(bruit, (id + 0.5) * vec2(0.0371, 0.0613)).rr;
	float r1 = length(fract(cel) - 0.5 - (de - 0.5) * 0.5);
	float taille = 0.2 + 0.25 * fract(de.x * 17.0);
	float colonie = smoothstep(0.5, 0.62, texture(bruit, q * 0.37 + 0.6).r) * (1.0 - smoothstep(1.6, 2.5, h));
	float bernacle = smoothstep(taille, taille - 0.1, r1) * step(0.35, fract(de.x * 31.0)) * colonie;
	c = mix(c, vec3(0.52, 0.5, 0.43) * mix(0.35, 1.0, smoothstep(0.02, 0.12, r1)), bernacle);
	// Sable et poussière de sel sur le dessus.
	float dessus = smoothstep(0.55, 0.9, normale.y) * smoothstep(0.38, 0.6, fin * 0.7 + (1.0 - g) * 0.4);
	c = mix(c, vec3(0.42, 0.38, 0.32) * (0.6 + g), dessus * 0.6);
	if (!FRONT_FACING) {
		c *= 0.6;
	}
	ALBEDO = c;
	ROUGHNESS = mix(0.94, 0.5, bas * (1.0 - bernacle));
	SPECULAR = 0.3;
	// Relief sans tangentes : repère tiré des dérivées d'écran.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	float det = ux.x * uy.y - ux.y * uy.x;
	if (abs(det) > 1e-12) {
		vec3 tg = normalize((dx * uy.y - dy * ux.y) * sign(det));
		vec3 bt = normalize((dy * ux.x - dx * uy.x) * sign(det));
		vec3 e = texture(relief, u).xyz * 2.0 - 1.0;
		e.xy *= 1.3;
		NORMAL = normalize(tg * e.x + bt * e.y + NORMAL * max(e.z, 0.35));
	}
}
