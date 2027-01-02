extends Node3D
## La couronne d'un royaume sur son coussin, devant le trône : E pour décider de son sort (scripts/couronne.gd).

const Joyaux := preload("res://scripts/joyaux.gd")
const Usees := preload("res://scripts/vieilles_matieres.gd")

@export var distance_interaction := 2.4
var couronne: Node3D


func _ready() -> void:
	add_to_group("interactif")
	var P := preload("res://scripts/parures.gd")
	var pied := MeshInstance3D.new()
	pied.mesh = P.tour(P.lisse([[0.001, 0.0], [0.24, 0.0], [0.25, 0.05], [0.12, 0.13], [0.07, 0.3], [0.1, 0.45], [0.06, 0.62], [0.09, 0.84], [0.24, 0.92], [0.27, 0.95], [0.27, 0.98], [0.001, 0.98]]), 40)
	pied.material_override = Usees.metal(Color(1.0, 0.68, 0.3), 0.5)
	add_child(pied)
	# Coussin de velours, carré et gonflé.
	var coussin := MeshInstance3D.new()
	var carre := func(a: float, u: float) -> Array: return [0.05 * pow(absf(sin(a * 2.0)), 3.0) * sin(PI * u), 0.0]
	coussin.mesh = P.tour(P.lisse([[0.001, 0.97], [0.16, 0.975], [0.235, 1.02], [0.17, 1.07], [0.001, 1.055]]), 64, carre)
	coussin.material_override = P.matiere(Color(0.3, 0.02, 0.045), 0.0, 0.9, 0.0, 1.0, 30.0)
	add_child(coussin)
	var o := Joyaux.objet(couronne.D.get_script_constant_map().get("JOYAU", "orvelane"))
	o.position.y = 1.085
	add_child(o)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	forme.shape = CylinderShape3D.new()
	forme.shape.radius = 0.28
	forme.shape.height = 1.1
	forme.position.y = 0.55
	corps.add_child(forme)
	add_child(corps)
	var l := SpotLight3D.new()
	l.position = Vector3(0, 4.0, 1.4)
	l.rotation_degrees = Vector3(-68, 0, 0)
	l.light_color = Color(1.0, 0.86, 0.62)
	l.light_energy = 5.0
	l.spot_range = 5.5
	l.spot_angle = 16.0
	add_child(l)


func texte_invite() -> String:
	return "E : décider du sort de la couronne"


func interagir(_joueur: Node3D) -> void:
	couronne.proposer_la_couronne()
