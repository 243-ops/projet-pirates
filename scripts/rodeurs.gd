extends Node3D
## Petites bandes d'ennemis qui rôdent à l'écart, et qui reviennent quelques minutes après avoir été vaincues
## (seulement si le joueur est loin). « surveiller() » donne aussi ce retour aux bandits des autres îles.

const BANDIT := preload("res://scenes/ennemis/bandit.tscn")
const RETOUR := 240.0
## Île → bandes : centre (x, z), rôles, et force (vie, dégâts, butin).
const BANDES := {
	"depart": [
		{"ou": Vector2(38, -28), "roles": ["bretteur", "bretteur"], "vie": 30, "degats": 4, "butin": 6},
		{"ou": Vector2(8, -47), "roles": ["bretteur", "tireur"], "vie": 34, "degats": 4, "butin": 7},
		{"ou": Vector2(50, -3), "roles": ["bretteur"], "vie": 30, "degats": 4, "butin": 6},
	],
	"recif": [
		{"ou": Vector2(-20, -14), "roles": ["bretteur", "tireur"], "vie": 55, "degats": 8, "butin": 12},
		{"ou": Vector2(18, -18), "roles": ["brute"], "vie": 60, "degats": 8, "butin": 16},
	],
}

var id := ""


func _ready() -> void:
	for i in 3:
		await get_tree().physics_frame
	for bande in BANDES.get(id, []):
		for i in bande["roles"].size():
			var ecart := Vector2.from_angle(TAU * i / bande["roles"].size() + 0.6) * 2.4
			var fabrique := _un_bandit.bind(bande, i)
			var p: Vector2 = bande["ou"] + ecart
			var b: Node3D = fabrique.call()
			b.position = Vector3(p.x, _sol(p) + 0.6, p.y)
			add_child(b)
			surveiller(self, b, fabrique)


func _un_bandit(bande: Dictionary, i: int) -> Node3D:
	var b := BANDIT.instantiate()
	b.role = bande["roles"][i]
	b.vie_max = bande["vie"]
	b.degats = bande["degats"]
	b.butin = bande["butin"]
	b.vitesse = 4.0
	b.distance_detection = 13.0
	b.distance_abandon = 26.0
	return b


func _sol(p: Vector2) -> float:
	var haut := global_position + Vector3(p.x, 40.0, p.y)
	var touche := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(haut, haut + Vector3.DOWN * 60.0, 1))
	return touche["position"].y - global_position.y if touche else 1.0


## Quand ce bandit est vaincu, un autre (fait par « fabrique ») prend sa place plus tard, loin des yeux du joueur.
static func surveiller(parent: Node3D, bandit: Node3D, fabrique: Callable) -> void:
	var place := bandit.position
	bandit.vaincu.connect(func(_b: Node3D) -> void: _faire_revenir(parent, place, fabrique))


static func _faire_revenir(parent: Node3D, place: Vector3, fabrique: Callable) -> void:
	await parent.get_tree().create_timer(RETOUR, false).timeout
	while is_instance_valid(parent) and parent.is_inside_tree():
		var joueur := parent.get_tree().get_first_node_in_group("joueur") as Node3D
		if joueur and joueur.global_position.distance_to(parent.to_global(place)) > 45.0:
			var b: Node3D = fabrique.call()
			b.position = place
			parent.add_child(b)
			surveiller(parent, b, fabrique)
			return
		await parent.get_tree().create_timer(5.0, false).timeout
