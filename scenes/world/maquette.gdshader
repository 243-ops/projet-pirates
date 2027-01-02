shader_type spatial;
// Maquette peinte à la main (scripts/maquette_royaume.gd) : pays vu du ciel, roche dans les pentes, plâtre qui accroche la lumière.
uniform sampler2D peinture : source_color, filter_linear_mipmap_anisotropic;

uniform vec3 roche_teinte = vec3(1.0);

varying vec3 lieu;
varying float pente;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lieu = VERTEX;
	pente = NORMAL.y;
}

void fragment() {
	vec3 c = texture(peinture, UV).rgb;
	float g = bruit(lieu.xz * 0.35) * 0.6 + bruit(lieu.xz * 1.3) * 0.4;
	float roche = smoothstep(0.8, 0.62, pente + g * 0.08) * step(1.0, lieu.y);
	c = mix(c, mix(vec3(0.2, 0.17, 0.14), vec3(0.42, 0.37, 0.31), bruit(vec2(lieu.y * 0.9, (lieu.x + lieu.z) * 0.12))) * roche_teinte, roche);
	ALBEDO = c * mix(0.78, 1.18, g);
	ROUGHNESS = mix(0.95, 0.8, g);
	SPECULAR = 0.3;
}
