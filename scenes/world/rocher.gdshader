shader_type spatial;
// Rochers posés sur les îles : vraie roche projetée sur trois côtés, et un dessus
// (neige, mousse, cendre) sur les faces qui regardent le ciel.
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.6);
uniform vec3 dessus : source_color = vec3(0.9);
uniform float part = 0.0;
uniform float rugosite = 0.9;
// Enlève le brun de la photo de roche (0 = brune, 1 = grise).
uniform float gris = 0.0;
varying vec3 monde;
varying vec3 normale;
void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec3 w = pow(abs(normale), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 q = monde * 0.3;
	vec3 c = texture(roche, q.zy).rgb * w.x + texture(roche, q.xz).rgb * w.y + texture(roche, q.xy).rgb * w.z;
	vec3 g = texture(roche, q.zy * 0.2).rgb * w.x + texture(roche, q.xz * 0.2).rgb * w.y + texture(roche, q.xy * 0.2).rgb * w.z;
	vec3 r = texture(relief, q.zy).rgb * w.x + texture(relief, q.xz).rgb * w.y + texture(relief, q.xy).rgb * w.z;
	c = mix(c, vec3(dot(c, vec3(0.4, 0.4, 0.2))) * 1.5, gris);
	g = mix(g, vec3(dot(g, vec3(0.4, 0.4, 0.2))) * 1.5, gris);
	c *= (0.45 + 1.5 * g) * teinte * 2.0;
	float n = texture(bruit, monde.xz * 0.3).r;
	float d = smoothstep(0.45, 0.75, normale.y + (n - 0.4) * 0.6) * part;
	c = mix(c, dessus * (0.8 + 0.4 * n), d);
	ALBEDO = c * mix(0.6, 1.0, smoothstep(-0.6, 0.5, normale.y));
	NORMAL_MAP = r;
	NORMAL_MAP_DEPTH = 1.5 * (1.0 - 0.6 * d);
	ROUGHNESS = mix(rugosite, 0.95, d);
	SPECULAR = 0.4;
}
