extends "res://scenes/pnj/pnj.gd"
## La reine de l'île, dans son palais : elle garde une collection de fruits rares
## et en cède un contre une grosse somme. Le joueur change alors de fruit :
## ses règles et ses techniques restent, mais l'élément change.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")

@export var prix_fruit := 1500

var proposes: Array = []


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)


func _preparer_dialogue(_pnj: Node3D) -> void:
	choix = []
	proposes = []
	if not GameState.has_fruit:
		lignes = [
			"Sois le bienvenu au palais, voyageur. Je suis %s, reine de cette île." % nom,
			"Ma collection de fruits rares n'intéresse que ceux qui en ont déjà goûté un… Reviens alors.",
		]
		return
	lignes = [
		"Ah, un porteur du %s ! Je collectionne les fruits rares de l'archipel." % GameState.nom_fruit,
		"Pour %d pièces d'or, je t'en cède un. Ton ancien pouvoir s'effacera, mais tes techniques resteront." % prix_fruit,
	]
	for fruit in Pouvoir.FRUITS:
		if fruit != GameState.nom_fruit:
			proposes.append(fruit)
			choix.append("%s (%s) : %d or" % [fruit, Pouvoir.FRUITS[fruit]["effet"], prix_fruit])


func _on_dialogue_termine(_pnj: Node3D) -> void:
	var numero := GameState.dernier_choix
	if numero < 0 or numero >= proposes.size():
		return
	if GameState.pieces_or < prix_fruit:
		GameState.afficher_message("La reine sourit : « Reviens avec %d pièces d'or. »" % prix_fruit)
		return
	GameState.ajouter_or(-prix_fruit)
	var joueur = get_tree().get_first_node_in_group("joueur")
	GameState.nom_fruit = proposes[numero]
	if joueur:
		joueur.changer_de_fruit(proposes[numero])
	GameState.sauvegarder(true)
