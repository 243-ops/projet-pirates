extends RefCounted
## Carcasse de navire dessinée en code : quille, membrures courbes, bordés arrachés, barrots, mâts cassés.
## La proue est vers +X, la quille en y = 0.


## Une pièce de bois entre deux points.
static func piece(st: SurfaceTool, a: Vector3, b: Vector3, large: float, haut: float) -> void:
	var axe := (b - a).normalized()
	var u := axe.cross(Vector3.UP if absf(axe.y) < 0.9 else Vector3.RIGHT).normalized() * large * 0.5
	var v := axe.cross(u).normalized() * haut * 0.5
	var c := [a - u - v, a + u - v, a + u + v, a - u + v, b - u - v, b + u - v, b + u + v, b - u + v]
	for f in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [3, 2, 1, 0], [4, 5, 6, 7]]:
		var n: Vector3 = (c[f[2]] - c[f[0]]).cross(c[f[1]] - c[f[0]]).normalized()
		var milieu: Vector3 = (c[f[0]] + c[f[2]]) * 0.5
		var envers := n.dot(milieu - (a + b) * 0.5) < 0.0
		for k in ([0, 2, 1, 0, 3, 2] if envers else [0, 1, 2, 0, 2, 3]):
			st.set_normal(-n if envers else n)
			st.add_vertex(c[f[k]])


static func creer(longueur: float, largeur: float, creux: float, matiere: Material, graine: int, casse := true) -> MeshInstance3D:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Un point de la coque : s de -1 (poupe) à 1 (proue), u de 0 (quille) à 1 (bord).
	var coque := func(s: float, u: float, cote: float) -> Vector3:
		var plein := pow(maxf(1.0 - pow(absf(s), 3.2 if s < 0.0 else 2.2), 0.0), 0.75)
		if s < -0.6:
			plein = maxf(plein, 0.55)  # poupe large
		return Vector3(s * longueur * 0.5 + (u * u * largeur * 0.35 if s > 0.8 else 0.0),
			creux * (1.0 - cos(u * PI * 0.5)) * (1.0 + 0.45 * s * s) + pow(absf(s), 5.0) * creux * 0.35 * (1.0 - u),
			cote * largeur * 0.5 * plein * pow(sin(u * PI * 0.5), 0.8))
	const N := 26
	var trou := hasard.randf_range(0.42, 0.56)  # là où le navire s'est brisé
	var coupe := func(s: float) -> bool:
		return casse and absf((s + 1.0) * 0.5 - trou) < 0.07
	for i in N:
		var s1 := -1.0 + 2.0 * i / N
		var s2 := -1.0 + 2.0 * (i + 1) / N
		if not coupe.call(s1):
			piece(st, coque.call(s1, 0.0, 1.0), coque.call(s2, 0.0, 1.0), 0.5, 0.7)
		for cote in [-1.0, 1.0]:
			if coupe.call(s1):
				continue
			# Membrure, parfois cassée avant le bord.
			var fin := 9 if hasard.randf() < 0.7 else hasard.randi_range(4, 8)
			for k in fin:
				piece(st, coque.call(s1, k / 8.0, cote), coque.call(s1, (k + 1) / 8.0, cote), 0.26, 0.34)
			# Bordés : complets en bas, arrachés en haut (davantage d'un côté).
			for k in 11:
				var u := 0.12 + k * 0.085
				var manque := 0.1 + 0.75 * u * u + (0.25 if cote > 0.0 else -0.1)
				var troue := sin(s1 * 5.0 + graine) * sin(u * 6.0 + cote * 2.0 + graine) > 0.35
				if troue or hasard.randf() < manque * 0.75:
					continue
				var jeu := Vector3(0, hasard.randf_range(-0.05, 0.05), cote * 0.17)
				piece(st, coque.call(s1, u, cote) + jeu, coque.call(s2 + 0.02, u, cote) + jeu, 0.1, 0.42 * creux / 5.0 + 0.12)
		# Barrots du pont, quelques planches encore dessus.
		if i % 2 == 0 and absf(s1) < 0.85 and not coupe.call(s1) and hasard.randf() < 0.65:
			var b1: Vector3 = coque.call(s1, 0.82, -1.0)
			var b2: Vector3 = coque.call(s1, 0.82, 1.0)
			piece(st, b1, b2, 0.28, 0.28)
			for p in 5:
				if hasard.randf() < 0.4:
					var t := hasard.randf_range(0.12, 0.88)
					var d := b1.lerp(b2, t) + Vector3.UP * 0.2
					piece(st, d, d + Vector3(longueur * 0.075, hasard.randf_range(-0.1, 0.1), 0), 0.34, 0.08)
	# Étrave et beaupré.
	piece(st, coque.call(0.98, 0.0, 1.0), coque.call(0.98, 1.0, 0.0) + Vector3(0.6, creux * 0.25, 0), 0.5, 0.6)
	piece(st, coque.call(0.9, 0.95, 0.0), coque.call(1.0, 1.0, 0.0) + Vector3(longueur * 0.16, creux * 0.6, 0), 0.3, 0.3)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = matiere
	var corps := StaticBody3D.new()
	corps.add_to_group("modele_solide")
	var f := CollisionShape3D.new()
	f.shape = m.mesh.create_trimesh_shape()
	corps.add_child(f)
	m.add_child(corps)
	return m


## Un mât brisé avec sa vergue et un reste de voile en lambeaux.
static func mat(parent: Node3D, t: Transform3D, hauteur: float, matiere: Material, voile: Color, graine: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pas := hauteur / 6.0
	for i in 6:
		piece(st, Vector3(0, i * pas, 0), Vector3(0, (i + 1) * pas, 0), 0.5 - 0.05 * i, 0.5 - 0.05 * i)
	var y := hauteur * 0.78
	var demi := hauteur * 0.3
	piece(st, Vector3(-demi, y, 0.3), Vector3(demi, y + 0.4, 0.3), 0.22, 0.22)
	piece(st, Vector3(-demi * 0.6, hauteur * 0.97, 0.3), Vector3(demi * 0.5, hauteur * 0.94, 0.3), 0.16, 0.16)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = matiere
	m.transform = t
	parent.add_child(m)
	var toile := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(demi * 1.8, hauteur * 0.5)
	plan.subdivide_width = 14
	plan.subdivide_depth = 14
	plan.orientation = PlaneMesh.FACE_Z
	toile.mesh = plan
	toile.position = Vector3(0, y - hauteur * 0.25 + 0.1, 0.4)
	var mt := ShaderMaterial.new()
	mt.shader = preload("res://scenes/world/lambeaux.gdshader")
	mt.set_shader_parameter("teinte", voile)
	mt.set_shader_parameter("graine", float(graine % 17))
	mt.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	toile.material_override = mt
	m.add_child(toile)
