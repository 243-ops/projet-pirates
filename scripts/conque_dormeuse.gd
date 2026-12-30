extends Node3D
## La grande conque des Berceurs, au milieu du village : on y souffle, et la Vieille répond de tout son corps.

const Sensations := preload("res://scripts/sensations.gd")
@export var distance_interaction := 2.6
var _joue := false


func _ready() -> void:
	add_to_group("interactif")


func texte_invite() -> String:
	return "" if _joue else "E : souffler dans la conque"


func interagir(_joueur: Node) -> void:
	if _joue:
		return
	_joue = true
	Sons.jouer("conque", global_position + Vector3.UP)
	await get_tree().create_timer(3.4).timeout
	Sons.jouer("ronflement", global_position, 3.0, 0.03)
	Sensations.secouer(0.25)
	if not GameState.drapeaux.get("conque_soufflee", false):
		GameState.drapeaux["conque_soufflee"] = true
		GameState.afficher_message("Le sol se soulève d'une main, puis redescend. Elle a répondu.")
		GameState.gagner_xp(30)
	await get_tree().create_timer(3.0).timeout
	_joue = false
