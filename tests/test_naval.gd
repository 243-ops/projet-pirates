extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --path . -s res://tests/test_naval.gd
var ok := 0
var rate := 0
func v(nom, vrai, info = ""):
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s): await create_timer(s, true, true).timeout
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(100.0, true, false, true).timeout.connect(quit.bind(3))
	var gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 10: await physics_frame
	var m = current_scene
	var b = get_first_node_in_group("barque_joueur"); var j = get_first_node_in_group("joueur")
	b.ameliorer(3); b.global_position = Vector3(-60, 0, -120); b.interagir(j)
	v("embarque", b.pilote == j)
	Input.action_press("avancer"); await t(2.0)
	v("avance", b.vitesse > 3.0, b.vitesse); v("flotte", absf(b.position.y) < 1.2, b.position.y)
	Input.action_release("avancer")
	# butin
	var vm = m.get_node("VieMarine")
	v("butin au large", vm.butins.size() == 12 and vm.butins.all(func(x): return Vector2(x.global_position.x, x.global_position.z).length() > 80.0))
	var or0 = gs.pieces_or; var inv0 = str(gs.inventaire)
	vm.butins[0].global_position = b.global_position; await t(0.2)
	v("butin ramasse", gs.pieces_or > or0 or str(gs.inventaire) != inv0)
	# canons sur un pillard Kenney
	var n = m.get_node("NavireBandit")
	var coque: MeshInstance3D = n.find_child("Habillage", true, false)
	v("murene dessinee en code, seule dans la scene", coque != null and coque.mesh.get_surface_count() > 8 and n.get_node_or_null("ModeleNavire") == null)
	# L'artilleuse tire toute seule, et rend les canons si on les lui demande.
	v("sans artilleur, le joueur vise", b.artilleur() == "")
	gs.equipage.append("canonniere"); gs.equipage_change.emit()
	n.global_position = b.global_position + Vector3(45, 0, 0); b.recharge_canon = 0.0; gs.drapeaux.erase("canons_a_la_main")
	await t(0.4)
	v("l'artilleuse tire seule", b.artilleur() != "" and b.recharge_canon > 0.0, [b.artilleur(), b.recharge_canon])
	gs.drapeaux["canons_a_la_main"] = true; b.recharge_canon = 0.0; await t(0.4)
	v("le joueur reprend les canons", b.artilleur() == "" and b.recharge_canon <= 0.0)
	# pieuvre
	var p = m.get_node("Pieuvre")
	b.vitesse = 0.0; b.global_position = p.global_position + Vector3(10, 0, 0); await t(0.3)
	v("surgit", p.active and p.tentacules.size() == 5)
	var c0: int = b.coque
	await t(7.5)
	v("frappe un bateau immobile", b.coque < c0, [c0, b.coque])
	# un vrai boulet touche un tentacule
	var te = p.tentacules[0]; var vie0: int = te.vie
	load("res://scripts/boulet.gd").tirer(m, te.global_position + Vector3(0, 3, 12), Vector3(0, 0, -1), 30.0, b, 20)
	await t(1.0); v("boulet touche", te.vie < vie0, te.vie)
	for x in p.tentacules.duplicate(): x.subir_degats(999, Vector3.ZERO)
	await create_timer(1.5, true, false, true).timeout
	v("vaincue", gs.drapeaux.get("pieuvre_vaincue", false) and gs.pieces_or >= or0 + 350 and Engine.time_scale == 1.0)
	b.global_position = Vector3(0, 0, 80); await t(0.2)
	v("peut debarquer", b.texte_invite() != "")
	print("BILAN NAVAL ", ok, " ok, ", rate, " rates"); quit()
