shader_type spatial;
render_mode cull_disabled;
// Toile légère qui claque au vent (manches à air, cerfs-volants, queues) : UV.y = distance au point d'attache (0 à 1), COLOR = couleur.
uniform float ampleur = 0.2;
uniform float vitesse = 4.0;
uniform sampler2D trame : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = TIME * vitesse + dot(o, vec3(1.7, 0.9, 2.3));
	float k = UV.y * UV.y * ampleur;
	VERTEX.y += k * sin(t - UV.y * 7.0);
	VERTEX.x += k * 0.7 * sin(t * 0.73 - UV.y * 5.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	NORMAL_MAP = texture(trame, UV * vec2(3.0, 9.0)).rgb;
	NORMAL_MAP_DEPTH = 0.5;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = COLOR.rgb * 0.35;
}
