extends StaticBody3D
## Une cible d'entraînement (tonneau, rocher…) qui se brise sous le pouvoir.

signal detruite(cible: Node3D)

@export var vie_max := 20
@export var couleur_debris := Color(0.5, 0.33, 0.18)
## Son joué quand la cible se brise (nom d'un fichier de assets/sons/).
@export var son_brise := "bois_brise"

var vie := 0
var brisee := false


func _ready() -> void:
	vie = vie_max
	add_to_group("cible")


func subir_degats(degats: int, _origine: Vector3) -> void:
	if brisee:
		return
	vie -= degats
	var tremblement := create_tween()
	tremblement.tween_property(self, "scale", Vector3.ONE * 1.12, 0.06)
	tremblement.tween_property(self, "scale", Vector3.ONE, 0.1)
	if vie <= 0:
		_se_briser()
	else:
		GameState.afficher_message("C'est solide ! Encore %d points. Essaie un pouvoir plus gros ou plus rapide." % vie)


func _se_briser() -> void:
	brisee = true
	detruite.emit(self)
	Sons.jouer(son_brise, global_position)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur_debris
	for i in 8:
		var morceau := RigidBody3D.new()
		var forme := CollisionShape3D.new()
		var boite := BoxShape3D.new()
		boite.size = Vector3.ONE * 0.3
		forme.shape = boite
		var visuel := MeshInstance3D.new()
		var maillage := BoxMesh.new()
		maillage.size = boite.size
		visuel.mesh = maillage
		visuel.material_override = matiere
		morceau.add_child(forme)
		morceau.add_child(visuel)
		get_parent().add_child(morceau)
		morceau.global_position = global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 1.2), randf_range(-0.4, 0.4))
		morceau.apply_central_impulse(Vector3(randf_range(-3, 3), randf_range(3, 6), randf_range(-3, 3)))
		get_tree().create_timer(2.5).timeout.connect(morceau.queue_free)
	queue_free()
