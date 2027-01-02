extends SceneTree
## Photographie une île d'en haut pour le fond de la mini-carte (à refaire quand son décor change beaucoup) :
##   godot --path . --rendering-driver vulkan -s res://outils/photographier_iles.gd -- mycelia
## L'image va dans assets/textures/vues_iles/<id>.webp (puis lancer --import).

const COTE := 1536
## Ce que chaque île faite à la main garde de la scène principale.
const GARDER := {
	"depart": ["Ile", "Village", "Quartier", "Palais", "Entrainement", "Decor", "ChantierNaval"],
	"recif": ["IleRecif"], "ilot": ["Ilot"]}


func _initialize() -> void:
	await process_frame
	var id: String = OS.get_cmdline_user_args()[0]
	RenderingServer.render_loop_enabled = false
	root.get_node("GameState").titre_vu = true
	var Iles: GDScript = load("res://scripts/iles.gd")
	var f: Dictionary = Iles.ILES[id]
	var centre := Vector3(f["position"].x, 0.0, f["position"].y)
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	scene.set_script(null)
	for n in scene.get_children():
		if not String(n.name) in GARDER.get(id, []):
			scene.remove_child(n)
			n.free()
	if not GARDER.has(id):
		var ile := Node3D.new()
		ile.set_script(load("res://scripts/ile_thematique.gd"))
		ile.name = "Ile_" + id
		ile.id = id
		ile.position = centre
		scene.add_child(ile)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-58, 35, 0)
	soleil.light_color = Color(1.0, 0.96, 0.88)
	soleil.light_energy = 1.1
	scene.add_child(soleil)
	root.add_child(scene)
	current_scene = scene
	for i in 50:
		await process_frame
	root.disable_3d = true
	var demi: float = f["rayon"] + 22.0
	var vue := SubViewport.new()
	vue.size = Vector2i(COTE, COTE)
	vue.transparent_bg = true
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = demi * 2.0
	camera.near = 1.0
	camera.far = 121.2
	var ambiance := Environment.new()
	ambiance.background_mode = Environment.BG_COLOR
	ambiance.background_color = Color(0, 0, 0, 0)
	ambiance.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiance.ambient_light_color = Color(0.95, 0.95, 1.0)
	ambiance.ambient_light_energy = 0.55
	camera.environment = ambiance
	vue.add_child(camera)
	root.add_child(vue)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	camera.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), centre + Vector3(0, 120, 0))
	camera.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := vue.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	# Même clarté pour toutes les îles : réglée sur ce qui n'est pas transparent.
	var clarte := 0.0
	var poids := 0.0
	for x in range(0, 512, 4):
		for y in range(0, 512, 4):
			var c := image.get_pixel(x, y)
			clarte += c.get_luminance() * c.a
			poids += c.a
	var eclat := clampf(0.42 / maxf(clarte / maxf(poids, 1.0), 0.02), 0.6, 4.0)
	for x in 512:
		for y in 512:
			var c := image.get_pixel(x, y)
			image.set_pixel(x, y, Color(minf(c.r * eclat, 1.0), minf(c.g * eclat, 1.0), minf(c.b * eclat, 1.0), c.a))
	image.save_webp("res://assets/textures/vues_iles/%s.webp" % id, true, 0.9)
	print("photo de ", id, " éclat ", eclat)
	quit()
