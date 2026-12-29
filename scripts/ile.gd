extends Node3D
## Une île, vue par les bateaux : un disque de sable de rayon « rayon » autour du nœud.
## Les bateaux ne peuvent pas y entrer, et on peut y débarquer quand on est tout près.
## Une île peut avoir un ponton (zone interdite aux bateaux, et lieu de débarquement).

## Rayon de la plage (m).
@export var rayon := 60.0
@export var nom_ile := "Île"
@export var a_un_ponton := false
## Zone du ponton, en coordonnées locales X/Z (position du coin, puis taille).
@export var zone_ponton := Rect2(-1.5, 57, 3, 14)
## Où poser le joueur quand il débarque au ponton (coordonnées locales).
@export var bout_du_ponton := Vector3(0, 1.5, 68)
## Hauteur de la rive où l'on débarque sans ponton.
var hauteur_rive := 1.0


func _ready() -> void:
	add_to_group("ile")


func distance_a_la_cote(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() - rayon


## Vrai si un bateau à la position p (avec une marge en mètres) toucherait l'île ou son ponton.
func bloque(p: Vector3, marge: float) -> bool:
	if distance_a_la_cote(p) < marge:
		return true
	if a_un_ponton:
		var local := to_local(p)
		return zone_ponton.grow(marge).has_point(Vector2(local.x, local.z))
	return false


## Où poser le joueur s'il débarque depuis p, ou null si c'est trop loin.
func point_de_debarquement(p: Vector3) -> Variant:
	if a_un_ponton:
		var bout := to_global(bout_du_ponton)
		if Vector2(p.x - bout.x, p.z - bout.z).length() < 7.0:
			return bout
	if distance_a_la_cote(p) < 7.0:
		var direction := Vector2(p.x - global_position.x, p.z - global_position.z).normalized()
		var rive := direction * (rayon - 4.0)
		return _place_libre(Vector3(global_position.x + rive.x, global_position.y + 1.5, global_position.z + rive.y))
	return null


## On descend sur le sable, jamais dans un rocher : la place libre la plus proche le long de la rive.
func _place_libre(ou: Vector3) -> Vector3:
	for ecart in [0.0, 0.12, -0.12, 0.24, -0.24, 0.4, -0.4, 0.6, -0.6]:
		var g: Vector3 = global_position + (ou - global_position).rotated(Vector3.UP, ecart)
		var forme := SphereShape3D.new()
		forme.radius = 0.55
		var requete := PhysicsShapeQueryParameters3D.new()
		requete.shape = forme
		requete.collision_mask = 1
		requete.transform.origin = Vector3(g.x, global_position.y + hauteur_rive + 0.9, g.z)
		if get_world_3d().direct_space_state.intersect_shape(requete, 1).is_empty():
			return g
	return ou
