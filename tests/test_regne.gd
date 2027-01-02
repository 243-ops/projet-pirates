extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --fixed-fps 60 --path . -s res://tests/test_regne.gd -- <regles | terrain> [royaume]
## Gouverner Orvelane : les cartes, les jours, les audiences, les voisins, les découvertes, l'écran ; puis les chantiers dans le pays,
## la bataille dans la cour et la table de la salle du trône.
## Le royaume essayé (2e argument : `-- terrain valcendre`).
var qui := "orvelane"
var ok := 0
var rate := 0
var gs: Node
var m: Node
var j: Node3D
var roy: Node3D
var c: Node3D
var D: GDScript
var r: Node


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
	r = m.get_node("Regne_" + qui)
	gs.pieces_or = 5000
	# Elle ne meurt pas pendant le test.
	j.set_collision_layer_value(1, true)
	j.global_position = roy.to_global(Vector3(roy.Donnees.LIEUX["chateau"]["centre"].x, 75, roy.Donnees.LIEUX["chateau"]["centre"].y))
	await roy.tout_preparer(j.global_position)
	for cle in roy.lieux: roy.lieux[cle].peupler(true)
	await t(0.8)
	await va(c.dans_la_cour(Vector2(0, 8)))
	match OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "regles":
		"regles": await les_regles()
		"terrain": await le_terrain()
	print("RESULTAT : %d OK, %d RATE" % [ok, rate])
	quit(0 if rate == 0 else 1)



func carte(lieu: String, id_: String) -> Dictionary:
	for k in r.cartes(lieu):
		if k["id"] == id_: return k
	return {}


func bouton(ec: Node, nom: String) -> Button:
	return ec.find_child(nom, true, false) as Button


# --- Les règles, et l'écran ------------------------------------------------------------

func les_regles() -> void:
	v("pas de règne sans couronne", not r.actif())
	c.etat()["decision"] = "partagee"
	v("la couronne ouvre le règne", r.actif() and r.avoir("moral") == r.R.DEPART["partagee"]["moral"])
	v("un seul ordre le premier jour", r.ordres() == 1 and r.jour() == 1)
	# Les données tiennent debout : images, quinze mots, coûts.
	var sans := []
	var nombre := 0
	for l in r.R.LIEUX:
		for o in r.R.LIEUX[l]["ouvrages"]:
			nombre += 1
			if not image(o["id"]): sans.append(o["id"])
	for a in r.R.ACTIONS.keys() + r.R.ACTIONS_ENNEMI.keys():
		if not image("action_" + a) and not image("action_" + a, "orvelane"): sans.append(a)
	for d in r.R.DECOUVERTES:
		for p in d["pas"]:
			if not image(p["id"]): sans.append(p["id"])
	v("trente ouvrages, chaque carte a son image", nombre == 30 and sans.is_empty(), sans)
	var longs := []
	for a in r.R.AUDIENCES:
		if a["texte"].split(" ").size() > 20 or a["reponses"].size() != 3: longs.append(a["id"])
	v("audiences courtes, trois réponses", longs.is_empty(), longs)
	# Une carte.
	var k: Dictionary = r.cartes("port")[0]
	var avant: int = r.avoir("or")
	r.donner("or", 300)
	var gain: int = r.par_jour("or") + r.par_jour("nourriture") + r.par_jour("savoir") + r.defense()
	v("trois cartes par lieu", r.cartes("port").size() == 3)
	v("une carte se joue", r.jouer(k) != "" and r.ordres() == 0 and r.en_chantier(k["id"]), k["id"])
	v("elle coûte son prix", r.avoir("or") == avant + 300 - r.prix(k))
	v("plus d'ordre : on ne peut plus", r.empeche(r.cartes("chateau")[0]) != "" and r.jouer(r.cartes("chateau")[0]) == "")
	v("elle ne se rejoue pas", carte("port", k["id"]).is_empty())
	# Un jour passe.
	var tresor: int = r.avoir("or")
	var attendu: int = r.par_jour("or")
	r.nouveau_jour()
	v("le lendemain c'est bâti", r.bati(k["id"]) and r.jour() == 2 and r.ordres() == 1)
	v("le trésor a grossi", r.avoir("or") == tresor + attendu, [tresor, attendu, r.avoir("or")])
	v("l'ouvrage rapporte", r.par_jour("or") + r.par_jour("nourriture") + r.par_jour("savoir") + r.defense() > gain)
	for i in 5: r.nouveau_jour()
	v("trois ordres en réserve au plus", r.ordres() == 3)
	# Minuit à l'horloge du monde.
	var cycle = m.get_node("CycleJour")
	var jour: int = r.jour()
	cycle.heure = 23.9; await t(0.2); cycle.heure = 0.1; await t(0.2)
	v("minuit change le jour", r.jour() == jour + 1, [jour, r.jour()])
	r.finir_la_journee(); await t(0.3)
	v("finir la journée : un seul jour", r.jour() == jour + 2 and absf(cycle.heure - 7.0) < 0.5, [r.jour(), cycle.heure])
	# Les audiences : chaque réponse de chacune.
	var bon := true
	for a in r.R.AUDIENCES:
		for n in 3:
			r.etat()["audience"] = a["id"]
			var x: Dictionary = r.audience()
			bon = bon and x["qui"] != "" and x["reponses"].size() == 3 and r.repondre(n) != "" and r.audience().is_empty()
	v("chaque audience répond", bon)
	# L'attaque.
	r.etat()["audience"] = "raid"
	r.etat()["bati"] = {}
	r.etat()["moral"] = 50
	r.repondre(1)
	v("sans défense la garde recule", r.avoir("moral") < 50 and int(r.etat()["victoires"]) == 0)
	r.etat()["bati"] = {"batterie": 1, "garde": 1, "remparts": 1, "signaux": 1}
	r.etat()["audience"] = "raid"
	v("bien défendu elle tient", r.defense() >= r.menace(), [r.defense(), r.menace()])
	r.repondre(1)
	v("une victoire de plus", int(r.etat()["victoires"]) == 1)
	# Les voisins.
	r.donner("or", 5000)
	r.etat()["ordres"] = 3
	var ami: String = r.R.VOISINS.keys()[0]
	var amitie: int = r.etat()["amities"][ami]
	v("trois cartes au plus chez un voisin", r.cartes(ami).size() in [1, 2, 3])
	for essai in 30:
		r.etat()["ordres"] = 3
		for a in r.cartes(ami):
			if r.empeche(a) == "": r.jouer(a)
	v("l'amitié mène à l'alliance", int(r.etat()["amities"][ami]) > amitie and ami + ":alliance" in r.etat()["traites"], r.etat()["traites"])
	r.etat()["ordres"] = 3
	v("l'ennemi a ses cartes", r.cartes("amiraute").size() > 0)
	# Les découvertes.
	v("pas à pas", r.empeche_decouverte(0, 1) != "" and not r.decouvrir(0, 1))
	r.donner("savoir", 500)
	v("apprendre", r.decouvrir(0, 0) and r.empeche_decouverte(0, 0) == "su")
	# Le conseil, et la régente seule.
	r.etat()["bati"] = {}
	v("le conseil montre un lieu", r.conseil().has("carte") and r.conseil()["mot"] != "", r.conseil()["mot"])
	r.laisser_gouverner(true)
	r.etat()["raid"] = 999; r.etat()["prochaine"] = 999
	for i in 12: r.nouveau_jour()
	v("elle gouverne seule", r.etat()["bati"].size() >= 6, r.etat()["bati"].size())
	r.laisser_gouverner(false)
	# Une partie entière en suivant le conseil : elle doit pouvoir se gagner.
	gs.drapeaux.erase("regnes")
	r.laisser_gouverner(false)
	var jours := 0
	while r.etat()["buts"].is_empty() and jours < 80:
		while r.conseil().has("carte") and r.jouer(r.conseil()["carte"]) != "": pass
		for ch in 3:
			for p in 3: r.decouvrir(ch, p)
		r.nouveau_jour(); jours += 1
		if not r.audience().is_empty(): r.repondre(1)
	v("en suivant le conseil, un grand règne", not r.etat()["buts"].is_empty(), "%s en %d jours" % [r.etat()["buts"], jours])
	v("sans disette ni révolte", r.avoir("nourriture") > 0 and r.avoir("moral") > 30, [r.avoir("nourriture"), r.avoir("moral")])
	# La bourse.
	gs.pieces_or = 150
	v("offrir et puiser", r.offrir(100) and gs.pieces_or == 50 and not r.offrir(100) and r.puiser(100) and gs.pieces_or == 150)
	# Sauver et recharger.
	r.etat()["jour"] = 42
	gs.sauvegarder(true)
	r.etat()["jour"] = 1
	gs.charger(); await t(0.3)
	v("la sauvegarde garde le règne", r.jour() == 42 and typeof(r.jour()) == TYPE_INT)
	await l_ecran()


func l_ecran() -> void:
	gs.drapeaux.erase("regnes")
	r.etat()["audience"] = r.R.AUDIENCES[0]["id"]
	r.etat()["ordres"] = 2
	r.donner("or", 400)
	m.ouvrir_table(qui)
	var ec: Node = null
	for i in 20:
		await process_frame
		ec = m.get_node_or_null("TableRoyaume")
		if ec: break
	v("l'écran s'ouvre, le jeu attend", ec != null and paused and not m.get_node("HUD").visible)
	await t(1.3)
	v("le visiteur est reçu", ec._visite.visible and bouton(ec, "Reponse_2") != null)
	bouton(ec, "Reponse_1").pressed.emit(); await t(0.2)
	v("sa réponse s'affiche", r.audience().is_empty() and ec._visite.visible)
	ec._finir_visite(); await t(0.1)
	v("dix épingles", ec._epingles.size() == 10 and ec._epingles["port"].visible)
	v("le conseil a son bouton", bouton(ec, "Conseil") != null)
	ec._epingles["port"].pressed.emit(); await t(0.5)
	var c0: Button = bouton(ec, "Carte_criee")
	v("les cartes se lèvent", c0 != null and ec._main.visible)
	c0.pressed.emit(); await t(0.2)
	v("la carte se joue au clic", r.en_chantier("criee") and r.ordres() == 1)
	ec._ouvrir_onglet(1); await t(0.1)
	v("neuf découvertes", ec.find_children("Savoir_*", "Button", true, false).size() == 9)
	r.donner("savoir", 50)
	ec._ouvrir_onglet(2); await t(0.1)
	v("la page du règne", bouton(ec, "Offrir") != null and bouton(ec, "Seul") != null)
	ec._ouvrir_onglet(0)
	r.etat()["prochaine"] = 99; r.etat()["raid"] = 99
	bouton(ec, "Nuit").pressed.emit(); await t(1.6)
	v("la nuit passe", r.jour() == 2 and r.bati("criee"), r.jour())
	# Chaque lieu et chaque voisin s'affiche.
	for l in ec._epingles:
		ec._choisir(l); await process_frame
	v("tous les lieux s'ouvrent", ec._main.visible)
	ec.partir(); await t(0.8)
	v("on repart jouer", not paused and m.get_node_or_null("TableRoyaume") == null and m.get_node("HUD").visible and not root.disable_3d)
	# Depuis la carte du monde.
	var carte_ = m.get_node("Carte")
	carte_.ouvrir()
	v("de loin, rien sans la volière", not carte_._gouverner.visible)
	carte_.fermer()
	r.etat()["bati"]["voliere"] = 1
	carte_.ouvrir()
	v("la volière permet de gouverner de loin", carte_._gouverner.visible)
	# Deux royaumes couronnés : la carte propose celui que l'on montre.
	var autre: Node = m.get_node("Regne_" + ("valcendre" if qui == "orvelane" else "orvelane"))
	gs.drapeaux["couronnes"][autre.id] = {"acte": "fini", "decision": "prise"}
	autre.etat()["bati"]["voliere"] = 0
	var montres := []
	for x in [autre, r]:
		carte_._survoler(carte_._vers_carte(carte_.Iles.ILES[x.id]["position"]))
		montres.append(carte_._propose == x and carte_._gouverner.text.contains(x.R.NOM))
	v("à deux royaumes, on choisit en montrant", montres == [true, true], montres)
	gs.drapeaux["couronnes"].erase(autre.id)
	carte_._ouvrir_la_table(); await t(0.4)
	v("la table s'ouvre depuis la carte", m.get_node_or_null("TableRoyaume") != null and not carte_.fond.visible)
	m.get_node("TableRoyaume").partir(); await t(0.8)


# --- Dans le pays ----------------------------------------------------------------------

func le_terrain() -> void:
	c.etat()["acte"] = "fini"
	c.etat()["decision"] = "prise"
	await t(0.6)
	v("trente places trouvées", roy.ouvrages.size() == 30, roy.ouvrages.size())
	var serres := []
	var cles: Array = roy.ouvrages.keys()
	for a in cles.size():
		for b in range(a + 1, cles.size()):
			var x: Dictionary = roy.ouvrages[cles[a]]; var y: Dictionary = roy.ouvrages[cles[b]]
			if Vector2(x["place"].x - y["place"].x, x["place"].z - y["place"].z).length() < (x["fiche"]["rayon"] + y["fiche"]["rayon"]) * 0.8: serres.append([cles[a], cles[b]])
	v("aucun ne se marche dessus", serres.is_empty(), serres)
	# On bâtit tout : échafaudage d'abord, bâtiment ensuite.
	r.etat()["jour"] = 3
	r.etat()["bati"]["garde"] = 3
	roy.suivre_le_regne(); await t(0.3)
	var n: Node3D = roy.get_node_or_null("Ouvrage_garde")
	v("un chantier s'ouvre", n != null and n.get_child_count() > 0)
	for cle in cles: r.etat()["bati"][cle] = 1
	roy.suivre_le_regne(); await t(0.5)
	v("les trente bâtiments se dressent", roy.find_children("Ouvrage_*", "", false, false).size() == 30)
	# La bataille dans la cour.
	var b = m.get_node("Bataille_" + qui)
	await va(c.dans_la_cour(Vector2(0, 8)))
	r.etat()["bataille"] = 7
	await t(2.0)
	v("les hommes gris arrivent", b.is_in_group("bataille_regne") and b._troupe.size() == 5, b._troupe.size())
	await abattre(b._troupe); await t(0.8)
	v("une deuxième ligne", b._troupe.filter(func(x): return is_instance_valid(x) and not x.mort).size() == 2)
	await abattre(b._troupe); await t(0.8)
	v("la cour est libre", int(r.etat()["bataille"]) == 0 and int(r.etat()["victoires"]) == 1 and not b.is_in_group("bataille_regne"))
	r.etat()["bataille"] = 5
	await t(2.0)
	v("une autre attaque", b.is_in_group("bataille_regne"))
	var moral: int = r.avoir("moral")
	gs.joueur_reapparu.emit(); await t(0.5)
	v("perdue, le royaume s'en remet", int(r.etat()["bataille"]) == 0 and r.avoir("moral") < moral)
	# La table dans la salle du trône.
	c._porte.interagir(j)
	for i in 60:
		await t(0.25)
		if is_instance_valid(c.salle) and c.salle.is_inside_tree() and c.salle.get_node_or_null("TableDuRoyaume"): break
	var table = c.salle.get_node_or_null("TableDuRoyaume") if is_instance_valid(c.salle) else null
	v("la table est dans la salle", table != null)
	if table:
		v("la maquette porte les ouvrages", table.get_child_count() == 1)
		v("elle appelle à gouverner", table.texte_invite().begins_with("E : gouverner"), table.texte_invite())
		table.interagir(j); await t(0.5)
		v("E ouvre la table", m.get_node_or_null("TableRoyaume") != null)
		m.get_node("TableRoyaume").partir(); await t(0.8)
		v("et on revient dans la salle", not paused and is_instance_valid(c.salle))


func image(nom: String, pays := "") -> bool:
	return ResourceLoader.exists("res://assets/textures/regne/%s/%s.webp" % [pays if pays else qui, nom])
