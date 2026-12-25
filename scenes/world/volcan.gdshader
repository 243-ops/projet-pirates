shader_type spatial;
// Roche noire du volcan, parcourue de coulées de lave qui descendent du cratère.
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 normale;
void vertex() {
	local = VERTEX;
	normale = NORMAL;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 uv = local.xz * 0.12;
	vec3 roche = texture(couleur, uv).rgb * vec3(0.42, 0.36, 0.34);
	float a = atan(local.z, local.x);
	float r = length(local.xz);
	// Cinq coulées qui serpentent, plus larges vers le bas.
	float serpent = a + 0.16 * sin(r * 0.45) + 0.07 * sin(r * 1.1 + 2.0);
	float d = abs(fract(serpent * 5.0 / TAU + 0.5) - 0.5) * TAU / 5.0 * r;
	float n = texture(bruit, vec2(a * 2.0, r * 0.06 - TIME * 0.02)).r;
	float coulee = (1.0 - smoothstep(0.35, 1.35 + n, d)) * step(6.0, r);
	float croute = smoothstep(0.35, 0.75, n) * 0.75;
	float fissures = smoothstep(0.80, 0.95, texture(bruit, local.xz * 0.05).r) * smoothstep(27.0, 14.0, r) * 0.7;
	float chaud = clamp(coulee * (1.0 - croute * 0.8) + fissures * 0.6, 0.0, 1.0);
	chaud *= 0.85 + 0.15 * sin(TIME * 1.3 + r * 0.5);
	ALBEDO = roche * (1.0 - coulee * 0.6);
	NORMAL_MAP = texture(relief, uv).rgb;
	EMISSION = mix(vec3(0.9, 0.09, 0.01), vec3(1.0, 0.55, 0.12), chaud * chaud) * chaud * 4.0;
	ROUGHNESS = 0.9;
}
