extends "res://scenes/pnj/pnj.gd"
## Le forgeron vend des améliorations pour le bateau du joueur (une seule fois chacune).
## Elles sont gardées dans GameState.drapeaux ; scenes/bateaux/barque.gd les lit.

const ARTICLES := [
	{"drapeau": "renfort_coque", "nom": "Renfort de coque (+50 coque)", "prix": 150},
	{"drapeau": "boulets_fonte", "nom": "Boulets de fonte (+10 dégâts)", "prix": 200},
]

var en_vente: Array = []


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)


func _preparer_dialogue(_pnj: Node3D) -> void:
	en_vente = ARTICLES.filter(func(a): return not GameState.drapeaux.get(a["drapeau"], false))
	choix = []
	if not GameState.bateau_debloque:
		lignes = [
			"Bienvenue à la forge ! Ici, on travaille le fer pour les navires.",
			"Reviens quand tu auras un bateau, moussaillon.",
		]
		return
	if en_vente.is_empty():
		lignes = ["Ton bateau a tout ce que je sais forger. Il est solide comme un roc !"]
		return
	lignes = ["Bienvenue à la forge ! Qu'est-ce qui te ferait plaisir pour ton bateau ?"]
	for article in en_vente:
		choix.append("%s : %d or" % [article["nom"], article["prix"]])
	choix.append("Rien, merci")


func _on_dialogue_termine(_pnj: Node3D) -> void:
	var numero := GameState.dernier_choix
	if numero < 0 or numero >= en_vente.size():
		return
	var article: Dictionary = en_vente[numero]
	if GameState.pieces_or < article["prix"]:
		GameState.afficher_message("Pas assez d'or ! Il te faut %d pièces." % article["prix"])
		return
	GameState.ajouter_or(-article["prix"])
	GameState.drapeaux[article["drapeau"]] = true
	var bateau = get_tree().get_first_node_in_group("barque_joueur")
	if bateau:
		bateau.appliquer_ameliorations()
	GameState.afficher_message("Le forgeron installe : %s !" % article["nom"])
	Sons.jouer("hache", global_position)
	GameState.sauvegarder(true)
