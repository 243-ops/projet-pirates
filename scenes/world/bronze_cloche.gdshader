shader_type spatial;
// Bronze des cloches du récit : poli par les mains sur les reliefs, vert-de-gris dans les creux et les coulures.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float patine = 0.6;
uniform vec3 depot : source_color = vec3(0.24, 0.42, 0.35);
varying vec3 lieu;
varying float creux;

void vertex() {
	lieu = VERTEX;
	creux = clamp(-NORMAL.y * 0.5 + 0.35, 0.0, 1.0);
}

void fragment() {
	float a = atan(lieu.z, lieu.x);
	float grand = texture(bruit, vec2(a * 0.32, lieu.y * 0.35)).r;
	float coule = texture(bruit, vec2(a * 1.9, lieu.y * 0.12 + 0.4)).r;
	float fin = texture(bruit, vec2(a * 1.6, lieu.y * 1.7)).r;
	// Bandeau gravé : une vague qui court autour de la robe.
	float bande = smoothstep(0.05, 0.03, abs(lieu.y + 0.62));
	float vague = smoothstep(0.012, 0.004, abs(lieu.y + 0.62 - sin(a * 14.0) * 0.024)) * bande;
	float vert = smoothstep(0.62, 0.38, grand * 0.5 + coule * 0.35 + fin * 0.15 + (0.5 - patine) * 0.5 - creux * 0.08);
	vert = clamp(vert + vague * 0.5, 0.0, 1.0);
	vec3 bronze = mix(vec3(0.36, 0.23, 0.10), vec3(0.60, 0.41, 0.19), fin);
	ALBEDO = mix(bronze, depot * (0.65 + 0.7 * fin), vert * 0.85) * (1.0 - vague * 0.55);
	METALLIC = mix(0.92, 0.08, vert);
	ROUGHNESS = mix(0.30 + 0.25 * fin, 0.85, vert);
}
