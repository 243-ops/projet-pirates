shader_type spatial;
// Grand plancher de quai : planches de largeurs égales, joints sombres, teintes variées, clous.
uniform sampler2D bois : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.8, 0.68, 0.52);
varying vec3 monde;
varying vec3 normale;
void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void fragment() {
	vec2 p = normale.y > 0.5 ? monde.xz : (abs(normale.x) > abs(normale.z) ? monde.zy : monde.xy);
	// De grands panneaux de planches croisées.
	vec2 dalle = floor(p / 8.0);
	if (normale.y > 0.5 && mod(dalle.x + dalle.y, 2.0) > 0.5) p = p.yx;
	float rang = floor(p.y / 0.4);
	float decale = p.x + h(vec2(rang, 3.0)) * 4.0;
	float bout = floor(decale / 4.0);
	float id = h(vec2(rang, bout));
	vec2 uv = vec2(decale * 0.3 + id * 7.0, p.y * 0.42 + id * 3.0);
	vec3 c = texture(bois, uv).rgb;
	float fin = fwidth(p.y) * 1.2;
	float jy = abs(fract(p.y / 0.4) - 0.5) * 0.4;
	float jx = abs(fract(decale / 4.0) - 0.5) * 4.0;
	float joint = max(smoothstep(0.185 - fin, 0.195, jy), smoothstep(1.975 - fin, 1.99, jx));
	joint *= clamp(1.0 - fin * 6.0, 0.25, 1.0);
	float sale = texture(bruit, monde.xz * 0.045).r;
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.05, 1.0, 0.92), 0.45);
	c *= teinte * 2.3 * (0.72 + 0.5 * id) * (0.6 + 0.75 * sale);
	ALBEDO = c * (1.0 - 0.85 * joint);
	NORMAL_MAP = texture(relief, uv).rgb;
	ROUGHNESS = 0.85 - 0.25 * smoothstep(0.55, 0.8, sale);
	AO = 1.0 - joint;
	SPECULAR = 0.35;
}
