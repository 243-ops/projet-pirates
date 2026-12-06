extends Node3D
## La première barque du joueur, amarrée au ponton.
## Débloquée après la mission d'entraînement : E pour monter, ZQSD pour naviguer,
## E près d'une côte (ou du ponton) pour débarquer.
## La barque n'utilise pas la physique : on vérifie seulement qu'elle ne rentre
## pas dans l'île (un disque) ni dans le ponton.

const VITESSE_MAX := 12.0
const VITESSE_RECUL := 4.0
const ACCELERATION := 5.0
const VITESSE_ROTATION := 1.1
const SENSIBILITE_SOURIS := 0.003
## La plage fait 60 m de rayon : la barque reste un peu au large.
const RAYON_ILE := 62.0
## En dessous de cette distance au centre de l'île, on peut débarquer.
const DISTANCE_COTE := 67.0
const RAYON_DEBARQUEMENT := 56.0
const LIMITE_MONDE := 550.0
const BOUT_DU_PONTON := Vector3(0, 1.5, 68)

@export var distance_interaction := 9.0

var pilote: Node3D = null
var vitesse := 0.0
var temps := 0.0
var invite_actuelle := ""

@onready var pont: Node3D = $Pont
@onready var pivot_camera: Node3D = $PivotCamera
@onready var camera: Camera3D = $PivotCamera/SpringArm3D/Camera3D


func _ready() -> void:
	if GameState.bateau_debloque:
		_rendre_accessible()
	else:
		GameState.bateau_pret.connect(_rendre_accessible)


func _rendre_accessible() -> void:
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
	GameState.afficher_message("À toi la mer ! ZQSD pour naviguer.")
	_mettre_a_jour_invite()


func _unhandled_input(event: InputEvent) -> void:
	if pilote == null:
		return
	var souris_capturee := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and souris_capturee:
		pivot_camera.rotation.y -= event.relative.x * SENSIBILITE_SOURIS
	elif event.is_action_pressed(&"liberer_souris"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not souris_capturee:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"interagir"):
		get_viewport().set_input_as_handled()
		_debarquer()


func _physics_process(delta: float) -> void:
	# La barque se balance doucement sur les vagues.
	temps += delta
	position.y = sin(temps * 1.3) * 0.08
	rotation.z = sin(temps * 0.9) * 0.03
	if pilote == null:
		return

	var saisie := Input.get_vector(&"gauche", &"droite", &"avancer", &"reculer")
	var vitesse_voulue := -saisie.y * (VITESSE_MAX if saisie.y < 0.0 else VITESSE_RECUL)
	vitesse = move_toward(vitesse, vitesse_voulue, ACCELERATION * delta)
	# On tourne mieux quand on avance, mais on peut pivoter sur place doucement.
	var agilite := clampf(absf(vitesse) / 4.0, 0.35, 1.0)
	rotation.y -= saisie.x * VITESSE_ROTATION * agilite * delta

	var avant := -global_basis.z
	avant.y = 0.0
	var suivante := global_position + avant.normalized() * vitesse * delta
	if _position_bloquee(suivante):
		vitesse = 0.0
	else:
		global_position.x = suivante.x
		global_position.z = suivante.z
	_mettre_a_jour_invite()


func _position_bloquee(p: Vector3) -> bool:
	var a_plat := Vector2(p.x, p.z)
	if a_plat.length() < RAYON_ILE or a_plat.length() > LIMITE_MONDE:
		return true
	# Le ponton : x entre -1,5 et 1,5, z entre 57 et 71 (plus la moitié de la barque).
	return absf(p.x) < 3.2 and p.z > 55.0 and p.z < 73.5


## Où poser le joueur s'il débarque maintenant, ou null si on est trop loin de la terre.
func _point_de_debarquement() -> Variant:
	var a_plat := Vector2(global_position.x, global_position.z)
	if a_plat.distance_to(Vector2(BOUT_DU_PONTON.x, BOUT_DU_PONTON.z)) < 7.0:
		return BOUT_DU_PONTON
	if a_plat.length() < DISTANCE_COTE:
		var rive := a_plat.normalized() * RAYON_DEBARQUEMENT
		return Vector3(rive.x, 1.5, rive.y)
	return null


func _debarquer() -> void:
	var point = _point_de_debarquement()
	if point == null:
		GameState.afficher_message("Trop loin de la terre ! Approche-toi d'une côte pour débarquer.")
		return
	var joueur := pilote
	pilote = null
	vitesse = 0.0
	invite_actuelle = ""
	joueur.debarquer(point)
	add_to_group("interactif")


func _mettre_a_jour_invite() -> void:
	var texte := "ZQSD : naviguer · approche-toi d'une côte pour débarquer"
	if _point_de_debarquement() != null:
		texte = "ZQSD : naviguer · E : débarquer"
	if texte != invite_actuelle:
		invite_actuelle = texte
		GameState.invite_change.emit(texte)
