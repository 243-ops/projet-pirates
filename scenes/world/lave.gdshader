shader_type spatial;
// Lac de lave du cratère : plaques noires qui dérivent sur un cœur en fusion.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 monde;
void vertex() { monde = VERTEX; }
void fragment() {
	vec2 p = monde.xz + vec2(monde.y * 0.35, monde.y); // une paroi de lave garde ses plaques
	float n = texture(bruit, p * 0.09 + TIME * 0.008).r * 0.6 + texture(bruit, p.yx * 0.23 - TIME * 0.013).r * 0.4;
	float chaud = 1.0 - smoothstep(0.38, 0.56, n);
	ALBEDO = vec3(0.03);
	EMISSION = mix(vec3(0.8, 0.07, 0.0), vec3(1.0, 0.5, 0.1), chaud) * (0.35 + chaud * 5.0);
	ROUGHNESS = 0.8;
}
