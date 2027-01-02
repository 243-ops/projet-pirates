extends Node3D
## Premier écran du jeu : une image et une barre qui avance, pendant que le monde se bâtit morceau par morceau.
## Sans lui, la fenêtre reste noire et figée, et Windows annonce que le jeu « ne répond pas ».
## Ce script doit rester léger : rien de lourd en preload().

const Demarrage = preload("res://scripts/demarrage.gd")
const MONDE := "res://scenes/main.tscn"
## Millisecondes sans rien de neuf = tout est prêt ; au-delà de la patience, on continue quand même.
const CALME := 1200
const PATIENCE := 180000
const OR := Color(0.95, 0.8, 0.45)
## Ce que l'on lit pendant que chaque morceau de la scène principale se prépare (les autres gardent le texte d'avant).
const NOMS := {"Ocean": "La mer", "Ile": "L'Île du Départ", "Player": "Ton pirate", "Entrainement": "Le terrain de maître Gaspard",
	"IleRecif": "Le Récif des Mouettes", "NavireBandit": "Les navires bandits", "Village": "Le village", "Quartier": "La rue commerçante",
	"Ilot": "L'Îlot du Naufragé", "Palais": "Le palais", "HUD": "La boussole et les cartes"}
## Immobiles tant que le monde n'est pas prêt (main.gd `_ecran_titre()` les réveille en quittant le premier écran).
const EN_ATTENTE := ["Player", "HUD", "MenuPause"]

var _voile: CanvasLayer
var _barre: ColorRect
var _detail: Label
var _fait := 0
var _total := 1


func _ready() -> void:
	Demarrage.commencer()
	_dessiner()
	_charger.call_deferred()


## Aucune touche ne doit atteindre un monde à moitié bâti.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _dessiner() -> void:
	_voile = CanvasLayer.new()
	_voile.layer = 120
	add_child(_voile)
	var fond := ColorRect.new()
	fond.color = Color(0.03, 0.035, 0.05)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_voile.add_child(fond)
	# Le nom du jeu, exactement comme sur l'écran titre : ses lettres sont ainsi prêtes avant que la mémoire graphique se remplisse.
	var nom_du_jeu := Label.new()
	nom_du_jeu.text = "Projet Pirates"
	nom_du_jeu.add_theme_font_override("font", load("res://assets/polices/titre.ttf"))
	nom_du_jeu.add_theme_font_size_override("font_size", 92)
	nom_du_jeu.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	nom_du_jeu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nom_du_jeu.offset_bottom = -260
	nom_du_jeu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom_du_jeu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fond.add_child(nom_du_jeu)
	var titre := Label.new()
	titre.text = "On hisse les voiles…"
	titre.add_theme_font_override("font", load("res://assets/polices/titre.ttf"))
	titre.add_theme_font_size_override("font_size", 40)
	titre.add_theme_color_override("font_color", OR)
	titre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fond.add_child(titre)
	var rail := ColorRect.new()
	rail.color = Color(OR, 0.16)
	rail.set_anchors_preset(Control.PRESET_CENTER)
	rail.position = Vector2(-210, 52)
	rail.size = Vector2(420, 5)
	fond.add_child(rail)
	_barre = ColorRect.new()
	_barre.color = OR
	_barre.size = Vector2(0, 5)
	rail.add_child(_barre)
	_detail = Label.new()
	_detail.add_theme_font_size_override("font_size", 17)
	_detail.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	_detail.set_anchors_preset(Control.PRESET_CENTER)
	_detail.position = Vector2(-210, 68)
	_detail.size = Vector2(420, 26)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.text = "Le premier lancement est le plus long."
	fond.add_child(_detail)


func _avancer(nom := "") -> void:
	_fait += 1
	_barre.size.x = 420.0 * minf(float(_fait) / _total, 1.0)
	if nom != "":
		_detail.text = nom


## Deux images, pour que la barre se voie bouger avant le travail suivant.
func _souffler() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## La carte graphique prépare les décors en arrière-plan : on attend qu'elle ait fini, avec un compteur qui bouge,
## plutôt que de laisser l'écran suivant se figer.
func _attendre_la_carte_graphique() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var debut := Time.get_ticks_msec()
	var vus := -1
	var calme := debut
	while Time.get_ticks_msec() - calme < CALME and Time.get_ticks_msec() - debut < PATIENCE:
		var prets := Demarrage.effets_prets()
		if prets != vus:
			vus = prets
			calme = Time.get_ticks_msec()
			_detail.text = "Ta carte graphique prépare les décors : %d" % prets
		await get_tree().process_frame


func _charger() -> void:
	await _souffler()
	var pieces := ResourceLoader.get_dependencies(MONDE)
	var iles: Dictionary = load("res://scripts/iles.gd").ILES
	_total = pieces.size() + 26 + iles.size()
	var gardees: Array[Resource] = []
	for piece in pieces:
		var chemin := piece.get_slice("::", piece.get_slice_count("::") - 1)
		gardees.append(load(chemin))
		_avancer()
		await get_tree().process_frame
	var monde: Node = (load(MONDE) as PackedScene).instantiate()
	var morceaux := monde.get_children()
	_total = _fait + morceaux.size() + iles.size() + 2
	var a_nous := monde.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.owner == monde)
	for n: Node in a_nous:
		n.owner = null
	for m in morceaux:
		monde.remove_child(m)
	monde.par_etapes = true
	get_tree().root.add_child(monde)
	get_tree().current_scene = monde
	# Pendant les travaux, on regarde le ciel : la carte graphique prépare chaque objet avec les bons réglages, sans rien dessiner de lourd.
	var ciel := Camera3D.new()
	ciel.far = 50.0
	ciel.position = Vector3(0, 900, 0)
	ciel.rotation_degrees.x = 90.0
	add_child(ciel)
	ciel.make_current()
	for m in morceaux:
		_avancer(NOMS.get(String(m.name), ""))
		await _souffler()
		monde.add_child(m)
		if m.name in EN_ATTENTE:
			m.process_mode = Node.PROCESS_MODE_DISABLED
		if m.name == &"HUD":
			m.hide()
		if m.name == &"CycleJour":
			load("res://scripts/qualite.gd").appliquer(monde)
		ciel.make_current()
	for n: Node in a_nous:
		if is_instance_valid(n) and monde.is_ancestor_of(n):
			n.owner = monde
	monde.etape.connect(_avancer)
	await monde.construire()
	Demarrage.noter("monde bâti")
	_avancer()
	await _attendre_la_carte_graphique()
	Demarrage.noter("décors prêts")
	# Le voile de scripts/prechauffe.gd ou l'écran suivant prend le relais dessous.
	await _souffler()
	queue_free()
