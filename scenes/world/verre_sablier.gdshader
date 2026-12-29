shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Verre du Grand Sablier : épais, verdâtre, dépoli par mille ans de vent, fêlé, crevé par endroits (COLOR.r = trou).
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float nuit = 0.0;

float felure(vec2 p) {
	float a = abs(texture(bruit, p).r - 0.5);
	float b = abs(texture(bruit, p * 1.9 + 0.37).r - 0.47);
	return max(1.0 - smoothstep(0.0, 0.006, a), 0.7 * (1.0 - smoothstep(0.0, 0.004, b)));
}

void fragment() {
	float dechire = texture(bruit, UV * vec2(3.0, 1.4)).r;
	float trou = COLOR.r + (dechire - 0.5) * 0.5;
	if (trou > 0.5) {
		discard;
	}
	float bord = smoothstep(0.42, 0.5, trou);
	float face = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float rase = pow(1.0 - face, 2.2);
	float f = felure(UV * vec2(1.3, 0.5)) * smoothstep(0.25, 0.45, trou + 0.12) + felure(UV * vec2(0.7, 0.3) + 0.2) * 0.5;
	float sale = smoothstep(0.35, 0.7, texture(bruit, UV * vec2(2.0, 0.35) + 0.1).r) * 0.35 + smoothstep(0.5, 0.75, texture(bruit, UV * 5.0).r) * 0.15;
	ALBEDO = mix(vec3(0.32, 0.46, 0.4), vec3(0.85, 0.74, 0.55), clamp(sale * 1.5 + f, 0.0, 1.0));
	ROUGHNESS = mix(0.06, 0.55, clamp(sale * 2.0 + f, 0.0, 1.0));
	SPECULAR = 0.7;
	METALLIC = 0.0;
	EMISSION = vec3(1.0, 0.72, 0.32) * (rase * 0.25 + f * 0.3) * nuit;
	ALPHA = clamp(0.1 + 0.55 * rase + sale * 0.45 + f * 0.4 + bord * 0.6, 0.0, 0.92);
}
