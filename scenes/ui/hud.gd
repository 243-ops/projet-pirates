extends CanvasLayer
## Interface du jeu : vie, or, quête, messages, invite « E : … » et boîte de dialogue.
## Elle écoute seulement les signaux de GameState : aucun autre script n'y touche.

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


func _ready() -> void:
	GameState.vie_change.connect(_on_vie_change)
	_creer_barre_garde()
	GameState.or_change.connect(_on_or_change)
	GameState.coque_change.connect(_on_coque_change)
	GameState.quete_change.connect(func(texte: String): quete.text = texte)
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
	# Prime sous le niveau (copie du style de l'étiquette Niveau).
	var texte_prime: Label = $Niveau.duplicate()
	texte_prime.name = "Prime"
	texte_prime.position.y += 24.0
	texte_prime.add_theme_color_override("font_color", Color(1.0, 0.75, 0.45))
	add_child(texte_prime)
	var montrer_prime := func(p: int, rang: String):
		texte_prime.text = "Prime : %d or · %s" % [p, rang] if p > 0 else ""
	GameState.prime_change.connect(montrer_prime)
	montrer_prime.call(GameState.prime, GameState.rang_prime())
	_on_missions_change()
	_on_or_change(GameState.pieces_or)
	dialogue.hide()
	invite.hide()
	message.modulate.a = 0.0


func _process(delta: float) -> void:
	if temps_message > 0.0:
		temps_message -= delta
		message.modulate.a = clampf(temps_message, 0.0, 1.0)


func afficher_message(texte: String) -> void:
	message.text = texte
	message.modulate.a = 1.0
	temps_message = DUREE_MESSAGE


func _on_vie_change(vie: int, vie_max: int) -> void:
	barre_vie.max_value = vie_max
	var animation := create_tween()
	animation.tween_property(barre_vie, "value", float(vie), 0.25)
	texte_vie.text = "Vie %d / %d" % [vie, vie_max]


func _on_coque_change(coque: int, coque_max: int, montrer: bool) -> void:
	barre_coque.visible = montrer
	barre_coque.max_value = coque_max
	barre_coque.value = coque
	texte_coque.text = "Coque %d / %d" % [coque, coque_max]
	# La quête descend un peu pour laisser la place à la barre de la coque.
	quete.offset_top = 88.0 if montrer else 56.0
	quete.offset_bottom = quete.offset_top + 54.0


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
	invite.text = texte
	invite.visible = texte != "" and not GameState.en_dialogue


func _on_dialogue_affiche(nom: String, texte: String) -> void:
	dialogue_nom.text = nom
	dialogue_texte.text = texte
	dialogue_choix.hide()
	dialogue_suite.text = "E : continuer"
	dialogue.show()
	invite.hide()


## Liste des missions annexes en cours, en haut à droite.
func _on_missions_change() -> void:
	var lignes := PackedStringArray()
	for id in GameState.missions:
		var mission: Dictionary = GameState.missions[id]
		if int(mission["etat"]) != GameState.MISSION_EN_COURS:
			continue
		if GameState.mission_reussie(id):
			lignes.append("%s : va voir %s" % [mission["titre"], mission["donneur"]])
		else:
			lignes.append("%s : %d / %d" % [mission["titre"], GameState.progression_mission(id), mission["nombre"]])
	annexes.text = ("Missions annexes\n" + "\n".join(lignes)) if not lignes.is_empty() else ""


## Les réponses possibles : touches 1, 2, 3… (E pour partir sans choisir).
func _on_choix_affiches(choix: PackedStringArray) -> void:
	var lignes := PackedStringArray()
	for i in choix.size():
		lignes.append("%d : %s" % [i + 1, choix[i]])
	dialogue_choix.text = "\n".join(lignes)
	dialogue_choix.show()
	dialogue_suite.text = "Touche 1, 2… : choisir · E : partir"


func _on_dialogue_ferme() -> void:
	dialogue.hide()
	invite.visible = invite.text != ""


## Petite barre bleue sous la vie : l'énergie de garde (clic droit). Visible quand elle n'est pas pleine.
func _creer_barre_garde() -> void:
	var barre := ProgressBar.new()
	barre.name = "Garde"
	barre.show_percentage = false
	barre.position = Vector2(16, 48)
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
