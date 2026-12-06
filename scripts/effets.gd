extends RefCounted
## Petits effets visuels réutilisables (éclats, explosions, gerbes d'eau).
## Tout est construit en code et se supprime tout seul.


## Une gerbe de petites particules (impact d'un projectile).
static func eclat(parent: Node, position: Vector3, couleur: Color, quantite := 14, vitesse := 5.0) -> void:
	if parent == null:
		return
	var gerbe := CPUParticles3D.new()
	gerbe.one_shot = true
	gerbe.explosiveness = 1.0
	gerbe.amount = quantite
	gerbe.lifetime = 0.6
	var maillage := BoxMesh.new()
	maillage.size = Vector3.ONE * 0.15
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.emission_enabled = true
	matiere.emission = couleur
	maillage.material = matiere
	gerbe.mesh = maillage
	gerbe.direction = Vector3.UP
	gerbe.spread = 180.0
	gerbe.initial_velocity_min = vitesse * 0.5
	gerbe.initial_velocity_max = vitesse
	gerbe.gravity = Vector3(0, -12, 0)
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 1))
	courbe.add_point(Vector2(1, 0.1))
	gerbe.scale_amount_curve = courbe
	parent.add_child(gerbe)
	gerbe.global_position = position
	gerbe.emitting = true
	gerbe.get_tree().create_timer(1.5).timeout.connect(gerbe.queue_free)


## Une boule lumineuse qui gonfle puis disparaît, avec un éclat.
static func explosion(parent: Node, position: Vector3, couleur: Color, rayon: float) -> void:
	if parent == null:
		return
	var boule := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	boule.mesh = sphere
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.albedo_color = Color(couleur.lightened(0.4), 0.7)
	boule.material_override = matiere
	parent.add_child(boule)
	boule.global_position = position
	boule.scale = Vector3.ONE * 0.2
	var animation := boule.create_tween()
	animation.set_parallel()
	animation.tween_property(boule, "scale", Vector3.ONE * rayon, 0.25).set_ease(Tween.EASE_OUT)
	animation.tween_property(matiere, "albedo_color:a", 0.0, 0.4)
	animation.chain().tween_callback(boule.queue_free)
	eclat(parent, position, couleur, 24, 9.0)


## Une gerbe d'eau (boulet qui tombe dans la mer).
static func gerbe_eau(parent: Node, position: Vector3) -> void:
	eclat(parent, Vector3(position.x, 0.2, position.z), Color(0.85, 0.95, 1.0), 20, 7.0)
