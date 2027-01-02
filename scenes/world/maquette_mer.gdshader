shader_type spatial;
render_mode cull_disabled;
// La mer de la maquette : résine sombre coulée en petites vagues, plus claire au bord de la terre (le relief se voit au travers).
varying vec2 lieu;

float houle(vec2 p) {
	return sin(p.x * 61.0 + sin(p.y * 23.0) * 2.0) * 0.5 + sin(p.y * 83.0 - p.x * 37.0 + sin(p.x * 19.0) * 1.7) * 0.5;
}

void vertex() {
	lieu = VERTEX.xz;
}

void fragment() {
	vec2 p = lieu + vec2(TIME * 0.0012, 0.0);
	float e = 0.002;
	vec2 d = vec2(houle(p + vec2(e, 0.0)) - houle(p), houle(p + vec2(0.0, e)) - houle(p));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-d.x * 0.35, 1.0, -d.y * 0.35)), 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.075, 0.1);
	ALPHA = 0.72;
	ROUGHNESS = 0.16;
	SPECULAR = 0.55;
}
