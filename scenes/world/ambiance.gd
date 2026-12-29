extends Node
## Ambiance sonore : musique, vagues, vent, et des mouettes de temps en temps.
## La musique peut être coupée depuis le menu pause.

@export var volume_musique_db := -10.0
@export var volume_vagues_db := -8.0
@export var volume_vent_db := -20.0

var musique: AudioStreamPlayer
var prochaine_mouette := 6.0


func _ready() -> void:
	add_to_group("ambiance")
	musique = _boucle("musique", volume_musique_db)
	preload("res://scripts/reglages.gd").appliquer()
	musique.bus = &"Musique"
	musique.process_mode = Node.PROCESS_MODE_ALWAYS  # continue pendant la pause
	_boucle("vagues", volume_vagues_db)
	_boucle("vent", volume_vent_db)
	GameState.partie_chargee.connect(func():
		if GameState.drapeaux.get("musique_coupee", false) and musique_active():
			basculer_musique())


func _boucle(nom: String, volume: float) -> AudioStreamPlayer:
	var lecteur := AudioStreamPlayer.new()
	lecteur.name = nom.capitalize()
	lecteur.stream = Sons.flux_en_boucle(nom)
	lecteur.volume_db = volume
	lecteur.autoplay = true
	add_child(lecteur)
	return lecteur


func musique_active() -> bool:
	return not musique.stream_paused


func basculer_musique() -> void:
	musique.stream_paused = not musique.stream_paused


func _process(delta: float) -> void:
	# Sous terre, on n'entend plus ni la mer ni le vent.
	var dessous := get_tree().get_first_node_in_group("sous_terre") != null
	for l: AudioStreamPlayer in [get_node("Vagues"), get_node("Vent")]:
		l.volume_db = move_toward(l.volume_db, -70.0 if dessous else (volume_vagues_db if l.name == &"Vagues" else volume_vent_db), delta * 45.0)
	if dessous:
		return
	prochaine_mouette -= delta
	if prochaine_mouette > 0.0:
		return
	prochaine_mouette = randf_range(8.0, 20.0)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur:
		var angle := randf() * TAU
		var lieu := joueur.global_position + Vector3(cos(angle), 0, sin(angle)) * randf_range(10, 25) + Vector3.UP * 8
		Sons.jouer("mouette", lieu, -6.0, 0.15)
