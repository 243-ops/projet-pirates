shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Petits drapeaux de fête, agités par le vent.
varying vec3 teinte;
void vertex() {
	teinte = COLOR.rgb;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * sin(TIME * 4.0 + p.x * 1.3 + p.z * 1.7) * 0.22 * UV.y;
}
void fragment() {
	ALBEDO = teinte;
	BACKLIGHT = teinte * 0.6;
	ROUGHNESS = 0.9;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
