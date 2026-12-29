shader_type spatial;
// Pierres dressées de l'Île Sablier (scripts/gres.gd) : arches et cheminées de grès, ensablées au pied.
#include "res://scenes/world/gres.gdshaderinc"
uniform sampler2D roche : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D roche_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec3 monde;
varying vec3 normale;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize(vec3(normale.z, 0.0, -normale.x) + vec3(0.001, 0.0, 0.0));
	BINORMAL = cross(normale, TANGENT);
}

void fragment() {
	vec3 p = poids_faces(normale);
	vec3 c = gres(monde, p, roche, bruit);
	float grain = texture(bruit, monde.xz * 0.21).r;
	// Le sable s'accroche sur les replats.
	float sable = smoothstep(0.72, 0.9, normale.y + (grain - 0.45) * 0.5);
	c = mix(c, vec3(0.74, 0.47, 0.25), sable * 0.75);
	ALBEDO = min((c) * 1.35, vec3(0.9));
	NORMAL_MAP = trois(roche_relief, monde * vec3(0.17, 0.3, 0.17), p);
	NORMAL_MAP_DEPTH = mix(1.7, 0.6, sable);
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
}
