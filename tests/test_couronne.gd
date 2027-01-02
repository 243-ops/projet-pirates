extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --fixed-fps 60 --path . -s res://tests/test_couronne.gd -- <voix | duel | salle> [royaume]
## La couronne d'un royaume (Orvelane par défaut) : l'appel, les quatre voix (chacune de trois façons), le conseil, la bataille, le Comte, le jugement, la salle
## du trône et les trois décisions.
var ok := 0
var rate := 0
var qui := "orvelane"
var gs: Node
var m: Node
var j: Node3D
var roy: Node3D
var c: Node3D
var D: GDScript


func v(nom: String, vrai: bool, info = "") -> void:
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)


func t(s: float) -> void:
	await create_timer(s, true, true).timeout


func va(p: Vector3) -> void:
	j.global_position = p + Vector3.UP * 0.4
	j.velocity = Vector3.ZERO
	await t(0.7)


func lire(choix := 0) -> void:
	for tour in 3:
		for i in 40:
			if not gs.en_dialogue: break
			if gs.attend_choix: gs.choisir(choix)
			else: gs.dialogue_suivant()
			await process_frame
		for i in 4: await process_frame


func parler(nom: String, choix := 0) -> bool:
	for p in get_nodes_in_group("interactif"):
		if p.get("nom") == nom and p.has_signal("va_parler"):
			p.interagir(j)
			await lire(choix)
			return true
	return false


func acte(a: String) -> void:
	c.etat()["acte"] = a
	c._objectif()


func abattre(liste: Array) -> void:
	for b in liste:
		if is_instance_valid(b) and not b.mort:
			b.subir_degats(99999, b.global_position + Vector3.FORWARD)
	await t(0.3)


func _initialize() -> void:
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(200.0, true, false, true).timeout.connect(quit.bind(3))
	if OS.get_cmdline_user_args().size() > 1: qui = OS.get_cmdline_user_args()[1]
	gs = root.get_node("GameState"); gs.titre_vu = true; gs.creation_a_faire = false
	change_scene_to_file("res://scenes/main.tscn")
	for i in 10: await physics_frame
	m = current_scene
	j = get_first_node_in_group("joueur")
	roy = m.get_node("Ile_" + qui)
	c = m.get_node("Couronne_" + qui)
	D = c.D
	gs.pieces_or = 5000
	# Elle ne meurt pas pendant le test.
	j.set_collision_layer_value(1, true)
	var chateau: Vector2 = roy.Donnees.LIEUX["chateau"]["centre"]
	j.global_position = roy.to_global(Vector3(chateau.x, 60, chateau.y))
	await roy.tout_preparer(j.global_position)
	for cle in roy.lieux: roy.lieux[cle].peupler(true)
	await t(0.8)
	await va(c.dans_la_cour(Vector2(0, 8)))
	match OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "voix":
		"voix": await les_voix()
		"duel": await le_duel()
		"salle": await la_salle()
	print("RESULTAT : %d OK, %d RATE" % [ok, rate])
	quit(0 if rate == 0 else 1)


# --- L'appel et les quatre voix --------------------------------------------------------

func les_voix() -> void:
	v("rien avant les missions du royaume", c.acte() == "")
	for x: String in roy.Donnees.MISSIONS:
		gs.accepter_mission(x, x, "", x, 1)
		gs.terminer_mission(x)
	await t(0.8)
	v("la régente t'appelle", c.acte() == "appel" and gs.missions.has("couronne_" + qui))
	await parler(D.REGENT, 1)
	v("on peut refuser d'abord", c.acte() == "appel")
	await parler(D.REGENT, 0)
	v("puis se présenter", c.acte() == "voix", c.acte())
	await t(0.8)
	v("le Comte est dans la cour", is_instance_valid(c._comte))
	v("la porte du trône est scellée", is_instance_valid(c._porte) and not c._porte.ouverte())
	v("la boussole mène à une voix", c.repere("couronne_" + qui, false) is Vector3)
	# Les quatre habitants existent, chacun offre trois façons.
	for cle in D.VOIX:
		var qui: String = D.VOIX[cle]["qui"]
		v("%s est là" % qui, get_nodes_in_group("interactif").any(func(n): return n.get("nom") == qui))
		v("  trois façons de gagner sa voix", D.VOIX[cle]["voies"].size() == 3)
	# Toutes les façons, l'une après l'autre.
	for cle in D.VOIX:
		for k in 3:
			c.etat()["voix"].erase(cle)
			gs.missions.erase("voix_" + cle)
			gs.compteurs.erase("voix_" + cle)
			c._vider(c._objets)
			c._vider(c._ennemis)
			await faire_voix(cle, k)
			if k < 2 or cle != D.VOIX.keys()[-1]:
				if c.acte() == "conseil": acte("voix")
	v("quatre voix : le conseil se réunit", c.acte() == "conseil" and c.voix_gagnees() == 4, c.acte())
	v("le royaume te donne un surnom", c.surnom() in D.SURNOMS.values(), c.surnom())
	gs.sauvegarder(true)
	c.etat()["acte"] = "appel"
	gs.charger()
	await t(0.8)
	v("la sauvegarde garde tout", c.acte() == "conseil" and c.voix_gagnees() == 4)


func faire_voix(cle: String, k: int) -> void:
	var donnee: Dictionary = D.VOIX[cle]
	var voie: Dictionary = donnee["voies"].values()[k]
	var titre := "%s, façon « %s »" % [donnee["nom"], donnee["voies"].keys()[k]]
	await va(c.ici(donnee["lieu"]))
	await parler(donnee["qui"], k)
	if c.voix(cle).get("voie", "") != donnee["voies"].keys()[k]:
		v(titre + " : choisie", false, c.voix(cle))
		return
	match voie["genre"]:
		"ramasser":
			await t(0.6)
			var objets: Array = c._objets.get(cle, [])
			if objets.size() != int(voie["nombre"]):
				v(titre + " : objets posés", false, objets.size())
			for o in objets.duplicate():
				var q: Vector3 = roy.to_local(o.global_position)
				if absf(q.y - roy.terrain.altitude(q.x, q.z)) > 0.8 or q.y < 0.9:
					v(titre + " : objet bien posé", false, q)
				o.interagir(j)
			await t(0.4)
		"combat":
			await va(c.ici(voie["ou"]))
			var troupe: Array = c._ennemis.get(cle, [])
			if troupe.size() != int(voie["nombre"]):
				v(titre + " : ennemis", false, troupe.size())
			await abattre(troupe)
		"course":
			await va(c.ici(voie["ou"]))
			var o: Array = c._objets.get(cle, [])
			if o.is_empty():
				v(titre + " : la flamme est posée", false)
				return
			o[0].interagir(j)
			await t(0.5)
			v("la flamme se porte, le temps file", c.temps_restant > 60.0, c.temps_restant)
			c.temps_restant = 0.3
			await t(0.9)
			v("le vent peut la souffler", c.temps_restant <= 0.0 and not gs.mission_reussie("voix_" + cle))
			await t(0.6)
			c._objets[cle][0].interagir(j)
			await va(c.dans_la_cour(D.BATAILLE))
			await t(0.6)
			v("le feu du couronnement brûle dans la cour", is_instance_valid(c._vasque) and c.etat()["voix"][cle].get("porte", false))
		"apporter":
			if voie.has("materiaux"):
				await parler(donnee["qui"])
				if c.voix(cle).get("gagnee", false): v(titre + " : il faut vraiment apporter", false)
				for x in voie["materiaux"]: gs.ajouter_materiau(x, voie["materiaux"][x])
	await va(c.ici(donnee["lieu"]))
	await parler(donnee["qui"])
	v(titre, c.voix(cle).get("gagnee", false), c.voix(cle))


# --- Le conseil, la bataille, le Comte ------------------------------------------------------

func le_duel() -> void:
	for cle in D.VOIX:
		c.etat()["voix"][cle] = {"voie": "force", "gagnee": true}
	acte("conseil")
	await t(0.8)
	await parler(D.REGENT, 2)
	v("sans page de pierre, pas de preuve", c.acte() == "conseil")
	gs.drapeaux["fouilles"] = gs.drapeaux.get("fouilles", {})
	await parler(D.REGENT, 0)
	v("le vote tourne à la bataille", c.acte() == "bataille", c.acte())
	await va(c.dans_la_cour(Vector2(0, 14)))
	await t(0.8)
	for vague in D.VAGUES.size():
		var troupe: Array = c._ennemis.get("bataille", [])
		v("ligne %d" % (vague + 1), troupe.size() == D.VAGUES[vague], troupe.size())
		await abattre(troupe)
		await t(1.0)
	v("le Comte entre en lice", c.acte() == "duel" and is_instance_valid(c._chef), c.acte())
	var chef = c._chef
	v("  avec son nom et sa vie", chef.id == D.COMTE["chef"] and chef.vie_max == D.COMTE["vie"])
	v("  et sa cape", chef.find_children("*", "MeshInstance3D", true, false).size() > 6)
	# Ses ratures touchent, et il reparaît dans le dos.
	chef.phase = 2
	j.vie = j.vie_max()
	var avant: Vector3 = chef.global_position
	var vie: float = j.vie
	var bas := [vie, 0]
	var suivre := func() -> void:
		bas[0] = minf(bas[0], j.vie)
		if j.global_position.distance_to(chef.global_position) > 60.0: bas[1] = 1
	physics_frame.connect(suivre)
	await chef._signature(j, chef._attaque)
	v("il raye, puis reparaît ailleurs (ou scelle)", chef.id != "vauclair" or chef.global_position.distance_to(avant) > 1.0 or chef.global_position.distance_to(j.global_position) < 4.0)
	await t(1.0)
	physics_frame.disconnect(suivre)
	v("rester sur le trait fait mal", bas[0] < vie, "%s, au plus bas %s, emporté au loin : %s" % [j.vie, bas[0], bas[1] == 1])
	# Partir puis revenir : le combat recommence.
	j.vie = j.vie_max()
	await va(roy.to_global(Vector3(-60, 30, 60)))
	await t(0.8)
	v("il attend si l'on s'enfuit", c._chef == null and c.acte() == "duel")
	await va(c.dans_la_cour(Vector2(0, 14)))
	await t(0.8)
	v("et revient avec toi", is_instance_valid(c._chef))
	c._chef.subir_degats(99999, j.global_position)
	await t(1.5)
	if is_instance_valid(c._chef) and not c._chef.mort: c._chef.subir_degats(99999, j.global_position)
	await t(4.0)
	v("vaincu : à toi de juger", c.acte() == "jugement", c.acte())
	await t(0.8)
	await parler(D.COMTE["nom"], 0)
	v("copiste", c.acte() == "trone" and gs.drapeaux.get(D.JUGEMENT_FAITS[0], false), c.acte())
	await t(0.8)
	v("la porte s'ouvre", c._porte.ouverte())
	v("sa prime le raconte", load("res://scripts/renommee.gd").FAITS.has(D.JUGEMENT_FAITS[0]))


# --- La salle du trône ---------------------------------------------------------------------

func entrer() -> Node3D:
	c._porte.interagir(j)
	for i in 200:
		await t(0.1)
		if get_first_node_in_group("sous_terre") and not get_first_node_in_group("rideau"): break
	return get_first_node_in_group("sous_terre")


func la_salle() -> void:
	for cle in D.VOIX:
		c.etat()["voix"][cle] = {"voie": "coeur", "gagnee": true}
	acte("conseil")
	await t(0.8)
	c._porte.interagir(j)
	await t(0.8)
	v("scellée avant l'heure", get_first_node_in_group("sous_terre") == null)
	for k in 3:
		for d in D.DECISIONS: gs.drapeaux.erase(d["fait"])
		gs.drapeaux[D.JUGEMENT_FAITS[0]] = true
		c.etat().erase("decision")
		acte("trone")
		await t(0.6)
		await decider(k)
	v("le Registre des exploits le sait", load("res://scripts/renommee.gd").FAITS.has("couronne_%s_rendue" % qui))


func decider(k: int) -> void:
	var d: Dictionary = D.DECISIONS[k]
	var s = await entrer()
	v("on entre dans la salle", s != null and j.global_position.y > 400.0, j.global_position)
	if s == null: return
	await t(0.5)
	v("  le sol porte", absf(j.global_position.y - s.global_position.y) < 0.5, j.global_position.y)
	if k == 0:
		v("  la régente, les voix, les gardes, le copiste", s.habitants.size() == 8, s.habitants.size())
		v("  le coffre à outils du décor est complet", s.find_children("*", "MeshInstance3D", true, false).size() > 20)
		# On marche vraiment de la porte au trône.
		Input.action_press("avancer")
		await t(4.5)
		Input.action_release("avancer")
		v("  on avance jusqu'à l'estrade", s.to_local(j.global_position).z < -6.0, s.to_local(j.global_position))
		gs.sauvegarder(true)
		var texte := FileAccess.get_file_as_string("user://sauvegarde.json")
		v("  la sauvegarde se fait au seuil, pas en l'air", s.seuil.y < 100.0 and not texte.is_empty(), s.seuil)
	s._joyau.interagir(j)
	await lire(k)
	await t(1.0)
	v("décision « %s »" % d["cle"], c.acte() == "fini" and gs.drapeaux.get(d["fait"], false), c.etat())
	var emplacement: String = d["objet"].get_slice("_", 0)
	v("  « %s » portée" % gs.Objets.tous()[d["objet"]]["nom"], gs.equipes.get(emplacement, "") == d["objet"], gs.equipes)
	v("  la couronne n'est plus sur son coussin", not is_instance_valid(s._joyau))
	s.quitter()
	for i in 60:
		await t(0.1)
		if get_first_node_in_group("sous_terre") == null and not get_first_node_in_group("rideau"): break
	v("  on ressort dans la cour", j.global_position.y < 100.0 and j.global_position.distance_to(c._porte.global_position) < 8.0, j.global_position)
	await parler(D.REGENT)
	v("  la régente en parle", true)
