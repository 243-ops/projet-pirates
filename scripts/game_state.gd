extends Node
## État global du jeu, chargé automatiquement (autoload « GameState »).
## Il garde le fruit, l'or, la quête, les dialogues et les messages,
## crée les touches du jeu au démarrage, et s'occupe de la sauvegarde.
##
## Sauvegarde : un nœud du groupe « sauvegarde » qui a les méthodes
## donnees_sauvegarde() -> Dictionary et charger_sauvegarde(donnees: Dictionary)
## est enregistré automatiquement (sous le chemin du nœud dans la scène).
## Pour un simple oui/non (coffre ouvert…), utiliser drapeaux : GameState.drapeaux["coffre_ouvert"] = true.

signal fruit_obtained(nom: String)
signal message_affiche(texte: String)
signal quete_change(texte: String)
signal vie_change(vie: int, vie_max: int)
signal or_change(montant: int)
signal invite_change(texte: String)
signal dialogue_affiche(nom: String, texte: String)
signal dialogue_ferme
signal bateau_pret
signal coque_change(vie: int, vie_max: int, visible: bool)
## Le joueur est revenu à la plage (chute à l'eau, K.O., naufrage).
signal joueur_reapparu
signal partie_chargee
## Les choix proposés à la fin d'un dialogue (touches 1, 2, 3…).
signal choix_affiches(choix: PackedStringArray)
## L'objectif de la quête a changé (pour la boussole).
signal objectif_change
signal equipage_change
## Une mission annexe a commencé, avancé ou s'est terminée.
signal missions_change
## Le niveau ou l'expérience du joueur a changé.
signal xp_change(niveau: int, xp: int, xp_suivant: int)
## La technique active du pouvoir a changé (texte vide = règles libres).
signal technique_change(texte: String)

const FICHIER_SAUVEGARDE := "user://sauvegarde.json"

var has_fruit := false
var pieces_or := 0
var bateau_debloque := false
var nom_fruit := ""
var quete_actuelle := ""
var drapeaux := {}
## Où aller pour la quête en cours (montré par la boussole).
var objectif := Vector3.ZERO
var a_un_objectif := false
## Identifiants des membres d'équipage recrutés (voir scripts/equipage.gd).
var equipage: Array = []
## Compteurs de choses faites (plantes cueillies, pillards coulés…), par identifiant.
var compteurs := {}
## Niveau et expérience du joueur ; expérience de chaque membre d'équipage.
var niveau := 1
var experience := 0
var xp_equipage := {}
## Ce que débloque chaque niveau du joueur (voir scenes/player/player.gd).
const DEBLOCAGES := {
	2: "la règle 4 : rebond",
	3: "la règle 5 : explosion",
	4: "la règle 6 : éventail (trois tirs à la fois)",
	5: "la maîtrise : ton pouvoir se recharge plus vite",
}
const NIVEAU_MAX := 10
## Missions annexes : identifiant → { etat, titre, donneur, compteur, nombre, depart }.
## etat : 1 = en cours, 2 = finie. Voir scenes/pnj/donneur_mission.gd.
var missions := {}

var en_dialogue := false
var _dialogue_lignes: PackedStringArray = []
var _dialogue_index := 0
var _dialogue_nom := ""
var _dialogue_pnj: Node = null
var _dialogue_choix: PackedStringArray = []
## Vrai quand la dernière ligne d'un dialogue attend un choix (touches 1, 2, 3).
var attend_choix := false
## Le choix fait à la fin du dernier dialogue : 0 pour le premier, -1 si on est parti sans choisir.
var dernier_choix := -1


func _ready() -> void:
	_creer_touches()


## Sans nom, le fruit est tiré au hasard (voir scripts/powers/pouvoir.gd, FRUITS).
func obtenir_fruit(nom := "") -> void:
	if nom == "":
		nom = preload("res://scripts/powers/pouvoir.gd").fruit_au_hasard()
	has_fruit = true
	nom_fruit = nom
	fruit_obtained.emit(nom)


func afficher_message(texte: String) -> void:
	message_affiche.emit(texte)


## Change la quête affichée. « vers » (facultatif) : où aller, montré par la boussole.
func definir_quete(texte: String, vers = null) -> void:
	quete_actuelle = texte
	quete_change.emit(texte)
	if vers is Vector3:
		definir_objectif(vers)
	else:
		effacer_objectif()


func definir_objectif(position: Vector3) -> void:
	objectif = position
	a_un_objectif = true
	objectif_change.emit()


func effacer_objectif() -> void:
	a_un_objectif = false
	objectif_change.emit()


func a_dans_equipage(id: String) -> bool:
	return equipage.has(id)


func recruter(id: String) -> void:
	if not equipage.has(id):
		equipage.append(id)
		equipage_change.emit()


# --- Missions annexes ------------------------------------------------------

const MISSION_EN_COURS := 1
const MISSION_FINIE := 2


func etat_mission(id: String) -> int:
	return int(missions.get(id, {}).get("etat", 0))


func accepter_mission(id: String, titre: String, donneur: String, compteur: String, nombre: int) -> void:
	missions[id] = {
		"etat": MISSION_EN_COURS, "titre": titre, "donneur": donneur,
		"compteur": compteur, "nombre": nombre, "depart": int(compteurs.get(compteur, 0)),
	}
	missions_change.emit()


## Combien de fois on a fait ce que demande la mission depuis qu'on l'a acceptée.
func progression_mission(id: String) -> int:
	var mission: Dictionary = missions.get(id, {})
	if mission.is_empty():
		return 0
	return mini(int(compteurs.get(mission["compteur"], 0)) - int(mission["depart"]), int(mission["nombre"]))


func mission_reussie(id: String) -> bool:
	return etat_mission(id) == MISSION_EN_COURS and progression_mission(id) >= int(missions[id]["nombre"])


func terminer_mission(id: String) -> void:
	if missions.has(id):
		missions[id]["etat"] = MISSION_FINIE
		missions_change.emit()
		gagner_xp(40)


## Une condition : drapeaux séparés par des virgules ; « mission:<id> » = mission finie.
func condition_remplie(condition: String) -> bool:
	for partie in condition.split(",", false):
		partie = partie.strip_edges()
		if partie.begins_with("mission:"):
			if etat_mission(partie.substr(8)) != MISSION_FINIE:
				return false
		elif not drapeaux.get(partie, false):
			return false
	return true


# --- Expérience --------------------------------------------------------------

func xp_suivant() -> int:
	return 100 * niveau


func gagner_xp(quantite: int) -> void:
	if niveau >= NIVEAU_MAX:
		return
	experience += quantite
	while experience >= xp_suivant() and niveau < NIVEAU_MAX:
		experience -= xp_suivant()
		niveau += 1
		var texte := "Niveau %d ! +10 de vie." % niveau
		if DEBLOCAGES.has(niveau):
			texte += " Tu débloques %s !" % DEBLOCAGES[niveau]
		afficher_message(texte)
		Sons.jouer("coffre")
	xp_change.emit(niveau, experience, xp_suivant())


## Tout l'équipage gagne de l'expérience (un navire ennemi coulé).
func gagner_xp_equipage(quantite := 1) -> void:
	const Equipage = preload("res://scripts/equipage.gd")
	for id in equipage:
		var avant := Equipage.niveau_membre(id)
		xp_equipage[id] = int(xp_equipage.get(id, 0)) + quantite
		if Equipage.niveau_membre(id) > avant:
			afficher_message("%s passe au niveau %d !" % [Equipage.infos(id)["nom"], Equipage.niveau_membre(id)])
	equipage_change.emit()


func ajouter_compteur(compteur: String, quantite := 1) -> void:
	compteurs[compteur] = int(compteurs.get(compteur, 0)) + quantite
	for id in missions:
		var mission: Dictionary = missions[id]
		if mission["compteur"] != compteur or int(mission["etat"]) != MISSION_EN_COURS:
			continue
		var fait := progression_mission(id)
		if fait >= int(mission["nombre"]):
			afficher_message("Mission « %s » réussie ! Retourne voir %s." % [mission["titre"], mission["donneur"]])
		else:
			afficher_message("%s : %d / %d" % [mission["titre"], fait, mission["nombre"]])
	missions_change.emit()


func ajouter_or(montant: int) -> void:
	pieces_or += montant
	or_change.emit(pieces_or)
	if montant > 0:
		Sons.jouer("pieces")


func debloquer_bateau() -> void:
	bateau_debloque = true
	bateau_pret.emit()


# --- Sauvegarde ------------------------------------------------------------

func a_une_sauvegarde() -> bool:
	return FileAccess.file_exists(FICHIER_SAUVEGARDE)


func sauvegarder(discret := false) -> void:
	var scene := get_tree().current_scene
	var noeuds := {}
	for noeud in get_tree().get_nodes_in_group("sauvegarde"):
		if noeud.has_method("donnees_sauvegarde"):
			noeuds[String(scene.get_path_to(noeud))] = noeud.donnees_sauvegarde()
	var donnees := {
		"version": 1,
		"fruit": has_fruit,
		"nom_fruit": nom_fruit,
		"or": pieces_or,
		"bateau": bateau_debloque,
		"quete": quete_actuelle,
		"objectif": [objectif.x, objectif.y, objectif.z] if a_un_objectif else [],
		"equipage": equipage,
		"compteurs": compteurs,
		"niveau": niveau,
		"experience": experience,
		"xp_equipage": xp_equipage,
		"missions": missions,
		"drapeaux": drapeaux,
		"noeuds": noeuds,
	}
	var fichier := FileAccess.open(FICHIER_SAUVEGARDE, FileAccess.WRITE)
	if fichier == null:
		afficher_message("Impossible de sauvegarder la partie.")
		return
	fichier.store_string(JSON.stringify(donnees, "\t"))
	if not discret:
		afficher_message("Partie sauvegardée.")


## Recharge la partie sauvegardée dans la scène actuelle. Renvoie false s'il n'y en a pas.
func charger() -> bool:
	if not a_une_sauvegarde():
		return false
	var texte := FileAccess.get_file_as_string(FICHIER_SAUVEGARDE)
	var donnees = JSON.parse_string(texte)
	if not donnees is Dictionary:
		push_warning("Sauvegarde illisible : on commence une nouvelle partie.")
		return false
	has_fruit = donnees.get("fruit", false)
	nom_fruit = donnees.get("nom_fruit", "")
	pieces_or = int(donnees.get("or", 0))
	bateau_debloque = donnees.get("bateau", false)
	drapeaux = donnees.get("drapeaux", {})
	equipage = donnees.get("equipage", [])
	compteurs = donnees.get("compteurs", {})
	niveau = int(donnees.get("niveau", 1))
	experience = int(donnees.get("experience", 0))
	xp_equipage = donnees.get("xp_equipage", {})
	xp_change.emit(niveau, experience, xp_suivant())
	missions = donnees.get("missions", {})
	or_change.emit(pieces_or)
	var scene := get_tree().current_scene
	var noeuds: Dictionary = donnees.get("noeuds", {})
	for chemin in noeuds:
		var noeud := scene.get_node_or_null(NodePath(chemin))
		if noeud and noeud.has_method("charger_sauvegarde"):
			noeud.charger_sauvegarde(noeuds[chemin])
	if bateau_debloque:
		bateau_pret.emit()
	var quete: String = donnees.get("quete", "")
	var cible: Array = donnees.get("objectif", [])
	if quete != "":
		definir_quete(quete, Vector3(cible[0], cible[1], cible[2]) if cible.size() == 3 else null)
	equipage_change.emit()
	missions_change.emit()
	partie_chargee.emit()
	return true


## Efface la sauvegarde et recommence depuis le début.
func nouvelle_partie() -> void:
	if a_une_sauvegarde():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FICHIER_SAUVEGARDE))
	has_fruit = false
	nom_fruit = ""
	pieces_or = 0
	bateau_debloque = false
	quete_actuelle = ""
	drapeaux = {}
	equipage = []
	compteurs = {}
	missions = {}
	niveau = 1
	experience = 0
	xp_equipage = {}
	a_un_objectif = false
	en_dialogue = false
	attend_choix = false
	get_tree().paused = false
	get_tree().reload_current_scene()


# --- Dialogues -------------------------------------------------------------

## Lance une discussion. Si « choix » n'est pas vide, la dernière ligne propose ces choix
## (touches 1, 2, 3…) ; le PNJ lit ensuite GameState.dernier_choix dans fin_dialogue().
func demarrer_dialogue(pnj: Node, nom: String, lignes: PackedStringArray, choix := PackedStringArray()) -> void:
	if lignes.is_empty():
		return
	en_dialogue = true
	_dialogue_pnj = pnj
	_dialogue_nom = nom
	_dialogue_lignes = lignes
	_dialogue_choix = choix
	_dialogue_index = 0
	dernier_choix = -1
	attend_choix = false
	_afficher_ligne()


func _afficher_ligne() -> void:
	dialogue_affiche.emit(_dialogue_nom, _dialogue_lignes[_dialogue_index])
	if _dialogue_index == _dialogue_lignes.size() - 1 and not _dialogue_choix.is_empty():
		attend_choix = true
		choix_affiches.emit(_dialogue_choix)


## E : ligne suivante (ou partir sans choisir, s'il y a des choix).
func dialogue_suivant() -> void:
	if not en_dialogue:
		return
	if attend_choix:
		dernier_choix = -1
		_terminer_dialogue()
		return
	_dialogue_index += 1
	if _dialogue_index < _dialogue_lignes.size():
		_afficher_ligne()
		return
	_terminer_dialogue()


func choisir(numero: int) -> void:
	if not attend_choix or numero < 0 or numero >= _dialogue_choix.size():
		return
	dernier_choix = numero
	_terminer_dialogue()


func _terminer_dialogue() -> void:
	en_dialogue = false
	attend_choix = false
	dialogue_ferme.emit()
	var pnj := _dialogue_pnj
	_dialogue_pnj = null
	if is_instance_valid(pnj) and pnj.has_method("fin_dialogue"):
		pnj.fin_dialogue()


# --- Touches ---------------------------------------------------------------
# Les touches utilisent la position physique sur le clavier :
# W/A/S/D en QWERTY correspondent à Z/Q/S/D sur un clavier AZERTY.

func _creer_touches() -> void:
	_touche(&"avancer", [KEY_W, KEY_UP])
	_touche(&"reculer", [KEY_S, KEY_DOWN])
	_touche(&"gauche", [KEY_A, KEY_LEFT])
	_touche(&"droite", [KEY_D, KEY_RIGHT])
	_touche(&"sauter", [KEY_SPACE])
	_touche(&"courir", [KEY_SHIFT])
	_touche(&"interagir", [KEY_E])
	_touche(&"regle_forme", [KEY_1])
	_touche(&"regle_taille", [KEY_2])
	_touche(&"regle_vitesse", [KEY_3])
	_touche(&"regle_rebond", [KEY_4])
	_touche(&"regle_explosion", [KEY_5])
	_touche(&"changer_tenue", [KEY_C])
	_touche(&"pause", [KEY_ESCAPE, KEY_P])
	_touche(&"enregistrer_technique", [KEY_R])
	_touche(&"technique_suivante", [KEY_TAB])
	_touche(&"regle_eventail", [KEY_6])
	if not InputMap.has_action(&"pouvoir"):
		InputMap.add_action(&"pouvoir")
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event(&"pouvoir", clic)


func _touche(action: StringName, touches: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for code in touches:
		var evenement := InputEventKey.new()
		evenement.physical_keycode = code
		InputMap.action_add_event(action, evenement)
