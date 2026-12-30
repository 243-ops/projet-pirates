extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --fixed-fps 60 --path . -s res://tests/test_amiraute.gd
## La prime, l'alerte, le faux pavillon, les navires et les soldats de l'Amirauté, puis les trois rencontres avec l'amirale.
var ok := 0
var rate := 0
func v(nom, vrai, info = ""):
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s): await create_timer(s).timeout
func lire(gs, choix := 0):
	for i in 40:
		if not gs.en_dialogue: return
		if gs.attend_choix: gs.choisir(choix)
		else: gs.dialogue_suivant()
		await process_frame
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(280.0, true, false, true).timeout.connect(quit.bind(3))
	var gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 30: await physics_frame
	var j = get_first_node_in_group("joueur")
	var a = get_first_node_in_group("amiraute")
	var R = load("res://scripts/renommee.gd")
	var Registre = load("res://scripts/registre_fruits.gd")
	var Navire = load("res://scripts/navire.gd")
	v("l'Amiraute est la", a != null)
	if a == null: quit(1); return
	gs.obtenir_fruit("Fruit de l'Écume")
	# --- La prime
	v("inconnu au depart", R.rang() == 0 and R.prime() == 0, R.prime())
	var avant = gs.prix(1000)
	gs.drapeaux["chef_recif"] = true; gs.drapeaux["chef_mycelia"] = true
	for i in 3: gs.ajouter_compteur("pillards_coules")
	var p1 = R.actualiser()
	v("la prime monte avec les exploits", R.prime() > 0 and R.rang() > 0, "%d rang %d" % [R.prime(), R.rang()])
	v("un surnom et un titre", R.surnom() != "" and R.titre_du_rang() != "", R.surnom())
	var p = R.prime(); R.actualiser()
	v("elle ne monte pas toute seule", R.prime() == p)
	v("les chiffres se lisent", R.en_chiffres(1234567).length() == 9, R.en_chiffres(1234567))
	v("iles delivrees comptees", R.liberte()[0] >= 1, R.liberte())
	v("quelqu'un murmure", R.murmure() != "")
	await t(4.0)
	var f = get_first_node_in_group("fiche_recherche")
	v("la fiche est dans l'interface", f != null)
	v("les marchands sont du cote du peuple", R.rang() < 4 or gs.prix(1000) < avant, gs.prix(1000))
	# --- L'alerte en mer
	gs.bateau_debloque = true
	var b = get_first_node_in_group("barque_joueur")
	b.niveau = 3
	v("personne ne la cherche", a.niveau_alerte() == 0)
	a.signaler(40.0)
	v("l'alerte monte", a.niveau_alerte() == 2, a.alerte)
	a._calme = 999.0
	for i in 5: a._faire_retomber(2.0)
	v("elle retombe au calme", a.alerte < 40.0, a.alerte)
	for c in ["garde_cote", "chasseur", "vaisseau"]: v("  navire " + c, Navire.TYPES.has(c))
	var ou = a._place_en_mer(b.global_position)
	v("une place en mer", ou != Vector3.INF, ou)
	var n = a.envoyer("patrouille", ou if ou != Vector3.INF else Vector3(400, 0, 400))
	await t(0.5)
	v("un navire arrive", n != null and n.is_in_group("navire") and n.vie > 0, n.nom if n and "nom" in n else "")
	a.hisser(true)
	v("faux pavillon : il ne tire pas", a.faux_pavillon and not n.est_ennemi())
	a.coup_de_canon()
	v("un coup de canon trahit", not a.faux_pavillon)
	var coules = int(gs.compteurs.get("amiraute_coules", 0))
	for i in 60: if is_instance_valid(n): n.subir_degats(100, Vector3.ZERO)
	await t(1.0)
	v("un navire coule est compte", int(gs.compteurs.get("amiraute_coules", 0)) == coules + 1, gs.compteurs)
	# --- Les ports
	await t(5.0)
	v("un panneau d'avis au Depart", a._panneaux.get("depart") != null)
	var pan = a._panneaux.get("depart")
	if pan:
		pan.interagir(j); v("on peut lire les avis", gs.en_dialogue); await lire(gs)
	# --- A terre
	var Iles = load("res://scripts/iles.gd")
	var centre = Iles.ILES["mycelia"]["position"]
	var s = get_first_node_in_group("saga")
	for i in 3: await physics_frame
	var sol = s.place_libre("mycelia", Vector3(centre.x + 20, 3, centre.y + 20), 2.0)
	v("un sol a Mycelia", sol != Vector3.INF, sol)
	j.global_position = sol + Vector3.UP * 0.5; j.vie = 900
	for i in 40: await physics_frame
	v("l'ile du joueur", a.ile_du_joueur() == "mycelia", a.ile_du_joueur())
	a.debarquer("mycelia"); await t(0.5)
	v("une escouade debarque", a._escouade.size() >= 2, a._escouade.size())
	a._renvoyer_escouade(); await t(0.5)
	# --- L'amirale, trois fois
	for tour in 3:
		j.vie = 900; j.global_position = sol + Vector3.UP * 0.5; j.velocity = Vector3.ZERO
		for i in 20: await physics_frame
		v("rencontre a venir", a.prochaine_rencontre() == tour + 1)
		var am = a.faire_venir_l_amirale("mycelia")
		v("  elle vient", am != null)
		if am == null: break
		await t(2.4)
		v("  elle a atterri", am.is_physics_processing() and absf(am.global_position.y - sol.y) < 3.0, am.global_position)
		if tour == 0:
			# Sans bouger, les ondes touchent.
			var vie = j.vie
			am._attaque += 1; am.tour += 1
			am.global_position = j.global_position + Vector3(5, 0.3, 0)
			await am._morceau(j, am._attaque)
			v("  une onde non sautee fait mal", j.vie < vie and am._faiblesse == 0.0, vie - j.vie)
			# Et si l'on saute chaque onde, elle perd la mesure.
			j.vie = 900; vie = j.vie
			am._attaque += 1; am.recharge = 99.0
			am.global_position = j.global_position + Vector3(5, 0.3, 0)
			var fini := [false]
			var saute := func():
				while not fini[0]:
					await physics_frame
					for m in a.get_children():
						if m is MeshInstance3D and m.mesh is TorusMesh:
							var d = Vector2(m.global_position.x - j.global_position.x, m.global_position.z - j.global_position.z).length()
							if m.scale.x < d and d - m.scale.x < 2.2 and j.is_on_floor(): j.velocity.y = 7.0
			saute.call()
			await am._morceau(j, am._attaque)
			fini[0] = true
			v("  toutes les ondes sautees : elle flanche", am._faiblesse > 0.0, vie - j.vie)
		var min_vie = int(am.vie_max * am.SEUILS[tour + 1])
		for i in 80:
			if am.fini: break
			am.subir_degats(100, j.global_position); await physics_frame
		v("  elle s'arrete avant de tomber", am.fini and am.vie >= min_vie, "%d / %d" % [am.vie, am.vie_max])
		await t(2.5)
		v("  elle parle", gs.en_dialogue)
		if tour == 2: v("  le fruit du Tambour est pris", not Registre.libres().has("Fruit du Tambour"))
		await lire(gs, 2)
		await t(1.5)
		v("  elle repart", not is_instance_valid(am))
	v("l'histoire de l'amirale est finie", a.prochaine_rencontre() == 0 and gs.drapeaux.get("battant_vaincue", false))
	v("son fruit est libre", Registre.libres().has("Fruit du Tambour"))
	# --- L'autre fin : elle attend a la taverne
	gs.drapeaux.erase("battant_vaincue"); gs.drapeaux["battant_ralliee"] = true
	a._poser_severine(); await t(0.3)
	v("ralliee, elle attend a la taverne", is_instance_valid(a.severine))
	b.niveau = 4; gs.recruter("severine")
	v("elle peut etre recrutee", gs.a_dans_equipage("severine"))
	print("BILAN ", ok, " ok, ", rate, " rates")
	quit(0 if rate == 0 else 1)
