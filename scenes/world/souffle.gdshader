shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Air qui monte en tournant (scripts/souffle.gd) : filets pâles, effacés de face, aux deux bouts et de près.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float force = 1.0;
uniform float sens = 1.0;
uniform float hauteur = 15.0;

void fragment() {
	vec2 q = vec2(UV.x * 3.0 + UV.y * hauteur * 0.1 - TIME * 0.22 * sens, UV.y * hauteur * 0.035 + TIME * 0.32);
	float a = texture(bruit, q).r;
	float b = texture(bruit, q * vec2(2.0, 1.0) + vec2(0.3, TIME * 0.21)).r;
	float filet = smoothstep(0.42, 0.95, a * 0.62 + b * 0.55);
	float bouts = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.84, 1.0, UV.y));
	float tranche = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float pres = smoothstep(1.5, 6.0, -VERTEX.z);
	ALBEDO = vec3(0.86, 0.92, 0.95);
	ALPHA = clamp(filet * bouts * (0.35 + 0.65 * tranche) * force, 0.0, 0.6) * pres;
}
