shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Air qui monte en tournant (scripts/souffle.gd) : filets pâles, effacés de face, aux deux bouts et de près.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float force = 1.0;
uniform float sens = 1.0;
uniform float hauteur = 15.0;

void fragment() {
	// Hélices fines et inégales qui montent, cassées par le bruit.
	float y = UV.y * hauteur;
	float tour = UV.x + y * 0.045 * sens;
	float casse = texture(bruit, vec2(tour * 2.0, y * 0.03 + TIME * 0.24)).r;
	float a = texture(bruit, vec2(tour * 5.0 - TIME * 0.05 * sens, y * 0.012 + TIME * 0.17)).r;
	float b = texture(bruit, vec2(tour * 9.0 + 0.4, y * 0.02 + TIME * 0.28)).r;
	float filet = smoothstep(0.52, 0.86, a * 0.6 + b * 0.4) * smoothstep(0.35, 0.7, casse);
	float bouts = smoothstep(0.0, 0.3, UV.y) * (1.0 - smoothstep(0.65, 1.0, UV.y));
	// S'efface au bord de la colonne : jamais de contour net.
	float face = smoothstep(0.08, 0.75, abs(dot(normalize(NORMAL), normalize(VIEW))));
	float pres = smoothstep(1.5, 6.0, -VERTEX.z);
	ALBEDO = vec3(0.8, 0.86, 0.88);
	ALPHA = clamp(filet * bouts * face * force * 0.42, 0.0, 0.4) * pres;
}
