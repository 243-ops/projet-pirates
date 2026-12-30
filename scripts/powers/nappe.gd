extends Node3D
## La nappe laissée au sol par un tir (trace « Nappe ») : tant qu'un ennemi reste dedans,
## il prend un peu de dégâts et les effets du fruit.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Effets = preload("res://scripts/effets.gd")
const DUREE := 5.0
const NAPPES_MAX := 6

var rayon := 2.5
var degats := 4
var pouvoir: Pouvoir
var temps := 0.0
var _coup := 0.2
var _matiere := ShaderMaterial.new()


static func poser(joueur: Node3D, p: Pouvoir, lieu: Vector3, degats_du_tir: int) -> void:
	var espace := joueur.get_world_3d().direct_space_state
	var requete := PhysicsRayQueryParameters3D.create(lieu + Vector3.UP, lieu + Vector3.DOWN * 8.0)
	var ignores: Array[RID] = [joueur.get_rid()]
	for corps in joueur.get_tree().get_nodes_in_group("ennemi"):
		if corps is CollisionObject3D:
			ignores.append(corps.get_rid())
	requete.exclude = ignores
	var sol := espace.intersect_ray(requete)
	if sol.is_empty():
		return
	var nappes := joueur.get_tree().get_nodes_in_group("nappe")
	if nappes.size() >= NAPPES_MAX:
		nappes[0].remove_from_group("nappe")
		nappes[0].queue_free()
	var n := new()
	n.pouvoir = p
	n.rayon = 1.5 + p.taille
	n.degats = maxi(1, int(degats_du_tir * 0.25))
	n.add_to_group("nappe")
	joueur.get_tree().current_scene.add_child(n)
	n.global_position = sol["position"] + Vector3.UP * 0.08
	var normale: Vector3 = sol["normal"]
	if normale.dot(Vector3.UP) < 0.999:
		n.quaternion = Quaternion(Vector3.UP, normale)


func _ready() -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2.ONE * rayon * 2.0
	_matiere.shader = preload("res://scripts/powers/nappe.gdshader")
	_matiere.set_shader_parameter("couleur", pouvoir.couleur)
	_matiere.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	plan.material = _matiere
	var visuel := MeshInstance3D.new()
	visuel.mesh = plan
	visuel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visuel)


func _physics_process(delta: float) -> void:
	temps += delta
	_matiere.set_shader_parameter("force", minf(temps * 4.0, 1.0) * clampf((DUREE - temps) * 1.5, 0.0, 1.0))
	if temps >= DUREE:
		queue_free()
		return
	_coup -= delta
	if _coup > 0.0:
		return
	_coup = 0.7
	Effets.bouffee(get_parent(), global_position + Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)) * rayon * 0.5,
		Color(pouvoir.couleur, 0.7), 3, 0.4, 0.9, 0.6, Vector3.UP * 1.2, true)
	for ennemi in get_tree().get_nodes_in_group("pantin" if pouvoir.has_meta("essai") else "ennemi"):
		var ecart: Vector3 = ennemi.global_position - global_position
		if Vector2(ecart.x, ecart.z).length() < rayon and absf(ecart.y) < 2.0 and ennemi.has_method("subir_attaque"):
			ennemi.subir_attaque({"degats": degats, "origine": ennemi.global_position, "perforant": false,
				"element": pouvoir.element, "effets": pouvoir.effets, "regles": pouvoir.regles(), "leger": true})
