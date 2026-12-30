extends CanvasLayer
## La serrure d'une porte ancienne : une phrase, trois creux, et les signes que l'on a appris. Ouverte par main.gd `ouvrir_serrure(id)`.

signal termine

const Manette := preload("res://scripts/manette.gd")
const Fouilles := preload("res://scripts/fouilles.gd")
const DORE := Color(1.0, 0.86, 0.55)

var id := "marees"
var reussie := false
var poses: Array[String] = []
var _fond := Control.new()
var _creux: Array[TextureRect] = []
var _aide := Label.new()
var _parti := false


func _ready() -> void:
	layer = 60
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fond)
	var nuit := ColorRect.new()
	nuit.color = Color(0.035, 0.03, 0.028, 0.88)
	nuit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fond.add_child(nuit)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fond.add_child(centre)
	var pile := VBoxContainer.new()
	pile.add_theme_constant_override("separation", 20)
	centre.add_child(pile)
	pile.add_child(_ligne("« %s »" % Fouilles.PORTES[id]["phrase"], 32, DORE))
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 26)
	pile.add_child(rangee)
	for i in 3:
		var cadre := Panel.new()
		cadre.custom_minimum_size = Vector2(150, 150)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.10, 0.09, 0.08)
		style.border_color = Color(0.36, 0.32, 0.27)
		style.set_border_width_all(5)
		style.set_corner_radius_all(75)
		cadre.add_theme_stylebox_override("panel", style)
		var image := TextureRect.new()
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.modulate = DORE
		cadre.add_child(image)
		rangee.add_child(cadre)
		_creux.append(image)
	_aide.text = "Écris la phrase avec les signes de ton carnet."
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide.add_theme_font_size_override("font_size", 19)
	pile.add_child(_aide)
	var grille := GridContainer.new()
	grille.columns = 8
	grille.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grille.add_theme_constant_override("h_separation", 10)
	grille.add_theme_constant_override("v_separation", 10)
	pile.add_child(grille)
	for signe: String in Fouilles.signes_connus():
		var b := Button.new()
		b.icon = Fouilles.image_signe(signe)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.text = Fouilles.sens(signe)
		b.add_theme_font_size_override("font_size", 14)
		b.custom_minimum_size = Vector2(104, 112)
		b.pressed.connect(poser.bind(signe))
		grille.add_child(b)
	if grille.get_child_count() > 0:
		(grille.get_child(0) as Button).grab_focus.call_deferred()
	_fond.modulate.a = 0.0
	create_tween().tween_property(_fond, "modulate:a", 1.0, 0.25)


func _ligne(texte: String, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


func poser(signe: String) -> void:
	if poses.size() >= 3 or _parti:
		return
	_creux[poses.size()].texture = Fouilles.image_signe(signe)
	poses.append(signe)
	Sons.jouer("impact")
	if poses.size() < 3:
		return
	if poses == Array(Fouilles.PORTES[id]["signes"], TYPE_STRING, "", null):
		reussie = true
		Sons.jouer("cloche_7")
		await get_tree().create_timer(0.7).timeout
		partir()
		return
	await get_tree().create_timer(0.5).timeout
	Sons.jouer("pas_pierre")
	_aide.text = "La pierre ne bouge pas. L'ordre compte, comme dans une vraie phrase."
	poses.clear()
	for c in _creux:
		c.texture = null


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or Manette.est_retour(e):
		get_viewport().set_input_as_handled()
		partir()


func partir() -> void:
	if _parti:
		return
	_parti = true
	var t := create_tween()
	t.tween_property(_fond, "modulate:a", 0.0, 0.2)
	await t.finished
	termine.emit()
	queue_free.call_deferred()
