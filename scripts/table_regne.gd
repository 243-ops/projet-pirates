extends Node3D
## La table du royaume dans la salle du trône : la maquette, et E pour gouverner (scripts/regne.gd, écran scenes/ui/table_royaume.gd).

@export var distance_interaction := 2.9
var regne: Node


func _ready() -> void:
	add_to_group("interactif")
	var m: Node3D = preload("res://scripts/maquette_royaume.gd").creer(regne.id, regne)
	m.position.y = 0.915
	add_child(m)


func texte_invite() -> String:
	if not regne.actif():
		return "La table du royaume : elle attend une couronne"
	return "E : gouverner" + ("" if regne.ordres() == 0 else " (%d ordre%s à donner)" % [regne.ordres(), "s" if regne.ordres() > 1 else ""])


func interagir(_joueur: Node3D) -> void:
	if regne.actif():
		get_tree().current_scene.ouvrir_table(regne.id)
