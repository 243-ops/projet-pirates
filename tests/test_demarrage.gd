extends SceneTree
## Le vrai lancement du jeu, comme un double-clic : chargement, écran titre, création, partie, puis nouvelle partie et sauvegarde reprise.
## godot --headless --fixed-fps 60 --path . -s res://tests/test_demarrage.gd
var ok := 0
var rates := 0
var G: Node

func v(nom: String, vrai: bool, detail = ""):
	if vrai: ok += 1
	else:
		rates += 1
		print("RATÉ : ", nom, " ", detail)

func _init():
	create_timer(170.0, true, false, true).timeout.connect(quit.bind(3))
	essais.call_deferred()

func images(n: int):
	for i in n: await process_frame

## Attend que le monde soit bâti et que le premier écran soit là ; rend la plus longue attente entre deux images (ms).
func batir() -> int:
	var pire := 0
	var t := Time.get_ticks_msec()
	for i in 2000:
		await process_frame
		pire = maxi(pire, Time.get_ticks_msec() - t)
		t = Time.get_ticks_msec()
		if root.get_node_or_null("Chargement") == null and premier_ecran(): break
	return pire

func premier_ecran() -> CanvasLayer:
	if current_scene == null: return null
	for n in current_scene.get_children():
		if n is CanvasLayer and n.has_signal("termine"): return n
	return null

## Un vrai clic de souris au milieu du bouton, comme un joueur ; faux si le bouton n'existe pas ou s'il est caché par autre chose.
func cliquer(texte: String) -> bool:
	var ecran := premier_ecran()
	if ecran == null: return false
	for b in ecran.find_children("*", "Button", true, false):
		if not b.text.begins_with(texte) or not b.is_visible_in_tree(): continue
		var p: Vector2 = root.get_screen_transform() * (b.get_global_transform_with_canvas() * (b.size * 0.5))
		var recu := [false]
		b.pressed.connect(func(): recu[0] = true)
		for appui in [null, true, false]:
			var e: InputEventMouse = InputEventMouseMotion.new() if appui == null else InputEventMouseButton.new()
			e.position = p
			e.global_position = p
			if appui != null:
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = appui
			Input.parse_input_event(e)
			await images(2)
		return recu[0]
	return false

func joueur() -> Node: return get_first_node_in_group("joueur")

func passer_les_ecrans():
	for i in 4:
		var e := premier_ecran()
		if e == null: break
		e.emit_signal("termine")
		if is_instance_valid(e): e.queue_free()
		await images(5)

func essais():
	await images(2)
	G = root.get_node("GameState")
	var fichier: String = G.FICHIER_SAUVEGARDE
	if FileAccess.file_exists(fichier): DirAccess.remove_absolute(ProjectSettings.globalize_path(fichier))
	G.titre_vu = false
	var depart: String = ProjectSettings.get_setting("application/run/main_scene")
	v("le jeu s'ouvre sur l'écran de chargement", depart == "res://scenes/chargement.tscn", depart)
	var t := Time.get_ticks_msec()
	# Comme si le lancement précédent s'était bloqué : les graphismes doivent passer en Légers.
	var demarrage: GDScript = load("res://scripts/demarrage.gd")
	var qualite: GDScript = load("res://scripts/qualite.gd")
	var reglage: int = qualite.niveau
	FileAccess.open(demarrage.TEMOIN, FileAccess.WRITE).store_string("essai")
	change_scene_to_file(depart)
	await images(3)
	v("après un blocage, graphismes légers", qualite.niveau == 0, qualite.niveau)
	v("la barre se montre tout de suite", root.get_node_or_null("Chargement") != null and Time.get_ticks_msec() - t < 3000, Time.get_ticks_msec() - t)
	var pire := await batir()
	print("plus longue attente entre deux images : ", pire, " ms")
	v("la fenêtre n'est jamais figée longtemps", pire < 15000, pire)
	v("le voile de chargement a disparu", root.get_node_or_null("Chargement") == null)
	v("le monde est la scène du jeu", current_scene != null and current_scene.name == &"Main")
	var iles: Dictionary = load("res://scripts/iles.gd").ILES
	var attendues: Array = iles.keys().filter(func(id): return iles[id]["theme"] != "" and not iles[id].has("cachee"))
	v("toutes les îles sont bâties", attendues.all(func(id): return current_scene.has_node("Ile_" + id)))
	var ordre: Array = (load("res://scenes/main.tscn") as PackedScene).instantiate().get_children().map(func(n): return n.name)
	v("les morceaux gardent leur ordre", current_scene.get_children().slice(0, ordre.size()).map(func(n): return n.name) == ordre)
	v("les morceaux appartiennent au monde", current_scene.get_node("Caisses/Caisse1").owner == current_scene)
	v("le pirate attend derrière l'écran titre", not joueur().can_process() and not current_scene.get_node("HUD").visible)
	v("vrai clic : Prendre le large", await cliquer("Prendre le large"))
	for i in 300:
		await process_frame
		if premier_ecran() and premier_ecran().get("joueur"): break
	await images(20)
	for bouton in ["Femme", "Visage", "Allure", "Peuple", "Homme", "Prendre la mer"]:
		v("vrai clic : " + bouton, await cliquer(bouton))
	await images(30)
	v("la création se ferme après « Prendre la mer »", premier_ecran() == null)
	v("le témoin de lancement est effacé", not FileAccess.file_exists(demarrage.TEMOIN))
	qualite.choisir(reglage if reglage >= 0 else 1)
	v("le pirate et l'interface se réveillent", joueur().can_process() and current_scene.get_node("HUD").visible)
	v("le menu pause marche", current_scene.get_node("MenuPause").process_mode == Node.PROCESS_MODE_ALWAYS)
	v("la caméra est celle du pirate", root.get_camera_3d() == joueur().camera)
	await images(60)
	v("le pirate tient debout sur l'île", joueur().global_position.y > 0.5, joueur().global_position)
	G.ajouter_or(321)
	var or_avant: int = G.pieces_or
	G.sauvegarder(true)

	# Fermer puis relancer le jeu.
	G.pieces_or = 0
	G.titre_vu = false
	change_scene_to_file(depart)
	await images(3)
	await batir()
	v("la partie sauvée est reprise", G.pieces_or == or_avant, G.pieces_or)
	await passer_les_ecrans()
	v("on rejoue après la reprise", joueur().can_process())

	# Nouvelle partie depuis le menu.
	G.nouvelle_partie()
	await images(3)
	v("nouvelle partie : la barre revient", root.get_node_or_null("Chargement") != null)
	await batir()
	v("nouvelle partie : la création s'ouvre", premier_ecran() != null)
	await passer_les_ecrans()
	v("nouvelle partie : on joue", joueur().can_process() and G.pieces_or == 0, G.pieces_or)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fichier))
	print("%d vérifications réussies, %d ratées" % [ok, rates])
	quit(1 if rates else 0)
