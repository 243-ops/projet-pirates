shader_type spatial;
render_mode cull_disabled;
// Écaille de la Vieille Dormeuse (scripts/ecailles.gd) : corne translucide, flammes d'ambre et taches brunes, polie. `nuit` : la lampe
// allumée derrière la traverse. `vive` : plaque sciée depuis peu, plus claire.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float nuit = 0.0;
uniform float vive = 0.0;
varying vec3 lieu;
varying vec3 objet;

void vertex() {
	lieu = VERTEX;
	objet = MODEL_MATRIX[3].xyz;
}

void fragment() {
	// UV : en travers (0 à 1), le long. UV2.x : hasard de l'écaille.
	vec2 p = (UV - 0.5) * vec2(1.0, 1.3) + UV2.x * vec2(7.3, 3.1);
	float t = texture(bruit, p * 0.42).r;
	float f = texture(bruit, p * vec2(1.5, 0.5) + 0.3).r;
	float m = smoothstep(0.42, 0.62, t * 0.6 + f * 0.4 + (UV2.x - 0.5) * 0.12);
	vec3 brun = mix(vec3(0.055, 0.022, 0.01), vec3(0.16, 0.07, 0.025), f);
	vec3 miel = mix(vec3(0.42, 0.18, 0.04), vec3(0.74, 0.42, 0.12), smoothstep(0.35, 0.65, f));
	vec3 c = mix(miel, brun, m * (1.0 - vive * 0.55));
	c = mix(c, vec3(0.8, 0.56, 0.28), vive * 0.35);
	// Cernes et bord poli, plus clair.
	float bord = max(abs(UV.x - 0.5) * 2.0, UV.y);
	c *= 0.82 + 0.18 * sin(bord * 34.0 + t * 7.0);
	c = mix(c, vec3(0.55, 0.36, 0.16), smoothstep(0.9, 1.0, bord) * 0.5);
	c *= mix(0.65, 1.1, smoothstep(0.25, 0.6, texture(bruit, lieu.xz * 0.9 + lieu.y).r));
	ALBEDO = c * mix(0.72, 0.9, vive);
	ROUGHNESS = mix(0.42, 0.68, f);
	SPECULAR = 0.4;
	BACKLIGHT = miel * 0.3;
	float souffle = 0.85 + 0.15 * sin(TIME * 0.8 + objet.x + objet.z);
	EMISSION = miel * miel * (1.0 - m * 0.86) * nuit * souffle * 1.5;
}
