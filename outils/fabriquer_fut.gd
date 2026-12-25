extends SceneTree
## Fabrique assets/fabrique/fut.tscn, le tonneau de bois du jeu (douves bombées, cercles de fer).
## godot --headless --path . -s res://outils/fabriquer_fut.gd
const Tourneur := preload("res://scripts/tourneur.gd")

func _initialize():
	var racine := Node3D.new()
	racine.name = "Fut"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var douves := 18
	var niveaux := 8
	var rayon := func(y: float) -> float: return 0.40 + 0.10 * sin(PI * y)
	for k in douves:
		# Chaque douve est légèrement bombée : le joint creux accroche la lumière.
		for p in 3:
			for i in niveaux:
				var q := []
				for e in [[p, i], [p + 1, i], [p, i + 1], [p + 1, i + 1]]:
					var y: float = float(e[1]) / niveaux
					var creux: float = 0.012 if e[0] == 0 or e[0] == 3 else 0.0
					var a: float = TAU * (k + [0.02, 0.2, 0.8, 0.98][e[0]]) / douves
					var r: float = rayon.call(y) - creux
					q.append([Vector3(cos(a) * r, y * 1.2, sin(a) * r), Vector3(cos(a) , 0.0, sin(a)).normalized(), Vector2(float(k) + e[0] / 3.0, y)])
				for c in [0, 1, 2, 1, 3, 2]:
					st.set_normal(q[c][1])
					st.set_uv(q[c][2])
					st.add_vertex(q[c][0])
	var bois: StandardMaterial3D = load("res://assets/materiaux/bois.tres").duplicate()
	bois.uv1_world_triplanar = false
	bois.uv1_scale = Vector3.ONE * 0.9
	bois.albedo_color = Color(1.75, 1.15, 0.75)
	var fer := StandardMaterial3D.new()
	fer.albedo_color = Color(0.3, 0.27, 0.25)
	fer.metallic = 0.7
	fer.roughness = 0.5
	var sombre := StandardMaterial3D.new()
	sombre.albedo_color = Color(0.08, 0.05, 0.03)
	var pieces := {"Douves": [st.commit(), bois]}
	pieces["Interieur"] = [Tourneur.forme([Vector2(0.385, 0.02), Vector2(0.478, 0.6), Vector2(0.385, 1.18)], 24), sombre]
	pieces["Couvercles"] = [Tourneur.forme([Vector2(0, 0.03), Vector2(0.385, 0.03), Vector2(0.385, 1.15), Vector2(0, 1.15)], 24), bois]
	var i := 0
	for y in [0.06, 0.3, 0.7, 0.94]:
		i += 1
		var r1: float = rayon.call(y - 0.025) + 0.008
		var r2: float = rayon.call(y + 0.025) + 0.008
		pieces["Cercle%d" % i] = [Tourneur.forme([Vector2(r1 - 0.02, y * 1.2 - 0.03), Vector2(r1, y * 1.2 - 0.03), Vector2(r2, y * 1.2 + 0.03), Vector2(r2 - 0.02, y * 1.2 + 0.03)], 32), fer]
	for nom in pieces:
		var m := MeshInstance3D.new()
		m.name = nom
		m.mesh = pieces[nom][0]
		m.set_surface_override_material(0, pieces[nom][1])
		racine.add_child(m)
		m.owner = racine
	var s := PackedScene.new()
	s.pack(racine)
	print(ResourceSaver.save(s, "res://assets/fabrique/fut.scn", ResourceSaver.FLAG_COMPRESS))
	racine.free()
	quit()
