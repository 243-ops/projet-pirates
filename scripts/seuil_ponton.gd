extends Node3D
## Passage entre la plage et le ponton de l'île du Départ : planches usées posées sur le sable (origine = bord
## du ponton, au niveau du sable, le ponton part vers +Z) et deux bornes d'amarrage. Rien n'arrête la marche.

const H := preload("res://scripts/habillage.gd")


func _ready() -> void:
	for quai in get_parent().find_children("Quai*", "Node3D", false, false):
		preload("res://scripts/matieres.gd").planches(quai)
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 7
	# Les planches s'enfoncent peu à peu dans le sable en s'éloignant du ponton.
	for i in 6:
		var bois := H._bois(Color(0.6, 0.45, 0.3) * hasard.randf_range(0.8, 1.05))
		bois.uv1_offset = Vector3(hasard.randf(), hasard.randf(), 0)
		H._piece(self, H._boite(Vector3(hasard.randf_range(2.5, 3.0), 0.05, 0.27)), bois,
			Vector3(hasard.randf_range(-0.12, 0.12), -0.004 - 0.003 * i, 0.12 - 0.33 * i),
			Vector3(hasard.randf_range(-0.8, 0.8), hasard.randf_range(-3.0, 3.0), hasard.randf_range(-0.5, 0.5)))
	var corde := H._matiere(Color(0.66, 0.56, 0.4), 0.0, 1.0)
	for x in [-1.72, 1.72]:
		var borne := H._bois(Color(0.38, 0.28, 0.19))
		H._piece(self, H._cylindre(0.12, 0.14, 1.3, 14), borne, Vector3(x, 0.05, 0.35))
		H._piece(self, H._cylindre(0.09, 0.125, 0.05, 14), borne, Vector3(x, 0.72, 0.35))
		for k in 4:
			H._piece(self, H._anneau(0.115, 0.165), corde, Vector3(x, 0.42 + 0.045 * k, 0.35), Vector3(3, 0, 2 * k))
