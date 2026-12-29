shader_type spatial;
// Vieilles matières des intérieurs : bois ou dalles scannés, assombris dans les coins, noircis de suie en haut,
// polis par les pas au milieu. UV en mètres : y le long du fil du bois (ou x si `couche`).
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rugosite : repeat_enable, filter_linear_mipmap;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte = vec3(1.0);
uniform float echelle = 0.5;
// Les UV donnent la longueur en premier.
uniform bool couche = false;
// Dans la texture, le fil du bois court selon u.
uniform bool fil_u = false;
// Sans UV utiles (formes simples) : plaque la texture d'après la position.
uniform bool plaque = false;
uniform float poli = 0.4;
uniform float profondeur = 1.0;
// Demi-largeur, hauteur et demi-profondeur de la pièce (0 : pas de pièce, pas de crasse).
instance uniform vec3 piece = vec3(0.0);
varying vec3 ici;
varying vec3 face;

void vertex() {
	ici = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec3 a = abs(face);
	vec2 m = couche ? UV.yx : UV;
	if (plaque || UV == vec2(0.0)) m = a.y > max(a.x, a.z) ? ici.zx : (a.x > a.z ? ici.yz : ici.yx);
	vec2 uv = (fil_u ? m.yx : m) * echelle;
	vec3 c = texture(couleur, uv).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.4) * teinte;
	float gros = texture(bruit, m * 0.21).r;
	float menu = texture(bruit, m.yx * 0.9 + 0.3).r;
	c *= 0.68 + 0.64 * gros;
	float r = texture(rugosite, uv).r;
	float passage = poli;
	if (piece.x > 0.0) {
		float mur = min(piece.x - abs(ici.x), piece.z - abs(ici.z)) + (menu - 0.5) * 0.5;
		if (a.y > 0.7) {
			c *= mix(0.42, 1.0, smoothstep(-0.05, 0.75, mur));
			passage *= smoothstep(0.2, 1.4, mur);
		} else {
			c *= mix(0.5, 1.0, smoothstep(0.0, 0.7, ici.y + (menu - 0.5) * 0.5));
		}
		c *= mix(1.0, 0.55, smoothstep(piece.y - 1.1, piece.y, ici.y));
	}
	// Relief posé sans tangentes : on les retrouve d'après la variation des UV.
	vec3 n = texture(relief, uv).rgb * 2.0 - 1.0;
	n.xy *= profondeur;
	vec3 p1 = dFdx(VERTEX);
	vec3 p2 = dFdy(VERTEX);
	vec2 u1 = dFdx(uv);
	vec2 u2 = dFdy(uv);
	vec3 q2 = cross(p2, NORMAL);
	vec3 q1 = cross(NORMAL, p1);
	vec3 t = q2 * u1.x + q1 * u2.x;
	vec3 b = q2 * u1.y + q1 * u2.y;
	float k = max(dot(t, t), dot(b, b));
	if (k > 1e-14) {
		k = inversesqrt(k);
		NORMAL = normalize(t * k * n.x + b * k * n.y + NORMAL * max(n.z, 0.2));
	}
	ALBEDO = c;
	ROUGHNESS = clamp(mix(0.55 + 0.45 * r, 0.22 + 0.5 * r, passage * (0.4 + 0.8 * gros)), 0.12, 1.0);
	SPECULAR = 0.28;
}
