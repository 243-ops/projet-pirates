shader_type spatial;
// Glace profonde : bleu sombre au cœur, bord clair, fêlures en profondeur, neige sur ce qui regarde le ciel.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 coeur : source_color = vec3(0.05, 0.24, 0.42);
uniform vec3 clair : source_color = vec3(0.62, 0.86, 0.97);
uniform float neige = 0.6;
varying vec3 monde;
varying vec3 normale;
void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float motif(vec3 p) {
	vec3 w = abs(normale);
	return w.y > 0.7 ? texture(bruit, p.xz).r : (w.x > w.z ? texture(bruit, p.zy).r : texture(bruit, p.xy).r);
}
void fragment() {
	vec3 vue = normalize(monde - CAMERA_POSITION_WORLD);
	float bord = pow(1.0 - clamp(abs(dot(vue, normale)), 0.0, 1.0), 2.2);
	float surface = motif(monde * 0.35);
	float dedans = motif((monde + vue * 0.9) * 0.16);
	float felure = smoothstep(0.06, 0.0, abs(motif((monde + vue * 0.4) * 0.1) - 0.45));
	vec3 c = mix(coeur, clair, clamp(bord * 0.75 + dedans * 0.55 + UV.y * 0.25 - 0.1, 0.0, 1.0));
	c = mix(c, vec3(0.9, 0.97, 1.0), felure * 0.4);
	float n = smoothstep(0.55, 0.8, normale.y + (surface - 0.4) * 0.4) * neige;
	ALBEDO = mix(c, vec3(0.88, 0.93, 1.0), n);
	EMISSION = c * vec3(0.10, 0.17, 0.24) * (1.0 - n);
	ROUGHNESS = mix(0.06 + 0.25 * surface, 0.9, n);
	SPECULAR = 0.7;
}
