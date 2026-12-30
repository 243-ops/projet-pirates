extends RefCounted
## Écailles de tortue géante : toits du village des Berceurs, plaques sciées de la carrière, costume de Maître Rabot. Une écaille est
## accrochée à son origine, descend vers +Y sur 1 m, large de 1 m, bombée vers +Z.

static var _formes: Array[ArrayMesh] = []
static var _matieres := {}


## `nuit` : elle s'éclaire le soir (regler_nuit). `vive` : sciée depuis peu.
static func matiere(vive := false) -> ShaderMaterial:
	if not _matieres.has(vive):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/ecaille.gdshader")
		m.set_shader_parameter("bruit", preload("res://scripts/atelier.gd")._nuages())
		m.set_shader_parameter("vive", 1.0 if vive else 0.0)
		_matieres[vive] = m
	return _matieres[vive]


static func regler_nuit(n: float) -> void:
	matiere().set_shader_parameter("nuit", n)


## Quatre écailles différentes, partagées.
static func forme(k: int) -> ArrayMesh:
	if _formes.is_empty():
		for i in 4:
			_formes.append(_tailler(i))
	return _formes[posmod(k, 4)]


static func _tailler(k: int) -> ArrayMesh:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 40 + k
	var ton := hasard.randf()
	var ebreche := hasard.randf() * 9.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nu := 8
	var nv := 9
	var point := func(i: int, j: int) -> Vector3:
		var u := float(i) / nu * 2.0 - 1.0
		var v := float(j) / nv
		# Épaules larges, bas arrondi, un peu usé.
		var large := 0.5 * (0.82 + 0.18 * smoothstep(0.0, 0.3, v)) * pow(maxf(1.0 - pow(v, 4.5), 0.0), 0.5)
		var x := u * large
		return Vector3(x, v * (1.0 - 0.05 * u * u + 0.02 * sin(u * 9.0 + ebreche)), 0.13 * (1.0 - u * u) * (0.5 + 0.5 * v) + 0.05 * v * v)
	for i in nu:
		for j in nv:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				st.set_uv(Vector2(float(i + c.x) / nu, float(j + c.y) / nv))
				st.set_uv2(Vector2(ton, 0.0))
				st.add_vertex(point.call(i + c.x, j + c.y))
	st.generate_normals()
	st.index()
	return st.commit()


## Repère d'une écaille accrochée en `p`, qui descend vers `bas` et regarde vers `dehors`.
static func accrochee(p: Vector3, bas: Vector3, dehors: Vector3, long: float, large: float) -> Transform3D:
	var y := bas.normalized()
	var z := (dehors - y * dehors.dot(y)).normalized()
	var x := y.cross(z)
	return Transform3D(Basis(x * large, y * long, z * minf(long, large)), p)
