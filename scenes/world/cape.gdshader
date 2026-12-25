shader_type spatial;
render_mode cull_disabled;
// Cape : le bas ondule et se soulève avec la vitesse (voir scripts/vivant.gd).
uniform vec4 couleur : source_color = vec4(1.0);
uniform float metal = 0.0;
uniform sampler2D tissu : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float elan = 0.0;
instance uniform float virage = 0.0;
varying float bas;

void vertex() {
	bas = UV.y;
	float k = bas * bas;
	float t = TIME * (2.0 + elan * 9.0);
	float onde = sin(t - bas * 5.0 + UV.x * 4.0) * (0.02 + 0.07 * elan) + sin(t * 1.7 + UV.x * 9.0) * 0.012 * (1.0 + elan);
	VERTEX.z -= k * elan * 0.62 + onde * bas;
	VERTEX.y += k * elan * 0.3;
	VERTEX.x += k * virage * 1.2;
}

void fragment() {
	ALBEDO = couleur.rgb * mix(1.0, 0.72, bas * 0.6) * (FRONT_FACING ? 1.0 : 0.7);
	NORMAL_MAP = texture(tissu, UV * vec2(5.0, 6.0)).rgb;
	NORMAL_MAP_DEPTH = 0.4;
	ROUGHNESS = mix(0.86, 0.35, metal);
	METALLIC = metal;
	RIM = 0.35;
	RIM_TINT = 0.6;
}
