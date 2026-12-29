extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --path . -s res://tests/test_grottes.gd
## Entrer dans chaque grotte, piocher, ouvrir le coffre, tomber K.O., sauvegarder, ressortir ; matériaux sur toutes les îles.
var ok := 0
var rate := 0
func v(nom: String, vrai: bool, info = "") -> void:
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s: float) -> void:
	await create_timer(s, true, true).timeout
func attendre(condition: Callable, limite: float) -> bool:
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < limite * 1000.0:
		if condition.call(): return true
		await process_frame
	return false
func enfants(n: Node, script: String) -> Array:
	return n.get_children().filter(func(e): return e.get_script() and e.get_script().resource_path.ends_with(script))
func entrer(m, j, id: String) -> Node3D:
	var b: Node3D = m.get_node("Bouche_" + id)
	j.global_position = b.to_global(Vector3(0, 0.4, 3.4))
	j.velocity = Vector3.ZERO
	b.interagir(j)
	await attendre(func(): return get_first_node_in_group("sous_terre") != null, 15.0)
	await attendre(func(): return get_first_node_in_group("rideau") == null, 15.0)
	return get_first_node_in_group("sous_terre")
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	var gs = root.get_node("GameState")
	gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 10: await physics_frame
	var m = current_scene
	var j = get_first_node_in_group("joueur")
	var chemins = m.get_node("Chemins")
	var minerais = load("res://scripts/minerais.gd")
	var grottes: Dictionary = load("res://scripts/grottes.gd").GROTTES
	await t(1.0)
	# À la surface : de quoi ramasser et piocher.
	for nom in ["Ile", "IleRecif"]:
		var r: Node = m.get_node_or_null(nom + "/Recolte")
		if r: v("recolte " + nom, enfants(r, "ressource.gd").size() >= 14 and enfants(r, "filon.gd").size() >= 3, [enfants(r, "ressource.gd").size(), enfants(r, "filon.gd").size()])
	for ile in get_nodes_in_group("ile"):
		var r: Node = ile.get_node_or_null("Recolte")
		if r and ile.get("id") in grottes:
			v("recolte " + ile.id, enfants(r, "ressource.gd").size() >= 8 and enfants(r, "filon.gd").size() >= 2, [enfants(r, "ressource.gd").size(), enfants(r, "filon.gd").size()])
	# Chaque grotte : entrée sur la terre ferme, on y entre, tout est accessible à pied.
	gs.drapeaux["sans_ennemis"] = true
	var demandees: Array = Array(OS.get_cmdline_user_args())  # pour n'en essayer que certaines : -- depart givre
	for id in grottes:
		if demandees.size() > 0 and not id in demandees:
			continue
		var b: Node3D = m.get_node("Bouche_" + id)
		v("bouche au sol : " + id, b.global_position.y > 0.4, b.global_position.y)
		var g := await entrer(m, j, id)
		if g == null:
			v("entrer : " + id, false); continue
		await t(0.3)
		v("debout dans la grotte : " + id, j.is_on_floor() and j.global_position.distance_to(g.global_position) < 6.0, j.global_position - g.global_position)
		var pret := await attendre(func(): return chemins.regions.has(g) and chemins.regions[g].navigation_mesh and chemins.regions[g].navigation_mesh.get_polygon_count() > 0, 25.0)
		await t(0.3)
		var carte: RID = j.get_world_3d().navigation_map
		var loin := []
		var buts: Array = enfants(g, "filon.gd") + enfants(g, "ressource.gd") + enfants(g, "coffre.gd")
		for n in buts:
			var route := NavigationServer3D.map_get_path(carte, j.global_position, n.global_position, true)
			if route.is_empty() or route[-1].distance_to(n.global_position) > n.distance_interaction - 0.1:
				loin.append([n.get("materiau"), snappedf(route[-1].distance_to(n.global_position), 0.1) if route else -1, (n.global_position - g.global_position).snappedf(0.1)])
		v("tout est a portee : " + id, pret and loin.size() <= buts.size() * 0.04, [buts.size(), loin])
		if id == "depart":
			await _dans_la_grotte(m, j, gs, g, minerais)
			continue
		g.quitter()
		await t(0.1)
	# Orvelane : semé en marchant.
	var roy = get_nodes_in_group("ile").filter(func(i): return i.has_method("refuge"))[0]
	roy.tout_preparer(Vector3(94, 0, -160) + roy.global_position)
	await attendre(func(): return roy.recolte != null, 60.0)
	for i in 40: roy.recolte.suivre(Vector3(94, 60, -160))
	v("orvelane : recolte", enfants(roy.recolte, "ressource.gd").size() > 15 and enfants(roy.recolte, "filon.gd").size() > 4, [enfants(roy.recolte, "ressource.gd").size(), enfants(roy.recolte, "filon.gd").size()])
	print("== %d reussis, %d rates" % [ok, rate])
	quit(1 if rate else 0)
func _dans_la_grotte(m, j, gs, g, minerais) -> void:
	v("grotte decouverte", gs.drapeaux.get("grotte_depart", false))
	v("dessinee sur la mini-carte", g.texture_plan != null)
	v("pas de voyage sous terre", String(load("res://scripts/voyage.gd").empechement(j)) != "" if load("res://scripts/voyage.gd").has_method("empechement") else true)
	var filon: Node3D = enfants(g, "filon.gd").filter(func(f): return int(minerais.MINERAIS[f.materiau]["durete"]) == 1)[0]
	var carte: RID = j.get_world_3d().navigation_map
	j.global_position = NavigationServer3D.map_get_closest_point(carte, filon.global_position) + Vector3.UP * 0.1
	await t(0.3)
	var avant := int(gs.inventaire.get(filon.materiau, 0))
	filon.interagir(j)
	v("sans pioche, rien", int(gs.inventaire.get(filon.materiau, 0)) == avant and filon.visible)
	gs.drapeaux["pioche"] = 1
	filon.interagir(j)
	await attendre(func(): return not filon.visible, 12.0)
	v("minerai extrait", int(gs.inventaire.get(filon.materiau, 0)) > avant, [filon.materiau, gs.inventaire.get(filon.materiau, 0)])
	var coffre: Node3D = enfants(g, "coffre.gd")[0]
	var or_avant: int = gs.pieces_or
	coffre.interagir(j)
	await t(1.2)
	v("coffre ouvert", gs.drapeaux.get("coffre_grotte_depart", false) and gs.pieces_or >= or_avant, [or_avant, gs.pieces_or])
	gs.sauvegarder()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://sauvegarde.json"))
	v("sauvegarde au seuil, pas dans le ciel", _altitude(d) > -10.0 and _altitude(d) < 100.0, _altitude(d))
	j.subir_degats(99999, j.global_position + Vector3.FORWARD)
	await attendre(func(): return get_first_node_in_group("sous_terre") == null, 12.0)
	await t(0.5)
	v("K.O. : reveil devant la grotte", j.global_position.y < 50.0 and j.global_position.distance_to(m.get_node("Bouche_depart").global_position) < 9.0, j.global_position)
	await attendre(func(): return not j.mort, 6.0)
	g = await entrer(m, j, "depart")
	enfants(g, "sortie_grotte.gd")[0].interagir(j)
	await attendre(func(): return get_first_node_in_group("sous_terre") == null, 10.0)
	await t(0.5)
	v("le rideau se leve", await attendre(func(): return get_first_node_in_group("rideau") == null, 3.0))
	v("ressorti a l'air libre", j.global_position.y < 50.0 and j.process_mode == Node.PROCESS_MODE_INHERIT, j.global_position)
	# Le minerai se fond et se forge.
	gs.inventaire["fer"] = 2; gs.inventaire["charbon"] = 1
	v("recette de l'acier", gs.retirer_materiaux(minerais.LINGOTS["acier"]["recette"]) and int(gs.inventaire.get("fer", 0)) == 0)
## Hauteur du joueur dans une sauvegarde, où qu'elle soit rangée.
func _altitude(d: Variant) -> float:
	if d is Dictionary:
		if d.has("position") and d.has("vie"): return d["position"][1]
		for c in d.values():
			var a := _altitude(c)
			if a > -1000.0: return a
	return -9999.0
