extends RigidBody3D
## Ce que lance le pouvoir. Sa forme et son comportement viennent des règles du Pouvoir.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Effets = preload("res://scripts/effets.gd")
const Caracteres = preload("res://scripts/powers/caracteres.gd")
const ReponseMonde = preload("res://scripts/powers/reponse_monde.gd")
const Mer = preload("res://scripts/mer.gd")

## Rayon et durée des tirs en orbite.
const RAYON_ORBITE := 2.3
const DUREE_ORBITE := 5.0

var joueur: Node3D
var phase := 0.0
var trajectoire := 0
var regles := {}
var allure := 20.0
var largeur := 1.0
## Trajectoire « Retour » : vrai quand il revient vers le joueur.
var revient := false
var trace_laissee := false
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
## Copie du pouvoir et force du tir, pour ce qu'il laisse derrière lui.
var source: Pouvoir
var force := 1.0
## Tir d'essai (scripts/powers/faconnage.gd) : seuls les pantins d'ombre le reçoivent.
var essai := false
## Déjà entré dans l'eau, et dernière direction suivie (scripts/powers/reponse_monde.gd).
var mouille := false
var _cap := Vector3.FORWARD


func configurer(pouvoir: Pouvoir, direction: Vector3, multiplicateur := 1.0, eclaire := true) -> void:
	var visuel := MeshInstance3D.new()
	var collision := CollisionShape3D.new()
	var t := pouvoir.taille

	match pouvoir.forme:
		Pouvoir.Forme.BOULE, Pouvoir.Forme.COURONNE, Pouvoir.Forme.PLUIE:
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
	if eclaire:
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
	source = pouvoir.duplicate()
	force = multiplicateur
	# Les règles choisies par le joueur, sans ce que la charge, la déferlante ou les points du fruit y ajoutent.
	regles = pouvoir.get_meta("regles", {}) if pouvoir.has_meta("regles") else pouvoir.regles()
	trajectoire = pouvoir.trajectoire
	allure = pouvoir.vitesse
	largeur = t
	if pouvoir.forme == Pouvoir.Forme.PLUIE and trajectoire != Pouvoir.Trajectoire.CHERCHEUSE:
		linear_velocity = direction * maxf(allure, 18.0)
	if trajectoire == Pouvoir.Trajectoire.ORBITE:
		freeze = true
		collision_layer = 0
		collision_mask = 0
		duree_de_vie = DUREE_ORBITE + (2.0 if pouvoir.rebondit else 0.0)
		degats = int(degats * 0.6)
	elif trajectoire == Pouvoir.Trajectoire.CHERCHEUSE:
		gravity_scale = 0.0
	if is_instance_valid(joueur):
		duree_de_vie *= 1.0 + joueur.essence.bonus("portee")
		if joueur.essence.stade() >= 2:
			_ajouter_eclats(t)
	essai = pouvoir.has_meta("essai")
	if essai:
		# Le temps est ralenti : l'essai va plus vite pour ne pas faire attendre.
		linear_velocity *= 2.5
		allure *= 2.5
		source.set_meta("essai", true)
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_touche)


func _on_touche(corps: Node) -> void:
	if termine or revient or trajectoire == Pouvoir.Trajectoire.ORBITE:
		return
	if not corps.has_method("subir_degats"):
		_reveiller_le_monde()
	if explose:
		_exploser()
		return
	if trajectoire == Pouvoir.Trajectoire.RETOUR:
		if corps.has_method("subir_degats"):
			derniers_coups[corps] = temps
			frapper(corps, degats)
		_laisser_trace()
		_revenir()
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


## Le tir touche le décor : selon le fruit, quelque chose y naît (flammes, pilier, souffle, liane…).
func _reveiller_le_monde() -> void:
	if essai or not is_instance_valid(joueur) or source == null:
		return
	var requete := PhysicsRayQueryParameters3D.create(global_position - _cap * (0.6 + largeur), global_position + _cap * (1.0 + largeur))
	requete.exclude = [get_rid(), joueur.get_rid()]
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	if touche.is_empty():
		requete.from = global_position + Vector3.UP * 0.5
		requete.to = global_position + Vector3.DOWN * (1.5 + largeur)
		touche = get_world_3d().direct_space_state.intersect_ray(requete)
	if not touche.is_empty():
		ReponseMonde.sur_le_sol.call_deferred(joueur, source, touche["position"], touche["normal"], degats)


## Le tir passe sous la surface, là où il y a assez de fond.
func _entrer_dans_l_eau() -> void:
	var p := global_position
	var surface := Mer.hauteur(p.x, p.z)
	if p.y > surface or p.y < surface - 3.0 or not is_instance_valid(joueur):
		return
	mouille = true
	var requete := PhysicsRayQueryParameters3D.create(Vector3(p.x, surface, p.z), Vector3(p.x, surface - 0.45, p.z))
	requete.exclude = [get_rid(), joueur.get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(requete).is_empty():
		return
	if ReponseMonde.sur_l_eau(joueur, source, Vector3(p.x, surface, p.z), degats):
		termine = true
		queue_free()


## Un coup : avec perforation et élément si la cible sait les gérer.
func frapper(corps: Node, montant: int) -> void:
	if essai and not corps.is_in_group("pantin"):
		return
	if corps.is_in_group("ennemi"):
		if is_instance_valid(joueur):
			joueur.progresser_technique(regles)
			montant = Caracteres.avant_coup(joueur, corps, montant)
		GameState.coup_porte.emit(1)
		preload("res://scripts/sensations.gd").arret(get_parent(), 0.04)
		preload("res://scripts/sensations.gd").secouer(0.22)
	if corps.has_method("subir_attaque"):
		corps.subir_attaque({"degats": montant, "origine": global_position,
			"perforant": perforant, "element": element, "effets": effets, "regles": regles, "explosif": explose})
	else:
		corps.subir_degats(montant, global_position)
	if effets.has("foudre") and not essai:
		_arc_electrique(corps, montant)
	if corps.is_in_group("ennemi") and is_instance_valid(joueur):
		Caracteres.apres_coup(joueur, corps, montant, global_position, source)
		joueur.essence.toucher(regles)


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
	if _eclats:
		_eclats.rotate_object_local(Vector3.BACK, 9.0 * delta)
	if termine:
		return
	if duree_de_vie <= 0.0:
		termine = true
		queue_free()
		return
	if linear_velocity.length() > 1.0:
		_cap = linear_velocity.normalized()
	if not mouille and not revient and not essai and trajectoire != Pouvoir.Trajectoire.ORBITE:
		_entrer_dans_l_eau()
		if termine:
			return
	match trajectoire:
		Pouvoir.Trajectoire.CHERCHEUSE:
			_chercher(delta)
		Pouvoir.Trajectoire.RETOUR:
			if not revient and temps * allure > 13.0:
				_laisser_trace()
				_revenir()
			elif revient:
				_rentrer()
		Pouvoir.Trajectoire.ORBITE:
			_tourner()


## Chercheuse : le tir s'incline vers la cible la plus proche devant lui.
func _chercher(delta: float) -> void:
	var cible: Node3D = null
	var d_min := 18.0
	var cap := linear_velocity.normalized()
	for c in _cibles():
		var vers: Vector3 = c.global_position + Vector3.UP - global_position
		if vers.length() < d_min and cap.dot(vers.normalized()) > 0.1 and temps - derniers_coups.get(c, -9.0) > 0.5:
			d_min = vers.length()
			cible = c
	if cible:
		var vers := (cible.global_position + Vector3.UP - global_position).normalized()
		linear_velocity = cap.slerp(vers, clampf(7.0 * delta, 0.0, 1.0)).normalized() * allure


func _cibles() -> Array:
	if essai:
		return get_tree().get_nodes_in_group("pantin")
	return get_tree().get_nodes_in_group("ennemi") + get_tree().get_nodes_in_group("cible_pouvoir")


func _revenir() -> void:
	revient = true
	duree_de_vie = 3.0
	gravity_scale = 0.0
	set_deferred("collision_mask", 0)
	set_deferred("collision_layer", 0)


## Retour : il traverse tout jusqu'au joueur, qui peut tirer aussitôt s'il le rattrape.
func _rentrer() -> void:
	if not is_instance_valid(joueur):
		_finir()
		return
	var vers: Vector3 = joueur.global_position + Vector3.UP * 1.2 - global_position
	linear_velocity = vers.normalized() * maxf(allure, 16.0)
	_frapper_au_passage(0.8)
	if vers.length() < 1.5:
		joueur.rattraper_tir(couleur)
		termine = true
		queue_free()


func _tourner() -> void:
	if not is_instance_valid(joueur) or joueur.mort:
		_finir()
		return
	var a := phase + temps * (2.2 + allure * 0.12)
	var r := minf(RAYON_ORBITE + 0.3 * largeur, 1.0 + temps * 6.0)
	global_position = joueur.global_position + Vector3(cos(a) * r, 1.1 + 0.2 * sin(a * 2.0), sin(a) * r)
	_frapper_au_passage(0.6)


## Sans collision physique : frappe ce qui est tout près (retour et orbite).
func _frapper_au_passage(attente: float) -> void:
	for c in _cibles():
		var ecart: Vector3 = c.global_position + Vector3.UP - global_position
		if absf(ecart.y) > 1.8 or Vector2(ecart.x, ecart.z).length() > 0.9 + 0.4 * largeur:
			continue
		if temps - derniers_coups.get(c, -9.0) < attente:
			continue
		derniers_coups[c] = temps
		if explose:
			_exploser()
			return
		frapper(c, degats)
		_laisser_trace()


## Trace : une nappe au sol, ou quatre éclats qui repartent (une seule fois par tir).
func _laisser_trace() -> void:
	if trace_laissee or source == null or source.trace == Pouvoir.Trace.AUCUNE or not is_instance_valid(joueur):
		return
	trace_laissee = true
	if source.trace == Pouvoir.Trace.NAPPE:
		preload("res://scripts/powers/nappe.gd").poser(joueur, source, global_position, degats)
	else:
		_briser.call_deferred(joueur, source, global_position, force * 0.35)


static func _briser(qui: Node3D, p: Pouvoir, lieu: Vector3, puissance_eclat: float) -> void:
	if not is_instance_valid(qui) or not qui.is_inside_tree():
		return
	var petit: Pouvoir = p.duplicate()
	if p.has_meta("essai"):
		petit.set_meta("essai", true)
	petit.forme = Pouvoir.Forme.BOULE
	petit.taille = 0.5
	petit.vitesse = 20.0
	petit.trace = Pouvoir.Trace.AUCUNE
	petit.explose = false
	petit.rebondit = true
	petit.trajectoire = Pouvoir.Trajectoire.CHERCHEUSE if p.trajectoire == Pouvoir.Trajectoire.CHERCHEUSE else Pouvoir.Trajectoire.DROITE
	var depart := randf() * TAU
	for i in 4:
		var d := Vector3(cos(depart + PI * 0.5 * i), 0.45, sin(depart + PI * 0.5 * i)).normalized()
		load("res://scripts/powers/lanceur.gd").lancer(qui, petit, lieu + Vector3.UP * 0.3, d, puissance_eclat, false)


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
		if corps == self or corps.is_in_group("joueur") or corps.is_in_group("tir") or deja_touches.has(corps):
			continue
		if corps.has_method("subir_degats"):
			deja_touches.append(corps)
			frapper(corps, degats)
	Effets.explosion(get_parent(), centre, couleur, rayon_explosion)
	Sons.jouer("explosion", centre)
	_finir(false)


func _finir(avec_eclat := true) -> void:
	termine = true
	_laisser_trace()
	if avec_eclat:
		Effets.eclat(get_parent(), global_position, couleur, 14)
		Sons.jouer("impact", global_position, -4.0)
	queue_free()


## Floraison : trois éclats tournent autour du tir (il en vient un de plus à chaque stade).
var _eclats: Node3D


func _ajouter_eclats(t: float) -> void:
	_eclats = Node3D.new()
	add_child(_eclats)
	var pointe := PrismMesh.new()
	pointe.size = Vector3(0.14, 0.5, 0.1) * (0.6 + 0.4 * t)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur.lightened(0.3)
	matiere.emission_enabled = true
	matiere.emission = couleur
	matiere.emission_energy_multiplier = 1.8
	pointe.material = matiere
	var nombre: int = joueur.essence.stade() + 1
	for i in nombre:
		var m := MeshInstance3D.new()
		m.mesh = pointe
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * i / nombre
		m.position = Vector3(cos(a), sin(a), 0.0) * (0.35 + 0.45 * t)
		m.rotation.z = a - PI * 0.5
		m.rotation.x = -0.9
		_eclats.add_child(m)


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
