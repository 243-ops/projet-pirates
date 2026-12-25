shader_type spatial;
// Vieillit les modèles des packs : couleurs vives fondues, veines de bois, bas verdi par la mer.
uniform sampler2D motif : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D veines : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D veines_relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 couleur : source_color = vec4(1.0);
uniform vec3 teinte : source_color = vec3(1.0);
uniform float gris = 0.45;
uniform float algues = 0.0;
varying vec3 local;
varying vec3 nl;
varying float altitude;
void vertex() {
	vec3 k = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local = VERTEX * k;
	nl = NORMAL;
	altitude = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec3 c = texture(motif, UV).rgb * couleur.rgb;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), gris) * teinte;
	vec3 a = abs(nl);
	vec2 uv = (a.y > a.x && a.y > a.z) ? local.zx : (a.x > a.z ? local.yz : local.yx);
	vec3 v = texture(veines, uv * 0.35).rgb;
	c *= 0.45 + 2.6 * v.g;
	c = mix(c, vec3(0.10, 0.15, 0.08), algues * smoothstep(3.2, 0.8, altitude + v.r * 2.0) * 0.8);
	ALBEDO = c;
	NORMAL_MAP = texture(veines_relief, uv * 0.35).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.88;
	SPECULAR = 0.3;
}
