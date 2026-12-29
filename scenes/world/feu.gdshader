shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Flammes d'un feu de camp : des lames croisées, un bruit qui monte et déchire les bords.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float decale = NODE_POSITION_WORLD.x + UV2.x * 3.7;
	float b = texture(bruit, vec2(UV.x * 0.32 + decale, UV.y * 0.3 + TIME * 0.62)).r;
	float d = texture(bruit, vec2(UV.x * 0.7 - decale, UV.y * 0.55 + TIME * 1.05)).r;
	float x = p.x + (b - 0.5) * 0.9 * p.y;
	float large = mix(0.62, 0.04, pow(p.y, 0.8)) + 0.1 * sin(p.y * 9.0);
	float f = smoothstep(large, large * 0.25, abs(x)) - (d * 0.9 + 0.1) * smoothstep(0.05, 0.95, p.y) * 1.25;
	f = clamp(f, 0.0, 1.0) * smoothstep(0.0, 0.06, p.y);
	vec3 c = mix(vec3(0.9, 0.12, 0.01), vec3(1.0, 0.52, 0.12), smoothstep(0.05, 0.55, f));
	c = mix(c, vec3(1.0, 0.86, 0.5), smoothstep(0.6, 1.0, f) * (1.0 - p.y));
	ALBEDO = c * f * 2.6;
}
