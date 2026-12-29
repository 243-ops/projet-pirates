extends Node3D
## Les meubles exposés chez Copeau & Perle, et la vitrine de la bijoutière.

const Meubles := preload("res://scripts/meubles.gd")
const EXPOSES := [["lit_marin", -3.9, -1.75, 90], ["bibliotheque", 0.6, -3.05, 0], ["armure", 2.6, -3.05, 0], ["plante", -3.9, 1.0, 90], ["trophee", -1.4, -3.08, 0]]


func _ready() -> void:
	for e in EXPOSES:
		var m := Meubles.construire(e[0], 0.0 if e[0] != "trophee" else 3.5)
		m.position = Vector3(e[1], 0.06, e[2])
		m.rotation_degrees.y = e[3]
		add_child(m)
	var v := preload("res://scripts/vitrine_bijoux.gd").construire()
	v.position = Vector3(2.9, 0.06, 1.35)
	add_child(v)
