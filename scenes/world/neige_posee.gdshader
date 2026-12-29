shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
// Neige posée sur n'importe quel objet (GeometryInstance3D.material_overlay) : blanche là où la surface regarde le ciel.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float epaisseur = 0.012;
uniform float quantite = 0.5;
varying vec3 monde;
varying vec3 normale;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX += normalize(NORMAL) * epaisseur / length(MODEL_MATRIX[1].xyz);
}

void fragment() {
	float a = texture(bruit, monde.xz * 0.3 + monde.y * 0.11).r;
	float b = texture(bruit, monde.xz * 1.4 + monde.yy * 0.4).r;
	float n = normale.y + (a - 0.45) * 0.55 + (b - 0.45) * 0.28;
	ALPHA = smoothstep(1.0 - quantite, 1.12 - quantite, n) * 0.97;
	ALBEDO = vec3(0.80, 0.86, 0.93) * (0.88 + 0.25 * b);
	ROUGHNESS = 0.75;
	SPECULAR = 0.35;
}
