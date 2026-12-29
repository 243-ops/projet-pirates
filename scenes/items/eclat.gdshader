shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled;
// Petit éclat en étoile qui s'allume de temps en temps : on repère la ressource sans qu'elle brille tout le temps.
varying float force;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float d = distance(o, CAMERA_POSITION_WORLD);
	force = pow(max(sin(TIME * 1.5 + o.x * 1.7 + o.z * 2.3), 0.0), 14.0) * smoothstep(24.0, 14.0, d) * smoothstep(1.0, 2.5, d);
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float etoile = max(0.0, 1.0 - length(p)) * (0.012 / (p.x * p.y + 0.012)) + pow(max(0.0, 1.0 - length(p) * 2.2), 2.0);
	ALBEDO = vec3(1.0, 0.93, 0.75) * etoile * force * 1.6;
}
