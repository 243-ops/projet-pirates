extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --fixed-fps 60 --path . -s res://tests/test_recit.gd
## Joue toute la quête principale, étape par étape, comme le ferait un joueur.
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
	create_timer(240.0, true, false, true).timeout.connect(quit.bind(3))
	var gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 30: await physics_frame
	var j = get_first_node_in_group("joueur")
	gs.obtenir_fruit("Fruit de l'Écume")
	var s = get_first_node_in_group("saga")
	var Recit = load("res://scripts/recit.gd")
	v("cloches posees", s.cloches.size() == Recit.CLOCHES.size(), s.cloches.size())
	for id in s.cloches:
		var c = s.cloches[id]
		v("  cloche " + id, c.global_position.y > 0.8 and c.verrou != "", c.global_position.snapped(Vector3.ONE * 0.1))
	v("rien avant l'equipage", not gs.drapeaux.has("saga"))
	get_first_node_in_group("barque_joueur").niveau = 2
	gs.recruter("lina"); await t(1.0)
	v("le recit commence", gs.drapeaux.get("saga", "") == Recit.ETAPES[0]["id"])
	gs.ajouter_or(500)
	# « -- debut » s'arrête avant le chapitre 9, « -- finale » y commence : deux moitiés à lancer en même temps.
	var partie := " ".join(OS.get_cmdline_user_args())
	if partie == "finale":
		s._passer_a("regente"); await t(0.5)
	for e in Recit.ETAPES:
		if partie == "finale" and e["chapitre"] < 9: continue
		if partie == "debut" and e["chapitre"] >= 9: break
		if gs.drapeaux.get("saga", "") != e["id"]:
			v("etape " + e["id"], false, "bloque a " + str(gs.drapeaux.get("saga"))); break
		var ou: Vector3 = s._lieu(e)
		if not e.get("existant", false): v("  lieu " + e["id"], ou.y > 0.8 and ou.y < 60.0, ou.snapped(Vector3.ONE * 0.1))
		j.vie = 900
		match e["genre"]:
			"parler", "apporter":
				if e["ile"] == "orvelane":
					var roy = current_scene.get_node("Ile_orvelane")
					j.global_position = ou + Vector3.UP; await roy.tout_preparer(ou); await t(1.5)
				var p = s._personnage
				v("  quelqu'un " + e["id"], p != null and p.nom == e["qui"])
				if p == null: break
				p.interagir(j); await lire(gs)
				if e["genre"] == "apporter":
					v("  attend les materiaux", gs.drapeaux["saga"] == e["id"])
					for m in e["materiaux"]: gs.inventaire[m] = e["materiaux"][m]
					p.interagir(j); await lire(gs)
				await t(0.2); await lire(gs)
			"cloche", "concert":
				var c = s.cloches[e["cloche"]]
				v("  sonne " + e["id"], c.verrou == "")
				c.interagir(j); await t(2.6)
				if e["genre"] == "concert":
					for i in 60:
						if gs.en_dialogue: break
						await t(0.5)
					v("  aubemer remontee", s.aubemer != null and s.aubemer.visible and absf(s.aubemer.position.y) < 0.01)
					v("  sur la carte", load("res://scripts/iles.gd").connues().has("aubemer"))
				await lire(gs); await t(0.1)
			"chef":
				var chef = s._poses[0]
				v("  chef " + e["id"], chef.nom == "La Commodore Sourdine" and chef.vie_max > 500)
				chef.phase = 2
				chef._signature(j, 0); await t(1.0)
				chef.subir_degats(99999, chef.global_position + Vector3.FORWARD); await t(3.2)
			"combat":
				s._lancer_combat(e); await physics_frame
				var groupe = s._poses.duplicate()
				v("  ennemis " + e["id"], groupe.size() == s._restants and groupe.size() >= 1, groupe.size())
				for b in groupe:
					b.subir_degats(99999, b.global_position + Vector3.FORWARD)
				await t(1.6)
			"ramasser":
				var objets = s._poses.duplicate()
				v("  objets " + e["id"], objets.size() == e["nombre"] and objets.all(func(o): return o.global_position.y > 0.8))
				for o in objets: o.interagir(j); await process_frame
				await t(0.1); await lire(gs); await t(0.1)
			"suite":
				var f = s._suite.duplicate()
				var faux = f[e["ordre"][1]]; faux.interagir(j); await t(0.7)
				v("  mauvais ordre", not faux.allume)
				for k in e["ordre"]: f[k].interagir(j); await process_frame
				await t(0.1)
		v("etape " + e["id"], gs.drapeaux.get("saga", "") != e["id"])
	if partie == "debut":
		terminer()
		return
	v("recit fini", gs.drapeaux.get("saga", "") == "fin", s.carnet().size())
	v("la mer chante", gs.drapeaux.get("mer_chante", false) and s.aubemer.cite.cloche.verrou == "")
	s.aubemer.cite.briser(true); await t(1.2)
	v("mere-cloche brisee", s.aubemer.cite.cloche.position.y < 14.5)
	v("carnet complet", s.carnet().size() == Recit.CHAPITRES.size())
	terminer()


func terminer() -> void:
	print("%d reussis, %d rates" % [ok, rate])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	quit(0 if rate == 0 else 1)
