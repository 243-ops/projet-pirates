extends Node3D
## Sème des matériaux à récolter sur une île (voir scenes/items/ressource.gd).
## Les points sont tirés au hasard (toujours les mêmes, grâce à la graine) dans un anneau
## autour du nœud, puis posés sur le sol. On évite les toits et l'eau.

const Ressource = preload("res://scenes/items/ressource.gd")

## Matériaux possibles ; un même matériau peut être répété pour être plus fréquent.
@export var materiaux: PackedStringArray = ["lin"]
@export var nombre := 10
@export var rayon_min := 5.0
@export var rayon_max := 30.0
@export var graine := 1


func _ready() -> void:
	# On attend que les collisions des îles (CSG) soient prêtes.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var espace := get_world_3d().direct_space_state
	var poses := 0
	for essai in nombre * 4:
		if poses >= nombre:
			break
		var angle := hasard.randf() * TAU
		var r := sqrt(lerpf(rayon_min * rayon_min, rayon_max * rayon_max, hasard.randf()))
		var point := global_position + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		var requete := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 40.0, point + Vector3.DOWN * 5.0)
		var touche := espace.intersect_ray(requete)
		if not touche.is_empty() and touche["collider"].is_in_group("modele_solide"):
			continue
		if touche.is_empty() or touche["normal"].y < 0.8 or touche["position"].y < 0.5 \
				or touche["position"].y > global_position.y + 12.0:
			continue
		var ressource := Ressource.new()
		ressource.materiau = materiaux[hasard.randi() % materiaux.size()]
		add_child(ressource)
		ressource.global_position = touche["position"]
		poses += 1
