extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --path . -s res://tests/test_combat.gd
## Scénario sans écran : enchaînement, roulade, esquive parfaite, rôles, chef, verrouillage.
var ok := 0
var rate := 0
func v(nom: String, vrai: bool, info = "") -> void:
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s: float) -> void:
	await create_timer(s, true, true).timeout
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	var gs = root.get_node("GameState")
	gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 10: await physics_frame
	var m = current_scene
	var j = get_first_node_in_group("joueur")
	j.global_position = Vector3(30, 1.2, 24)
	await t(0.4)
	v("au sol", j.is_on_floor())
	# saut
	Input.action_press("sauter"); await t(0.1); Input.action_release("sauter")
	v("saut", j.velocity.y > 0.0 or j.global_position.y > 1.3, j.global_position.y)
	await t(1.5)
	# roulade
	var p0: Vector3 = j.global_position
	var g0: float = j.garde
	j.roulade()
	v("roulade part", j.esquive > 0.0 and j.garde < g0)
	var vie0: int = j.vie
	j.subir_degats(20, j.global_position + Vector3.FORWARD)
	v("esquive parfaite", j.vie == vie0 and j.contre >= 1.5 and Engine.time_scale < 1.0)
	await create_timer(0.6, true, false, true).timeout
	v("ralenti fini", Engine.time_scale == 1.0)
	await t(0.6)
	v("roulade deplace", j.global_position.distance_to(p0) > 2.0, j.global_position.distance_to(p0))
	# enchaînement
	var S = load("res://scenes/ennemis/bandit.tscn")
	var b = S.instantiate(); b.vie_max = 400; b.vitesse = 0.0; b.degats = 0
	m.add_child(b); b.global_position = j.global_position + Vector3(0, 0.2, -1.6)
	await t(0.3)
	var pertes := []
	for k in 3:
		var avant: int = b.vie
		j.attaquer_arme(); await t(0.3 if k < 2 else 0.45)
		pertes.append(avant - b.vie)
		await t(0.15)
	v("3 coups touchent", pertes.min() > 0 and pertes[2] > pertes[1], pertes)
	b.queue_free()
	# rôles : chaque ennemi blesse un joueur immobile, et un joueur qui s'écarte n'est pas touché
	for role in ["bretteur", "brute", "tireur"]:
		await t(1.2)
		j.soigner(); j.global_position = Vector3(30, 1.2, 24); j.velocity = Vector3.ZERO
		var e = S.instantiate(); e.role = role
		m.add_child(e); e.global_position = Vector3(30, 1.3, 24.0 - (8.0 if role == "tireur" else 1.8))
		var depart: int = j.vie
		var duree := 0.0
		while j.vie == depart and duree < 6.0:
			await t(0.1); duree += 0.1
		v("%s blesse" % role, j.vie < depart, "%d en %.1f s" % [depart - j.vie, duree])
		e.subir_degats(9999, j.global_position)
		v("%s vaincu" % role, e.mort and not e.is_in_group("ennemi"))
	# interruption d'un bretteur
	await t(1.0); j.soigner(); j.global_position = Vector3(30, 1.2, 24)
	var e2 = S.instantiate(); e2.vie_max = 500; m.add_child(e2); e2.global_position = Vector3(30, 1.3, 22.2)
	while e2.temps_action <= 0.0: await t(0.05)
	var a: int = e2._attaque
	e2.subir_degats(5, j.global_position)
	v("coup interrompu", e2._attaque > a)
	j._verrouiller(); v("verrou", j.verrou == e2)
	e2.subir_degats(9999, j.global_position); await t(0.2); v("verrou relache", j.verrou == null)
	# chefs
	var chefs := get_nodes_in_group("ennemi").filter(func(x): return x.get("nom") != null and x.get("phase") != null)
	v("5 chefs", chefs.size() == 5, chefs.map(func(c): return c.nom))
	for c in chefs: v("  " + c.nom + " sur terre", c.global_position.y > 0.4, c.global_position)
	var c = chefs[0]
	j.global_position = c.global_position + Vector3(5, 0.5, 0)
	var blesse := 0; var vues := {}
	for i in 100:
		await t(0.1)
		if j.vie < j.vie_max(): blesse += 1; j.soigner()
		vues[c.tour] = true
	v("chef attaque et blesse", blesse > 0 and vues.size() > 2, [blesse, vues.size()])
	v("barre du chef", m.get_node("HUD").chef.visible)
	c.subir_degats(int(c.vie_max * 0.6), j.global_position)
	v("phase 2", c.phase == 2)
	c.subir_degats(99999, j.global_position)
	await create_timer(1.2, true, false, true).timeout
	v("chef vaincu", gs.drapeaux.get("chef_" + c.id, false) and not m.get_node("HUD").chef.visible)
	v("temps normal", Engine.time_scale == 1.0)
	# sauvegarde de l'heure
	var cyc = m.get_node("CycleJour"); cyc.heure = 20.5; gs.sauvegarder(true); cyc.heure = 9.0; gs.charger()
	v("heure sauvegardee", absf(cyc.heure - 20.5) < 0.1, cyc.heure)
	print("BILAN ", ok, " ok, ", rate, " rates")
	quit()
