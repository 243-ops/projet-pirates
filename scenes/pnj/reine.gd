extends "res://scenes/pnj/pnj.gd"
## La reine de l'île, dans son palais : elle garde une collection de fruits rares
## et en cède un contre une grosse somme. Le joueur change alors de fruit :
## ses règles et ses techniques restent, mais l'élément change.

const H = preload("res://scripts/habillage.gd")
const Costumes = preload("res://scripts/costumes_chefs.gd")
const Fruits = preload("res://scripts/fruits.gd")
const Registre = preload("res://scripts/registre_fruits.gd")
## Nombre de fruits rares présentés à chaque visite (sur les 100 de l'archipel).
const NB_PROPOSES := 3

@export var prix_fruit := 1500

var proposes: Array = []


func _ready() -> void:
	super()
	_costume_royal()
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
	# La collection change à chaque visite : quelques fruits, puis un fruit mystère moins cher.
	# Seulement des fruits que personne ne porte ; l'ancien retournera dans le monde.
	var tous: Array = Registre.libres()
	if tous.size() <= NB_PROPOSES:
		lignes = ["Tous les fruits de l'archipel ont trouvé leur porteur. Reviens plus tard, %s." % GameState.nom_pirate()]
		return
	tous.shuffle()
	for fruit in tous.slice(0, NB_PROPOSES):
		proposes.append(fruit)
		choix.append("%s (%s) : %d or" % [fruit, Fruits.infos(fruit)["effet"], GameState.prix(prix_fruit)])
	proposes.append(tous[NB_PROPOSES])
	choix.append("Un fruit mystère, tiré au hasard : %d or" % GameState.prix(prix_fruit / 2))


func _on_dialogue_termine(_pnj: Node3D) -> void:
	var numero := GameState.dernier_choix
	if numero < 0 or numero >= proposes.size():
		return
	var prix := GameState.prix(prix_fruit / 2 if numero == proposes.size() - 1 else prix_fruit)
	if GameState.pieces_or < prix:
		GameState.afficher_message("La reine sourit : « Reviens avec %d pièces d'or. »" % prix)
		return
	GameState.ajouter_or(-prix)
	GameState.gagner_competence("commerce", 5)
	var joueur = get_tree().get_first_node_in_group("joueur")
	GameState.nom_fruit = proposes[numero]
	Registre.prendre(proposes[numero])
	if joueur:
		joueur.changer_de_fruit(proposes[numero])
	GameState.sauvegarder(true)


## Robe bleu nuit et or, manteau pourpre et couronne aux perles.
func _costume_royal() -> void:
	var perso = modele
	if perso == null or perso.squelette == null:
		return
	for maillage in perso.modele.find_children("*", "MeshInstance3D", true, false):
		Costumes._recolorer(maillage, {"Laine_Bleue": Color(0.07, 0.13, 0.3), "Laine_Marine": Color(0.72, 0.50, 0.18),
			"Lin_Blanc": Color(0.10, 0.18, 0.40), "Lin": Color(0.72, 0.50, 0.18), "Corde": Color(0.85, 0.6, 0.22)})
	var sq: Skeleton3D = perso.squelette
	H._cape(sq, 5, Color(0.36, 0.04, 0.08))
	H.accessoire(sq, "femmes", "Chapeau_6")
