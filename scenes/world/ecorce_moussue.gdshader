shader_type spatial;
// Écorce des vieux arbres du marais (scripts/arbre_marais.gd) : crevasses, mousse sur le dessus et au pied, bas du tronc trempé.
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 monde;
varying vec3 dehors;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dehors = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = texture(couleur, UV).rgb;
	float n = texture(bruit, monde.xz * 0.35 + monde.y * vec2(0.21, 0.27)).r;
	float f = texture(bruit, monde.zx * 1.6 + monde.y * vec2(1.3, 1.1)).r;
	c = mix(c, vec3(dot(c, vec3(0.33))), 0.35) * vec3(0.62, 0.62, 0.56) * (0.7 + 0.6 * n);
	vec3 p = abs(dehors);
	p /= p.x + p.y + p.z;
	vec3 v = texture(mousse, monde.zy * 0.7).rgb * p.x + texture(mousse, monde.xz * 0.7).rgb * p.y + texture(mousse, monde.xy * 0.7).rgb * p.z;
	v = mix(v, vec3(0.13, 0.17, 0.045) * (0.5 + f), 0.55);
	// La mousse aime le dessus des branches, le côté nord et le pied.
	float vert = dehors.y * 0.75 - dehors.z * 0.22 + 0.5 * (1.0 - smoothstep(0.6, 3.2, monde.y)) + (n - 0.5) * 1.5 + (f - 0.5) * 0.7;
	vert = smoothstep(0.28, 0.62, vert);
	float trempe = 1.0 - smoothstep(0.75, 1.25, monde.y + (n - 0.5) * 0.5);
	c = mix(c, v, vert * 0.92 * (1.0 - trempe * 0.6));
	ALBEDO = c * (1.0 - 0.5 * trempe);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.7, 0.7, vert);
	ROUGHNESS = mix(0.93, 0.42, trempe);
	SPECULAR = 0.3;
}
