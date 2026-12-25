extends StaticBody3D
## Un cristal d'épreuve (voir epreuve.gd) : il s'allume si le tir respecte sa condition.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Effets = preload("res://scripts/effets.gd")

var condition := {}
var epreuve: Node3D
var eveille := false
var allume := false
var _matiere := StandardMaterial3D.new()
var _texte := Label3D.new()
var _prisme := MeshInstance3D.new()
var _temps := randf() * 5.0


func _ready() -> void:
	var socle := MeshInstance3D.new()
	var tambour := CylinderMesh.new()
	tambour.top_radius = 0.45
	tambour.bottom_radius = 0.6
	tambour.height = 1.2
	tambour.radial_segments = 6
	tambour.material = load("res://assets/materiaux/roche.tres")
	socle.mesh = tambour
	socle.position.y = 0.4
	add_child(socle)
	# Deux pyramides collées par la base.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.42
	cone.height = 0.8
	cone.radial_segments = 5
	cone.rings = 1
	_matiere.roughness = 0.1
	_matiere.emission_enabled = true
	cone.material = _matiere
	_prisme.mesh = cone
	_prisme.position.y = 2.0
	add_child(_prisme)
	var bas := MeshInstance3D.new()
	bas.mesh = cone
	bas.rotation.x = PI
	bas.position.y = -0.8
	_prisme.add_child(bas)
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.6
	capsule.height = 2.6
	forme.shape = capsule
	forme.position.y = 1.4
	add_child(forme)
	_texte.text = Pouvoir.texte_condition(condition)
	_texte.position.y = 3.1
	_texte.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_texte.font = preload("res://assets/polices/texte.ttf")
	_texte.font_size = 56
	_texte.outline_size = 14
	_texte.pixel_size = 0.006
	_texte.visibility_range_end = 30.0
	add_child(_texte)
	regler(eveille, allume)


func _process(delta: float) -> void:
	_temps += delta
	_prisme.rotation.y = _temps * (1.6 if eveille else 0.3)
	_prisme.position.y = 2.0 + sin(_temps * 1.7) * 0.08


func regler(est_eveille: bool, est_allume: bool) -> void:
	eveille = est_eveille
	allume = est_allume
	var c := Color(1.0, 0.78, 0.3) if allume else (Color(0.3, 0.75, 1.0) if eveille else Color(0.3, 0.38, 0.45))
	_matiere.albedo_color = c
	_matiere.emission = c
	_matiere.emission_energy_multiplier = 2.2 if allume else (1.2 if eveille else 0.1)
	_texte.visible = eveille and not allume
	if eveille and not allume:
		add_to_group("cible_pouvoir")
	elif is_in_group("cible_pouvoir"):
		remove_from_group("cible_pouvoir")


func subir_attaque(attaque: Dictionary) -> void:
	if not eveille or allume:
		return
	if not Pouvoir.correspond(attaque.get("regles", {}), condition):
		GameState.afficher_message("Le cristal reste froid : il attend « %s »." % Pouvoir.texte_condition(condition))
		return
	regler(true, true)
	Effets.eclat(get_parent(), global_position + Vector3.UP * 2.0, Color(1.0, 0.8, 0.35), 20, 5.0)
	Sons.jouer("pieces", global_position)
	epreuve.cristal_allume()


## Une arme ne lui fait rien.
func subir_degats(_montant: int, _origine: Vector3) -> void:
	if eveille and not allume:
		GameState.afficher_message("L'arme glisse sur le cristal : il faut ton pouvoir.")
