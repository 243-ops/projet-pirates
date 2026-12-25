extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --path . -s res://tests/test_iles.gd
## Lieux, habitants, missions, stèles, crabes et attaque propre à chaque chef.
var ok := 0
var rate := 0
func v(nom, vrai, info = ""):
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s): await create_timer(s, true, true).timeout
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(100.0, true, false, true).timeout.connect(quit.bind(3))
	var gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 20: await physics_frame
	var m = current_scene; var j = get_first_node_in_group("joueur"); gs.obtenir_fruit("Fruit de l'Écume")
	var steles := get_nodes_in_group("epreuve")
	v("9 steles", steles.size() == 9, steles.size())
	for s in steles:
		var bas: float = s.global_position.y
		for c in s.cristaux: bas = minf(bas, c.global_position.y)
		var haut: float = s.global_position.y
		for c in s.cristaux: haut = maxf(haut, c.global_position.y)
		v("  stele " + s.id_regle, bas > 0.3 and haut - bas < 2.5, "%.1f a %.1f" % [bas, haut])
	for L in get_nodes_in_group("interactif").filter(func(n): return n.get("nom") != null and n.get("modele") != null):
		if L.global_position.y < 0.4: v("  au sec : " + L.nom, false, L.global_position)
	var Lieux = load("res://scripts/lieux.gd")
	for mission in Lieux.MISSIONS:
		var objets = get_nodes_in_group("objet_mission").filter(func(o): return o.compteur == mission)
		v("  mission " + mission, objets.size() == Lieux.MISSIONS[mission]["nombre"] and objets.all(func(o): return o.global_position.y > 0.3), objets.map(func(o): return snappedf(o.global_position.y, 0.1)))
	var crabes := 0
	for f in root.find_children("Faune*", "", true, false): crabes += f.crabes.size()
	v("crabes", crabes > 20, crabes)
	# Chaque chef : son attaque propre blesse un joueur immobile, et se laisse esquiver par un joueur parti.
	for c in get_nodes_in_group("ennemi").filter(func(x): return x.get("renforts") != null):
		for b in get_nodes_in_group("ennemi"):
			if b != c and b.global_position.distance_to(c.global_position) < 60.0: b.queue_free()
		j.global_position = c.global_position + Vector3(6, 1.0, 0); j.velocity = Vector3.ZERO; j.vie = 900  # assez pour ne pas mourir et réapparaître pendant la mesure
		c.set_physics_process(false); await t(0.2)
		var avant: int = j.vie; c.phase = 2; c._attaque += 1
		c._signature(j, c._attaque); await t(3.4)
		v("  %s : %s" % [c.nom, c.id], j.vie < avant, avant - j.vie)
		if c.id == "coques": v("  matelots appeles", get_nodes_in_group("ennemi").filter(func(e): return e.global_position.distance_to(c.global_position) < 20.0).size() >= 3)
		c.queue_free(); await process_frame
	print("BILAN ILES ", ok, " ok, ", rate, " rates"); quit()
