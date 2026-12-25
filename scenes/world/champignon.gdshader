shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Champignons géants (scripts/champignon.gd). UV.y dit quelle partie on dessine :
// 0-1 dessus du chapeau (centre -> bord), 1-2 lamelles, 3-4 pied, 5-6 jupe.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 centre : source_color = vec3(0.6, 0.2, 0.2);
uniform vec3 bord : source_color = vec3(0.8, 0.4, 0.3);
uniform vec3 pied : source_color = vec3(0.86, 0.79, 0.66);
uniform vec3 lueur : source_color = vec3(1.0, 0.7, 0.35);
uniform float force_lueur = 0.5;
uniform float lamelles = 90.0;
uniform float points = 1.0;
uniform float grandeur = 1.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

vec3 hasard(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

// Verrues claires : des taches rondes irrégulières.
float verrues(vec3 p) {
	vec3 i = floor(p - 0.5);
	float v = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 h = hasard(c);
		v = max(v, 1.0 - smoothstep(0.14 + 0.16 * h.x, 0.2 + 0.17 * h.x, distance(p, c + 0.3 + 0.4 * h)));
	}
	return v;
}

void fragment() {
	float n = texture(bruit, local.xz * 0.21 / grandeur).r;
	float n2 = texture(bruit, vec2(UV.x * 5.0, local.y * 0.12 / grandeur)).r;
	vec3 c;
	float lum = 0.0;
	ROUGHNESS = 0.6;
	if (UV.y < 1.0) {
		float t = pow(UV.y, 1.4) + (n - 0.4) * 0.35;
		c = mix(centre, bord, clamp(t, 0.0, 1.0)) * (0.72 + 0.6 * n);
		// Fibres rayonnantes, plus visibles vers le bord.
		c *= 1.0 - 0.22 * smoothstep(0.4, 1.0, UV.y) * (0.5 + 0.5 * sin(UV.x * 6.2832 * lamelles * 0.5));
		float v = verrues(local * 1.05 / grandeur) * points * smoothstep(1.0, 0.75, UV.y);
		c = mix(c, vec3(0.93, 0.87, 0.74), v * 0.92);
		c = mix(c, bord * 1.25, smoothstep(0.95, 1.0, UV.y) * 0.6);
		ROUGHNESS = mix(0.38, 0.8, v);
		BACKLIGHT = bord * 0.35;
	} else if (UV.y < 2.0) {
		float l = mix(0.5 + 0.5 * cos(UV.x * 6.2832 * lamelles), 0.5, clamp(fwidth(UV.x) * lamelles * 2.5 - 0.3, 0.0, 1.0));
		float t = UV.y - 1.0;
		c = mix(pied * 0.32, pied * 0.72, l);
		c = mix(c, lueur, 0.15);
		lum = l * (0.35 + 0.65 * t) * force_lueur;
		BACKLIGHT = lueur * 0.5;
	} else if (UV.y < 4.5) {
		float t = UV.y - 3.0;
		float f = texture(bruit, vec2(UV.x * 3.0, t * 0.35)).r;
		c = pied * (0.42 + 0.55 * f) * mix(vec3(0.62, 0.55, 0.45), vec3(1.0), smoothstep(0.0, 0.3, t + (n2 - 0.4) * 0.3));
		lum = smoothstep(0.72, 1.0, t) * 0.25 * force_lueur;
		ROUGHNESS = 0.85;
	} else {
		c = mix(pied, bord, 0.25) * (0.75 + 0.5 * n2);
		BACKLIGHT = pied * 0.4;
	}
	ALBEDO = c;
	EMISSION = lueur * lum;
	SPECULAR = 0.4;
	RIM = 0.25;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
