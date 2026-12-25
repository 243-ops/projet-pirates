shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Nappe d'énergie au sol, laissée par la trace « Nappe ».
uniform vec4 couleur : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float force = 1.0;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(bruit, UV * 0.8 + vec2(TIME * 0.05, -TIME * 0.04)).r;
	float n2 = texture(bruit, UV * 1.3 - vec2(TIME * 0.07, 0.0)).r;
	float r = length(p) + (n - 0.5) * 0.25;
	float bord = smoothstep(1.0, 0.88, r);
	float anneau = smoothstep(0.7, 0.92, r) * bord;
	ALBEDO = couleur.rgb * (0.35 + 0.9 * n2 * n2 + anneau * 1.1);
	ALPHA = bord * force * 0.75;
}
