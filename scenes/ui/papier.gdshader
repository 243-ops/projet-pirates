shader_type canvas_item;
// Papier d'une fiche de recherche : grain, taches, plis, bords mangés, quatre trous de clou.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec2 taille = vec2(420.0, 600.0);
uniform float age = 0.5;

void fragment() {
	vec2 p = UV * taille;
	float gros = texture(bruit, p / 610.0).r;
	float fin = texture(bruit, p / 95.0 + 0.37).r;
	vec3 c = mix(vec3(0.80, 0.68, 0.47), vec3(0.93, 0.84, 0.65), smoothstep(0.25, 0.75, gros));
	c *= 0.92 + 0.14 * fin;
	vec2 b = min(p, taille - p);
	float bord = min(b.x, b.y);
	c = mix(c * vec3(0.55, 0.42, 0.28), c, smoothstep(0.0, 34.0 + 30.0 * gros, bord));
	// Deux plis en croix.
	float pli = min(abs(p.x - taille.x * 0.5), abs(p.y - taille.y * 0.5));
	c *= 1.0 - 0.13 * exp(-pli * 0.7) + 0.05 * exp(-abs(pli - 2.0));
	// Une auréole de chope.
	float rond = abs(length(p - taille * vec2(0.83, 0.8)) - 42.0);
	c *= 1.0 - 0.16 * age * smoothstep(4.0, 1.0, rond) * smoothstep(0.35, 0.6, gros);
	float ronge = (fin - 0.45) * 9.0 + (gros - 0.5) * 9.0 + 3.5;
	float a = smoothstep(ronge, ronge + 1.4, bord);
	vec2 coin = min(p, taille - p);
	a *= smoothstep(2.4, 3.4, length(coin - vec2(17.0)));
	COLOR = vec4(c, a);
}
