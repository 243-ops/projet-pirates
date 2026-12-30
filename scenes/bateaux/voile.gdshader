shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Voile de navire. UV = 0..1 sur la voile, UV2 = mètres. Laizes cousues, ris, taches, emblème, déchirures.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D tissu : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 couleur : source_color = vec3(0.9, 0.85, 0.72);
uniform vec3 rayure : source_color = vec3(0.6, 0.15, 0.12);
uniform float rayures = 0.0;
uniform int embleme = 0; // 1 rose des vents, 2 gueule de murène, 3 sceau de l'Amirauté
uniform vec3 encre : source_color = vec3(0.12, 0.2, 0.32);
uniform float dechirure = 0.0;
uniform float flottement = 0.03;
void vertex() {
	float libre = sin(UV.x * PI) * UV.y;
	float phase = UV.x * 5.0 + UV.y * 4.0 - TIME * 2.6 + VERTEX.y * 0.4;
	VERTEX += NORMAL * sin(phase) * flottement * (flottement > 0.1 ? UV.x * 1.5 : libre);
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.01), NORMAL));
	BINORMAL = cross(NORMAL, TANGENT);
}
float etoile(vec2 p, float n, float r, float creux) {
	float a = atan(p.x, p.y);
	float s = PI / n;
	a = abs(mod(a + s, 2.0 * s) - s);
	vec2 q = length(p) * vec2(sin(a), cos(a));
	vec2 b = r * creux * vec2(sin(s), cos(s));
	vec2 e = vec2(0.0, r);
	vec2 n2 = normalize(vec2(-(b.y - e.y), b.x - e.x));
	return dot(q - e, n2);
}
float rose(vec2 p) {
	float d = min(etoile(p, 4.0, 0.36, 0.3), etoile(mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p, 4.0, 0.24, 0.34));
	d = min(d, abs(length(p) - 0.27) - 0.013);
	return d;
}
float murene(vec2 p) {
	// La gueule d'une murène vue de face : couronne de crocs et pupille fendue.
	float r = length(p);
	float a = atan(p.x, p.y);
	float dent = abs(fract(a / TAU * 13.0) - 0.5) * 2.0;
	float creux = 0.27 - 0.115 * pow(dent, 1.4);
	float d = max(r - 0.35, (creux - r) * 0.7);
	d = min(d, max(r - 0.40, 0.375 - r));
	vec2 q = abs(p);
	float fente = length(q + vec2(0.13, 0.0)) - 0.17;
	return min(d, fente);
}
float sceau(vec2 p) {
	// Le sceau de l'Amirauté d'Airain : une ancre droite dans un anneau, avec quatre encoches.
	float r = length(p);
	float d = abs(r - 0.37) - 0.028;
	float a = atan(p.x, p.y);
	d = max(d, 0.09 - abs(fract(a / TAU * 4.0 + 0.5) - 0.5) * r * 1.57);
	d = min(d, max(abs(p.x) - 0.026, abs(p.y + 0.01) - 0.225));
	d = min(d, max(abs(p.x) - 0.12, abs(p.y - 0.12) - 0.022));
	d = min(d, abs(length(p - vec2(0.0, 0.245)) - 0.045) - 0.018);
	vec2 q = p + vec2(0.0, 0.03);
	d = min(d, max(abs(length(q) - 0.2) - 0.03, q.y + 0.03));
	vec2 b = vec2(abs(p.x) - 0.2, p.y + 0.05);
	return min(d, max(abs(b.x) + b.y * 0.7 - 0.045, -b.y - 0.03));
}

void fragment() {
	float gros = texture(bruit, UV2 * 0.07).r;
	float menu = texture(bruit, UV2 * 0.31).r;
	vec3 c = couleur;
	if (rayures > 0.0) {
		c = mix(c, rayure, step(0.5, fract(UV.x * rayures + 0.25)));
	}
	if (embleme > 0) {
		vec2 p = vec2(UV.x - 0.5, 0.52 - UV.y);
		p.x *= UV2.x == 0.0 ? 1.0 : 1.25;
		float d = embleme == 1 ? rose(p) : embleme == 2 ? murene(p) : sceau(p);
		float f = fwidth(d);
		c = mix(c, encre, (1.0 - smoothstep(-f, f, d)) * (0.78 + 0.22 * menu));
	}
	c *= 0.72 + 0.42 * gros;
	// Le bas et les bords se salissent.
	c = mix(c, c * vec3(0.62, 0.55, 0.45), smoothstep(0.55, 1.0, UV.y + (menu - 0.5) * 0.7) * 0.6);
	float f = fwidth(UV2.x);
	float couture = (1.0 - smoothstep(0.01, 0.018 + f, abs(fract(UV2.x / 0.62) - 0.5) * 0.62)) * clamp(1.0 - f * 8.0, 0.15, 1.0);
	float lisere = step(UV.x, 0.018) + step(0.982, UV.x) + step(UV.y, 0.02) + step(0.98, UV.y);
	c *= 1.0 - 0.28 * couture - 0.3 * min(lisere, 1.0);
	if (dechirure > 0.0) {
		float bas = smoothstep(1.0 - dechirure * 0.75, 1.0, UV.y + (texture(bruit, vec2(UV2.x * 0.5, UV2.y * 0.06)).r - 0.5) * dechirure);
		float trou = smoothstep(0.80 - dechirure * 0.16, 0.81 - dechirure * 0.16, texture(bruit, UV2 * 0.16 + 0.37).r);
		if (bas > 0.55 || (trou > 0.5 && UV.y > 0.12)) {
			discard;
		}
	}
	ALBEDO = c;
	BACKLIGHT = c * 0.55;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	NORMAL_MAP = texture(tissu, UV2 * 2.0).rgb;
	NORMAL_MAP_DEPTH = 0.5;
}
