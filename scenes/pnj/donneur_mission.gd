extends "res://scenes/pnj/pnj.gd"
## Un habitant qui propose une mission annexe pour gagner de l'or.
## La mission compte quelque chose dans GameState.compteurs (le « compteur ») :
## des objets à ramasser (scenes/items/objet_mission.gd, même compteur),
## des pillards coulés (« pillards_coules »), etc.
## Les lignes peuvent contenir %d : il est remplacé par le nombre demandé.

@export var id_mission := "herbes_de_lune"
@export var titre_mission := "Herbes de lune"
@export var compteur := "herbes_de_lune"
@export var nombre := 5
@export var recompense := 100
## Drapeau de GameState à avoir pour qu'il propose la mission (vide = aucun).
@export var condition := ""
@export var lignes_condition: PackedStringArray = []
## Il présente la mission ; un choix « J'accepte / Non merci » est ajouté.
@export var lignes_proposition: PackedStringArray = []
## Mission en cours, pas encore réussie.
@export var lignes_en_cours: PackedStringArray = []
## Quand on revient avec la mission réussie (avant la récompense).
@export var lignes_reussite: PackedStringArray = []
## Une fois la mission finie.
@export var lignes_apres: PackedStringArray = ["Merci encore pour ton aide !"]

var proposition := false
var remise := false


func _ready() -> void:
	super()
	va_parler.connect(_preparer_dialogue)
	dialogue_termine.connect(_on_dialogue_termine)


func _remplir(modele_lignes: PackedStringArray) -> PackedStringArray:
	var resultat := PackedStringArray()
	for ligne in modele_lignes:
		resultat.append(ligne.replace("%d", str(nombre)))
	return resultat


func texte_invite() -> String:
	if GameState.mission_reussie(id_mission):
		return "E : rendre la mission à %s" % nom
	if GameState.etat_mission(id_mission) == 0 and _condition_remplie():
		return "E : parler à %s (mission)" % nom
	return super()


func _condition_remplie() -> bool:
	return condition == "" or GameState.drapeaux.get(condition, false)


func _preparer_dialogue(_pnj: Node3D) -> void:
	proposition = false
	remise = false
	choix = []
	match GameState.etat_mission(id_mission):
		0:
			if not _condition_remplie():
				lignes = _remplir(lignes_condition)
			else:
				proposition = true
				lignes = _remplir(lignes_proposition)
				lignes.append("Je te donnerai %d pièces d'or. Tu acceptes ?" % recompense)
				choix = ["J'accepte !", "Non merci"]
		GameState.MISSION_EN_COURS:
			if GameState.mission_reussie(id_mission):
				remise = true
				lignes = _remplir(lignes_reussite)
				lignes.append("Voici tes %d pièces d'or, comme promis." % recompense)
			else:
				lignes = _remplir(lignes_en_cours)
				lignes.append("Où en es-tu ? %d sur %d." % [GameState.progression_mission(id_mission), nombre])
		_:
			lignes = _remplir(lignes_apres)


func _on_dialogue_termine(_pnj: Node3D) -> void:
	if proposition and GameState.dernier_choix == 0:
		GameState.accepter_mission(id_mission, titre_mission, nom, compteur, nombre)
		GameState.afficher_message("Nouvelle mission : %s (0 / %d)" % [titre_mission, nombre])
		GameState.sauvegarder(true)
	elif remise:
		GameState.terminer_mission(id_mission)
		GameState.ajouter_or(recompense)
		GameState.afficher_message("Mission « %s » terminée ! +%d pièces d'or." % [titre_mission, recompense])
		GameState.sauvegarder(true)
	proposition = false
	remise = false
