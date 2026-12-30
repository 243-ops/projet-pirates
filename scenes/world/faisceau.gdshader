shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Faisceau de phare dans la brume : fort près de la lampe, il se dissout au loin et sur ses bords.
uniform float force = 0.2;

void fragment() {
	float bord = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.2);
	float loin = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.8, 0.52);
	ALPHA = bord * loin * loin * force;
}
