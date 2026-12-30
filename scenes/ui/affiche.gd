extends Control
## Une fiche de recherche imprimée par l'Amirauté d'Airain (420 × 600) : le vrai pirate, son surnom, sa prime.
## `remplir()` avant de la montrer ; `prime_affichee` se compte à l'écran.

const Renommee = preload("res://scripts/renommee.gd")
const TAILLE := Vector2(420, 600)
const ENCRE := Color(0.17, 0.085, 0.04)

var portrait: SubViewportContainer
var _nom: Label
var _surnom: Label
var _prime: Label
var _raison: Label
var prime_affichee := 0:
	set(v):
		prime_affichee = v
		_prime.text = Renommee.en_chiffres(v)


func _init() -> void:
	custom_minimum_size = TAILLE
	size = TAILLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := ColorRect.new()
	fond.size = TAILLE
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var papier := ShaderMaterial.new()
	papier.shader = load("res://scenes/ui/papier.gdshader")
	var bruit := NoiseTexture2D.new()
	bruit.seamless = true
	bruit.width = 256
	bruit.height = 256
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	n.fractal_octaves = 5
	bruit.noise = n
	papier.set_shader_parameter("bruit", bruit)
	fond.material = papier
	add_child(fond)
	_ligne("AVIS DE RECHERCHE", 45, 20, true)
	_ligne("par ordre de l'Amirauté d'Airain", 17, 70)
	portrait = preload("res://scenes/ui/pirate_en_grand.gd").new()
	portrait.position = Vector2(58, 104)
	portrait.size = Vector2(304, 262)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gravure := ShaderMaterial.new()
	gravure.shader = load("res://scenes/ui/gravure.gdshader")
	portrait.material = gravure
	add_child(portrait)
	_nom = _ligne("", 36, 372, true)
	_surnom = _ligne("", 22, 414)
	_ligne("EN VIE, SI POSSIBLE", 15, 450)
	_prime = _ligne("0", 50, 462, true)
	_raison = _ligne("", 15, 524)
	_raison.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_raison.position.x = 44
	_raison.size.x = TAILLE.x - 148


func _ready() -> void:
	# En buste, de trois quarts, plutôt qu'en pied.
	var oeil: Camera3D = portrait.vue.get_camera_3d()
	if oeil == null:
		oeil = portrait.vue.find_children("*", "Camera3D", true, false)[0]
	oeil.fov = 22.0
	oeil.look_at_from_position(Vector3(0.1, 1.6, 2.35), Vector3(0, 1.52, 0))


func _ligne(texte: String, taille: int, y: float, gros := false) -> Label:
	var l := Label.new()
	l.text = texte
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(TAILLE.x, 0)
	if gros:
		l.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	else:
		l.add_theme_font_override("font", preload("res://assets/polices/texte.ttf"))
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", ENCRE)
	l.add_theme_constant_override("outline_size", 0)
	add_child(l)
	return l


func remplir(raison := "") -> void:
	portrait.rafraichir()
	portrait._orbe.visible = false
	portrait._plateau.rotation.y = -0.42
	_nom.text = GameState.nom_pirate()
	_nom.add_theme_font_size_override("font_size", 36 if _nom.text.length() < 16 else 26)
	var s := Renommee.surnom()
	_surnom.text = "alias « %s »" % s if s != "" else ""
	_raison.text = "Motif : %s." % raison if raison != "" else ""
	prime_affichee = Renommee.prime()
	if get_node_or_null("Filets") == null:
		var filets := Control.new()
		filets.name = "Filets"
		filets.size = TAILLE
		filets.mouse_filter = Control.MOUSE_FILTER_IGNORE
		filets.draw.connect(func() -> void:
			filets.draw_rect(Rect2(28, 28, TAILLE.x - 56, TAILLE.y - 56), Color(ENCRE, 0.55), false, 1.5)
			filets.draw_rect(Rect2(56, 102, 308, 266), ENCRE, false, 3.0)
			for y: float in [98.0, 446.0]:
				filets.draw_line(Vector2(60, y), Vector2(TAILLE.x - 60, y), Color(ENCRE, 0.6), 1.0)
			# Le sceau d'airain : une ancre dans un cercle.
			var c := Vector2(TAILLE.x - 74, 546)
			var cire := Color(0.42, 0.25, 0.09, 0.9)
			filets.draw_circle(c, 23, cire, true, -1.0, true)
			filets.draw_arc(c, 18, 0, TAU, 40, Color(0.75, 0.55, 0.28), 1.5, true)
			var clair := Color(0.82, 0.62, 0.33)
			filets.draw_line(c + Vector2(0, -9), c + Vector2(0, 11), clair, 2.5, true)
			filets.draw_line(c + Vector2(-6, -5), c + Vector2(6, -5), clair, 2.5, true)
			filets.draw_arc(c + Vector2(0, 2), 9, 0.15, PI - 0.15, 16, clair, 2.5, true)
			filets.draw_arc(c + Vector2(0, -11), 2.5, 0, TAU, 12, clair, 1.5, true))
		add_child(filets)
