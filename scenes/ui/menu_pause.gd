extends CanvasLayer
## Menu pause (Échap ou P) : le pirate en grand à droite, six entrées à gauche (Reprendre, Personnage, Pouvoir, Carte, Carnet,
## Réglages), et en petit : sauvegarder, commandes, musique, nouvelle partie, quitter.
## Il continue de marcher pendant la pause grâce à process_mode = Always.


const Manette = preload("res://scripts/manette.gd")
@onready var fond: Control = $Fond
@onready var boutons: Control = $Fond/Panneau/Marges/Lignes/Boutons
@onready var commandes: Control = $Fond/Panneau/Marges/Lignes/Commandes
@onready var confirmation: Control = $Fond/Panneau/Marges/Lignes/Confirmation
@onready var bouton_reprendre: Button = $Fond/Panneau/Marges/Lignes/Boutons/Reprendre
@onready var panneau_menu: Control = $Fond/Panneau
@onready var bouton_musique: Button = $Fond/Panneau/Marges/Lignes/Boutons/Musique
var personnage: Control
var reglages: Control
var pirate := preload("res://scenes/ui/pirate_en_grand.gd").new()
var _nom := Label.new()
var _bilan := Label.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu_pause")
	fond.hide()
	Manette.ecrire($Fond/Panneau/Marges/Lignes/Boutons/Personnage, "Personnage")
	Manette.ecrire($Fond/Panneau/Marges/Lignes/Commandes/Liste, $Fond/Panneau/Marges/Lignes/Commandes/Liste.text, Manette.AIDE_LONGUE)
	personnage = preload("res://scenes/ui/panneau_personnage.gd").new()
	personnage.hide()
	fond.add_child(personnage)
	personnage.retour.connect(_montrer.bind(boutons))
	$Fond/Panneau/Marges/Lignes/Boutons/Reprendre.pressed.connect(fermer)
	$Fond/Panneau/Marges/Lignes/Boutons/Personnage.pressed.connect(ouvrir_personnage)
	$Fond/Panneau/Marges/Lignes/Boutons/Sauvegarder.pressed.connect(_sauvegarder)
	$Fond/Panneau/Marges/Lignes/Boutons/Commandes.pressed.connect(_montrer.bind(commandes))
	$Fond/Panneau/Marges/Lignes/Boutons/Musique.pressed.connect(_basculer_musique)
	reglages = preload("res://scenes/ui/panneau_reglages.gd").new()
	reglages.hide()
	boutons.get_parent().add_child(reglages)
	reglages.retour.connect(_montrer.bind(boutons))
	var bouton_reglages := Button.new()
	bouton_reglages.text = "Réglages"
	bouton_reglages.pressed.connect(func(): _montrer(reglages))
	boutons.add_child(bouton_reglages)
	$Fond/Panneau/Marges/Lignes/Boutons/NouvellePartie.pressed.connect(_montrer.bind(confirmation))
	$Fond/Panneau/Marges/Lignes/Boutons/Quitter.pressed.connect(_quitter)
	_disposer(bouton_reglages)
	$Fond/Panneau/Marges/Lignes/Commandes/Retour.pressed.connect(_montrer.bind(boutons))
	$Fond/Panneau/Marges/Lignes/Confirmation/Choix/Oui.pressed.connect(GameState.nouvelle_partie)
	$Fond/Panneau/Marges/Lignes/Confirmation/Choix/Non.pressed.connect(_montrer.bind(boutons))


## L'écran : le jeu flouté, les entrées dans une colonne à gauche, le pirate à droite avec son nom et où il en est.
func _disposer(bouton_reglages: Button) -> void:
	var flou := ShaderMaterial.new()
	flou.shader = preload("res://scenes/ui/flou.gdshader")
	fond.material = flou
	panneau_menu.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panneau_menu.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panneau_menu.grow_horizontal = Control.GROW_DIRECTION_END
	panneau_menu.offset_left = 60
	panneau_menu.offset_right = 540
	panneau_menu.offset_top = 14
	panneau_menu.offset_bottom = -14
	var lignes: VBoxContainer = boutons.get_parent()
	lignes.alignment = BoxContainer.ALIGNMENT_CENTER
	var titre: Label = lignes.get_node("Titre")
	titre.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	titre.add_theme_font_size_override("font_size", 52)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	boutons.add_theme_constant_override("separation", 6)
	# Les six entrées, en grand.
	var pouvoir := _entree("Pouvoir", ouvrir_onglet.bind(4))
	var carte := _entree("Carte", _ouvrir_carte)
	var carnet := _entree("Carnet", ouvrir_onglet.bind(5))
	var grandes: Array = [bouton_reprendre, boutons.get_node("Personnage"), pouvoir, carte, carnet, bouton_reglages]
	for i in grandes.size():
		boutons.move_child(grandes[i], i)
		_grand(grandes[i])
	# Le reste, en petit, sur deux colonnes.
	var grille := GridContainer.new()
	grille.name = "Petits"
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 10)
	grille.add_theme_constant_override("v_separation", 6)
	var marge := Control.new()
	marge.custom_minimum_size.y = 10
	boutons.add_child(marge)
	for nom in ["Sauvegarder", "Commandes", "Musique", "NouvellePartie", "Quitter"]:
		var b: Button = boutons.get_node(nom)
		boutons.remove_child(b)
		grille.add_child(b)
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(200, 34)
	boutons.add_child(grille)
	# Le pirate.
	fond.add_child(pirate)
	fond.move_child(pirate, 0)
	pirate.set_anchors_preset(Control.PRESET_FULL_RECT)
	pirate.anchor_left = 0.45
	pirate.offset_left = 0
	pirate.offset_right = 0
	pirate.offset_top = 0
	pirate.offset_bottom = -92
	for l: Array in [[_nom, 38, Color(1.0, 0.86, 0.6), -112, -62], [_bilan, 17, Color(0.93, 0.9, 0.84), -62, -14]]:
		var texte: Label = l[0]
		texte.add_theme_font_size_override("font_size", l[1])
		texte.add_theme_color_override("font_color", l[2])
		texte.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
		texte.add_theme_constant_override("outline_size", 6)
		texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fond.add_child(texte)
		texte.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		texte.anchor_left = 0.45
		texte.offset_left = 0
		texte.offset_right = 0
		texte.offset_top = l[3]
		texte.offset_bottom = l[4]
	_nom.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))


func _entree(texte: String, quoi: Callable) -> Button:
	var b := Button.new()
	b.name = texte
	b.text = texte
	b.pressed.connect(quoi)
	boutons.add_child(b)
	return b


## Une grande entrée : texte à gauche, un trait doré et un léger décalage quand elle est choisie.
func _grand(b: Button) -> void:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	b.add_theme_font_size_override("font_size", 30)
	b.custom_minimum_size.y = 50
	for etat in ["normal", "hover", "focus", "pressed"]:
		var s := StyleBoxFlat.new()
		var choisi: bool = etat != "normal"
		s.bg_color = Color(0.95, 0.7, 0.3, 0.16) if choisi else Color(0, 0, 0, 0.0)
		s.border_color = Color(1.0, 0.8, 0.4)
		s.border_width_left = 5 if choisi else 0
		s.content_margin_left = 26 if choisi else 14
		s.content_margin_right = 14
		s.draw_center = etat != "focus"
		b.add_theme_stylebox_override(etat, s)
	b.mouse_entered.connect(b.grab_focus)


## Le nom du pirate, son peuple, son fruit, où il se trouve et son or.
func _ecrire_bilan() -> void:
	_nom.text = GameState.nom_pirate()
	var joueur := get_tree().get_first_node_in_group("joueur")
	var lignes := PackedStringArray(["Niveau %d · %d pièces d'or" % [GameState.niveau, GameState.pieces_or]])
	if GameState.has_fruit and joueur and joueur.essence:
		lignes.append("%s, niveau %d · %s" % [GameState.nom_fruit, joueur.essence.niveau(), joueur.essence.Evolutions.STADES[joueur.essence.stade()]])
	_bilan.text = "\n".join(lignes)


func _ouvrir_carte() -> void:
	fermer()
	get_tree().call_group("carte", "ouvrir")


## Le panneau Personnage directement sur un onglet (4 = Pouvoir, 5 = Récit).
func ouvrir_onglet(n: int) -> void:
	ouvrir_personnage()
	personnage.onglets.current_tab = n


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if fond.visible:
			fermer()
		else:
			ouvrir()
	elif fond.visible and event is InputEventJoypadButton:
		# Dans le menu, la croix sert à se déplacer et B à revenir.
		get_viewport().set_input_as_handled()
		if Manette.est_retour(event):
			if boutons.is_visible_in_tree():
				fermer()
			else:
				_montrer(boutons)
	elif event.is_action_pressed(&"personnage") and not GameState.en_dialogue:
		get_viewport().set_input_as_handled()
		if fond.visible:
			fermer()
		else:
			ouvrir_personnage()


## Le panneau Personnage (tenue, sac, couture, compétences, pouvoir).
func ouvrir_personnage() -> void:
	if not fond.visible:
		ouvrir()
	panneau_menu.hide()
	for n in [pirate, _nom, _bilan]:
		n.hide()
	personnage.show()
	personnage.rafraichir()


func ouvrir() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	fond.show()
	_maj_texte_musique()
	pirate.rafraichir()
	_ecrire_bilan()
	_montrer(boutons)


func fermer() -> void:
	fond.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _montrer(partie: Control) -> void:
	personnage.hide()
	panneau_menu.show()
	for n in [pirate, _nom, _bilan]:
		n.show()
	for p in [boutons, commandes, confirmation, reglages]:
		p.visible = p == partie
	if partie == boutons:
		bouton_reprendre.grab_focus()
	elif partie == commandes:
		$Fond/Panneau/Marges/Lignes/Commandes/Retour.grab_focus()
	elif partie == confirmation:
		$Fond/Panneau/Marges/Lignes/Confirmation/Choix/Non.grab_focus()


func _basculer_musique() -> void:
	var ambiance := get_tree().get_first_node_in_group("ambiance")
	if ambiance:
		ambiance.basculer_musique()
		GameState.drapeaux["musique_coupee"] = not ambiance.musique_active()
	_maj_texte_musique()


func _maj_texte_musique() -> void:
	var coupee: bool = GameState.drapeaux.get("musique_coupee", false)
	bouton_musique.text = "Musique : non" if coupee else "Musique : oui"


func _sauvegarder() -> void:
	GameState.sauvegarder()
	fermer()


func _quitter() -> void:
	GameState.sauvegarder(true)
	get_tree().quit()
