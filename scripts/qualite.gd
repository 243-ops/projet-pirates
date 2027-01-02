extends RefCounted
## Niveau de détail des graphismes, à choisir selon l'ordinateur (écran titre et menu pause).
## Le choix est gardé dans user://reglages.cfg, à part de la partie sauvegardée.

const NOMS := ["Légers", "Moyens", "Élevés"]
const FICHIER := "user://reglages.cfg"
static var niveau := -1
## Effets enlevés tout seuls par scripts/fluidite.gd quand l'ordinateur peine (0 = aucun).
const ALLEGEMENT_MAX := 5
static var allegement := 0


static func lire() -> void:
	if niveau >= 0:
		return
	var f := ConfigFile.new()
	f.load(FICHIER)
	# Premier lancement : carte graphique dédiée = Moyens, intégrée = Légers. Les Élevés se choisissent dans les réglages.
	var dediee := RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	niveau = clampi(int(f.get_value("graphismes", "niveau", 1 if dediee else 0)), 0, 2)


static func suivant(scene: Node) -> void:
	lire()
	choisir((niveau + 2) % 3)
	appliquer(scene)


## Change le niveau et le garde pour les prochaines parties.
static func choisir(n: int) -> void:
	niveau = n
	allegement = 0
	var f := ConfigFile.new()
	f.load(FICHIER)
	f.set_value("graphismes", "niveau", niveau)
	f.save(FICHIER)


static func alleger(scene: Node) -> void:
	allegement = mini(allegement + 1, ALLEGEMENT_MAX)
	appliquer(scene)


static func texte() -> String:
	lire()
	return "Graphismes : %s" % NOMS[niveau]


static func appliquer(scene: Node) -> void:
	lire()
	var env: Environment = scene.get_node("WorldEnvironment").environment
	env.ssao_enabled = niveau >= 2 and allegement < 4
	env.glow_enabled = niveau >= 1
	# Lumière qui rebondit d'un objet à l'autre et rayons du soleil dans l'air.
	env.ssil_enabled = niveau >= 2 and allegement < 1
	env.volumetric_fog_enabled = niveau >= 2 and allegement < 2
	var soleil: DirectionalLight3D = scene.get_node("Soleil")
	soleil.directional_shadow_max_distance = [50.0, 100.0, 160.0][niveau]
	soleil.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][niveau]
	var vue := scene.get_viewport()
	# Bords lissés : ne jamais y toucher pendant l'allègement, tout ce qui est à l'écran serait à refaire et le jeu se figerait. Seuls les graphismes légers calculent moins de points, puis les reconstruisent (FSR).
	vue.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][niveau]
	vue.screen_space_aa = [Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_SMAA][niveau]
	var echelle: float = [0.77, 1.0, 1.0][niveau]
	if allegement >= 3:
		echelle = minf(echelle, [0.85, 0.75, 0.67][allegement - 3])
	vue.scaling_3d_scale = echelle
	vue.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if echelle < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	# Ombres plus fines et aux bords doux.
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192 if allegement < 1 else 4096][niveau], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][niveau])
	scene.get_tree().call_group("herbe", "regler_densite", [0.3, 0.65, 1.0][niveau])
