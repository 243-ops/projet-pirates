shader_type canvas_item;
// La mini-carte ronde : la photo de l'île tourne et glisse sous le joueur, la mer autour.
uniform sampler2D vue : source_color, filter_linear_mipmap, repeat_disable;
uniform bool a_une_vue = false;
uniform vec2 joueur;          // position du joueur (x, z)
uniform vec2 centre_vue;      // centre de la photo (x, z)
uniform float demi_vue = 70.0;
uniform float portee = 45.0;  // mètres du centre au bord
uniform float angle = 0.0;
uniform float eclat = 1.0;
uniform vec4 mer : source_color = vec4(0.09, 0.3, 0.42, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float c = cos(angle);
	float s = sin(angle);
	vec2 monde = joueur + vec2(p.x * c - p.y * s, p.x * s + p.y * c) * portee;
	vec3 teinte = mer.rgb;
	teinte *= 0.94 + 0.06 * sin(monde.y * 0.35 + sin(monde.x * 0.12) * 2.0);
	vec2 uv = (monde - centre_vue) / demi_vue * 0.5 + 0.5;
	if (a_une_vue && all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)))) {
		vec4 ile = texture(vue, uv);
		teinte = mix(teinte, min(ile.rgb * eclat, vec3(1.0)), ile.a);
	}
	teinte *= 1.0 - 0.35 * smoothstep(0.75, 1.0, r);
	COLOR = vec4(teinte, 0.94 * (1.0 - smoothstep(0.985, 1.0, r)));
}
