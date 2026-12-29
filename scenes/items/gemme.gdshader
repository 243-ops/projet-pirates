shader_type spatial;
// Pierres translucides (émeraude, diamant, ambre, sel…) : faces polies, éclats au cœur, bords clairs.
uniform vec3 teinte : source_color = vec3(0.1, 0.4, 0.2);
uniform vec3 bout : source_color = vec3(0.3, 0.8, 0.4);
uniform float feu = 0.5;        // lumière qui joue à l'intérieur
uniform float lueur = 0.0;      // clarté propre (cristaux des grottes)
uniform float rugueux = 0.07;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 lieu;
varying vec3 oeil;
varying vec3 face;

void vertex() {
	lieu = VERTEX;
	oeil = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	face = NORMAL;
}

void fragment() {
	vec3 vers = normalize(lieu - oeil);
	vec3 dedans = refract(vers, normalize(face), 0.62);
	// Deux plans de fêlures, plus ou moins profonds.
	vec3 a = lieu + dedans * 0.05;
	vec3 b = lieu + dedans * 0.13;
	float n1 = texture(bruit, a.xz * 3.1 + a.y * vec2(2.3, -1.7)).r;
	float n2 = texture(bruit, b.zy * 5.3 + b.x * vec2(-3.1, 2.9)).r;
	float fond = smoothstep(0.35, 0.75, n1 * 0.6 + n2 * 0.4);
	float eclat = smoothstep(0.60, 0.66, n2) * smoothstep(0.5, 0.7, n1);
	float rase = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(teinte, bout, clamp(fond + UV.y * 0.35, 0.0, 1.0));
	ALBEDO = c * 0.75;
	EMISSION = c * (fond * 0.10 + rase * 0.35 + eclat * 0.6) * feu + c * lueur * (0.35 + fond);
	ROUGHNESS = rugueux;
	SPECULAR = 0.85;
}
