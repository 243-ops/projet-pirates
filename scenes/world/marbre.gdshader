shader_type spatial;
// Dallage de marbre poli : deux teintes en damier, veines, joints fins et cabochons.
uniform vec3 clair : source_color = vec3(0.78, 0.74, 0.66);
uniform vec3 fonce : source_color = vec3(0.13, 0.19, 0.27);
uniform float dalle = 0.9;
uniform bool damier = true;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 ici;
varying vec3 nn;

void vertex() {
	ici = VERTEX;
	nn = abs(NORMAL);
}

void fragment() {
	vec2 p = nn.y > 0.6 ? ici.xz : (nn.x > nn.z ? ici.zy : ici.xy);
	vec2 q = p / dalle;
	vec2 id = floor(q);
	vec2 f = abs(fract(q) - 0.5);
	float pair = damier ? mod(id.x + id.y, 2.0) : 0.0;
	vec2 d = damier ? id * vec2(0.37, 0.71) : vec2(0.0);
	float n1 = texture(bruit, p * 0.23 + d).r;
	float n2 = texture(bruit, p * 0.6 + d.yx + n1 * 0.4).r;
	float veine = 1.0 - smoothstep(0.0, 0.05, abs(n2 - 0.5)) ;
	veine *= smoothstep(0.35, 0.65, n1);
	vec3 c = mix(clair, fonce, pair);
	c *= 0.82 + 0.36 * n1;
	c = mix(c, mix(clair * 0.55, clair * 0.9, pair), veine * 0.5);
	float joint = 0.0;
	if (damier) {
		float l = fwidth(q.x) + fwidth(q.y);
		joint = smoothstep(0.492 - l, 0.496, max(f.x, f.y));
		// Petit cabochon à la croisée des dalles.
		vec2 k = 0.5 - f;
		float cab = 1.0 - smoothstep(0.11 - l, 0.11, k.x + k.y);
		c = mix(c, vec3(0.5, 0.33, 0.13), cab);
	}
	ALBEDO = c * (1.0 - 0.6 * joint);
	ROUGHNESS = mix(0.22 + 0.25 * n1, 0.9, joint);
	SPECULAR = 0.5;
}
