shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Le pantin d'ombre : une silhouette sombre qui s'effiloche, ourlée de la couleur du fruit.
uniform vec3 couleur : source_color = vec3(0.4, 0.8, 1.0);
uniform float presence = 1.0;
uniform float coup = 0.0;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 lieu;
void vertex() { lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(bruit, vec2(lieu.x + lieu.z, lieu.y) * 0.45 + vec2(0.0, -TIME * 0.12)).r;
	float bord = pow(max(1.0 - max(dot(NORMAL, VIEW), 0.0), 0.0), 2.5);
	ALBEDO = mix(vec3(0.018, 0.02, 0.035), couleur, clamp(bord * 0.8 + coup * 0.7, 0.0, 1.0));
	ALPHA = clamp(presence * (0.82 + 0.4 * (n - 0.5) + coup * 0.2), 0.0, 1.0);
}
