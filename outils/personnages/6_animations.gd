extends SceneTree
## Étape 6 : adapte les mouvements des anciens modèles au nouveau squelette et les range à part.
## godot --headless --path . -s res://outils/personnages/6_animations.gd   -> assets/corps/animations_<sexe>.res
## (dossier ignoré par l'éditeur : copier ce fichier dans _test.gd pour le lancer si besoin)

## Le bas du corps des femmes a été raccourci d'autant (voir « bas » dans 1_corps.py).
const BAS := {"hommes": 1.0, "femmes": 0.93883}

func _init() -> void:
	for sexe in ["hommes", "femmes"]:
		var ancien: Node = load("res://assets/quaternius/%s-modulaires/Adventurer.gltf" % sexe).instantiate()
		var neuf: Node = load("res://assets/corps/%s/%s.glb" % [sexe, "Beach" if sexe == "hommes" else "Casual"]).instantiate()
		var a: Skeleton3D = ancien.find_child("Skeleton3D", true, false)
		var n: Skeleton3D = neuf.find_child("Skeleton3D", true, false)
		print(sexe, " ", ancien.get_path_to(a), " / ", neuf.get_path_to(n), " os ", a.get_bone_count(), " ", n.get_bone_count())
		var lecteur: AnimationPlayer = ancien.find_child("AnimationPlayer", true, false)
		var biblio := AnimationLibrary.new()
		var ecarts := {}
		for nom in lecteur.get_animation_list():
			var clip: Animation = lecteur.get_animation(nom).duplicate(true)
			for p in range(clip.get_track_count() - 1, -1, -1):
				var chemin := String(clip.track_get_path(p))
				var os := chemin.get_slice(":", 1)
				var i := n.find_bone(os)
				if i < 0:
					clip.remove_track(p)
					continue
				clip.track_set_path(p, NodePath("%s:%s" % [neuf.get_path_to(n), os]))
				if clip.track_get_type(p) != Animation.TYPE_POSITION_3D:
					continue
				var apres := n.get_bone_rest(i).origin
				var avant := a.get_bone_rest(a.find_bone(os)).origin
				var bouge := os in ["Body", "Hips", "Abdomen"] or os.begins_with("Foot") or os.begins_with("PT")
				var k: float = BAS[sexe] if bouge else 1.0
				ecarts[os] = snappedf(k, 0.001) if bouge else 0.0
				for c in clip.track_get_key_count(p):
					var v: Vector3 = clip.track_get_key_value(p, c)
					clip.track_set_key_value(p, c, v * k if bouge else v + apres - avant)
			biblio.add_animation(nom, clip)
		print(ecarts)
		print(ResourceSaver.save(biblio, "res://assets/corps/animations_%s.res" % sexe, ResourceSaver.FLAG_COMPRESS), " ", biblio.get_animation_list_size(), " mouvements")
		ancien.free()
		neuf.free()
	quit()
