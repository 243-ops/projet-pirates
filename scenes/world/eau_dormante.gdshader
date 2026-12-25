shader_type spatial;
render_mode cull_disabled;
// Mares et bassins : eau calme, fond qui se perd, bord doux, lentilles ou lueur selon l'île.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D rides : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D profondeur : hint_depth_texture, filter_nearest;
uniform vec3 fond : source_color = vec3(0.03, 0.05, 0.03);
uniform vec3 lentilles : source_color = vec3(0.17, 0.23, 0.07);
uniform float part_lentilles = 0.5;
uniform vec3 lueur : source_color = vec3(0.0);
varying vec3 monde;
void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float z = texture(profondeur, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float epais = max(VERTEX.z - p.z / p.w, 0.0);
	float n = texture(bruit, monde.xz * 0.07).r;
	float n2 = texture(bruit, monde.xz * 0.6 + 0.3).r;
	float l = smoothstep(0.5, 0.56, n * 0.75 + n2 * 0.35 + part_lentilles * 0.3 - 0.26) * step(0.01, part_lentilles);
	vec3 r = mix(texture(rides, monde.xz * 0.13 + TIME * 0.012).rgb, texture(rides, monde.zx * 0.21 - TIME * 0.009).rgb, 0.5);
	ALBEDO = mix(fond, lentilles * (0.6 + 0.8 * n2), l);
	float pulse = 0.75 + 0.25 * sin(TIME * 0.8 + n * 9.0);
	EMISSION = lueur * (0.25 + smoothstep(0.25, 0.6, n) * pulse) * (1.0 - l);
	NORMAL_MAP = mix(r, vec3(0.5, 0.5, 1.0), l);
	NORMAL_MAP_DEPTH = 0.35;
	ROUGHNESS = mix(0.06, 0.8, l);
	SPECULAR = 0.6;
	ALPHA = clamp(epais * 1.6, 0.0, 1.0) * mix(0.88, 1.0, l);
}
