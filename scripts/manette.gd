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
	["\\bA enfoncée", "{RB} enfoncé"],
	["\\bE : ", "{RB} : "], ["\\(E\\)", "({RB})"], ["avec E\\b", "avec {RB}"], ["\\bE près", "{RB} près"],
	["\\(M\\)", "({BACK})"], ["\\(C\\)", "({HAUT})"], ["\\(R\\)", "({BAS})"], ["\\(X\\)", "({GAUCHE})"], ["\\(Tab\\b", "({DROITE}"],
	["\\(touche F\\)", "({X})"], ["\\bR pour enregistrer", "{BAS} pour enregistrer"], ["1 à 9 pour ses règles", "{LB} maintenu + un bouton pour ses règles"],
	["ZQSD", "Stick gauche"], ["[Cc]lic gauche", "{Y}"], ["[Cc]lic droit", "{LT}"], ["\\bclic : ", "{Y} : "], ["\\bG : ", "{R3} : "], ["le clic enfoncé", "{Y} enfoncé"],
	["Touche 1, 2… : choisir", "Croix : choisir"], ["\\bH : commandes", "{START} : pause et commandes"], ["Clique encore", "Appuie encore"],
	["Survole une île pour la décrire · Clic : fixer le cap · M ou Échap : fermer", "Stick gauche : viser une île · {A} : fixer le cap · {B} : fermer"],
	["Glisser : tourner   ·   Molette : approcher", "Stick droit : tourner et approcher   ·   {LB} / {RB} : onglets"],
]
const JETONS := {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "LB": JOY_BUTTON_LEFT_SHOULDER,
	"RB": JOY_BUTTON_RIGHT_SHOULDER, "L3": JOY_BUTTON_LEFT_STICK, "R3": JOY_BUTTON_RIGHT_STICK, "START": JOY_BUTTON_START,
	"BACK": JOY_BUTTON_BACK, "HAUT": JOY_BUTTON_DPAD_UP, "BAS": JOY_BUTTON_DPAD_DOWN, "GAUCHE": JOY_BUTTON_DPAD_LEFT, "DROITE": JOY_BUTTON_DPAD_RIGHT}
const AIDE_COURTE := """Stick gauche : marcher · {L3} : courir · {A} : sauter
{X} : arme (3 coups) · {B} : roulade
{R3} : suivre un ennemi · Stick droit : caméra
{Y} ou {RT} : pouvoir · {LT} : défense · {GAUCHE} : déferlante
{LB} maintenu + un bouton : règles du pouvoir
{BAS} : enregistrer la technique · {DROITE} : changer
{RB} : parler, ouvrir · {HAUT} : personnage
{BACK} : carte · {LB} + {L3} : zoom mini-carte · {START} : pause"""
const AIDE_LONGUE := """Stick gauche : se déplacer (ou naviguer) · Stick droit : caméra
{L3} : courir · {A} : sauter (ou se hisser hors de l'eau)
{A} deux fois, rester appuyé : voler (autels du vent)
{RB} : parler, monter à bord, débarquer, ouvrir
{Y} ou {RT} : pouvoir (ou canon en bateau) · {LT} : défense du fruit
{X} : frapper avec son arme · {R3} : suivre un ennemi
{B} : roulade (esquive, 20 de garde)
{LB} maintenu : règles du pouvoir
   {A} forme · {B} taille · {X} vitesse · {Y} rebond
   {HAUT} explosion · {DROITE} éventail
   {BAS} trajectoire · {GAUCHE} trace · {RB} détente
{GAUCHE} : déferlante, quand sa jauge est pleine
{BAS} : enregistrer la technique · {DROITE} : suivante
{A} : suite d'un dialogue · Croix : choisir une réponse
{HAUT} : personnage · {BACK} : carte · {START} : pause
{LB} + {L3} : zoom mini-carte · en bateau, {R3} : canons à toi ou à l'artilleur, {X} : faux pavillon
Menus : {A} valider · {B} retour · {LB} / {RB} onglets"""

## Boutons réglés par le joueur avec l'assistant (essai_manette.gd), une ligne par modèle de manette.
const FICHIER := "user://manettes.cfg"
## Manette inconnue de Godot : presque toujours une copie de manette PS4, dont voici l'ordre des boutons.
## Sans cela, Croix ferait « retour », Carré « valider », et les gâchettes pousseraient la caméra.
const PLAN_PS4 := "a:b1,b:b2,x:b0,y:b3,leftshoulder:b4,rightshoulder:b5,lefttrigger:b6,righttrigger:b7,back:b8,start:b9,leftstick:b10,rightstick:b11,dpup:h0.1,dpright:h0.2,dpdown:h0.4,dpleft:h0.8,leftx:a0,lefty:a1,rightx:a2,righty:a5"

static var a_regler := false        ## Manette inconnue jamais réglée : l'écran titre propose l'assistant.
static var _derniere_action := -9999 ## Quand on a touché la manette pour la dernière fois (ms).
static var active := false          ## Vrai si le dernier appareil utilisé est une manette.
static var appareil := 0            ## Son numéro (la dernière manette touchée).
static var famille := 0             ## Indice dans FAMILLES.
static var famille_voulue := 0      ## 0 = automatique, sinon indice dans FAMILLES + 1.
static var regles_tenues := false   ## LB maintenu : les boutons changent les règles.
static var _gachettes := {}         ## Gâchettes enfoncées.
static var _front := false
static var _motifs: Array[RegEx] = []
var _retires: Array = []
var _direction := &""
var _attente_direction := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_brancher)
	var liste := Input.get_connected_joypads()
	for n in liste:
		_poser_plan(n)
	if not liste.is_empty():
		_utiliser(liste[0])


# --- Appareil ----------------------------------------------------------------------

func _brancher(numero: int, branchee: bool) -> void:
	if branchee:
		_poser_plan(numero)
		_utiliser(numero)
		if not a_regler:
			GameState.afficher_message("Manette prête ! %s : pause et commandes." % nom_bouton(JOY_BUTTON_START))
			Input.start_joy_vibration(numero, 0.3, 0.3, 0.15)
		else:
			GameState.afficher_message("Manette inconnue : si un bouton se trompe, ouvre Réglages puis « Essayer ma manette ».")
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


## Range les boutons dans le bon ordre : réglage du joueur, sinon ce que Godot connaît, sinon plan PS4.
static func _poser_plan(numero: int) -> void:
	if not Input.get_connected_joypads().has(numero):
		return
	var guid := Input.get_joy_guid(numero)
	var f := ConfigFile.new()
	f.load(FICHIER)
	var plan: String = f.get_value("plans", guid, "")
	a_regler = plan == "" and not Input.is_joy_known(numero)
	if a_regler:
		plan = PLAN_PS4
	if plan != "":
		appliquer_plan(numero, plan)


static func appliquer_plan(numero: int, plan: String) -> void:
	var guid := Input.get_joy_guid(numero)
	var nom := Input.get_joy_name(numero).replace(",", " ")
	Input.remove_joy_mapping(guid)
	Input.add_joy_mapping("%s,%s,%s,platform:%s," % [guid, nom if nom != "" else "Manette", plan, OS.get_name()], true)


static func garder_plan(numero: int, plan: String) -> void:
	var f := ConfigFile.new()
	f.load(FICHIER)
	f.set_value("plans", Input.get_joy_guid(numero), plan)
	f.save(FICHIER)
	a_regler = false
	appliquer_plan(numero, plan)


static func famille_de(nom: String) -> int:
	nom = nom.to_lower().strip_edges()
	if nom == "wireless controller":
		return 1 # le nom que donne une manette de PS4 ou PS5 en Bluetooth
	for mot in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony", "@play"]:
		if nom.contains(mot):
			return 1
	for mot in ["nintendo", "switch", "joy-con", "joycon"]:
		if nom.contains(mot):
			return 2
	return 0


## Marque de la manette : réglage du joueur (« Boutons affichés »), sinon fabricant, sinon nom.
static func _choisir_famille() -> void:
	if famille_voulue > 0:
		famille = famille_voulue - 1
		return
	if a_regler:
		famille = 1
		return
	if not Input.get_connected_joypads().has(appareil):
		famille = 0
		return
	var fabricant := int(Input.get_joy_info(appareil).get("vendor_id", 0))
	famille = {0x054c: 1, 0x057e: 2, 0x045e: 0}.get(fabricant, famille_de(Input.get_joy_name(appareil)))


## Appelé par Reglages quand le joueur choisit les noms de boutons.
func choisir_noms(voulue: int) -> void:
	famille_voulue = voulue
	_choisir_famille()
	_rafraichir_textes()


func _utiliser(numero: int) -> void:
	if active and numero == appareil:
		return
	active = true
	appareil = numero
	_choisir_famille()
	_rafraichir_textes()


func _lacher() -> void:
	if active:
		active = false
		_rafraichir_textes()


func _input(e: InputEvent) -> void:
	_front = false
	if e is InputEventJoypadButton:
		_derniere_action = Time.get_ticks_msec()
		if e.pressed:
			_utiliser(e.device)
			_donner_le_focus()
		if e.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_poser_regles(e.pressed and _peut_regler())
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.5:
			_derniere_action = Time.get_ticks_msec()
			_utiliser(e.device)
			_donner_le_focus()
		if GACHETTES.has(e.axis):
			var tenue: bool = _gachettes.get(e.axis, false)
			_front = not tenue and e.axis_value > 0.4
			_gachettes[e.axis] = e.axis_value > (0.25 if tenue else 0.4)
	elif (e is InputEventKey or e is InputEventMouseButton) and e.pressed:
		_lacher()
	elif e is InputEventMouseMotion and e.relative.length() > 6.0 and Time.get_ticks_msec() - _derniere_action > 1000:
		# Une table qui tremble ne doit pas rendre la main à la souris en pleine action.
		_lacher()


## Dans les menus, une direction maintenue continue d'avancer (Godot ne répète pas les manettes).
func _repeter_direction(delta: float) -> void:
	var tenue := &""
	if active and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and get_viewport().gui_get_focus_owner() != null:
		for d in [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
			if Input.is_action_pressed(d):
				tenue = d
	if tenue != _direction:
		_direction = tenue
		_attente_direction = 0.4
	elif tenue != &"":
		_attente_direction -= delta
		if _attente_direction <= 0.0:
			_attente_direction = 0.1
			var e := InputEventAction.new()
			e.action = tenue
			e.pressed = true
			get_viewport().push_input(e)


func _process(delta: float) -> void:
	_repeter_direction(delta)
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
