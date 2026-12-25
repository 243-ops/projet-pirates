extends Control
## Le viseur du pouvoir, au centre de l'écran. Il devient rouge quand il vise
## quelque chose qu'on peut blesser (bandit, tonneau, rocher…).
## Caché tant qu'on n'a pas de pouvoir, en bateau et pendant les dialogues.

const COULEUR := Color(1, 1, 1, 0.85)
const COULEUR_CIBLE := Color(1, 0.3, 0.25, 0.95)

var sur_une_cible := false
var verrou: Node3D


func _process(_delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur")
	verrou = joueur.verrou if joueur and is_instance_valid(joueur.verrou) else null
	visible = joueur != null and (GameState.has_fruit or verrou != null) and not joueur.en_bateau \
		and not joueur.mort and not GameState.en_dialogue
	if visible:
		var cible = joueur.viser()["cible"]
		sur_une_cible = cible != null and cible != joueur and cible.has_method("subir_degats")
	queue_redraw()


func _draw() -> void:
	var centre := size / 2.0
	var camera := get_viewport().get_camera_3d()
	if verrou and camera and not camera.is_position_behind(verrou.global_position):
		centre = camera.unproject_position(verrou.global_position + Vector3.UP * verrou.corps.scale.y) - global_position
		for i in 4:
			draw_arc(centre, 24.0, TAU * i / 4.0 + 0.25 + Time.get_ticks_msec() * 0.001, TAU * i / 4.0 + 1.1 + Time.get_ticks_msec() * 0.001, 10, Color(1, 0.75, 0.3), 3.0)
	var couleur := COULEUR_CIBLE if sur_une_cible else COULEUR
	var ecart := 5.0 if sur_une_cible else 7.0
	var ombre := Color(0, 0, 0, 0.5)
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var debut: Vector2 = centre + direction * ecart
		var fin: Vector2 = centre + direction * (ecart + 8.0)
		draw_line(debut + Vector2(1, 1), fin + Vector2(1, 1), ombre, 3.0)
		draw_line(debut, fin, couleur, 2.0)
	draw_circle(centre, 2.0, couleur)
	if sur_une_cible:
		draw_arc(centre, 16.0, 0.0, TAU, 32, couleur, 1.5)
