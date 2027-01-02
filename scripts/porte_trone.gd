extends Node3D
## La grande porte du château : E pour entrer dans la salle du trône (posée par scripts/couronne.gd).

@export var distance_interaction := 2.6
var couronne: Node3D


func _ready() -> void:
	add_to_group("interactif")


func ouverte() -> bool:
	return couronne.acte() in ["trone", "fini"]


func texte_invite() -> String:
	return "E : entrer dans la salle du trône" if ouverte() else "E : pousser la grande porte"


func interagir(joueur: Node3D) -> void:
	if not ouverte():
		Sons.jouer("bois_brise", global_position, -14.0)
		GameState.afficher_message("La salle du trône est scellée à la cire grise. Il faudra les quatre voix pour l'ouvrir.")
		return
	load("res://scripts/salle_trone.gd").entrer_dans_la_salle(joueur, couronne, to_global(Vector3(0, 0.3, 3.4)))
