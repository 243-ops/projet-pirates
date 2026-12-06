extends Node3D
## Un matériau à récolter (voir scripts/objets.gd, MATERIAUX) : E pour ramasser.
## Il repousse au bout d'un moment. La compétence de récolte donne parfois le double.

const Objets = preload("res://scripts/objets.gd")
const DELAI_REPOUSSE := 150.0

@export var materiau := "lin"
@export var distance_interaction := 2.4

var temps := 0.0
var visuel: Node3D


func _ready() -> void:
	add_to_group("interactif")
	visuel = Node3D.new()
	add_child(visuel)
	_construire()


func _process(delta: float) -> void:
	temps += delta
	visuel.rotation.y = temps * 0.6


func texte_invite() -> String:
	return "E : récolter : %s" % Objets.nom_materiau(materiau)


func interagir(_joueur: Node3D) -> void:
	var quantite := 1
	if randf() < 0.1 * (GameState.niveau_competence("recolte") - 1):
		quantite = 2
	GameState.ajouter_materiau(materiau, quantite)
	GameState.gagner_competence("recolte", 2)
	GameState.afficher_message("+%d %s" % [quantite, Objets.nom_materiau(materiau)])
	Sons.jouer("pieces", global_position, -10.0)
	remove_from_group("interactif")
	visible = false
	await get_tree().create_timer(DELAI_REPOUSSE).timeout
	if is_inside_tree():
		visible = true
		add_to_group("interactif")


## Une petite touffe de la couleur du matériau, qui brille un peu pour se voir de loin.
func _construire() -> void:
	var couleur: Color = Objets.MATERIAUX.get(materiau, {"couleur": Color.WHITE})["couleur"]
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.emission_enabled = true
	matiere.emission = couleur
	matiere.emission_energy_multiplier = 0.35
	var tige := StandardMaterial3D.new()
	tige.albedo_color = Color(0.3, 0.45, 0.25)
	for i in 4:
		var angle := TAU * i / 4.0
		var brin := MeshInstance3D.new()
		var cylindre := CylinderMesh.new()
		cylindre.top_radius = 0.02
		cylindre.bottom_radius = 0.035
		cylindre.height = 0.45
		cylindre.material = tige
		brin.mesh = cylindre
		brin.position = Vector3(cos(angle) * 0.1, 0.22, sin(angle) * 0.1)
		brin.rotation = Vector3(sin(angle) * 0.35, 0, -cos(angle) * 0.35)
		visuel.add_child(brin)
		var bout := MeshInstance3D.new()
		var boule := SphereMesh.new()
		boule.radius = 0.09
		boule.height = 0.16
		boule.material = matiere
		bout.mesh = boule
		bout.position = Vector3(cos(angle) * 0.2, 0.45, sin(angle) * 0.2)
		visuel.add_child(bout)
