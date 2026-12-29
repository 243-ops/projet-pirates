shader_type spatial;
render_mode cull_disabled;
// Matière des ressources à ramasser : deux teintes fondues (UV2.y), taches, stries, reflets de nacre, vent.
uniform vec3 teinte : source_color = vec3(0.5);
uniform vec3 bout : source_color = vec3(0.5);
uniform float bascule = 0.5;      // où l'on passe de teinte à bout le long de UV2.y
uniform float fondu = 0.5;
uniform float taches = 0.3;
uniform float stries = 0.0;       // barbes des plumes, fibres
uniform float rugueux = 0.8;
uniform float metal = 0.0;
uniform float nacre = 0.0;        // reflets changeants
uniform float relief = 0.3;     // creux et bosses du grain
uniform float lueur = 0.0;      // clarté propre, la nuit (herbe de lune)
uniform float jour = 0.0;         // lumière à travers la matière
uniform float vent = 0.0;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 lieu;

void vertex() {
	lieu = VERTEX;
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = max(VERTEX.y, 0.0);
	float r = sin(TIME * 1.7 + o.x * 0.4 + o.z * 0.3) * 0.6 + sin(TIME * 3.9 + o.x + VERTEX.x * 9.0) * 0.25 + 0.3;
	VERTEX.xz += vec2(0.8, 0.45) * r * h * h * vent;
}

float grain(vec3 p) {
	return texture(bruit, p.xz * 6.0 + p.y * vec2(4.0, -5.0)).r + texture(bruit, p.zx * 14.0 - p.y * vec2(13.0, 9.0)).r * 0.5;
}

void fragment() {
	float n = texture(bruit, lieu.xz * 2.7 + lieu.y * vec2(1.9, 2.3)).r;
	float f = texture(bruit, lieu.zx * 13.0 + lieu.y * vec2(11.0, 7.0)).r;
	vec3 c = mix(teinte, bout, smoothstep(bascule - fondu * 0.5, bascule + fondu * 0.5, UV2.y + (n - 0.5) * 0.25));
	c *= 1.0 + (n - 0.5) * 2.0 * taches + (f - 0.5) * taches;
	float s = sin(UV2.y * 420.0 + abs(UV2.x) * 60.0) * 0.5 + 0.5;
	c *= 1.0 - stries * 0.45 * s;
	// Relief : on penche la normale selon le grain, sans texture en plus.
	float loin = smoothstep(9.0, 3.0, -VERTEX.z) * relief;
	if (loin > 0.0) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		float g = grain(lieu);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 pente = sign(det) * ((grain(lieu + dFdx(lieu)) - g) * r1 + (grain(lieu + dFdy(lieu)) - g) * r2);
		NORMAL = normalize(abs(det) * NORMAL - pente * 0.006 * loin + NORMAL * 1e-9);
	}
	float rase = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 arc = 0.5 + 0.5 * cos(6.2832 * (rase * 1.6 + n * 1.3 + vec3(0.0, 0.33, 0.67)));
	c = mix(c, c * (0.75 + arc * 0.5), nacre);
	ALBEDO = clamp(c, 0.0, 1.0);
	ROUGHNESS = clamp(rugueux + (f - 0.5) * 0.3, 0.05, 1.0);
	METALLIC = metal * smoothstep(0.3, 0.6, n + 0.15);
	SPECULAR = 0.4;
	EMISSION = c * lueur;
	BACKLIGHT = c * jour;
}
