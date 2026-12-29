shader_type spatial;
// Pierres des champs (murets, bordures) : roche projetée sur trois axes au pixel près, mousse et terre au pied.
render_mode diffuse_burley;
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float echelle = 1.1;
varying vec3 lieu;
varying vec3 dehors;
varying float ton;

vec3 roche(vec3 p, vec3 poids) {
	return texture(couleur, p.zy).rgb * poids.x + texture(couleur, p.xz).rgb * poids.y + texture(couleur, p.xy).rgb * poids.z;
}

void vertex() {
	lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dehors = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	// Chaque pierre a son gris.
	ton = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.99, 78.23))) * 43758.5);
}

void fragment() {
	vec3 poids = pow(abs(normalize(dehors)), vec3(5.0));
	poids /= poids.x + poids.y + poids.z;
	vec3 p = lieu * echelle + ton * 7.0;
	vec3 fin = roche(p, poids);
	float gros = roche(p * 0.31, poids).g;
	float gris = dot(fin, vec3(0.3, 0.5, 0.2));
	vec3 c = mix(fin, vec3(gris), 0.75) * teinte * (0.75 + 0.5 * ton) * (0.65 + 0.9 * gros);
	float mousse = smoothstep(0.5, 0.75, gros + 0.25 * dehors.y + 0.15 * ton);
	c = mix(c, vec3(0.1, 0.12, 0.035) * (0.5 + gris * 2.0), mousse * 0.55);
	ALBEDO = c;
	// Relief tiré de la clarté de la roche.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 pente = sign(det) * (dFdx(gris) * r1 + dFdy(gris) * r2) * 0.035;
	NORMAL = normalize(abs(det) * NORMAL - pente);
	ROUGHNESS = 0.93;
	SPECULAR = 0.35;
}
