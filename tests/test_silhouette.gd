extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --fixed-fps 60 --path . -s res://tests/test_silhouette.gd
## Corps entier dans toutes les tenues, armes bien en main, choix du sexe et des coupes, ponton sans marche.
var ok := 0
var rates := 0

func v(nom: String, vrai: bool, detail = ""):
	if vrai: ok += 1
	else: rates += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", detail)

## Bas et haut d'une partie du corps au repos (m).
func etendue(p: MeshInstance3D) -> Vector2:
	var b: AABB = p.mesh.get_aabb()
	return Vector2(b.position.y, b.end.y)

## Hauteurs (m) couvertes par les jambes et les pieds : renvoie le plus grand vide sous la taille.
func trou(m) -> float:
	var bas_jambes := INF
	var haut_pieds := -INF
	for p in m._parties_du_corps():
		var e: Vector2 = etendue(p)
		if String(p.name).ends_with("Feet"): haut_pieds = maxf(haut_pieds, e.y)
		elif m._partie_de(String(p.name)) == "Legs" and p.mesh.get_surface_count() > 0: bas_jambes = minf(bas_jambes, e.x)
	return bas_jambes - haut_pieds

func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(100.0, true, false, true).timeout.connect(quit.bind(3))
	var A = load("res://scripts/apparence.gd")
	var O = load("res://scripts/objets.gd")
	var gs = root.get_node("GameState"); gs.titre_vu = true; gs.creation_a_faire = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 20: await process_frame
	var j = get_first_node_in_group("joueur")
	var c = current_scene.get_children().filter(func(n): return n.has_method("_valider"))[0]

	# Homme / Femme : chaque sexe garde sa coupe, le hasard ne le change pas.
	c.boutons_sexe["hommes"].pressed.emit(); c._changer("tete", 9)
	c.boutons_sexe["femmes"].pressed.emit()
	v("bouton Femme", c.apparence["corps"] == "femmes" and j.modele.scene_modele.resource_path.contains("femmes") and c.boutons_sexe["femmes"].button_pressed and not c.boutons_sexe["hommes"].button_pressed)
	c._changer("tete", 10)
	c.boutons_sexe["hommes"].pressed.emit()
	v("coupe d'homme retrouvée", c.apparence["tete"] == 9)
	c.boutons_sexe["femmes"].pressed.emit()
	v("coupe de femme retrouvée", c.apparence["tete"] == 10)
	var fidele := true
	for i in 12:
		c._hasard()
		if c.apparence["corps"] != "femmes": fidele = false
	v("le hasard garde le sexe", fidele)
	var communs: Array = A.TETES["hommes"].map(func(t): return t["nom"]).filter(func(n): return A.TETES["femmes"].any(func(t): return t["nom"] == n))
	v("coupes propres à chaque sexe", A.TETES["hommes"].size() >= 11 and A.TETES["femmes"].size() >= 12, communs)

	# Aucun vide entre pantalon et chaussures, quels que soient les niveaux portés ensemble.
	for corps in ["hommes", "femmes"]:
		var vides := []
		for jambes in 6:
			for pieds in range(-1, 6):
				var e := {"torse": "torse_0", "jambes": "jambes_%d" % jambes}
				if pieds >= 0: e["pieds"] = "pieds_%d" % pieds
				A.appliquer(j.modele, {"corps": corps}, e, O)
				if trou(j.modele) > 0.005: vides.append([jambes, pieds, trou(j.modele)])
		v("jambes entières : " + corps, vides.is_empty(), vides)

	# Chaque arme traverse le poing : elle sort côté pouce, sa poignée est dans la paume, les doigts se ferment.
	for n in 6:
		A.appliquer(j.modele, {}, {"arme": "arme_%d" % n}, O)
		var attache: Node3D = j.modele.squelette.get_node("MainDroite")
		var arme: Node3D = attache.get_child(attache.get_child_count() - 1)
		var axe: Vector3 = arme.transform.basis.y.normalized()
		var ecart: float = Geometry3D.get_closest_point_to_segment_uncapped(j.modele.PAUME, arme.position, arme.position + axe).distance_to(j.modele.PAUME)
		v("prise de l'arme %d" % n, axe.x < -0.75 and ecart < 0.005 and arme.position.distance_to(j.modele.PAUME) < 0.12 and j.modele.vivant._doigts.size() >= 12, [axe, ecart])
	c._valider()
	for i in 30: await physics_frame

	# Du sable au bout du ponton, puis retour, sans un seul saut.
	j.set_physics_process(false)
	for trajet in [[Vector3(0, 1.2, 50), 1.0], [Vector3(-1.2, 1.2, 50), 1.0], [Vector3(1.2, 1.2, 50), 1.0], [Vector3(0, 1.2, 66), -1.0]]:
		j.global_position = trajet[0]; j.velocity = Vector3.ZERO
		var mini := 9.0
		for i in 190:
			j.velocity = Vector3(0, 0.0 if j.is_on_floor() else j.velocity.y - 0.3, trajet[1] * 5.0)
			j.move_and_slide()
			if i > 20: mini = minf(mini, j.global_position.y)
			await physics_frame
		v("ponton à pied", absf(j.global_position.z - trajet[0].z) > 15.0 and mini > 0.95, [j.global_position, mini])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	print("BILAN SILHOUETTE %d ok, %d rates" % [ok, rates]); quit(rates)
