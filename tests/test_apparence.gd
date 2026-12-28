extends SceneTree
## Création du pirate, peuples et tenues. godot --headless --path . -s res://tests/test_apparence.gd
var ok := 0
var rates := 0

func v(nom: String, vrai: bool, detail = ""):
	if vrai: ok += 1
	else:
		rates += 1
		print("RATÉ : ", nom, " ", detail)

func creation():
	var l = current_scene.get_children().filter(func(n): return n.has_method("_valider"))
	return l[0] if l.size() else null

func couleur_peau(m) -> Color:
	for p in m._parties_du_corps():
		if m._partie_de(String(p.name)) == "Head":
			for i in p.mesh.get_surface_count():
				if p.mesh.surface_get_material(i).resource_name == "Skin":
					return p.get_active_material(i).albedo_color
	return Color.BLACK

## Parties de la tenue, sans la peau ajoutée sous un pantalon trop court.
func parties(m) -> Array:
	return m._parties_du_corps().filter(func(p): return p.name != &"Nu_Legs")

func _initialize():
	await process_frame
	const FICHIER := "user://sauvegarde.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FICHIER))
	var A = load("res://scripts/apparence.gd")
	var P = load("res://scripts/peuples.gd")
	var O = load("res://scripts/objets.gd")
	var gs = root.get_node("GameState"); gs.titre_vu = true; gs.creation_a_faire = true
	change_scene_to_file("res://scenes/main.tscn")
	for i in 20: await process_frame
	var c = creation()
	v("écran de création ouvert", c != null)
	var j = get_first_node_in_group("joueur")
	v("pirate figé", j.process_mode == Node.PROCESS_MODE_DISABLED)
	v("pirate posé au sol", j.global_position.y < 1.6, j.global_position)
	# Chaque peuple, silhouette et tête s'affiche avec quatre parties du corps, sans maillage perdu.
	var peaux := {}
	for id in P.PEUPLES:
		c._changer("peuple", id)
		peaux[couleur_peau(j.modele).to_html()] = true
	v("peaux différentes", peaux.size() == P.PEUPLES.size(), peaux.size())
	var complets := true
	for corps in A.TETES:
		c._changer("corps", corps)
		for t in A.TETES[corps].size():
			c._changer("tete", t)
			if parties(j.modele).size() != 4: complets = false; print(corps, t, j.modele._parties_du_corps())
	v("toutes les têtes", complets)
	for o in 3: c._choisir_onglet(o)
	c._hasard()
	v("hasard valide", A.completer(c.apparence) == c.apparence, c.apparence)
	c.apparence = A.completer({"nom": "Alma", "peuple": "givrin", "corps": "femmes", "tete": 1, "peau": 2, "taille": 1.0})
	c._montrer()
	# Boutons joignables à la manette : le focus descend du premier onglet jusqu'à « Prendre la mer ».
	c.boutons_onglets[0].grab_focus()
	var vus := []
	for i in 40:
		var f = root.gui_get_focus_owner()
		if f is Button: vus.append(f.text)
		var suivant = f.find_valid_focus_neighbor(SIDE_BOTTOM)
		if suivant == null or suivant == f: break
		suivant.grab_focus()
	v("manette", "Au hasard" in vus or "Prendre la mer" in vus, vus)
	c._valider()
	for i in 90: await physics_frame
	v("création fermée", creation() == null)
	v("jeu lancé", j.process_mode == Node.PROCESS_MODE_INHERIT and j.is_on_floor())
	v("sauvé aussitôt", gs.a_une_sauvegarde())
	v("avantage du peuple", gs.stat("defense") >= 5.0 and gs.protection() > 0.0)
	# L'apparence reste quand la tenue change.
	var peau := couleur_peau(j.modele)
	for n in [1, 2, 3, 4, 5]:
		for e in ["torse", "jambes", "pieds", "tete"]: gs.obtenir_objet("%s_%d" % [e, n]); gs.equiper("%s_%d" % [e, n])
		v("tenue niveau %d" % n, couleur_peau(j.modele) == peau and parties(j.modele).size() == 4 and j.modele.scene_modele.resource_path.contains("femmes"))
	gs.sauvegarder(true)
	gs.apparence = {}
	v("rechargée", gs.charger() and gs.apparence["peuple"] == "givrin" and gs.nom_pirate() == "Alma" and gs.apparence["tete"] == 1, gs.apparence)
	# Ancienne sauvegarde ou fichier abîmé : apparence par défaut, pas de plantage.
	v("ancienne sauvegarde", A.completer({}) == A.DEFAUT)
	v("valeurs folles", A.completer({"tete": 99, "peuple": "x", "corps": 3, "taille": -4, "yeux": "a"})["tete"] == A.TETES["hommes"].size() - 1)
	# Peuples dans le monde.
	var habitants := 0
	for n in get_nodes_in_group("interactif"):
		if P.HABITANTS.has(n.get("nom")): habitants += 1
	v("habitants des peuples", habitants >= 12, habitants)
	var noms := get_nodes_in_group("ennemi").filter(func(b): return b.get("peuple") != null and b.peuple != "")
	v("bandits des peuples", noms.size() >= 6, noms.size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FICHIER))
	print("%d ok, %d ratés" % [ok, rates])
	quit(rates)
