shader_type canvas_item;
// Le portrait devient une gravure à l'encre brune : trois tons et des hachures dans les ombres.
uniform vec3 encre : source_color = vec3(0.17, 0.09, 0.045);
uniform float couleurs = 0.34; // un reste de couleur, comme passée au pochoir

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float v = dot(t.rgb, vec3(0.3, 0.55, 0.15));
	v = smoothstep(0.02, 0.62, v);
	vec2 e = FRAGCOORD.xy;
	float trait = abs(fract((e.x + e.y) / 5.0) - 0.5) * 2.0;
	float croise = abs(fract((e.x - e.y) / 5.0) - 0.5) * 2.0;
	float noir = smoothstep(0.62, 0.30, v) * smoothstep(0.35, 0.75, trait) * 0.55 + smoothstep(0.28, 0.08, v) * smoothstep(0.3, 0.7, croise) * 0.6;
	vec3 papier = vec3(0.90, 0.80, 0.61);
	vec3 c = mix(encre * 1.6, papier, v);
	c = mix(c, t.rgb * 1.25 + 0.06, couleurs);
	c = mix(c, encre, clamp(noir, 0.0, 0.85));
	COLOR = vec4(c, t.a);
}
