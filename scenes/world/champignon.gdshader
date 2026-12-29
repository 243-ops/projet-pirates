shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Champignons géants (scripts/champignon.gd). UV = mètres le long de la surface ; UV2.x = tour, UV2.y = partie :
// 0-1 dessus du chapeau (centre -> bord), 1-2 dessous, 2-3 lamelles, 3-4 pied, 5-6 jupe, 7-8 verrues. COLOR.r = ombre.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D peau : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibres : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 centre : source_color = vec3(0.3, 0.1, 0.1);
uniform vec3 bord : source_color = vec3(0.5, 0.2, 0.1);
uniform vec3 pied : source_color = vec3(0.8, 0.7, 0.55);
uniform vec3 lueur : source_color = vec3(1.0, 0.7, 0.35);
uniform float force_lueur = 0.5;
uniform float humide = 0.4;
uniform bool pores = false;
// Répétitions de texture par mètre.
uniform float maille = 0.8;
uniform float moussu = 0.75;
uniform float nuit = 0.0;
varying vec3 local;
varying vec3 vers_haut;

void vertex() {
	local = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz;
	vers_haut = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float ombre = COLOR.r;
	vec2 u = UV * maille;
	float t = fract(UV2.y);
	float n = texture(bruit, u * 0.17).r;
	float n2 = texture(bruit, u * 0.71 + 0.37).r;
	vec3 c;
	vec3 lum = vec3(0.0);
	vec3 rel = vec3(0.5, 0.5, 1.0);
	float force = 1.0;
	float r = 0.8;
	float vert = 0.0;
	vec3 chair = pied * vec3(1.05, 1.0, 0.92);
	if (UV2.y < 1.0) {
		// Fibres couchées du centre vers le bord, taches, bord pâle et strié, morsures de limaces.
		float rayons = texture(bruit, vec2(UV2.x * 9.0, t * 0.55)).r;
		float fins = texture(bruit, vec2(UV2.x * 34.0, t * 1.3 + 0.2)).r;
		float g = clamp(pow(t, 1.5) + (n - 0.45) * 0.55 + (rayons - 0.45) * 0.5, 0.0, 1.0);
		c = mix(centre, bord, g) * (0.6 + 0.45 * n2 + 0.4 * fins);
		c = mix(c, mix(bord, chair, 0.45), smoothstep(0.9, 1.0, t + (fins - 0.5) * 0.12) * 0.75);
		float mordu = smoothstep(0.74, 0.86, texture(bruit, u * 0.43 + 0.61).r * 0.62 + n * 0.45 + 0.1 * (n2 - 0.5));
		c = mix(c, mix(bord, chair, 0.55) * (0.5 + 0.35 * n2), mordu * 0.8);
		rel = texture(peau, u * 0.8).rgb;
		force = 0.55 + 0.6 * mordu;
		r = mix(mix(0.72, 0.34, humide * smoothstep(0.25, 0.6, n)), 0.9, mordu);
		vert = moussu * smoothstep(0.5, 0.66, n * 0.6 + texture(bruit, u * 0.29 + 0.15).r * 0.5) * smoothstep(0.7, 0.93, vers_haut.y);
		BACKLIGHT = bord * 0.18;
	} else if (UV2.y < 2.0) {
		c = chair * mix(vec3(0.62, 0.5, 0.36), vec3(1.0), 0.4);
		if (pores) {
			// Une éponge de tubes serrés, jaune olive.
			vec2 q = u * 26.0 * maille;
			vec2 i = floor(q);
			vec2 f = fract(q) - 0.5;
			float trou = 1.0 - smoothstep(0.2, 0.42, length(f + 0.18 * sin(i.yx * 5.3)));
			trou = mix(trou, 0.35, clamp(fwidth(q.x) + fwidth(q.y) - 0.3, 0.0, 1.0));
			c = vec3(0.5, 0.43, 0.17) * (0.65 + 0.5 * n) * (1.0 - 0.6 * trou);
		} else {
			// De loin, les lamelles sont peintes.
			float l = 0.5 + 0.5 * cos(UV2.x * 6.2832 * 70.0);
			c *= mix(l, 0.6, clamp(fwidth(UV2.x) * 180.0 - 0.3, 0.0, 1.0)) * 0.8 + 0.2;
		}
		c *= ombre;
		lum = lueur * (0.12 + 0.3 * t);
	} else if (UV2.y < 3.0) {
		c = mix(chair, bord, 0.12) * (0.72 + 0.4 * n2) * ombre;
		c = mix(c, c * vec3(0.6, 0.42, 0.28), smoothstep(0.5, 0.75, n));
		lum = lueur * ombre * (0.25 + 0.5 * t);
		BACKLIGHT = chair * 0.5;
		r = 0.7;
	} else if (UV2.y < 4.5) {
		vec2 v = UV * maille;
		float f = texture(bruit, vec2(v.x * 1.1, v.y * 0.13)).r;
		float fin = texture(bruit, vec2(v.x * 3.7, v.y * 0.4)).r;
		c = pied * (0.36 + 0.3 * smoothstep(0.1, 1.1, f) + 0.22 * smoothstep(0.1, 1.2, fin));
		c *= 0.72 + 0.4 * texture(bruit, vec2(UV.x * 2.3, UV.y * 0.21)).r;
		// Mèches brunes soulevées, plus serrées vers le bas.
		float meche = smoothstep(0.7, 0.98, fin * 0.6 + n * 0.5 + 0.08 * (1.0 - t));
		c = mix(c, mix(pied * vec3(0.5, 0.38, 0.26), bord * 0.8, 0.35), meche * 0.7);
		c *= mix(0.55, 1.0, ombre);
		rel = texture(fibres, vec2(UV.x * 0.8, UV.y * 0.45)).rgb;
		force = 1.3;
		// Terre remontée par la pluie, puis mousse.
		float haut = local.y * maille / 0.8 + (n2 - 0.5) * 0.9;
		c = mix(vec3(0.075, 0.052, 0.033) * (0.7 + 0.7 * n2), c, smoothstep(0.0, 0.75, haut));
		vert = moussu * smoothstep(0.52, 0.78, n * 0.42 + n2 * 0.24 + 0.42 * (1.0 - smoothstep(0.2, 3.4, haut)));
		lum = lueur * smoothstep(0.8, 1.0, t) * 0.12;
		r = 0.88;
	} else if (UV2.y < 6.5) {
		c = mix(pied, bord, 0.2 + 0.25 * t) * (0.55 + 0.5 * n2 + 0.2 * texture(bruit, vec2(UV2.x * 14.0, t * 0.2)).r) * mix(0.6, 1.0, ombre);
		rel = texture(fibres, UV.yx * maille).rgb;
		BACKLIGHT = pied * 0.35;
	} else {
		c = pied * vec3(1.0, 0.95, 0.84) * (0.6 + 0.5 * n2) * mix(0.5, 1.0, ombre);
		c = mix(c, c * vec3(0.55, 0.48, 0.38), smoothstep(0.45, 0.7, n));
		rel = texture(peau, u * 1.7).rgb;
		r = 0.95;
	}
	if (vert > 0.01) {
		vec3 m = texture(mousse, UV * 0.55 * max(maille, 0.8)).rgb;
		vert = smoothstep(0.3, 0.6, vert + (m.g - 0.35) * 0.7);
		c = mix(c, m * vec3(0.36, 0.42, 0.2), vert);
		rel = mix(rel, texture(mousse_relief, UV * 0.55 * max(maille, 0.8)).rgb, vert);
		force = mix(force, 1.5, vert);
		r = mix(r, 0.95, vert);
	}
	ALBEDO = c;
	EMISSION = lum * force_lueur * (0.015 + 0.8 * nuit);
	NORMAL_MAP = rel;
	NORMAL_MAP_DEPTH = force;
	ROUGHNESS = r;
	SPECULAR = 0.4;
	AO = mix(0.4, 1.0, ombre);
	AO_LIGHT_AFFECT = 0.35;
}
