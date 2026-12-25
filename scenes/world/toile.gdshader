shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Toile rayée, usée par le soleil et le sel ; la lumière passe au travers et le bord flotte.

uniform vec3 couleur_1 : source_color = vec3(0.62, 0.13, 0.11);
uniform vec3 couleur_2 : source_color = vec3(0.9, 0.83, 0.68);
uniform float rayures = 7.0;
uniform sampler2D tissu : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;

void vertex() {
	float t = TIME * 2.1 + UV.x * 9.0 + NODE_POSITION_WORLD.x;
	VERTEX.y += sin(t) * 0.018 * COLOR.r;
	VERTEX.z += sin(t * 1.4) * 0.05 * COLOR.g;
}

void fragment() {
	float usure = texture(bruit, UV * vec2(1.3, 0.8)).r;
	float bande = fract(UV.x * rayures * 0.5 + 0.25);
	float raie = smoothstep(0.0, 0.015, bande) - smoothstep(0.5, 0.515, bande);
	vec3 c = mix(couleur_1, couleur_2, raie);
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.1, 1.0, 0.85), 0.25 * usure) * (0.78 + 0.35 * usure);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = c;
	BACKLIGHT = c * 0.6;
	NORMAL_MAP = texture(tissu, UV * vec2(9.0, 6.0)).rgb;
	NORMAL_MAP_DEPTH = 0.5;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
