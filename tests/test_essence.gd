extends SceneTree
## ATTENTION : ce test efface la sauvegarde. Lancer : godot --headless --fixed-fps 60 --path . -s res://tests/test_essence.gd
## L'énergie du fruit, ses niveaux, ses points, ses quatre stades, le vol, les autels du vent, les barres et le menu pause.
## Trois parties à lancer en même temps (chacune avec son propre HOME) : `-- fruit`, `-- vol`, `-- ecran` ; sans rien, tout à la suite.
const SOL := Vector3(0, 40.6, 700)
var ok := 0
var rate := 0
var gs: Node
var j: Node
func v(nom, vrai, info = ""):
	if vrai: ok += 1
	else: rate += 1
	print("  OK   " if vrai else "  RATE ", nom, " ", info)
func t(s): await create_timer(s, true, true).timeout
func appuyer(a, oui := true):
	if oui: Input.action_press(a)
	else: Input.action_release(a)
## Sauter, relâcher, resauter en l'air et garder appuyé.
func decoller():
	appuyer(&"sauter", false); await t(0.3)
	appuyer(&"sauter"); await t(0.12); appuyer(&"sauter", false); await t(0.12)
	appuyer(&"sauter"); await t(0.25)
func atterrir(lieu: Vector3):
	appuyer(&"sauter", false); await t(0.1)
	j.global_position = lieu; j.velocity = Vector3.ZERO; await t(0.35)
func _initialize():
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	create_timer(200.0, true, false, true).timeout.connect(quit.bind(3))
	gs = root.get_node("GameState"); gs.titre_vu = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 12: await physics_frame
	var m = current_scene; j = get_first_node_in_group("joueur")
	var dalle := StaticBody3D.new(); var f := CollisionShape3D.new(); var b := BoxShape3D.new()
	b.size = Vector3(80, 1, 80); f.shape = b; dalle.add_child(f); m.add_child(dalle); dalle.position = Vector3(0, 40, 700)
	var sol := SOL
	gs.obtenir_fruit("Fruit de l'Écume"); await t(0.2)
	j.pivot.rotation = Vector3.ZERO; await atterrir(sol)
	var parties := OS.get_cmdline_user_args()
	if parties.is_empty(): parties = ["fruit", "vol", "ecran"]
	if "fruit" in parties: await fruit()
	if "vol" in parties: await vol()
	if "ecran" in parties: await ecran()
	print("%d ok, %d ratés" % [ok, rate]); quit(1 if rate else 0)

func fruit():
	var e = j.essence; var Evo = e.Evolutions; var m = current_scene; var sol := SOL
	# --- Énergie
	v("energie pleine au premier fruit", e.energie == e.maximum() and e.maximum() >= 100.0, e.energie)
	j.recharge_pouvoir = 0.0; j.utiliser_pouvoir(); await physics_frame
	v("un tir coûte de l'energie", e.energie < e.maximum(), e.energie)
	e.energie = 1.0; j.recharge_pouvoir = 0.0
	var avant: int = e.tirs; j.utiliser_pouvoir(); await physics_frame
	v("à vide : pas de tir, la barre tremble", e.refus > 0.0 and e.tirs == avant, e.refus)
	await t(4.0); v("elle se recharge toute seule", e.energie > 30.0, e.energie)
	# --- Niveaux et points
	v("niveau 1, aucun point", e.niveau() == 1 and e.points_libres() == 0)
	e.gagner(e.seuil(4)); v("l'experience fait monter le fruit", e.niveau() == 4, e.niveau())
	v("un point par niveau", e.points_libres() == 3, e.points_libres())
	var reserve: float = e.maximum(); v("point sur la reserve", e.placer("reserve") and e.maximum() > reserve, e.maximum())
	v("bonus de puissance", e.placer("puissance") and e.bonus("puissance") > 0.0)
	e.reprendre_points(); v("points repris", e.points_libres() == 3 and e.maximum() == reserve)
	# --- Stades
	v("premier stade, prouesse connue", e.stade() == 1 and e.prouesse()["nombre"] > 0, e.prouesse()["texte"])
	var toutes := true
	for fam in load("res://scripts/fruits.gd").FAMILLES:
		for s in [2, 3, 4]:
			var p: Dictionary = Evo.prouesse(fam, s)
			if p.is_empty() or str(p["texte"]) == "": toutes = false; print(fam, s)
	v("les 20 familles ont leurs 3 prouesses", toutes)
	var noms := {}
	for nom in load("res://scripts/fruits.gd").tous():
		var br: Array = Evo.branches(nom)
		if br.size() == 2 and br[0] != br[1]: noms[Evo.nom_branche(nom, 0)] = 1; noms[Evo.nom_branche(nom, 1)] = 1
	v("100 fruits, 200 chemins differents", noms.size() == 200, noms.size())
	for s in [2, 3, 4]:
		e.gagner(maxi(e.seuil(Evo.NIVEAUX[s]) - int(e.fiche()["xp"]), 0)); await process_frame
		var garde := 0
		while e.stade() < s and not e.prete() and garde < 400:
			garde += 1; var p: Dictionary = e.prouesse()
			e.fiche()["prouesse"] = p["nombre"]; e._verifier()
		if s == 3:
			v("maturité : on attend le choix du chemin", e.stade() == 2 and e.prete()); e.choisir_branche(1)
			v("le chemin donne un caractere", e.caractere() == Evo.branches(gs.nom_fruit)[1], e.caractere())
		await t(0.3); v("stade %d" % s, e.stade() == s, e.stade())
	e.choisir_branche(0); v("on peut changer de chemin", e.stade() == 4 and e.caractere() == Evo.branches(gs.nom_fruit)[0])
	# Tous les caractères tirent et touchent sans erreur.
	var brut = load("res://scenes/ennemis/bandit.tscn").instantiate()
	brut.vie_max = 90000; brut.vitesse = 0.0; brut.degats = 0; brut.position = Vector3(0, 41, 692); m.add_child(brut); await t(0.3)
	var muets := []
	for c in Evo.CARACTERES:
		for nom in load("res://scripts/fruits.gd").tous():
			var i: int = Evo.branches(nom).find(c)
			if i < 0: continue
			j.verrou = null; brut.global_position = Vector3(0, 41, 692); await atterrir(sol)
			gs.nom_fruit = nom; j.pouvoir.appliquer_fruit(nom); e.fiche()["stade"] = 3; e.fiche()["branche"] = i
			e.energie = e.maximum(); j.recharge_pouvoir = 0.0; j.verrou = brut
			var vie: int = brut.vie; j.utiliser_pouvoir(); await t(1.1)
			if brut.vie >= vie or e.caractere() != c: muets.append(c)
			break
	v("les %d caracteres frappent" % Evo.CARACTERES.size(), muets.is_empty(), muets)
	brut.queue_free(); j.verrou = null
	gs.nom_fruit = "Fruit de l'Écume"; j.pouvoir.appliquer_fruit(gs.nom_fruit)
	# Éveil
	e.fiche()["stade"] = 4; j.deferlante = 100.0; await atterrir(sol); j.declencher_deferlante(); await t(0.4)
	v("l'Éveil change le decor", get_nodes_in_group("eveil").size() == 1, get_nodes_in_group("eveil").size())

func vol():
	var e = j.essence; var Evo = e.Evolutions; var m = current_scene; var sol := SOL
	# --- Vol
	gs.drapeaux.erase("vol"); await atterrir(sol); await decoller()
	v("pas de vol sans autel", not j.vol.actif)
	gs.drapeaux["vol"] = 1; await atterrir(sol + Vector3.UP * 12); e.energie = e.maximum(); appuyer(&"sauter"); appuyer(&"avancer"); await t(0.3)
	var y: float = j.global_position.y; await t(1.0)
	v("planer : on descend doucement en avançant", j.vol.actif and y - j.global_position.y < 2.2 and y - j.global_position.y > 0.6, y - j.global_position.y)
	appuyer(&"avancer", false)
	gs.drapeaux["vol"] = 2; await atterrir(sol); e.energie = e.maximum(); await decoller(); y = j.global_position.y; await t(0.5)
	v("s'elever : un elan vers le haut", j.global_position.y > y + 0.8, j.global_position.y - y)
	gs.drapeaux["vol"] = 3; await atterrir(sol); e.energie = e.maximum(); await decoller()
	j.pivot.rotation.x = 0.6; y = j.global_position.y; appuyer(&"avancer"); await t(1.5)
	v("voler : on monte où l'on regarde", j.global_position.y > y + 4.0, j.global_position.y - y)
	v("voler coute de l'energie", e.energie < e.maximum() - 5.0, e.energie)
	e.energie = 0.0; await t(0.2); y = j.global_position.y; await t(1.0)
	v("à vide : on redescend sans tomber", j.global_position.y < y - 1.0 and j.velocity.y > -7.0, j.velocity.y)
	appuyer(&"avancer", false); appuyer(&"sauter", false); await t(0.2); v("relacher arrete le vol", not j.vol.actif)
	var rates := []
	for fam in j.vol.VOLS:
		for nom in load("res://scripts/fruits.gd").tous():
			if load("res://scripts/fruits.gd").infos(nom)["famille"] != fam: continue
			gs.nom_fruit = nom; j.pouvoir.appliquer_fruit(nom); await atterrir(sol + Vector3.UP * 6); e.energie = e.maximum()
			appuyer(&"sauter"); await t(0.5)
			if not j.vol.actif: rates.append(fam)
			break
	v("les %d familles volent" % j.vol.VOLS.size(), rates.is_empty() and j.vol.VOLS.size() == 20, rates)
	appuyer(&"sauter", false); j.pivot.rotation = Vector3.ZERO
	# --- Autels
	var autels := get_nodes_in_group("autel_vent"); v("trois autels", autels.size() == 3)
	gs.drapeaux.erase("vol")
	autels.sort_custom(func(a, c): return a._palier < c._palier)
	autels[1].interagir(j); v("il faut les prendre dans l'ordre", autels[1].restant <= 0.0)
	var espace: PhysicsDirectSpaceState3D = j.get_world_3d().direct_space_state
	for a in autels:
		var bloques := []
		var bille := SphereShape3D.new(); bille.radius = 0.9
		var d: Vector3 = a.global_position + Vector3.UP * 4.0
		for k in a.anneaux.size():
			var p: Vector3 = a.anneaux[k].global_position
			var q := PhysicsShapeQueryParameters3D.new(); q.shape = bille; q.transform.origin = p
			if not espace.intersect_shape(q, 1).is_empty(): bloques.append("anneau %d" % k)
			var r := PhysicsRayQueryParameters3D.create(d, p); r.exclude = [j.get_rid()]
			var h := espace.intersect_ray(r)
			if not h.is_empty(): bloques.append("route %d %s" % [k, h["collider"].name])
			d = p
		v("anneaux libres (%s)" % a.id, bloques.is_empty(), bloques)
		a.interagir(j); await physics_frame
		v("la course part (%s)" % a.id, a.restant > 0.0 and j.vol.palier() == a._palier)
		for n in a.anneaux:
			j.global_position = n.global_position - Vector3.UP; j.velocity = Vector3.ZERO
			for i in 4: await physics_frame
		v("palier gagné (%s)" % a.id, a.gagne() and a.restant <= 0.0, a.suivant)
	autels[0].interagir(j); await atterrir(sol); autels[0].restant = 0.05; await t(0.3)
	v("temps ecoulé : on garde son vol", int(gs.drapeaux["vol"]) == 3 and autels[0].restant <= 0.0 and j.vol.prete == 0)

func ecran():
	var e = j.essence; var Evo = e.Evolutions; var m = current_scene; var sol := SOL
	gs.drapeaux["vol"] = 3; e.gagner(e.seuil(4))
	# --- Écran
	var hud = m.find_child("HUD", true, false); var jauges = get_first_node_in_group("jauges")
	v("les barres existent", hud != null and jauges != null)
	j.vie = j.vie_max(); gs.vie_change.emit(j.vie, j.vie_max()); e.energie = e.maximum(); await t(7.0)
	v("écran calme : tout s'efface", jauges.modulate.a < 0.05, jauges.modulate.a)
	gs.vie_change.emit(j.vie - 30, j.vie_max()); await t(0.4)
	v("un coup : elles reviennent, la perte se voit", jauges.modulate.a > 0.9 and jauges.perte > jauges.vie + 10.0, jauges.perte - jauges.vie)
	# --- Menu et onglet Pouvoir
	var menu = get_first_node_in_group("menu_pause"); menu.ouvrir(); await process_frame; await process_frame
	var entrees := []
	for n in menu.boutons.get_children(): if n is Button: entrees.append(n.text)
	v("six grandes entrées", entrees.size() == 6, entrees); v("le pirate est là", menu.pirate.pirate != null and menu.pirate.is_visible_in_tree())
	e.fiche()["points"] = {}; menu.ouvrir_onglet(4); await process_frame
	var plus: Array = menu.personnage.liste_techniques.find_children("*", "Button", true, false).filter(func(n): return n.text == "+")
	v("six voies à améliorer", plus.size() == 6 and not plus[0].disabled, plus.size())
	var libres: int = e.points_libres(); plus[0].pressed.emit(); await process_frame; v("le bouton place le point", e.points_libres() == libres - 1)
	menu.fermer(); menu.ouvrir(); await process_frame; menu._ouvrir_carte(); await process_frame
	v("la carte s'ouvre", get_first_node_in_group("carte").fond.visible and paused); get_first_node_in_group("carte").fermer()
	# --- Sauvegarde
	gs.sauvegarder(); var stade: int = e.stade(); var niveau: int = e.niveau()
	gs.charger(); await process_frame
	v("tout revient avec la sauvegarde", e.stade() == stade and e.niveau() == niveau and int(gs.drapeaux.get("vol", 0)) == 3)
