// Les morceaux d'une fresque brisée : la même découpe à l'écran de fouille, dans le carnet et sur la vraie pierre.
const int MORCEAUX = 5;
uniform vec2 graines[5];

vec2 tordu(vec2 uv) {
	return uv + 0.012 * vec2(sin(uv.y * 31.0) + 0.6 * sin(uv.y * 73.0 + 1.0), sin(uv.x * 27.0 + 2.0) + 0.6 * sin(uv.x * 67.0));
}

// x = numéro du morceau, y = distance à la cassure.
vec2 morceau(vec2 uv) {
	vec2 p = tordu(uv) * vec2(1.333, 1.0);
	float d1 = 9.0;
	float d2 = 9.0;
	int k = 0;
	for (int i = 0; i < MORCEAUX; i++) {
		float d = distance(p, graines[i] * vec2(1.333, 1.0));
		if (d < d1) { d2 = d1; d1 = d; k = i; } else if (d < d2) { d2 = d; }
	}
	return vec2(float(k), d2 - d1);
}
