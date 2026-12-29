extends "res://scripts/decor_code.gd"
## L'entrée d'une grotte sur une île : un rocher percé, deux lanternes ; E pour descendre (scripts/grottes.gd et grotte.gd).

const Grottes := preload("res://scripts/grottes.gd")

@export var id := "depart"
@export var distance_interaction := 3.6


func _ready() -> void:
	var f: Dictionary = Grottes.GROTTES[id]
	_hasard.seed = hash("bouche" + id)
	rotation.y = deg_to_rad(f["entree"].z)
	var scene: Node = load("res://assets/fabrique/grottes/bouche_%d.glb" % f["bouche"]).instantiate()
	var forme: Mesh = scene.find_children("*", "MeshInstance3D", true, false)[0].mesh
	scene.free()
	var vue := MeshInstance3D.new()
	vue.name = "Rocher"
	vue.mesh = forme
	vue.material_override = Grottes.matiere(id, true)
	add_child(vue)
	var corps := StaticBody3D.new()
	corps.name = "Quai_Rocher"
	corps.add_to_group("modele_solide")
	var c := CollisionShape3D.new()
	c.shape = forme.create_trimesh_shape()
	corps.add_child(c)
	add_child(corps)
	for i in 3:
		await get_tree().physics_frame
	_se_poser()
	add_to_group("interactif")
	add_to_group("grotte")
	_dessiner(_abords, 70.0)
	for s: float in [-1.0, 1.0]:
		var l := Node3D.new()
		l.name = "Lanterne"
		l.position = Vector3(s * (2.35 - 0.62), 2.35, 3.9)
		add_child(l, true)


## Le seuil au niveau du sol, juste devant l'ouverture.
func _se_poser() -> void:
	for r in get_tree().get_nodes_in_group("ile"):
		if r.get("terrain") and r.get("id") == id:
			var q: Vector3 = r.to_local(to_global(Vector3(0, 0, 3.4)))
			global_position.y = r.global_position.y + r.terrain.altitude(q.x, q.z) - 0.03
			return
	var haut := to_global(Vector3(0, 0, 3.4))
	haut.y = 60.0
	var tir := PhysicsRayQueryParameters3D.create(haut, haut + Vector3.DOWN * 64.0, 1)
	tir.exclude = [get_node("Quai_Rocher").get_rid()]
	var touche := get_world_3d().direct_space_state.intersect_ray(tir)
	if touche:
		global_position.y = touche["position"].y - 0.03


func _abords() -> void:
	for s: float in [-1.0, 1.0]:
		_poteau(Vector3(s * 2.35, 3.9, -s), 0.0)
	var bois := _bois(0.5)
	for s: float in [-1.0, 1.0]:
		_a._poutre(bois, Vector3(s * 1.4, -0.3, 1.3), Vector3(s * 1.28, 2.4, 1.3), 0.2, 0.2)
	_a._poutre(bois, Vector3(-1.85, 2.45, 1.3), Vector3(1.85, 2.5, 1.3), 0.24, 0.24)
	_poser("wooden_barrels_01", 0, Vector3(-3.6, 0, 3.6), 20.0, 0.85)
	_poser("wooden_bucket_01", 0, Vector3(2.9, 0, 3.0), 80.0, 1.0)


func texte_invite() -> String:
	return "E : entrer dans : %s" % Grottes.GROTTES[id]["nom"]


func interagir(joueur: Node3D) -> void:
	var dehors := to_global(Vector3(0, 0.4, 3.2))
	load("res://scripts/grotte.gd").entrer(joueur, id, dehors)
