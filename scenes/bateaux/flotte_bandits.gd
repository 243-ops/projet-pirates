extends Node3D
## Des navires pillards qui rôdent en mer, loin des îles. Quand on en coule un,
## un autre finit par apparaître ailleurs : une source d'or pour acheter le sloop
## et payer l'équipage. Ils ne sont pas sauvegardés (ils réapparaissent à chaque partie).
## Ils n'arrivent qu'une fois que le joueur a pris la mer une première fois.

const NavireBandit = preload("res://scenes/bateaux/navire_bandit.tscn")
## Navires Kenney des pillards : modèle et longueur (m).
const MODELES := [
	["res://assets/kenney/pirate-kit/ship-pirate-small.glb", 11.0],
	["res://assets/kenney/pirate-kit/ship-pirate-medium.glb", 13.5],
	["res://assets/kenney/pirate-kit/ship-ghost.glb", 13.5],
]
const NOMS := ["Le Requin Gris", "La Sardine Rouge", "Le Crabe Noir", "La Raie Furieuse", "Le Barracuda"]

@export var nombre_max := 2
## Secondes avant qu'un nouveau pillard apparaisse.
@export var delai_apparition := 90.0
## Les pillards apparaissent entre ces distances du centre du monde.
@export var distance_min := 140.0
@export var distance_max := 420.0
@export var rayon_patrouille := 45.0

var attente := 5.0


func _process(delta: float) -> void:
	if not GameState.drapeaux.get("premiere_sortie", false):
		return
	if get_child_count() >= nombre_max:
		return
	attente -= delta
	if attente > 0.0:
		return
	attente = delai_apparition
	var centre = _trouver_un_centre()
	if centre != null:
		_faire_apparaitre(centre)


func _trouver_un_centre() -> Variant:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	for essai in 30:
		var angle := randf() * TAU
		var p := Vector3(cos(angle), 0, sin(angle)) * randf_range(distance_min, distance_max)
		# Loin du joueur (on ne le voit pas apparaître) et loin des îles et des autres navires.
		if joueur and p.distance_to(joueur.global_position * Vector3(1, 0, 1)) < 160.0:
			continue
		var libre := true
		for ile in get_tree().get_nodes_in_group("ile"):
			if ile.distance_a_la_cote(p) < rayon_patrouille + 25.0:
				libre = false
		for navire in get_tree().get_nodes_in_group("navire"):
			if navire.global_position.distance_to(p) < rayon_patrouille * 2.0 + 20.0:
				libre = false
		if libre:
			return p
	return null


func _faire_apparaitre(centre: Vector3) -> void:
	var navire = NavireBandit.instantiate()
	# Un nom qu'aucun autre pillard ne porte déjà.
	var noms_libres := NOMS.filter(func(n): return not get_children().any(func(a): return a.nom_navire == n))
	navire.nom_navire = noms_libres.pick_random() if not noms_libres.is_empty() else NOMS[0]
	navire.drapeau_coule = ""
	navire.vie_max = 90
	navire.degats = 8
	navire.delai_tir = 3.5
	navire.vitesse_chasse = 7.0
	navire.recompense_or = 60
	navire.rayon_patrouille = rayon_patrouille
	navire.position = centre
	var apparence: Array = MODELES.pick_random()
	var habit := navire.get_node("Habillage")
	habit.longueur = apparence[1]
	habit.scene = load(apparence[0])
	navire.coule.connect(func(_n): GameState.ajouter_compteur("pillards_coules"))
	add_child(navire)
