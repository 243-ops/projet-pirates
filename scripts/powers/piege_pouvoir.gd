extends Node3D
## Un pouvoir caché au sol (déclencheur « Piège ») : il se déclenche quand un ennemi approche.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Lanceur = preload("res://scripts/powers/lanceur.gd")
const Effets = preload("res://scripts/effets.gd")
const PIEGES_MAX := 3
const PORTEE := 3.0
const BONUS := 1.5

var joueur: Node3D
var pouvoir: Pouvoir
var force := 1.0
var temps := 0.0
var _coeur: MeshInstance3D


static func poser(qui: Node3D, p: Pouvoir, lieu: Vector3, force_du_tir: float) -> void:
	var pieges := qui.get_tree().get_nodes_in_group("piege_pouvoir")
	if pieges.size() >= PIEGES_MAX:
		pieges[0].remove_from_group("piege_pouvoir")
		pieges[0].queue_free()
	var piege := new()
	piege.joueur = qui
	piege.pouvoir = p.duplicate()
	piege.force = force_du_tir * BONUS
	piege.add_to_group("piege_pouvoir")
	qui.get_tree().current_scene.add_child(piege)
	piege.global_position = lieu + Vector3.UP * 0.1


func _ready() -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2.ONE * 2.2
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/powers/nappe.gdshader")
	m.set_shader_parameter("couleur", pouvoir.couleur)
	m.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	plan.material = m
	var rond := MeshInstance3D.new()
	rond.mesh = plan
	add_child(rond)
	var cristal := PrismMesh.new()
	cristal.size = Vector3(0.3, 0.55, 0.3)
	var lueur := StandardMaterial3D.new()
	lueur.albedo_color = pouvoir.couleur.lightened(0.5)
	lueur.emission_enabled = true
	lueur.emission = pouvoir.couleur
	lueur.emission_energy_multiplier = 2.5
	cristal.material = lueur
	_coeur = MeshInstance3D.new()
	_coeur.mesh = cristal
	add_child(_coeur)


func _physics_process(delta: float) -> void:
	temps += delta
	_coeur.position.y = 0.5 + sin(temps * 3.0) * 0.08
	_coeur.rotation.y = temps * 2.0
	if temps > 40.0 or not is_instance_valid(joueur):
		queue_free()
		return
	if temps < 0.5:
		return
	for ennemi in get_tree().get_nodes_in_group("ennemi"):
		if ennemi.global_position.distance_to(global_position) < PORTEE:
			_declencher(ennemi)
			return


func _declencher(ennemi: Node3D) -> void:
	set_physics_process(false)
	var depart := global_position + Vector3.UP * 0.7
	var vers := (ennemi.global_position + Vector3.UP - depart).normalized()
	Effets.onde(get_parent(), global_position, pouvoir.couleur, PORTEE, 0.3)
	Sons.jouer("explosion", global_position, -8.0)
	Lanceur.salve(joueur, pouvoir, depart, vers, ennemi.global_position, force)
	queue_free()
