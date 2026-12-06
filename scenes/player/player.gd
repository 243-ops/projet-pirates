extends CharacterBody3D
## Le pirate : déplacement à la 3e personne, saut, vie, tenue,
## pouvoir du fruit, discussions avec les habitants et montée en bateau.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Projectile = preload("res://scripts/powers/projectile.gd")

const VITESSE_MARCHE := 6.0
const VITESSE_COURSE := 10.0
const FORCE_SAUT := 6.5
const SENSIBILITE_SOURIS := 0.003
const NIVEAU_MER := 0.0
const VIE_MAX := 100
const DELAI_POUVOIR := 0.45
## Distance maximale à laquelle le viseur cherche une cible.
const PORTEE_VISEE := 120.0
## Longueur du bras de la caméra dehors, et sous un toit (dans une boutique).
const BRAS_DEHORS := 5.0
const BRAS_DEDANS := 2.4

@export var pouvoir: Pouvoir
## Où le pirate revient après une chute à l'eau ou une défaite.
@export var point_de_reapparition := Vector3(0, 2, 35)

var couleurs_tenue := [
	Color.WHITE, Color(1.0, 0.55, 0.5), Color(0.55, 0.7, 1.0),
	Color(0.6, 1.0, 0.6), Color(1.0, 0.9, 0.45),
]
var index_tenue := 0
var vie := VIE_MAX
var mort := false
var en_bateau := false
var recharge_pouvoir := 0.0
var temps_action := 0.0
var cible_interaction: Node3D = null
var gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var pivot: Node3D = $Pivot
@onready var bras: SpringArm3D = $Pivot/SpringArm3D
@onready var camera: Camera3D = $Pivot/SpringArm3D/Camera3D
@onready var corps: Node3D = $Corps
@onready var modele = $Corps/Modele


func _ready() -> void:
	add_to_group("joueur")
	add_to_group("sauvegarde")
	bras.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	modele.ajouter_chapeau()
	GameState.fruit_obtained.connect(_on_fruit_obtenu)
	GameState.vie_change.emit.call_deferred(vie, VIE_MAX)


func _unhandled_input(event: InputEvent) -> void:
	if en_bateau:
		return
	var souris_capturee := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and souris_capturee:
		pivot.rotation.y -= event.relative.x * SENSIBILITE_SOURIS
		pivot.rotation.x = clampf(pivot.rotation.x - event.relative.y * SENSIBILITE_SOURIS,
			deg_to_rad(-60.0), deg_to_rad(30.0))
	elif event is InputEventMouseButton and event.pressed and not souris_capturee:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"interagir"):
		# Évite que la même pression sur E serve deux fois (ex. monter puis descendre du bateau).
		get_viewport().set_input_as_handled()
		if GameState.en_dialogue:
			GameState.dialogue_suivant()
		elif cible_interaction and not mort:
			cible_interaction.interagir(self)
	elif GameState.attend_choix and _numero_de_choix(event) >= 0:
		GameState.choisir(_numero_de_choix(event))
	elif mort or GameState.en_dialogue:
		return
	elif event.is_action_pressed(&"pouvoir"):
		utiliser_pouvoir()
	elif event.is_action_pressed(&"changer_tenue"):
		index_tenue = (index_tenue + 1) % couleurs_tenue.size()
		modele.teindre(couleurs_tenue[index_tenue])
		GameState.afficher_message("Nouvelle tenue !")
	elif pouvoir and GameState.has_fruit:
		if event.is_action_pressed(&"regle_forme"):
			pouvoir.forme_suivante()
		elif event.is_action_pressed(&"regle_taille"):
			pouvoir.taille_suivante()
		elif event.is_action_pressed(&"regle_vitesse"):
			pouvoir.vitesse_suivante()
		elif event.is_action_pressed(&"regle_rebond"):
			pouvoir.rebondit = not pouvoir.rebondit
		elif event.is_action_pressed(&"regle_explosion"):
			pouvoir.explose = not pouvoir.explose
		else:
			return
		GameState.afficher_message(pouvoir.decrire())


## Les touches 1, 2, 3 servent aussi à choisir une réponse dans un dialogue.
func _numero_de_choix(event: InputEvent) -> int:
	for i in 3:
		if event.is_action_pressed([&"regle_forme", &"regle_taille", &"regle_vitesse"][i]):
			return i
	return -1


func _physics_process(delta: float) -> void:
	if en_bateau:
		return
	recharge_pouvoir = maxf(recharge_pouvoir - delta, 0.0)
	temps_action = maxf(temps_action - delta, 0.0)
	_ajuster_camera(delta)

	if not is_on_floor():
		velocity.y -= gravite * delta

	var bloque := mort or GameState.en_dialogue
	var direction := Vector3.ZERO
	var vitesse := VITESSE_MARCHE
	if not bloque:
		if Input.is_action_just_pressed(&"sauter") and is_on_floor():
			velocity.y = FORCE_SAUT
		var saisie := Input.get_vector(&"gauche", &"droite", &"avancer", &"reculer")
		direction = pivot.global_basis * Vector3(saisie.x, 0.0, saisie.y)
		direction.y = 0.0
		direction = direction.normalized()
		if Input.is_action_pressed(&"courir"):
			vitesse = VITESSE_COURSE

	if direction != Vector3.ZERO:
		velocity.x = direction.x * vitesse
		velocity.z = direction.z * vitesse
		corps.rotation.y = lerp_angle(corps.rotation.y, atan2(-direction.x, -direction.z), 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, vitesse)
		velocity.z = move_toward(velocity.z, 0.0, vitesse)

	move_and_slide()
	_animer(direction, vitesse)
	_chercher_interaction()

	if global_position.y < NIVEAU_MER - 1.5:
		_tomber_a_l_eau()


func _animer(direction: Vector3, vitesse: float) -> void:
	if mort or temps_action > 0.0:
		return
	if not is_on_floor():
		modele.jouer("Jump_Idle")
	elif direction != Vector3.ZERO:
		modele.jouer("Running_A", 1.15 if vitesse > VITESSE_MARCHE else 0.8)
	else:
		modele.jouer("Idle")


func _chercher_interaction() -> void:
	var meilleure: Node3D = null
	var meilleure_distance := INF
	if not mort:
		for candidat in get_tree().get_nodes_in_group("interactif"):
			var distance := global_position.distance_to(candidat.global_position)
			if distance < candidat.distance_interaction and distance < meilleure_distance:
				meilleure = candidat
				meilleure_distance = distance
	if meilleure != cible_interaction:
		cible_interaction = meilleure
		GameState.invite_change.emit(meilleure.texte_invite() if meilleure else "")


func utiliser_pouvoir() -> void:
	if not GameState.has_fruit or pouvoir == null:
		GameState.afficher_message("Tu n'as pas encore de pouvoir. Trouve le fruit sur la colline !")
		return
	if recharge_pouvoir > 0.0:
		return
	recharge_pouvoir = DELAI_POUVOIR
	var depart := global_position + Vector3.UP * 1.3
	# Le pouvoir part vers ce qui est sous le viseur, au centre de l'écran.
	var direction := -camera.global_basis.z
	var point_vise: Vector3 = viser()["point"]
	if point_vise.distance_to(depart) > 2.0:
		direction = (point_vise - depart).normalized()
	var a_plat := Vector3(direction.x, 0.0, direction.z)
	if a_plat.length() > 0.01:
		corps.rotation.y = atan2(-a_plat.x, -a_plat.z)
	modele.jouer_action("Spellcast_Shoot", 1.6)
	Sons.jouer("tir", global_position, -6.0)
	temps_action = 0.4
	var projectile := Projectile.new()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = depart + direction * 1.2
	projectile.add_collision_exception_with(self)
	projectile.configurer(pouvoir, direction)


## Sous un toit, la caméra se rapproche pour rester dans la pièce.
func _ajuster_camera(delta: float) -> void:
	var tete := global_position + Vector3.UP * 1.6
	var requete := PhysicsRayQueryParameters3D.create(tete, tete + Vector3.UP * 5.0)
	requete.exclude = [get_rid()]
	var dedans := not get_world_3d().direct_space_state.intersect_ray(requete).is_empty()
	bras.spring_length = move_toward(bras.spring_length, BRAS_DEDANS if dedans else BRAS_DEHORS, 8.0 * delta)


## Ce qui se trouve sous le viseur : { "point": Vector3, "cible": Node ou null }.
func viser() -> Dictionary:
	var centre := get_viewport().get_visible_rect().size / 2.0
	var origine := camera.project_ray_origin(centre)
	var fin := origine + camera.project_ray_normal(centre) * PORTEE_VISEE
	var requete := PhysicsRayQueryParameters3D.create(origine, fin)
	requete.exclude = [get_rid()]
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	if touche.is_empty():
		return {"point": fin, "cible": null}
	return {"point": touche["position"], "cible": touche["collider"]}


func subir_degats(degats: int, origine: Vector3) -> void:
	if mort or en_bateau:
		return
	vie = maxi(vie - degats, 0)
	GameState.vie_change.emit(vie, VIE_MAX)
	Sons.jouer("coup_recu")
	var recul := (global_position - origine)
	recul.y = 0.0
	velocity += recul.normalized() * 6.0 + Vector3.UP * 2.0
	if vie <= 0:
		_mourir()
	else:
		modele.jouer_action("Hit_A", 1.5)
		temps_action = 0.35


func soigner() -> void:
	vie = VIE_MAX
	GameState.vie_change.emit(vie, VIE_MAX)


func _mourir() -> void:
	mort = true
	modele.jouer_action("Death_A")
	GameState.afficher_message("Tu es K.O.… Tu te réveilles sur la plage.")
	await get_tree().create_timer(2.5).timeout
	global_position = point_de_reapparition
	velocity = Vector3.ZERO
	mort = false
	soigner()
	GameState.joueur_reapparu.emit()


func _on_fruit_obtenu(nom: String) -> void:
	if pouvoir == null:
		pouvoir = Pouvoir.new()
	pouvoir.nom = nom
	modele.jouer_action("Cheer")
	temps_action = 1.5
	GameState.afficher_message("Tu as mangé le %s ! Clic gauche pour l'utiliser, touches 1 à 5 pour changer ses règles." % nom)


func _tomber_a_l_eau() -> void:
	Sons.jouer("plouf", global_position)
	if GameState.has_fruit:
		GameState.afficher_message("Les porteurs de fruit coulent comme des pierres… Retour à la plage !")
	else:
		GameState.afficher_message("Plouf ! Retour à la plage.")
	global_position = point_de_reapparition
	velocity = Vector3.ZERO
	GameState.joueur_reapparu.emit()


# --- Sauvegarde -------------------------------------------------------------

func donnees_sauvegarde() -> Dictionary:
	# En mer, on reprendra sur la plage (la barque revient au port).
	var lieu := point_de_reapparition if en_bateau or mort else global_position
	var donnees := {
		"position": [lieu.x, lieu.y + 0.3, lieu.z],
		"vie": vie,
		"tenue": index_tenue,
	}
	if pouvoir:
		donnees["pouvoir"] = {
			"forme": pouvoir.forme, "taille": pouvoir.taille, "vitesse": pouvoir.vitesse,
			"rebondit": pouvoir.rebondit, "explose": pouvoir.explose,
		}
	return donnees


func charger_sauvegarde(donnees: Dictionary) -> void:
	var p: Array = donnees.get("position", [])
	if p.size() == 3:
		global_position = Vector3(p[0], p[1], p[2])
		velocity = Vector3.ZERO
	vie = clampi(int(donnees.get("vie", VIE_MAX)), 1, VIE_MAX)
	GameState.vie_change.emit(vie, VIE_MAX)
	index_tenue = int(donnees.get("tenue", 0)) % couleurs_tenue.size()
	if index_tenue != 0:
		modele.teindre(couleurs_tenue[index_tenue])
	if GameState.has_fruit:
		if pouvoir == null:
			pouvoir = Pouvoir.new()
		pouvoir.nom = GameState.nom_fruit
		var regles: Dictionary = donnees.get("pouvoir", {})
		pouvoir.forme = int(regles.get("forme", 0)) as Pouvoir.Forme
		pouvoir.taille = float(regles.get("taille", 1.0))
		pouvoir.vitesse = float(regles.get("vitesse", 20.0))
		pouvoir.rebondit = bool(regles.get("rebondit", false))
		pouvoir.explose = bool(regles.get("explose", false))


# --- Bateau ----------------------------------------------------------------

func embarquer(pont: Node3D) -> void:
	en_bateau = true
	velocity = Vector3.ZERO
	$Collision.disabled = true
	cible_interaction = null
	GameState.invite_change.emit("")
	reparent(pont, false)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	corps.rotation = Vector3.ZERO
	modele.jouer("Idle")


func debarquer(position_monde: Vector3) -> void:
	reparent(get_tree().current_scene, false)
	global_position = position_monde
	rotation = Vector3.ZERO
	$Collision.disabled = false
	en_bateau = false
	camera.make_current()
