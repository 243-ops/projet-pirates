extends RefCounted
## Fait partir le pouvoir selon sa forme : droit devant, en éventail, en couronne ou en pluie.
## Utilisé par le joueur et par ses pièges (piege_pouvoir.gd).

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Projectile = preload("res://scripts/powers/projectile.gd")
const Effets = preload("res://scripts/effets.gd")
## On n'a pas plus de tirs en orbite que ça : les plus anciens s'éteignent.
const ORBITES_MAX := 6


static func salve(joueur: Node3D, p: Pouvoir, depart: Vector3, direction: Vector3, point: Vector3, force: float) -> void:
	match p.forme:
		Pouvoir.Forme.COURONNE:
			var nombre := 12 if p.eventail else 8
			for i in nombre:
				var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / nombre + atan2(-direction.x, -direction.z))
				lancer(joueur, p, depart, d, force * 0.55, i % 4 == 0, TAU * i / nombre)
			Effets.onde(joueur.get_parent(), depart + Vector3.DOWN * 0.8, p.couleur, 4.0, 0.35)
		Pouvoir.Forme.PLUIE:
			_pluie(joueur, p, point, force * 0.7)
		_:
			var angles := [-0.2, 0.0, 0.2] if p.eventail else [0.0]
			for i in angles.size():
				lancer(joueur, p, depart, direction.rotated(Vector3.UP, angles[i]),
					force * (0.6 if p.eventail else 1.0), true, TAU * i / angles.size())


static func _pluie(joueur: Node3D, p: Pouvoir, point: Vector3, force: float) -> void:
	var nombre := 9 if p.eventail else 5
	var rayon := 1.0 + 1.3 * p.taille
	var parent := joueur.get_parent()
	Effets.onde(parent, point + Vector3.UP * 0.2, p.couleur, rayon + 1.0, 0.6)
	for i in nombre:
		var ecart := Vector2.from_angle(randf() * TAU) * (rayon * sqrt(randf()) if i > 0 else 0.0)
		var haut := point + Vector3(ecart.x, 11.0, ecart.y)
		lancer(joueur, p, haut, Vector3(0.05, -1.0, 0.02).normalized(), force, i % 2 == 0, TAU * i / nombre)
		await joueur.get_tree().create_timer(0.11, false).timeout
		if not is_instance_valid(joueur):
			return


## Un seul tir. `phase` : sa place sur le cercle s'il tourne en orbite.
static func lancer(joueur: Node3D, p: Pouvoir, depart: Vector3, direction: Vector3, force: float,
		eclaire := true, phase := 0.0) -> Node3D:
	var tir := Projectile.new()
	joueur.get_tree().current_scene.add_child(tir)
	tir.global_position = depart + direction * 1.2
	tir.joueur = joueur
	tir.phase = phase
	tir.add_collision_exception_with(joueur)
	tir.configurer(p, direction, force, eclaire)
	if p.trajectoire == Pouvoir.Trajectoire.ORBITE:
		var anciens := joueur.get_tree().get_nodes_in_group("orbite")
		tir.add_to_group("orbite")
		var trop := anciens.size() + 1 - (12 if p.forme == Pouvoir.Forme.COURONNE else ORBITES_MAX)
		for i in trop:
			anciens[i].remove_from_group("orbite")
			anciens[i].queue_free()
	return tir
