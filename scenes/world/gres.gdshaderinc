// Grès de l'Île Sablier : lits de sable durci, ocre, brique et crème, rongés par le vent. Partagé par le sol (sablier_sol.gdshader)
// et les pierres dressées (gres.gdshader), pour que les strates se suivent d'une butte à l'autre.

float clair(vec3 c) {
	return dot(c, vec3(0.3, 0.55, 0.15));
}

vec3 trois(sampler2D s, vec3 q, vec3 p) {
	return texture(s, q.zy).rgb * p.x + texture(s, q.xz).rgb * p.y + texture(s, q.xy).rgb * p.z;
}

vec3 poids_faces(vec3 n) {
	vec3 p = pow(max(abs(n), vec3(0.0001)), vec3(5.0));
	return p / (p.x + p.y + p.z);
}

// Altitude des lits : ondulée, légèrement penchée.
float lit(vec3 monde, sampler2D bruit) {
	return monde.y + monde.x * 0.045 - monde.z * 0.02 + 1.5 * texture(bruit, monde.xz * 0.011).r + 0.25 * texture(bruit, monde.xz * 0.09).r;
}

vec3 gres(vec3 monde, vec3 p, sampler2D roche, sampler2D bruit) {
	float y = lit(monde, bruit);
	float large = texture(bruit, vec2(y * 0.061, 0.31)).r;
	float moyen = texture(bruit, vec2(y * 0.19, 0.67)).r;
	float fin = texture(bruit, vec2(y * 0.9, 0.13)).r;
	vec3 c = mix(vec3(0.52, 0.2, 0.1), vec3(0.8, 0.45, 0.22), smoothstep(0.32, 0.58, large));
	c = mix(c, vec3(0.93, 0.74, 0.5), smoothstep(0.56, 0.68, moyen) * 0.85);
	c = mix(c, vec3(0.34, 0.12, 0.075), smoothstep(0.4, 0.3, moyen) * 0.6);
	c *= mix(0.62, 1.18, smoothstep(0.25, 0.65, fin));
	float g = clair(trois(roche, monde * vec3(0.17, 0.3, 0.17), p));
	float gros = clair(trois(roche, monde * vec3(0.04, 0.07, 0.04) + 0.3, p));
	// Vernis du désert : coulures sombres sur les faces à pic.
	float coule = texture(bruit, vec2((monde.x + monde.z) * 0.16, monde.y * 0.017)).r;
	c *= mix(1.0, 0.6, smoothstep(0.52, 0.72, coule) * (1.0 - p.y));
	return c * (0.35 + 1.45 * g) * (0.45 + 1.2 * gros);
}
