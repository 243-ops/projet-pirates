extends Node
## Chasseurs de primes : quand la prime du joueur est assez haute, des chasseurs le retrouvent
## de temps en temps sur la terre ferme. Plus la prime est grosse, plus ils sont nombreux et forts.

const BANDIT := preload("res://scenes/ennemis/bandit.tscn")
const PRIME_MINIMALE := 1500
const DELAI := 150.0

var attente := DELAI
var chasseurs: Array[Node] = []


func _process(delta: float) -> void:
	chasseurs = chasseurs.filter(func(c): return is_instance_valid(c))
	if GameState.prime < PRIME_MINIMALE or not chasseurs.is_empty() or GameState.en_dialogue:
		return
	attente -= delta
	if attente > 0.0:
		return
	attente = DELAI
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or not joueur.is_visible_in_tree():
		return
	var nombre := clampi(1 + GameState.prime / 8000, 1, 3)
	for i in nombre:
		var p: Variant = _point_libre(joueur.global_position)
		if p == null:
			continue
		var c := BANDIT.instantiate()
		var force := clampf(GameState.prime / 5000.0, 0.3, 4.0)
		c.vie_max = int(60 + 40 * force)
		c.degats = int(8 + 4 * force)
		c.armure = clampf(0.08 * force, 0.0, 0.4)
		c.butin = int(20 + 15 * force)
		c.prime_gagnee = int(100 + 50 * force)
		c.distance_detection = 45.0
		c.distance_abandon = 70.0
		get_tree().current_scene.add_child(c)
		c.global_position = p
		chasseurs.append(c)
	if not chasseurs.is_empty():
		GameState.afficher_message("Des chasseurs de primes t'ont retrouvé ! Ta tête vaut %d or…" % GameState.prime)


## Un point sur une île, à une vingtaine de mètres du joueur, ou null.
func _point_libre(centre: Vector3) -> Variant:
	var espace: PhysicsDirectSpaceState3D = (get_tree().current_scene as Node3D).get_world_3d().direct_space_state
	for essai in 10:
		var angle := randf() * TAU
		var p := centre + Vector3(cos(angle), 0, sin(angle)) * randf_range(16.0, 24.0)
		var requete := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p + Vector3.DOWN * 10.0)
		var touche: Dictionary = espace.intersect_ray(requete)
		if not touche.is_empty() and touche["position"].y > 0.6 and touche["normal"].y > 0.7:
			return touche["position"] + Vector3.UP * 1.0
	return null
