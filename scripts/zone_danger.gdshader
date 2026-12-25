shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Zone d'attaque au sol : un bord net et un fond qui se remplit.
uniform float remplissage = 0.0;
uniform float opacite = 1.0;
uniform bool couloir = false;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = couloir ? max(abs(p.x), abs(p.y)) : length(p);
	float rempli = couloir ? step(1.0 - UV.y, remplissage) : step(d, remplissage);
	float bord = smoothstep(0.86, 0.93, d) * (1.0 - smoothstep(0.97, 1.0, d));
	ALBEDO = mix(vec3(0.95, 0.12, 0.05), vec3(1.0, 0.55, 0.2), bord);
	ALPHA = (1.0 - step(1.0, d)) * clamp(0.13 + rempli * 0.30 + bord * 0.75, 0.0, 1.0) * opacite;
}
