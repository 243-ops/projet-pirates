extends Node3D
## Sème des matériaux à récolter sur une île (voir scenes/items/ressource.gd).
## Les points sont tirés au hasard (toujours les mêmes, grâce à la graine) dans un anneau
## autour du nœud, puis posés sur le sol. On évite les toits et l'eau.

const Fouilles := preload("res://scripts/fouilles.gd")
const Ressource = preload("res://scenes/items/ressource.gd")
const Filon = preload("res://scenes/items/filon.gd")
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


## Rochers à la pioche (scripts/minerais.gd), semés plutôt vers le bord de l'île.
@export var filons: PackedStringArray = []
@export var nombre_filons := 0
## Tas de bois flotté sur la laisse de mer.
@export var bois_flottes := 0
## Endroits permis : fonction(position dans l'île) → vrai ou faux (facultatif).
var libre: Callable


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
				or touche["position"].y > global_position.y + hauteur_max or Fouilles.occupe(touche["position"]):
			continue
		var ressource := Ressource.new()
		ressource.materiau = materiaux[hasard.randi() % materiaux.size()]
		ressource.normale = touche["normal"]
		ressource.position = to_local(touche["position"])
		add_child(ressource)
		poses += 1
	_semer_au_bord(espace, hasard, bois_flottes, 0.45, 1.25, 0.8, func(touche: Dictionary) -> Node3D:
		var bois := Ressource.new()
		bois.materiau = "bois_flotte"
		bois.normale = touche["normal"]
		return bois)
	if not filons.is_empty():
		_semer_au_bord(espace, hasard, nombre_filons, 1.0, hauteur_max + 6.0, 0.55, func(_touche: Dictionary) -> Node3D:
			var filon := Filon.new()
			filon.materiau = filons[hasard.randi() % filons.size()]
			filon.scale = Vector3.ONE * 0.8
			filon.rotation.y = hasard.randf() * TAU
			return filon)


## Pose « combien » objets au hasard entre deux altitudes, loin des lieux habités et des objets solides.
func _semer_au_bord(espace: PhysicsDirectSpaceState3D, hasard: RandomNumberGenerator, combien: int, bas: float, haut: float, plat: float, fabrique: Callable) -> void:
	var places: Array[Vector3] = []
	var plan: Image = DecorDepart.image() if suit_le_plan else null
	for essai in combien * 40:
		if places.size() >= combien:
			return
		var angle := hasard.randf() * TAU
		var r := lerpf(rayon_max * 0.45, rayon_max * 1.12, hasard.randf())
		var point := global_position + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		if plan and (DecorDepart.plan(plan, point.x, point.z).r > 0.05 or Vector2(point.x, point.z - 58.0).length() < 18.0):
			continue
		var requete := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 40.0, point + Vector3.DOWN * 5.0)
		var touche := espace.intersect_ray(requete)
		if touche.is_empty() or touche["collider"].is_in_group("modele_solide") or touche["normal"].y < plat:
			continue
		var nom := String(touche["collider"].name)
		if not nom.begins_with("Plage") and not nom.begins_with("Colline") and not nom.begins_with("Sol"):
			continue
		var y: float = touche["position"].y - global_position.y
		if y < bas or y > haut or places.any(func(p): return p.distance_to(touche["position"]) < 7.0):
			continue
		if (libre.is_valid() and not libre.call(touche["position"] - global_position)) or Fouilles.occupe(touche["position"]):
			continue
		places.append(touche["position"])
		var objet: Node3D = fabrique.call(touche)
		objet.position = to_local(touche["position"])
		add_child(objet)
