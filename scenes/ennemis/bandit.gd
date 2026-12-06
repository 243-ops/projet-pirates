extends CharacterBody3D
## Un bandit simple : il repère le joueur, lui court après et frappe à la hache.
## S'il perd le joueur de vue, il rentre à son point de départ.

signal vaincu(bandit: Node3D)

const PieceOr = preload("res://scripts/piece_or.gd")

@export var vie_max := 50
@export var vitesse := 4.5
@export var degats := 8
## Distance à laquelle il repère le joueur.
@export var distance_detection := 18.0
## Une fois en chasse, il abandonne au-delà de cette distance.
@export var distance_abandon := 32.0
@export var distance_attaque := 1.9
@export var delai_attaque := 1.6
## Pièces d'or lâchées à sa mort.
@export var butin := 10
## Part des dégâts arrêtée par l'armure (0 = aucune, 0.5 = moitié). Une attaque perforante l'ignore.
@export_range(0.0, 0.9, 0.05) var armure := 0.0

var lenteur := 0.0
var brulure := 0.0
var immobile := 0.0
var _feu_accumule := 0.0

var vie := 0
var mort := false
var en_chasse := false
var recharge := 0.0
var temps_action := 0.0
var point_de_depart := Vector3.ZERO
var gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var maillage_barre: QuadMesh

@onready var corps: Node3D = $Corps
@onready var modele = $Corps/Modele


func _ready() -> void:
	add_to_group("ennemi")
	vie = vie_max
	point_de_depart = global_position
	_creer_barre_de_vie()


func _physics_process(delta: float) -> void:
	_effets_elements(delta)
	if not is_on_floor():
		velocity.y -= gravite * delta
	if mort:
		return
	recharge = maxf(recharge - delta, 0.0)
	temps_action = maxf(temps_action - delta, 0.0)

	var direction := Vector3.ZERO
	var joueur = _chercher_joueur()
	if joueur:
		var vers: Vector3 = joueur.global_position - global_position
		vers.y = 0.0
		if vers.length() <= distance_attaque:
			_tourner_vers(vers, 1.0)
			if recharge <= 0.0 and temps_action <= 0.0:
				_attaquer(joueur)
		else:
			direction = vers.normalized()
	else:
		var retour := point_de_depart - global_position
		retour.y = 0.0
		if retour.length() > 1.0:
			direction = retour.normalized()

	if temps_action > 0.0:
		# Pendant une attaque ou un coup reçu : il glisse un peu puis s'arrête.
		velocity.x = move_toward(velocity.x, 0.0, 15.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 15.0 * delta)
	else:
		var v := vitesse * (0.5 if lenteur > 0.0 else 1.0) * (0.0 if immobile > 0.0 else 1.0)
		velocity.x = direction.x * v
		velocity.z = direction.z * v
		if direction != Vector3.ZERO:
			_tourner_vers(direction, 10.0 * delta)
	move_and_slide()
	_animer(direction)


func _chercher_joueur():
	var joueur = get_tree().get_first_node_in_group("joueur")
	if joueur == null or joueur.mort or joueur.en_bateau:
		en_chasse = false
		return null
	var distance := global_position.distance_to(joueur.global_position)
	if distance < distance_detection:
		en_chasse = true
	elif distance > distance_abandon:
		en_chasse = false
	return joueur if en_chasse else null


func _tourner_vers(direction: Vector3, poids: float) -> void:
	corps.rotation.y = lerp_angle(corps.rotation.y, atan2(-direction.x, -direction.z), poids)


func _animer(direction: Vector3) -> void:
	if temps_action > 0.0:
		return
	if direction != Vector3.ZERO:
		modele.jouer("Running_A", 0.9)
	else:
		modele.jouer("Idle")


func _attaquer(joueur: Node3D) -> void:
	recharge = delai_attaque
	temps_action = 0.8
	modele.jouer_action("1H_Melee_Attack_Chop", 1.2)
	Sons.jouer("hache", global_position, -4.0)
	# Le coup part au milieu de l'animation : le joueur a le temps de s'écarter.
	await get_tree().create_timer(0.4).timeout
	if mort or not is_instance_valid(joueur):
		return
	if global_position.distance_to(joueur.global_position) <= distance_attaque + 0.6:
		joueur.subir_degats(degats, global_position)


## Un coup de pouvoir : armure, perforation et effet de l'élément du fruit.
func subir_attaque(attaque: Dictionary) -> void:
	var montant: int = attaque["degats"]
	if armure > 0.0:
		if attaque.get("perforant", false):
			GameState.afficher_message("Perforé ! L'armure ne sert à rien.")
		else:
			montant = int(montant * (1.0 - armure))
	match attaque.get("element", ""):
		"eau": lenteur = 3.0
		"feu": brulure = 3.0
		"ronce": immobile = 1.2
	subir_degats(montant, attaque["origine"])


func _effets_elements(delta: float) -> void:
	lenteur = maxf(lenteur - delta, 0.0)
	immobile = maxf(immobile - delta, 0.0)
	if brulure > 0.0 and not mort:
		brulure -= delta
		_feu_accumule += 4.0 * delta
		if _feu_accumule >= 1.0:
			var feu := int(_feu_accumule)
			_feu_accumule -= feu
			vie = maxi(vie - feu, 0)
			_mettre_a_jour_barre()
			if vie <= 0:
				_mourir()


func subir_degats(degats_recus: int, origine: Vector3) -> void:
	if mort:
		return
	vie = maxi(vie - degats_recus, 0)
	en_chasse = true
	_mettre_a_jour_barre()
	var recul := global_position - origine
	recul.y = 0.0
	velocity += recul.normalized() * 5.0
	if vie <= 0:
		_mourir()
	else:
		modele.jouer_action("Hit_A", 1.4)
		temps_action = 0.4


func _mourir() -> void:
	mort = true
	velocity = Vector3.ZERO
	$Collision.set_deferred("disabled", true)
	$BarreDeVie.hide()
	modele.jouer_action("Death_A")
	vaincu.emit(self)
	GameState.gagner_xp(10 if vie_max < 100 else 30)
	if butin > 0:
		PieceOr.semer(get_parent(), global_position, butin)
	await get_tree().create_timer(3.0).timeout
	var disparition := create_tween()
	disparition.tween_property(self, "scale", Vector3.ONE * 0.01, 0.4)
	disparition.tween_callback(queue_free)


# --- Barre de vie au-dessus de la tête --------------------------------------

func _creer_barre_de_vie() -> void:
	var fond := MeshInstance3D.new()
	fond.name = "BarreDeVie"
	var maillage_fond := QuadMesh.new()
	maillage_fond.size = Vector2(1.0, 0.14)
	fond.mesh = maillage_fond
	fond.material_override = _matiere_barre(Color(0.1, 0.05, 0.05), 0)
	fond.position.y = 2.5
	add_child(fond)
	var barre := MeshInstance3D.new()
	maillage_barre = QuadMesh.new()
	barre.mesh = maillage_barre
	barre.material_override = _matiere_barre(Color(0.9, 0.15, 0.1), 1)
	fond.add_child(barre)
	_mettre_a_jour_barre()


func _matiere_barre(couleur: Color, priorite: int) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.no_depth_test = true
	matiere.render_priority = priorite
	return matiere


func _mettre_a_jour_barre() -> void:
	var largeur := 0.94
	var part := float(vie) / float(vie_max)
	maillage_barre.size = Vector2(largeur * part, 0.08)
	maillage_barre.center_offset.x = -largeur * (1.0 - part) / 2.0
