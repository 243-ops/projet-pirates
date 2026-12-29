extends Node3D
## Le navire des bandits : il patrouille en cercle, repère le bateau du joueur,
## tourne autour de lui et le bombarde. Il rapporte des pièces d'or une fois coulé.
## Avec un « drapeau_coule », il ne revient plus jamais (sauvegardé) ; sans drapeau,
## c'est un pillard ordinaire (voir scenes/bateaux/flotte_bandits.gd).

signal coule(navire: Node3D)

const Navigation = preload("res://scripts/navigation.gd")
const Boulet = preload("res://scripts/boulet.gd")
const Mer = preload("res://scripts/mer.gd")
const Embruns = preload("res://scripts/embruns.gd")
const Navire = preload("res://scripts/navire.gd")
const BarreDeVie3D = preload("res://scripts/barre_de_vie_3d.gd")

enum Etat { PATROUILLE, CHASSE, NAUFRAGE }

@export var nom_navire := "La Murène Noire"
## Modèle construit par scripts/navire.gd : murene, pillard, corsaire, fantome.
@export var type_navire := "murene"
@export var vie_max := 150
@export var vitesse_patrouille := 5.0
## Moins rapide que la barque (12) : on peut toujours s'enfuir.
@export var vitesse_chasse := 8.0
@export var vitesse_rotation := 0.7
@export var distance_reperage := 75.0
@export var distance_abandon := 120.0
## Distance à laquelle il aime tourner autour de sa cible.
@export var distance_ideale := 26.0
@export var portee_tir := 50.0
@export var delai_tir := 3.0
@export var force_canon := 30.0
@export var degats := 12
@export var recompense_or := 150
@export var rayon_patrouille := 75.0
@export var rayon_coque := 4.5
@export var drapeau_coule := "navire_bandit_coule"

var vie := 0
var etat := Etat.PATROUILLE
var vitesse := 0.0
var recharge := 2.0
var temps := 0.0
var centre_patrouille := Vector3.ZERO
var angle_patrouille := 0.0
var cote_de_rotation := 1.0
var barre: Node3D
var embruns: Node3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	vie = vie_max
	add_to_group("navire")
	centre_patrouille = global_position
	global_position = centre_patrouille + Vector3(rayon_patrouille, 0, 0)
	add_child(Navire.construire(type_navire))
	embruns = Embruns.new()
	add_child(embruns)
	barre = BarreDeVie3D.new()
	barre.largeur = 3.0
	barre.position.y = 14.6
	add_child(barre)
	var etiquette := Label3D.new()
	etiquette.text = nom_navire
	etiquette.font_size = 48
	etiquette.outline_size = 12
	etiquette.modulate = Color(1.0, 0.6, 0.5)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.position.y = 15.4
	add_child(etiquette)
	if drapeau_coule != "":
		if GameState.drapeaux.get(drapeau_coule, false):
			queue_free()
		GameState.partie_chargee.connect(func():
			if GameState.drapeaux.get(drapeau_coule, false):
				queue_free())


func est_ennemi() -> bool:
	return etat != Etat.NAUFRAGE


func velocite() -> Vector3:
	return _avant() * vitesse


func _avant() -> Vector3:
	var avant := -global_basis.z
	avant.y = 0.0
	return avant.normalized()


func _physics_process(delta: float) -> void:
	temps += delta
	if etat == Etat.NAUFRAGE:
		return
	Mer.flotter(self, 13.0, 5.0, delta)
	embruns.regler(vitesse / 8.0, 14.0)
	recharge = maxf(recharge - delta, 0.0)

	var cible := _chercher_barque()
	if cible:
		if etat != Etat.CHASSE:
			etat = Etat.CHASSE
			cote_de_rotation = 1.0 if randf() < 0.5 else -1.0
			if not GameState.drapeaux.get("navire_bandit_vu", false):
				GameState.drapeaux["navire_bandit_vu"] = true
				GameState.afficher_message("%s t'attaque ! Clic gauche pour tirer au canon." % nom_navire)
	else:
		etat = Etat.PATROUILLE

	var direction_voulue: Vector3
	var vitesse_voulue: float
	if etat == Etat.CHASSE:
		var vers: Vector3 = cible.global_position - global_position
		vers.y = 0.0
		var distance := vers.length()
		var tangente := vers.normalized().cross(Vector3.UP) * cote_de_rotation
		# Loin : il fonce sur la barque. Près : il tourne autour, flanc vers elle.
		var poids := clampf((distance - distance_ideale) / 15.0, -0.6, 1.0)
		direction_voulue = (vers.normalized() * poids + tangente * (1.0 - absf(poids))).normalized()
		vitesse_voulue = vitesse_chasse
		if distance < portee_tir and recharge <= 0.0:
			_tirer(cible, distance)
	else:
		angle_patrouille += vitesse_patrouille / rayon_patrouille * delta
		var point := centre_patrouille + Vector3(cos(angle_patrouille), 0, sin(angle_patrouille)) * rayon_patrouille
		direction_voulue = point - global_position
		direction_voulue.y = 0.0
		direction_voulue = direction_voulue.normalized()
		vitesse_voulue = vitesse_patrouille

	_naviguer(direction_voulue, vitesse_voulue, delta)


func _chercher_barque() -> Node3D:
	for navire in get_tree().get_nodes_in_group("navire"):
		if navire == self or not "pilote" in navire or navire.pilote == null:
			continue
		var distance := global_position.distance_to(navire.global_position)
		if distance < distance_reperage or (etat == Etat.CHASSE and distance < distance_abandon):
			return navire
	return null


func _naviguer(direction: Vector3, vitesse_voulue: float, delta: float) -> void:
	if direction.length() < 0.01:
		return
	var angle_voulu := atan2(-direction.x, -direction.z)
	rotation.y = rotate_toward(rotation.y, angle_voulu, vitesse_rotation * delta)
	vitesse = move_toward(vitesse, vitesse_voulue, 3.0 * delta)
	var suivante := global_position + _avant() * vitesse * delta
	if Navigation.position_bloquee(get_tree(), suivante, 6.0):
		# Une île devant : on ralentit et on vire de bord.
		vitesse = 0.0
		rotation.y += vitesse_rotation * delta * 2.0
		cote_de_rotation = -cote_de_rotation if randf() < 0.01 else cote_de_rotation
	else:
		global_position.x = suivante.x
		global_position.z = suivante.z


func _tirer(cible: Node3D, distance: float) -> void:
	recharge = delai_tir + randf_range(-0.5, 0.5)
	# On vise là où la barque sera quand le boulet arrivera (à peu près).
	var duree_vol := distance / (force_canon * 0.95)
	var visee: Vector3 = cible.global_position + cible.velocite() * duree_vol
	var vers := visee - global_position
	vers.y = 0.0
	var direction := vers.normalized().rotated(Vector3.UP, deg_to_rad(randf_range(-3.0, 3.0)))
	var hausse := Navigation.angle_de_tir(vers.length(), force_canon)
	var axe := direction.cross(Vector3.UP).normalized()
	var depart := global_position + Vector3.UP * 2.2 + direction * 3.0
	Boulet.tirer(get_parent(), depart, direction.rotated(axe, hausse), force_canon, self, degats)


func subir_degats(degats_recus: int, _origine: Vector3) -> void:
	if etat == Etat.NAUFRAGE:
		return
	vie = maxi(vie - degats_recus, 0)
	barre.regler(vie, vie_max)
	if vie <= 0:
		_couler()


func _couler() -> void:
	etat = Etat.NAUFRAGE
	remove_from_group("navire")
	barre.hide()
	if drapeau_coule != "":
		GameState.drapeaux[drapeau_coule] = true
	coule.emit(self)
	GameState.gagner_xp(25)
	GameState.gagner_xp_equipage(1)
	GameState.gagner_competence("navigation", 6)
	GameState.ajouter_or(recompense_or)
	GameState.afficher_message("%s coule ! +%d pièces d'or." % [nom_navire, recompense_or])
	Sons.jouer("explosion", global_position)
	var naufrage := create_tween()
	naufrage.set_parallel()
	naufrage.tween_property(self, "rotation:z", 0.7, 4.0)
	naufrage.tween_property(self, "position:y", -9.0, 5.0).set_ease(Tween.EASE_IN)
	naufrage.chain().tween_callback(queue_free)
	if drapeau_coule != "":
		GameState.sauvegarder(true)
