extends Node
## Joue les sons du jeu (autoload « Sons »).
## Sons.jouer("explosion", position)  -> son placé dans le monde 3D (plus faible de loin)
## Sons.jouer("pieces")                -> son « dans les oreilles » (interface, joueur)
## Les fichiers sont dans assets/sons/ (voir outils/generer_sons.py pour les créer).

const DOSSIER := "res://assets/sons/"

var _cache := {}


func flux(nom: String) -> AudioStream:
	if not _cache.has(nom):
		var chemin := DOSSIER + nom + ".ogg"
		_cache[nom] = load(chemin) if ResourceLoader.exists(chemin) else null
		if _cache[nom] == null:
			push_warning("Son introuvable : " + chemin)
	return _cache[nom]


## Un flux qui recommence tout seul à la fin (ambiance, musique).
func flux_en_boucle(nom: String) -> AudioStream:
	var original := flux(nom)
	if original is AudioStreamOggVorbis:
		var copie: AudioStreamOggVorbis = original.duplicate()
		copie.loop = true
		return copie
	return original


func jouer(nom: String, position = null, volume_db := 0.0, variation := 0.08) -> void:
	var son := flux(nom)
	var scene := get_tree().current_scene
	if son == null or scene == null:
		return
	var lecteur: Node
	if position is Vector3:
		var lecteur_3d := AudioStreamPlayer3D.new()
		lecteur_3d.unit_size = 12.0
		lecteur_3d.max_distance = 120.0
		lecteur_3d.stream = son
		lecteur_3d.volume_db = volume_db
		lecteur_3d.pitch_scale = 1.0 + randf_range(-variation, variation)
		scene.add_child(lecteur_3d)
		lecteur_3d.global_position = position
		lecteur_3d.finished.connect(lecteur_3d.queue_free)
		lecteur_3d.play()
		lecteur = lecteur_3d
	else:
		var lecteur_2d := AudioStreamPlayer.new()
		lecteur_2d.stream = son
		lecteur_2d.volume_db = volume_db
		lecteur_2d.pitch_scale = 1.0 + randf_range(-variation, variation)
		scene.add_child(lecteur_2d)
		lecteur_2d.finished.connect(lecteur_2d.queue_free)
		lecteur_2d.play()
		lecteur = lecteur_2d
	# Sécurité : si le son ne finit jamais (pilote audio absent), on le supprime quand même.
	# (Si le lecteur a déjà disparu, Godot a coupé cette connexion tout seul.)
	get_tree().create_timer(son.get_length() + 1.0, false).timeout.connect(lecteur.queue_free)
