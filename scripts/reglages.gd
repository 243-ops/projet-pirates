extends RefCounted
## Réglages du joueur (user://reglages.cfg, le même fichier que Qualite) : souris, son, fenêtre.
## Reglages.valeur("sensibilite") ; le panneau est dans scenes/ui/panneau_reglages.gd.

const Manette = preload("res://scripts/manette.gd")
const FICHIER := "user://reglages.cfg"
const DEFAUTS := {"sensibilite": 1.0, "inverser_y": false, "volume": 0.8, "volume_musique": 0.7,
	"plein_ecran": false, "vibrations": true, "secousses": true, "noms_boutons": 0,
	"fluidite_auto": true, "images_par_seconde": false,
	"ecran_calme": true, "taille_barres": 1.0}
static var _valeurs := {}


static func valeur(nom: String) -> Variant:
	if _valeurs.is_empty():
		var f := ConfigFile.new()
		f.load(FICHIER)
		for cle in DEFAUTS:
			var v = f.get_value("jeu", cle, DEFAUTS[cle])
			_valeurs[cle] = v if typeof(v) == typeof(DEFAUTS[cle]) else DEFAUTS[cle]
	return _valeurs[nom]


static func definir(nom: String, v: Variant) -> void:
	valeur(nom)
	_valeurs[nom] = v
	var f := ConfigFile.new()
	f.load(FICHIER)
	f.set_value("jeu", nom, v)
	f.save(FICHIER)
	appliquer()


## Volume général, volume de la musique (bus « Musique ») et plein écran.
static func appliquer() -> void:
	var manette := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameState/Manette")
	if manette and Manette.famille_voulue != valeur("noms_boutons"):
		manette.choisir_noms(valeur("noms_boutons"))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(valeur("volume"), 0.0001)))
	var bus := bus_musique()
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(valeur("volume_musique"), 0.0001) / DEFAUTS["volume_musique"]))
	if DisplayServer.get_name() != "headless":
		var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if plein != valeur("plein_ecran"):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if valeur("plein_ecran") else DisplayServer.WINDOW_MODE_WINDOWED)


static func bus_musique() -> int:
	var i := AudioServer.get_bus_index("Musique")
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, "Musique")
	return i


## Mouvement de caméra (x, y) demandé par le stick droit, en radians pour cette image.
static func stick(delta: float) -> Vector2:
	var s := Vector2(Manette.axe(JOY_AXIS_RIGHT_X), Manette.axe(JOY_AXIS_RIGHT_Y))
	var force := s.length()
	if force < 0.18:
		return Vector2.ZERO
	s = s / force * pow(minf((force - 0.18) / 0.82, 1.0), 1.6)
	return Vector2(s.x, s.y * (-1.0 if valeur("inverser_y") else 1.0)) * 3.2 * valeur("sensibilite") * delta


## Mouvement de souris, corrigé par la sensibilité et l'inversion.
static func souris(relatif: Vector2) -> Vector2:
	return Vector2(relatif.x, relatif.y * (-1.0 if valeur("inverser_y") else 1.0)) * valeur("sensibilite")


static func vibrer(force: float, duree := 0.15) -> void:
	if valeur("vibrations") and Manette.active:
		Input.start_joy_vibration(Manette.appareil, force * 0.6, force, duree)
