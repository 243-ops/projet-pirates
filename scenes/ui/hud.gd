extends CanvasLayer
## Interface du jeu : vie, or, quête, messages, invite « E : … » et boîte de dialogue.
## Elle écoute seulement les signaux de GameState : aucun autre script n'y touche.

const Manette = preload("res://scripts/manette.gd")
const Reperes = preload("res://scripts/reperes.gd")
const DUREE_MESSAGE := 5.0

@onready var barre_vie: ProgressBar = $Vie
@onready var texte_vie: Label = $Vie/Texte
@onready var barre_coque: ProgressBar = $Coque
@onready var texte_coque: Label = $Coque/Texte
@onready var texte_or: Label = $Or
@onready var quete: Label = $Quete
@onready var message: Label = $Message
@onready var invite: Label = $Invite
@onready var annexes: Label = $Annexes
@onready var dialogue: PanelContainer = $Dialogue
@onready var dialogue_nom: Label = $Dialogue/Marges/Lignes/Nom
@onready var dialogue_texte: Label = $Dialogue/Marges/Lignes/Texte
@onready var dialogue_choix: Label = $Dialogue/Marges/Lignes/Choix
@onready var dialogue_suite: Label = $Dialogue/Marges/Lignes/Suite

var temps_message := 0.0
var _anim_or: Tween
var vignette := ShaderMaterial.new()
var chef := Control.new()
var coups: Label
var total_coups := 0
var temps_coups := 0.0
## Éclat rouge au bord de l'écran quand on est touché.
var liste_missions := RichTextLabel.new()
var choc := 0.0
var derniere_vie := 0


func _ready() -> void:
	GameState.vie_change.connect(_on_vie_change)
	_creer_barre_garde()
	GameState.or_change.connect(_on_or_change)
	GameState.coque_change.connect(_on_coque_change)
	GameState.quete_change.connect(func(texte: String): Manette.ecrire(quete, texte))
	GameState.message_affiche.connect(afficher_message)
	GameState.invite_change.connect(_on_invite_change)
	GameState.dialogue_affiche.connect(_on_dialogue_affiche)
	GameState.dialogue_ferme.connect(_on_dialogue_ferme)
	GameState.choix_affiches.connect(_on_choix_affiches)
	GameState.missions_change.connect(_on_missions_change)
	GameState.xp_change.connect(func(n: int, xp: int, suivant: int):
		$Niveau.text = "Niveau %d · XP %d / %d" % [n, xp, suivant])
	GameState.technique_change.connect(func(texte: String):
		$Technique.text = ("Technique " + texte) if texte != "" else "")
	_habiller()
	Manette.ecrire($Controles, $Controles.text, Manette.AIDE_COURTE)
	_on_missions_change()
	_on_or_change(GameState.pieces_or)
	dialogue.hide()
	invite.hide()
	message.modulate.a = 0.0


## Ce qui est dessiné ou construit en code : vignette, barre d'actions, chef, compteur de coups, aide.
func _habiller() -> void:
	var voile := ColorRect.new()
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.shader = preload("res://scenes/ui/vignette.gdshader")
	voile.material = vignette
	add_child(voile)
	move_child(voile, 0)
	var fond_quete := Panel.new()
	fond_quete.name = "FondQuete"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.065, 0.1, 0.55)
	style.border_color = Color(0.95, 0.76, 0.38)
	style.border_width_left = 4
	style.set_corner_radius_all(4)
	fond_quete.add_theme_stylebox_override("panel", style)
	fond_quete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond_quete.show_behind_parent = true
	fond_quete.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond_quete.offset_left = -14
	fond_quete.offset_top = -6
	fond_quete.offset_right = 10
	fond_quete.offset_bottom = 8
	quete.add_child(fond_quete)
	barre_vie.add_theme_stylebox_override("fill", _plein(Color(0.86, 0.2, 0.17)))
	var actions := preload("res://scenes/ui/barre_actions.gd").new()
	actions.name = "Actions"
	actions.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	actions.offset_top = -92
	actions.offset_bottom = -20
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(actions)
	# La mini-carte en haut à droite ; l'or, le niveau et les missions passent dessous.
	var mini := preload("res://scenes/ui/mini_carte.gd").new()
	mini.name = "MiniCarte"
	mini.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mini.offset_left = -206
	mini.offset_right = -18
	mini.offset_top = 16
	mini.offset_bottom = 204
	add_child(mini)
	for l: Label in [texte_or, $Niveau]:
		l.offset_top += 196
		l.offset_bottom += 196
	annexes.hide()
	liste_missions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	liste_missions.offset_left = -316
	liste_missions.offset_right = -18
	liste_missions.offset_top = 276
	liste_missions.offset_bottom = 470
	liste_missions.bbcode_enabled = true
	liste_missions.scroll_active = false
	liste_missions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	liste_missions.add_theme_font_size_override("normal_font_size", 15)
	liste_missions.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	liste_missions.add_theme_constant_override("outline_size", 5)
	add_child(liste_missions)
	var viseur_bateau := preload("res://scenes/ui/viseur_bateau.gd").new()
	viseur_bateau.name = "ViseurBateau"
	viseur_bateau.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(viseur_bateau)
	move_child(viseur_bateau, 1)
	var rappel := Label.new()
	rappel.name = "Rappel"
	Manette.ecrire(rappel, "H : commandes")
	rappel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	rappel.offset_left = 20
	rappel.offset_top = -40
	rappel.add_theme_font_size_override("font_size", 15)
	rappel.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	rappel.add_theme_constant_override("outline_size", 5)
	rappel.modulate.a = 0.75
	add_child(rappel)
	# Le chef d'une île : son nom et une grande barre.
	chef.set_anchors_preset(Control.PRESET_CENTER_TOP)
	chef.offset_left = -260
	chef.offset_right = 260
	chef.offset_top = 82
	chef.offset_bottom = 140
	chef.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chef)
	var nom := _titre("", 30, Color(1.0, 0.86, 0.6))
	nom.name = "Nom"
	nom.set_anchors_preset(Control.PRESET_TOP_WIDE)
	chef.add_child(nom)
	var barre := ProgressBar.new()
	barre.name = "Barre"
	barre.show_percentage = false
	barre.add_theme_stylebox_override("fill", _plein(Color(0.8, 0.16, 0.22)))
	barre.set_anchors_preset(Control.PRESET_FULL_RECT)
	barre.offset_top = 38
	barre.offset_bottom = -6
	chef.add_child(barre)
	chef.hide()
	GameState.chef_change.connect(_on_chef_change)
	coups = _titre("", 40, Color(1.0, 0.82, 0.35))
	coups.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	coups.offset_left = -240
	coups.offset_right = -30
	coups.offset_top = 110
	coups.offset_bottom = 170
	coups.pivot_offset = Vector2(105, 30)
	coups.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(coups)
	GameState.coup_porte.connect(_on_coup_porte)
	dialogue_nom.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	dialogue_nom.add_theme_font_size_override("font_size", 30)
	texte_or.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	texte_or.add_theme_font_size_override("font_size", 30)


func _plein(couleur: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(5)
	s.border_width_top = 3
	s.border_color = couleur.lightened(0.25)
	return s


func _titre(texte: String, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02))
	l.add_theme_constant_override("outline_size", 8)
	return l


func _on_chef_change(nom: String, vie: int, vie_max: int) -> void:
	chef.visible = nom != ""
	chef.get_node("Nom").text = nom
	chef.get_node("Barre").max_value = vie_max
	chef.get_node("Barre").value = vie


## « 7 coups ! » : le compteur retombe si on ne touche plus rien pendant 2,5 s.
func _on_coup_porte(nombre: int) -> void:
	total_coups += nombre
	temps_coups = 2.5
	if total_coups >= 2:
		coups.text = "%d coups !" % total_coups
		coups.modulate.a = 1.0
		var a := create_tween()
		a.tween_property(coups, "scale", Vector2.ONE * 1.25, 0.05)
		a.tween_property(coups, "scale", Vector2.ONE, 0.12)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"aide") and not GameState.en_dialogue:
		$Controles.visible = not $Controles.visible


func _process(delta: float) -> void:
	temps_coups -= delta
	if temps_coups < 0.0:
		total_coups = 0
		coups.modulate.a = move_toward(coups.modulate.a, 0.0, 3.0 * delta)
	choc = move_toward(choc, 0.0, 1.8 * delta)
	var bas := clampf(1.0 - barre_vie.value / (barre_vie.max_value * 0.35), 0.0, 1.0)
	vignette.set_shader_parameter("danger", maxf(choc, bas * 0.7))
	if temps_message > 0.0:
		temps_message -= delta
		message.modulate.a = clampf(temps_message, 0.0, 1.0)


func afficher_message(texte: String) -> void:
	Manette.ecrire(message, texte)
	message.modulate.a = 1.0
	temps_message = DUREE_MESSAGE


func _on_vie_change(vie: int, vie_max: int) -> void:
	barre_vie.max_value = vie_max
	if vie < derniere_vie:
		choc = 1.0
	derniere_vie = vie
	var animation := create_tween()
	animation.tween_property(barre_vie, "value", float(vie), 0.25)
	texte_vie.text = "Vie %d / %d" % [vie, vie_max]


func _on_coque_change(coque: int, coque_max: int, montrer: bool) -> void:
	barre_coque.visible = montrer
	barre_coque.max_value = coque_max
	barre_coque.value = coque
	texte_coque.text = "Coque %d / %d" % [coque, coque_max]
	# La quête descend un peu pour laisser la place à la barre de la coque.
	quete.offset_top = 96.0 if montrer else 74.0
	quete.offset_bottom = quete.offset_top + 24.0


func _on_or_change(montant: int) -> void:
	texte_or.text = "Or : %d" % montant
	if montant == 0:
		return
	# Petit rebond quand on gagne de l'or.
	if _anim_or:
		_anim_or.kill()
	texte_or.pivot_offset = texte_or.size / 2.0
	_anim_or = create_tween()
	_anim_or.tween_property(texte_or, "scale", Vector2.ONE * 1.3, 0.1)
	_anim_or.tween_property(texte_or, "scale", Vector2.ONE, 0.2)


func _on_invite_change(texte: String) -> void:
	Manette.ecrire(invite, texte)
	invite.visible = texte != "" and not GameState.en_dialogue


func _on_dialogue_affiche(nom: String, texte: String) -> void:
	dialogue_nom.text = nom
	Manette.ecrire(dialogue_texte, texte)
	dialogue_choix.hide()
	Manette.ecrire(dialogue_suite, "E : continuer", "{A} : continuer")
	dialogue.show()
	invite.hide()


## Liste des missions annexes en cours, en haut à droite.
func _on_missions_change() -> void:
	var lignes := PackedStringArray()
	var couleurs: Array[Color] = []
	for id in GameState.missions:
		var mission: Dictionary = GameState.missions[id]
		if int(mission["etat"]) != GameState.MISSION_EN_COURS:
			continue
		if GameState.mission_reussie(id):
			lignes.append("%s : va voir %s" % [mission["titre"], mission["donneur"]])
			couleurs.append(Reperes.couleur(id))
		else:
			lignes.append("%s : %d / %d" % [mission["titre"], GameState.progression_mission(id), mission["nombre"]])
			couleurs.append(Reperes.couleur(id))
	liste_missions.text = ""
	if not lignes.is_empty():
		liste_missions.text = "[right][color=#ffe3a0]Missions annexes[/color]"
		for i in lignes.size():
			liste_missions.text += "\n%s [color=#%s]●[/color]" % [lignes[i], couleurs[i].to_html(false)]
	annexes.text = ("Missions annexes\n" + "\n".join(lignes)) if not lignes.is_empty() else ""


## Les réponses possibles : touches 1, 2, 3… (E pour partir sans choisir).
func _on_choix_affiches(choix: PackedStringArray) -> void:
	var lignes := PackedStringArray()
	var a_la_manette := PackedStringArray()
	for i in choix.size():
		lignes.append("%d : %s" % [i + 1, choix[i]])
		a_la_manette.append("%s : %s" % [["{GAUCHE}", "{BAS}", "{DROITE}"][mini(i, 2)], choix[i]])
	Manette.ecrire(dialogue_choix, "\n".join(lignes), "\n".join(a_la_manette))
	dialogue_choix.show()
	Manette.ecrire(dialogue_suite, "Touche 1, 2… : choisir · E : partir", "{B} : partir")


func _on_dialogue_ferme() -> void:
	dialogue.hide()
	invite.visible = invite.text != ""


## Petite barre bleue sous la vie : l'énergie de garde (clic droit). Visible quand elle n'est pas pleine.
func _creer_barre_garde() -> void:
	var barre := ProgressBar.new()
	barre.name = "Garde"
	barre.show_percentage = false
	barre.position = Vector2(20, 46)
	barre.size = Vector2(280, 6)
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(0, 0, 0, 0.5)
	var plein := StyleBoxFlat.new()
	plein.bg_color = Color(0.35, 0.65, 1.0)
	barre.add_theme_stylebox_override("background", fond)
	barre.add_theme_stylebox_override("fill", plein)
	barre.visible = false
	add_child(barre)
	GameState.garde_change.connect(func(valeur: float, maximum: float):
		barre.max_value = maximum
		barre.value = valeur
		barre.visible = valeur < maximum - 0.5 and not $Coque.visible)
