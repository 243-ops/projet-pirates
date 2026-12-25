extends SceneTree
## Nage, bruits de pas, manette et réglages. godot --headless --path . -s res://tests/test_nage.gd
var ok := 0
var rates := 0

func v(nom: String, vrai: bool, detail = ""):
	if vrai: ok += 1
	else:
		rates += 1
		print("RATÉ : ", nom, " ", detail)

func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://reglages.cfg"))
	var gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 30: await physics_frame
	var j = get_first_node_in_group("joueur")
	v("au sec au départ", not j.nage)
	# Pas : on marche vers le sud, une empreinte ou un son par foulée.
	Input.action_press("avancer")
	for i in 60: await physics_frame
	Input.action_release("avancer")
	v("sol reconnu", j._sol_sous_les_pieds() in ["sable", "herbe", "bois", "pierre"], j._sol_sous_les_pieds())
	# À l'eau, au large de la plage est.
	j.global_position = Vector3(74, 1, 0); j.velocity = Vector3.ZERO
	for i in 60: await physics_frame
	v("nage", j.nage and j.global_position.y > -2.2, j.global_position)
	var g0: float = j.garde
	for i in 60: await physics_frame
	v("le souffle baisse", j.garde < g0, [g0, j.garde])
	v("pas de coup en nageant", (func(): j.attaquer_arme(); return j.temps_coup == 0.0).call())
	# Retour à la rive : on nage vers le centre de l'île.
	j.garde = j.garde_max()
	j.pivot.rotation.y = PI / 2.0
	Input.action_press("avancer")
	var n := 0
	while (j.nage or j.global_position.y < 0.3) and n < 700:
		n += 1; await physics_frame
	Input.action_release("avancer")
	v("sort de l'eau à pied", not j.nage and j.global_position.x < 68 and j.global_position.x > 40, [n, j.global_position])
	for i in 20: await physics_frame
	v("debout au sec", absf(j.corps.rotation.x) < 0.01 and j.corps.position.y == 0.0)
	# À bout de souffle : ramené à la plage.
	j.global_position = Vector3(110, -0.5, 0); j.velocity = Vector3.ZERO
	for i in 30: await physics_frame
	j.garde = 0.5
	for i in 30: await physics_frame
	v("ramené à la plage", j.global_position.distance_to(j.point_de_reapparition) < 4.0 and not j.nage, j.global_position)
	# Manette.
	for a in ["sauter", "roulade", "attaque_arme", "interagir", "pouvoir", "defendre", "avancer", "pause"]:
		v("manette " + a, InputMap.action_get_events(a).any(func(e): return e is InputEventJoypadButton or e is InputEventJoypadMotion))
	# Réglages.
	var R = load("res://scripts/reglages.gd")
	R.definir("sensibilite", 2.0); R.definir("inverser_y", true); R.definir("volume", 0.5)
	v("sensibilité et inversion", R.souris(Vector2(1, 1)) == Vector2(2, -2))
	v("volume", absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.1)
	var f := ConfigFile.new(); f.load("user://reglages.cfg")
	v("réglages gardés", f.get_value("jeu", "sensibilite") == 2.0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://reglages.cfg"))
	print("Nage et confort : %d ok, %d ratés" % [ok, rates])
	quit(rates)
