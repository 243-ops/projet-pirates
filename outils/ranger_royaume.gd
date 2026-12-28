extends SceneTree
## Range les données brutes de outils/sculpter_royaume.py dans assets/royaume/ :
##   godot --headless --path . -s res://outils/ranger_royaume.gd -- <dossier des .raw> <nom>
## <nom>_hauteurs.res (altitudes en mètres, 1 pixel = 1 m ; la côte en métadonnée) et <nom>_masques.res.

const N := 1024


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var dossier := arguments[0]
	var nom := arguments[1]
	var hauteurs := Image.create_from_data(N, N, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes(dossier + "/hauteurs.raw"))
	hauteurs.set_meta("cote", FileAccess.get_file_as_bytes(dossier + "/cote.raw").to_float32_array())
	var masques := Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes(dossier + "/masques.raw"))
	for paire in [[hauteurs, "hauteurs"], [masques, "masques"]]:
		var chemin := "res://assets/royaume/%s_%s.res" % [nom, paire[1]]
		print(chemin, " : ", error_string(ResourceSaver.save(paire[0], chemin, ResourceSaver.FLAG_COMPRESS)))
	quit()
