extends "res://scenes/pnj/pnj.gd"
## Un marchand de tenues, d'armes et de matériaux (voir scripts/objets.gd).
## - boutique = "forge" (armes) ou "tailleur" (vêtements jusqu'au niveau 3) ;
## - materiaux_vendus : matériaux qu'il vend à l'unité, avec leur prix.
## Il propose au plus 5 articles (touches 1 à 5) : les moins chers que le joueur n'a pas encore.

const Objets = preload("res://scripts/objets.gd")

@export_enum("forge", "tailleur") var boutique := "tailleur"
@export var materiaux_vendus := {}
@export var accueil: PackedStringArray = ["Bienvenue ! Jette un œil."]

var en_vente: Array = []


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)


func _preparer_dialogue(_pnj: Node3D) -> void:
	en_vente = []
	choix = []
	var objets: Array = Objets.tous().keys().filter(func(id):
		return Objets.infos(id)["vente"] == boutique and not GameState.possede(id))
	objets.sort_custom(func(a, b): return Objets.infos(a)["prix"] < Objets.infos(b)["prix"])
	for id in objets.slice(0, 5 - mini(materiaux_vendus.size(), 2)):
		var o := Objets.infos(id)
		en_vente.append(id)
		choix.append("%s (%s) : %d or" % [o["nom"], Objets.texte_stats(o["stats"]), GameState.prix(o["prix"])])
	for m in materiaux_vendus.keys().slice(0, 2):
		en_vente.append("materiau:" + m)
		choix.append("%s ×3 : %d or" % [Objets.nom_materiau(m), GameState.prix(int(materiaux_vendus[m]) * 3)])
	lignes = accueil.duplicate()
	if en_vente.is_empty():
		lignes.append("Je n'ai plus rien à te vendre que tu n'aies déjà !")
	else:
		lignes.append("Tes tenues se changent dans le menu (C). Tu peux aussi coudre les tiennes, si tu as les matériaux.")


func _on_dialogue_termine(_pnj: Node3D) -> void:
	var numero := GameState.dernier_choix
	if numero < 0 or numero >= en_vente.size():
		return
	var id: String = en_vente[numero]
	var prix: int
	if id.begins_with("materiau:"):
		prix = GameState.prix(int(materiaux_vendus[id.trim_prefix("materiau:")]) * 3)
	else:
		prix = GameState.prix(Objets.infos(id)["prix"])
	if GameState.pieces_or < prix:
		GameState.afficher_message("Pas assez d'or ! Il te faut %d pièces." % prix)
		return
	GameState.ajouter_or(-prix)
	GameState.gagner_competence("commerce", 3)
	Sons.jouer("pieces")
	if id.begins_with("materiau:"):
		GameState.ajouter_materiau(id.trim_prefix("materiau:"), 3)
		GameState.afficher_message("Tu achètes 3 %s." % Objets.nom_materiau(id.trim_prefix("materiau:")))
	else:
		GameState.obtenir_objet(id)
		GameState.afficher_message("Tu achètes : %s !" % Objets.infos(id)["nom"])
	GameState.sauvegarder(true)
