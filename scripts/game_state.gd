extends Node
## État global du jeu, chargé automatiquement (autoload « GameState »).
## Il garde le fruit, l'or, la quête, les dialogues et les messages,
## crée les touches du jeu au démarrage, et s'occupe de la sauvegarde.
##
## Sauvegarde : un nœud du groupe « sauvegarde » qui a les méthodes
## donnees_sauvegarde() -> Dictionary et charger_sauvegarde(donnees: Dictionary)
## est enregistré automatiquement (sous le chemin du nœud dans la scène).
## Pour un simple oui/non (coffre ouvert…), utiliser drapeaux : GameState.drapeaux["coffre_ouvert"] = true.

## Un coup d'arme ou de pouvoir a touché (pour le compteur de coups).
signal coup_porte(nombre: int)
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
## Combat contre un chef : nom (vide = fini), vie, vie maximale.
signal chef_change(nom: String, vie: int, vie_max: int)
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
## Le sac (matériaux) a changé.
signal inventaire_change
## La tenue portée a changé.
signal tenue_change
signal apparence_change
## Une compétence a gagné de l'expérience.
signal competence_change
## L'énergie de garde (défense du clic droit) a changé.
signal garde_change(valeur: float, maximum: float)

const FICHIER_SAUVEGARDE := "user://sauvegarde.json"

## L'écran titre ne s'affiche qu'au lancement du jeu.
var titre_vu := false
## Apparence du pirate (voir scripts/apparence.gd) ; vide = apparence par défaut.
var apparence: Dictionary = {}
## Vrai après « Nouvelle partie » : l'écran de création s'ouvre au rechargement.
var creation_a_faire := false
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

## --- Tenues, matériaux et compétences (voir scripts/objets.gd) ---
const Objets = preload("res://scripts/objets.gd")
## Compétences du pirate : id -> nom et effet (+ par niveau au-dessus de 1).
const COMPETENCES := {
	"combat": {"nom": "Combat", "effet": "+4 % de dégâts du pouvoir et de l'arme par niveau"},
	"couture": {"nom": "Couture", "effet": "coudre des tenues de meilleure qualité"},
	"recolte": {"nom": "Récolte", "effet": "+10 % de chance de récolter double par niveau"},
	"navigation": {"nom": "Navigation", "effet": "+2 % de vitesse du bateau par niveau"},
	"commerce": {"nom": "Commerce", "effet": "-3 % sur les prix par niveau"},
	"defense": {"nom": "Défense", "effet": "+10 de garde par niveau"},
}
const NIVEAU_MAX_COMPETENCE := 10
## Matériaux : id -> quantité.
var inventaire := {}
## Objets possédés (ids de Objets.tous()).
var possedes: Array = []
## Objet porté par emplacement.
var equipes := {}
## Expérience de chaque compétence.
var competences := {}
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


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST:
		load("res://scripts/demarrage.gd").fermer()


func _ready() -> void:
	_creer_touches()
	var manette := preload("res://scripts/manette.gd").new()
	manette.name = "Manette"
	add_child(manette)
	_tenue_de_depart()


## Sans nom, le fruit est tiré au hasard parmi ceux que personne ne porte (scripts/registre_fruits.gd).
func obtenir_fruit(nom := "") -> void:
	if nom == "":
		nom = load("res://scripts/registre_fruits.gd").tirer()
	if nom == "":
		nom = preload("res://scripts/powers/pouvoir.gd").fruit_au_hasard()
	load("res://scripts/registre_fruits.gd").prendre(nom)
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
	experience += int(ceil(quantite * (1.0 + stat("xp"))))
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


# --- Matériaux, tenues, compétences ------------------------------------------

func ajouter_materiau(id: String, quantite := 1) -> void:
	inventaire[id] = int(inventaire.get(id, 0)) + quantite
	inventaire_change.emit()


func a_materiaux(recette: Dictionary) -> bool:
	for m in recette:
		if int(inventaire.get(m, 0)) < int(recette[m]):
			return false
	return true


func retirer_materiaux(recette: Dictionary) -> bool:
	if not a_materiaux(recette):
		return false
	for m in recette:
		inventaire[m] = int(inventaire[m]) - int(recette[m])
		if inventaire[m] <= 0:
			inventaire.erase(m)
	inventaire_change.emit()
	return true


func possede(id: String) -> bool:
	return possedes.has(id)


## Ajoute un objet ; on le porte tout de suite si l'emplacement est vide ou moins bon.
func obtenir_objet(id: String) -> void:
	if not possedes.has(id):
		possedes.append(id)
	var infos := Objets.infos(id)
	var actuel := Objets.infos(equipes.get(infos["emplacement"], ""))
	if actuel.is_empty() or int(actuel["niveau"]) < int(infos["niveau"]):
		equiper(id)
	else:
		tenue_change.emit()


func equiper(id: String) -> void:
	var infos := Objets.infos(id)
	if infos.is_empty() or not possedes.has(id):
		return
	equipes[infos["emplacement"]] = id
	tenue_change.emit()


func desequiper(emplacement: String) -> void:
	equipes.erase(emplacement)
	tenue_change.emit()


## Somme d'une statistique sur tout ce qui est porté (vie, defense, vitesse, degats_pouvoir, garde, degats_arme).
func stat(nom: String) -> float:
	var total := 0.0
	for emplacement in equipes:
		total += float(Objets.infos(equipes[emplacement]).get("stats", {}).get(nom, 0.0))
	total += float(preload("res://scripts/peuples.gd").infos(apparence.get("peuple", "")).get("stats", {}).get(nom, 0.0))
	if nom == "garde":
		total += 10.0 * (niveau_competence("defense") - 1)
	elif nom == "vie":
		total += float(drapeaux.get("repos", 0))
	return total + preload("res://scripts/fouilles.gd").bonus(nom)


## Une nuit dans son lit (scenes/world/lit.gd) : vie maximale en plus jusqu'au prochain K.O. ; 0 = fini.
func reposer(points: int) -> void:
	drapeaux["repos"] = points


func nom_pirate() -> String:
	return apparence.get("nom", "Pirate")


## Part des dégâts reçus arrêtée par la tenue (0 à 0,75).
func protection() -> float:
	var d := stat("defense")
	return minf(d / (d + 60.0), 0.75)


func niveau_competence(id: String) -> int:
	return mini(1 + int(competences.get(id, 0)) / 30, NIVEAU_MAX_COMPETENCE)


func gagner_competence(id: String, quantite: int) -> void:
	var avant := niveau_competence(id)
	competences[id] = int(competences.get(id, 0)) + quantite
	var apres := niveau_competence(id)
	if apres > avant:
		afficher_message("%s niveau %d ! (%s)" % [COMPETENCES[id]["nom"], apres, COMPETENCES[id]["effet"]])
	competence_change.emit()


## Prix réduit par la compétence de commerce.
func prix(base: int) -> int:
	# Un pirate dont on parle (rang 4 et plus) paie un peu moins cher : les marchands sont du côté du peuple.
	var ami := 0.95 if load("res://scripts/renommee.gd").rang() >= 4 else 1.0
	return int(round(base * ami * (1.0 - 0.03 * (niveau_competence("commerce") - 1))))


## Multiplicateur de dégâts de la compétence de combat.
func bonus_combat() -> float:
	return 1.0 + 0.04 * (niveau_competence("combat") - 1) + (0.08 if drapeaux.get("mer_libre", false) else 0.0)


func _tenue_de_depart() -> void:
	inventaire = {}
	possedes = Objets.DEPART.duplicate()
	equipes = {}
	for id in Objets.DEPART:
		equipes[Objets.infos(id)["emplacement"]] = id
	competences = {}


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
		"inventaire": inventaire,
		"possedes": possedes,
		"equipes": equipes,
		"competences": competences,
		"apparence": apparence,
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
	_tenue_de_depart()
	inventaire = donnees.get("inventaire", {})
	possedes = donnees.get("possedes", possedes)
	equipes = donnees.get("equipes", equipes)
	competences = donnees.get("competences", {})
	apparence = preload("res://scripts/apparence.gd").completer(donnees.get("apparence", {}))
	# Anciennes sauvegardes : les achats de la forge deviennent des tenues.
	var anciens := {"equip_bottes": "pieds_2", "equip_veste": "torse_2", "equip_gants": "mains_2"}
	for ancien in anciens:
		if drapeaux.get(ancien, false) and not possedes.has(anciens[ancien]):
			obtenir_objet(anciens[ancien])
	xp_change.emit(niveau, experience, xp_suivant())
	inventaire_change.emit()
	tenue_change.emit()
	competence_change.emit()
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
	apparence = {}
	creation_a_faire = true
	_tenue_de_depart()
	a_un_objectif = false
	en_dialogue = false
	attend_choix = false
	get_tree().paused = false
	if get_tree().current_scene.get("par_etapes"):
		get_tree().change_scene_to_file("res://scenes/chargement.tscn")
	else:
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
	_touche(&"regle_rebondit", [KEY_4])
	_touche(&"regle_explose", [KEY_5])
	_touche(&"regle_trajectoire", [KEY_7])
	_touche(&"regle_trace", [KEY_8])
	_touche(&"regle_declencheur", [KEY_9])
	_touche(&"deferlante", [KEY_X])
	_touche(&"faconner", [KEY_Q])   # la touche A d'un clavier français
	_touche(&"personnage", [KEY_C])
	_touche(&"pause", [KEY_ESCAPE, KEY_P])
	_touche(&"enregistrer_technique", [KEY_R])
	_touche(&"technique_suivante", [KEY_TAB])
	_touche(&"regle_eventail", [KEY_6])
	_touche(&"attaque_arme", [KEY_F])
	_touche(&"roulade", [KEY_CTRL, KEY_V])
	_touche(&"carte", [KEY_M])
	_touche(&"verrouiller", [KEY_T])
	_touche(&"zoom_carte", [KEY_N])
	_touche(&"artilleur", [KEY_G])
	_touche(&"aide", [KEY_F1, KEY_H])
	if not InputMap.has_action(&"defendre"):
		InputMap.add_action(&"defendre")
		var clic_droit := InputEventMouseButton.new()
		clic_droit.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event(&"defendre", clic_droit)
	if not InputMap.has_action(&"pouvoir"):
		InputMap.add_action(&"pouvoir")
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event(&"pouvoir", clic)
	_creer_manette()


## Manette (PlayStation / Xbox) : Croix/A sauter, Rond/B roulade, Carré/X arme, Triangle/Y et R2 pouvoir, R1 agir, L2 défense.
## Triangle et la gâchette droite font la même chose : la gâchette laisse le pouce sur la caméra pour viser.
## LB maintenu change les règles du pouvoir : voir scripts/manette.gd.
func _creer_manette() -> void:
	for a in [[&"gauche", JOY_AXIS_LEFT_X, -1.0], [&"droite", JOY_AXIS_LEFT_X, 1.0], [&"avancer", JOY_AXIS_LEFT_Y, -1.0],
			[&"reculer", JOY_AXIS_LEFT_Y, 1.0], [&"pouvoir", JOY_AXIS_TRIGGER_RIGHT, 1.0], [&"defendre", JOY_AXIS_TRIGGER_LEFT, 1.0]]:
		_bouton_manette(a[0], null)
		var axe := InputEventJoypadMotion.new()
		axe.axis = a[1]
		axe.axis_value = a[2]
		axe.device = -1
		InputMap.action_add_event(a[0], axe)
	for b in [[&"sauter", JOY_BUTTON_A], [&"roulade", JOY_BUTTON_B], [&"attaque_arme", JOY_BUTTON_X], [&"pouvoir", JOY_BUTTON_Y],
			[&"interagir", JOY_BUTTON_RIGHT_SHOULDER], [&"faconner", JOY_BUTTON_RIGHT_SHOULDER],
			[&"technique_suivante", JOY_BUTTON_DPAD_RIGHT], [&"enregistrer_technique", JOY_BUTTON_DPAD_DOWN],
			[&"deferlante", JOY_BUTTON_DPAD_LEFT],
			[&"courir", JOY_BUTTON_LEFT_STICK], [&"verrouiller", JOY_BUTTON_RIGHT_STICK], [&"pause", JOY_BUTTON_START],
			[&"carte", JOY_BUTTON_BACK], [&"personnage", JOY_BUTTON_DPAD_UP], [&"choix_1", JOY_BUTTON_DPAD_LEFT],
			[&"choix_2", JOY_BUTTON_DPAD_DOWN], [&"choix_3", JOY_BUTTON_DPAD_RIGHT]]:
		_bouton_manette(b[0], b[1])
	# Godot ne donne pas de bouton de manette à « valider » et « retour » dans les menus.
	_bouton_manette(&"ui_accept", JOY_BUTTON_A)
	_bouton_manette(&"ui_cancel", JOY_BUTTON_B)


func _bouton_manette(action: StringName, bouton: Variant) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if bouton == null:
		return
	var e := InputEventJoypadButton.new()
	e.button_index = bouton
	e.device = -1
	InputMap.action_add_event(action, e)


func _touche(action: StringName, touches: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for code in touches:
		var evenement := InputEventKey.new()
		evenement.physical_keycode = code
		InputMap.action_add_event(action, evenement)
