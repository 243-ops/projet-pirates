extends CanvasLayer
## Menu pause (Échap ou P) : reprendre, sauvegarder, commandes, nouvelle partie, quitter.
## Il continue de marcher pendant la pause grâce à process_mode = Always.


const Manette = preload("res://scripts/manette.gd")
@onready var fond: Control = $Fond
@onready var boutons: Control = $Fond/Panneau/Marges/Lignes/Boutons
@onready var commandes: Control = $Fond/Panneau/Marges/Lignes/Commandes
@onready var confirmation: Control = $Fond/Panneau/Marges/Lignes/Confirmation
@onready var bouton_reprendre: Button = $Fond/Panneau/Marges/Lignes/Boutons/Reprendre
@onready var panneau_menu: Control = $Fond/Panneau
var personnage: Control
var reglages: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu_pause")
	fond.hide()
	Manette.ecrire($Fond/Panneau/Marges/Lignes/Boutons/Personnage, "Personnage (C)")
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
	boutons.move_child(bouton_reglages, $Fond/Panneau/Marges/Lignes/Boutons/Musique.get_index() + 1)
	$Fond/Panneau/Marges/Lignes/Boutons/NouvellePartie.pressed.connect(_montrer.bind(confirmation))
	$Fond/Panneau/Marges/Lignes/Boutons/Quitter.pressed.connect(_quitter)
	$Fond/Panneau/Marges/Lignes/Commandes/Retour.pressed.connect(_montrer.bind(boutons))
	$Fond/Panneau/Marges/Lignes/Confirmation/Choix/Oui.pressed.connect(GameState.nouvelle_partie)
	$Fond/Panneau/Marges/Lignes/Confirmation/Choix/Non.pressed.connect(_montrer.bind(boutons))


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
	personnage.show()
	personnage.rafraichir()


func ouvrir() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	fond.show()
	_maj_texte_musique()
	_montrer(boutons)


func fermer() -> void:
	fond.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _montrer(partie: Control) -> void:
	personnage.hide()
	panneau_menu.show()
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
	$Fond/Panneau/Marges/Lignes/Boutons/Musique.text = "Musique : non" if coupee else "Musique : oui"


func _sauvegarder() -> void:
	GameState.sauvegarder()
	fermer()


func _quitter() -> void:
	GameState.sauvegarder(true)
	get_tree().quit()
