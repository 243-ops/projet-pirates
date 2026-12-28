extends Node3D
## Le feu du Mont Veilleur : éteint au début, le joueur l'allume (mission « fanal_rallume »).
## Une fois allumé (drapeau « fanal_orvelane »), il se voit de toute la mer.

const Effets := preload("res://scripts/effets.gd")
const FOYER := Vector3(0, 19.6, 0)

@export var distance_interaction := 3.2

var allume := false


func _ready() -> void:
	add_to_group("interactif")
	GameState.partie_chargee.connect(_relire)
	_relire()


func _relire() -> void:
	if GameState.drapeaux.get("fanal_orvelane", false) and not allume:
		_allumer()


func _peut_allumer() -> bool:
	return not allume and GameState.etat_mission("fanal_rallume") == GameState.MISSION_EN_COURS


func texte_invite() -> String:
	if allume:
		return "E : écouter le feu"
	return "E : allumer le fanal" if _peut_allumer() else "E : examiner la porte"


func interagir(_joueur: Node3D) -> void:
	if allume:
		GameState.afficher_message("Le grand feu gronde doucement. On doit le voir depuis le Récif des Mouettes.")
	elif not _peut_allumer():
		GameState.afficher_message("Un foyer froid, plein de cendres. Solène, la veilleuse, saura quoi faire.")
	else:
		GameState.drapeaux["fanal_orvelane"] = true
		_allumer()
		Effets.explosion(get_parent(), global_position + FOYER, Color(1.0, 0.6, 0.2), 3.0)
		Sons.jouer("explosion", global_position + FOYER)
		GameState.afficher_message("Le fanal s'embrase ! Sa lumière court sur la mer.")
		GameState.ajouter_compteur("fanal_rallume")
		GameState.sauvegarder(true)


func _allumer() -> void:
	allume = true
	var feu := CPUParticles3D.new()
	feu.name = "Flamme"
	feu.amount = 70
	feu.lifetime = 1.3
	feu.preprocess = 1.3
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * 3.0
	carre.material = Effets.matiere_particule(true)
	feu.mesh = carre
	feu.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	feu.emission_sphere_radius = 1.4
	feu.direction = Vector3.UP
	feu.spread = 14.0
	feu.gravity = Vector3(0.4, 4.0, 0)
	feu.initial_velocity_min = 1.5
	feu.initial_velocity_max = 4.0
	var vie := Curve.new()
	vie.add_point(Vector2(0, 0.7))
	vie.add_point(Vector2(0.25, 1.0))
	vie.add_point(Vector2(1, 0.0))
	feu.scale_amount_curve = vie
	var teintes := Gradient.new()
	teintes.set_color(0, Color(1.0, 0.78, 0.35, 0.9))
	teintes.set_color(1, Color(0.95, 0.2, 0.04, 0.0))
	feu.color_ramp = teintes
	feu.position = FOYER
	feu.extra_cull_margin = 60.0
	add_child(feu)
	var lueur := OmniLight3D.new()
	lueur.light_color = Color(1.0, 0.6, 0.28)
	lueur.light_energy = 9.0
	lueur.omni_range = 55.0
	lueur.position = FOYER + Vector3.UP * 1.5
	add_child(lueur)
	# Halo visible de très loin, la nuit comme le jour.
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var plan := QuadMesh.new()
	plan.size = Vector2.ONE * 34.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_fog = true
	var rond := GradientTexture2D.new()
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(1.0, 0.5)
	rond.gradient = Gradient.new()
	# Additif : c'est la couleur qui s'éteint vers le bord, en douceur.
	rond.gradient.set_color(0, Color(0.6, 0.36, 0.14))
	rond.gradient.set_color(1, Color(0, 0, 0))
	for palier in [[0.12, 0.34], [0.3, 0.13], [0.55, 0.035], [0.8, 0.006]]:
		rond.gradient.add_point(palier[0], Color(palier[1], palier[1] * 0.52, palier[1] * 0.18))
	m.albedo_texture = rond
	plan.material = m
	halo.mesh = plan
	halo.position = FOYER + Vector3.UP * 1.5
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
