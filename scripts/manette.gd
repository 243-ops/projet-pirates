extends Node
## La manette : repère le branchement, l'appareil utilisé en dernier (clavier ou manette) et le nom de ses boutons.
## Nœud créé par GameState ; le reste du jeu lit les variables et fonctions statiques (preload de ce script).
## Un texte qui cite des touches s'écrit avec Manette.ecrire(label, "E : parler") : il suit l'appareil tout seul.
## LB maintenu : les boutons changent les règles du pouvoir (REGLES) au lieu de sauter, frapper…

## Nom des boutons selon la marque, dans l'ordre Xbox, PlayStation, Nintendo (les boutons sont repérés par leur place).
const FAMILLES := ["xbox", "playstation", "nintendo"]
const NOMS := {
	JOY_BUTTON_A: ["A", "Croix", "B"], JOY_BUTTON_B: ["B", "Rond", "A"],
	JOY_BUTTON_X: ["X", "Carré", "Y"], JOY_BUTTON_Y: ["Y", "Triangle", "X"],
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "L1", "L"], JOY_BUTTON_RIGHT_SHOULDER: ["RB", "R1", "R"],
	JOY_BUTTON_LEFT_STICK: ["L3", "L3", "L3"], JOY_BUTTON_RIGHT_STICK: ["R3", "R3", "R3"],
	JOY_BUTTON_START: ["Menu", "Options", "+"], JOY_BUTTON_BACK: ["Affichage", "Partage", "-"],
	JOY_BUTTON_DPAD_UP: ["Croix haut", "Flèche haut", "Croix haut"], JOY_BUTTON_DPAD_DOWN: ["Croix bas", "Flèche bas", "Croix bas"],
	JOY_BUTTON_DPAD_LEFT: ["Croix gauche", "Flèche gauche", "Croix gauche"], JOY_BUTTON_DPAD_RIGHT: ["Croix droite", "Flèche droite", "Croix droite"],
}
const GACHETTES := {JOY_AXIS_TRIGGER_LEFT: ["LT", "L2", "ZL"], JOY_AXIS_TRIGGER_RIGHT: ["RT", "R2", "ZR"]}
## Les règles du pouvoir, LB maintenu, dans l'ordre des touches 1 à 9.
const REGLES := {&"regle_forme": JOY_BUTTON_A, &"regle_taille": JOY_BUTTON_B, &"regle_vitesse": JOY_BUTTON_X,
	&"regle_rebondit": JOY_BUTTON_Y, &"regle_explose": JOY_BUTTON_DPAD_UP, &"regle_eventail": JOY_BUTTON_DPAD_RIGHT,
	&"regle_trajectoire": JOY_BUTTON_DPAD_DOWN, &"regle_trace": JOY_BUTTON_DPAD_LEFT, &"regle_declencheur": JOY_BUTTON_RIGHT_SHOULDER}
## Façons de citer une touche dans les textes du jeu → ce qui la remplace à la manette ({X} = bouton).
const TRADUCTIONS := [
	["\\bE : ", "{Y} : "], ["\\(E\\)", "({Y})"], ["avec E\\b", "avec {Y}"], ["\\bE près", "{Y} près"],
	["\\(M\\)", "({BACK})"], ["\\(C\\)", "({HAUT})"], ["\\(R\\)", "({BAS})"], ["\\(X\\)", "({RB})"], ["\\(Tab\\b", "({DROITE}"],
	["\\(touche F\\)", "({X})"], ["\\bR pour enregistrer", "{BAS} pour enregistrer"], ["1 à 9 pour ses règles", "{LB} maintenu + un bouton pour ses règles"],
	["ZQSD", "Stick gauche"], ["[Cc]lic gauche", "{RT}"], ["[Cc]lic droit", "{LT}"], ["\\bclic : ", "{RT} : "], ["le clic enfoncé", "{RT} enfoncé"],
	["Touche 1, 2… : choisir", "Croix : choisir"], ["\\bH : commandes", "{GAUCHE} : commandes"], ["Clique encore", "Appuie encore"],
	["Survole une île pour la décrire · Clic : fixer le cap · M ou Échap : fermer", "Stick gauche : viser une île · {A} : fixer le cap · {B} : fermer"],
	["Glisser : tourner   ·   Molette : approcher", "Stick droit : tourner et approcher   ·   {LB} / {RB} : onglets"],
]
const JETONS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "LB": JOY_BUTTON_LEFT_SHOULDER,
	"RB": JOY_BUTTON_RIGHT_SHOULDER, "L3": JOY_BUTTON_LEFT_STICK, "R3": JOY_BUTTON_RIGHT_STICK, "START": JOY_BUTTON_START,
	"BACK": JOY_BUTTON_BACK, "HAUT": JOY_BUTTON_DPAD_UP, "BAS": JOY_BUTTON_DPAD_DOWN, "GAUCHE": JOY_BUTTON_DPAD_LEFT, "DROITE": JOY_BUTTON_DPAD_RIGHT}
const AIDE_COURTE := """Stick gauche : marcher · {L3} : courir · {A} : sauter
{X} : arme (3 coups) · {B} : roulade
{R3} : suivre un ennemi · Stick droit : caméra
{RT} : pouvoir · {LT} : défense · {RB} : déferlante
{LB} maintenu + un bouton : règles du pouvoir
{BAS} : enregistrer la technique · {DROITE} : changer
{Y} : parler · {HAUT} : personnage
{BACK} : carte · {START} : pause"""
const AIDE_LONGUE := """Stick gauche : se déplacer (ou naviguer) · Stick droit : caméra
{L3} : courir · {A} : sauter (ou se hisser hors de l'eau)
{Y} : parler, monter à bord, débarquer, ouvrir
{RT} : pouvoir (ou canon en bateau) · {LT} : défense du fruit
{X} : frapper avec son arme · {R3} : suivre un ennemi
{B} : roulade (esquive, 20 de garde)
{LB} maintenu : règles du pouvoir
   {A} forme · {B} taille · {X} vitesse · {Y} rebond
   {HAUT} explosion · {DROITE} éventail
   {BAS} trajectoire · {GAUCHE} trace · {RB} détente
{RB} : déferlante, quand sa jauge est pleine
{BAS} : enregistrer la technique · {DROITE} : suivante
{A} : suite d'un dialogue · Croix : choisir une réponse
{HAUT} : personnage · {BACK} : carte · {START} : pause
Menus : {A} valider · {B} retour · {LB} / {RB} onglets"""

static var active := false          ## Vrai si le dernier appareil utilisé est une manette.
static var appareil := 0            ## Son numéro (la dernière manette touchée).
static var famille := 0             ## Indice dans FAMILLES.
static var regles_tenues := false   ## LB maintenu : les boutons changent les règles.
static var _gachettes := {}         ## Gâchettes enfoncées.
static var _front := false
static var _motifs: Array[RegEx] = []
var _retires: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_brancher)
	var liste := Input.get_connected_joypads()
	if not liste.is_empty():
		_utiliser(liste[0])


# --- Appareil ----------------------------------------------------------------------

func _brancher(numero: int, branchee: bool) -> void:
	if branchee:
		_utiliser(numero)
		if Input.is_joy_known(numero):
			GameState.afficher_message("Manette prête ! %s : voir les commandes." % nom_bouton(JOY_BUTTON_DPAD_LEFT))
			Input.start_joy_vibration(numero, 0.3, 0.3, 0.15)
		else:
			GameState.afficher_message("Cette manette n'est pas reconnue. Si elle a un bouton « mode », passe-la en mode Xbox (XInput).")
	elif numero == appareil:
		_poser_regles(false)
		_gachettes.clear()
		var etait_active := active
		_lacher()
		if etait_active:
			GameState.afficher_message("Manette débranchée : clavier et souris.")
			var menu := get_tree().get_first_node_in_group("menu_pause")
			if menu and not get_tree().paused and not GameState.en_dialogue:
				menu.ouvrir()


static func famille_de(nom: String) -> int:
	nom = nom.to_lower()
	for mot in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]:
		if nom.contains(mot):
			return 1
	for mot in ["nintendo", "switch", "joy-con", "joycon"]:
		if nom.contains(mot):
			return 2
	return 0


func _utiliser(numero: int) -> void:
	if active and numero == appareil:
		return
	active = true
	appareil = numero
	famille = famille_de(Input.get_joy_name(numero))
	_rafraichir_textes()


func _lacher() -> void:
	if active:
		active = false
		_rafraichir_textes()


func _input(e: InputEvent) -> void:
	_front = false
	if e is InputEventJoypadButton:
		if e.pressed:
			_utiliser(e.device)
			_donner_le_focus()
		if e.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_poser_regles(e.pressed and _peut_regler())
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.5:
			_utiliser(e.device)
			_donner_le_focus()
		if GACHETTES.has(e.axis):
			var tenue: bool = _gachettes.get(e.axis, false)
			_front = not tenue and e.axis_value > 0.4
			_gachettes[e.axis] = e.axis_value > (0.25 if tenue else 0.4)
	elif (e is InputEventKey or e is InputEventMouseButton) and e.pressed:
		_lacher()
	elif e is InputEventMouseMotion and e.relative.length() > 6.0:
		_lacher()


func _process(_delta: float) -> void:
	if regles_tenues and not _peut_regler():
		_poser_regles(false)
	# La flèche de la souris ne traîne pas au milieu des menus quand on joue à la manette.
	if active and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	elif not active and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Une gâchette envoie plusieurs messages par pression : vrai seulement pour celui qui l'enfonce.
static func est_une_repetition(e: InputEvent) -> bool:
	return e is InputEventJoypadMotion and not _front


## Position d'un axe sur la manette utilisée.
static func axe(a: JoyAxis) -> float:
	return Input.get_joy_axis(appareil, a)


## Bouton « retour » (B) d'une manette.
static func est_retour(e: InputEvent) -> bool:
	return e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B


## LB / RB dans un panneau à onglets : -1, 1 ou 0.
static func sens_onglet(e: InputEvent) -> int:
	if e is InputEventJoypadButton and e.pressed:
		return -1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
	return 0


## Un menu est ouvert mais rien n'est choisi (on vient de lâcher la souris) : on choisit le premier bouton visible.
func _donner_le_focus() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or get_viewport().gui_get_focus_owner() != null:
		return
	for b in get_tree().root.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and b.focus_mode == Control.FOCUS_ALL and not b.disabled:
			b.grab_focus()
			return


# --- Règles du pouvoir (LB maintenu) --------------------------------------------------

func _peut_regler() -> bool:
	var joueur := get_tree().get_first_node_in_group("joueur")
	return joueur != null and GameState.has_fruit and not joueur.en_bateau and not GameState.en_dialogue and not get_tree().paused


func _poser_regles(oui: bool) -> void:
	if oui == regles_tenues:
		return
	regles_tenues = oui
	if oui:
		for action in InputMap.get_actions():
			if String(action).begins_with("ui_"):
				continue
			for ev in InputMap.action_get_events(action):
				if ev is InputEventJoypadButton and ev.button_index in REGLES.values():
					_retires.append([action, ev])
					InputMap.action_erase_event(action, ev)
		for action in REGLES:
			InputMap.action_add_event(action, _evenement(REGLES[action]))
	else:
		for action in REGLES:
			InputMap.action_erase_event(action, _evenement(REGLES[action]))
		for r in _retires:
			InputMap.action_add_event(r[0], r[1])
		_retires.clear()


static func _evenement(bouton: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = bouton
	e.device = -1
	return e


# --- Textes --------------------------------------------------------------------------

static func nom_bouton(bouton: JoyButton) -> String:
	return NOMS[bouton][famille]


## Nom très court d'une règle, pour la barre d'actions (flèches pour la croix, symboles PlayStation).
static func nom_court(regle: StringName) -> String:
	var b: JoyButton = REGLES[regle]
	var fleches := {JOY_BUTTON_DPAD_UP: "Haut", JOY_BUTTON_DPAD_RIGHT: "Droite", JOY_BUTTON_DPAD_DOWN: "Bas", JOY_BUTTON_DPAD_LEFT: "Gauche"}
	return fleches[b] if fleches.has(b) else nom_bouton(b)


static func nom_gachette(a: JoyAxis) -> String:
	return GACHETTES[a][famille]


## Remplace {A}, {RT}, {HAUT}… par le nom des boutons de la manette branchée.
static func nommer(texte: String) -> String:
	for j in JETONS:
		texte = texte.replace("{%s}" % j, nom_bouton(JETONS[j]))
	return texte.replace("{LT}", nom_gachette(JOY_AXIS_TRIGGER_LEFT)).replace("{RT}", nom_gachette(JOY_AXIS_TRIGGER_RIGHT))


## Le même texte avec les boutons de la manette à la place des touches (inchangé au clavier).
static func traduire(texte: String) -> String:
	if not active or texte == "":
		return texte
	if _motifs.is_empty():
		for t in TRADUCTIONS:
			_motifs.append(RegEx.create_from_string(t[0]))
	for i in TRADUCTIONS.size():
		texte = _motifs[i].sub(texte, TRADUCTIONS[i][1], true)
	# « touche 3 » : la troisième règle du pouvoir.
	for i in REGLES.size():
		texte = texte.replace("touche %d" % (i + 1), "{LB} + " + nom_bouton(REGLES.values()[i]))
	return nommer(texte)


## Écrit un texte dans un Label ou un bouton ; il est retraduit quand on change d'appareil.
static func ecrire(ou: Control, texte: String, a_la_manette := "") -> void:
	ou.set_meta("texte_clavier", texte)
	ou.set_meta("texte_manette", a_la_manette)
	ou.add_to_group("texte_touches")
	_reecrire(ou)


static func _reecrire(ou: Control) -> void:
	var special: String = ou.get_meta("texte_manette")
	ou.set("text", nommer(special) if active and special != "" else traduire(ou.get_meta("texte_clavier")))


func _rafraichir_textes() -> void:
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("texte_touches"):
			_reecrire(n)
