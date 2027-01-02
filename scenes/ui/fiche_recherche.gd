extends Control
## La nouvelle fiche de recherche se déroule à l'écran quand la prime passe un palier, puis se range toute seule.
## Elle est aussi photographiée : `photo` sert aux panneaux des ports, et les anciennes restent dans `user://fiches/`.

const Renommee = preload("res://scripts/renommee.gd")
const Affiche = preload("res://scenes/ui/affiche.gd")
const DOSSIER := "user://fiches/"
const DUREE := 9.0

## La dernière fiche imprimée (null si aucune).
static var photo: ImageTexture

var vue := SubViewport.new()
var affiche: Control
var _cadre := Control.new()
var _image := TextureRect.new()
var _rouleau := Control.new()
var _attente: Array[String] = []
var _ouverte := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("fiche_recherche")
	vue.size = Vector2i(Affiche.TAILLE)
	vue.transparent_bg = true
	vue.disable_3d = false
	vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vue)
	_cadre.clip_contents = true
	_cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre.hide()
	add_child(_cadre)
	_image.texture = vue.get_texture()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre.add_child(_image)
	# Le bas encore enroulé descend avec le papier.
	_rouleau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rouleau.draw.connect(_dessiner_rouleau)
	_rouleau.hide()
	add_child(_rouleau)
	if not GameState.partie_chargee.is_connected(relire):
		GameState.partie_chargee.connect(relire)
	relire()


## Au chargement d'une partie : la fiche du rang actuel, si elle a déjà été imprimée.
static func relire() -> void:
	photo = lire(Renommee.rang())


static func lire(rang: int) -> ImageTexture:
	var chemin := DOSSIER + "%d.webp" % rang
	if rang == 0 or not FileAccess.file_exists(chemin):
		return null
	var image := Image.load_from_file(chemin)
	return ImageTexture.create_from_image(image) if image else null


func derouler(raison: String) -> void:
	_attente.append(raison)


func occupee() -> bool:
	return _ouverte or not _attente.is_empty()


func _process(_delta: float) -> void:
	if _ouverte or _attente.is_empty() or GameState.en_dialogue or not is_visible_in_tree():
		return
	_montrer(_attente.pop_back())
	_attente.clear()


func _montrer(raison: String) -> void:
	_ouverte = true
	if affiche == null:
		affiche = Affiche.new()
		vue.add_child(affiche)
	var avant := int(affiche.prime_affichee)
	affiche.remplir(raison)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var h := minf(size.y * 0.62, 600.0)
	var taille := Vector2(h * Affiche.TAILLE.x / Affiche.TAILLE.y, h)
	_image.size = taille
	# À gauche, sous la quête : la mini-carte et la barre d'actions restent lisibles.
	_cadre.position = Vector2(24.0, minf(150.0, size.y - h))
	_cadre.size = Vector2(taille.x, 0)
	_cadre.modulate.a = 1.0
	_cadre.show()
	_rouleau.show()
	_rouleau.modulate.a = 1.0
	Sons.jouer("coffre")
	var t := create_tween()
	t.tween_method(_ouvrir.bind(taille), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_rouleau, "modulate:a", 0.0, 0.2)
	t.tween_property(affiche, "prime_affichee", Renommee.prime(), 1.6).from(avant).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_callback(_photographier)
	t.tween_interval(DUREE - 3.4)
	t.tween_property(_cadre, "modulate:a", 0.0, 0.7)
	await t.finished
	_cadre.hide()
	_rouleau.hide()
	vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_ouverte = false


func _ouvrir(k: float, taille: Vector2) -> void:
	_cadre.size.y = taille.y * k
	_rouleau.position = _cadre.position + Vector2(-5, taille.y * k - 9)
	_rouleau.size = Vector2(taille.x + 10, lerpf(30.0, 9.0, k))
	_rouleau.queue_redraw()


func _dessiner_rouleau() -> void:
	var h := _rouleau.size.y
	for i in int(h):
		var u := i / h
		var ton := 0.35 + 0.65 * sin(u * PI)
		_rouleau.draw_rect(Rect2(0, i, _rouleau.size.x, 1.0), Color(0.86 * ton, 0.74 * ton, 0.54 * ton))


func _photographier() -> void:
	# Sans écran (tests), rien à photographier.
	if DisplayServer.get_name() == "headless":
		return
	var image := vue.get_texture().get_image()
	if image == null or image.is_empty():
		return
	photo = ImageTexture.create_from_image(image)
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	image.save_webp(DOSSIER + "%d.webp" % Renommee.rang(), true, 0.85)
