shader_type spatial;
// L'œil de la Vieille Dormeuse : or et mousse, pupille en fente. L'objet regarde vers son +Z.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 q;

void vertex() {
	q = normalize(VERTEX);
}

void fragment() {
	float r = length(q.xy);
	float a = atan(q.y, q.x);
	float fil = texture(bruit, vec2(a * 0.95, r * 0.35)).r;
	vec3 iris = mix(vec3(0.62, 0.36, 0.05), vec3(0.16, 0.17, 0.035), smoothstep(0.12, 0.62, r + (fil - 0.5) * 0.5));
	iris *= 0.5 + 1.1 * fil;
	iris = mix(iris, vec3(0.95, 0.68, 0.2), smoothstep(0.2, 0.12, r) * 0.6);
	float fente = smoothstep(0.02, 0.07, abs(q.x) + 0.18 * q.y * q.y);
	vec3 blanc = mix(vec3(0.24, 0.19, 0.12), vec3(0.09, 0.065, 0.04), fil);
	vec3 c = mix(iris, blanc, smoothstep(0.6, 0.68, r));
	c *= 1.0 - 0.75 * smoothstep(0.1, 0.0, abs(r - 0.63));
	ALBEDO = c * fente;
	EMISSION = iris * fente * 0.10 * smoothstep(0.62, 0.5, r);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	CLEARCOAT = 0.8;
}
