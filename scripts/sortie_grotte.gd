extends Node3D
## La lumière du jour au bout de la galerie : E pour ressortir (scripts/grotte.gd).

@export var distance_interaction := 3.4
var grotte: Node3D


func _ready() -> void:
	add_to_group("interactif")


func texte_invite() -> String:
	return "E : remonter à l'air libre"


func interagir(_joueur: Node3D) -> void:
	grotte.sortir()
