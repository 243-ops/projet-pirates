extends Node3D
## Près de l'œil de la Vieille Dormeuse : on peut lui parler tout bas. Tant qu'on lui scie le dos, elle grogne. Une fois Maître Rabot
## chassé, elle donne son souffle : nager fatigue deux fois moins (drapeau « ami_de_la_mer », player.gd).

@export var distance_interaction := 5.0
var bete: Node3D
var _occupe := false


func _ready() -> void:
	add_to_group("interactif")


func texte_invite() -> String:
	return "" if _occupe else "E : murmurer à la Vieille"


func interagir(_joueur: Node) -> void:
	if _occupe:
		return
	_occupe = true
	Sons.jouer("ronflement", global_position, 3.0, 0.03)
	if not GameState.drapeaux.get("chef_dormeuse", false):
		GameState.afficher_message("Sa paupière se plisse. Quelque chose lui fait mal : sur son flanc droit, on scie.")
	elif not GameState.drapeaux.get("ami_de_la_mer", false):
		bete.regarder(9.0)
		GameState.drapeaux["ami_de_la_mer"] = true
		GameState.afficher_message("Un œil grand comme une barque te regarde, puis se referme. La Vieille te prête son souffle : nager te fatigue deux fois moins.")
		GameState.gagner_xp(80)
		GameState.sauvegarder()
	else:
		bete.regarder(6.0)
		GameState.afficher_message("Elle entrouvre un œil. Elle t'a reconnu. Elle se rendort.")
	await get_tree().create_timer(5.0).timeout
	_occupe = false
