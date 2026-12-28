extends CanvasLayer
## Essai de la manette : chaque bouton s'allume quand on appuie, avec son rôle dans le jeu.
## « Régler les boutons » demande chaque bouton un par un et retient le plan de cette manette.
## On sort en gardant Rond (B) enfoncé, avec Échap ou avec la souris.

signal ferme

const Manette = preload("res://scripts/manette.gd")
const DORE := Color(1.0, 0.86, 0.55)
const ROLES := [
	[JOY_BUTTON_A, "Sauter · valider"], [JOY_BUTTON_X, "Attaquer avec son arme"], [JOY_BUTTON_B, "Roulade · retour"],
	[JOY_BUTTON_Y, "Pouvoir du fruit · canon"], [JOY_BUTTON_RIGHT_SHOULDER, "Parler, ouvrir, monter à bord"],
	[JOY_BUTTON_LEFT_SHOULDER, "Maintenu : régler le pouvoir"], [JOY_BUTTON_LEFT_STICK, "Courir"], [JOY_BUTTON_RIGHT_STICK, "Suivre un ennemi"],
	[JOY_BUTTON_DPAD_UP, "Personnage"], [JOY_BUTTON_DPAD_RIGHT, "Technique suivante"], [JOY_BUTTON_DPAD_DOWN, "Enregistrer la technique"],
	[JOY_BUTTON_DPAD_LEFT, "Déferlante"], [JOY_BUTTON_BACK, "Carte du monde"], [JOY_BUTTON_START, "Pause · jouer"]]
const AXES := [[JOY_AXIS_TRIGGER_LEFT, "Défense du fruit"], [JOY_AXIS_TRIGGER_RIGHT, "Pouvoir du fruit · canon"],
	[JOY_AXIS_LEFT_X, "Marcher, naviguer"], [JOY_AXIS_RIGHT_X, "Tourner la caméra"]]

## Assistant : [nom dans le plan, ce qu'on demande, genre (b bouton, g gâchette, a axe)].
const ETAPES := [["a", "Croix (le bouton du bas)", "b"], ["b", "Rond (le bouton de droite)", "b"], ["x", "Carré (le bouton de gauche)", "b"],
	["y", "Triangle (le bouton du haut)", "b"], ["leftshoulder", "L1", "b"], ["rightshoulder", "R1", "b"], ["lefttrigger", "L2", "g"],
	["righttrigger", "R2", "g"], ["back", "Share", "b"], ["start", "Options", "b"], ["leftstick", "le stick gauche, comme un bouton (L3)", "b"],
	["rightstick", "le stick droit, comme un bouton (R3)", "b"], ["leftx", "le stick gauche vers la DROITE", "a"], ["lefty", "le stick gauche vers le BAS", "a"],
	["rightx", "le stick droit vers la DROITE", "a"], ["righty", "le stick droit vers le BAS", "a"]]
const ATTENTE := 12.0

var regler_tout_de_suite := false
var etape := -1
var plan := PackedStringArray()
var pris := {}
var candidat := ""
var delai := 0.0
var reste := 0.0
var connue := false
var consigne := Label.new()
var grille := GridContainer.new()
var lignes := {}
var titre := Label.new()
var dernier := Label.new()
var bouton_regler := Button.new()
var sortie := 0.0
var bouton_retour: Button
var retour_tenu := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fond := ColorRect.new()
	fond.color = Color(0.03, 0.05, 0.1, 0.96)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.theme = preload("res://scenes/ui/theme_pirate.tres")
	add_child(centre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 14)
	centre.add_child(colonne)
	titre.add_theme_font_size_override("font_size", 26)
	titre.add_theme_color_override("font_color", DORE)
	colonne.add_child(titre)
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 28)
	grille.add_theme_constant_override("v_separation", 7)
	colonne.add_child(grille)
	consigne.custom_minimum_size = Vector2(1000, 300)
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	consigne.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	consigne.add_theme_font_size_override("font_size", 34)
	consigne.hide()
	colonne.add_child(consigne)
	for r in ROLES:
		_ligne(grille, "b%d" % r[0], Manette.nom_bouton(r[0]), r[1])
	for r in AXES:
		var nom: String = Manette.nom_gachette(r[0]) if r[0] in Manette.GACHETTES else ("Stick gauche" if r[0] == JOY_AXIS_LEFT_X else "Stick droit")
		_ligne(grille, "a%d" % r[0], nom, r[1])
	colonne.add_child(dernier)
	dernier.text = "Appuie sur chaque bouton : sa ligne doit s'allumer."
	bouton_regler.text = "Un bouton se trompe ? Régler les boutons"
	bouton_regler.pressed.connect(regler)
	bouton_regler.focus_mode = Control.FOCUS_NONE
	colonne.add_child(bouton_regler)
	var b := Button.new()
	bouton_retour = b
	b.pressed.connect(_fermer)
	b.focus_mode = Control.FOCUS_NONE
	colonne.add_child(b)
	_nommer_retour()
	if regler_tout_de_suite:
		regler()


func _nommer_retour() -> void:
	bouton_retour.text = "Retour (garde %s enfoncé)" % Manette.nom_bouton(JOY_BUTTON_B)


# --- Assistant ---------------------------------------------------------------------

## Lit la manette « brute » puis demande chaque bouton.
func regler() -> void:
	var n := Manette.appareil
	var liste := Input.get_connected_joypads()
	if not liste.has(n) and not liste.is_empty():
		n = liste[0]
		Manette.appareil = n
	connue = Input.is_joy_known(n) and not Manette.a_regler
	if liste.has(n):
		Input.remove_joy_mapping(Input.get_joy_guid(n))
	plan.clear()
	pris.clear()
	grille.hide()
	bouton_regler.hide()
	bouton_retour.text = "Annuler (Échap)"
	dernier.text = "Bouton absent ? Attends quelques secondes ou appuie sur Espace : on passe au suivant."
	consigne.show()
	retour_tenu = false
	_demander(0)


func _demander(i: int) -> void:
	etape = i
	candidat = ""
	reste = ATTENTE
	if i >= ETAPES.size():
		_finir()
		return
	consigne.text = "%d / %d\n\n%s %s" % [i + 1, ETAPES.size(), "Pousse" if ETAPES[i][2] == "a" else "Appuie sur", ETAPES[i][1]]


## Écoute un événement brut pendant l'assistant.
func _ecouter(e: InputEvent) -> void:
	if candidat != "" and not candidat.contains("a"):
		return
	var genre: String = ETAPES[etape][2]
	var lu := ""
	if e is InputEventJoypadButton and e.pressed and genre != "a":
		lu = "b%d" % e.button_index
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.6 and candidat == "":
		if genre == "a":
			lu = "a%d%s" % [e.axis, "~" if e.axis_value < 0.0 else ""]
		elif genre == "g" and e.axis_value > 0.0:
			# Une manette connue donne 0 à 1, une manette brute -1 à 1.
			lu = "%sa%d" % ["+" if connue else "", e.axis]
	if lu == "":
		return
	Manette.appareil = e.device
	if pris.has(lu.trim_suffix("~")):
		if genre == "b":
			consigne.text = consigne.text.split("\n\n")[0] + "\n\nCelui-là est déjà pris.\nAppuie sur " + ETAPES[etape][1]
		return
	candidat = lu
	delai = 0.35 # une gâchette envoie parfois un axe puis un bouton : le bouton est préféré


func _avancer(delta: float) -> void:
	if candidat != "":
		delai -= delta
		if delai <= 0.0:
			pris[candidat.trim_suffix("~")] = true
			plan.append("%s:%s" % [ETAPES[etape][0], candidat])
			Sons.jouer("pieces")
			_demander(etape + 1)
		return
	reste -= delta
	if reste <= 0.0:
		_demander(etape + 1)


func _finir() -> void:
	etape = -1
	# Trop de réponses manquantes : on garde le plan d'avant.
	if plan.size() < 8:
		_annuler()
		dernier.text = "Trop peu de boutons ont répondu : rien n'a été changé."
		return
	# La croix : boutons pour une manette connue, « chapeau » pour une manette brute.
	for d in ["dpup:b11", "dpdown:b12", "dpleft:b13", "dpright:b14"] if connue else ["dpup:h0.1", "dpright:h0.2", "dpdown:h0.4", "dpleft:h0.8"]:
		plan.append(d)
	Manette.garder_plan(Manette.appareil, ",".join(plan))
	_montrer_essai()
	dernier.text = "C'est réglé et retenu ! Essaie chaque bouton : sa ligne doit s'allumer."


func _annuler() -> void:
	etape = -1
	Manette._poser_plan(Manette.appareil)
	_montrer_essai()


func _montrer_essai() -> void:
	consigne.hide()
	grille.show()
	bouton_regler.show()
	_nommer_retour()


func _ligne(parent: Node, cle: String, nom: String, role: String) -> void:
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size = Vector2(500, 34)
	var fond := StyleBoxFlat.new()
	fond.set_corner_radius_all(7)
	fond.content_margin_left = 12
	fond.content_margin_right = 12
	cadre.add_theme_stylebox_override("panel", fond)
	var h := HBoxContainer.new()
	for t in [[nom, DORE, 150], [role, Color.WHITE, 0]]:
		var l := Label.new()
		l.text = t[0]
		l.custom_minimum_size.x = t[2]
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", t[1])
		h.add_child(l)
	cadre.add_child(h)
	parent.add_child(cadre)
	lignes[cle] = fond


func _process(delta: float) -> void:
	var n := Manette.appareil
	if Input.get_connected_joypads().has(n):
		titre.text = "Manette : %s%s" % [Input.get_joy_name(n), "  (nouvelle : boutons à vérifier)" if Manette.a_regler else ""]
	else:
		titre.text = "Aucune manette détectée : branche-la, puis appuie sur un bouton."
	if etape >= 0:
		_avancer(delta)
		return
	for r in ROLES:
		_allumer("b%d" % r[0], 1.0 if Input.is_joy_button_pressed(n, r[0]) else 0.0)
	for r in AXES:
		var force := absf(Manette.axe(r[0]))
		if r[0] in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X]:
			force = Vector2(force, Manette.axe(r[0] + 1)).length()
		_allumer("a%d" % r[0], clampf((force - 0.12) / 0.7, 0.0, 1.0))
	sortie = sortie + delta if retour_tenu else 0.0
	if sortie > 0.8:
		_fermer()


func _allumer(cle: String, force: float) -> void:
	lignes[cle].bg_color = Color(0.12, 0.16, 0.27).lerp(Color(0.78, 0.25, 0.16), force)


## Rien ne passe au menu qui est derrière.
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if etape >= 0:
			_ecouter(e)
		elif e is InputEventJoypadButton:
			if e.button_index == JOY_BUTTON_B:
				retour_tenu = e.pressed
			if e.pressed:
				Manette.appareil = e.device
				dernier.text = "Dernier bouton : %s" % (Manette.nom_bouton(e.button_index) if Manette.NOMS.has(e.button_index) else "n° %d (sans rôle dans le jeu)" % e.button_index)
	elif e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo and e.keycode == KEY_SPACE and etape >= 0:
			_demander(etape + 1)
		elif e.pressed and e.keycode == KEY_ESCAPE:
			_fermer()


func _fermer() -> void:
	if not is_queued_for_deletion():
		if etape >= 0:
			_annuler()
		queue_free()
		ferme.emit()
