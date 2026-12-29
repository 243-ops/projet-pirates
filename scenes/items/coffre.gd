extends StaticBody3D
## Un coffre au trésor : E pour l'ouvrir et récupérer les pièces d'or.
## Il peut être gardé : « verrou » est une fonction qui renvoie la raison
## pour laquelle on ne peut pas encore l'ouvrir (ou "" si c'est bon).
## Une fois ouvert, il le reste (drapeau de sauvegarde).

const Effets = preload("res://scripts/effets.gd")

signal ouvert

@export var recompense_or := 250
@export var distance_interaction := 2.6
## Nom du drapeau de sauvegarde (un par coffre !).
@export var drapeau := "coffre"

var est_ouvert := false
var verrou: Callable

@onready var couvercle: Node3D = $Couvercle


func _ready() -> void:
	preload("res://scripts/coffre_modele.gd").habiller(self)
	if GameState.drapeaux.get(drapeau, false):
		_rester_ouvert()
	else:
		add_to_group("interactif")
	GameState.partie_chargee.connect(func():
		if GameState.drapeaux.get(drapeau, false):
			_rester_ouvert())


func texte_invite() -> String:
	return "E : ouvrir le coffre"


func interagir(_joueur: Node3D) -> void:
	if est_ouvert:
		return
	if verrou.is_valid():
		var raison: String = verrou.call()
		if raison != "":
			GameState.afficher_message(raison)
			return
	_rester_ouvert()
	var animation := create_tween()
	couvercle.rotation.x = 0.0
	animation.tween_property(couvercle, "rotation:x", 1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sons.jouer("coffre", global_position)
	Effets.eclat(get_parent(), global_position + Vector3.UP * 0.8, Color(1.0, 0.85, 0.3), 24, 5.0)
	GameState.drapeaux[drapeau] = true
	GameState.ajouter_or(recompense_or)
	GameState.afficher_message("Un trésor ! +%d pièces d'or." % recompense_or)
	ouvert.emit()
	GameState.sauvegarder(true)


func _rester_ouvert() -> void:
	est_ouvert = true
	remove_from_group("interactif")
	couvercle.rotation.x = 1.9
