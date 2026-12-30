shader_type spatial;
// La même fresque, sur la vraie pierre : couverte de terre, puis brossée, avec ses cassures recollées.
#include "res://scenes/ui/fresque.gdshaderinc"
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 pierre : source_color = vec3(0.62, 0.56, 0.47);
uniform vec3 sable : source_color = vec3(0.52, 0.41, 0.27);
uniform float couverte = 1.0;
uniform float fissures = 0.0;

void fragment() {
	float h = texture(relief, UV).r;
	float g = texture(grain, UV * vec2(3.2, 2.4)).r;
	float gros = texture(grain, UV * vec2(0.8, 0.6) + 0.2).r;
	// Un coin de gravure dépasse toujours : c'est lui qui attire l'œil.
	float coin = smoothstep(0.62, 0.20, distance(UV, vec2(0.84, 0.16)));
	float t = couverte * smoothstep(0.35, 0.62, 1.05 - coin * 1.25 + (0.6 - h) * 0.3 + (g - 0.5) * 0.5);
	vec2 e = vec2(1.0 / 1024.0, 1.0 / 768.0) * 1.5;
	vec2 pente = vec2(texture(relief, UV + vec2(e.x, 0.0)).r - texture(relief, UV - vec2(e.x, 0.0)).r,
		texture(relief, UV + vec2(0.0, e.y)).r - texture(relief, UV - vec2(0.0, e.y)).r);
	vec3 roche = pierre * (0.55 + 0.6 * h) * (0.8 + 0.4 * gros);
	roche = mix(roche, roche * vec3(0.95, 0.60, 0.42), 0.4 * smoothstep(0.62, 0.40, h));
	float q = morceau(UV).y;
	roche *= mix(1.0, 0.35 + 0.65 * smoothstep(0.0, 0.010, q), fissures);
	ALBEDO = mix(roche, sable * (0.6 + 0.7 * g), t);
	NORMAL_MAP = vec3(vec2(0.5) + vec2(-pente.x, pente.y) * 2.6 * (1.0 - t) + (g - 0.5) * 0.35 * t, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
