extends RigidBody3D
## Ce que lance le pouvoir. Sa forme et son comportement viennent des règles du Pouvoir.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Effets = preload("res://scripts/effets.gd")

var duree_de_vie := 4.0
var degats := 20
## Un pouvoir qui rebondit continue sa route après avoir touché.
var traverse := false
var explose := false
var rayon_explosion := 3.0
var couleur := Color.WHITE
var deja_touches: Array = []
var termine := false
var perforant := false
var element := "eau"
var effets: Array = []
## Pour un pouvoir qui rebondit : coups restants, et dernier coup sur chaque cible (pour la toucher plusieurs fois).
var coups_restants := 1
var derniers_coups := {}
var temps := 0.0


func configurer(pouvoir: Pouvoir, direction: Vector3, multiplicateur := 1.0) -> void:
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
	# Cœur presque blanc, halo d'énergie autour, et une vraie lumière.
	matiere.albedo_color = pouvoir.couleur.lightened(0.6)
	matiere.emission = pouvoir.couleur.lightened(0.35)
	matiere.emission_energy_multiplier = 2.6
	var halo := MeshInstance3D.new()
	halo.mesh = visuel.mesh
	halo.scale = Vector3.ONE * 1.7
	var m_halo := ShaderMaterial.new()
	m_halo.shader = preload("res://scripts/aura.gdshader")
	m_halo.set_shader_parameter("couleur", pouvoir.couleur)
	m_halo.set_shader_parameter("force", 1.6)
	m_halo.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	halo.material_override = m_halo
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visuel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visuel.add_child(halo)
	var lampe := OmniLight3D.new()
	lampe.light_color = pouvoir.couleur
	lampe.light_energy = 2.2
	lampe.omni_range = 6.0 + 2.0 * t
	add_child(lampe)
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
	degats = int(pouvoir.degats_de_base() * multiplicateur)
	perforant = pouvoir.est_perforant()
	element = pouvoir.element
	effets = pouvoir.effets
	perforant = perforant or effets.has("perce")
	traverse = pouvoir.rebondit and not pouvoir.explose
	coups_restants = Pouvoir.COUPS_REBOND if traverse else 1
	explose = pouvoir.explose
	rayon_explosion = 2.5 + 1.0 * t
	couleur = pouvoir.couleur
	_ajouter_trainee(t)
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_touche)


func _on_touche(corps: Node) -> void:
	if termine:
		return
	if explose:
		_exploser()
		return
	# Une même cible peut être frappée à nouveau après un rebond (0,3 s plus tard).
	if corps.has_method("subir_degats") and temps - derniers_coups.get(corps, -1.0) > 0.3:
		derniers_coups[corps] = temps
		frapper(corps, degats)
		coups_restants -= 1
	if not traverse or coups_restants <= 0:
		_finir()
	else:
		Effets.eclat(get_parent(), global_position, couleur, 8)


## Un coup : avec perforation et élément si la cible sait les gérer.
func frapper(corps: Node, montant: int) -> void:
	if corps.is_in_group("ennemi"):
		GameState.coup_porte.emit(1)
		preload("res://scripts/sensations.gd").arret(get_parent(), 0.04)
		preload("res://scripts/sensations.gd").secouer(0.22)
	if corps.has_method("subir_attaque"):
		corps.subir_attaque({"degats": montant, "origine": global_position,
			"perforant": perforant, "element": element, "effets": effets})
	else:
		corps.subir_degats(montant, global_position)
	if effets.has("foudre"):
		_arc_electrique(corps, montant)


## La foudre saute sur l'ennemi le plus proche de la cible, pour la moitié des dégâts.
func _arc_electrique(source: Node, montant: int) -> void:
	var meilleur: Node3D = null
	var distance_min := 7.0
	for ennemi in get_tree().get_nodes_in_group("ennemi"):
		if ennemi == source or not ennemi.has_method("subir_degats"):
			continue
		var d: float = ennemi.global_position.distance_to(source.global_position)
		if d < distance_min:
			distance_min = d
			meilleur = ennemi
	if meilleur:
		meilleur.subir_degats(montant / 2, source.global_position)
		Effets.eclat(get_parent(), meilleur.global_position + Vector3.UP, couleur, 10)


func _physics_process(delta: float) -> void:
	duree_de_vie -= delta
	temps += delta
	if duree_de_vie <= 0.0 and not termine:
		termine = true
		queue_free()


## Blesse tout ce qui peut l'être dans un rayon autour du point d'impact (sauf le joueur).
func _exploser() -> void:
	var centre := global_position
	var forme := SphereShape3D.new()
	forme.radius = rayon_explosion
	var requete := PhysicsShapeQueryParameters3D.new()
	requete.shape = forme
	requete.transform = Transform3D(Basis.IDENTITY, centre)
	for resultat in get_world_3d().direct_space_state.intersect_shape(requete, 32):
		var corps: Node = resultat["collider"]
		if corps == self or corps.is_in_group("joueur") or deja_touches.has(corps):
			continue
		if corps.has_method("subir_degats"):
			deja_touches.append(corps)
			frapper(corps, degats)
	Effets.explosion(get_parent(), centre, couleur, rayon_explosion)
	Sons.jouer("explosion", centre)
	_finir(false)


func _finir(avec_eclat := true) -> void:
	termine = true
	if avec_eclat:
		Effets.eclat(get_parent(), global_position, couleur, 14)
		Sons.jouer("impact", global_position, -4.0)
	queue_free()


## Traînée de particules de la couleur du pouvoir.
func _ajouter_trainee(t: float) -> void:
	var trainee := CPUParticles3D.new()
	trainee.amount = 40
	trainee.lifetime = 0.5
	trainee.local_coords = false
	var maillage := QuadMesh.new()
	maillage.size = Vector2.ONE * 0.75 * t
	maillage.material = Effets.matiere_particule(true)
	trainee.mesh = maillage
	trainee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trainee.gravity = Vector3.ZERO
	trainee.spread = 180.0
	trainee.initial_velocity_min = 0.2
	trainee.initial_velocity_max = 0.8
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 1))
	courbe.add_point(Vector2(1, 0))
	trainee.scale_amount_curve = courbe
	var degrade := Gradient.new()
	degrade.set_color(0, Color(couleur, 0.9))
	degrade.set_color(1, Color(couleur, 0.0))
	trainee.color_ramp = degrade
	add_child(trainee)
