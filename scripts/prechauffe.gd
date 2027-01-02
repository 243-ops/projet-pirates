extends CanvasLayer
## Derrière un voile « On hisse les voiles… », la caméra passe devant les lieux du début et chaque effet est
## montré une fois. La carte graphique prépare tout d'avance, sinon le jeu se fige au premier coup ou à la
## première explosion. Créé par main.gd avant l'écran titre.

signal termine

const Effets = preload("res://scripts/effets.gd")
const Sensations = preload("res://scripts/sensations.gd")
## D'où la caméra regarde (position, point regardé).
const VUES := [
	[Vector3(-20, 3.2, 44), Vector3(-13, 2, 30)], [Vector3(-13, 2.6, 41.5), Vector3(-13, 2, 34)],
	[Vector3(-22, 4, 6), Vector3(-40, 2, -2)], [Vector3(18, 4, 12), Vector3(32, 1, 26)],
	[Vector3(-28, 6, -12), Vector3(-28, 6, -40)], [Vector3(6, 5, 50), Vector3(0, 1, 70)],
	[Vector3(12, 9, 14), Vector3(0, 9, -10)],
]
const IMAGES_PAR_VUE := 5

var _detail: Label


func _ready() -> void:
	layer = 100
	var fond := ColorRect.new()
	fond.color = Color(0.03, 0.035, 0.05)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var texte := Label.new()
	texte.text = "On hisse les voiles…"
	texte.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	texte.add_theme_font_size_override("font_size", 40)
	texte.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	texte.set_anchors_preset(Control.PRESET_FULL_RECT)
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fond.add_child(texte)
	# La première image est la plus longue à venir : le joueur doit savoir que ça avance encore.
	var detail := Label.new()
	_detail = detail
	detail.add_theme_font_size_override("font_size", 17)
	detail.add_theme_color_override("font_color", Color(0.8, 0.77, 0.7))
	detail.set_anchors_preset(Control.PRESET_CENTER)
	detail.position = Vector2(-210, 68)
	detail.size = Vector2(420, 26)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fond.add_child(detail)
	_passer_en_revue()


func _passer_en_revue() -> void:
	var camera := Camera3D.new()
	camera.fov = 75.0
	add_child(camera)
	camera.make_current()
	var vues := VUES.duplicate()
	# Ce que montrent l'écran titre et la création du pirate : tout doit être prêt avant d'y arriver.
	vues.append([Vector3(0, 22, 98), Vector3(24, 7, 6)])
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur:
		vues.append([joueur.global_position + Vector3(0, 1.3, -3.9), joueur.global_position + Vector3(0, 1.0, 0)])
		vues.append([joueur.global_position + Vector3(0, 1.7, -1.5), joueur.global_position + Vector3(0, 1.6, 0)])
	for k in vues.size():
		var vue: Array = vues[k]
		_detail.text = "Derniers préparatifs : la lumière et les reflets… %d / %d" % [k + 1, vues.size()]
		await get_tree().process_frame
		camera.look_at_from_position(vue[0], vue[1])
		_montrer_les_effets(camera.global_position - camera.global_basis.z * 5.0)
		for i in IMAGES_PAR_VUE:
			await get_tree().process_frame
	Sensations.secousse = 0.0
	termine.emit()
	queue_free()


func _montrer_les_effets(lieu: Vector3) -> void:
	var scene := get_parent()
	var or_clair := Color(1.0, 0.8, 0.4)
	Effets.eclat(scene, lieu, or_clair, 3)
	Effets.onde(scene, lieu, or_clair, 1.0)
	Effets.poussiere(scene, lieu)
	Effets.gerbe_eau(scene, lieu)
	Effets.eclair(scene, lieu, or_clair, 1.0, 3.0, 0.2)
	Sensations.chiffre(scene, lieu, "0", or_clair)
	Sensations.zone(scene, lieu, 1.0, 0.15)
	var porteur := Node3D.new()
	scene.add_child(porteur)
	porteur.global_position = lieu
	Effets.taillade(porteur, or_clair)
	get_tree().create_timer(1.0).timeout.connect(porteur.queue_free)
