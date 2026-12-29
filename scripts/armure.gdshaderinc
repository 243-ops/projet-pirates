uniform int genre = 2;
uniform vec3 couleur : source_color = vec3(0.6);
uniform vec3 bordure : source_color = vec3(0.6);

float alea(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(alea(i), alea(i + vec2(1, 0)), f.x), mix(alea(i + vec2(0, 1)), alea(i + vec2(1, 1)), f.x), f.y);
}

float anneau(vec2 p) {
	// Un anneau penché : bosse de fil autour d'un trou.
	float d = abs(length(p) - 0.36);
	return max(0.0, 1.0 - d / 0.16);
}

// Relief (m) : mailles, clous, coups de marteau.
float relief(vec2 uv, float bord) {
	float h = 0.0;
	if (genre == 0) {
		vec2 c = uv / 0.042;
		c.x += 0.5 * mod(floor(c.y), 2.0);
		float d = length(fract(c) - 0.5) * 0.042;
		h += 0.0035 * sqrt(max(0.0, 1.0 - pow(d / 0.0085, 2.0)));
		h += 0.0007 * bruit(uv * 260.0);
	} else if (genre == 1) {
		vec2 c = uv / vec2(0.0125, 0.0105);
		c.x += 0.5 * mod(floor(c.y), 2.0);
		vec2 f = fract(c) - 0.5;
		float a = anneau(f);
		vec2 g = uv / vec2(0.0125, 0.0105) + vec2(0.25, 0.5);
		g.x += 0.5 * mod(floor(g.y), 2.0);
		h += 0.002 * max(a, 0.8 * anneau(fract(g) - 0.5));
	} else if (genre == 2) {
		h += 0.0012 * bruit(uv * 38.0) + 0.0002 * bruit(uv * 190.0);
		h += 0.0016 * smoothstep(0.013, 0.008, bord);
	} else if (genre == 4) {
		// Matelassé : losanges piqués.
		vec2 c = vec2(uv.x + uv.y, uv.x - uv.y) / 0.034;
		vec2 f = abs(fract(c) - 0.5);
		h += 0.004 * (1.0 - pow(max(f.x, f.y) * 2.0, 4.0));
	} else {
		h += 0.0007 * bruit(uv * 260.0) + 0.0012 * smoothstep(0.007, 0.003, bord);
	}
	return h;
}

void fragment() {
	vec2 uv = UV;
	float bord = UV2.x;
	float net = clamp(1.0 - (length(fwidth(uv)) - 0.0025) / 0.006, 0.0, 1.0);
	float e = max(0.0006, length(fwidth(uv)) * 0.5);
	float h = relief(uv, bord);
	vec2 pente = vec2(relief(uv + vec2(e, 0.0), bord) - h, relief(uv + vec2(0.0, e), bord) - h) / e;
	pente += vec2(0.0, 0.0);
	vec3 n = normalize(vec3(-pente * net, 1.0));
	NORMAL_MAP = vec3(n.x, -n.y, n.z) * 0.5 + 0.5;
	float sale = bruit(uv * 14.0) * 0.6 + bruit(uv * 45.0) * 0.4;
	vec3 c = couleur;
	float metal = 0.0;
	float rugueux = 0.62;
	if (genre == 0) {
		float clou = smoothstep(0.0009, 0.0016, h) * mix(0.5, 1.0, net);
		c = mix(couleur * (0.7 + 0.6 * sale), bordure, clou);
		metal = clou * 0.8;
		rugueux = mix(0.6, 0.32, clou);
		float couture = smoothstep(0.011, 0.007, bord);
		c = mix(c, couleur * 0.55, couture);
	} else if (genre == 1) {
		float creux = mix(0.55, smoothstep(0.0, 0.0012, h), net);
		c = couleur * mix(0.16, 1.0, creux) * (0.8 + 0.35 * sale);
		metal = 0.75;
		rugueux = 0.42;
	} else if (genre == 2) {
		float liseret = smoothstep(0.0125, 0.0105, bord);
		c = mix(couleur * (0.78 + 0.32 * sale), bordure * (0.85 + 0.25 * sale), liseret);
		c *= mix(1.0, 0.45, smoothstep(0.0035, 0.0, abs(bord - 0.014)));
		metal = 0.78;
		rugueux = mix(0.3, 0.56, sale);
	} else {
		c = couleur * (0.7 + 0.6 * sale);
	}
	ALBEDO = c;
	METALLIC = metal;
	ROUGHNESS = rugueux;
	SPECULAR = 0.5;
}
