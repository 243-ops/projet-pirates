shader_type canvas_item;
// Le jeu, flou et assombri, derrière le menu pause. Plus sombre à gauche, là où l'on lit.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment() {
	vec3 c = textureLod(ecran, SCREEN_UV, 3.2).rgb * 0.5 + textureLod(ecran, SCREEN_UV, 4.4).rgb * 0.5;
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.7);
	float ombre = mix(0.2, 0.5, smoothstep(0.0, 0.75, UV.x));
	COLOR = vec4(c * ombre + vec3(0.012, 0.014, 0.026), 1.0);
}
