extends SceneTree
## Vérifie les forges (armures), le comptoir, la bijoutière, les maisons à vendre, les meubles et le lit.
## godot --headless --path . --fixed-fps 60 -s res://tests/test_commerces.gd

# Chargé au lancement et non à la lecture : objets.gd a besoin de GameState.
var Objets: GDScript
var reussis := 0
var total := 0


func verifier(nom: String, vrai: bool) -> void:
	total += 1
	reussis += int(vrai)
	print("[%s] %s" % ["OK" if vrai else "ÉCHEC", nom])


func attendre(n: int) -> void:
	for i in n:
		await process_frame


func vendeur(debut: String) -> Node:
	for n in get_nodes_in_group("interactif"):
		if str(n.get("nom")).begins_with(debut):
			return n
	return null


func article(v: Node, id: String) -> Dictionary:
	for r in v.rayons():
		for a in r["articles"]:
			if a["id"] == id:
				return a
	return {}


func _initialize() -> void:
	await process_frame
	Objets = load("res://scripts/objets.gd")
	var gs := root.get_node("GameState")
	gs.effacer_sauvegarde() if gs.has_method("effacer_sauvegarde") else DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde.json"))
	gs.titre_vu = true
	gs.creation_a_faire = false
	change_scene_to_file("res://scenes/main.tscn")
	await attendre(20)
	var main := current_scene
	var joueur := get_first_node_in_group("joueur") as Node3D

	var forges := get_nodes_in_group("interactif").filter(func(n): return n.get("boutique") == "forge")
	verifier("Au moins trois forges près des îles", forges.size() >= 3)
	verifier("Toutes vendent armes et cinq rayons d'armure", forges.all(func(f): return f.rayons().filter(func(r): return r["nom"] in ["Armes", "Têtes", "Torses", "Mains", "Jambes", "Pieds"]).size() == 6))
	verifier("Une bijoutière vend les bijoux", vendeur("Perle").rayons()[0]["nom"] == "Bijoux")

	var brutus := vendeur("Brutus")
	gs.pieces_or = 1000
	brutus.interagir(joueur)
	await attendre(5)
	var comptoir := main.get_node_or_null("Comptoir")
	verifier("Le comptoir s'ouvre", comptoir != null)
	verifier("Le joueur attend pendant les achats", joueur.process_mode == Node.PROCESS_MODE_DISABLED)
	var prix: int = article(brutus, "torse_4_plate")["prix"]
	comptoir._choisir(article(brutus, "torse_4_plate"))
	await attendre(3)
	verifier("L'essayage habille le mannequin", comptoir.mannequin.find_children("Habit_Plaque*", "", true, false).size() > 0)
	verifier("Essayer ne donne pas l'objet", not gs.possede("torse_4_plate"))
	var protection: float = gs.protection()
	comptoir._valider()
	verifier("L'armure est payée et portée", gs.pieces_or == 1000 - prix and gs.equipes["torse"] == "torse_4_plate")
	verifier("Elle protège mieux", gs.protection() > protection)
	comptoir._choisir(article(brutus, "torse_5_amiral"))
	comptoir._valider()
	verifier("Pas d'achat sans l'argent", not gs.possede("torse_5_amiral"))
	comptoir.partir()
	await create_timer(0.6).timeout
	await attendre(3)
	verifier("On repart et le joueur bouge à nouveau", main.get_node_or_null("Comptoir") == null and joueur.process_mode == Node.PROCESS_MODE_INHERIT)
	await attendre(3)
	verifier("L'armure se voit sur le pirate", joueur.modele.find_children("Habit_Plaque*", "", true, false).size() > 0)

	var logis := main.find_child("LogisBleu", true, false)
	verifier("La maison est fermée avant l'achat", logis.get_node_or_null("PorteClose") != null)
	var agent := vendeur("Sidonie")
	agent.acheter(article(agent, "bleue"))
	await attendre(2)
	verifier("La porte s'ouvre après l'achat", logis.get_node_or_null("PorteClose") == null)
	verifier("L'autre maison reste à vendre", main.find_child("LogisVert", true, false).get_node_or_null("PorteClose") != null)
	var copeau := vendeur("Balthazar")
	verifier("Sept rayons de meubles", copeau.rayons().size() == 7)
	for id in ["paillasse", "lit_marin", "table_cartes", "tapis_rouge"]:
		copeau.acheter(article(copeau, id))
	await attendre(2)
	verifier("Les meubles sont livrés", logis.find_child("Meuble_table_cartes", true, false) != null and logis.find_child("Meuble_tapis_rouge", true, false) != null)
	verifier("Un seul lit à la fois", logis.find_child("Meuble_paillasse", true, false) == null and logis.find_child("Meuble_lit_marin", true, false) != null)
	copeau.utiliser(article(copeau, "paillasse"))
	await attendre(2)
	verifier("On peut remettre l'ancien lit", logis.find_child("Meuble_paillasse", true, false) != null)

	var vie_max: int = joueur.vie_max()
	joueur.vie = 10
	var cycle := main.get_node("CycleJour")
	cycle.heure = 22.0
	logis.find_child("Lit", true, false).interagir(joueur)
	await create_timer(3.0).timeout
	verifier("Dormir repose et soigne", joueur.vie_max() == vie_max + 5 and joueur.vie == joueur.vie_max())
	verifier("Le matin est là", cycle.heure > 6.5 and cycle.heure < 9.0)
	gs.drapeaux = {}
	gs.charger()
	await attendre(3)
	verifier("Maison et meubles sauvegardés", logis.get_node_or_null("PorteClose") == null and logis.find_child("Meuble_paillasse", true, false) != null)
	print("RÉSULTAT : %d / %d" % [reussis, total])
	quit()
