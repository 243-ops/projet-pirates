extends "res://scenes/pnj/pnj.gd"
## Le capitaine du port : il confie la première barque une fois l'entraînement réussi,
## puis vend un plus gros bateau (le sloop) à ceux qui ont assez d'or.

@export var prix_sloop := 400

var barque_presentee := false
var vente_en_cours := false


func _ready() -> void:
	super()
	add_to_group("capitaine_port")
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)
	add_to_group("sauvegarde")


func donnees_sauvegarde() -> Dictionary:
	return {"barque_presentee": barque_presentee}


func charger_sauvegarde(donnees: Dictionary) -> void:
	barque_presentee = donnees.get("barque_presentee", false)


func _barque():
	return get_tree().get_first_node_in_group("barque_joueur")


func _preparer_dialogue(_pnj: Node3D) -> void:
	vente_en_cours = false
	choix = []
	var barque = _barque()
	if not GameState.bateau_debloque:
		lignes = [
			"Halte, moussaillon ! Je suis %s, je surveille le port." % nom,
			"Une barque, toi ? Prouve d'abord ta valeur à Maître Gaspard, au terrain d'entraînement à l'est.",
		]
	elif not barque_presentee:
		lignes = [
			"Gaspard m'a parlé de toi ! Il paraît que tu as chassé des bandits.",
			"Alors cette barque est à toi. Elle est amarrée au bout du ponton.",
			"Monte à bord avec E. ZQSD pour naviguer, clic gauche pour tirer au canon, E près d'une côte pour débarquer.",
			"Et n'oublie pas : un porteur de fruit coule comme une pierre. Ne tombe pas à l'eau !",
		]
	elif barque and barque.niveau < 2:
		if GameState.pieces_or >= prix_sloop:
			vente_en_cours = true
			lignes = [
				"Ta barque te va bien, mais un vrai pirate mérite un vrai navire.",
				"J'ai un sloop à vendre : deux fois plus solide, plus rapide, deux canons et de la place pour un équipage.",
				"Il est à toi pour %d pièces d'or. Marché conclu ?" % prix_sloop,
			]
			choix = ["Acheter le sloop (%d or)" % prix_sloop, "Pas maintenant"]
		else:
			lignes = [
				"Bon vent, moussaillon ! J'ai un sloop à vendre, si un jour tu as %d pièces d'or." % prix_sloop,
				"Les bandits en mer transportent souvent de l'or… Il suffit de couler leurs navires !",
			]
	else:
		lignes = ["Il a fière allure, ton sloop ! Bon vent, capitaine !"]


func _on_dialogue_termine(_pnj: Node3D) -> void:
	if GameState.bateau_debloque and not barque_presentee:
		barque_presentee = true
		var barque = _barque()
		GameState.definir_quete("Monte dans ta barque au bout du ponton (E) et prends la mer !",
			barque.global_position if barque else null)
	elif vente_en_cours and GameState.dernier_choix == 0 and GameState.pieces_or >= prix_sloop:
		vente_en_cours = false
		GameState.ajouter_or(-prix_sloop)
		_barque().ameliorer(2)
		GameState.afficher_message("Tu as acheté le sloop ! Il t'attend au bout du ponton.")
		if GameState.equipage.size() < 3:
			GameState.definir_quete("Un sloop sans équipage, ça ne va pas loin : recrute des marins au village (et ailleurs ?).",
				Vector3(-36, 1, 0))
		GameState.sauvegarder(true)
