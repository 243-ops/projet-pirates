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

## Île (ou camp d'un royaume) → NavigationRegion3D.
var regions := {}
var _occupe := false


func _ready() -> void:
	add_to_group("chemins")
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
		if "zones_chemins" in ile:
			# Un royaume est bien trop grand : on ne prépare que ses camps.
			for z in ile.zones_chemins:
				var lieu: Node3D = z["lieu"]
				if not regions.has(lieu) and lieu.bati and lieu.global_position.distance_to(joueur.global_position) < z["rayon"] + APPROCHE:
					_preparer_zone(ile, lieu, z["rayon"])
					return
			continue
		if not regions.has(ile) and ile.distance_a_la_cote(joueur.global_position) < APPROCHE:
			_preparer(ile)
			return  # une île à la fois


func _gabarit() -> NavigationMesh:
	var maillage := NavigationMesh.new()
	maillage.agent_radius = RAYON
	maillage.agent_height = HAUTEUR
	maillage.agent_max_climb = MARCHE
	maillage.agent_max_slope = PENTE
	maillage.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	maillage.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	return maillage


## Un camp de royaume : le sol relevé tous les 1,5 m, et les murs du lieu.
func _preparer_zone(ile: Node3D, lieu: Node3D, rayon: float) -> void:
	_occupe = true
	var maillage := _gabarit()
	var groupe := "chemins_%d" % lieu.get_instance_id()
	maillage.geometry_source_group_name = groupe
	var c := lieu.global_position
	maillage.filter_baking_aabb = AABB(Vector3(c.x - rayon, -1.0, c.z - rayon), Vector3(rayon * 2.0, 140.0, rayon * 2.0))
	lieu.add_to_group(groupe)
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(maillage, source, get_parent())
	lieu.remove_from_group(groupe)
	const PAS := 1.5
	var n := int(ceil(rayon * 2.0 / PAS))
	var q := ile.to_local(c) - Vector3(rayon, 0, rayon)
	var points := PackedVector3Array()
	for j in n + 1:
		for i in n + 1:
			var x := q.x + i * PAS
			var z := q.z + j * PAS
			points.append(ile.to_global(Vector3(x, ile.terrain.altitude(x, z), z)))
	var faces := PackedVector3Array()
	for j in n:
		for i in n:
			var k := j * (n + 1) + i
			for s in [k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1]:
				faces.append(points[s])
	source.add_faces(faces, Transform3D())
	_cuire(lieu, maillage, source)


func _preparer(ile: Node3D) -> void:
	_occupe = true
	var maillage := _gabarit()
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
	_cuire(ile, maillage, source)


## Une grotte (scripts/grotte.gd), le temps que le joueur y est.
func preparer_grotte(grotte: Node3D, boite: AABB) -> void:
	var maillage := _gabarit()
	var groupe := "chemins_%d" % grotte.get_instance_id()
	maillage.geometry_source_group_name = groupe
	maillage.filter_baking_aabb = boite
	grotte.add_to_group(groupe)
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(maillage, source, get_parent())
	grotte.remove_from_group(groupe)
	_cuire(grotte, maillage, source)


func oublier(grotte: Node3D) -> void:
	if regions.has(grotte):
		regions[grotte].queue_free()
		regions.erase(grotte)


func _cuire(ile: Node3D, maillage: NavigationMesh, source: NavigationMeshSourceGeometryData3D) -> void:
	var region := NavigationRegion3D.new()
	region.name = "Chemins_" + String(ile.name)
	add_child(region)
	regions[ile] = region
	NavigationServer3D.bake_from_source_geometry_data_async(maillage, source, _finir.bind(ile.get_instance_id(), region, maillage))


func _finir(ile_id: int, region: Variant, maillage: NavigationMesh) -> void:
	_occupe = false
	var ile := instance_from_id(ile_id) as Node3D
	if is_instance_valid(region) and ile:
		region.navigation_mesh = maillage
		ile_prete.emit(ile)
