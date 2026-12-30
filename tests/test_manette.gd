extends SceneTree
## Manette : détection, noms des boutons, textes, règles avec LB, dialogues, menus et carte.
## godot --headless --path . -s res://tests/test_manette.gd
var ok := 0
var rates := 0
var M: GDScript

func v(nom: String, vrai: bool, detail = ""):
	if vrai: ok += 1
	else:
		rates += 1
		print("RATÉ : ", nom, " ", detail)

func bouton(b: int, bas: bool):
	var e := InputEventJoypadButton.new()
	e.button_index = b; e.pressed = bas; e.pressure = 1.0 if bas else 0.0
	Input.parse_input_event(e); Input.flush_buffered_events()
	for i in 3: await process_frame
	await physics_frame

func hud_visible() -> bool:
	return current_scene.get_node("HUD").visible and get_first_node_in_group("joueur").can_process()

func appui(b: int):
	await bouton(b, true)
	await bouton(b, false)

func axe(a: int, x: float):
	var e := InputEventJoypadMotion.new()
	e.axis = a; e.axis_value = x
	Input.parse_input_event(e); Input.flush_buffered_events()
	await process_frame

func touche(k: int):
	for bas in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k; e.keycode = k; e.pressed = bas
		Input.parse_input_event(e); Input.flush_buffered_events()
		await process_frame

func _initialize():
	await process_frame
	M = load("res://scripts/manette.gd")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	var gs = root.get_node("GameState"); gs.titre_vu = false
	change_scene_to_file("res://scenes/main.tscn")
	for i in 40: await process_frame
	# Du bureau au jeu, sans clavier ni souris.
	v("titre : bouton choisi", root.gui_get_focus_owner() != null and root.gui_get_focus_owner().text == "Prendre le large", root.gui_get_focus_owner())
	await appui(JOY_BUTTON_A)
	for i in 80: await process_frame
	var creation = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("_valider"))
	v("création ouverte", creation.size() == 1)
	for i in 9: await appui(JOY_BUTTON_DPAD_DOWN)
	v("le champ du nom ne retient pas la manette", root.gui_get_focus_owner() is Button, root.gui_get_focus_owner())
	await appui(JOY_BUTTON_START)
	for i in 80: await process_frame
	v("Options : prendre la mer", not is_instance_valid(creation[0]) and hud_visible() and gs.a_une_sauvegarde())
	M.active = false
	gs.get_node("Manette")._rafraichir_textes()
	for i in 10: await physics_frame
	var j = get_first_node_in_group("joueur")
	var hud = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("afficher_message"))[0]
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Marques.
	v("marques", M.famille_de("PS5 Controller") == 1 and M.famille_de("Nintendo Switch Pro Controller") == 2 and M.famille_de("Xbox Series Controller") == 0)
	# Les textes suivent l'appareil.
	gs.invite_change.emit("E : ouvrir le coffre")
	v("clavier au départ", not M.active and hud.invite.text == "E : ouvrir le coffre", hud.invite.text)
	await axe(JOY_AXIS_LEFT_Y, -1.0)
	v("manette repérée", M.active)
	v("invite traduite", hud.invite.text == "RB : ouvrir le coffre", hud.invite.text)
	var z: float = j.global_position.z
	var x0: Vector3 = j.global_position
	for i in 30: await physics_frame
	v("le stick fait marcher", j.global_position.distance_to(x0) > 1.0, j.global_position - x0)
	await appui(JOY_BUTTON_LEFT_STICK)
	v("L3 lance la course", j.course_manette)
	await axe(JOY_AXIS_LEFT_Y, 0.0)
	for i in 5: await physics_frame
	v("la course s'arrête", not j.course_manette)
	await touche(KEY_SHIFT)
	v("retour au clavier", not M.active and hud.invite.text == "E : ouvrir le coffre", hud.invite.text)
	# Aucune touche du clavier ne doit rester dans les phrases types.
	M.active = true
	for t in [["Monte à bord avec E. ZQSD pour naviguer, clic gauche pour tirer au canon, E près d'une côte pour débarquer.", "Monte à bord avec RB. Stick gauche pour naviguer, Y pour tirer au canon, RB près d'une côte pour débarquer."],
			["Règle (touche 2)", "Règle (LB + B)"], ["sur ta carte (M).", "sur ta carte (Affichage)."], ["Tu découvres l'ÎLE : Touche la stèle", "Tu découvres l'ÎLE : Touche la stèle"]]:
		v("traduction", M.traduire(t[0]) == t[1], M.traduire(t[0]))
	# LB maintenu : les règles du pouvoir.
	gs.obtenir_fruit("")
	for i in 5: await physics_frame
	var p = j.pouvoir
	var taille: float = p.taille
	await bouton(JOY_BUTTON_LEFT_SHOULDER, true)
	v("LB ouvre les règles", M.regles_tenues)
	await appui(JOY_BUTTON_B)
	v("LB + B change la taille", p.taille != taille, p.taille)
	v("sans roulade", j.esquive <= 0.0)
	await appui(JOY_BUTTON_A)
	v("LB + A ne fait pas sauter", j.velocity.y <= 0.5, j.velocity.y)
	await bouton(JOY_BUTTON_LEFT_SHOULDER, false)
	v("LB relâché", not M.regles_tenues and InputMap.action_get_events("sauter").any(func(e): return e is InputEventJoypadButton) \
		and not InputMap.action_get_events("regle_forme").any(func(e): return e is InputEventJoypadButton))
	await bouton(JOY_BUTTON_A, true)
	v("A fait sauter", j.velocity.y > 1.0, j.velocity.y)
	await bouton(JOY_BUTTON_A, false)
	for i in 90: await physics_frame
	var n: int = j.techniques.size()
	await appui(JOY_BUTTON_DPAD_DOWN)
	v("croix bas enregistre", j.techniques.size() == n + 1)
	# Une gâchette = un seul tir, même si elle envoie plusieurs messages.
	await axe(JOY_AXIS_TRIGGER_RIGHT, 0.6)
	v("gâchette enfoncée", M._gachettes[JOY_AXIS_TRIGGER_RIGHT])
	var e2 := InputEventJoypadMotion.new(); e2.axis = JOY_AXIS_TRIGGER_RIGHT; e2.axis_value = 0.9
	Input.parse_input_event(e2); Input.flush_buffered_events()
	v("pas de répétition", M.est_une_repetition(e2))
	await axe(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	# Dialogue.
	gs.demarrer_dialogue(null, "Test", ["Un", "Deux"], ["oui", "non"])
	v("suite avec A", hud.dialogue_suite.text == "A : continuer", hud.dialogue_suite.text)
	await appui(JOY_BUTTON_A)
	v("choix à la croix", gs.attend_choix and hud.dialogue_choix.text.begins_with("Croix gauche : oui"), hud.dialogue_choix.text)
	await appui(JOY_BUTTON_DPAD_DOWN)
	v("deuxième choix", not gs.en_dialogue and gs.dernier_choix == 1, gs.dernier_choix)
	gs.demarrer_dialogue(null, "Test", ["Fin"])
	await bouton(JOY_BUTTON_A, true)
	v("A ferme sans sauter", not gs.en_dialogue and j.velocity.y <= 0.5, j.velocity.y)
	await bouton(JOY_BUTTON_A, false)
	# Menus.
	var menu = get_first_node_in_group("menu_pause")
	await appui(JOY_BUTTON_START)
	v("Start ouvre la pause", menu.fond.visible and paused)
	v("bouton choisi", root.gui_get_focus_owner() == menu.bouton_reprendre)
	await appui(JOY_BUTTON_DPAD_UP)
	v("la croix ne ferme pas le menu", menu.fond.visible)
	await appui(JOY_BUTTON_B)
	v("B ferme la pause", not menu.fond.visible and not paused)
	v("B ne fait pas rouler", j.esquive <= 0.0)
	await appui(JOY_BUTTON_DPAD_UP)
	v("croix haut : personnage", menu.personnage.is_visible_in_tree())
	for i in menu.personnage.onglets.get_tab_count():
		v("focus onglet %d" % i, root.gui_get_focus_owner() != null and menu.personnage.is_ancestor_of(root.gui_get_focus_owner()))
		await appui(JOY_BUTTON_RIGHT_SHOULDER)
	v("tour des onglets", menu.personnage.onglets.current_tab == 0, menu.personnage.onglets.current_tab)
	menu.personnage.onglets.current_tab = 4
	menu.personnage._place = 3; menu.personnage._replacer_focus()
	taille = p.taille
	await appui(JOY_BUTTON_A)
	v("flèche de l'atelier", p.taille != taille, root.gui_get_focus_owner())
	v("le choix reste en place", menu.personnage._focalisables().find(root.gui_get_focus_owner()) == 3)
	await appui(JOY_BUTTON_B)
	v("B revient au menu", menu.boutons.is_visible_in_tree())
	await appui(JOY_BUTTON_B)
	# Carte.
	var carte = current_scene.find_children("*", "CanvasLayer", true, false).filter(func(c): return c.has_method("_remplir_fiche"))[0]
	await appui(JOY_BUTTON_BACK)
	v("carte ouverte", carte.fond.visible)
	var avant: Vector2 = carte.viseur
	await axe(JOY_AXIS_LEFT_X, 1.0)
	for i in 10: await process_frame
	v("le viseur bouge", carte.viseur.x > avant.x, carte.viseur)
	await axe(JOY_AXIS_LEFT_X, 0.0)
	carte.viseur = carte._vers_carte(carte.Iles.ILES["recif"]["position"]) if carte.Iles.ILES.has("recif") else carte._vers_carte(Vector2(170, -230))
	carte._survoler(carte.viseur)
	await appui(JOY_BUTTON_A)
	v("cap fixé", gs.a_un_objectif and Vector2(gs.objectif.x, gs.objectif.z).distance_to(Vector2(170, -230)) < 5.0, gs.objectif)
	await appui(JOY_BUTTON_B)
	v("B ferme la carte", not carte.fond.visible and not paused)
	# Une seule action par bouton (hors dialogues et menus), et chaque bouton sert.
	var usages := {}
	for action in InputMap.get_actions():
		if not String(action).begins_with("ui_") and not String(action).begins_with("choix") and action != &"faconner":
			for ev in InputMap.action_get_events(action):
				if ev is InputEventJoypadButton: usages[ev.button_index] = usages.get(ev.button_index, []) + [action]
	# Seule exception, voulue : R1 parle s'il y a quelqu'un à portée, sinon il ouvre la main (player.gd).
	var mains := InputMap.action_get_events(&"faconner").filter(func(ev): return ev is InputEventJoypadButton)
	v("la main ouverte sur R1", mains.size() == 1 and mains[0].button_index == JOY_BUTTON_RIGHT_SHOULDER, mains)
	v("un rôle par bouton", usages.values().all(func(l): return l.size() == 1), usages)
	for b in M.NOMS:
		v("bouton utile : " + M.NOMS[b][1], usages.has(b) or b == JOY_BUTTON_LEFT_SHOULDER)
	for t in [[JOY_BUTTON_A, &"sauter"], [JOY_BUTTON_X, &"attaque_arme"], [JOY_BUTTON_B, &"roulade"], [JOY_BUTTON_Y, &"pouvoir"], [JOY_BUTTON_RIGHT_SHOULDER, &"interagir"]]:
		v("choix de Momo : %s" % t[1], usages.get(t[0]) == [t[1]], usages.get(t[0]))
	# Assistant : une copie de manette PS4, lue brute, donne le plan PS4.
	var essai = load("res://scenes/ui/essai_manette.gd").new()
	root.add_child(essai)
	essai.regler()
	for r in [1, 2, 0, 3, 4, 5, [3, 6], [4, 7], 8, 9, 10, 11, [0], [1], [2], [5]]:
		if r is Array:
			await axe(r[0], 1.0)
			await axe(r[0], 0.0)
		if r is int or r.size() == 2:
			await appui(r if r is int else r[1])
		var e0: int = essai.etape
		for i in 200:
			if essai.etape != e0: break
			await process_frame
	var voulu: Array = Array(M.PLAN_PS4.split(","))
	voulu.sort()
	var obtenu: Array = Array(essai.plan)
	obtenu.sort()
	v("plan PS4 retrouvé", obtenu == voulu, obtenu)
	await bouton(JOY_BUTTON_B, true)
	for i in 80: await process_frame
	v("Rond maintenu ferme l'essai", not is_instance_valid(essai))
	await bouton(JOY_BUTTON_B, false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(M.FICHIER))
	v("manette PS4 nommée", M.famille_de("Wireless Controller") == 1 and M.famille_de("@Play PS4") == 1)
	# Débranchement.
	gs.get_node("Manette")._brancher(0, false)
	await process_frame
	v("débranchée : pause", not M.active and menu.fond.visible)
	print("Manette : %d ok, %d ratés" % [ok, rates])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	quit(rates)
