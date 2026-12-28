extends Node3D
## Les chemins où les ennemis peuvent marcher (nœud « Chemins », créé par main.gd).
## Quand le joueur approche d'une île, Godot calcule en arrière-plan un maillage de navigation à partir
## des collisions (relief, maisons, rochers…). Les bandits y cherchent leur route (bandit.gd « _cap »).
## Tant qu'il n'est pas prêt, ils avancent tout droit.

signal ile_prete(ile: Node3D)

## On prépare l'île quand le joueur est à moins de tant de mètres de sa côte.
const APPROCHE := 70.0
## Gabarit d'un bandit : rayon, hauteur, marche la plus haute, pente la plus raide.
const RAYON := 0.5
const HAUTEUR := 1.75
const MARCHE := 0.25
const PENTE := 45.0

## Île → NavigationRegion3D.
var regions := {}
var _occupe := false


func _ready() -> void:
	var horloge := Timer.new()
	horloge.wait_time = 1.0
	horloge.autostart = true
	horloge.timeout.connect(_surveiller)
	add_child(horloge)


func _surveiller() -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or _occupe:
		return
	for ile in get_tree().get_nodes_in_group("ile"):
		if not regions.has(ile) and ile.distance_a_la_cote(joueur.global_position) < APPROCHE:
			_preparer(ile)
			return  # une île à la fois


func _preparer(ile: Node3D) -> void:
	_occupe = true
	var maillage := NavigationMesh.new()
	maillage.agent_radius = RAYON
	maillage.agent_height = HAUTEUR
	maillage.agent_max_climb = MARCHE
	maillage.agent_max_slope = PENTE
	maillage.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	maillage.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	var groupe := "chemins_%d" % ile.get_instance_id()
	maillage.geometry_source_group_name = groupe
	# Seulement l'île et ce qui dépasse de l'eau.
	var r: float = ile.rayon + 8.0
	var centre := ile.global_position
	maillage.filter_baking_aabb = AABB(Vector3(centre.x - r, -0.4, centre.z - r), Vector3(r * 2.0, 45.0, r * 2.0))

	# Village, quartier, décor… ne sont pas des enfants de l'île : on prend tout ce qui est posé dessus.
	var posees: Array[Node] = []
	for noeud in get_parent().get_children():
		var n := noeud as Node3D
		if n == null or n == self or n is CharacterBody3D or n.is_in_group("navire") or n.is_in_group("barque_joueur"):
			continue
		if ile.distance_a_la_cote(n.global_position) < 8.0:
			n.add_to_group(groupe)
			posees.append(n)
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(maillage, source, get_parent())
	for n in posees:
		n.remove_from_group(groupe)

	var region := NavigationRegion3D.new()
	region.name = "Chemins_" + String(ile.name)
	add_child(region)
	regions[ile] = region
	NavigationServer3D.bake_from_source_geometry_data_async(maillage, source, _finir.bind(ile, region, maillage))


func _finir(ile: Node3D, region: NavigationRegion3D, maillage: NavigationMesh) -> void:
	_occupe = false
	if is_instance_valid(region):
		region.navigation_mesh = maillage
		ile_prete.emit(ile)
