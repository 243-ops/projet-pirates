extends CharacterBody3D
## Le pirate : déplacement à la 3e personne, saut, vie, tenue,
## pouvoir du fruit, discussions avec les habitants et montée en bateau.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Lanceur = preload("res://scripts/powers/lanceur.gd")
const PiegePouvoir = preload("res://scripts/powers/piege_pouvoir.gd")
const Objets = preload("res://scripts/objets.gd")
const Fruits = preload("res://scripts/fruits.gd")
const Manette = preload("res://scripts/manette.gd")
const Reglages = preload("res://scripts/reglages.gd")
const Mer = preload("res://scripts/mer.gd")
const DecorDepart = preload("res://scripts/decor_depart.gd")
const Sensations = preload("res://scripts/sensations.gd")
const Effets = preload("res://scripts/effets.gd")
## Nombre de techniques qu'on peut enregistrer.
const MAX_TECHNIQUES := 6

const VITESSE_MARCHE := 6.0
const VITESSE_COURSE := 10.0
const FORCE_SAUT := 6.5
## Nage : vitesses, et souffle (barre de garde) dépensé par seconde.
const VITESSE_NAGE := 3.4
const VITESSE_NAGE_RAPIDE := 5.4
const SOUFFLE_NAGE := 4.0
const SOUFFLE_NAGE_RAPIDE := 11.0
## Profondeur (m) du corps sous la surface quand on flotte.
const TIRANT := 1.18
const SENSIBILITE_SOURIS := 0.003
const NIVEAU_MER := 0.0
const VIE_MAX := 100
const DELAI_POUVOIR := 0.45
const DUREE_CHARGE := 1.1
const DUREE_DEFERLANTE := 9.0
## Coups portés avec une technique pour monter sa maîtrise.
const PALIERS_MAITRISE := [15, 50, 120]
## Distance maximale à laquelle le viseur cherche une cible.
const PORTEE_VISEE := 120.0
## Place de la caméra par rapport à la tête (à droite, au-dessus, derrière) : dehors, et sous un toit.
const RECUL_DEHORS := Vector3(0.7, 0.5, 5.0)
const RECUL_DEDANS := Vector3(0.42, 0.18, 2.7)
## La caméra est une boule de ce rayon : elle ne traverse ni mur, ni plafond, ni meuble.
const RAYON_CAMERA := 0.3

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
## Secondes restantes, les bottes prises dans la cire (Maître Cachet) : on marche au ralenti, mais la roulade en sort.
var englue := 0.0
var garde := GARDE_DE_BASE
## Manette : L3 lance la course jusqu'à ce qu'on relâche le stick ; A qui ferme un dialogue ne fait pas sauter.
var course_manette := false
var saut_ignore := false
var en_garde := false
## Temps restant : esquive (intouchable), voile (invisible), après la garde (contre-attaque).
var esquive := 0.0
var voile := 0.0
## Dans un nuage d'ombre ou de brume : les ennemis le perdent de vue.
var brume := 0.0
## Tiré par une liane : où elle est accrochée, et le temps qu'elle tient encore.
var liane_but := Vector3.ZERO
var liane := 0.0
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
## Atterrissage et petits gestes d'attente (s'étirer, guetter l'horizon).
var _temps_pose := 0.0
## Chez le barbier, on enlève son chapeau.
var tete_nue := false
var _attente := 0.0
var _tour: Tween
var _en_l_air := false
var _pas := 0.0
## Vrai quand on nage (l'eau dépasse la taille).
var nage := false
var _distance_pas := 0.0
var _pied := 1.0
var _empreintes: Array[Decal] = []
var _prochaine_empreinte := 0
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
var recharge_totale := DELAI_POUVOIR
## Charge en cours (0 à 1), ou -1.
var charge := -1.0
## Jauge de la Déferlante (0 à 100), puis secondes restantes quand elle est lancée.
var deferlante := 0.0
var deferlante_active := 0.0
var _boule_charge: MeshInstance3D
var faconnage: Faconnage          ## le pouvoir pris dans la main (A enfoncée)
var _aura_deferlante: MeshInstance3D
var temps_action := 0.0
var cible_interaction: Node3D = null
var gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity")

const Essence := preload("res://scripts/powers/essence.gd")
const Vol := preload("res://scripts/powers/vol.gd")
const Faconnage = preload("res://scripts/powers/faconnage.gd")
const Caracteres := preload("res://scripts/powers/caracteres.gd")
const Eveil := preload("res://scripts/powers/eveil.gd")
## L'énergie et les progrès du fruit, et le vol qu'il permet.
var essence: Essence
var vol: Vol

@onready var pivot: Node3D = $Pivot
@onready var camera: Camera3D = $Pivot/Camera3D
@onready var corps: Node3D = $Corps
@onready var modele = $Corps/Modele


func _ready() -> void:
	add_to_group("joueur")
	add_to_group("sauvegarde")
	# Le corps glisse entre deux calculs de physique ; la caméra et le modèle suivent les images affichées.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	modele.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_boule_camera.radius = RAYON_CAMERA
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.tenue_change.connect(_appliquer_tenue)
	GameState.apparence_change.connect(_appliquer_tenue)
	_appliquer_tenue.call_deferred()
	essence = Essence.new()
	essence.name = "Essence"
	add_child(essence)
	vol = Vol.new()
	vol.name = "Vol"
	add_child(vol)
	faconnage = Faconnage.new()
	faconnage.name = "Faconnage"
	faconnage.joueur = self
	add_child(faconnage)
	_creer_bouclier()
	_boule_charge = _creer_aura(0.5)
	_aura_deferlante = _creer_aura(1.15)
	GameState.coup_porte.connect(func(n: int): remplir_deferlante(2.5 * n))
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
	return voile > 0.0 or brume > 0.0 or vol.fondu()


func couleur_du_torse() -> Color:
	return Objets.infos(GameState.equipes.get("torse", "")).get("couleur", Color.WHITE)


func soigner_de(montant: int) -> void:
	if mort:
		return
	vie = mini(vie + montant, vie_max())
	GameState.vie_change.emit(vie, vie_max())


## Personnage Quaternius : chaque objet équipé se voit (voir scripts/habillage.gd).
func _appliquer_tenue_modulaire(e: Dictionary) -> void:
	if tete_nue:
		e = e.duplicate()
		e.erase("tete")
	Apparence.appliquer(modele, GameState.apparence, e, Objets)
	if modele.vivant:
		modele.vivant.mobile = true
	modele._trier_accessoires()
	GameState.vie_change.emit(vie, vie_max())


const Apparence := preload("res://scripts/apparence.gd")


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
	if en_bateau or Manette.est_une_repetition(event):
		return
	if event is InputEventJoypadButton and event.pressed:
		if GameState.en_dialogue and event.button_index == (JOY_BUTTON_B if GameState.attend_choix else JOY_BUTTON_A):
			# A : suite du dialogue (sans sauter en sortant) ; B : partir sans choisir.
			get_viewport().set_input_as_handled()
			saut_ignore = true
			GameState.dialogue_suivant()
			return
		if event.is_action_pressed(&"courir"):
			course_manette = true
	if faconnage.actif:
		if faconnage.recevoir(event):
			get_viewport().set_input_as_handled()
			return
	elif event.is_action_pressed(&"faconner") and (event is InputEventKey or cible_interaction == null):
		# À la manette, le même bouton sert à parler : la main s'ouvre seulement s'il n'y a personne devant.
		faconnage.commencer()
		if faconnage.actif:
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"verrouiller") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE):
		_verrouiller()
		return
	var souris_capturee := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and souris_capturee:
		_tourner_camera(Reglages.souris(event.relative) * SENSIBILITE_SOURIS)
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
	elif event.is_action_pressed(&"deferlante"):
		declencher_deferlante()
	elif event.is_action_pressed(&"defendre"):
		_defense_instantanee()
	elif pouvoir and GameState.has_fruit and event.is_action_pressed(&"enregistrer_technique"):
		enregistrer_technique()
	elif pouvoir and GameState.has_fruit and event.is_action_pressed(&"technique_suivante"):
		technique_suivante()
	elif pouvoir and GameState.has_fruit:
		for id in Pouvoir.REGLES:
			if event.is_action_pressed(StringName("regle_" + id)):
				changer_regle(id)
				return


func _tourner_camera(angle: Vector2) -> void:
	pivot.rotation.y -= angle.x
	pivot.rotation.x = clampf(pivot.rotation.x - angle.y, deg_to_rad(-60.0), deg_to_rad(30.0))


## Change une règle du pouvoir (touches 1 à 9, ou panneau Personnage). Les valeurs inconnues sont sautées.
func changer_regle(id: String, sens := 1) -> void:
	if not pouvoir.changer(id, sens):
		for v in Pouvoir.REGLES[id]["valeurs"]:
			if not Pouvoir.est_connue(v[2]):
				GameState.afficher_message("%s : tu ne connais pas encore d'autre règle (%s)." % [
					Pouvoir.REGLES[id]["nom"], Pouvoir.ou_trouver(v[2])])
				return
		return
	charge = -1.0
	_choisir_technique(-1)
	GameState.afficher_message(pouvoir.decrire())


## Les touches 1, 2, 3 servent aussi à choisir une réponse dans un dialogue.
func _numero_de_choix(event: InputEvent) -> int:
	var actions := [&"regle_forme", &"regle_taille", &"regle_vitesse", &"regle_rebondit", &"regle_explose"]
	for i in actions.size():
		if event.is_action_pressed(actions[i]) or (i < 3 and event.is_action_pressed(StringName("choix_%d" % (i + 1)))):
			return i
	return -1


## Le stick droit tourne la caméra à chaque image affichée : plus fluide que 60 fois par seconde.
func _process(delta: float) -> void:
	if not en_bateau:
		if not faconnage.actif:
			_tourner_camera(Reglages.stick(delta))
		_placer_camera(delta)


func _physics_process(delta: float) -> void:
	if en_bateau:
		return
	recharge_pouvoir = maxf(recharge_pouvoir - delta, 0.0)
	_gerer_charge(delta)
	_gerer_deferlante(delta)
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
	essence.couler(delta, is_on_floor())
	vol.redresser(delta)

	if liane > 0.0:
		_suivre_la_liane(delta)
		return
	if _nager(delta):
		return
	if not is_on_floor():
		# On retombe plus vite qu'on ne monte : le saut est plus net.
		velocity.y -= (0.0 if vol.actif else gravite) * delta * (1.6 if velocity.y < 0.0 else 1.15)
	for s in get_tree().get_nodes_in_group("souffle"):
		velocity.y = s.porter(global_position, velocity.y, delta)
	_atterrissage()

	var bloque := mort or GameState.en_dialogue
	var direction := Vector3.ZERO
	englue = maxf(englue - delta, 0.0)
	var bonus_vitesse := (1.0 + GameState.stat("vitesse")) * (0.5 if en_garde else 1.0) * (0.35 if englue > 0.0 else 1.0)
	var vitesse := VITESSE_MARCHE * bonus_vitesse
	if not bloque:
		if not Input.is_action_pressed(&"sauter"):
			saut_ignore = false
		if Input.is_action_just_pressed(&"sauter") and not saut_ignore and not faconnage.actif:
			temps_saut = 0.13
		if temps_saut > 0.0 and temps_sol > 0.0:
			velocity.y = FORCE_SAUT * (1.24 if GameState.drapeaux.get("ami_du_vent", false) else 1.12)
			temps_saut = 0.0
			temps_sol = 0.0
			Effets.poussiere(get_parent(), global_position, 5)
		var saisie := Input.get_vector(&"gauche", &"droite", &"avancer", &"reculer")
		direction = pivot.global_basis * Vector3(saisie.x, 0.0, saisie.y)
		direction.y = 0.0
		direction = direction.normalized()
		if saisie.length() < 0.3:
			course_manette = false
		if Input.is_action_pressed(&"courir") or course_manette:
			vitesse = VITESSE_COURSE * bonus_vitesse
		elif Manette.active:
			# Le stick à peine penché : on marche doucement.
			vitesse *= clampf(saisie.length() * 1.1, 0.4, 1.0)

	if vol.voler(delta):
		pass  # le fruit porte le pirate (scripts/powers/vol.gd)
	elif esquive > 0.0:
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
		var face := direction
		if is_instance_valid(verrou) and vitesse <= VITESSE_MARCHE * bonus_vitesse:
			face = verrou.global_position - global_position
		corps.rotation.y = lerp_angle(corps.rotation.y, atan2(-face.x, -face.z), 10.0 * delta)
	else:
		var frein := (ACCELERATION if is_on_floor() else ACCELERATION_AIR * 0.5) * delta
		var reste := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, frein)
		velocity.x = reste.x
		velocity.z = reste.y

	move_and_slide()
	_animer(direction, vitesse)
	_poussiere_de_course(delta)
	_marcher(delta)
	_chercher_interaction()

	if global_position.y < NIVEAU_MER - 12.0:
		_tomber_a_l_eau()


# --- Nage ------------------------------------------------------------------------

## Tout le monde sait nager, tant qu'il reste du souffle (la barre bleue). Renvoie vrai quand on nage.
func _nager(delta: float) -> bool:
	var surface: float = Mer.hauteur(global_position.x, global_position.z)
	var fond := surface - global_position.y
	if mort or (not nage and fond < TIRANT + 0.12) or (nage and (fond < TIRANT - 0.45 or (is_on_floor() and fond < TIRANT - 0.1))):
		if nage:
			nage = false
			_montrer_arme(true)
			corps.rotation.x = 0.0
			corps.position.y = 0.0
		return false
	if not nage:
		nage = true
		vol.poser()
		en_garde = false
		_bouclier.hide()
		charge = -1.0
		if _boule_charge:
			_boule_charge.hide()
		if velocity.y < -3.0:
			Effets.bouffee(get_parent(), global_position + Vector3.UP * fond, Color(0.92, 0.98, 1.0, 0.75), 16, 0.35, 0.7, 3.2, Vector3.DOWN * 8.0)
		Sons.jouer("plouf", global_position, -4.0)
		if not GameState.drapeaux.get("sait_nager", false):
			GameState.drapeaux["sait_nager"] = true
			GameState.afficher_message("Tu nages ! La barre bleue est ton souffle : regagne la rive avant qu'elle soit vide.")
	var saisie := Vector2.ZERO
	if not GameState.en_dialogue:
		saisie = Input.get_vector(&"gauche", &"droite", &"avancer", &"reculer")
	var direction := pivot.global_basis * Vector3(saisie.x, 0.0, saisie.y)
	direction.y = 0.0
	direction = direction.normalized()
	var vite := (Input.is_action_pressed(&"courir") or course_manette) and direction != Vector3.ZERO
	var but := direction * (VITESSE_NAGE_RAPIDE if vite else VITESSE_NAGE)
	velocity.x = move_toward(velocity.x, but.x, 9.0 * delta)
	velocity.z = move_toward(velocity.z, but.z, 9.0 * delta)
	velocity.y = lerpf(velocity.y, clampf((fond - TIRANT) * 5.0, -4.0, 4.0), minf(8.0 * delta, 1.0))
	if Input.is_action_just_pressed(&"sauter") and fond < TIRANT + 0.5 and garde > 12.0 and not GameState.en_dialogue:
		# Une poussée pour se hisser sur un quai ou un rocher.
		garde -= 10.0
		velocity.y = FORCE_SAUT * 1.35
		Effets.bouffee(get_parent(), global_position + Vector3.UP * fond, Color(0.92, 0.98, 1.0, 0.75), 16, 0.35, 0.7, 3.2, Vector3.DOWN * 8.0)
		nage = false
		corps.rotation.x = 0.0
		corps.position.y = 0.0
		move_and_slide()
		return true
	garde = maxf(garde - (SOUFFLE_NAGE_RAPIDE if vite else SOUFFLE_NAGE) * (0.5 if GameState.drapeaux.get("ami_de_la_mer", false) else 1.0) * delta, 0.0)
	GameState.garde_change.emit(garde, garde_max())
	# Allongé quand on avance, debout à barboter sur place.
	var allonge := clampf(Vector2(velocity.x, velocity.z).length() / 3.0, 0.0, 1.0)
	corps.rotation.x = lerpf(corps.rotation.x, -1.25 * allonge, 5.0 * delta)
	corps.position.y = lerpf(corps.position.y, 0.95 * allonge, 5.0 * delta)
	if direction != Vector3.ZERO:
		corps.rotation.y = lerp_angle(corps.rotation.y, atan2(-direction.x, -direction.z), 6.0 * delta)
	modele.jouer("Nage_Crawl" if allonge > 0.3 else "Nage_Surplace", 1.35 if vite else 0.9, 0.3)
	_montrer_arme(false)
	_pas -= delta * (0.4 + allonge)
	if _pas <= 0.0:
		_pas = 0.45
		Effets.bouffee(get_parent(), Vector3(global_position.x, surface + 0.05, global_position.z), Color(0.9, 0.97, 1.0, 0.6), 3, 0.28, 0.5, 0.9, Vector3.DOWN * 2.0)
		if allonge > 0.3:
			Sons.jouer("pas_eau", global_position, -8.0)
	move_and_slide()
	_chercher_interaction()
	if garde <= 0.0:
		nage = false
		corps.rotation.x = 0.0
		corps.position.y = 0.0
		_tomber_a_l_eau()
	return true


# --- Bruits de pas et empreintes -------------------------------------------------

func _marcher(delta: float) -> void:
	if not is_on_floor() or esquive > 0.0:
		return
	_distance_pas += Vector2(velocity.x, velocity.z).length() * delta
	if _distance_pas < 1.75:
		return
	_distance_pas = 0.0
	_pied = -_pied
	var sol := _sol_sous_les_pieds()
	Sons.jouer("pas_" + sol, global_position, -13.0, 0.14)
	if sol == "eau":
		Effets.bouffee(get_parent(), global_position + Vector3.UP * 0.1, Color(0.9, 0.97, 1.0, 0.5), 3, 0.22, 0.4, 1.4, Vector3.DOWN * 5.0)
	elif sol == "sable":
		_laisser_empreinte()


## "bois", "pierre", "herbe", "sable" ou "eau" (dans les vaguelettes).
func _sol_sous_les_pieds() -> String:
	var p := global_position
	if p.y < Mer.hauteur(p.x, p.z) - 0.08:
		return "eau"
	var nom := ""
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6 and c.get_collider() is Node:
			nom = String(c.get_collider().name)
	if nom.begins_with("Quai") or nom.begins_with("Roche"):
		return "pierre"
	if not nom.begins_with("Colline") and not nom.begins_with("Plage"):
		return "bois"
	# Rue et place pavées de l'île du Départ (origines et tailles dans quartier.tscn et village.tscn).
	if absf(p.z - 30.0) < 3.0 and absf(p.x + 19.0) < 19.0 or Vector2(p.x + 36.0, p.z).length() < 7.0 or absf(p.x + 24.0) < 5.0 and absf(p.z - 28.0) < 5.0:
		return "pierre"
	# Île du Départ : le plan du sol dit où sont les sentiers et les prés.
	if Vector2(p.x, p.z).length() < 60.0:
		var c := DecorDepart.plan(DecorDepart.image(), p.x, p.z)
		return "herbe" if maxf(c.g, c.b) > 0.35 and c.r < 0.4 else "sable"
	return "herbe" if nom.begins_with("Colline") else "sable"


## Des traces de pieds nus qui s'effacent (les seize dernières).
func _laisser_empreinte() -> void:
	if _empreintes.size() < 16:
		var d := Decal.new()
		d.texture_albedo = preload("res://assets/textures/empreinte.png")
		d.size = Vector3(0.17, 0.5, 0.34)
		d.modulate = Color(0.24, 0.16, 0.09)
		d.cull_mask = 1
		d.distance_fade_enabled = true
		d.distance_fade_begin = 18.0
		get_parent().add_child(d)
		_empreintes.append(d)
	var e := _empreintes[_prochaine_empreinte % _empreintes.size()]
	_prochaine_empreinte += 1
	if not is_instance_valid(e):
		_empreintes.clear()
		return
	var cote := corps.global_basis.x.normalized()
	e.global_position = global_position + cote * 0.13 * _pied
	e.rotation = Vector3(0, corps.global_rotation.y, 0)
	e.albedo_mix = 0.6
	if e.has_meta("effacer"):
		(e.get_meta("effacer") as Tween).kill()
	var t := e.create_tween()
	e.set_meta("effacer", t)
	t.tween_interval(3.0)
	t.tween_property(e, "albedo_mix", 0.0, 4.0)


## L'arme disparaît pendant la nage (passée dans le dos).
func _montrer_arme(oui: bool) -> void:
	var main: Node3D = modele.squelette.get_node_or_null("MainDroite") if modele.squelette else null
	if main:
		main.visible = oui


func _atterrissage() -> void:
	if is_on_floor() and _en_l_air:
		Effets.poussiere(get_parent(), global_position, 7, 0.45)
		var a := create_tween()
		a.tween_property(corps, "scale", Vector3(1.1, 0.86, 1.1), 0.06)
		a.tween_property(corps, "scale", Vector3.ONE, 0.14)
		if temps_action <= 0.0 and not mort:
			modele.jouer_action("Atterrir", 1.1, 0.05)
			_temps_pose = 0.3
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
	if mort or temps_action > 0.0 or vol.actif:
		return
	if en_garde:
		modele.jouer("Blocking")
	elif not is_on_floor():
		_attente = 0.0
		if velocity.y > -1.0:
			modele.jouer("Saut_Monte", 1.0, 0.08)
		else:
			modele.jouer("Saut_Chute", 1.0, 0.25)
	elif direction != Vector3.ZERO:
		_attente = 0.0
		_temps_pose = 0.0
		var v := Vector2(velocity.x, velocity.z).length()
		var allure := _allure(direction, vitesse)
		if v < 2.6 and allure == "Run":
			modele.jouer("Walk", clampf(v / 1.7, 0.6, 1.6))
		else:
			modele.jouer(allure, clampf(0.28 + v * 0.087, 0.5, 1.35))
	else:
		_au_repos()


## Course de face, ou de côté et à reculons quand on suit un ennemi des yeux.
func _allure(direction: Vector3, vitesse: float) -> String:
	if verrou == null or vitesse > VITESSE_MARCHE * 1.3:
		return "Run"
	var local: Vector3 = corps.global_basis.inverse() * direction
	if absf(local.x) > absf(local.z):
		return "Run_Right" if local.x > 0.0 else "Run_Left"
	return "Run" if local.z < 0.0 else "Run_Back"


func _au_repos() -> void:
	var delta := get_physics_process_delta_time()
	if _temps_pose > 0.0:
		_temps_pose -= delta
		return
	if _ennemi_proche(11.0):
		_attente = 0.0
		modele.jouer("Idle_Sword" if GameState.equipes.has("arme") else "Idle", 1.0, 0.3)
		return
	_attente = 0.0 if GameState.en_dialogue else _attente + delta
	if _attente > 9.0:
		_attente = -4.0
		var geste: String = ["Guette", "Etire"].pick_random()
		modele.jouer_action(geste, 1.0, 0.3)
		_temps_pose = modele.animations.get_animation(geste).length if modele.animations.has_animation(geste) else 0.0
		return
	modele.jouer("Idle", 1.0, 0.3)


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
	if nage:
		return
	if not GameState.has_fruit or pouvoir == null:
		GameState.afficher_message("Tu n'as pas encore de pouvoir. Trouve le fruit sur la colline !")
		return
	if recharge_pouvoir > 0.0 or charge >= 0.0:
		return
	if pouvoir.declencheur == Pouvoir.Declencheur.CHARGE:
		charge = 0.0  # le tir part quand on relâche (voir _gerer_charge)
		return
	_tirer_pouvoir()


## Fait partir le pouvoir. `retenu` : de 0 à 1, charge accumulée (déclencheur « Charge »), -1 sinon.
func _tirer_pouvoir(retenu := -1.0) -> void:
	if not essence.depenser(Essence.COUT_TIR * pouvoir.cout() * (0.6 if deferlante_active > 0.0 else 1.0)):
		recharge_pouvoir = 0.25
		return
	# Niveau 5 : la maîtrise du fruit, le pouvoir se recharge plus vite. La déferlante encore plus.
	recharge_totale = DELAI_POUVOIR * pouvoir.cout() * (0.75 if GameState.niveau >= 5 else 1.0) * (0.5 if deferlante_active > 0.0 else 1.0) * (1.0 - essence.ivresse)
	recharge_pouvoir = recharge_totale
	var depart := global_position + Vector3.UP * 1.3
	# Le pouvoir part vers ce qui est sous le viseur, au centre de l'écran.
	var direction := -camera.global_basis.z
	var point_vise: Vector3 = viser()["point"]
	if point_vise.distance_to(depart) > 2.0:
		direction = (point_vise - depart).normalized()
	var a_plat := Vector3(direction.x, 0.0, direction.z)
	var en_courant := false
	if a_plat.length() > 0.01:
		# En courant, seul le buste se tourne : les jambes gardent leur direction.
		var cap := atan2(-a_plat.x, -a_plat.z)
		var ecart := angle_difference(corps.rotation.y, cap)
		if modele.vivant and is_on_floor() and Vector2(velocity.x, velocity.z).length() > 2.0 and absf(ecart) < 1.35:
			modele.vivant.torsion = ecart
			en_courant = true
		else:
			corps.rotation.y = cap
	if en_courant:
		modele.vivant.jouer_haut("Lance_Pouvoir", 1.3)
	else:
		if modele.vivant:
			modele.vivant.lacher_haut()
		modele.jouer_action("Lance_Pouvoir", 1.3, 0.05)
	Effets.eclair(get_parent(), depart + direction, pouvoir.couleur, 3.0, 7.0, 0.18)
	Effets.bouffee(get_parent(), depart + direction * 0.9, Color(pouvoir.couleur * 1.4, 0.9), 8, 0.45, 0.25, 4.0, Vector3.ZERO, true, direction, 40.0)
	Sensations.secouer(0.16 + 0.4 * maxf(retenu, 0.0))
	Sons.jouer("tir", global_position, -6.0)
	temps_action = 0.0 if en_courant else 0.4
	var multiplicateur := (1.0 + GameState.stat("degats_pouvoir")) * GameState.bonus_combat()
	if technique_active >= 0:
		multiplicateur *= Pouvoir.BONUS_TECHNIQUE + 0.05 * niveau_maitrise(technique_active)
	multiplicateur *= _bonus_enchainement()
	var tir: Pouvoir = pouvoir.duplicate()
	tir.set_meta("regles", pouvoir.regles())
	if deferlante_active > 0.0:
		multiplicateur *= 1.3
		tir.taille += 0.5
	if retenu >= 0.0:
		multiplicateur *= 0.8 + 1.7 * retenu
		tir.taille += retenu
	_annoncer_affinite()
	# Les points placés dans le fruit, son stade et son caractère.
	multiplicateur *= _force_du_fruit()
	tir.taille *= 1.0 + essence.bonus("taille")
	tir.vitesse *= 1.0 + essence.bonus("vitesse")
	multiplicateur *= Caracteres.au_tir(self, tir, depart, direction, multiplicateur)
	if pouvoir.declencheur == Pouvoir.Declencheur.PIEGE:
		PiegePouvoir.poser(self, tir, _point_au_sol(point_vise, 14.0), multiplicateur)
	else:
		Lanceur.salve(self, tir, depart, direction, _point_au_sol(point_vise, 28.0), multiplicateur)


## Une liane s'accroche là-haut et hisse le pirate (scripts/powers/reponse_monde.gd).
func tracter(but: Vector3, couleur: Color) -> void:
	if en_bateau or mort:
		return
	liane_but = but
	liane = 1.6
	nage = false
	vol.poser()
	corps.rotation.x = 0.0
	corps.position.y = 0.0
	Effets.eclat(get_parent(), but, couleur, 12)


func _suivre_la_liane(delta: float) -> void:
	liane -= delta
	var vers := liane_but - (global_position + Vector3.UP * 1.2)
	velocity = vers.normalized() * 17.0
	modele.jouer("Vol_File", 1.0, 0.1)
	Effets.bouffee(get_parent(), global_position + Vector3.UP * 1.2, Color(pouvoir.couleur, 0.7), 2, 0.25, 0.4, 0.4, Vector3.ZERO)
	move_and_slide()
	if vers.length() < 1.2 or mort or (get_slide_collision_count() > 0 and liane < 1.3):
		# Une dernière impulsion pour passer le bord.
		liane = 0.0
		velocity = Vector3(velocity.x * 0.25, 9.5, velocity.z * 0.25)


func _force_du_fruit() -> float:
	return (1.0 + essence.bonus("puissance")) * (1.1 if essence.stade() >= 2 else 1.0)


## Force d'un tir ordinaire, sans charge, déferlante ni enchaînement : ce que montre le pantin d'ombre.
func force_du_pouvoir() -> float:
	return (1.0 + GameState.stat("degats_pouvoir")) * GameState.bonus_combat() * _force_du_fruit()


## Le sol sous le point visé, ramené à `portee` du joueur (pièges et pluie).
func _point_au_sol(point: Vector3, portee: float) -> Vector3:
	var vers := point - global_position
	vers.y = 0.0
	var lieu := global_position + vers.limit_length(portee)
	lieu.y = maxf(point.y, global_position.y)
	var requete := PhysicsRayQueryParameters3D.create(lieu + Vector3.UP * 3.0, lieu + Vector3.DOWN * 30.0)
	var ignores: Array[RID] = [get_rid()]
	for ennemi in get_tree().get_nodes_in_group("ennemi"):
		if ennemi is CollisionObject3D:
			ignores.append(ennemi.get_rid())
	requete.exclude = ignores
	var sol := get_world_3d().direct_space_state.intersect_ray(requete)
	return sol["position"] if not sol.is_empty() else Vector3(lieu.x, global_position.y, lieu.z)


## Déclencheur « Charge » : la boule d'énergie grossit tant que le clic est tenu.
func _gerer_charge(delta: float) -> void:
	_boule_charge.visible = charge >= 0.0
	if charge < 0.0:
		if modele.vivant and not faconnage.actif:
			modele.vivant.lacher_haut()
		return
	if mort or GameState.en_dialogue or pouvoir == null:
		charge = -1.0
		return
	if modele.vivant:
		modele.vivant.torsion = 0.0
		modele.vivant.tenir_haut("Charge")
	var avant := charge
	charge = minf(charge + delta / DUREE_CHARGE, 1.0)
	_boule_charge.position = Vector3(0, 1.3, 0) - corps.basis.z * 0.9
	_boule_charge.scale = Vector3.ONE * (0.15 + 0.55 * charge + (0.05 * sin(Time.get_ticks_msec() * 0.03) if charge >= 1.0 else 0.0))
	(_boule_charge.material_override as ShaderMaterial).set_shader_parameter("couleur", pouvoir.couleur)
	if charge >= 1.0 and avant < 1.0:
		Effets.onde(get_parent(), global_position + Vector3.UP * 0.3, pouvoir.couleur, 2.5, 0.25)
	if not Input.is_action_pressed(&"pouvoir"):
		var c := charge
		charge = -1.0
		_tirer_pouvoir(c)


## Un tir « Retour » rattrapé : on peut retirer tout de suite.
func rattraper_tir(couleur: Color) -> void:
	if faconnage.actif:
		return
	recharge_pouvoir = 0.0
	Effets.bouffee(get_parent(), global_position + Vector3.UP * 1.2, Color(couleur, 0.8), 8, 0.35, 0.3, 2.5, Vector3.ZERO, true)


## La première fois qu'une règle résonne avec le fruit : on l'annonce.
func _annoncer_affinite() -> void:
	if not pouvoir.affinite_active():
		return
	var cle := "affinite_" + pouvoir.element
	if not GameState.drapeaux.get(cle, false):
		GameState.drapeaux[cle] = true
		GameState.afficher_message("Affinité découverte ! Ton fruit résonne avec cette règle : +25 % de dégâts.")
		GameState.gagner_xp(15)
		Effets.onde(get_parent(), global_position + Vector3.UP, pouvoir.couleur, 5.0, 0.5)


# --- Déferlante (X) : toucher et encaisser remplit la jauge ---------------------------

func remplir_deferlante(montant: float) -> void:
	if not GameState.has_fruit or deferlante_active > 0.0:
		return
	var avant := deferlante
	deferlante = minf(deferlante + montant, 100.0)
	if avant < 100.0 and deferlante >= 100.0:
		GameState.afficher_message("Ton fruit déborde d'énergie : X pour lancer la Déferlante !")


## Pendant quelques secondes, le fruit déborde : tirs plus gros, plus forts, recharge deux fois plus courte.
func declencher_deferlante() -> void:
	if deferlante < 100.0 or mort or en_bateau or pouvoir == null:
		return
	deferlante = 0.0
	deferlante_active = DUREE_DEFERLANTE
	modele.jouer_action("Deferlante", 1.6)
	temps_action = 0.55
	recharge_pouvoir = 0.0
	Effets.explosion(get_parent(), global_position + Vector3.UP, pouvoir.couleur, 5.0)
	Effets.onde(get_parent(), global_position + Vector3.UP * 0.3, pouvoir.couleur, 9.0, 0.6)
	Sensations.secouer(0.9)
	Sensations.arret(self, 0.35, 0.2)
	Sons.jouer("explosion", global_position, -2.0)
	_frapper_autour(6.0, int(20 * GameState.bonus_combat()), true)
	GameState.afficher_message("DÉFERLANTE ! Tes tirs débordent d'énergie.")
	essence.rendre(essence.maximum())
	if essence.stade() >= 4:
		Eveil.repandre(self, DUREE_DEFERLANTE)


## Le fruit vient de changer de stade.
func fruit_evolue(stade: int) -> void:
	var nom: String = Essence.Evolutions.STADES[stade]
	GameState.afficher_message("%s ! %s : %s." % [nom, GameState.nom_fruit, Essence.Evolutions.CADEAUX[stade]])
	modele.jouer_action("Deferlante", 1.2)
	temps_action = 0.9
	Effets.explosion(get_parent(), global_position + Vector3.UP, pouvoir.couleur, 4.0 + stade)
	for i in 3:
		Effets.onde(get_parent(), global_position + Vector3.UP * (0.3 + 0.7 * i), pouvoir.couleur, 5.0 + 3.0 * i, 0.7 + 0.25 * i)
	Sensations.secouer(0.8)
	Sensations.arret(self, 0.3, 0.5)
	Sons.jouer("cloche_%d" % (stade + 2), global_position)
	GameState.gagner_xp(40 * stade)
	get_tree().call_group("jauges", "reveiller")


func _gerer_deferlante(delta: float) -> void:
	_aura_deferlante.visible = deferlante_active > 0.0
	if deferlante_active <= 0.0:
		return
	deferlante_active = maxf(deferlante_active - delta, 0.0)
	var m := _aura_deferlante.material_override as ShaderMaterial
	m.set_shader_parameter("couleur", pouvoir.couleur)
	m.set_shader_parameter("force", 0.9 * clampf(deferlante_active, 0.0, 1.0))


func _ajuster_camera(delta: float) -> void:
	_suivre_verrou(delta)
	# Un toit au-dessus de la tête ? On attend un court instant pour ne pas hésiter sur le pas de la porte.
	# Il en faut trois sur quatre tout autour : longer un mur sous l'avancée du toit ne compte pas.
	var tete := global_position + Vector3.UP * 1.6
	var couverts := 0
	for cote in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var requete := PhysicsRayQueryParameters3D.create(tete, tete + cote * 1.1 + Vector3.UP * 5.0)
		requete.exclude = [get_rid()]
		couverts += 0 if get_world_3d().direct_space_state.intersect_ray(requete).is_empty() else 1
	var toit := couverts >= 3
	_temps_toit = clampf(_temps_toit + (delta if toit else -delta), 0.0, 0.3)
	if _temps_toit >= 0.15 and toit:
		dedans = true
	elif _temps_toit <= 0.15 and not toit:
		dedans = false


var dedans := false
var _temps_toit := 0.0
var _recul := RECUL_DEHORS
var _distance_camera := 5.0
var _boule_camera := SphereShape3D.new()


## Place la caméra à chaque image : l'épaule d'abord, puis le recul. Chaque trajet s'arrête au premier
## obstacle, donc la vue reste toujours dans la même pièce que le pirate.
func _placer_camera(delta: float) -> void:
	Sensations.appliquer(camera, delta)
	var allure := clampf((Vector2(velocity.x, velocity.z).length() - VITESSE_MARCHE) / 5.0, 0.0, 1.0)
	var champ := CHAMP + (8.0 if dedans else 9.0 * allure) - (15.0 if faconnage.actif else 0.0)
	camera.fov = lerpf(camera.fov, champ, 1.0 - exp(-5.0 * delta))
	_recul = _recul.lerp(RECUL_DEDANS if dedans else RECUL_DEHORS, 1.0 - exp(-6.0 * delta))
	var base := pivot.global_basis
	var tete := pivot.global_position
	var vers_epaule := base.x * _recul.x + base.y * _recul.y
	var epaule := _trajet_libre(tete, vers_epaule) * Vector2(_recul.x, _recul.y)
	var depart := tete + base.x * epaule.x + base.y * epaule.y
	var libre := _trajet_libre(depart, base.z * _recul.z) * _recul.z
	# Un mur : on se rapproche tout de suite. Plus rien derrière : on recule doucement.
	_distance_camera = minf(libre, lerpf(_distance_camera, libre, 1.0 - exp(-5.0 * delta)))
	camera.position = Vector3(epaule.x, epaule.y, _distance_camera)
	# Collée au dos du pirate, la vue ne montrerait que sa nuque : on le cache.
	modele.visible = not camera.current or _distance_camera > (0.75 if modele.visible else 0.95)


## Part du trajet (0 à 1) que la caméra peut faire sans rien toucher. Les personnages ne la gênent pas.
func _trajet_libre(depart: Vector3, trajet: Vector3) -> float:
	var espace := get_world_3d().direct_space_state
	var requete := PhysicsShapeQueryParameters3D.new()
	requete.shape = _boule_camera
	requete.transform.origin = depart
	requete.motion = trajet
	var ignores: Array[RID] = [get_rid()]
	for essai in 4:
		requete.exclude = ignores
		var part := espace.cast_motion(requete)
		if part.is_empty() or part[1] >= 1.0:
			return 1.0
		requete.transform.origin = depart + trajet * part[1]
		var touche := espace.get_rest_info(requete)
		requete.transform.origin = depart
		if touche.is_empty() or not instance_from_id(touche["collider_id"]) is CharacterBody3D:
			return part[0]
		ignores.append(touche["rid"])
	return 1.0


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
		essence.noter("garder")
	vie = maxi(vie - degats, 0)
	remplir_deferlante(4.0)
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

func enregistrer_technique(fete := true) -> void:
	var regles := pouvoir.regles()
	if not pouvoir.affinite_active() and techniques.is_empty():
		GameState.afficher_message("Astuce : chaque fruit a une affinité cachée avec une règle. Essaie-les toutes !")
	for i in techniques.size():
		if Pouvoir.correspond(techniques[i]["regles"], regles):
			_choisir_technique(i)
			GameState.afficher_message("Tu connais déjà cette technique : %s." % techniques[i]["nom"])
			return
	if techniques.size() >= MAX_TECHNIQUES:
		# La moins pratiquée laisse sa place.
		var moins := 0
		for i in techniques.size():
			if int(techniques[i].get("maitrise", 0)) < int(techniques[moins].get("maitrise", 0)):
				moins = i
		var oubliee: Dictionary = techniques.pop_at(moins)
		GameState.afficher_message("Tu oublies « %s » pour faire de la place." % oubliee["nom"])
	techniques.append({"nom": pouvoir.nom_technique(), "regles": regles})
	_choisir_technique(techniques.size() - 1)
	GameState.afficher_message("Nouvelle version : %s ! (Tab ou la molette, main ouverte, pour en changer)" % techniques[-1]["nom"] if fete else "%s rejoint ta main." % techniques[-1]["nom"])
	if fete:
		modele.jouer_action("Cheer")
		temps_action = 0.8


## Un coup porté avec la technique active : elle devient peu à peu plus forte.
func progresser_technique(regles: Dictionary) -> void:
	if technique_active < 0 or technique_active >= techniques.size():
		return
	var t: Dictionary = techniques[technique_active]
	if int(regles.get("forme", -1)) != int(t["regles"].get("forme", 0)):
		return
	t["maitrise"] = int(t.get("maitrise", 0)) + 1
	if PALIERS_MAITRISE.has(t["maitrise"]):
		GameState.afficher_message("« %s » : maîtrise %d ! +5 %% de dégâts." % [t["nom"], niveau_maitrise(technique_active)])


func niveau_maitrise(index: int) -> int:
	var coups := int(techniques[index].get("maitrise", 0))
	return PALIERS_MAITRISE.filter(func(p): return coups >= p).size()


func technique_suivante() -> void:
	if techniques.is_empty():
		GameState.afficher_message("Aucune technique. Règle ton pouvoir (1 à 9), puis R pour l'enregistrer.")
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
	vol.poser()
	GameState.reposer(0)
	modele.jouer_action("Death_A")
	GameState.afficher_message("Tu es K.O.… Tu te réveilles %s." % _ou_se_reveiller())
	await get_tree().create_timer(2.5).timeout
	mort = false
	soigner()
	_se_reveiller()


## La grotte où se trouve le joueur (scripts/grotte.gd), ou null.
func _grotte() -> Node3D:
	return get_tree().get_first_node_in_group("sous_terre") as Node3D


## Le royaume où se trouve le joueur, s'il y en a un.
func _royaume() -> Node3D:
	for ile in get_tree().get_nodes_in_group("ile"):
		if ile.has_method("refuge") and ile.distance_a_la_cote(global_position) < 40.0:
			return ile
	return null


func _ou_se_reveiller() -> String:
	if _grotte():
		return "devant la grotte : quelqu'un t'a tiré dehors"
	var r := _royaume()
	return "là où l'on t'a porté : %s" % r.nom_du_refuge(global_position) if r else "sur la plage"


## Dans un royaume, au lieu habité le plus proche ; ailleurs, sur la plage de l'Île du Départ.
func _se_reveiller() -> void:
	velocity = Vector3.ZERO
	if _grotte():
		_grotte().quitter()
		return
	var r := _royaume()
	if r:
		global_position = r.refuge(global_position)
	else:
		global_position = point_de_reapparition
		GameState.joueur_reapparu.emit()


func _on_fruit_obtenu(nom: String) -> void:
	if pouvoir == null:
		pouvoir = Pouvoir.new()
	pouvoir.appliquer_fruit(nom)
	essence.energie = essence.maximum()
	modele.jouer_action("Cheer")
	temps_action = 1.5
	GameState.afficher_message("Tu as mangé le %s : il %s ! Clic gauche pour l'utiliser. Garde A enfoncée : il vient dans ta main, et tu le façonnes." % [nom, Pouvoir.Fruits.infos(nom)["effet"]])


## Nouveau fruit (acheté au palais) : l'élément change, les techniques sont renommées.
func changer_de_fruit(nom: String) -> void:
	pouvoir.appliquer_fruit(nom)
	var regles_actuelles := pouvoir.regles()
	for technique in techniques:
		pouvoir.appliquer_regles(technique["regles"])
		if not technique.get("baptisee", false):
			technique["nom"] = pouvoir.nom_technique()
	pouvoir.appliquer_regles(regles_actuelles)
	_choisir_technique(technique_active)
	essence.energie = essence.maximum()
	modele.jouer_action("Cheer")
	temps_action = 1.5
	GameState.afficher_message("Tu as mangé le %s : il %s !" % [nom, Pouvoir.Fruits.infos(nom)["effet"]])


func _tomber_a_l_eau() -> void:
	Sons.jouer("plouf", global_position)
	GameState.afficher_message("À bout de souffle ! Tu te réveilles %s." % _ou_se_reveiller())
	garde = garde_max() * 0.5
	_se_reveiller()


# --- Sauvegarde -------------------------------------------------------------

func donnees_sauvegarde() -> Dictionary:
	# En mer, on reprendra sur la plage (la barque revient au port).
	var lieu := point_de_reapparition if en_bateau or mort else global_position
	if _grotte():
		lieu = _grotte().seuil
	var donnees := {
		"position": [lieu.x, lieu.y + 0.3, lieu.z],
		"vie": vie,
	}
	if pouvoir:
		donnees["pouvoir"] = pouvoir.regles()
		donnees["deferlante"] = deferlante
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
		deferlante = float(donnees.get("deferlante", 0.0))
		var active := int(donnees.get("technique_active", -1))
		_choisir_technique(active if active < techniques.size() else -1)


# --- Bateau ----------------------------------------------------------------

func embarquer(pont: Node3D) -> void:
	vol.poser()
	nage = false
	_montrer_arme(true)
	corps.position.y = 0.0
	en_bateau = true
	velocity = Vector3.ZERO
	$Collision.disabled = true
	cible_interaction = null
	GameState.invite_change.emit("")
	reparent(pont, false)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	corps.rotation = Vector3.ZERO
	modele.visible = true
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


func _creer_aura(rayon: float) -> MeshInstance3D:
	var aura := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = rayon
	sphere.height = rayon * 2.0
	aura.mesh = sphere
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://scripts/aura.gdshader")
	matiere.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	matiere.set_shader_parameter("force", 1.6)
	aura.material_override = matiere
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura.position.y = 1.0
	aura.visible = false
	add_child(aura)
	return aura


func _defense_tenue() -> bool:
	return pouvoir != null and GameState.has_fruit and not faconnage.actif and pouvoir.defense in ["bouclier", "soin", "renvoi", "aura"]


func _gerer_garde(delta: float) -> void:
	esquive = maxf(esquive - delta, 0.0)
	brume = maxf(brume - delta, 0.0)
	contre = maxf(contre - delta, 0.0)
	temps_combo = maxf(temps_combo - delta, 0.0)
	if voile > 0.0:
		voile -= delta
		if voile <= 0.0:
			modele.teindre(couleur_du_torse())
	var veut := Input.is_action_pressed(&"defendre") and _defense_tenue() and not mort and not nage \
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
	elif not nage:
		garde = minf(garde + 18.0 * delta, garde_max())
	_bouclier.visible = en_garde
	if en_garde:
		(_bouclier.material_override as ShaderMaterial).set_shader_parameter("couleur", pouvoir.couleur)
	GameState.garde_change.emit(garde, garde_max())


## Roulade (Ctrl ou V), pour tout le monde, même sans fruit : un bond rapide pendant lequel
## rien ne te touche. Coûte 20 de garde.
func roulade() -> void:
	if mort or en_bateau or nage or GameState.en_dialogue or esquive > 0.0 or garde < 20.0 or not is_on_floor():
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
	if nage:
		return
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
			if cible.has_method("choc") and rayon > 2.0:
				montant = cible.choc(montant)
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
	if nage:
		return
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
		modele.jouer_action("Sabre_%d" % (numero + 1), 1.0, 0.03)
		if numero == 2:
			# Le troisième coup est circulaire : tout le corps fait un tour.
			if _tour:
				_tour.kill()
			modele.rotation.y = 0.0
			_tour = create_tween()
			_tour.tween_property(modele, "rotation:y", TAU, 0.4).set_delay(0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_tour.tween_callback(func(): modele.rotation.y = 0.0)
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
