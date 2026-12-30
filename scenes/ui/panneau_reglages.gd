extends VBoxContainer
## Réglages : souris, son, plein écran, graphismes. Sert à l'écran titre et au menu pause.

signal retour

const Reglages = preload("res://scripts/reglages.gd")
const Qualite = preload("res://scripts/qualite.gd")
const Manette = preload("res://scripts/manette.gd")
var premier: Control


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	custom_minimum_size.x = 460
	_curseur("Volume général", "volume", 0.0, 1.0)
	_curseur("Musique", "volume_musique", 0.0, 1.0)
	_curseur("Sensibilité de la caméra", "sensibilite", 0.2, 3.0)
	_case("Inverser la caméra (haut / bas)", "inverser_y")
	_case("Plein écran", "plein_ecran")
	_case("Secousses de l'écran", "secousses")
	_case("Écran calme (les barres pleines s'effacent)", "ecran_calme")
	_curseur("Taille des barres", "taille_barres", 0.7, 1.6)
	_case("Vibrations de la manette", "vibrations")
	_case("Alléger si le jeu ralentit", "fluidite_auto")
	_case("Afficher les images par seconde", "images_par_seconde")
	var noms := Button.new()
	var ecrire_noms := func(): noms.text = "Boutons affichés : " + ["automatique", "Xbox", "PlayStation", "Nintendo"][Reglages.valeur("noms_boutons")]
	ecrire_noms.call()
	noms.pressed.connect(func():
		Reglages.definir("noms_boutons", (Reglages.valeur("noms_boutons") + 1) % 4)
		ecrire_noms.call())
	add_child(noms)
	var essai := Button.new()
	essai.text = "Essayer ma manette"
	essai.pressed.connect(func():
		var ecran := preload("res://scenes/ui/essai_manette.gd").new()
		ecran.ferme.connect(essai.grab_focus)
		get_tree().root.add_child(ecran))
	add_child(essai)
	var g := Button.new()
	g.text = Qualite.texte()
	g.pressed.connect(func():
		Qualite.suivant(get_tree().current_scene)
		g.text = Qualite.texte())
	add_child(g)
	var b := Button.new()
	b.text = "Retour"
	b.pressed.connect(func(): retour.emit())
	add_child(b)
	visibility_changed.connect(func():
		if is_visible_in_tree() and premier:
			g.text = Qualite.texte()
			premier.grab_focus())


## B : retour (écran titre et menu pause).
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and Manette.est_retour(event):
		get_viewport().set_input_as_handled()
		retour.emit()


func _ligne(texte: String) -> HBoxContainer:
	var l := HBoxContainer.new()
	var t := Label.new()
	t.text = texte
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 18)
	l.add_child(t)
	add_child(l)
	return l


func _curseur(texte: String, nom: String, mini: float, maxi: float) -> void:
	var l := _ligne(texte)
	var c := HSlider.new()
	c.min_value = mini
	c.max_value = maxi
	c.step = 0.05
	c.value = Reglages.valeur(nom)
	c.custom_minimum_size = Vector2(180, 24)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var n := Label.new()
	n.custom_minimum_size.x = 56
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	n.add_theme_font_size_override("font_size", 18)
	n.text = "%d %%" % roundi(c.value * 100.0)
	c.value_changed.connect(func(v: float):
		n.text = "%d %%" % roundi(v * 100.0)
		Reglages.definir(nom, v))
	l.add_child(c)
	l.add_child(n)
	if premier == null:
		premier = c


func _case(texte: String, nom: String) -> void:
	var l := _ligne(texte)
	var c := CheckButton.new()
	c.button_pressed = Reglages.valeur(nom)
	c.toggled.connect(func(v: bool): Reglages.definir(nom, v))
	l.add_child(c)
