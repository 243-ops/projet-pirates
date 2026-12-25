extends RefCounted
## Niveau de détail des graphismes, à choisir selon l'ordinateur (écran titre et menu pause).
## Le choix est gardé dans user://reglages.cfg, à part de la partie sauvegardée.

const NOMS := ["Légers", "Moyens", "Élevés"]
const FICHIER := "user://reglages.cfg"
static var niveau := -1


static func lire() -> void:
	if niveau >= 0:
		return
	var f := ConfigFile.new()
	f.load(FICHIER)
	niveau = clampi(int(f.get_value("graphismes", "niveau", 2)), 0, 2)


static func suivant(scene: Node) -> void:
	lire()
	niveau = (niveau + 2) % 3
	var f := ConfigFile.new()
	f.load(FICHIER)
	f.set_value("graphismes", "niveau", niveau)
	f.save(FICHIER)
	appliquer(scene)


static func texte() -> String:
	lire()
	return "Graphismes : %s" % NOMS[niveau]


static func appliquer(scene: Node) -> void:
	lire()
	var env: Environment = scene.get_node("WorldEnvironment").environment
	env.ssao_enabled = niveau >= 2
	env.glow_enabled = niveau >= 1
	var soleil: DirectionalLight3D = scene.get_node("Soleil")
	soleil.directional_shadow_max_distance = [50.0, 100.0, 160.0][niveau]
	soleil.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][niveau]
	var vue := scene.get_viewport()
	vue.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][niveau]
	vue.scaling_3d_scale = [0.7, 0.9, 1.0][niveau]
	scene.get_tree().call_group("herbe", "regler_densite", [0.3, 0.65, 1.0][niveau])
