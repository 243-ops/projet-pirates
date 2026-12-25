shader_type canvas_item;
// Bord de l'écran : légère ombre, et rouge quand la vie est basse ou qu'on vient d'être touché.
uniform float danger = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float bord = smoothstep(0.7, 1.45, length(p * vec2(0.92, 1.0)));
	float bat = 0.8 + 0.2 * sin(TIME * 6.0);
	COLOR = mix(vec4(0.0, 0.01, 0.04, bord * 0.38), vec4(0.6, 0.02, 0.0, bord * 0.6 * bat), clamp(danger, 0.0, 1.0));
}
