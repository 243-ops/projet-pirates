extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --path . -s res://tests/test_pouvoir.gd
## Toutes les règles du pouvoir : tirs, trajectoires, traces, déclencheurs, réactions, stèles, techniques.
var ok := 0
var rate := 0
func v(nom, vrai, info = ""):
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s): await create_timer(s, true, true).timeout
func tirs() -> Array: return current_scene.get_children().filter(func(n): return n is RigidBody3D and "trajectoire" in n and not n.is_queued_for_deletion())
func vider():
	for n in tirs(): n.queue_free()
	for g in ["nappe", "piege_pouvoir"]:
		for n in get_nodes_in_group(g): n.queue_free()
	# Le pirate a repris son souffle : chaque essai part avec une barre de pouvoir pleine.
	var pirate = get_first_node_in_group("joueur")
	if pirate: pirate.essence.energie = pirate.essence.maximum()
	await process_frame
func ennemi(m, lieu):
	var b = load("res://scenes/ennemis/bandit.tscn").instantiate()
	b.vie_max = 5000; b.vitesse = 0.0; b.degats = 0; b.position = lieu; m.add_child(b)
	return b
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(100.0, true, false, true).timeout.connect(quit.bind(3))
	var gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 12: await physics_frame
	var m = current_scene; var j = get_first_node_in_group("joueur")
	# Une grande dalle au large, loin de tout.
	var dalle := StaticBody3D.new(); var f := CollisionShape3D.new(); var b := BoxShape3D.new()
	b.size = Vector3(80, 1, 80); f.shape = b; dalle.add_child(f); m.add_child(dalle); dalle.position = Vector3(0, 40, 700)
	gs.obtenir_fruit("Fruit de l'Écume"); await t(0.3)
	j.global_position = Vector3(0, 41, 700); j.pivot.rotation = Vector3.ZERO; await t(0.4)
	var p = j.pouvoir; var P = p.get_script()
	v("regles fermees au depart", not p.changer("trajectoire") and not p.changer("trace"))
	for i in 5: p.changer("forme")
	v("formes connues : 3", p.forme == 2, p.forme); p.appliquer_regles({})
	for id in P.DECOUVERTES: gs.drapeaux["regle_" + id] = true
	var vues := {}
	for i in 5: p.changer("forme"); vues[p.forme] = true
	v("5 formes une fois apprises", vues.size() == 5); p.appliquer_regles({})
	p.changer("trajectoire", -1); v("sens inverse", p.trajectoire == 3); p.appliquer_regles({})
	# Formes
	var mechant = ennemi(m, Vector3(0, 41, 692)); await t(0.3)
	j.verrou = mechant
	p.forme = 3; j.utiliser_pouvoir(); v("couronne : 8 tirs", tirs().size() == 8, tirs().size()); await t(0.5); await vider()
	var vie: int = mechant.vie; j.recharge_pouvoir = 0.0; p.forme = 4; j.utiliser_pouvoir(); await t(1.6)
	v("pluie touche", mechant.vie < vie, vie - mechant.vie); await vider()
	# Chercheuse : on tire à côté, elle tourne.
	p.appliquer_regles({"trajectoire": 1}); vie = mechant.vie
	load("res://scripts/powers/lanceur.gd").salve(j, p, j.global_position + Vector3.UP, Vector3(0.6, 0, -1).normalized(), Vector3.ZERO, 1.0)
	await t(1.2); v("chercheuse touche", mechant.vie < vie, vie - mechant.vie); await vider()
	# Retour
	p.appliquer_regles({"trajectoire": 2}); vie = mechant.vie; j.recharge_pouvoir = 0.0; j.utiliser_pouvoir(); j.recharge_pouvoir = 9.0
	await t(1.6); v("retour rattrape", j.recharge_pouvoir == 0.0 and mechant.vie < vie, j.recharge_pouvoir); await vider()
	# Orbite
	p.appliquer_regles({"trajectoire": 3}); mechant.global_position = Vector3(0, 41, 697.4); vie = mechant.vie; j.utiliser_pouvoir()
	await t(3.0); v("orbite touche plusieurs fois", vie - mechant.vie >= 2 * int(p.degats_de_base() * 0.6), vie - mechant.vie)
	for i in 9: j.recharge_pouvoir = 0.0; j.utiliser_pouvoir()
	await process_frame; v("orbites limitees", get_nodes_in_group("orbite").size() <= 6, get_nodes_in_group("orbite").size()); await vider()
	# Traces
	mechant.global_position = Vector3(0, 41, 692)
	p.appliquer_regles({"trace": 1}); j.recharge_pouvoir = 0.0; j.utiliser_pouvoir(); await t(0.7)
	v("nappe posee", get_nodes_in_group("nappe").size() == 1, get_nodes_in_group("nappe").size()); vie = mechant.vie
	mechant.global_position = get_nodes_in_group("nappe")[0].global_position if get_nodes_in_group("nappe") else Vector3.ZERO
	await t(1.6); v("nappe blesse", mechant.vie < vie, vie - mechant.vie); await vider()
	mechant.global_position = Vector3(0, 41, 692)
	p.appliquer_regles({"trace": 2}); j.recharge_pouvoir = 0.0; j.utiliser_pouvoir(); await t(0.42)
	v("eclats : 4 petits tirs", tirs().size() >= 3, tirs().size()); await vider()
	# Déclencheurs
	p.appliquer_regles({"declencheur": 1}); j.recharge_pouvoir = 0.0; Input.action_press("pouvoir"); j.utiliser_pouvoir(); await t(0.6)
	v("charge en cours", j.charge > 0.3 and tirs().is_empty(), j.charge); await t(0.7); Input.action_release("pouvoir"); await t(0.1)
	v("charge relachee : gros tir", tirs().size() == 1 and tirs()[0].largeur == 2.0, tirs().size()); await vider()
	p.appliquer_regles({"declencheur": 2}); j.verrou = null; mechant.global_position = Vector3(0, 41, 680); vie = mechant.vie
	for i in 5: j.recharge_pouvoir = 0.0; j.utiliser_pouvoir()
	await process_frame; v("3 pieges au plus", get_nodes_in_group("piege_pouvoir").size() == 3); await t(0.7)
	mechant.global_position = get_nodes_in_group("piege_pouvoir")[0].global_position + Vector3(1.5, 0, 0)
	await t(0.8); v("piege declenche", mechant.vie < vie, vie - mechant.vie); await vider()
	# Réactions
	mechant._attente_reaction = 0.0; mechant.gele = 2.0; vie = mechant.vie
	mechant.subir_attaque({"degats": 10, "origine": j.global_position, "perforant": true, "effets": []})
	v("brise", vie - mechant.vie == 18, vie - mechant.vie)
	mechant._attente_reaction = 0.0; mechant.poison = 3.0; mechant.subir_attaque({"degats": 10, "origine": j.global_position, "effets": ["brulure"]})
	v("deflagration", mechant.poison == 0.0)
	mechant._attente_reaction = 0.0; mechant.mouille = 3.0; vie = mechant.vie; mechant.subir_attaque({"degats": 10, "origine": j.global_position, "effets": ["foudre"]})
	v("electrocution", vie - mechant.vie == 15, vie - mechant.vie)
	# Affinité, coût, techniques
	p.appliquer_regles({}); var d0: int = p.degats_de_base(); var c0: float = p.cout(); p.forme = 2
	v("affinite eau + vague", p.affinite_active() and p.degats_de_base() > d0); p.explose = true; v("cout augmente", p.cout() > c0, p.cout())
	j.techniques = []; j.enregistrer_technique(); j.enregistrer_technique(); v("pas de doublon", j.techniques.size() == 1)
	j.techniques[0]["nom"] = "Mon coup"; j.techniques[0]["baptisee"] = true
	for i in 16: j.progresser_technique(p.regles())
	v("maitrise 1", j.niveau_maitrise(0) == 1); j.changer_de_fruit("Fruit de l'Orage"); v("nom garde", j.techniques[0]["nom"] == "Mon coup")
	# Déferlante
	j.remplir_deferlante(200.0); j.declencher_deferlante(); v("deferlante", j.deferlante_active > 8.0 and j.deferlante == 0.0)
	await create_timer(0.6, true, false, true).timeout
	# Stèle : l'épreuve complète, avec de vrais tirs
	mechant.queue_free(); gs.drapeaux.erase("regle_chercheuse"); p.appliquer_regles({})
	var s = load("res://scenes/world/epreuve.gd").new(); s.id_regle = "chercheuse"; s.position = Vector3(0, 41, 680); m.add_child(s); await t(0.4)
	s.interagir(j); v("epreuve lancee", s.restant > 0.0 and s.cristaux.size() == 3)
	for i in 3:
		var c = s.cristaux[i]; j.global_position = c.global_position + Vector3(0, 0, 6)
		if i == 0:
			p.appliquer_regles({"forme": 1, "vitesse": 10}); load("res://scripts/powers/lanceur.gd").salve(j, p, j.global_position + Vector3.UP * 1.2, Vector3.FORWARD, Vector3.ZERO, 1.0)
			await t(0.9); v("mauvaise regle refusee", not c.allume)
		var regles := {}
		for cle in c.condition: regles[cle] = c.condition[cle]
		p.appliquer_regles(regles); load("res://scripts/powers/lanceur.gd").salve(j, p, j.global_position + Vector3.UP * 1.2, Vector3.FORWARD, Vector3.ZERO, 1.0)
		await t(0.9)
	v("regle apprise", s.reussie and P.est_connue("chercheuse"))
	# Sauvegarde
	j._choisir_technique(-1); p.appliquer_regles({"forme": 4, "trace": 1, "trajectoire": 1, "eventail": true}); gs.sauvegarder(); p.appliquer_regles({}); gs.charger(); await t(0.2)
	p = j.pouvoir; v("sauvegarde des regles", p.forme == 4 and p.trace == 1 and p.trajectoire == 1 and p.eventail and j.techniques[0]["nom"] == "Mon coup")
	var steles := get_nodes_in_group("epreuve").filter(func(e): return e != s)
	print("  steles dans le monde : ", steles.size())
	Engine.time_scale = 1.0
	print("BILAN POUVOIR ", ok, " ok, ", rate, " rates"); quit()
