shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Halo d'énergie autour d'un pouvoir ou d'un bouclier : brillant sur les bords, avec des volutes.
uniform vec3 couleur : source_color = vec3(0.4, 0.8, 1.0);
uniform float force = 1.0;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
void fragment() {
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float v = texture(bruit, UV * vec2(2.0, 1.0) + vec2(TIME * 0.5, -TIME * 0.35)).r;
	float volutes = smoothstep(0.45, 0.8, v);
	ALBEDO = couleur * (bord * 1.7 + volutes * 0.7) * force;
	ALPHA = clamp(bord + volutes * 0.45, 0.0, 1.0) * min(force, 1.0);
}
