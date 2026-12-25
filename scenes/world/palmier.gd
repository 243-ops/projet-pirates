extends Node3D
## Palmier : modèle Kenney (Pirate Kit) au hasard parmi deux formes, tronc solide.

const Decor = preload("res://scripts/decor.gd")
const MODELES := ["res://assets/kenney/pirate-kit/palm-detailed-bend.glb", "res://assets/kenney/pirate-kit/palm-detailed-straight.glb"]

@export var hauteur := 7.0


func _ready() -> void:
	var choix := int(absf(global_position.x * 7.0 + global_position.z * 3.0)) % MODELES.size()
	Decor.poser_modele(self, load(MODELES[choix]), hauteur)
