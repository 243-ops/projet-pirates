shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Rai de lumière : tranches transparentes, douces sur les bords, où danse la poussière.
// UV.x en travers, UV.y de la fenêtre (0) au sol (1).
uniform vec3 teinte : source_color = vec3(0.55, 0.72, 1.0);
uniform float force = 1.0;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;

void fragment() {
	float bord = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float long = smoothstep(0.0, 0.05, UV.y) * pow(max(1.0 - UV.y, 0.0), 1.3);
	float brume = texture(bruit, UV2 * 0.16 + vec2(TIME * 0.006, TIME * 0.004)).r;
	float face = abs(dot(NORMAL, VIEW));
	float pres = smoothstep(0.4, 2.0, -VERTEX.z);
	ALBEDO = teinte * bord * long * (0.35 + 1.1 * brume) * smoothstep(0.05, 0.6, face) * pres * force;
}
