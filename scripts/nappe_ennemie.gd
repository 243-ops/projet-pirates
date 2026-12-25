extends Node3D
## Une flaque dangereuse laissée par un chef (spores, lave…) : y rester fait mal.

var rayon := 2.0
var degats := 5
var couleur := Color(0.7, 0.4, 1.0)
var duree := 5.0
var temps := 0.0
var _coup := 0.6
var _matiere := ShaderMaterial.new()


static func poser(parent: Node, lieu: Vector3, r: float, combien: int, teinte: Color, secondes := 5.0) -> void:
	var n := new()
	n.rayon = r
	n.degats = combien
	n.couleur = teinte
	n.duree = secondes
	parent.add_child(n)
	n.global_position = lieu + Vector3.UP * 0.1


func _ready() -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2.ONE * rayon * 2.2
	_matiere.shader = preload("res://scripts/powers/nappe.gdshader")
	_matiere.set_shader_parameter("couleur", couleur)
	_matiere.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	plan.material = _matiere
	var m := MeshInstance3D.new()
	m.mesh = plan
	add_child(m)


func _physics_process(delta: float) -> void:
	temps += delta
	_matiere.set_shader_parameter("force", clampf((duree - temps) * 1.5, 0.0, 1.0))
	if temps > duree:
		queue_free()
		return
	_coup -= delta
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if _coup > 0.0 or joueur == null:
		return
	var ecart := joueur.global_position - global_position
	if Vector2(ecart.x, ecart.z).length() < rayon and absf(ecart.y) < 0.8:
		_coup = 0.7
		joueur.subir_degats(degats, global_position)
