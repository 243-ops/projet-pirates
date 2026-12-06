extends RigidBody3D
## Ce que lance le pouvoir. Sa forme et son comportement viennent des règles du Pouvoir.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")

var duree_de_vie := 4.0
var degats := 20
## Un pouvoir qui rebondit continue sa route après avoir touché.
var traverse := false
var deja_touches: Array = []


func configurer(pouvoir: Pouvoir, direction: Vector3) -> void:
	var visuel := MeshInstance3D.new()
	var collision := CollisionShape3D.new()
	var t := pouvoir.taille

	match pouvoir.forme:
		Pouvoir.Forme.BOULE:
			var sphere := SphereMesh.new()
			sphere.radius = 0.4 * t
			sphere.height = 0.8 * t
			visuel.mesh = sphere
			var forme_sphere := SphereShape3D.new()
			forme_sphere.radius = 0.4 * t
			collision.shape = forme_sphere
		Pouvoir.Forme.LANCE:
			var capsule := CapsuleMesh.new()
			capsule.radius = 0.15 * t
			capsule.height = 1.6 * t
			visuel.mesh = capsule
			visuel.rotation_degrees.x = 90.0
			var forme_capsule := CapsuleShape3D.new()
			forme_capsule.radius = 0.15 * t
			forme_capsule.height = 1.6 * t
			collision.shape = forme_capsule
			collision.rotation_degrees.x = 90.0
		Pouvoir.Forme.VAGUE:
			var boite := BoxMesh.new()
			boite.size = Vector3(3.0, 1.0, 0.4) * t
			visuel.mesh = boite
			var forme_boite := BoxShape3D.new()
			forme_boite.size = boite.size
			collision.shape = forme_boite

	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = pouvoir.couleur
	matiere.emission_enabled = true
	matiere.emission = pouvoir.couleur
	matiere.emission_energy_multiplier = 2.0
	visuel.material_override = matiere
	add_child(visuel)
	add_child(collision)

	var physique := PhysicsMaterial.new()
	physique.bounce = 0.8 if pouvoir.rebondit else 0.0
	physics_material_override = physique
	gravity_scale = 0.4 if pouvoir.rebondit else 0.0

	if absf(direction.normalized().dot(Vector3.UP)) < 0.99:
		global_basis = Basis.looking_at(direction, Vector3.UP)
	linear_velocity = direction * pouvoir.vitesse

	# Dégâts : une plus grosse attaque frappe plus fort, une plus rapide aussi.
	degats = int(10.0 + 12.0 * t + pouvoir.vitesse * 0.3)
	traverse = pouvoir.rebondit
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_touche)


func _on_touche(corps: Node) -> void:
	if corps.has_method("subir_degats") and not deja_touches.has(corps):
		deja_touches.append(corps)
		corps.subir_degats(degats, global_position)
	if not traverse:
		queue_free()


func _physics_process(delta: float) -> void:
	duree_de_vie -= delta
	if duree_de_vie <= 0.0:
		queue_free()
