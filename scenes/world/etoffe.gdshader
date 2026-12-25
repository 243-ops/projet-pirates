shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Tapis, tentures et bannières tissés : bordures, losanges, emblème de coquillage, trame et usure.
// UV de 0 à 1 (y = 0 en haut), UV2 en mètres.

uniform vec3 fond : source_color = vec3(0.4, 0.06, 0.07);
uniform vec3 motif : source_color = vec3(0.85, 0.62, 0.28);
uniform vec3 second : source_color = vec3(0.08, 0.12, 0.25);
// 0 rideau uni, 1 tapis, 2 bannière à la coquille.
uniform int genre = 0;
uniform vec2 taille = vec2(2.0, 3.0);
uniform sampler2D tissu : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;

float trait(float d, float e) {
	float f = fwidth(d) + 0.001;
	return 1.0 - smoothstep(e - f, e + f, abs(d));
}

float plein(float d) {
	float f = fwidth(d) + 0.001;
	return 1.0 - smoothstep(-f, f, d);
}

// Coquillage en éventail, 1 = encre.
float coquille(vec2 p) {
	p.y += 0.35;
	float r = length(p);
	float a = atan(p.x, p.y);
	float bord = 0.78 + 0.05 * abs(cos(a * 7.0));
	float eventail = plein(max(r - bord, abs(a) - 1.15));
	float cotes = smoothstep(0.1, 0.3, abs(sin(a * 7.0)) * r * 1.6);
	float arc = 1.0 - trait(r - 0.52, 0.018);
	float pied = plein(max(abs(p.x) - 0.2 + p.y * 0.4, abs(p.y + 0.02) - 0.08));
	return max(eventail * mix(1.0, cotes, step(0.14, r)) * arc, pied);
}

void fragment() {
	vec2 m = UV * taille;
	vec2 b = min(m, taille - m);
	float bord = min(b.x, b.y);
	float use = texture(bruit, UV2 * 0.31).r;
	vec3 c = fond;
	if (genre == 1) {
		vec2 g = (m - taille * 0.5);
		// Semis de losanges emboîtés.
		vec2 q = abs(fract(g / vec2(0.62, 0.62) + 0.5) - 0.5) * 0.62;
		float l = q.x + q.y;
		c = mix(c, second, plein(l - 0.2));
		c = mix(c, motif, trait(l - 0.2, 0.012));
		c = mix(c, motif, plein(l - 0.05));
		c = mix(c, mix(fond, second, 0.5), trait(l - 0.27, 0.01));
		// Bordure en trois bandes, avec une frise de vagues.
		c = mix(c, second, plein(bord - 0.26));
		float s = b.x < b.y ? m.y : m.x;
		float onde = 0.13 + 0.035 * sin(s * 6.2831 / 0.24);
		c = mix(c, motif, trait(bord - onde, 0.018));
		c = mix(c, motif, trait(bord - 0.255, 0.012));
		c = mix(c, motif, trait(bord - 0.035, 0.012));
	} else if (genre == 2) {
		float e = min(b.x, m.y);
		c = mix(c, second, plein(e - 0.09));
		c = mix(c, motif, trait(e - 0.1, 0.012));
		vec2 p = (m - vec2(taille.x * 0.5, taille.y * 0.36)) / (taille.x * 0.36);
		p.y = -p.y;
		c = mix(c, motif, coquille(p));
		for (int i = 0; i < 3; i++) {
			float y = m.y - taille.y * 0.66 - float(i) * 0.11;
			float o = 0.028 * sin(m.x * 6.2831 / 0.3 + float(i));
			c = mix(c, motif, trait(y - o, 0.014) * step(0.2, b.x));
		}
		// Bas en deux pointes.
		if (UV.y > 0.86 + 0.14 * abs(UV.x - 0.5) * 2.0 + 0.0) discard;
	} else {
		c = mix(c, motif, plein(taille.y - m.y - 0.09) * 0.9);
	}
	c *= 0.72 + 0.5 * use;
	ALBEDO = c;
	BACKLIGHT = c * (genre == 1 ? 0.0 : 0.25);
	NORMAL_MAP = texture(tissu, UV2 * 2.2).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
