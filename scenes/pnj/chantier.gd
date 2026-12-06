extends "res://scenes/pnj/pnj.gd"
## Le chantier naval du port : on y achète les pièces de son bateau (coque, canons, voiles),
## puis on les améliore. Au-delà du niveau 1, il faut un charpentier dans l'équipage,
## d'un niveau au moins égal au niveau visé moins 1. Voir scripts/equipement.gd.

const Equipement = preload("res://scripts/equipement.gd")
const Equipage = preload("res://scripts/equipage.gd")

var ids: Array = []
var bateau = null


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)


func _preparer_dialogue(_pnj: Node3D) -> void:
	choix = []
	ids = []
	bateau = get_tree().get_first_node_in_group("barque_joueur")
	if not GameState.bateau_debloque or bateau == null:
		lignes = ["Le chantier naval ! On y équipe les bateaux… quand on en a un."]
		return
	var n: int = bateau.niveau
	lignes = ["Bienvenue au chantier ! Que veux-tu améliorer sur ton %s ?" % bateau.nom_bateau()]
	if not GameState.a_dans_equipage("charpentier"):
		lignes.append("Je pose les pièces de niveau 1. Pour aller plus loin, il te faudra un charpentier à bord.")
	else:
		lignes.append("Ton charpentier est niveau %d : il peut monter des pièces jusqu'au niveau %d." % [
			Equipage.niveau_membre("charpentier"), mini(Equipage.niveau_membre("charpentier") + 1, Equipement.NIVEAU_MAX_PIECE)])
	for id in Equipement.PIECES:
		var niv := Equipement.niveau_piece(n, id)
		if niv >= Equipement.NIVEAU_MAX_PIECE:
			continue
		ids.append(id)
		choix.append("%s niv. %d → %d : %d or" % [Equipement.PIECES[id]["nom"], niv, niv + 1, Equipement.prix_piece(n, id)])
	if ids.is_empty():
		lignes = ["Ton %s est au maximum de ce que je sais faire. Superbe navire !" % bateau.nom_bateau()]


func _on_dialogue_termine(_pnj: Node3D) -> void:
	var numero := GameState.dernier_choix
	if numero < 0 or numero >= ids.size() or bateau == null:
		return
	var id: String = ids[numero]
	var n: int = bateau.niveau
	var vise := Equipement.niveau_piece(n, id) + 1
	if vise >= 2 and not GameState.a_dans_equipage("charpentier"):
		GameState.afficher_message("Il faut un charpentier dans l'équipage pour améliorer cette pièce.")
		return
	if vise >= 2 and Equipage.niveau_membre("charpentier") < vise - 1:
		GameState.afficher_message("Ton charpentier doit être niveau %d. Il progresse en mer, en coulant des navires !" % (vise - 1))
		return
	var prix := Equipement.prix_piece(n, id)
	if GameState.pieces_or < prix:
		GameState.afficher_message("Pas assez d'or ! Il te faut %d pièces." % prix)
		return
	GameState.ajouter_or(-prix)
	GameState.drapeaux["piece_%d_%s" % [n, id]] = vise
	bateau.appliquer_ameliorations()
	GameState.afficher_message("%s de ton %s : niveau %d !" % [Equipement.PIECES[id]["nom"], bateau.nom_bateau(), vise])
	Sons.jouer("hache", global_position)
	GameState.sauvegarder(true)
