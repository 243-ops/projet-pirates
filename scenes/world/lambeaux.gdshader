shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Toile déchirée qui flotte (voiles d'épaves, rideaux de mousse) : pleine en haut, en lambeaux en bas.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.7);
uniform float graine = 0.0;
// 0 = voile trouée ; 1 = franges (mousse).
uniform float franges = 0.0;
varying float bas;
void vertex() {
	bas = UV.y;
	float phase = graine + VERTEX.x * 0.7;
	VERTEX.z += (sin(TIME * 1.3 + phase) * 0.35 + sin(TIME * 2.9 + phase * 2.0) * 0.12) * bas * (1.0 - 0.6 * franges) + sin(UV.x * 3.14) * 0.5 * (1.0 - franges);
}
void fragment() {
	float n = texture(bruit, UV * vec2(0.55, 0.4) + graine * 0.13).r;
	float f = texture(bruit, vec2(UV.x * 1.7 + graine * 0.21, UV.y * 0.06)).r;
	float reste = mix(n * 1.25 + f * 0.45 - UV.y * 0.75, f * 1.7 - UV.y * 0.95, franges);
	ALPHA = step(mix(0.12, 0.16, franges), reste);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float couture = smoothstep(0.03, 0.0, abs(fract(UV.x * 5.0) - 0.5) - 0.01) * (1.0 - franges);
	ALBEDO = teinte * (0.55 + 0.7 * n) * (1.0 - 0.25 * couture) * mix(1.0, 0.6, UV.y);
	BACKLIGHT = teinte * 0.4;
	ROUGHNESS = 0.95;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
