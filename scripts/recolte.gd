extends Node3D
## Sème des matériaux à récolter sur une île (voir scenes/items/ressource.gd).
## Les points sont tirés au hasard (toujours les mêmes, grâce à la graine) dans un anneau
## autour du nœud, puis posés sur le sol. On évite les toits et l'eau.

const Ressource = preload("res://scenes/items/ressource.gd")
const DecorDepart = preload("res://scripts/decor_depart.gd")

## Matériaux possibles ; un même matériau peut être répété pour être plus fréquent.
@export var materiaux: PackedStringArray = ["lin"]
@export var nombre := 10
@export var rayon_min := 5.0
@export var rayon_max := 30.0
@export var graine := 1
## Île du Départ : seulement dans les prés du plan du sol, jamais sur les sentiers.
@export var suit_le_plan := false
## Rien plus haut que ça au-dessus de l'île (m) ; plus bas dans une cité, à cause des toits.
@export var hauteur_max := 12.0


func _ready() -> void:
	# On attend que les collisions des îles (CSG) soient prêtes.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var espace := get_world_3d().direct_space_state
	var plan: Image = DecorDepart.image() if suit_le_plan else null
	var poses := 0
	for essai in nombre * (16 if plan else 4):
		if poses >= nombre:
			break
		var angle := hasard.randf() * TAU
		var r := sqrt(lerpf(rayon_min * rayon_min, rayon_max * rayon_max, hasard.randf()))
		var point := global_position + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		if plan:
			var sol := DecorDepart.plan(plan, point.x, point.z)
			if sol.g < 0.45 or sol.r > 0.15:
				continue
		var requete := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 40.0, point + Vector3.DOWN * 5.0)
		var touche := espace.intersect_ray(requete)
		if not touche.is_empty() and touche["collider"].is_in_group("modele_solide"):
			continue
		if touche.is_empty() or touche["normal"].y < 0.8 or touche["position"].y < 0.5 \
				or touche["position"].y > global_position.y + hauteur_max:
			continue
		var ressource := Ressource.new()
		ressource.materiau = materiaux[hasard.randi() % materiaux.size()]
		ressource.normale = touche["normal"]
		ressource.position = to_local(touche["position"])
		add_child(ressource)
		poses += 1
