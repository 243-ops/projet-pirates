extends CharacterBody3D
## Un bandit simple : il repère le joueur, lui court après et frappe à la hache.
## S'il perd le joueur de vue, il rentre à son point de départ.
## Il contourne murs et rochers grâce aux chemins de scripts/chemins.gd.

signal vaincu(bandit: Node3D)

const Effets = preload("res://scripts/effets.gd")
const Sensations = preload("res://scripts/sensations.gd")
const Balle = preload("res://scripts/balle_ennemie.gd")
const DOSSIER_ARMES := "res://assets/quaternius/pirate-kit/"
const PieceOr = preload("res://scripts/piece_or.gd")

const DELAI_ROUTE := 0.35

## Sa façon de se battre :
## « bretteur » frappe vite de près ; « brute » (grande hache) frappe lentement tout autour et
## ne se laisse pas interrompre ; « tireur » (pistolet) garde ses distances.
@export_enum("bretteur", "brute", "tireur") var role := "bretteur"
## Autre apparence (une scène de personnage), vide = bandit.
@export var apparence: PackedScene
## Peuple du bandit (voir scripts/peuples.gd), vide = Alizéen ; « noye » = marin noyé (Cimetière des Coques).
@export var peuple := ""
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

## Temps entre l'avertissement (zone rouge) et le coup.
var preparation := 0.5
## Vrai : un coup reçu n'interrompt pas son attaque (brutes, chefs).
var stable := false
## Change à chaque attaque ou interruption : une vieille attaque sait qu'elle est annulée.
var _attaque := 0
var _zone: Node3D
var lenteur := 0.0
var brulure := 0.0
var immobile := 0.0
var poison := 0.0
var fragilite := 0.0
var aveugle := 0.0
## États qui réagissent entre eux (voir _reaction).
var gele := 0.0
var mouille := 0.0
var _attente_reaction := 0.0
var _feu_accumule := 0.0
var _poison_accumule := 0.0

var vie := 0
var mort := false
## Chemises des bandits : tons sourds et salis, tirés au sort.
const CHEMISES := [Color(0.30, 0.10, 0.08), Color(0.20, 0.19, 0.18), Color(0.34, 0.27, 0.17), Color(0.12, 0.17, 0.24), Color(0.19, 0.22, 0.12)]
var en_chasse := false
var recharge := 0.0
var temps_action := 0.0
var point_de_depart := Vector3.ZERO
var gravite: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var maillage_barre: QuadMesh
## Route à suivre (points au sol), point visé, et temps avant de la recalculer.
var _route := PackedVector3Array()
var _etape := 0
var _attente_route := randf() * DELAI_ROUTE
var _vue_libre := false

@onready var corps: Node3D = $Corps
@onready var modele = $Corps/Modele


func _ready() -> void:
	add_to_group("ennemi")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	modele.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if apparence:
		modele.changer_apparence(apparence)
	else:
		modele.teindre(CHEMISES[absi(str(get_path()).hash()) % CHEMISES.size()])
	if peuple == "noye":
		preload("res://scripts/apparence.gd").noyer(modele, str(get_path()).hash())
	elif not apparence and peuple != "":
		preload("res://scripts/apparence.gd").peupler(modele, peuple, str(get_path()).hash())
	_appliquer_role()
	if modele.vivant:
		modele.vivant.mobile = true
	vie = vie_max
	point_de_depart = global_position
	_creer_barre_de_vie()


func _appliquer_role() -> void:
	match role:
		"brute":
			vie_max = int(vie_max * 1.7)
			degats = int(degats * 1.7)
			vitesse *= 0.75
			distance_attaque = 2.4
			delai_attaque = 2.4
			preparation = 0.95
			stable = true
			corps.scale = Vector3.ONE * 1.25
			modele.tenir(load(DOSSIER_ARMES + "Weapon_DoubleAxe.gltf"), 1.2)
		"tireur":
			vie_max = int(vie_max * 0.75)
			distance_attaque = 13.0
			distance_detection = maxf(distance_detection, 24.0)
			delai_attaque = 2.6
			preparation = 0.75
			modele.tenir(load(DOSSIER_ARMES + "Weapon_Pistol.gltf"), 0.45)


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
	_attente_route -= delta
	if joueur:
		var vers: Vector3 = joueur.global_position - global_position
		vers.y = 0.0
		if _attente_route <= 0.0:
			_vue_libre = _voit(joueur)
		if vers.length() <= distance_attaque and _vue_libre:
			if _attente_route <= 0.0:
				_attente_route = DELAI_ROUTE
			_tourner_vers(vers, 12.0 * delta)
			if role == "tireur" and vers.length() < 6.0 and temps_action <= 0.0:
				direction = -vers.normalized()  # il recule pour garder ses distances
			if recharge <= 0.0 and temps_action <= 0.0:
				_attaquer(joueur)
		else:
			direction = _cap(joueur.global_position)
	else:
		var retour := point_de_depart - global_position
		retour.y = 0.0
		if retour.length() > 1.0:
			direction = _cap(point_de_depart)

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
	# Les bandits ne se marchent pas dessus.
	for autre in get_tree().get_nodes_in_group("ennemi"):
		if autre != self and autre is CharacterBody3D:
			var ecart: Vector3 = global_position - autre.global_position
			ecart.y = 0.0
			if ecart.length() < 1.3 and ecart.length() > 0.01:
				velocity += ecart.normalized() * (1.3 - ecart.length()) * 3.0
	move_and_slide()
	_animer(direction)


## Direction (à plat) à prendre pour aller à « but » en contournant les obstacles.
func _cap(but: Vector3) -> Vector3:
	if _attente_route <= 0.0:
		_attente_route = DELAI_ROUTE
		_etape = 1
		_route = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, but, true)
		# Île pas encore prête : le point le plus proche est sur une autre île.
		if not _route.is_empty() and _plan(_route[0] - global_position).length() > 3.0:
			_route.clear()
	while _etape < _route.size() and _plan(_route[_etape] - global_position).length() < 0.35:
		_etape += 1
	# Pas de route, ou route finie : tout droit.
	var vise := _route[_etape] if _etape < _route.size() else but
	return _plan(vise - global_position).normalized()


static func _plan(d: Vector3) -> Vector3:
	return Vector3(d.x, 0.0, d.z)


## Faux si un mur ou un rocher le sépare du joueur (les personnages ne comptent pas).
func _voit(joueur: Node3D) -> bool:
	var haut := Vector3.UP * 1.2
	var rayon := PhysicsRayQueryParameters3D.create(global_position + haut, joueur.global_position + haut)
	rayon.exclude = [get_rid()]
	var touche := get_world_3d().direct_space_state.intersect_ray(rayon)
	return touche.is_empty() or touche["collider"] is CharacterBody3D


func _chercher_joueur():
	var joueur = get_tree().get_first_node_in_group("joueur")
	if joueur == null or joueur.mort or joueur.en_bateau or aveugle > 0.0 or joueur.est_cache():
		en_chasse = false
		return null
	var distance := global_position.distance_to(joueur.global_position)
	if distance < distance_detection:
		en_chasse = true
		if modele.vivant:
			modele.vivant.regarder(joueur)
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
		modele.jouer("Idle_Sword" if en_chasse else "Idle", 1.0, 0.3)


func _attaquer(joueur: Node3D) -> void:
	_attaque += 1
	var numero := _attaque
	recharge = delai_attaque
	temps_action = preparation + 0.45
	if role == "tireur":
		await _tirer(joueur, numero)
		return
	var portee := 2.9 if role == "brute" else distance_attaque + 0.4
	# L'avertissement : une zone rouge se remplit, le coup part quand elle est pleine.
	var centre := global_position if role == "brute" else global_position - corps.global_basis.z.normalized() * 1.1
	var rayon := portee if role == "brute" else 1.5
	_zone = Sensations.zone(get_parent(), centre, rayon, preparation)
	modele.jouer("Hache_Arme" if role == "brute" else "Sabre_Arme", 1.0, 0.25)
	if not await _attendre(maxf(preparation - 0.22, 0.05), numero):
		return
	modele.jouer_action("Hache_Haute" if role == "brute" else "Sabre_1", 0.65 if role == "brute" else 0.6, 0.08)
	Sons.jouer("hache", global_position, -4.0)
	if not await _attendre(0.22, numero):
		return
	Effets.taillade(corps, Color(1.0, 0.5, 0.35), 1.0, rayon, role == "brute")
	if role == "brute":
		Effets.onde(get_parent(), global_position + Vector3.UP * 0.2, Color(1.0, 0.6, 0.3), portee)
		Effets.poussiere(get_parent(), global_position, 12, 0.7)
		Sensations.secouer_depuis(self, global_position, 0.45, 18.0)
	if is_instance_valid(joueur) and _a_plat(joueur.global_position - centre) <= rayon + 0.3 \
			and absf(joueur.global_position.y - global_position.y) < 2.0:
		joueur.subir_degats(degats, global_position)


## Le tireur vise (il brille), puis tire là où le joueur se trouvait.
func _tirer(joueur: Node3D, numero: int) -> void:
	modele.jouer("Idle_Gun_Pointing")
	var tete := global_position + Vector3.UP * 2.1
	Sensations.chiffre(get_parent(), tete, "!", Color(1.0, 0.35, 0.2), true)
	if not await _attendre(preparation, numero) or not is_instance_valid(joueur):
		return
	var depart := global_position + Vector3.UP * 1.35 - corps.global_basis.z.normalized() * 0.7
	var vers: Vector3 = joueur.global_position + Vector3.UP - depart
	modele.jouer_action("Gun_Shoot", 1.2)
	Sons.jouer("canon", global_position, -14.0)
	Effets.bouffee(get_parent(), depart, Color(0.9, 0.88, 0.85, 0.6), 6, 0.4, 0.7, 2.0, Vector3.UP * 0.6)
	Balle.tirer(get_parent(), depart, vers, 17.0, self, degats)


## Attend, puis dit si cette attaque est toujours d'actualité (ni mort, ni interrompu).
func _attendre(duree: float, numero: int) -> bool:
	await get_tree().create_timer(duree, false).timeout
	return not mort and numero == _attaque


static func _a_plat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Annule l'attaque en préparation (coup reçu, mort).
func _interrompre() -> void:
	_attaque += 1
	if is_instance_valid(_zone):
		_zone.queue_free()


## Un coup de pouvoir : armure, perforation et effets du fruit (voir scripts/fruits.gd).
func subir_attaque(attaque: Dictionary) -> void:
	var montant: int = attaque["degats"]
	var effets: Array = attaque.get("effets", [])
	if armure > 0.0:
		if attaque.get("perforant", false):
			GameState.afficher_message("Perforé ! L'armure ne sert à rien.")
		else:
			montant = int(montant * (1.0 - armure))
	if fragilite > 0.0:
		montant = int(montant * 1.35)
	var origine: Vector3 = attaque["origine"]
	if not attaque.get("leger", false):
		montant = _reaction(attaque, montant)
	if attaque.get("element", "") == "eau":
		mouille = 5.0
	for effet in effets:
		match effet:
			"lenteur": lenteur = 3.0
			"brulure": brulure = 3.0
			"immobile": immobile = 1.2
			"gel":
				immobile = 1.8
				gele = 2.5
				lenteur = 4.0
			"poison": poison = 6.0
			"fragilite": fragilite = 5.0
			"aveugle":
				aveugle = 3.0
				en_chasse = false
			"recul":
				var pousse := global_position - origine
				pousse.y = 0.0
				velocity += pousse.normalized() * 12.0 + Vector3.UP * 3.0
			"attire":
				var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
				if joueur:
					var vers := joueur.global_position - global_position
					vers.y = 0.0
					velocity += vers.normalized() * minf(vers.length() * 2.0, 14.0)
			"vol_vie":
				var soigne := get_tree().get_first_node_in_group("joueur")
				if soigne:
					soigne.soigner_de(maxi(1, montant / 4))
	subir_degats(montant, origine)


## Réactions : un état déjà présent + le bon coup = un effet bonus.
func _reaction(attaque: Dictionary, montant: int) -> int:
	if _attente_reaction > 0.0 or mort:
		return montant
	var effets: Array = attaque.get("effets", [])
	if gele > 0.0 and (attaque.get("perforant", false) or attaque.get("explosif", false)):
		return choc(montant)
	if poison > 0.0 and (effets.has("brulure") or attaque.get("explosif", false)):
		poison = 0.0
		_annoncer_reaction("Déflagration !", Color(0.7, 1.0, 0.3))
		Effets.explosion(get_parent(), global_position + Vector3.UP, Color(0.7, 0.9, 0.25), 3.5)
		for autre in get_tree().get_nodes_in_group("ennemi"):
			if autre != self and autre.has_method("subir_degats") and autre.global_position.distance_to(global_position) < 3.5:
				autre.subir_degats(montant / 2, global_position)
		return int(montant * 1.4)
	if (mouille > 0.0 or global_position.y < 0.7) and effets.has("foudre"):
		mouille = 0.0
		immobile = maxf(immobile, 1.2)
		_annoncer_reaction("Électrocution !", Color(1.0, 0.95, 0.4))
		return int(montant * 1.5)
	if brulure > 0.0 and attaque.get("element", "") in ["eau", "glace"]:
		brulure = 0.0
		aveugle = 2.0
		_annoncer_reaction("Vapeur !", Color(0.9, 0.95, 1.0))
		Effets.bouffee(get_parent(), global_position + Vector3.UP, Color(1, 1, 1, 0.6), 14, 1.4, 1.2, 1.5, Vector3.UP)
		return int(montant * 1.2)
	return montant


## Un choc (3e coup d'arme, tir perforant, explosion) brise un ennemi gelé.
func choc(montant: int) -> int:
	if gele <= 0.0 or _attente_reaction > 0.0:
		return montant
	gele = 0.0
	immobile = 0.0
	_annoncer_reaction("Brisé !", Color(0.7, 0.95, 1.0))
	Effets.eclat(get_parent(), global_position + Vector3.UP, Color(0.7, 0.95, 1.0), 26, 7.0)
	return int(montant * 1.8)


func _annoncer_reaction(texte: String, couleur_texte: Color) -> void:
	_attente_reaction = 2.5
	Sensations.chiffre(get_parent(), global_position + Vector3.UP * 2.8, texte, couleur_texte, true)
	Sons.jouer("impact", global_position)
	Sensations.secouer(0.4)


func _effets_elements(delta: float) -> void:
	gele = maxf(gele - delta, 0.0)
	mouille = maxf(mouille - delta, 0.0)
	_attente_reaction = maxf(_attente_reaction - delta, 0.0)
	lenteur = maxf(lenteur - delta, 0.0)
	immobile = maxf(immobile - delta, 0.0)
	fragilite = maxf(fragilite - delta, 0.0)
	aveugle = maxf(aveugle - delta, 0.0)
	if poison > 0.0 and not mort:
		poison -= delta
		_poison_accumule += 2.5 * delta
		if _poison_accumule >= 1.0:
			var dose := int(_poison_accumule)
			_poison_accumule -= dose
			vie = maxi(vie - dose, 0)
			Sensations.chiffre(get_parent(), global_position + Vector3.UP * 1.8, str(dose), Color(0.6, 0.95, 0.35))
			_mettre_a_jour_barre()
			if vie <= 0:
				_mourir()
	if brulure > 0.0 and not mort:
		brulure -= delta
		_feu_accumule += 4.0 * delta
		if _feu_accumule >= 1.0:
			var feu := int(_feu_accumule)
			_feu_accumule -= feu
			vie = maxi(vie - feu, 0)
			Sensations.chiffre(get_parent(), global_position + Vector3.UP * 1.8, str(feu), Color(1.0, 0.55, 0.2))
			_mettre_a_jour_barre()
			if vie <= 0:
				_mourir()


func subir_degats(degats_recus: int, origine: Vector3) -> void:
	if mort:
		return
	vie = maxi(vie - degats_recus, 0)
	en_chasse = true
	var fort := degats_recus >= 30
	Sensations.chiffre(get_parent(), global_position + Vector3.UP * 2.0, str(degats_recus),
		Color(1.0, 0.82, 0.3) if fort else Color.WHITE, fort)
	Effets.eclat(get_parent(), global_position + Vector3.UP * 1.1, Color(1.0, 0.85, 0.6), 8, 4.0)
	modele.eclairer()
	_mettre_a_jour_barre()
	var recul := global_position - origine
	recul.y = 0.0
	velocity += recul.normalized() * (1.5 if stable else 5.0)
	if vie <= 0:
		_mourir()
	elif not stable:
		_interrompre()
		modele.jouer_action(["Hit_A", "Hit_B"].pick_random(), 1.4)
		temps_action = 0.4


func _mourir() -> void:
	mort = true
	_interrompre()
	remove_from_group("ennemi")
	velocity = Vector3.ZERO
	$Collision.set_deferred("disabled", true)
	$BarreDeVie.hide()
	modele.jouer_action("Death_A")
	vaincu.emit(self)
	GameState.gagner_xp(10 if vie_max < 100 else 30)
	GameState.gagner_competence("combat", 3 if vie_max < 100 else 8)
	# Les bandits portent du cuir : de quoi coudre des tenues.
	GameState.ajouter_materiau("cuir", 1 if vie_max < 100 else 3)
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
	fond.position.y = 2.5 * corps.scale.y
	fond.visibility_range_end = 40.0
	add_child(fond)
	var barre := MeshInstance3D.new()
	maillage_barre = QuadMesh.new()
	barre.mesh = maillage_barre
	barre.material_override = _matiere_barre(Color(0.9, 0.15, 0.1), 1)
	barre.visibility_range_end = 40.0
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
