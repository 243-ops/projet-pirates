shader_type sky;
// Ciel dessiné par le jeu : dégradé, soleil, lune, étoiles et nuages qui passent.
// Les couleurs sont réglées par scripts/cycle_jour.gd selon l'heure et la mer où l'on navigue.

uniform vec3 zenith : source_color = vec3(0.10, 0.32, 0.75);
uniform vec3 horizon : source_color = vec3(0.62, 0.82, 0.95);
uniform vec3 halo : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 nuage_clair : source_color = vec3(1.0);
uniform vec3 nuage_sombre : source_color = vec3(0.55, 0.64, 0.76);
uniform vec3 soleil = vec3(0.3, 0.6, 0.4);
uniform float nuit = 0.0;
uniform float couverture = 0.5;
uniform vec2 vent = vec2(0.0);
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;

float nuages(vec2 p) {
	float n = texture(bruit, p * 0.10 + vent).r * 0.56;
	n += texture(bruit, p * 0.27 + vent * 1.6).r * 0.28;
	n += texture(bruit, p * 0.80 + vent * 2.6).r * 0.12;
	n += texture(bruit, p * 2.1 + vent * 3.4).r * 0.06;
	return n;
}

float hasard(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 s = normalize(soleil);
	float vers_soleil = max(dot(d, s), 0.0);
	vec3 c = mix(horizon, zenith, pow(h, 0.48));
	// Le côté du couchant s'embrase, l'autre reste bleu.
	c += halo * pow(vers_soleil, 5.0) * 0.38 * (1.0 - nuit) * (1.0 - h * 0.6);
	if (!AT_CUBEMAP_PASS) {
		// Étoiles et lune.
		if (nuit > 0.02) {
			vec3 grille = floor(d * 150.0);
			float e = hasard(grille);
			vec3 centre = fract(d * 150.0) - 0.5;
			float point = smoothstep(0.38, 0.05, length(centre));
			c += vec3(0.85, 0.92, 1.0) * step(0.9955, e) * point * nuit * (0.6 + 0.4 * sin(TIME * 2.0 + e * 900.0)) * smoothstep(0.02, 0.2, d.y) * 1.6;
			float lune = dot(d, -s);
			c += vec3(0.95, 0.97, 1.0) * (smoothstep(0.99935, 0.9995, lune) * 1.7 + pow(max(lune, 0.0), 420.0) * 0.35) * nuit;
		}
		c += halo * smoothstep(0.99955, 0.9998, vers_soleil) * 14.0 * (1.0 - nuit);
		c += halo * pow(vers_soleil, 500.0) * 0.9 * (1.0 - nuit);
	}
	if (d.y > 0.015) {
		vec2 p = d.xz / (d.y + 0.16);
		float n = nuages(p);
		float masse = smoothstep(couverture, couverture + 0.19, n);
		// Éclairage : on compare l'épaisseur un peu plus loin vers le soleil.
		float n2 = nuages(p + s.xz / (abs(s.y) + 0.5) * 0.16);
		float ombre = clamp((n2 - n) * 4.5 + 0.42 + (n - couverture) * 1.1, 0.0, 1.0);
		vec3 nuage = mix(nuage_clair, nuage_sombre, ombre);
		nuage += halo * pow(vers_soleil, 10.0) * 0.5 * (1.0 - masse * 0.6) * (1.0 - nuit);
		float bas = smoothstep(0.015, 0.16, d.y);
		c = mix(c, mix(horizon, nuage, 0.35 + 0.65 * bas), masse * (0.35 + 0.6 * bas));
	} else {
		c = mix(c, horizon * 0.75, smoothstep(0.0, -0.3, d.y));
	}
	COLOR = c;
}
