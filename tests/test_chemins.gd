extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --path . -s res://tests/test_chemins.gd
## Les bandits contournent les maisons au lieu de rester collés au mur.
var ok := 0
var rate := 0
func v(nom: String, vrai: bool, info = "") -> void:
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s: float) -> void:
	await create_timer(s, true, true).timeout
func pret(chemins, ile) -> bool:
	for i in 80:
		if chemins.regions.has(ile) and chemins.regions[ile].navigation_mesh and chemins.regions[ile].navigation_mesh.get_polygon_count() > 0:
			return true
		await t(0.25)
	return false
## Lâche un bandit d'un côté de « lieu », le joueur de l'autre ; renvoie le temps pour le rejoindre (-1 = jamais).
func course(m, j, lieu: Vector3, cote: Vector3, role: String, limite: float) -> float:
	j.global_position = lieu + cote + Vector3.UP * 0.3
	j.velocity = Vector3.ZERO
	var b = load("res://scenes/ennemis/bandit.tscn").instantiate()
	b.role = role; b.degats = 0; b.vie_max = 9999
	b.position = lieu - cote + Vector3.UP * 0.3
	m.add_child(b)
	await t(0.1)
	v("la maison cache le joueur au " + role, not b._voit(j))
	var duree := 0.0
	var portee: float = b.distance_attaque + 0.2
	while duree < limite:
		await t(0.1); duree += 0.1
		var d: Vector3 = j.global_position - b.global_position
		d.y = 0.0
		if d.length() < portee and b._vue_libre and b.temps_action > 0.0:
			b.queue_free(); return duree
	print("     bloque en ", b.global_position, " joueur ", j.global_position)
	b.queue_free()
	return -1.0
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	root.get_node("GameState").titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 10: await physics_frame
	var m = current_scene
	var j = get_first_node_in_group("joueur")
	var chemins = m.get_node("Chemins")
	v("ile du depart prete", await pret(chemins, m.get_node("Ile")))
	await t(0.3)
	# Une grande boutique fermée derrière et sur les côtés : la taverne, de part et d'autre du mur du fond.
	var maison: Node3D = m.get_node("Quartier/Taverne")
	var cote: Vector3 = maison.global_basis.x.normalized() * 6.5
	var sans := OS.get_cmdline_user_args().has("--sans-chemins")
	if sans: chemins.regions[m.get_node("Ile")].enabled = false
	await t(0.2)
	for role in ["bretteur", "tireur"]:
		var d: float = await course(m, j, maison.to_global(Vector3(0, 0, -1.0)), cote, role, 14.0)
		v(role + " contourne la maison", d > 0.0, d)
	# Dans la taverne : il doit trouver la porte.
	var taverne: Node3D = m.get_node("Quartier/Taverne")
	j.global_position = taverne.to_global(Vector3(0, 0.4, 1.0))
	var b = load("res://scenes/ennemis/bandit.tscn").instantiate()
	b.degats = 0; b.position = taverne.to_global(Vector3(0, 0.4, -9.0)); m.add_child(b)
	var entre := false
	for i in 150:
		await t(0.1)
		if b._vue_libre and b.temps_action > 0.0: entre = true; break
	v("il entre par la porte de la taverne", entre, taverne.to_local(b.global_position))
	b.queue_free()
	# Une autre île se prépare quand on s'en approche.
	var recif = m.get_node("IleRecif")
	v("le recif attend son tour", not chemins.regions.has(recif))
	j.global_position = recif.global_position + Vector3(0, 8, 20)
	v("le recif se prepare", await pret(chemins, recif))
	print("BILAN CHEMINS %d ok, %d rates" % [ok, rate])
	quit(0 if rate == 0 else 1)
