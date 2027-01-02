extends RefCounted
## Suivi du lancement : chaque étape est notée dans le journal (user://logs/godot.log), avec le temps et la mémoire.
## Un petit fichier témoin reste sur le disque tant que le joueur n'est pas en jeu : s'il est encore là au
## lancement suivant, c'est que le jeu s'est bloqué, et l'on repart avec les graphismes les plus légers.

const Qualite = preload("res://scripts/qualite.gd")
const TEMOIN := "user://lancement_en_cours.txt"
static var secours := false


static func commencer() -> void:
	secours = FileAccess.file_exists(TEMOIN)
	var f := FileAccess.open(TEMOIN, FileAccess.WRITE)
	if f:
		f.store_string("Le jeu n'est pas encore arrivé jusqu'à la partie.")
		f.close()
	if secours:
		Qualite.choisir(0)
	else:
		Qualite.lire()
	noter("début, %s%s" % [Qualite.texte(), " (le lancement précédent s'était arrêté en route)" if secours else ""])


static func noter(etape: String) -> void:
	print("[lancement] %.1f s — %s — %d effets préparés, %d Mo graphiques" % [Time.get_ticks_msec() / 1000.0, etape, effets_prets(),
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])


## Le joueur joue, ou il a quitté normalement : tout va bien.
static func finir() -> void:
	if FileAccess.file_exists(TEMOIN):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMOIN))


## La fenêtre se ferme : si tout répondait bien, le prochain lancement n'a pas besoin de secours.
static func fermer() -> void:
	if Engine.get_frames_per_second() >= 10.0:
		finir()


## Nombre d'effets que la carte graphique a déjà préparés depuis le lancement.
static func effets_prets() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))
