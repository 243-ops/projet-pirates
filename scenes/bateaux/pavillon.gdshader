shader_type spatial;
render_mode cull_disabled;
// Pavillon de marchand : bandes ocre et bleu passé, une balance brodée. UV.x = 0 côté mât.
uniform vec3 clair : source_color = vec3(0.82, 0.72, 0.5);
uniform vec3 sombre : source_color = vec3(0.14, 0.27, 0.36);

void vertex() {
	float loin = UV.x;
	VERTEX.x += sin(TIME * 5.0 - UV.x * 7.0) * 0.13 * loin;
	VERTEX.y -= 0.12 * loin * loin;
}

void fragment() {
	vec3 c = mix(clair, sombre, step(0.5, fract(UV.y * 1.5 + 0.25)));
	vec2 p = (UV - 0.5) * vec2(1.58, 1.0);
	float d = max(abs(p.x) - 0.012, abs(p.y) - 0.2);
	d = min(d, max(abs(p.x) - 0.2, abs(p.y + 0.17) - 0.012));
	vec2 q = vec2(abs(p.x) - 0.19, p.y - 0.02);
	d = min(d, max(length(q) - 0.085, -q.y));
	c = mix(c, vec3(0.55, 0.12, 0.08), 1.0 - smoothstep(-0.004, 0.004, d));
	ALBEDO = c;
	ROUGHNESS = 0.9;
	BACKLIGHT = c * 0.35;
}
