extends CanvasLayer
## Écran titre : la caméra tourne lentement autour de l'île, le vrai monde vit derrière.

signal termine

const Manette = preload("res://scripts/manette.gd")

var camera := Camera3D.new()
var angle := 0.9
var fond := Control.new()
var parti := false
var colonne: VBoxContainer
var premier: Button
var propose := false


func _ready() -> void:
	layer = 60
	add_child(camera)
	camera.fov = 55.0
	camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var ombre := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.01, 0.03, 0.08, 0.82))
	g.set_color(1, Color(0.01, 0.03, 0.08, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	ombre.texture = t
	ombre.set_anchors_preset(Control.PRESET_FULL_RECT)
	ombre.anchor_right = 0.62
	fond.add_child(ombre)
	colonne = VBoxContainer.new()
	colonne.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	colonne.offset_left = 80
	colonne.offset_right = 420
	colonne.offset_top = -210
	colonne.offset_bottom = 230
	colonne.add_theme_constant_override("separation", 11)
	fond.add_child(colonne)
	var titre := Label.new()
	titre.text = "Projet Pirates"
	titre.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	titre.add_theme_font_size_override("font_size", 92)
	titre.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	titre.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	titre.add_theme_constant_override("shadow_offset_y", 5)
	colonne.add_child(titre)
	var sous := Label.new()
	sous.text = "Un fruit, un équipage, cinq mers à explorer."
	sous.add_theme_font_size_override("font_size", 22)
	sous.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
	colonne.add_child(sous)
	var vide := Control.new()
	vide.custom_minimum_size.y = 26
	colonne.add_child(vide)
	var sauvegarde: bool = GameState.a_une_sauvegarde()
	premier = _bouton(colonne, "Continuer l'aventure" if sauvegarde else "Prendre le large", _partir)
	if sauvegarde:
		var b := _bouton(colonne, "Nouvelle partie", func(): pass)
		b.pressed.connect(func():
			if not b.has_meta("texte_clavier"):
				Manette.ecrire(b, "Effacer l'ancienne ? Clique encore")
			else:
				GameState.nouvelle_partie())
	var reglages: Control = preload("res://scenes/ui/panneau_reglages.gd").new()
	var cadre := PanelContainer.new()
	var marges := MarginContainer.new()
	for cote in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 24)
	marges.add_child(reglages)
	cadre.add_child(marges)
	cadre.hide()
	cadre.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cadre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cadre.grow_vertical = Control.GROW_DIRECTION_BOTH
	fond.add_child(cadre)
	var bouton_reglages := _bouton(colonne, "Réglages", func():
		colonne.hide()
		cadre.show())
	reglages.retour.connect(func():
		cadre.hide()
		colonne.show()
		bouton_reglages.grab_focus())
	_bouton(colonne, "Ma manette", _essayer_manette.bind(false))
	_bouton(colonne, "Quitter", func():
		preload("res://scripts/demarrage.gd").finir()
		get_tree().quit())
	var aide := Label.new()
	aide.add_theme_font_size_override("font_size", 17)
	Manette.ecrire(aide, " ", "{A} : valider   ·   {START} : jouer")
	colonne.add_child(aide)
	premier.grab_focus()
	fond.modulate.a = 0.0
	create_tween().tween_property(fond, "modulate:a", 1.0, 1.0)


func _bouton(parent: Node, texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(330, 44)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _essayer_manette(regler: bool) -> void:
	var ecran := preload("res://scenes/ui/essai_manette.gd").new()
	ecran.regler_tout_de_suite = regler
	ecran.ferme.connect(premier.grab_focus)
	add_child(ecran)


## Options lance ou reprend la partie tout de suite.
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START and colonne.visible:
		get_viewport().set_input_as_handled()
		_partir()


func _process(delta: float) -> void:
	# Manette inconnue : on vérifie ses boutons avant de jouer.
	if Manette.a_regler and not propose and not parti and colonne.visible:
		propose = true
		_essayer_manette(true)
	angle += delta * 0.025
	var centre := Vector3(0, 7, 6)
	var lieu := centre + Vector3(sin(angle) * 92.0, 15.0, cos(angle) * 92.0)
	camera.look_at_from_position(lieu, centre + (lieu - centre).cross(Vector3.UP).normalized() * 24.0)


func _partir() -> void:
	if parti:
		return
	parti = true
	var a := create_tween()
	a.tween_property(fond, "modulate:a", 0.0, 0.5)
	a.tween_callback(func():
		termine.emit()
		queue_free())
