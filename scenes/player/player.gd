extends CharacterBody3D
## Le pirate : déplacement à la 3e personne, saut, vie, tenue,
## pouvoir du fruit, discussions avec les habitants et montée en bateau.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Projectile = preload("res://scripts/powers/projectile.gd")
const Objets = preload("res://scripts/objets.gd")
const Fruits = preload("res://scripts/fruits.gd")
const Sensations = preload("res://scripts/sensations.gd")
const Effets = preload("res://scripts/effets.gd")
## Nombre de techniques qu'on peut enregistrer.
const MAX_TECHNIQUES := 4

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

## --- Défense (clic droit, selon le fruit), arme (F) et enchaînements ---
const GARDE_DE_BASE := 100.0
## Les trois coups de l'enchaînement à l'arme : attente avant le suivant, instant du coup,
## rayon, multiplicateur de dégâts, élan vers l'avant.
const COUPS := [
	{"attente": 0.34, "frappe": 0.10, "rayon": 1.45, "force": 1.0, "elan": 5.0},
	{"attente": 0.34, "frappe": 0.10, "rayon": 1.45, "force": 1.15, "elan": 5.0},
	{"attente": 0.62, "frappe": 0.16, "rayon": 2.3, "force": 1.9, "elan": 7.5},
]
## On garde l'enchaînement si on frappe à nouveau avant ce délai (s).
const DELAI_ENCHAINEMENT := 0.75
const ACCELERATION := 55.0
const ACCELERATION_AIR := 22.0
const CHAMP := 70.0
var garde := GARDE_DE_BASE
var en_garde := false
## Temps restant : esquive (intouchable), voile (invisible), après la garde (contre-attaque).
var esquive := 0.0
var voile := 0.0
var contre := 0.0
var recharge_arme := 0.0
var coup := 0
var temps_coup := 0.0
## Une pression pendant un coup est gardée pour le suivant.
var coup_demande := false
## Ennemi que la caméra suit (T ou clic molette).
var verrou: Node3D
## Petite tolérance pour sauter juste après avoir quitté le bord ou juste avant de toucher le sol.
var temps_sol := 0.0
var temps_saut := 0.0
var _en_l_air := false
var _pas := 0.0
var _aura_tick := 0.0
var _bouclier: MeshInstance3D
## Enchaînement : changer de technique entre deux tirs rapprochés augmente les dégâts.
var combo := 0
var temps_combo := 0.0
var derniere_technique := -2
## Techniques enregistrées : { nom, regles } ; -1 = règles libres (pas de bonus).
var techniques: Array = []
var technique_active := -1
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
	GameState.tenue_change.connect(_appliquer_tenue)
	_appliquer_tenue.call_deferred()
	_creer_bouclier()
	GameState.fruit_obtained.connect(_on_fruit_obtenu)
	GameState.xp_change.connect(func(_n, _x, _s): GameState.vie_change.emit(vie, vie_max()))
	GameState.vie_change.emit.call_deferred(vie, vie_max())


## Vie maximale : niveau et tenue.
func vie_max() -> int:
	return VIE_MAX + 10 * (GameState.niveau - 1) + int(GameState.stat("vie"))


func garde_max() -> float:
	return GARDE_DE_BASE + GameState.stat("garde")


## Les ennemis ne voient pas le pirate sous son voile.
func est_cache() -> bool:
	return voile > 0.0


func soigner_de(montant: int) -> void:
	if mort:
		return
	vie = mini(vie + montant, vie_max())
	GameState.vie_change.emit(vie, vie_max())


## Personnage Quaternius : chaque objet équipé se voit (voir scripts/habillage.gd).
func _appliquer_tenue_modulaire(e: Dictionary) -> void:
	Habillage.appliquer(modele, e, Objets)
	modele._trier_accessoires()
	GameState.vie_change.emit(vie, vie_max())


const Habillage := preload("res://scripts/habillage.gd")


## La tenue se voit : couleur du haut, chapeau, cape, arme à la main.
func _appliquer_tenue() -> void:
	if modele.modele == null:
		return
	var e: Dictionary = GameState.equipes
	if modele.modulaire:
		_appliquer_tenue_modulaire(e)
		return
	var haut := Objets.infos(e.get("torse", ""))
	modele.teindre(haut.get("couleur", Color(0.85, 0.75, 0.65)))
	modele.parties_cachees = PackedStringArray() if e.has("cape") else PackedStringArray(["Rogue_Cape"])
	var arme := Objets.infos(e.get("arme", ""))
	var niveau_arme: int = arme.get("niveau", -1)
	modele.accessoires_visibles = PackedStringArray(["Knife"] if niveau_arme >= 2 else (["Throwable"] if niveau_arme == 1 else []))
	modele._trier_accessoires()
	var tete := Objets.infos(e.get("tete", ""))
	if tete.is_empty():
		modele.retirer_chapeau()
	else:
		modele.ajouter_chapeau((tete["couleur"] as Color).darkened(0.55))
	GameState.vie_change.emit(vie, vie_max())


func _unhandled_input(event: InputEvent) -> void:
	if en_bateau:
		return
	if event.is_action_pressed(&"verrouiller") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE):
		_verrouiller()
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
	elif event.is_action_pressed(&"attaque_arme"):
		attaquer_arme()
	elif event.is_action_pressed(&"roulade"):
		roulade()
	elif event.is_action_pressed(&"defendre"):
		_defense_instantanee()
	elif pouvoir and GameState.has_fruit and event.is_action_pressed(&"enregistrer_technique"):
		enregistrer_technique()
	elif pouvoir and GameState.has_fruit and event.is_action_pressed(&"technique_suivante"):
		technique_suivante()
	elif pouvoir and GameState.has_fruit:
		if event.is_action_pressed(&"regle_forme"):
			pouvoir.forme_suivante()
		elif event.is_action_pressed(&"regle_taille"):
			pouvoir.taille_suivante()
		elif event.is_action_pressed(&"regle_vitesse"):
			pouvoir.vitesse_suivante()
		elif event.is_action_pressed(&"regle_rebond"):
			if not _regle_debloquee(2):
				return
			pouvoir.rebondit = not pouvoir.rebondit
		elif event.is_action_pressed(&"regle_explosion"):
			if not _regle_debloquee(3):
				return
			pouvoir.explose = not pouvoir.explose
		elif event.is_action_pressed(&"regle_eventail"):
			if not _regle_debloquee(4):
				return
			pouvoir.eventail = not pouvoir.eventail
		else:
			return
		_choisir_technique(-1)
		GameState.afficher_message(pouvoir.decrire())


## Les règles 4, 5 et 6 se débloquent en montant de niveau.
func _regle_debloquee(niveau_requis: int) -> bool:
	if GameState.niveau >= niveau_requis:
		return true
	GameState.afficher_message("Cette règle se débloque au niveau %d. Gagne de l'expérience : bandits, navires, missions !" % niveau_requis)
	return false


## Les touches 1, 2, 3 servent aussi à choisir une réponse dans un dialogue.
func _numero_de_choix(event: InputEvent) -> int:
	var actions := [&"regle_forme", &"regle_taille", &"regle_vitesse", &"regle_rebond", &"regle_explosion"]
	for i in actions.size():
		if event.is_action_pressed(actions[i]):
			return i
	return -1


func _physics_process(delta: float) -> void:
	if en_bateau:
		return
	recharge_pouvoir = maxf(recharge_pouvoir - delta, 0.0)
	recharge_arme = maxf(recharge_arme - delta, 0.0)
	temps_coup = maxf(temps_coup - delta, 0.0)
	temps_saut = maxf(temps_saut - delta, 0.0)
	temps_sol = 0.12 if is_on_floor() else maxf(temps_sol - delta, 0.0)
	if coup_demande and recharge_arme <= 0.0:
		coup_demande = false
		attaquer_arme()
	temps_action = maxf(temps_action - delta, 0.0)
	_ajuster_camera(delta)
	_gerer_garde(delta)

	if not is_on_floor():
		# On retombe plus vite qu'on ne monte : le saut est plus net.
		velocity.y -= gravite * delta * (1.6 if velocity.y < 0.0 else 1.15)
	_atterrissage()

	var bloque := mort or GameState.en_dialogue
	var direction := Vector3.ZERO
	var bonus_vitesse := (1.0 + GameState.stat("vitesse")) * (0.5 if en_garde else 1.0)
	var vitesse := VITESSE_MARCHE * bonus_vitesse
	if not bloque:
		if Input.is_action_just_pressed(&"sauter"):
			temps_saut = 0.13
		if temps_saut > 0.0 and temps_sol > 0.0:
			velocity.y = FORCE_SAUT * 1.12
			temps_saut = 0.0
			temps_sol = 0.0
			Effets.poussiere(get_parent(), global_position, 5)
		var saisie := Input.get_vector(&"gauche", &"droite", &"avancer", &"reculer")
		direction = pivot.global_basis * Vector3(saisie.x, 0.0, saisie.y)
		direction.y = 0.0
		direction = direction.normalized()
		if Input.is_action_pressed(&"courir"):
			vitesse = VITESSE_COURSE * bonus_vitesse

	if esquive > 0.0:
		pass  # le bond de l'esquive garde sa vitesse
	elif temps_action > 0.0 and temps_coup > 0.0:
		# Pendant un coup d'arme, l'élan s'amortit.
		velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)
	elif direction != Vector3.ZERO:
		var a_plat := Vector2(velocity.x, velocity.z).move_toward(
			Vector2(direction.x, direction.z) * vitesse, (ACCELERATION if is_on_floor() else ACCELERATION_AIR) * delta)
		velocity.x = a_plat.x
		velocity.z = a_plat.y
		corps.rotation.y = lerp_angle(corps.rotation.y, atan2(-direction.x, -direction.z), 10.0 * delta)
	else:
		var frein := (ACCELERATION if is_on_floor() else ACCELERATION_AIR * 0.5) * delta
		var reste := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, frein)
		velocity.x = reste.x
		velocity.z = reste.y

	move_and_slide()
	_animer(direction, vitesse)
	_poussiere_de_course(delta)
	_chercher_interaction()

	if global_position.y < NIVEAU_MER - 1.5:
		_tomber_a_l_eau()


func _atterrissage() -> void:
	if is_on_floor() and _en_l_air:
		Effets.poussiere(get_parent(), global_position, 7, 0.45)
		var a := create_tween()
		a.tween_property(corps, "scale", Vector3(1.1, 0.86, 1.1), 0.06)
		a.tween_property(corps, "scale", Vector3.ONE, 0.14)
	_en_l_air = not is_on_floor() and velocity.y < -3.0


func _poussiere_de_course(delta: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and v > 7.0:
		_pas -= delta
		if _pas <= 0.0:
			_pas = 0.22
			Effets.poussiere(get_parent(), global_position, 2, 0.3)


# --- Verrouillage d'un ennemi ----------------------------------------------------

func _verrouiller() -> void:
	if verrou:
		verrou = null
		return
	verrou = _ennemi_proche(24.0, -camera.global_basis.z, 0.35)
	if verrou == null:
		verrou = _ennemi_proche(12.0)


## L'ennemi le plus proche ; « vers » et « ouverture » limitent à ce qui est devant.
func _ennemi_proche(portee: float, vers := Vector3.ZERO, ouverture := -1.0) -> Node3D:
	var meilleur: Node3D = null
	var d_min := portee
	for e in get_tree().get_nodes_in_group("ennemi"):
		if e.get("mort"):
			continue
		var ecart: Vector3 = e.global_position - global_position
		if ecart.length() > d_min:
			continue
		if vers != Vector3.ZERO and Vector2(ecart.x, ecart.z).normalized().dot(Vector2(vers.x, vers.z).normalized()) < ouverture:
			continue
		d_min = ecart.length()
		meilleur = e
	return meilleur


func _suivre_verrou(delta: float) -> void:
	if verrou == null:
		return
	if not is_instance_valid(verrou) or verrou.get("mort") or mort or global_position.distance_to(verrou.global_position) > 30.0:
		verrou = null
		return
	var vers := verrou.global_position + Vector3.UP * 0.8 - pivot.global_position
	pivot.rotation.y = lerp_angle(pivot.rotation.y, atan2(-vers.x, -vers.z), 7.0 * delta)
	pivot.rotation.x = lerp_angle(pivot.rotation.x, clampf(atan2(vers.y, Vector2(vers.x, vers.z).length()) - 0.16, -0.7, 0.3), 5.0 * delta)


func _animer(direction: Vector3, vitesse: float) -> void:
	if mort or temps_action > 0.0:
		return
	if en_garde:
		modele.jouer("Blocking")
	elif not is_on_floor():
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
	# Niveau 5 : la maîtrise du fruit, le pouvoir se recharge plus vite.
	recharge_pouvoir = DELAI_POUVOIR * (0.75 if GameState.niveau >= 5 else 1.0)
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
	Effets.eclair(get_parent(), depart + direction, pouvoir.couleur, 3.0, 7.0, 0.18)
	Effets.bouffee(get_parent(), depart + direction * 0.9, Color(pouvoir.couleur * 1.4, 0.9), 8, 0.45, 0.25, 4.0, Vector3.ZERO, true, direction, 40.0)
	Sensations.secouer(0.16)
	Sons.jouer("tir", global_position, -6.0)
	temps_action = 0.4
	var multiplicateur := (1.0 + GameState.stat("degats_pouvoir")) * GameState.bonus_combat()
	if technique_active >= 0:
		multiplicateur *= Pouvoir.BONUS_TECHNIQUE
	multiplicateur *= _bonus_enchainement()
	var angles := [0.0]
	if pouvoir.eventail:
		angles = [-0.2, 0.0, 0.2]
		multiplicateur *= 0.6
	for angle in angles:
		_lancer_projectile(depart, direction.rotated(Vector3.UP, angle), multiplicateur)


func _lancer_projectile(depart: Vector3, direction: Vector3, multiplicateur: float) -> void:
	var projectile := Projectile.new()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = depart + direction * 1.2
	projectile.add_collision_exception_with(self)
	projectile.configurer(pouvoir, direction, multiplicateur)


## Sous un toit, la caméra se rapproche pour rester dans la pièce.
func _ajuster_camera(delta: float) -> void:
	_suivre_verrou(delta)
	Sensations.appliquer(camera, delta)
	var allure := clampf((Vector2(velocity.x, velocity.z).length() - VITESSE_MARCHE) / 5.0, 0.0, 1.0)
	camera.fov = lerpf(camera.fov, CHAMP + 9.0 * allure, 5.0 * delta)
	var tete := global_position + Vector3.UP * 1.6
	var requete := PhysicsRayQueryParameters3D.create(tete, tete + Vector3.UP * 5.0)
	requete.exclude = [get_rid()]
	var dedans := not get_world_3d().direct_space_state.intersect_ray(requete).is_empty()
	bras.spring_length = move_toward(bras.spring_length, BRAS_DEDANS if dedans else BRAS_DEHORS, 8.0 * delta)


## Ce qui se trouve sous le viseur : { "point": Vector3, "cible": Node ou null }.
func viser() -> Dictionary:
	if is_instance_valid(verrou):
		return {"point": verrou.global_position + Vector3.UP * verrou.corps.scale.y, "cible": verrou}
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
	if esquive > 0.0:
		_esquive_parfaite()
		return
	degats = int(degats * (1.0 - GameState.protection()))
	if en_garde and pouvoir:
		match pouvoir.defense:
			"bouclier":
				degats = int(degats * 0.25)
			"renvoi":
				degats = int(degats * 0.5)
				_riposter(degats * 2, origine)
		GameState.gagner_competence("defense", 1)
	vie = maxi(vie - degats, 0)
	GameState.vie_change.emit(vie, vie_max())
	Sons.jouer("coup_recu")
	Sensations.secouer(0.35 + minf(degats * 0.012, 0.4))
	Sensations.chiffre(get_parent(), global_position + Vector3.UP * 2.0, "-%d" % degats, Color(1.0, 0.3, 0.25))
	modele.eclairer(Color(1.0, 0.25, 0.2), 0.22)
	var recul := (global_position - origine)
	recul.y = 0.0
	velocity += recul.normalized() * 6.0 + Vector3.UP * 2.0
	if vie <= 0:
		_mourir()
	else:
		modele.jouer_action("Hit_A", 1.5)
		temps_action = 0.35


## Un coup évité de justesse par une roulade : le temps ralentit et la contre-attaque est prête.
func _esquive_parfaite() -> void:
	if contre >= 1.5:
		return
	contre = 2.0
	garde = minf(garde + 30.0, garde_max())
	Sensations.chiffre(get_parent(), global_position + Vector3.UP * 2.2, "Esquive parfaite !", Color(0.5, 0.9, 1.0))
	Effets.onde(get_parent(), global_position + Vector3.UP, Color(0.5, 0.85, 1.0), 3.0, 0.5)
	Sensations.arret(self, 0.45, 0.3)
	GameState.gagner_competence("defense", 2)


func soigner() -> void:
	vie = vie_max()
	GameState.vie_change.emit(vie, vie_max())


# --- Techniques : des règles enregistrées, mieux maîtrisées (+25 % de dégâts) ---

func enregistrer_technique() -> void:
	var regles := pouvoir.regles()
	for i in techniques.size():
		if techniques[i]["regles"] == regles:
			_choisir_technique(i)
			GameState.afficher_message("Tu connais déjà cette technique : %s." % techniques[i]["nom"])
			return
	if techniques.size() >= MAX_TECHNIQUES:
		var oubliee: Dictionary = techniques.pop_front()
		GameState.afficher_message("Tu oublies « %s » pour faire de la place." % oubliee["nom"])
	techniques.append({"nom": pouvoir.nom_technique(), "regles": regles})
	_choisir_technique(techniques.size() - 1)
	GameState.afficher_message("Nouvelle technique : %s ! (Tab pour changer, +25 %% de dégâts)" % techniques[-1]["nom"])
	modele.jouer_action("Cheer")
	temps_action = 0.8


func technique_suivante() -> void:
	if techniques.is_empty():
		GameState.afficher_message("Aucune technique. Règle ton pouvoir (1 à 5), puis R pour l'enregistrer.")
		return
	_choisir_technique((technique_active + 1) % techniques.size())
	GameState.afficher_message("Technique : %s" % techniques[technique_active]["nom"])


func _choisir_technique(index: int) -> void:
	technique_active = index
	if index >= 0:
		pouvoir.appliquer_regles(techniques[index]["regles"])
		GameState.technique_change.emit("%d/%d · %s" % [index + 1, techniques.size(), techniques[index]["nom"]])
	else:
		GameState.technique_change.emit("")


func oublier_technique(index: int) -> void:
	if index < 0 or index >= techniques.size():
		return
	GameState.afficher_message("Tu oublies « %s »." % techniques[index]["nom"])
	techniques.remove_at(index)
	_choisir_technique(-1 if technique_active == index or technique_active >= techniques.size() else
		(technique_active - 1 if technique_active > index else technique_active))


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
	pouvoir.appliquer_fruit(nom)
	modele.jouer_action("Cheer")
	temps_action = 1.5
	GameState.afficher_message("Tu as mangé le %s : il %s ! Clic gauche pour l'utiliser, 1 à 5 pour ses règles, R pour enregistrer une technique." % [nom, Pouvoir.Fruits.infos(nom)["effet"]])


## Nouveau fruit (acheté au palais) : l'élément change, les techniques sont renommées.
func changer_de_fruit(nom: String) -> void:
	pouvoir.appliquer_fruit(nom)
	var regles_actuelles := pouvoir.regles()
	for technique in techniques:
		pouvoir.appliquer_regles(technique["regles"])
		technique["nom"] = pouvoir.nom_technique()
	pouvoir.appliquer_regles(regles_actuelles)
	_choisir_technique(technique_active)
	modele.jouer_action("Cheer")
	temps_action = 1.5
	GameState.afficher_message("Tu as mangé le %s : il %s !" % [nom, Pouvoir.Fruits.infos(nom)["effet"]])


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
	}
	if pouvoir:
		donnees["pouvoir"] = {
			"forme": pouvoir.forme, "taille": pouvoir.taille, "vitesse": pouvoir.vitesse,
			"rebondit": pouvoir.rebondit, "explose": pouvoir.explose,
		}
		donnees["techniques"] = techniques
		donnees["technique_active"] = technique_active
	return donnees


func charger_sauvegarde(donnees: Dictionary) -> void:
	var p: Array = donnees.get("position", [])
	if p.size() == 3:
		global_position = Vector3(p[0], p[1], p[2])
		velocity = Vector3.ZERO
	vie = clampi(int(donnees.get("vie", vie_max())), 1, vie_max())
	GameState.vie_change.emit(vie, vie_max())
	if GameState.has_fruit:
		if pouvoir == null:
			pouvoir = Pouvoir.new()
		pouvoir.appliquer_fruit(GameState.nom_fruit)
		pouvoir.appliquer_regles(donnees.get("pouvoir", {}))
		techniques = donnees.get("techniques", [])
		var active := int(donnees.get("technique_active", -1))
		_choisir_technique(active if active < techniques.size() else -1)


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


# --- Défense du fruit (clic droit) ---------------------------------------------
# Selon le fruit : bouclier, régénération, riposte et aura se tiennent (la garde s'use),
# esquive et voile partent d'un coup. Juste après, un tir est une contre-attaque (×1,5).

func _creer_bouclier() -> void:
	_bouclier = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.1
	sphere.height = 2.2
	_bouclier.mesh = sphere
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://scripts/aura.gdshader")
	matiere.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	_bouclier.material_override = matiere
	_bouclier.position.y = 1.0
	_bouclier.visible = false
	add_child(_bouclier)


func _defense_tenue() -> bool:
	return pouvoir != null and GameState.has_fruit and pouvoir.defense in ["bouclier", "soin", "renvoi", "aura"]


func _gerer_garde(delta: float) -> void:
	esquive = maxf(esquive - delta, 0.0)
	contre = maxf(contre - delta, 0.0)
	temps_combo = maxf(temps_combo - delta, 0.0)
	if voile > 0.0:
		voile -= delta
		if voile <= 0.0:
			modele.teindre(Objets.infos(GameState.equipes.get("torse", "")).get("couleur", Color.WHITE))
	var veut := Input.is_action_pressed(&"defendre") and _defense_tenue() and not mort \
		and not GameState.en_dialogue and garde > 1.0
	if en_garde and not veut:
		contre = 1.0
	en_garde = veut
	if en_garde:
		garde = maxf(garde - 25.0 * delta, 0.0)
		_aura_tick -= delta
		if _aura_tick <= 0.0:
			_aura_tick = 0.5
			match pouvoir.defense:
				"soin":
					soigner_de(6)
				"aura":
					_frapper_autour(3.5, int(8 * GameState.bonus_combat()), true)
	else:
		garde = minf(garde + 18.0 * delta, garde_max())
	_bouclier.visible = en_garde
	if en_garde:
		(_bouclier.material_override as ShaderMaterial).set_shader_parameter("couleur", pouvoir.couleur)
	GameState.garde_change.emit(garde, garde_max())


## Roulade (Ctrl ou V), pour tout le monde, même sans fruit : un bond rapide pendant lequel
## rien ne te touche. Coûte 20 de garde.
func roulade() -> void:
	if mort or en_bateau or GameState.en_dialogue or esquive > 0.0 or garde < 20.0 or not is_on_floor():
		return
	garde -= 20.0
	esquive = 0.35
	if pouvoir and pouvoir.defense == "esquive":
		contre = 1.0
	var elan := Vector3(velocity.x, 0.0, velocity.z)
	if elan.length() < 0.5:
		elan = corps.global_basis.z * -1.0
	Effets.poussiere(get_parent(), global_position, 8, 0.45)
	coup = 0
	velocity = elan.normalized() * 13.0 + Vector3.UP * 1.5
	modele.jouer_action("Dodge_Forward", 1.6)
	temps_action = 0.35
	Sons.jouer("vent", global_position)


func _defense_instantanee() -> void:
	if pouvoir == null or not GameState.has_fruit or mort:
		return
	match pouvoir.defense:
		"esquive":
			if garde < 30.0 or esquive > 0.0:
				return
			garde -= 30.0
			esquive = 0.45
			contre = 1.2
			var elan := Vector3(velocity.x, 0.0, velocity.z)
			if elan.length() < 0.5:
				elan = corps.global_basis.z * -1.0
			velocity = elan.normalized() * 16.0 + Vector3.UP * 2.0
			modele.jouer_action("Dodge_Forward", 1.4)
			temps_action = 0.4
			Effets.eclat(get_parent(), global_position + Vector3.UP, pouvoir.couleur, 10)
		"voile":
			if garde < 60.0 or voile > 0.0:
				return
			garde -= 60.0
			voile = 4.0
			contre = 4.0
			modele.teindre(Color(0.3, 0.3, 0.4))
			for ennemi in get_tree().get_nodes_in_group("ennemi"):
				if "en_chasse" in ennemi:
					ennemi.en_chasse = false
			GameState.afficher_message("Tu disparais dans un voile…")


## Renvoie des dégâts à l'ennemi le plus proche de l'endroit d'où vient le coup.
func _riposter(montant: int, origine: Vector3) -> void:
	var meilleur: Node3D = null
	var d_min := 4.0
	for ennemi in get_tree().get_nodes_in_group("ennemi"):
		var d: float = ennemi.global_position.distance_to(origine)
		if d < d_min and ennemi.has_method("subir_degats"):
			d_min = d
			meilleur = ennemi
	if meilleur and montant > 0:
		meilleur.subir_degats(montant, global_position)
		Effets.eclat(get_parent(), meilleur.global_position + Vector3.UP, pouvoir.couleur, 8)


## Frappe tout ce qui est autour (aura) ou devant (arme).
func _frapper_autour(rayon: float, montant: int, avec_effets: bool, devant := false, poussee := 0.0) -> int:
	var centre := global_position + Vector3.UP
	if devant:
		centre += -corps.global_basis.z * 1.4
	var forme := SphereShape3D.new()
	forme.radius = rayon
	var requete := PhysicsShapeQueryParameters3D.new()
	requete.shape = forme
	requete.transform = Transform3D(Basis.IDENTITY, centre)
	requete.exclude = [get_rid()]
	var touches := 0
	var vus := []
	for resultat in get_world_3d().direct_space_state.intersect_shape(requete, 16):
		var cible: Node = resultat["collider"]
		if vus.has(cible) or cible.is_in_group("joueur"):
			continue
		vus.append(cible)
		if avec_effets and cible.has_method("subir_attaque"):
			cible.subir_attaque({"degats": montant, "origine": global_position, "perforant": false,
				"element": pouvoir.element, "effets": pouvoir.effets})
			touches += 1
		elif cible.has_method("subir_degats"):
			cible.subir_degats(montant, global_position)
			touches += 1
			if poussee > 0.0 and cible is CharacterBody3D and not cible.get("stable"):
				var loin: Vector3 = cible.global_position - global_position
				loin.y = 0.0
				cible.velocity += loin.normalized() * poussee + Vector3.UP * poussee * 0.35
	return touches


# --- Arme (F) ------------------------------------------------------------------

## Trois coups qui s'enchaînent (F, F, F) ; le dernier est un grand coup circulaire qui repousse.
func attaquer_arme() -> void:
	if mort or en_garde:
		return
	if recharge_arme > 0.0:
		coup_demande = recharge_arme < 0.3
		return
	if temps_coup <= 0.0:
		coup = 0
	var c: Dictionary = COUPS[coup]
	var numero := coup
	var arme := Objets.infos(GameState.equipes.get("arme", ""))
	var degats := int(ceilf(float(arme.get("stats", {}).get("degats_arme", 5)) * GameState.bonus_combat() * float(c["force"])))
	coup = (coup + 1) % COUPS.size()
	recharge_arme = c["attente"]
	temps_coup = c["attente"] + DELAI_ENCHAINEMENT
	temps_action = c["attente"] + 0.04
	# On se tourne vers l'ennemi à portée (ou vers où l'on regarde) et on avance d'un pas.
	var cible: Node3D = verrou if is_instance_valid(verrou) else _ennemi_proche(4.5)
	var vers := -camera.global_basis.z
	if cible:
		vers = cible.global_position - global_position
	vers.y = 0.0
	var loin := vers.length()
	vers = vers.normalized()
	corps.rotation.y = atan2(-vers.x, -vers.z)
	var elan := float(c["elan"]) * (clampf((loin - 1.0) / 1.5, 0.0, 1.4) if cible else 1.0)
	velocity.x = vers.x * elan
	velocity.z = vers.z * elan
	if arme.is_empty():
		modele.jouer_action(["Punch_Right", "Punch_Left", "Kick_Right"][numero], [1.9, 1.9, 1.5][numero])
	else:
		modele.jouer_action("Sword_Slash", [2.0, 2.2, 1.5][numero])
	Sons.jouer("hache", global_position, -6.0)
	# Juste après une garde ou une esquive : contre-attaque.
	var riposte := contre > 0.0
	if riposte:
		degats = int(degats * 1.5)
		contre = 0.0
	await get_tree().create_timer(c["frappe"], false).timeout
	if mort or en_bateau:
		return
	var lueur := Color(0.5, 0.9, 1.0) if riposte else (Color(1.0, 0.8, 0.4) if numero == 2 else Color(1.0, 0.95, 0.85))
	if arme.is_empty() and numero < 2:
		Effets.bouffee(get_parent(), global_position + Vector3.UP * 1.2 + vers * 1.1, Color(1, 1, 1, 0.6), 1, 0.7, 0.12, 0.01, Vector3.ZERO, true)
	else:
		Effets.taillade(corps, lueur, -1.0 if numero == 1 else 1.0, float(c["rayon"]) + 0.4, numero == 2)
	var touches := _frapper_autour(c["rayon"], degats, false, numero < 2, 9.0 if numero == 2 else 0.0)
	if touches > 0:
		GameState.gagner_competence("combat", 1)
		GameState.coup_porte.emit(touches)
		Sons.jouer("impact", global_position, -3.0)
		Sensations.secouer(0.5 if numero == 2 else 0.28)
		Sensations.arret(self, 0.10 if numero == 2 or riposte else 0.05)
		if riposte:
			Sensations.chiffre(get_parent(), global_position + Vector3.UP * 2.3, "Contre-attaque !", Color(0.5, 0.9, 1.0))


## Bonus d'enchaînement et de contre-attaque pour un tir du pouvoir.
func _bonus_enchainement() -> float:
	var bonus := 1.0
	if contre > 0.0:
		bonus *= 1.5
		contre = 0.0
		GameState.afficher_message("Contre-attaque !")
	if technique_active >= 0 and technique_active != derniere_technique and temps_combo > 0.0:
		combo = mini(combo + 1, 4)
		GameState.afficher_message("Enchaînement ×%d !" % (combo + 1))
	elif technique_active < 0 or temps_combo <= 0.0:
		combo = 0
	derniere_technique = technique_active
	temps_combo = 3.0
	return bonus * (1.0 + 0.15 * combo)
