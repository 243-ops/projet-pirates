shader_type spatial;
render_mode cull_disabled;
// Le sable du Grand Sablier : il coule vers le HAUT. `coulee` = 1 pour la colonne, 0 pour les tas.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D sable : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float coulee = 0.0;
uniform float vitesse = 0.55;
uniform float nuit = 0.0;

void fragment() {
	float s = dot(texture(sable, UV * 1.7).rgb, vec3(0.33));
	float f = texture(bruit, vec2(UV.x * 5.0, UV.y * 0.5 + TIME * vitesse)).r;
	float g = texture(bruit, vec2(UV.x * 11.0 + 0.3, UV.y * 1.3 + TIME * vitesse * 1.7)).r;
	vec3 c = vec3(1.25, 0.82, 0.42) * (0.4 + 0.8 * s);
	c *= mix(1.0, 0.7 + 0.7 * f, mix(0.4, 1.0, coulee));
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.62, 0.22) * (0.05 + 0.5 * nuit) * mix(0.35 * smoothstep(0.5, 0.75, f), 0.6 + 1.3 * smoothstep(0.45, 0.7, g), coulee);
	ALPHA = mix(1.0, smoothstep(0.3, 0.42, f * 0.6 + g * 0.5), coulee);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ROUGHNESS = 0.9;
}
