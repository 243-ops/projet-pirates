shader_type spatial;
// Lave qui coule dans un lit ou une rigole : UV.x d'un bord à l'autre (0 à 1), UV.y en mètres dans le sens du courant.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float vitesse = 0.5;
uniform float large = 8.0;   // largeur du ruban (m)
uniform float croute = 0.5;  // part de croûte noire
uniform float force = 1.0;

void fragment() {
	float bord = 1.0 - abs(UV.x - 0.5) * 2.0;
	// Le milieu va plus vite que les bords.
	float y = UV.y - TIME * vitesse * (0.35 + 0.65 * smoothstep(0.0, 0.6, bord));
	vec2 p = vec2(UV.x * large, y);
	float n = texture(bruit, p * vec2(0.11, 0.05)).r * 0.6 + texture(bruit, p * vec2(0.31, 0.17) + 0.3).r * 0.4;
	float seuil = mix(0.62, 0.36, croute) - (1.0 - smoothstep(0.0, 0.35, bord)) * 0.1;
	float chaud = 1.0 - smoothstep(seuil - 0.12, seuil + 0.05, n);
	float veine = 1.0 - smoothstep(0.0, 0.035, abs(n - seuil));
	ALBEDO = mix(vec3(0.05, 0.04, 0.04), vec3(0.3, 0.06, 0.01), chaud);
	EMISSION = (mix(vec3(0.75, 0.06, 0.0), vec3(1.0, 0.46, 0.09), chaud * chaud) * (chaud * 4.2 + veine * 1.6) + vec3(0.05, 0.006, 0.0)) * force;
	ROUGHNESS = 0.85;
}
