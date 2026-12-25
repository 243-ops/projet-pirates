shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Croissant de lumière laissé par une lame.
uniform vec3 couleur : source_color = vec3(1.0, 0.95, 0.8);
uniform float avance = 0.0;
uniform float sens = 1.0;
void fragment() {
	float u = sens > 0.0 ? 1.0 - UV.x : UV.x;
	float queue = smoothstep(avance - 0.65, avance, u) * step(u, avance);
	float bords = smoothstep(0.0, 0.9, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	float bouts = smoothstep(0.0, 0.12, UV.x) * (1.0 - smoothstep(0.88, 1.0, UV.x));
	float fil = smoothstep(0.8, 0.94, UV.y);
	ALBEDO = mix(couleur, vec3(1.0), fil * 0.7) * 1.9;
	ALPHA = queue * bords * bouts;
}
