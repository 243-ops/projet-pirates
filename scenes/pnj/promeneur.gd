extends "res://scenes/pnj/pnj.gd"
## Un habitant qui se promène d'un point à l'autre, en boucle.
## Il s'arrête pour discuter, et quand le joueur lui barre le chemin.
## Les points sont donnés par rapport à sa position de départ.

@export var points: PackedVector3Array = [Vector3(0, 0, 0), Vector3(6, 0, 0)]
@export var vitesse_marche := 1.4
@export var pause_min := 2.0
@export var pause_max := 5.0

var depart := Vector3.ZERO
var index_point := 0
var attente := 0.0


func _ready() -> void:
	super()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	modele.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	depart = global_position
	# Le premier point est souvent la position de départ : on vise directement le suivant.
	if points.size() > 1 and points[0].length() < 0.15:
		index_point = 1
	attente = randf_range(0.0, pause_min)


func _physics_process(delta: float) -> void:
	if points.is_empty() or is_instance_valid(interlocuteur):
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur and joueur.global_position.distance_to(global_position) < 1.6:
		modele.jouer(animation_repos)
		return
	if attente > 0.0:
		attente -= delta
		return
	var cible := depart + points[index_point]
	var vers := cible - global_position
	vers.y = 0.0
	if vers.length() < 0.15:
		index_point = (index_point + 1) % points.size()
		attente = randf_range(pause_min, pause_max)
		modele.jouer(animation_repos)
		return
	var pas := vers.normalized() * minf(vitesse_marche * delta, vers.length())
	global_position += pas
	angle_de_repos = atan2(-vers.x, -vers.z)
	modele.jouer("Walking_A", 0.9)
