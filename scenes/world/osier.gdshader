shader_type spatial;
render_mode cull_disabled;
// Osier tressé (chaume = false) et joncs couchés en rangs (chaume = true). UV en mètres.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 clair = vec3(0.55, 0.4, 0.22);
uniform vec3 sombre = vec3(0.2, 0.12, 0.06);
uniform bool chaume = false;
uniform float brin = 0.045;

void fragment() {
	float tache = texture(bruit, UV * 0.31).r;
	float fin = texture(bruit, UV * vec2(4.0, 1.3)).r;
	float loin = smoothstep(9.0, 30.0, -VERTEX.z);
	vec3 c;
	vec2 rel = vec2(0.0);
	float creux = 0.0;
	if (chaume) {
		// Rangs qui se recouvrent, brins couchés dans la pente, bouts inégaux.
		float t = UV.y + 0.05 * texture(bruit, vec2(UV.x * 1.9, 0.2)).r;
		float rang = fract(t / 0.34);
		float brins = texture(bruit, vec2(UV.x * 7.0, UV.y * 0.5 + floor(t / 0.34) * 0.37)).r;
		float brins2 = texture(bruit, vec2(UV.x * 19.0, UV.y * 0.9)).r;
		c = mix(sombre, clair, smoothstep(0.25, 0.7, brins * 0.6 + brins2 * 0.4));
		creux = smoothstep(0.16, 0.0, rang) * 0.75;
		rel = vec2((brins - 0.5) * 0.9 + (brins2 - 0.5) * 0.7, 0.35 * smoothstep(0.75, 1.0, rang));
	} else {
		float rang = UV.y / brin;
		float n = floor(rang);
		float v = fract(rang) * 2.0 - 1.0;
		float u = UV.x / (brin * 2.6) + 0.5 * mod(n, 2.0);
		float bosse = cos(fract(u) * 6.2832);
		float rond = sqrt(max(1.0 - v * v, 0.0));
		creux = (1.0 - rond) * 0.65 + 0.22 * (0.5 - 0.5 * bosse);
		float ton = texture(bruit, vec2(n * 0.137, floor(u) * 0.211)).r;
		c = mix(sombre, clair, clamp(ton * 1.1 + (fin - 0.45) * 0.5, 0.0, 1.0));
		rel = vec2(sin(fract(u) * 6.2832) * 0.45, v * 0.75);
	}
	creux = mix(creux, 0.25, loin);
	rel *= 1.0 - loin;
	c *= mix(1.12, 0.62, smoothstep(0.4, 0.75, tache)) * (1.0 - 0.8 * creux);
	ALBEDO = c;
	NORMAL_MAP = vec3(rel * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = 0.88;
	SPECULAR = 0.28;
}
