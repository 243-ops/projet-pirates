extends Node3D
## La lampe éteinte, en haut du phare du Caillou (scripts/phare_caillou.gd) : à rallumer quand Rosmonde a ses éclats de lentille.

const MISSION := "eclats_lentille"
@export var distance_interaction := 2.9


func _ready() -> void:
	add_to_group("interactif")


func _prete() -> bool:
	return GameState.missions.has(MISSION) and int(GameState.missions[MISSION]["etat"]) == GameState.MISSION_FINIE


func texte_invite() -> String:
	return "E : remonter la lentille et allumer" if _prete() else "E : regarder la lampe"


func interagir(_joueur: Node) -> void:
	if not _prete():
		GameState.afficher_message("La mèche est neuve, l'huile est claire. Mais la lentille n'a plus qu'un trou au milieu.")
		return
	remove_from_group("interactif")
	get_parent().rallumer()
	queue_free()
