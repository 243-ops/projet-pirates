extends CanvasLayer
## Garde le jeu fluide : si la carte graphique ne suit pas pendant plusieurs secondes, on enlève un effet
## coûteux à la fois (jamais dans l'autre sens pendant la partie : chaque changement fige une image).
## Réglages « fluidite_auto » et « images_par_seconde » (petit compteur en bas à gauche).

const Reglages = preload("res://scripts/reglages.gd")
const Qualite = preload("res://scripts/qualite.gd")
const DUREE_MESURE := 4.0
const IMAGES_VOULUES := 50.0
## Secondes de jeu avant la première mesure : au début, la carte graphique finit encore de tout préparer.
const REPIT := 20.0

var _temps := 0.0
var _repit := REPIT
var _images := 0
var _mauvaises := 0
var _pire := 0.0
var _compteur: Label


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_compteur = Label.new()
	_compteur.add_theme_font_size_override("font_size", 15)
	_compteur.add_theme_color_override("font_color", Color(0.8, 1.0, 0.7))
	_compteur.add_theme_constant_override("outline_size", 5)
	_compteur.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_compteur.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_compteur.position += Vector2(8, -26)
	add_child(_compteur)


func _process(delta: float) -> void:
	_compteur.visible = Reglages.valeur("images_par_seconde")
	# Fenêtre cachée ou jeu en pause : la mesure ne veut rien dire.
	if get_tree().paused or not get_window().has_focus():
		_temps = 0.0
		_images = 0
		return
	# Écran titre, création du pirate, arrivée en jeu : ce n'est pas encore le moment de juger.
	var joueur := get_tree().get_first_node_in_group("joueur")
	if joueur == null or not joueur.can_process():
		_repit = REPIT
	_repit -= delta
	if _repit > 0.0:
		return
	_temps += delta / maxf(Engine.time_scale, 0.01)
	_images += 1
	_pire = maxf(_pire, delta / maxf(Engine.time_scale, 0.01))
	if _temps < DUREE_MESURE:
		return
	var moyenne := _images / _temps
	_compteur.text = "%d images/s   pire image : %d ms   allègement %d" % [roundi(moyenne), roundi(_pire * 1000.0), Qualite.allegement]
	noter(moyenne)
	_temps = 0.0
	_images = 0
	_pire = 0.0


## Deux mesures trop lentes de suite = un effet de moins.
func noter(moyenne: float) -> void:
	_mauvaises = _mauvaises + 1 if moyenne < IMAGES_VOULUES else 0
	if _mauvaises >= 2 and Reglages.valeur("fluidite_auto") and Qualite.allegement < Qualite.ALLEGEMENT_MAX:
		_mauvaises = 0
		Qualite.alleger(get_tree().current_scene)
