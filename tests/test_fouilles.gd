extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --fixed-fps 60 --path . -s res://tests/test_fouilles.gd -- histoire
## « histoire » : toute la quête des Pages de Pierre ; « lieux » : chaque pierre, porte et trace trouve sa place sur son île.
var ok := 0
var rate := 0
func v(nom, vrai, info = ""):
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s): await create_timer(s).timeout
func lire(gs, choix := 0):
	var tout := ""
	for i in 60:
		if not gs.en_dialogue: break
		if gs.attend_choix: gs.choisir(choix)
		else: gs.dialogue_suivant()
		await process_frame
	return tout
func attendre(condition: Callable, s := 6.0) -> bool:
	for i in int(s * 60):
		if condition.call(): return true
		await process_frame
	return false
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(280.0, true, false, true).timeout.connect(quit.bind(3))
	var gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 30: await physics_frame
	var j = get_first_node_in_group("joueur")
	var p = get_first_node_in_group("fouilles")
	v("le nœud des fouilles est là", p != null)
	if p == null: quit(1); return
	gs.obtenir_fruit("Fruit de l'Écume")
	await attendre(func(): return p.get_parent().get_node("Saga").pret, 20.0)
	if "lieux" in OS.get_cmdline_user_args(): await lieux(gs, j, p)
	else: await histoire(gs, j, p)
	print("BILAN ", ok, " ok, ", rate, " rate")
	quit(1 if rate else 0)


func lieux(gs, j, p):
	var F = load("res://scripts/fouilles.gd"); var Iles = load("res://scripts/iles.gd"); var Lieux = load("res://scripts/lieux.gd")
	gs.bateau_debloque = true; gs.drapeaux["archeologue"] = 3
	j.set_physics_process(false)
	var iles := {}
	for q in p._a_poser(): iles[p._a_poser()[q]["ile"]] = true
	for ile in iles:
		var c: Vector2 = Iles.ILES[ile]["position"]
		if ile == "orvelane": c += Vector2(-165, 110)
		j.global_position = Vector3(c.x, 60, c.y)
		await t(1.0)
		for k in 240:
			var reste := false
			for q in p._a_poser():
				if p._a_poser()[q]["ile"] == ile and not p._poses.has(q): reste = true
			if not reste: break
			await t(0.1)
		var bulle := []
		for g in get_nodes_in_group("interactif"):
			if g is Node3D and g.get_parent() != p and not p.is_ancestor_of(g): bulle.append(g)
		for q in p._a_poser():
			var f = p._a_poser()[q]
			if f["ile"] != ile: continue
			var n = p._poses.get(q)
			if n == null: v(q + " posé", false); continue
			var voulu = p._point(ile, f["ou"]); var derive := Vector2(n.position.x - voulu.x, n.position.z - voulu.z).length()
			var pres := ""
			for g in bulle:
				if g.global_position.distance_to(n.global_position) < f["rayon"] + 1.5: pres += g.name + "|" + str(g.get("materiau")) + "|" + g.get_script().resource_path.get_file() + " "
			for z in ([] if ile == "orvelane" else Lieux.zones(ile)):
				var d: float = Vector2(n.position.x - Iles.ILES[ile]["position"].x - z.x, n.position.z - Iles.ILES[ile]["position"].y - z.y).length()
				if z.z > 5.5 and d < z.z * 0.7 and not q in ["Philomene"]: pres += "zone(%.0f,%.0f r%.0f) " % [z.x, z.y, z.z]
			v(q, pres == "" and n.position.y > 0.9, "%s derive %.1f %s" % [n.position.snappedf(0.1), derive, pres])


func histoire(gs, j, p):
	var F = load("res://scripts/fouilles.gd"); var R = load("res://scripts/renommee.gd")
	# --- Toutes les données se tiennent
	var juste := true
	for i in F.SITES:
		if not ResourceLoader.exists("res://assets/textures/fresques/%s.png" % i): juste = false
	v("quinze pierres gravées", juste and F.SITES.size() == 15)
	juste = true
	for k in F.PORTES:
		for s in F.PORTES[k]["signes"]:
			var trouve := false
			for i in F.SITES:
				if F.SITES[i]["signe"][0] == s: trouve = true
			if not trouve: juste = false; print("signe inconnu ", s)
	v("chaque signe d'une porte s'apprend quelque part", juste)
	# --- Philomène
	v("personne avant le bateau", not p._a_poser().has("Philomene"))
	gs.bateau_debloque = true; j.global_position = Vector3(30, 5, -8)
	await attendre(func(): return is_instance_valid(p.archeologue) and p._poses.has("site_depart"), 10.0)
	var ph = p.archeologue
	v("Philomène campe près de la pierre", ph != null and ph.global_position.distance_to(p._poses["site_depart"].global_position) < 14.0)
	p._poses["site_depart"].interagir(j); await process_frame
	v("pas de fouille sans pinceau", not p._occupe)
	ph.interagir(j); await lire(gs); await process_frame
	v("elle donne le pinceau", gs.drapeaux.get("archeologue", 0) == 1)
	# --- La fouille, avec les vrais gestes
	p._poses["site_depart"].interagir(j)
	await attendre(func(): return p.get_parent().has_node("Fouille"))
	var e = p.get_parent().get_node_or_null("Fouille")
	v("l'écran s'ouvre", e != null)
	for k in 1200:
		if e.phase != 0: break
		e.brosser(Vector2(fmod(k * 0.0137, 1.0), 0.5 + 0.5 * sin(k * 0.11)))
		if k % 8 == 0: await process_frame
	await attendre(func(): return e.phase == 1, 3.0)
	v("la terre s'en va", e.phase == 1, e.propre())
	for k in 5: e.caler(k)
	await attendre(func(): return e.phase == 2, 4.0)
	v("les morceaux se recollent", e.phase == 2)
	var bon = F.SITES["depart"]["signe"][1]
	var juste_k := -1
	for k in 3:
		if e._reponses[k] == bon: juste_k = k
	e.repondre((juste_k + 1) % 3); await t(0.6)
	v("une erreur ne ferme rien", e.phase == 2)
	e.repondre(juste_k); await attendre(func(): return e.phase == 3, 4.0)
	v("le bon mot ouvre la page", e.phase == 3)
	e._finir(-1)
	await attendre(func(): return not p._occupe, 4.0)
	v("la page est dans le carnet", F.a_la_page("depart") and gs.drapeaux["archeologue"] == 2)
	v("la pierre est propre", p._poses["site_depart"]._gravure.get_shader_parameter("couverte") == 0.0)
	v("on peut la relire", "relire" in p._poses["site_depart"].texte_invite())
	await t(0.5); await lire(gs)
	ph.interagir(j); await lire(gs); await process_frame
	v("le carnet est à toi", gs.drapeaux["archeologue"] == 3)
	# --- À bord
	var b = get_first_node_in_group("barque_joueur"); b.ameliorer(3); await process_frame
	ph.interagir(j); await lire(gs, 0); await process_frame
	v("elle monte à bord", gs.a_dans_equipage("philomene"))
	await attendre(func(): return not is_instance_valid(p.archeologue), 2.0)
	v("elle quitte son camp", not is_instance_valid(p.archeologue))
	# --- Une porte
	v("porte des marées : signes inconnus", not F.PORTES["marees"]["signes"].all(func(s): return F.signes_connus().has(s)))
	p._occupe = true  # pas de révélation pendant qu'on remplit le carnet
	R.actualiser(); var garde = gs.stat("garde"); var prime = R.prime()
	for i in ["caillou", "dormeuse", "perchoir"]:
		if gs.en_dialogue: await lire(gs)
		p.ajouter_page(i, 0 if F.SITES[i].has("temoins") else -1)
	await process_frame; await lire(gs)
	v("trois pages et l'âge des Bâtisseurs parle", F.age_complet(0) and gs.stat("garde") > garde, gs.stat("garde") - garde)
	v("la prime le sait", (func(): R.actualiser(); return R.prime() > prime).call(), R.prime() - prime)
	p._occupe = false
	for i in F.SITES:
		if i in ["recif"]: F.etat()["pages"][i] = -1
	var Porte = load("res://scenes/world/porte_ancienne.gd")
	var porte = p._creer_porte("marees"); porte.position = Vector3(30, 1.5, -20); p._poses["porte_marees"] = porte; p.add_child(porte)
	await process_frame
	v("la porte est fermée", not porte.est_ouverte())
	porte.interagir(j); await attendre(func(): return p.get_parent().has_node("Serrure"))
	var s = p.get_parent().get_node_or_null("Serrure")
	v("la serrure s'ouvre", s != null)
	for x in ["mer", "demander", "porter"]: s.poser(x)
	await t(1.2); v("mauvais ordre : rien", not s.reussie)
	for x in F.PORTES["marees"]["signes"]: s.poser(x)
	await attendre(func(): return porte.est_ouverte(), 5.0)
	v("la bonne phrase ouvre", porte.est_ouverte())
	await t(3.0); v("la dalle est descendue", porte._dalle_porte.position.y < -2.0 and not is_instance_valid(porte._corps_porte))
	# --- Le mur des théories
	v("rien à relier sans indices", not p.relier("depart", "caillou"))
	var fils := 0
	for x in F.TRACES: F.etat()["traces"].append(x)
	for x in F.SITES: F.etat()["pages"][x] = F.etat()["pages"].get(x, 0)
	for f in F.FILS:
		if p.relier(F.FILS[f]["entre"][1], F.FILS[f]["entre"][0]): fils += 1
	v("tous les fils se tendent", fils == F.FILS.size(), fils)
	v("pas deux fois le même", not p.relier(F.FILS[F.FILS.keys()[0]]["entre"][0], F.FILS[F.FILS.keys()[0]]["entre"][1]))
	var c = load("res://scenes/ui/carnet_fouilles.gd").new(); root.add_child(c); await process_frame
	c.choisir("depart"); c.choisir("caillou")
	v("le carnet refuse un mauvais fil", "ne tient pas" in c._reponse.text); c.queue_free()
	# --- La révélation, la décision, la lettre
	v("quatre âges", p.histoire_complete())
	j.global_position = Vector3(8, 3, 45)
	await attendre(func(): return gs.en_dialogue, 12.0)
	v("Philomène comprend", gs.en_dialogue)
	await lire(gs, 2); await process_frame; await lire(gs)
	v("la décision reste", gs.drapeaux.get("verite", -1) == 2 and gs.drapeaux.get("verite_gardee", false))
	p._calme = 100.0
	await attendre(func(): return gs.en_dialogue, 4.0); await lire(gs)
	v("une lettre grise arrive", gs.drapeaux.get("registre_se_montre", false))
	# --- La sauvegarde
	gs.sauvegarder(true); var avant = F.nombre_de_pages(); gs.drapeaux.erase("fouilles"); gs.charger(); await process_frame
	v("tout est sauvegardé", F.nombre_de_pages() == avant and F.etat()["fils"].size() == fils, F.nombre_de_pages())
	F.etat()["pages"]["depart"] = F.etat()["pages"]["depart"]
	v("les pages relues sont vues comme lues", F.a_la_page("depart") and F.croyance() != null)
