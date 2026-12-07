extends Node3D
## Scène principale : le monde (îles, océan), le joueur, les missions et l'interface.
## L'interface (scenes/ui/hud.tscn) écoute GameState toute seule.
## Au lancement, la partie sauvegardée est rechargée s'il y en a une.


func _ready() -> void:
	_creer_archipel()
	add_child(preload("res://scenes/ui/carte.gd").new())
	add_child(preload("res://scripts/chasseurs.gd").new())
	# Affiches « Avis de recherche » : au port et dans la rue commerçante (position, angle).
	for a in [[Vector3(-3.5, 1, 52), PI], [Vector3(-14, 1, 26), 0.0]]:
		var affiche := Node3D.new()
		affiche.set_script(preload("res://scenes/items/affiche.gd"))
		affiche.position = a[0]
		affiche.rotation.y = a[1]
		add_child(affiche)
	_demarrer.call_deferred()


## Les îles à thème (scripts/iles.gd) sont construites en code par scripts/ile_thematique.gd.
func _creer_archipel() -> void:
	var fiches: Dictionary = preload("res://scripts/iles.gd").ILES
	for id in fiches:
		if fiches[id]["theme"] == "":
			continue
		var ile := Node3D.new()
		ile.set_script(preload("res://scripts/ile_thematique.gd"))
		ile.name = "Ile_" + id
		ile.set("id", id)
		ile.position = Vector3(fiches[id]["position"].x, 0.0, fiches[id]["position"].y)
		add_child(ile)


func _demarrer() -> void:
	if GameState.charger():
		GameState.afficher_message("Partie reprise. Bon retour, pirate !")
	else:
		GameState.afficher_message("Bienvenue, pirate ! Un fruit étrange brille au sommet de la colline…")
		var fruit := get_node_or_null("FruitMystere") as Node3D
		if fruit:
			GameState.definir_objectif(fruit.global_position)
