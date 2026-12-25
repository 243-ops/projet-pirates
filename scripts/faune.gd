extends Node3D
## De petits crabes sur les plages : ils flânent, et filent de côté quand on approche.
## Rien ne bouge tant que le joueur est loin de l'île.

@export var rayon := 40.0
@export var nombre := 7

var crabes: Array = []
var _hasard := RandomNumberGenerator.new()


func _ready() -> void:
	_hasard.seed = hash(global_position)
	for i in 3:
		await get_tree().physics_frame
	for i in nombre:
		var p := Vector2.from_angle(_hasard.randf() * TAU) * rayon * _hasard.randf_range(0.8, 0.9)
		var sol := _au_sol(Vector3(p.x, 0, p.y))
		if sol.y < 0.35 or sol.y > 2.5:
			continue
		var c := _construire()
		c.position = sol
		crabes.append({"noeud": c, "vers": Vector3.ZERO, "attente": _hasard.randf() * 3.0, "vitesse": 0.0, "phase": _hasard.randf() * 6.0})


func _au_sol(p: Vector3) -> Vector3:
	var g := to_global(p)
	var touche := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * 6.0, g + Vector3.DOWN * 6.0, 1))
	return to_local(touche["position"]) if not touche.is_empty() else p + Vector3.DOWN * 50.0


func _construire() -> Node3D:
	var c := Node3D.new()
	var rouge := StandardMaterial3D.new()
	rouge.albedo_color = Color.from_hsv(_hasard.randf_range(0.0, 0.07), 0.75, 0.8)
	var noir := StandardMaterial3D.new()
	noir.albedo_color = Color(0.05, 0.05, 0.05)
	var carapace := SphereMesh.new()
	carapace.radius = 0.2
	carapace.height = 0.22
	carapace.radial_segments = 10
	carapace.rings = 5
	_piece(c, carapace, rouge, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(1.2, 1, 0.9))
	var patte := BoxMesh.new()
	patte.size = Vector3(0.2, 0.03, 0.03)
	for cote in [-1.0, 1.0]:
		for i in 3:
			_piece(c, patte, rouge, Vector3(0.28 * cote, 0.1, -0.1 + 0.1 * i), Vector3(0, 0, -0.7 * cote))
		_piece(c, carapace, rouge, Vector3(0.24 * cote, 0.17, 0.2), Vector3.ZERO, Vector3(0.42, 0.6, 0.6))
		_piece(c, carapace, noir, Vector3(0.07 * cote, 0.32, 0.13), Vector3.ZERO, Vector3.ONE * 0.16)
	add_child(c)
	return c


func _piece(parent: Node3D, forme: Mesh, matiere: Material, lieu: Vector3, rot: Vector3, taille := Vector3.ONE) -> void:
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.material_override = matiere
	m.position = lieu
	m.rotation = rot
	m.scale = taille
	m.visibility_range_end = 45.0
	parent.add_child(m)


func _physics_process(delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or crabes.is_empty() or joueur.global_position.distance_to(global_position) > rayon + 30.0:
		return
	for c in crabes:
		var n: Node3D = c["noeud"]
		var fuite := n.global_position - joueur.global_position
		fuite.y = 0.0
		if fuite.length() < 4.5:
			c["vers"] = fuite.normalized().rotated(Vector3.UP, sin(c["phase"]) * 0.7)
			c["vitesse"] = 4.2
			c["attente"] = 0.8
		else:
			c["attente"] -= delta
			if c["attente"] <= 0.0:
				c["attente"] = _hasard.randf_range(1.0, 4.0)
				c["vitesse"] = 0.0 if c["vitesse"] > 0.0 else 0.7
				c["vers"] = Vector3.FORWARD.rotated(Vector3.UP, _hasard.randf() * TAU)
		if c["vitesse"] <= 0.0:
			continue
		var suite := _au_sol(n.position + c["vers"] * c["vitesse"] * delta)
		# Il reste sur le sable : ni dans l'eau, ni sur un rocher.
		if suite.y < 0.3 or absf(suite.y - n.position.y) > 0.35:
			c["vers"] = c["vers"].rotated(Vector3.UP, 1.9)
			continue
		n.position = suite
		# Un crabe marche de côté.
		n.rotation.y = lerp_angle(n.rotation.y, atan2(c["vers"].x, c["vers"].z) + PI / 2.0, 8.0 * delta)
		n.rotation.z = sin(Time.get_ticks_msec() * 0.03 + c["phase"]) * 0.08
