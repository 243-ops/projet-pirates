shader_type spatial;
render_mode cull_disabled;
// Toits d'Aubemer : écailles de bronze vert-de-gris, encore polies par endroits. UV en mètres : x le long du toit, y vers le bas.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 patine : source_color = vec3(0.2, 0.43, 0.36);
uniform float poli = 0.5;
varying vec3 lieu;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// La rangée du dessus recouvre celle du dessous : on cherche l'écaille qui passe devant.
	vec2 g = UV / vec2(0.42, 0.34);
	float rang = floor(g.y);
	vec2 f;
	vec2 id;
	float bout = 0.0;
	for (int k = 1; k >= 0; k--) {
		float l = rang - float(k);
		float x = g.x + 0.5 * mod(l, 2.0);
		f = vec2(fract(x) - 0.5, g.y - l);
		id = vec2(floor(x), l);
		bout = 0.95 + 0.42 * sqrt(max(1.0 - 4.0 * f.x * f.x, 0.0));
		if (f.y < bout) { break; }
	}
	float loin = smoothstep(18.0, 60.0, length(VERTEX));
	float reste = bout - f.y;
	float ombre = (1.0 - smoothstep(0.0, 0.3, f.y)) * 0.55 * (1.0 - loin * 0.6);
	float ourlet = smoothstep(0.14, 0.03, reste) * (1.0 - loin);
	float h = mix(hasard(id), 0.5, loin * 0.5);
	float grand = texture(bruit, lieu.xz * 0.05 + lieu.y * 0.03).r;
	float coule = texture(bruit, vec2(UV.x * 0.5, UV.y * 0.05)).r;
	float fin = texture(bruit, UV * 0.9).r;
	float vert = smoothstep(0.66, 0.4, grand * 0.45 + coule * 0.3 + fin * 0.1 + h * 0.18 + (poli - 0.5) * 0.35 + ourlet * 0.1);
	vec3 metal = mix(vec3(0.32, 0.2, 0.09), vec3(0.62, 0.42, 0.2), fin * 0.6 + h * 0.4);
	vec3 sel = mix(patine, vec3(0.42, 0.62, 0.55), smoothstep(0.5, 0.7, coule)) * (0.55 + 0.6 * fin + 0.25 * h);
	vec3 c = mix(metal, sel, vert);
	float varech = smoothstep(0.6, 0.68, texture(bruit, lieu.xz * 0.11 + 0.3).r);
	c = mix(c, vec3(0.07, 0.09, 0.03), varech * 0.75);
	ALBEDO = c * (1.0 - ombre);
	METALLIC = mix(0.85, 0.12, max(vert, varech));
	ROUGHNESS = mix(0.34, 0.62, vert) - varech * 0.2;
	vec3 nb = normalize(vec3(f.x * 0.5 * (1.0 - loin), -0.16 * (1.0 - loin), 1.0));
	NORMAL_MAP = nb * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
