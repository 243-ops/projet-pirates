extends Node3D
## Un matériau à récolter (voir scripts/objets.gd, MATERIAUX) : E pour ramasser.
## Il repousse au bout d'un moment. La compétence de récolte donne parfois le double.

const Objets = preload("res://scripts/objets.gd")
const Modeles = preload("res://scripts/ressources_modeles.gd")
const DELAI_REPOUSSE := 150.0

@export var materiau := "lin"
@export var distance_interaction := 2.4

## Pente du sol à cet endroit.
var normale := Vector3.UP
var visuel: Node3D


func _ready() -> void:
	add_to_group("interactif")
	visuel = Node3D.new()
	add_child(visuel)
	_construire()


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


## Le modèle du matériau, posé sur la pente, et l'éclat qui le signale de temps en temps.
func _construire() -> void:
	var tirage := RandomNumberGenerator.new()
	tirage.seed = hash(position.snappedf(0.1))
	var vue := MeshInstance3D.new()
	vue.mesh = Modeles.modele(materiau, tirage.randi() % Modeles.VARIANTES)
	vue.rotation.y = tirage.randf() * TAU
	vue.scale = Vector3.ONE * tirage.randf_range(1.05, 1.35) * (1.15 if materiau in Modeles.PLANTES else 1.0)
	vue.visibility_range_end = 60.0
	visuel.add_child(vue)
	if not materiau in Modeles.PLANTES:
		visuel.quaternion = Quaternion(Vector3.UP, normale.normalized())
	add_child(Modeles.eclat(minf(vue.mesh.get_aabb().end.y * vue.scale.y * 0.85, 0.6)))
