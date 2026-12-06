extends "res://scenes/pnj/pnj.gd"
## Le forgeron vend des équipements qui améliorent le joueur (voir scripts/equipement.gd).
## Les pièces de bateau se trouvent au chantier naval du port.

const Equipement = preload("res://scripts/equipement.gd")

var en_vente: Array = []


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)


func _preparer_dialogue(_pnj: Node3D) -> void:
	en_vente = Equipement.JOUEUR.keys().filter(func(id): return not Equipement.a(id))
	choix = []
	if en_vente.is_empty():
		lignes = ["Tu portes tout ce que je sais forger. Pour ton bateau, va voir le chantier naval du port !"]
		return
	lignes = ["Bienvenue à la forge ! Mes équipements rendent un pirate plus fort, plus rapide, plus solide."]
	for id in en_vente:
		choix.append("%s : %d or" % [Equipement.JOUEUR[id]["nom"], Equipement.JOUEUR[id]["prix"]])


func _on_dialogue_termine(_pnj: Node3D) -> void:
	var numero := GameState.dernier_choix
	if numero < 0 or numero >= en_vente.size():
		return
	var infos: Dictionary = Equipement.JOUEUR[en_vente[numero]]
	if GameState.pieces_or < infos["prix"]:
		GameState.afficher_message("Pas assez d'or ! Il te faut %d pièces." % infos["prix"])
		return
	GameState.ajouter_or(-infos["prix"])
	GameState.drapeaux["equip_" + en_vente[numero]] = true
	var joueur = get_tree().get_first_node_in_group("joueur")
	if joueur:
		joueur.soigner()
	GameState.afficher_message("Tu t'équipes : %s !" % infos["nom"])
	Sons.jouer("hache", global_position)
	GameState.sauvegarder(true)
