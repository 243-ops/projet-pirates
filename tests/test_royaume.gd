extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --fixed-fps 60 --path . -s res://tests/test_royaume.gd
## Le royaume d'Orvelane : lieux, habitants, quatre missions, camp, Baron, fanal, réveil, débarquement, carte.
var ok := 0
var rate := 0
var gs: Node
var m: Node
var j: Node3D
var roy: Node3D
func v(nom: String, vrai: bool, info = "") -> void:
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s: float) -> void:
	await create_timer(s, true, true).timeout
func pose(x: float, z: float) -> void:
	j.global_position = roy.to_global(Vector3(x, roy.terrain.altitude(x, z) + 0.4, z))
	j.velocity = Vector3.ZERO
## Parle à quelqu'un jusqu'au bout et choisit la première réponse.
func parle(nom: String) -> bool:
	for p in get_nodes_in_group("interactif"):
		if p.get("nom") == nom and p.get("id_mission") != null:
			p._preparer_dialogue(p)
			gs.dernier_choix = 0
			p.dialogue_termine.emit(p)
			return true
	return false
func _initialize() -> void:
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(170.0, true, false, true).timeout.connect(quit.bind(3))
	gs = root.get_node("GameState"); gs.titre_vu = true; gs.creation_a_faire = false
	change_scene_to_file("res://scenes/main.tscn")
	for i in 10: await physics_frame
	m = current_scene
	j = get_first_node_in_group("joueur")
	roy = m.get_node("Ile_orvelane")
	v("rien n'est construit de loin", not roy.pret and roy.foret == null)
	pose(-300, 60)
	await roy.tout_preparer(j.global_position)
	await t(1.0)
	v("le joueur tient debout au royaume", absf(j.global_position.y - roy.global_position.y - roy.terrain.altitude(-300, 60)) < 1.5, j.global_position.y)
	v("dix lieux", roy.lieux.size() == 10, roy.lieux.keys())
	var maisons := roy.find_children("maison_posee*", "", true, false).size()
	v("une vraie ville", maisons > 30, maisons)
	# Tout peupler, puis contrôler les habitants et les objets.
	for cle in roy.lieux: roy.lieux[cle].peupler(true)
	await t(0.5)
	var donnees = roy.Donnees
	for id in donnees.MISSIONS:
		var qui := get_nodes_in_group("interactif").filter(func(n): return n.get("id_mission") == id)
		v("donneur de " + id, qui.size() == 1, qui.map(func(n): return n.nom))
	for id in ["grain_vole", "miel_dore"]:
		var o := get_nodes_in_group("objet_mission").filter(func(n): return n.compteur == id)
		v("objets de " + id, o.size() == donnees.MISSIONS[id]["nombre"], o.size())
		var bons := o.filter(func(n):
			var q: Vector3 = roy.to_local(n.global_position)
			return absf(q.y - roy.terrain.altitude(q.x, q.z)) < 0.6 and not String(n.name).begins_with("@") and not String(m.get_path_to(n)).contains("@"))
		v("  posés au sol, avec un nom fixe pour la sauvegarde", bons.size() == o.size(), o.map(func(n): return String(m.get_path_to(n))) if bons.size() != o.size() else "")
	var enfouis := []
	for l in roy.lieux.values():
		for n in l.get_children():
			if n.get("nom") != null and n.get("modele") != null:
				var q: Vector3 = roy.to_local(n.global_position)
				if q.y < roy.terrain.altitude(q.x, q.z) - 0.3 or q.y < 0.5: enfouis.append([n.nom, q])
				var espace := j.get_world_3d().direct_space_state
				var r := PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 1.2, n.global_position + Vector3.UP * 1.3)
				r.hit_from_inside = true
				r.exclude = [n.get_rid()] if n is CollisionObject3D else []
				var c := espace.intersect_ray(r)
				if c and not (c.collider is CharacterBody3D): enfouis.append([n.nom, "dans", c.collider.get_parent().name])
	v("habitants bien placés", enfouis.is_empty(), enfouis)
	# Les conditions s'enchaînent.
	parle("Solène" if get_nodes_in_group("interactif").any(func(n): return n.get("nom") == "Solène") else get_nodes_in_group("interactif").filter(func(n): return n.get("id_mission") == "fanal_rallume")[0].nom)
	v("le fanal attend les deux villages", gs.etat_mission("fanal_rallume") == 0)
	var or_avant: int = gs.pieces_or if gs.get("pieces_or") != null else 0
	for id in ["grain_vole", "miel_dore"]:
		var qui = get_nodes_in_group("interactif").filter(func(n): return n.get("id_mission") == id)[0]
		parle(qui.nom)
		v("mission acceptée : " + id, gs.etat_mission(id) == 1)
		for o in get_nodes_in_group("objet_mission").filter(func(n): return n.compteur == id): o.interagir(j)
		v("  tout ramassé", gs.mission_reussie(id), gs.progression_mission(id))
		parle(qui.nom)
		v("  rendue", gs.etat_mission(id) == 2)
	# Le fanal.
	pose(104, -108); await t(0.6)
	var veilleuse = get_nodes_in_group("interactif").filter(func(n): return n.get("id_mission") == "fanal_rallume")[0]
	roy.fanal.interagir(j)
	v("le fanal reste éteint sans mission", not roy.fanal.allume)
	parle(veilleuse.nom); roy.fanal.interagir(j)
	v("le fanal s'allume", roy.fanal.allume and gs.mission_reussie("fanal_rallume"))
	parle(veilleuse.nom)
	v("  mission rendue", gs.etat_mission("fanal_rallume") == 2)
	# Le camp des Ronces : bandits et chemins.
	var camp = roy.lieux["ronces"]
	pose(camp.position.x + 5, camp.position.z + camp.fiche["rayon"] + 30.0); await t(1.0)
	v("le camp est occupé", camp.ennemis.size() == camp.fiche["ennemis"].size() and camp.ennemis.size() >= 3, camp.ennemis.size())
	var hors: Array = camp.ennemis.filter(func(e): var q: Vector3 = roy.to_local(e.global_position); return absf(q.y - roy.terrain.altitude(q.x, q.z)) > 1.0)
	v("  les bandits ont les pieds au sol", hors.is_empty(), hors.size())
	var chemins = m.get_node("Chemins")
	for i in 60:
		if chemins.regions.has(camp) and chemins.regions[camp].navigation_mesh.get_polygon_count() > 0: break
		await t(0.25)
		OS.delay_msec(20)  # la cuisson se fait sur un autre fil
	v("  chemins du camp prêts", chemins.regions.has(camp) and chemins.regions[camp].navigation_mesh.get_polygon_count() > 20, chemins.regions[camp].navigation_mesh.get_polygon_count() if chemins.regions.has(camp) else "aucun")
	pose(-300, 60); await t(0.8)
	v("  loin, le camp est rangé", camp.ennemis.is_empty())
	# Réveil au village le plus proche.
	pose(-88, -170)
	j._se_reveiller()
	var q: Vector3 = roy.to_local(j.global_position)
	v("réveil dans le royaume", q.length() < 440 and q.y > 1.0, roy.nom_du_refuge(j.global_position))
	# Le Baron, vaincu avant même d'accepter la mission.
	var ab = roy.lieux["abbaye"]
	pose(ab.position.x + 10, ab.position.z + 40); await t(1.0)
	v("le Baron est là", is_instance_valid(ab.chef) and ab.chef.id == "orvelane")
	if is_instance_valid(ab.chef):
		var c = ab.chef
		for b in ab.ennemis:
			if b != c: b.queue_free()
		j.global_position = c.global_position + Vector3(6, 0.5, 0); j.vie = 900
		c.set_physics_process(false); await t(0.2)
		c.phase = 2; c._attaque += 1; c._signature(j, c._attaque); await t(4.0)
		v("  ses ronces blessent", j.vie < 900, 900 - j.vie)
		c.set_physics_process(true)
		c.subir_degats(99999, j.global_position); await t(4.0)
		v("  vaincu", gs.drapeaux.get("chef_orvelane", false))
	var regente = get_nodes_in_group("interactif").filter(func(n): return n.get("id_mission") == "baron_ronce")[0]
	parle(regente.nom); await t(0.6)
	v("  la victoire compte pour la mission", gs.mission_reussie("baron_ronce"))
	# En bateau.
	var bloques := []
	for a in 16:
		var d := Vector2.from_angle(TAU * a / 16.0)
		var r: float = roy.terrain.rayon_cote(d.x * 400, d.y * 400)
		var p = roy.point_de_debarquement(roy.to_global(Vector3(d.x, 0, d.y) * (r + 5.0)))
		if p == null or p.y < 0.5: bloques.append(a)
	v("on débarque sur toute la côte", bloques.is_empty(), bloques)
	v("pas de débarquement au large", roy.point_de_debarquement(roy.to_global(Vector3(-520, 0, 0))) == null)
	v("carte : royaume visité", gs.drapeaux.get("visite_orvelane", false))
	# Sauvegarde : ce qui est ramassé ne revient pas.
	gs.sauvegarder(true)
	v("sauvegarde écrite", FileAccess.file_exists("user://sauvegarde.json"))
	print("BILAN ROYAUME ", ok, " ok, ", rate, " rates"); quit()
