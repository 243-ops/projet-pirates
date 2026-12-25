extends Node3D
## Sème des modèles de décor (arbres, buissons, herbes, rochers…) autour de ce nœud.
## Chaque modèle est posé sur le sol trouvé par un rayon vertical, seulement si ce sol
## est l'un des nœuds de `sols` (ex. « Plage », « Colline ») : jamais sur un toit ni dans l'eau.
## Le tirage est fixe (graine) : le décor est le même à chaque partie.

@export var modeles: Array[PackedScene] = []
@export var nombre := 20
@export var rayon_min := 0.0
@export var rayon_max := 50.0
## Hauteur voulue du modèle (m), tirée entre ces deux valeurs.
@export var hauteur_min := 1.0
@export var hauteur_max := 2.0
@export var graine := 1
const Matieres = preload("res://scripts/matieres.gd")
const Palmier = preload("res://scripts/palmier.gd")

## Noms des nœuds de sol acceptés.
@export var sols: PackedStringArray = ["Plage", "Colline"]
## Hauteur minimale du sol (évite le bord de l'eau).
@export var sol_min := 0.9
## Zones à laisser libres, en coordonnées globales : (x, z, rayon).
@export var zones_libres: Array[Vector3] = []
## Rayon du cylindre de collision (0 = on passe à travers, pour l'herbe et les fleurs).
@export var rayon_collision := 0.0

## Retouche facultative de chaque modèle : fonction(modèle, chemin du fichier).
var retouche := Callable()


func _ready() -> void:
	if modeles.is_empty():
		return
	# Attendre que les formes CSG aient créé leurs collisions.
	await get_tree().physics_frame
	await get_tree().physics_frame
	_semer()


func _semer() -> void:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var espace := get_world_3d().direct_space_state
	var poses := 0
	var essais := 0
	while poses < nombre and essais < nombre * 8:
		essais += 1
		var angle := hasard.randf() * TAU
		var r := sqrt(hasard.randf_range(rayon_min * rayon_min, rayon_max * rayon_max))
		var p := global_position + Vector3(cos(angle) * r, 0, sin(angle) * r)
		var choix := hasard.randi() % modeles.size()
		var hauteur := hasard.randf_range(hauteur_min, hauteur_max)
		var tourne := hasard.randf() * TAU
		if _dans_zone_libre(p):
			continue
		var requete := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 80, p + Vector3.DOWN * 20)
		var touche := espace.intersect_ray(requete)
		if touche.is_empty() or touche.position.y < sol_min:
			continue
		var objet = touche.collider
		if not (objet is Node and String(objet.name) in sols):
			continue
		if touche.normal.y < 0.75:
			continue
		_poser(modeles[choix], touche.position, hauteur, tourne)
		poses += 1


func _dans_zone_libre(p: Vector3) -> bool:
	for z in zones_libres:
		if Vector2(p.x - z.x, p.z - z.y).length() < z.z:
			return true
	return false


func _poser(scene: PackedScene, position_sol: Vector3, hauteur: float, tourne: float) -> void:
	var modele: Node3D
	if scene.resource_path.contains("PalmTree"):
		modele = Node3D.new()
		modele.add_child(Palmier.creer(absi(int(position_sol.x * 7.0 + position_sol.z * 13.0)), 8.0))
	else:
		modele = scene.instantiate()
		Matieres.decor(modele, scene.resource_path)
	if retouche.is_valid():
		retouche.call(modele, scene.resource_path)
	add_child(modele)
	var boite := _boite(modele)
	if boite.size.y > 0.0:
		modele.scale = Vector3.ONE * (hauteur / boite.size.y)
	modele.global_position = position_sol - Vector3(0, boite.position.y * modele.scale.y + 0.05, 0)
	modele.rotation.y = tourne
	if rayon_collision > 0.0:
		var corps := StaticBody3D.new()
		var forme := CollisionShape3D.new()
		var cylindre := CylinderShape3D.new()
		cylindre.radius = rayon_collision
		cylindre.height = hauteur
		forme.shape = cylindre
		forme.position.y = hauteur / 2.0
		corps.add_child(forme)
		add_child(corps)
		corps.global_position = position_sol


## Boîte englobante des maillages, dans le repère du modèle (échelle 1).
func _boite(racine: Node) -> AABB:
	var resultat := AABB()
	var premier := true
	var piles: Array = [[racine, Transform3D.IDENTITY]]
	while not piles.is_empty():
		var e: Array = piles.pop_back()
		var n: Node = e[0]
		var t: Transform3D = e[1]
		if n is MeshInstance3D and n.mesh:
			var b: AABB = t * n.mesh.get_aabb()
			resultat = b if premier else resultat.merge(b)
			premier = false
		for enfant in n.get_children():
			piles.append([enfant, t * enfant.transform if enfant is Node3D else t])
	return resultat
