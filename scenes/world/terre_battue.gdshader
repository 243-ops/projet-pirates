shader_type spatial;
// Terre battue posée sur le sol, dont le bord s'efface dans le sable (rayon en mètres).

uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float rayon = 10.0;
uniform vec3 teinte : source_color = vec3(0.72, 0.56, 0.42);
varying vec3 local;
varying vec3 monde;

void vertex() {
	local = VERTEX;
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(bruit, monde.xz * 0.06).r;
	float n2 = texture(bruit, monde.xz * 0.23).r;
	float bord = length(local.xz) / rayon + (n - 0.5) * 0.5 + (n2 - 0.5) * 0.25;
	ALBEDO = texture(couleur, monde.xz * 0.35).rgb * teinte * (0.85 + 0.3 * n2);
	ALPHA = 1.0 - smoothstep(0.62, 0.92, bord);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
