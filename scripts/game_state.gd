extends Node
## État global du jeu, chargé automatiquement (autoload « GameState »).
## Il garde le fruit, l'or, la vie affichée, les dialogues et les messages,
## et crée les touches du jeu au démarrage.

signal fruit_obtained(nom: String)
signal message_affiche(texte: String)
signal quete_change(texte: String)
signal vie_change(vie: int, vie_max: int)
signal or_change(montant: int)
signal invite_change(texte: String)
signal dialogue_affiche(nom: String, texte: String)
signal dialogue_ferme
signal bateau_pret

var has_fruit := false
var pieces_or := 0
var bateau_debloque := false

var en_dialogue := false
var _dialogue_lignes: PackedStringArray = []
var _dialogue_index := 0
var _dialogue_nom := ""
var _dialogue_pnj: Node = null


func _ready() -> void:
	_creer_touches()


func obtenir_fruit(nom: String) -> void:
	has_fruit = true
	fruit_obtained.emit(nom)


func afficher_message(texte: String) -> void:
	message_affiche.emit(texte)


func definir_quete(texte: String) -> void:
	quete_change.emit(texte)


func ajouter_or(montant: int) -> void:
	pieces_or += montant
	or_change.emit(pieces_or)


func debloquer_bateau() -> void:
	bateau_debloque = true
	bateau_pret.emit()


# --- Dialogues -------------------------------------------------------------

func demarrer_dialogue(pnj: Node, nom: String, lignes: PackedStringArray) -> void:
	if lignes.is_empty():
		return
	en_dialogue = true
	_dialogue_pnj = pnj
	_dialogue_nom = nom
	_dialogue_lignes = lignes
	_dialogue_index = 0
	dialogue_affiche.emit(nom, lignes[0])


func dialogue_suivant() -> void:
	if not en_dialogue:
		return
	_dialogue_index += 1
	if _dialogue_index < _dialogue_lignes.size():
		dialogue_affiche.emit(_dialogue_nom, _dialogue_lignes[_dialogue_index])
		return
	en_dialogue = false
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
	_touche(&"changer_tenue", [KEY_C])
	_touche(&"liberer_souris", [KEY_ESCAPE])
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
