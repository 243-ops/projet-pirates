extends RefCounted
## Prismes dessinés en code : cristaux de glace, orgues de basalte, aiguilles d'obsidienne.


static func _prisme(st: SurfaceTool, base: Vector3, axe: Vector3, rayon: float, hauteur: float, pointe: float, tourne: float, cotes := 6) -> void:
	var u := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.8 else Vector3.FORWARD).normalized()
	var v := axe.cross(u).normalized()
	var haut := hauteur * (1.0 - pointe)
	var sommet := base + axe * hauteur + (u * cos(tourne * 3.0) + v * sin(tourne * 3.0)) * rayon * 0.25 * float(pointe > 0.0)
	for k in cotes:
		var d1 := u * cos(tourne + TAU * k / cotes) + v * sin(tourne + TAU * k / cotes)
		var d2 := u * cos(tourne + TAU * (k + 1) / cotes) + v * sin(tourne + TAU * (k + 1) / cotes)
		var g := 1.0 + 0.16 * sin(tourne * 7.0 + k * 2.4)
		var g2 := 1.0 + 0.16 * sin(tourne * 7.0 + ((k + 1) % cotes) * 2.4)
		var b1 := base + d1 * rayon * g
		var b2 := base + d2 * rayon * g2
		var h1 := base + axe * haut * (1.0 + 0.05 * (g - 1.0)) + d1 * rayon * g * 0.86
		var h2 := base + axe * haut * (1.0 + 0.05 * (g2 - 1.0)) + d2 * rayon * g2 * 0.86
		_face(st, [b1, b2, h2, h1], [0.0, 0.0, 0.7, 0.7], d1 + d2)
		_face(st, [h1, h2, sommet], [0.7, 0.7, 1.0], (d1 + d2) * 0.5 + axe * (1.0 if pointe > 0.0 else 50.0))


static func _face(st: SurfaceTool, p: Array, hauts: Array, vers: Vector3) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	var envers := n.dot(vers) < 0.0
	if envers:
		n = -n
	for t in ([[0, 1, 2]] if p.size() == 3 else [[0, 1, 2], [0, 2, 3]]):
		for k in ([t[0], t[1], t[2]] if envers else [t[0], t[2], t[1]]):
			st.set_normal(n)
			st.set_uv(Vector2(0, hauts[k]))
			st.add_vertex(p[k])


static func _objet(st: SurfaceTool, matiere: Material, solide: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = matiere
	if solide:
		var corps := StaticBody3D.new()
		corps.add_to_group("modele_solide")
		var f := CollisionShape3D.new()
		f.shape = m.mesh.create_trimesh_shape()
		corps.add_child(f)
		m.add_child(corps)
	return m


## Une gerbe de cristaux pointus : un grand au milieu, des plus petits penchés autour.
static func gerbe(nombre: int, hauteur: float, matiere: Material, graine: int) -> MeshInstance3D:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nombre:
		var a := hasard.randf() * TAU
		var loin := 0.0 if i == 0 else hasard.randf_range(0.4, 1.0)
		var h := hauteur * (1.0 if i == 0 else hasard.randf_range(0.3, 0.75) * (1.15 - loin * 0.4))
		var axe := Vector3(cos(a) * loin * 0.62, 1.0, sin(a) * loin * 0.62).normalized()
		_prisme(st, Vector3(cos(a), 0, sin(a)) * loin * hauteur * 0.17 - axe * 0.6, axe, h * hasard.randf_range(0.1, 0.15), h + 0.6,
			hasard.randf_range(0.2, 0.36), a * 5.0)
	return _objet(st, matiere, true)


## Orgues : des colonnes à six côtés serrées les unes contre les autres, comme un escalier de géant.
static func orgues(rayon: float, hauteur: float, matiere: Material, graine: int) -> MeshInstance3D:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var bruit := FastNoiseLite.new()
	bruit.seed = graine
	bruit.frequency = 0.16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const R := 0.62
	var n := int(rayon / R)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := Vector2(i * R * 1.5, (j + 0.5 * (i & 1)) * R * 1.732)
			var e := p.length() / rayon
			if e > 1.0 + 0.2 * bruit.get_noise_2d(p.x * 3.0, p.y * 3.0):
				continue
			var h := hauteur * (1.0 - smoothstep(0.15, 1.05, e)) * (0.8 + 0.7 * bruit.get_noise_2d(p.x, p.y)) + hasard.randf_range(-0.1, 0.35)
			if h < 0.15:
				continue
			_prisme(st, Vector3(p.x, -1.5, p.y), Vector3.UP, R * 1.02, h + 1.5, 0.0, 0.0)
	return _objet(st, matiere, true)
