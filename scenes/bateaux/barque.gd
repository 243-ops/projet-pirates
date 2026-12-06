extends Node3D
## La première barque du joueur, amarrée au ponton.
## Débloquée après la mission d'entraînement : E pour monter, ZQSD pour naviguer,
## clic gauche pour tirer au canon, E près d'une côte (ou du ponton) pour débarquer.
## La barque n'utilise pas la physique : elle évite simplement les îles (groupe « ile »).
## Elle fait partie du groupe « navire » : les boulets ennemis peuvent la toucher.

const Navigation = preload("res://scripts/navigation.gd")
const Boulet = preload("res://scripts/boulet.gd")

const VITESSE_MAX := 12.0
const VITESSE_RECUL := 4.0
const ACCELERATION := 5.0
const VITESSE_ROTATION := 1.1
const SENSIBILITE_SOURIS := 0.003
const COQUE_MAX := 100
const DELAI_CANON := 1.5
const FORCE_CANON := 32.0
const DEGATS_CANON := 25
## Portée quand aucun ennemi n'est visé.
const PORTEE_PAR_DEFAUT := 40.0

@export var distance_interaction := 9.0
## Taille de la cible pour les boulets.
@export var rayon_coque := 3.0

var pilote: Node3D = null
var vitesse := 0.0
var temps := 0.0
var invite_actuelle := ""
var coque := COQUE_MAX
var recharge_canon := 0.0
var transform_au_port: Transform3D

@onready var pont: Node3D = $Pont
@onready var pivot_camera: Node3D = $PivotCamera
@onready var camera: Camera3D = $PivotCamera/SpringArm3D/Camera3D


func _ready() -> void:
	add_to_group("navire")
	transform_au_port = global_transform
	if GameState.bateau_debloque:
		_rendre_accessible()
	else:
		GameState.bateau_pret.connect(_rendre_accessible)
	GameState.joueur_reapparu.connect(_revenir_au_port_si_abandonnee)


func _rendre_accessible() -> void:
	if pilote == null:
		add_to_group("interactif")


func texte_invite() -> String:
	return "E : monter dans la barque"


func interagir(joueur: Node3D) -> void:
	pilote = joueur
	vitesse = 0.0
	remove_from_group("interactif")
	pivot_camera.rotation.y = 0.0
	joueur.embarquer(pont)
	camera.make_current()
	GameState.coque_change.emit(coque, COQUE_MAX, true)
	if not GameState.drapeaux.get("premiere_sortie", false):
		GameState.drapeaux["premiere_sortie"] = true
		GameState.definir_quete("Le vieux Bartok parle d'une île au nord-est : le Récif des Mouettes. Va la trouver !")
	GameState.afficher_message("À toi la mer ! ZQSD pour naviguer, clic gauche pour tirer au canon.")
	_mettre_a_jour_invite()


func _unhandled_input(event: InputEvent) -> void:
	if pilote == null:
		return
	var souris_capturee := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and souris_capturee:
		pivot_camera.rotation.y -= event.relative.x * SENSIBILITE_SOURIS
	elif event is InputEventMouseButton and event.pressed and not souris_capturee:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"interagir"):
		get_viewport().set_input_as_handled()
		_debarquer()
	elif event.is_action_pressed(&"pouvoir"):
		tirer_au_canon()


func _physics_process(delta: float) -> void:
	# La barque se balance doucement sur les vagues.
	temps += delta
	position.y = sin(temps * 1.3) * 0.08
	rotation.z = sin(temps * 0.9) * 0.03
	recharge_canon = maxf(recharge_canon - delta, 0.0)
	if pilote == null:
		return

	var saisie := Input.get_vector(&"gauche", &"droite", &"avancer", &"reculer")
	var vitesse_voulue := -saisie.y * (VITESSE_MAX if saisie.y < 0.0 else VITESSE_RECUL)
	vitesse = move_toward(vitesse, vitesse_voulue, ACCELERATION * delta)
	# On tourne mieux quand on avance, mais on peut pivoter sur place doucement.
	var agilite := clampf(absf(vitesse) / 4.0, 0.35, 1.0)
	rotation.y -= saisie.x * VITESSE_ROTATION * agilite * delta

	var suivante := global_position + _avant() * vitesse * delta
	if Navigation.position_bloquee(get_tree(), suivante):
		vitesse = 0.0
	else:
		global_position.x = suivante.x
		global_position.z = suivante.z
	_mettre_a_jour_invite()


func _avant() -> Vector3:
	var avant := -global_basis.z
	avant.y = 0.0
	return avant.normalized()


## Vitesse actuelle dans le monde (pour que les ennemis visent devant la barque).
func velocite() -> Vector3:
	return _avant() * vitesse


# --- Canon -------------------------------------------------------------------

func tirer_au_canon() -> void:
	if recharge_canon > 0.0:
		return
	recharge_canon = DELAI_CANON
	# On tire dans la direction de la caméra. Si un navire ennemi est à peu près
	# dans cette direction, on règle la hausse pour l'atteindre (aide à la visée).
	var direction := -camera.global_basis.z
	direction.y = 0.0
	direction = direction.normalized()
	var portee := PORTEE_PAR_DEFAUT
	var meilleur_angle := deg_to_rad(15.0)
	for navire in get_tree().get_nodes_in_group("navire"):
		if navire == self or not navire.has_method("est_ennemi"):
			continue
		var vers: Vector3 = navire.global_position - global_position
		vers.y = 0.0
		var angle := direction.angle_to(vers)
		if angle < meilleur_angle and vers.length() < 90.0:
			meilleur_angle = angle
			# On vise là où le navire sera quand le boulet arrivera.
			var visee: Vector3 = vers + navire.velocite() * (vers.length() / (FORCE_CANON * 0.95))
			visee.y = 0.0
			portee = visee.length()
			direction = visee.normalized()
	var hausse := Navigation.angle_de_tir(portee, FORCE_CANON)
	var axe := direction.cross(Vector3.UP).normalized()
	var tir := direction.rotated(axe, hausse)
	var depart := global_position + Vector3.UP * 1.6 + direction * 2.0
	Boulet.tirer(get_parent(), depart, tir, FORCE_CANON, self, DEGATS_CANON)


func subir_degats(degats: int, _origine: Vector3) -> void:
	if pilote == null:
		return
	coque = maxi(coque - degats, 0)
	GameState.coque_change.emit(coque, COQUE_MAX, true)
	var secousse := create_tween()
	secousse.tween_property(self, "rotation:x", 0.08, 0.08)
	secousse.tween_property(self, "rotation:x", 0.0, 0.25)
	if coque <= 0:
		_couler()


func _couler() -> void:
	var joueur := pilote
	pilote = null
	vitesse = 0.0
	invite_actuelle = ""
	GameState.coque_change.emit(0, COQUE_MAX, false)
	Sons.jouer("plouf", global_position)
	joueur.debarquer(joueur.point_de_reapparition)
	GameState.afficher_message("Ta barque a coulé ! Le capitaine Mérou l'a repêchée et réparée au port.")
	_revenir_au_port()


# --- Débarquer et revenir au port --------------------------------------------

func _debarquer() -> void:
	var point = Navigation.point_de_debarquement(get_tree(), global_position)
	if point == null:
		GameState.afficher_message("Trop loin de la terre ! Approche-toi d'une côte pour débarquer.")
		return
	var joueur := pilote
	pilote = null
	vitesse = 0.0
	invite_actuelle = ""
	GameState.coque_change.emit(coque, COQUE_MAX, false)
	joueur.debarquer(point)
	if global_position.distance_to(transform_au_port.origin) < 12.0 and coque < COQUE_MAX:
		coque = COQUE_MAX
		GameState.afficher_message("Le capitaine Mérou répare ta barque.")
	add_to_group("interactif")


func _revenir_au_port_si_abandonnee() -> void:
	if pilote == null and global_position.distance_to(transform_au_port.origin) > 12.0:
		_revenir_au_port()
		GameState.afficher_message.call_deferred("Le capitaine Mérou a ramené ta barque au port.")


func _revenir_au_port() -> void:
	global_transform = transform_au_port
	coque = COQUE_MAX
	if GameState.bateau_debloque:
		add_to_group("interactif")


func _mettre_a_jour_invite() -> void:
	var texte := "ZQSD : naviguer · clic : canon · approche-toi d'une côte pour débarquer"
	if Navigation.point_de_debarquement(get_tree(), global_position) != null:
		texte = "ZQSD : naviguer · clic : canon · E : débarquer"
	if texte != invite_actuelle:
		invite_actuelle = texte
		GameState.invite_change.emit(texte)
