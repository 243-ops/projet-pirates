extends RefCounted
## Aides pour les bateaux : éviter les îles et trouver où débarquer.

## Les bateaux restent dans ce rectangle (x, z) : l'archipel, puis le royaume d'Orvelane à l'est.
const LIMITES := Rect2(-650, -650, 2350, 1300)


static func position_bloquee(arbre: SceneTree, p: Vector3, marge := 2.0) -> bool:
	if not LIMITES.has_point(Vector2(p.x, p.z)):
		return true
	for ile in arbre.get_nodes_in_group("ile"):
		if ile.bloque(p, marge):
			return true
	return false


static func point_de_debarquement(arbre: SceneTree, p: Vector3) -> Variant:
	for ile in arbre.get_nodes_in_group("ile"):
		var point = ile.point_de_debarquement(p)
		if point != null:
			return point
	return null


## Angle de tir (radians) pour atteindre une cible à « distance » mètres avec cette vitesse.
static func angle_de_tir(distance: float, vitesse: float, gravite := 9.8) -> float:
	var s := gravite * distance / (vitesse * vitesse)
	if s >= 1.0:
		return PI / 4.0
	return 0.5 * asin(s)
