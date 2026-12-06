shader_type spatial;
// Océan simple : des vagues qui bougent avec le temps et une couleur qui varie avec leur hauteur.

uniform vec4 couleur_profonde : source_color = vec4(0.02, 0.18, 0.35, 1.0);
uniform vec4 couleur_surface : source_color = vec4(0.10, 0.55, 0.70, 1.0);
uniform float hauteur_vagues = 0.35;
uniform float vitesse_vagues = 0.8;

varying float hauteur;

void vertex() {
	vec3 monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hauteur = sin(monde.x * 0.15 + TIME * vitesse_vagues) * 0.5
		+ sin(monde.z * 0.2 + TIME * vitesse_vagues * 1.3) * 0.5;
	VERTEX.y += hauteur * hauteur_vagues;
}

void fragment() {
	ALBEDO = mix(couleur_profonde.rgb, couleur_surface.rgb, hauteur * 0.5 + 0.5);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}
