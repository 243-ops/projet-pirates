extends Node3D
## Un boulet de canon : il suit une courbe (gravité) et touche le premier navire
## (groupe « navire ») qui passe à portée, sauf celui qui l'a tiré.

const Effets = preload("res://scripts/effets.gd")
const GRAVITE := 9.8

var vitesse := Vector3.ZERO
var degats := 20
var tireur: Node3D = null
var duree_de_vie := 6.0


func _ready() -> void:
	var boule := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.6
	boule.mesh = sphere
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = Color(0.12, 0.12, 0.13)
	matiere.metallic = 0.6
	boule.material_override = matiere
	add_child(boule)


func _physics_process(delta: float) -> void:
	vitesse.y -= GRAVITE * delta
	global_position += vitesse * delta
	duree_de_vie -= delta

	for navire in get_tree().get_nodes_in_group("navire"):
		if navire == tireur or not is_instance_valid(navire):
			continue
		var centre: Vector3 = navire.global_position + Vector3.UP * 1.0
		if global_position.distance_to(centre) < navire.rayon_coque:
			navire.subir_degats(degats, global_position)
			Effets.explosion(get_parent(), global_position, Color(1.0, 0.55, 0.2), 1.6)
			Effets.bouffee(get_parent(), global_position, Color(0.42, 0.27, 0.15), 22, 0.3, 1.2, 9.0, Vector3(0, -11, 0))
			Sons.jouer("bois_brise", global_position)
			queue_free()
			return

	if global_position.y < 0.0:
		Effets.gerbe_eau(get_parent(), global_position)
		Sons.jouer("plouf", global_position, -3.0)
		queue_free()
	elif duree_de_vie <= 0.0:
		queue_free()


## Crée et lance un boulet depuis « depart » vers « direction » (déjà inclinée vers le haut).
static func tirer(parent: Node, depart: Vector3, direction: Vector3, force: float, qui: Node3D, combien: int) -> void:
	var boulet = load("res://scripts/boulet.gd").new()
	boulet.vitesse = direction.normalized() * force
	boulet.tireur = qui
	boulet.degats = combien
	parent.add_child(boulet)
	boulet.global_position = depart
	Effets.canon(parent, depart, direction)
	Sons.jouer("canon", depart)
