extends SceneTree
## Mouvements des personnages et barbier. godot --headless --path . -s res://tests/test_animations.gd
var ok := 0
var rates := 0

func v(nom: String, vrai: bool, detail = ""):
	if vrai: ok += 1
	else:
		rates += 1
		print("RATÉ : ", nom, " ", detail)

func t(n: int):
	for i in n: await physics_frame

func _initialize():
	await process_frame
	const FICHIER := "user://sauvegarde.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FICHIER))
	var gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	await t(40)
	var j = get_first_node_in_group("joueur")
	var m = j.modele
	# Les mouvements existent pour les deux silhouettes, sans valeur folle.
	var noms: Array = load("res://scripts/animations_pirate.gd")._clips().keys()
	for d in ["hommes/Beach", "femmes/Casual"]:
		var p = load("res://scripts/personnage_modele.gd").new(); p.tenue = d
		root.add_child(p); p.charger(load("res://assets/personnages/Knight.glb"))
		var sains := true
		for n in noms:
			if not p.animations.has_animation(n): sains = false; continue
			var a = p.animations.get_animation(n)
			for k in a.get_track_count():
				if a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
					if not a.rotation_track_interpolate(k, a.length * 0.37).is_normalized(): sains = false; print(n, a.track_get_path(k))
		v("mouvements " + d, sains)
		p.free()
	v("au repos", m.animation_actuelle == "Idle", m.animation_actuelle)
	# Saut, chute, atterrissage.
	var vus := {}
	Input.action_press("sauter"); await t(3); Input.action_release("sauter")
	for i in 90: vus[m.animation_actuelle] = true; await physics_frame
	v("saut", vus.has("Saut_Monte") and vus.has("Saut_Chute") and vus.has("Atterrir"), vus.keys())
	# Course, tir en courant (jambes et buste séparés), charge.
	gs.obtenir_fruit(""); await t(100)
	Input.action_press("avancer"); await t(25)
	v("court", m.animation_actuelle == "Run" and m.vivant.elan > 2.0, [m.animation_actuelle, m.vivant.elan])
	j.pivot.rotation.y += 0.5
	j._tirer_pouvoir(); await t(3)
	v("tire en courant", m.vivant.geste_en_cours() and m.animation_actuelle == "Run", m.animation_actuelle)
	Input.action_release("avancer"); await t(60)
	v("geste fini", not m.vivant.geste_en_cours())
	j._tirer_pouvoir(); await t(2)
	v("tire arrêté", m.animation_actuelle == "Lance_Pouvoir", m.animation_actuelle)
	await t(50)
	# Trois coups d'arme, le dernier en tournant.
	vus = {}
	for k in 3:
		j.attaquer_arme(); await t(4); vus[m.animation_actuelle] = true; await t(20)
	v("trois coups", vus.has("Sabre_1") and vus.has("Sabre_2") and vus.has("Sabre_3"), vus.keys())
	await t(60)
	v("remis droit après le tour", is_zero_approx(m.rotation.y), m.rotation.y)
	# Longue attente : un geste.
	j._attente = 8.95; await t(12)
	v("geste d'attente", m.animation_actuelle in ["Etire", "Guette"], m.animation_actuelle)
	# Nage : crawl et arme rangée, puis arme rendue.
	j.global_position = Vector3(74, -0.8, 0); j.pivot.rotation.y = -PI / 2.0
	Input.action_press("avancer"); await t(50)
	v("crawl", j.nage and m.animation_actuelle == "Nage_Crawl" and not m.squelette.get_node("MainDroite").visible, m.animation_actuelle)
	Input.action_release("avancer")
	j.global_position = Vector3(0, 1.5, 35); j.velocity = Vector3.ZERO; await t(40)
	v("arme rendue", m.squelette.get_node("MainDroite").visible and not j.nage)
	# Les clients sont assis, le barbier est là.
	var b = null
	for n in get_nodes_in_group("interactif"):
		if n.get("nom") == "Hector le pêcheur": v("client assis", n.modele.animation_actuelle == "Assis", n.modele.animation_actuelle)
		if n.get("nom") == "Zacharie Rase-Mottes": b = n
	v("barbier", b != null)
	gs.obtenir_objet("tete_4"); gs.equiper("tete_4")
	gs.pieces_or = 100
	var place: Vector3 = j.global_position
	for payer in [false, true]:
		b.coiffer(); await t(5)
		var e = current_scene.get_children().filter(func(n): return n.has_method("_payer"))[0]
		v("assis dans le fauteuil", m.animation_actuelle == "Assis" and j.tete_nue)
		v("rien changé, rien payé", e._bouton_payer.disabled)
		e._changer("tete", 5); e._changer("cheveux", 9)
		v("aperçu", not e._bouton_payer.disabled and gs.apparence["tete"] == 5)
		if payer: e._payer()
		else: e._renoncer()
		await create_timer(0.7).timeout; await t(3)
		v("revenu", j.global_position.distance_to(place) < 0.6 and not j.tete_nue and j.process_mode == Node.PROCESS_MODE_INHERIT, j.global_position)
		v("prix" if payer else "gratuit si on renonce", gs.pieces_or == (60 if payer else 100) and gs.apparence.get("tete", 0) == (5 if payer else 0), [gs.pieces_or, gs.apparence])
	gs.apparence = {}; gs.charger()
	v("coupe sauvegardée", gs.apparence["cheveux"] == 9 and gs.apparence["tete"] == 5, gs.apparence)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FICHIER))
	print("%d ok, %d ratés" % [ok, rates])
	quit(rates)
