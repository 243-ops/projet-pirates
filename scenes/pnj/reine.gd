extends "res://scenes/pnj/pnj.gd"
## La reine de l'île, dans son palais : elle garde une collection de fruits rares
## et en cède un contre une grosse somme. Le joueur change alors de fruit :
## ses règles et ses techniques restent, mais l'élément change.

const H = preload("res://scripts/habillage.gd")
const Costumes = preload("res://scripts/costumes_chefs.gd")
const Fruits = preload("res://scripts/fruits.gd")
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
	var tous: Array = Fruits.tous().keys()
	tous.erase(GameState.nom_fruit)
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
	if joueur:
		joueur.changer_de_fruit(proposes[numero])
	GameState.sauvegarder(true)


## Robe bleu nuit et or, manteau pourpre et couronne aux perles.
func _costume_royal() -> void:
	var perso = modele
	if perso == null or perso.squelette == null:
		return
	for maillage in perso.modele.find_children("*", "MeshInstance3D", true, false):
		Costumes._recolorer(maillage, {"LimeGreen": Color(0.07, 0.13, 0.3), "Gold": Color(0.85, 0.6, 0.22)})
	var sq: Skeleton3D = perso.squelette
	var dore: Material = H._matiere(Color(0.9, 0.64, 0.24), 0.85, 0.28)
	var perle: Material = H._matiere(Color(0.93, 0.9, 0.85), 0.1, 0.12)
	H._cape(sq, 5, Color(0.36, 0.04, 0.08))
	H._pres_de(sq, "Head", H._anneau(0.118, 0.136), dore, Vector3(0, 0.235, -0.005))
	for i in 9:
		var a := TAU * i / 9.0
		var haut := 0.1 if i % 3 == 0 else 0.065
		var p := Vector3(sin(a) * 0.128, 0.24, cos(a) * 0.128 - 0.005)
		H._pres_de(sq, "Head", H._cylindre(0.004, 0.02, haut, 5), dore, p + Vector3(0, haut / 2.0, 0))
		H._pres_de(sq, "Head", H._sphere(0.013), perle, p + Vector3(0, haut + 0.006, 0))
