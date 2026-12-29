extends Node3D
## Le lit de la maison : dormir soigne, passe la nuit, sauvegarde et repose (vie maximale en plus jusqu'au prochain K.O.).

var repos := 5
var distance_interaction := 2.4
var _dort := false


func _ready() -> void:
	add_to_group("interactif")


func texte_invite() -> String:
	return "E : dormir"


func interagir(joueur: Node3D) -> void:
	if _dort:
		return
	_dort = true
	var voile := CanvasLayer.new()
	voile.layer = 55
	var noir := ColorRect.new()
	noir.color = Color(0.01, 0.012, 0.03, 0.0)
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.add_child(noir)
	get_tree().current_scene.add_child(voile)
	joueur.process_mode = Node.PROCESS_MODE_DISABLED
	var t := voile.create_tween()
	t.tween_property(noir, "color:a", 1.0, 0.7)
	t.tween_interval(0.5)
	t.tween_callback(func():
		var cycle := get_tree().current_scene.get_node_or_null("CycleJour")
		if cycle:
			cycle.heure = 7.0
		GameState.reposer(repos)
		joueur.process_mode = Node.PROCESS_MODE_INHERIT
		joueur.soigner()
		GameState.sauvegarder(true))
	t.tween_property(noir, "color:a", 0.0, 0.9)
	t.tween_callback(func():
		_dort = false
		GameState.afficher_message("Bien reposé : +%d de vie maximale jusqu'à ton prochain K.O." % repos)
		voile.queue_free())
