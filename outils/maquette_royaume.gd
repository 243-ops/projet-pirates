extends SceneTree
## Fabrique la maquette d'un royaume (le relief posé sur la table du trône) à partir de son vrai terrain :
##   godot --headless --path . -s res://outils/maquette_royaume.gd -- orvelane     puis `--import`
## → assets/fabrique/maquettes/<id>.res (relief au pas de 4 m ; en meta : "hauteurs", "arbres", "maisons") et <id>.webp (pays peint vu du ciel).
## À relancer quand le relief, les routes ou les maisons du royaume changent.

const PAS := 4.0
const DEMI := 460.0


func _initialize() -> void:
	_tout()


func _tout() -> void:
	await process_frame
	var pays: String = OS.get_cmdline_user_args()[0]
	var gs := root.get_node("GameState")
	gs.titre_vu = true
	gs.creation_a_faire = false
	change_scene_to_file("res://scenes/main.tscn")
	for i in 5:
		await physics_frame
	var roy: Node3D = current_scene.get_node("Ile_" + pays)
	var sol: Node3D = roy.terrain
	var dossier := "res://assets/fabrique/maquettes/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dossier))
	var n := int(DEMI * 2.0 / PAS) + 1
	var h := PackedFloat32Array()
	h.resize(n * n)
	for j in n:
		for i in n:
			h[j * n + i] = sol.altitude(i * PAS - DEMI, j * PAS - DEMI)
	var maillage := _relief(h, n)
	maillage.set_meta("hauteurs", h)
	maillage.set_meta("cote", n)
	maillage.set_meta("arbres", _arbres(sol, roy._place_prise))
	var maisons := PackedVector3Array()
	for t: Vector3 in roy._place_prise:
		if t.z > 0.0:
			maisons.append(t)
	maillage.set_meta("maisons", maisons)
	ResourceSaver.save(maillage, dossier + pays + ".res", ResourceSaver.FLAG_COMPRESS)
	_peindre(sol, dossier + pays + ".webp")
	print("maquette ", pays, " : ", n * n, " points, ", maillage.get_meta("arbres").size(), " arbres, ", maisons.size(), " maisons")
	quit()


func _relief(h: PackedFloat32Array, n: int) -> ArrayMesh:
	var s := PackedVector3Array()
	var no := PackedVector3Array()
	var uv := PackedVector2Array()
	for j in n:
		for i in n:
			s.append(Vector3(i * PAS - DEMI, maxf(h[j * n + i], -14.0), j * PAS - DEMI))
			var dx := h[j * n + mini(i + 1, n - 1)] - h[j * n + maxi(i - 1, 0)]
			var dz := h[mini(j + 1, n - 1) * n + i] - h[maxi(j - 1, 0) * n + i]
			no.append(Vector3(-dx, PAS * 2.0, -dz).normalized())
			uv.append(Vector2(float(i), float(j)) / (n - 1))
	var t := PackedInt32Array()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			if maxf(maxf(h[a], h[a + 1]), maxf(h[a + n], h[a + n + 1])) < -13.0:
				continue
			t.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var blocs := []
	blocs.resize(Mesh.ARRAY_MAX)
	blocs[Mesh.ARRAY_VERTEX] = s
	blocs[Mesh.ARRAY_NORMAL] = no
	blocs[Mesh.ARRAY_TEX_UV] = uv
	blocs[Mesh.ARRAY_INDEX] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, blocs)
	return m


## Un arbre miniature là où la forêt est dense : x, z, taille.
func _arbres(sol: Node3D, pris: Array[Vector3]) -> PackedVector3Array:
	var tirage := RandomNumberGenerator.new()
	tirage.seed = 12
	var a := PackedVector3Array()
	for j in range(-43, 44):
		for i in range(-43, 44):
			var p := Vector2(i * 10.0 + tirage.randf_range(-4.5, 4.5), j * 10.0 + tirage.randf_range(-4.5, 4.5))
			var y: float = sol.altitude(p.x, p.y)
			if y < 1.5 or y > 88.0 or sol.masque(p.x, p.y).b < 0.45 - 0.35 * tirage.randf() or sol.masque(p.x, p.y).r > 0.15:
				continue
			if pris.any(func(t: Vector3) -> bool: return Vector2(t.x, t.y).distance_to(p) < absf(t.z) + 4.0):
				continue
			a.append(Vector3(p.x, p.y, tirage.randf_range(0.7, 1.3)))
	return a


## Le pays peint à la main : prés, moissons, forêts, sable, routes, roche et neige, une teinte par matière.
func _peindre(sol: Node3D, chemin: String) -> void:
	var cote := 1024
	var image := Image.create(cote, cote, false, Image.FORMAT_RGB8)
	var grain := FastNoiseLite.new()
	grain.frequency = 0.03
	var faits: Dictionary = load("res://scripts/royaumes.gd").DONNEES[OS.get_cmdline_user_args()[0]].get_script_constant_map()
	var lac: Dictionary = faits.get("LAC", {"centre": Vector2.ZERO, "rayon": -99.0, "eau": -99.0})
	# Un pays sombre (volcans) donne ses propres teintes de prés, de roche et de plage, et ses rivières de feu.
	var t: Dictionary = faits.get("COULEURS_MAQUETTE", {})
	var coulee: Array = faits.get("COULEE", [])
	for j in cote:
		for i in cote:
			var x := (float(i) / cote * 2.0 - 1.0) * DEMI
			var z := (float(j) / cote * 2.0 - 1.0) * DEMI
			var y: float = sol.altitude(x, z)
			var g := grain.get_noise_2d(x, z)
			var c: Color = t.get("fond", Color(0.62, 0.55, 0.38)).lerp(Color(0.04, 0.16, 0.2), smoothstep(0.0, -9.0, y))
			if y > 0.0:
				var m: Color = sol.masque(x, z)
				c = t.get("pre", Color(0.3, 0.37, 0.14)).lerp(t.get("pre_sec", Color(0.4, 0.43, 0.18)), smoothstep(-0.3, 0.4, g))
				c = c.lerp(t.get("champ", Color(0.72, 0.53, 0.2)), m.g).lerp(Color(0.1, 0.16, 0.06), m.b * 0.8)
				c = c.lerp(t.get("roche", Color(0.36, 0.33, 0.29)), smoothstep(46.0, 78.0, y + g * 12.0)).lerp(t.get("sommet", Color(0.86, 0.88, 0.9)), smoothstep(92.0, 108.0, y + g * 10.0))
				c = c.lerp(t.get("plage", Color(0.74, 0.64, 0.42)), 1.0 - smoothstep(0.8, 3.4, y + g))
				c = c.lerp(Color(0.66, 0.56, 0.4), smoothstep(0.2, 0.5, m.r) * 0.95)
				if y < lac["eau"] and Vector2(x, z).distance_to(lac["centre"]) < lac["rayon"] + 6.0:
					c = Color(0.05, 0.17, 0.2)
				for k in coulee.size() - 1:
					var ici := Vector2(x, z)
					var d := ici.distance_to(Geometry2D.get_closest_point_to_segment(ici, coulee[k], coulee[k + 1]))
					c = c.lerp(Color(1.0, 0.3, 0.04), 1.0 - smoothstep(2.0, 6.5, d + g * 2.0))
				if faits.has("VOLCAN"):
					c = c.lerp(Color(1.0, 0.42, 0.08), 1.0 - smoothstep(faits["CRATERE"] * 0.45, faits["CRATERE"] * 0.72, Vector2(x, z).distance_to(faits["VOLCAN"])))
			image.set_pixel(i, j, c)
	image.save_webp(chemin, true, 0.92)
