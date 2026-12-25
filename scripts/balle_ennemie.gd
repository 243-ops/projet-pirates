extends Node3D
## Un tir ennemi : assez lent pour être esquivé (pas de côté, roulade) et bloqué par le décor.

const Effets = preload("res://scripts/effets.gd")

var vitesse := Vector3.ZERO
var degats := 8
var couleur := Color(1.0, 0.6, 0.25)
var tireur: Node3D
var temps := 5.0
## > 0 : le tir suit le joueur (radians par seconde).
var cherche := 0.0


func _ready() -> void:
	var boule := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	boule.mesh = sphere
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = couleur.lightened(0.5) * 2.0
	boule.material_override = m
	add_child(boule)
	var trainee := CPUParticles3D.new()
	trainee.amount = 24
	trainee.lifetime = 0.35
	trainee.local_coords = false
	var maille := QuadMesh.new()
	maille.size = Vector2.ONE * 0.45
	maille.material = Effets.matiere_particule(true)
	trainee.mesh = maille
	trainee.gravity = Vector3.ZERO
	trainee.color = Color(couleur, 0.6)
	add_child(trainee)


func _physics_process(delta: float) -> void:
	temps -= delta
	var suite := global_position + vitesse * delta
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if cherche > 0.0 and joueur:
		var vers := (joueur.global_position + Vector3.UP - global_position).normalized()
		vitesse = vitesse.normalized().slerp(vers, clampf(cherche * delta, 0.0, 1.0)).normalized() * vitesse.length()
	if joueur and not joueur.en_bateau:
		var poitrine := joueur.global_position + Vector3.UP
		if Geometry3D.get_closest_point_to_segment(poitrine, global_position, suite).distance_to(poitrine) < 0.65:
			joueur.subir_degats(degats, global_position - vitesse.normalized())
			_finir()
			return
	var requete := PhysicsRayQueryParameters3D.create(global_position, suite)
	if is_instance_valid(tireur):
		requete.exclude = [tireur.get_rid()]
	if temps <= 0.0 or not get_world_3d().direct_space_state.intersect_ray(requete).is_empty():
		_finir()
		return
	global_position = suite


func _finir() -> void:
	Effets.eclat(get_parent(), global_position, couleur, 8)
	queue_free()


static func tirer(parent: Node, depart: Vector3, direction: Vector3, force: float, qui: Node3D, combien: int, teinte := Color(1.0, 0.6, 0.25), suit := 0.0) -> void:
	var b = load("res://scripts/balle_ennemie.gd").new()
	b.vitesse = direction.normalized() * force
	b.degats = combien
	b.tireur = qui
	b.couleur = teinte
	b.cherche = suit
	parent.add_child(b)
	b.global_position = depart
