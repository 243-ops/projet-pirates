shader_type spatial;
render_mode cull_disabled;
// Vieille voile : trame, taches de sel et d'humidité, pièces cousues, bord effiloché, frisson du vent.
// UV en mètres sur la toile ; UV2.y = liberté au vent (0 = tendu) ; UV2.x = distance au bord libre, en mètres.
uniform sampler2D trame : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte = vec3(0.56, 0.47, 0.33);
uniform float pieces = 1.0;
uniform bool pavillon = false;
uniform vec2 taille = vec2(1.9, 1.2);

void vertex() {
	float t = TIME * 3.1 + UV.x * 2.6;
	VERTEX += NORMAL * UV2.y * (sin(t) * 0.09 + sin(t * 1.9 + UV.y * 3.0) * 0.035);
}

float mouette(vec2 p) {
	// Deux ailes et une lame : l'emblème des naufrageurs du Récif.
	float a = abs(p.x);
	float aile = abs(p.y - 0.12 - 0.24 * sin(a * 7.5) * (1.0 - a * 0.9)) - 0.045 * smoothstep(0.5, 0.05, a) - 0.006;
	float f = smoothstep(0.012, -0.012, max(aile, a - 0.5));
	float lame = max(abs(p.x) - 0.035 * smoothstep(-0.42, -0.2, p.y), max(p.y - 0.1, -0.42 - p.y));
	return max(f, smoothstep(0.012, -0.012, lame));
}

void fragment() {
	float sale = texture(bruit, UV * 0.23).r;
	float fin = texture(bruit, UV * 1.7).r;
	vec3 c = teinte * mix(0.6, 1.15, smoothstep(0.2, 0.8, sale)) * mix(0.88, 1.1, fin);
	// Laizes cousues tous les 60 cm.
	float laize = abs(fract(UV.x / 0.6) - 0.5) * 0.6;
	c *= mix(0.72, 1.0, smoothstep(0.004, 0.016, 0.3 - laize));
	// Pièces rapportées, avec leur couture.
	vec2 q = UV / vec2(0.95, 0.8);
	vec2 id = floor(q);
	vec2 de = texture(bruit, (id + 0.5) * vec2(0.137, 0.219)).rr;
	vec2 loin = abs(fract(q) - vec2(0.42, 0.55)) * vec2(0.95, 0.8) - vec2(0.17, 0.14) * (0.7 + de.x);
	float bord = max(loin.x, loin.y);
	float piece = step(0.52, de.x) * pieces;
	c = mix(c, c * mix(vec3(0.62, 0.55, 0.5), vec3(1.25, 1.2, 1.1), step(0.6, de.x)), piece * step(bord, 0.0));
	float points = step(abs(bord + 0.014), 0.0035) * step(0.5, fract((UV.x + UV.y) * 28.0));
	c = mix(c, vec3(0.08, 0.06, 0.05), piece * points * 0.8);
	if (pavillon) {
		float e = mouette((UV - taille * 0.5) / taille.y * vec2(1.0, -1.0)) * smoothstep(0.25, 0.45, fin);
		c = mix(c, vec3(0.62, 0.58, 0.48) * mix(0.7, 1.1, sale), e);
	}
	ALBEDO = c;
	ALPHA = step((fin - 0.32) * 0.34, UV2.x) * (1.0 - step(0.79, texture(bruit, UV * 0.5 + 0.3).r) * step(0.01, UV2.y));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL_MAP = texture(trame, UV * 4.0).xyz;
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = 0.96;
	SPECULAR = 0.15;
	BACKLIGHT = c * 0.35;
}
