extends RefCounted
## Fabrique des objets « tournés » (poteries, pieds de table, bouteilles…) à partir d'un profil :
## une liste de points (rayon, hauteur), du bas vers le haut.


static func forme(profil: Array, cotes := 20) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profil.size() - 1:
		var p1: Vector2 = profil[i]
		var p2: Vector2 = profil[i + 1]
		var d := (p2 - p1).normalized()
		for k in cotes:
			var coins := []
			for e in [[k, p1], [k + 1, p1], [k, p2], [k + 1, p2]]:
				var a: float = TAU * e[0] / cotes
				coins.append([Vector3(cos(a) * d.y, -d.x, sin(a) * d.y), Vector3(cos(a) * e[1].x, e[1].y, sin(a) * e[1].x),
					Vector2(float(e[0]) / cotes, e[1].y)])
			for c in [0, 1, 2, 1, 3, 2]:
				st.set_normal(coins[c][0])
				st.set_uv(coins[c][2])
				st.add_vertex(coins[c][1])
	return st.commit()


static func objet(parent: Node, profil: Array, matiere: Material, position := Vector3.ZERO, cotes := 20) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forme(profil, cotes)
	m.material_override = matiere
	m.position = position
	parent.add_child(m)
	return m
