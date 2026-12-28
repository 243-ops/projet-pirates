shader_type spatial;
// Sol d'un royaume sans l'extension Terrain3D : des grilles plates soulevées par la carte des hauteurs.
// COLOR.r = 1 au bas des jupes, qui cachent les joints entre deux niveaux de détail.
#include "res://scenes/world/royaume.gdshaderinc"

varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	monde.y = hauteur_sol(monde.xz);
	VERTEX.y = monde.y - MODEL_MATRIX[3].y - COLOR.r * 4.0;
	NORMAL = normale_sol(monde.xz, 1.0);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 n = normale_sol(monde.xz, 1.0);
	vec3 c;
	vec3 r;
	float f;
	float g;
	float o;
	sol_royaume(monde, n, length(VERTEX), c, r, f, g, o);
	vec3 t = normalize(cross(n, vec3(0.0, 0.0, 1.0)));
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	TANGENT = mat3(VIEW_MATRIX) * t;
	BINORMAL = mat3(VIEW_MATRIX) * cross(t, n);
	ALBEDO = c;
	NORMAL_MAP = r;
	NORMAL_MAP_DEPTH = f;
	ROUGHNESS = g;
	SPECULAR = 0.35;
	AO = o;
}
