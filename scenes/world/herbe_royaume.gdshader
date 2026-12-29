shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Brins d'herbe d'un royaume : même teinte que le sol (teinte_prairie), vent, écartés par le pirate.
// INSTANCE_CUSTOM : genre (0 herbe, 1 blé, 2 jeunes pousses), bosse, altitude.
#include "res://scenes/world/royaume.gdshaderinc"

uniform vec3 joueur = vec3(0.0, -100.0, 0.0);
varying float haut;
varying flat vec3 teinte;

void vertex() {
	vec3 origine = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	haut = UV.y;
	float grain = fract(sin(dot(origine.xz, vec2(12.9, 78.2))) * 437.5);
	if (INSTANCE_CUSTOM.x < 0.5) {
		teinte = teinte_prairie(origine.xz, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.y) * mix(0.85, 1.2, grain);
	} else {
		teinte = (INSTANCE_CUSTOM.x < 1.5 ? vec3(0.80, 0.60, 0.22) : vec3(0.24, 0.42, 0.10)) * mix(0.85, 1.15, grain);
	}
	float rafale = sin(origine.x * 0.18 + origine.z * 0.11 - TIME * 1.7) * 0.6 + sin(origine.x * 0.9 + origine.z * 1.3 + TIME * 3.1) * 0.25;
	vec3 decalage = vec3(0.16, 0.0, 0.09) * (rafale + 0.5) * haut * haut;
	vec3 vers = origine - joueur;
	float pres = (1.0 - smoothstep(0.2, 1.1, length(vers.xz))) * (1.0 - smoothstep(0.8, 1.6, abs(vers.y)));
	decalage += vec3(normalize(vers.xz + 0.001).x, -0.5, normalize(vers.xz + 0.001).y) * pres * 0.4 * haut;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + decalage;
	// L'herbe rentre dans le sol au loin : pas de bord visible.
	float loin = smoothstep(38.0, 56.0, distance(origine, CAMERA_POSITION_WORLD));
	p.y = mix(p.y, origine.y - 0.1, loin);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + NORMAL * 0.25);
	ALBEDO = teinte * mix(vec3(0.40, 0.42, 0.25), vec3(0.86, 0.72, 0.6), haut);
	BACKLIGHT = teinte * 0.3 * haut;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
}
