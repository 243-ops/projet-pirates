extends Node3D
## Un objet à ramasser pour la quête principale (posé par scripts/saga.gd).

signal ramasse(objet: Node3D)

const Modeles := preload("res://scripts/ressources_modeles.gd")
@export var distance_interaction := 2.6
var dessin := "morille"
var libelle := "quelque chose"


func _ready() -> void:
	add_to_group("interactif")
	var m := MeshInstance3D.new()
	m.mesh = Modeles.modele(dessin, randi() % 3)
	m.scale = Vector3.ONE * 1.25
	m.rotation.y = randf() * TAU
	add_child(m)
	add_child(Modeles.eclat(0.75))


func texte_invite() -> String:
	return "E : ramasser %s" % libelle


func interagir(_joueur: Node3D) -> void:
	if is_queued_for_deletion():
		return
	Sons.jouer("goutte", global_position)
	ramasse.emit(self)
	queue_free()
