extends SceneTree
## Photographie chaque ouvrage, voisin, action et découverte du règne pour les cartes de la table du royaume :
## assets/textures/regne/<royaume>/<id>.webp. À relancer quand un ouvrage change, puis `--import` :
##   xvfb-run -a godot --rendering-driver vulkan --path . -s res://outils/photographier_ouvrages.gd -- orvelane [ids…]

const TAILLE := Vector2i(480, 320)
## Petites natures mortes : [objet scanné, x, y, z, angle, échelle, variante] ; camera = [recul, hauteur, cible y].
## Un royaume qui a sa propre table IMAGES (scripts/regnes/valcendre.gd) ne refait que les siennes ; celles-ci servent à Orvelane et aux cartes communes.
const MORTES := {
	"action_ambassade": [["treasure_chest", 0, 0, 0, 0.5, 1.0, 0], ["brass_vase_01", -0.75, 0, 0.25, 0, 1.2, 0], ["jug_01", 0.72, 0, 0.3, 0, 1.3, 0]],
	"action_savants": [["book_encyclopedia_set_01", -0.1, 0, 0, 0.3, 1.5, 0], ["brass_candleholders", 0.42, 0, -0.1, 0, 1.2, 0], ["seadogs_compass", 0.25, 0, 0.3, 0.4, 1.6, 0]],
	"action_alliance": [["brass_goblets", 0.0, 0, 0.1, 0.3, 1.5, 0], ["wine_bottles_01", -0.35, 0, -0.1, 0, 1.0, 0], ["wicker_basket_02", 0.5, 0, -0.1, 0.6, 0.8, 0]],
	"action_espions": [["brass_pot_01", 0.0, 0, 0.0, 0.3, 1.2, 0], ["wooden_cutting_board", -0.45, 0, 0.1, 0.5, 1.0, 0], ["wooden_lantern_01", 0.5, 0, -0.1, 0, 1.0, 0]],
	"action_defi": [["kite_shield", 0, 0.5, -0.3, 0.0, 1.0, 0], ["lion_head", 0.75, 0, 0.1, -0.5, 1.0, 0]],
	"action_treve": [["treasure_chest", 0.0, 0, 0.0, -0.4, 1.0, 0], ["mantel_clock_01", 0.95, 0, 0.2, -0.3, 1.0, 0]],
	"action_papiers": [["book_encyclopedia_set_01", 0.0, 0, 0.0, -0.4, 1.5, 0], ["wooden_lantern_01", 0.45, 0, 0.2, -0.3, 1.0, 0], ["wooden_candlestick", -0.45, 0, 0.1, 0.0, 1.0, 0]],
	"sel": [["wooden_barrels_01", 0, 0, 0, 0.4, 0.8, 0], ["wicker_basket_01", 0.9, 0, 0.5, 0, 1.2, 0]],
	"maree": [["seadogs_compass", 0, 0, 0.1, 0.5, 2.4, 0], ["brass_candleholders", -0.5, 0, -0.2, 0, 1.0, 0], ["book_encyclopedia_set_01", 0.55, 0, -0.2, 0, 1.0, 0]],
	"veillees": [["round_wooden_table_01", 0, 0, 0, 0.0, 1.0, 0], ["wooden_lantern_01", 0, 0.75, 0, 0, 1.0, 0], ["wooden_stool_01", 0.95, 0, 0.5, 0, 1.0, 0], ["wooden_stool_01", -0.95, 0, 0.4, 0, 1.0, 0]],
	"doleances": [["book_encyclopedia_set_01", 0.1, 0, 0, 0.9, 1.6, 0], ["ceramic_pot", -0.5, 0, 0, 0, 1.0, 0]],
	"vrai_registre": [["book_encyclopedia_set_01", 0, 0, 0.1, -0.2, 1.8, 0], ["wooden_candlestick", 0.5, 0, 0, 0.0, 1.2, 0], ["brass_candleholders", -0.55, 0, 0, 0, 1.2, 0]]}

var _scene: Node3D
var _camera: Camera3D
var _vue: SubViewport
var _mer: MeshInstance3D


func _initialize() -> void:
	_tout()


func _tout() -> void:
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	# La statue porte une belle tenue pour sa photo.
	var gs := root.get_node("GameState")
	gs.equipes = {"tete": "tete_3", "torse": "torse_3", "jambes": "jambes_3", "pieds": "pieds_3", "cape": "cape_3", "arme": "arme_3"}
	var pays: String = args[0]
	var voulus := args.slice(1)
	var R: GDScript = load("res://scripts/regnes/%s.gd" % pays)
	var dossier := "res://assets/textures/regne/%s/" % pays
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dossier))
	_plateau()
	for l: String in R.LIEUX:
		for o: Dictionary in R.LIEUX[l]["ouvrages"]:
			if voulus.is_empty() or o["id"] in voulus:
				await _photo(_ouvrage(o["pose"]), dossier + o["id"] + ".webp", o["rayon"])
	if "IMAGES" in R.get_script_constant_map():
		for id: String in R.IMAGES:
			if voulus.is_empty() or id in voulus:
				var i: Array = R.IMAGES[id]
				match i[0]:
					"navire": await _photo(load("res://scripts/navire.gd").construire(i[1]), dossier + id + ".webp", -1.0)
					"ouvrage": await _photo(_ouvrage(i[1]), dossier + id + ".webp", i[2])
					"morte": await _photo(_morte(i[1]), dossier + id + ".webp", 0.0)
		quit()
		return
	for id: String in MORTES:
		if voulus.is_empty() or id in voulus:
			await _photo(_morte(MORTES[id]), dossier + id + ".webp", 0.0)
	for v: Array in [["voisin_escale", "brick"], ["voisin_givre", "sloop"], ["voisin_braise", "fregate"], ["voisin_amiraute", "vaisseau"], ["action_route", "brick"], ["pavillons", "fregate"]]:
		if voulus.is_empty() or v[0] in voulus:
			await _photo(load("res://scripts/navire.gd").construire(v[1]), dossier + v[0] + ".webp", -1.0)
	for c: Array in [["assolement", [["bottes", 0, 0, 20, {"nombre": 3}], ["bottes", 4.4, -2, -30, {"nombre": 2}]], 5.0], ["route_pavee", [["cercle", 0, 0, 15, {}]], 5.0], ["chantepierre", [["carriere", 0, 0, -20, {}]], 6.0]]:
		if voulus.is_empty() or c[0] in voulus:
			await _photo(_ouvrage(c[1]), dossier + c[0] + ".webp", c[2])
	quit()


func _plateau() -> void:
	_vue = SubViewport.new()
	_vue.size = TAILLE * 2
	_vue.own_world_3d = true
	_vue.msaa_3d = Viewport.MSAA_4X
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(_vue)
	_scene = Node3D.new()
	_vue.add_child(_scene)
	var monde := WorldEnvironment.new()
	var e := Environment.new()
	var ciel := ProceduralSkyMaterial.new()
	ciel.sky_top_color = Color(0.2, 0.36, 0.55)
	ciel.sky_horizon_color = Color(0.86, 0.72, 0.52)
	ciel.ground_horizon_color = Color(0.6, 0.55, 0.42)
	ciel.ground_bottom_color = Color(0.2, 0.2, 0.14)
	e.sky = Sky.new()
	e.sky.sky_material = ciel
	e.background_mode = Environment.BG_SKY
	e.ambient_light_energy = 1.5
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	e.glow_enabled = true
	monde.environment = e
	_scene.add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-34, -42, 0)
	soleil.light_color = Color(1.0, 0.86, 0.66)
	soleil.light_energy = 2.8
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 90.0
	_scene.add_child(soleil)
	var sol := MeshInstance3D.new()
	sol.name = "Sol"
	sol.mesh = PlaneMesh.new()
	sol.mesh.size = Vector2(400, 400)
	sol.mesh.material = StandardMaterial3D.new()
	sol.mesh.material.albedo_color = Color(0.2, 0.27, 0.09)
	sol.mesh.material.roughness = 1.0
	_scene.add_child(sol)
	_mer = sol.duplicate()
	_mer.mesh = sol.mesh.duplicate()
	_mer.mesh.material = StandardMaterial3D.new()
	_mer.mesh.material.albedo_color = Color(0.03, 0.17, 0.21)
	_mer.mesh.material.roughness = 0.12
	var bruit := NoiseTexture2D.new()
	bruit.as_normal_map = true
	bruit.seamless = true
	bruit.noise = FastNoiseLite.new()
	_mer.mesh.material.normal_enabled = true
	_mer.mesh.material.normal_texture = bruit
	_mer.mesh.material.normal_scale = 0.35
	_mer.mesh.material.uv1_scale = Vector3.ONE * 60.0
	_scene.add_child(_mer)
	_camera = Camera3D.new()
	_camera.fov = 32.0
	_vue.add_child(_camera)


func _ouvrage(pose: Array) -> Node3D:
	return load("res://scripts/chantier_regne.gd").assembler(pose, null, OS.get_cmdline_user_args()[0])


func _morte(liste: Array) -> Node3D:
	var n := Node3D.new()
	var nature: GDScript = load("res://scripts/nature.gd")
	for o: Array in liste:
		nature.poser(n, o[0], Vector3(o[1], o[2], o[3]), o[4], o[5], o[6])
	return n


func _boite(n: Node3D) -> AABB:
	var b := AABB()
	for m: Node in n.find_children("*", "VisualInstance3D", true, false):
		if m is Light3D or not m.is_visible_in_tree():
			continue
		var c: AABB = m.global_transform * (m as VisualInstance3D).get_aabb()
		if c.size.length() > 90.0:
			continue
		b = c if b.size == Vector3.ZERO else b.merge(c)
	b.end.y = maxf(b.end.y, 0.3)
	if b.position.y < 0.0:
		b.size.y += b.position.y
		b.position.y = 0.0
	return b


func _photo(sujet: Node3D, fichier: String, rayon: float) -> void:
	_scene.add_child(sujet)
	for i in 4:
		await process_frame
	var bois: bool = rayon == 0.0
	var sol: MeshInstance3D = _scene.get_node("Sol")
	sol.mesh.material = load("res://scripts/batisses_royaume.gd")._charpente(Color(0.34, 0.25, 0.18)) if bois else sol.get_meta("herbe", sol.mesh.material)
	if not sol.has_meta("herbe") and not bois:
		sol.set_meta("herbe", sol.mesh.material)
	var mer: bool = rayon < 0.0
	sol.visible = not mer
	_mer.visible = mer
	var b := _boite(sujet)
	var c := b.get_center()
	var r := b.size.length() * 0.5
	var vers := (Vector3(0.62, 0.24, 0.86) if not mer else Vector3(0.9, 0.12, 0.5)).normalized()
	if bois:
		vers = Vector3(0.25, 0.5, 0.9).normalized()
	var haute := b.size.y > maxf(b.size.x, b.size.z) * 1.15
	_camera.position = c + vers * r * (2.9 if bois or haute else 2.55) * (1.15 if haute else 1.0)
	_camera.near = 0.05
	_camera.look_at(c)
	# Dessiner deux fois suffit : la première prépare les matières et les ombres.
	for i in 2:
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	var image := _vue.get_texture().get_image()
	image.resize(TAILLE.x, TAILLE.y, Image.INTERPOLATE_LANCZOS)
	image.save_webp(ProjectSettings.globalize_path(fichier), true, 0.86)
	printerr("fait ", fichier.get_file())
	sujet.free()
