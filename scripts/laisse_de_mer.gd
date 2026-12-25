extends Node3D
## Ce que la mer laisse sur la plage : coquillages, étoiles de mer, algues, bois flotté et galets.
## Posé au sol par rayon, juste au-dessus de l'eau ; tirage fixe. Tout est dessiné en code (MultiMesh).

@export var rayon := 60.0
@export var graine := 5
@export var sols: PackedStringArray = ["Plage"]
@export var quantite := 1.0


func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var h := RandomNumberGenerator.new()
	h.seed = graine
	_semer(h, _coquillage(), 170, 0.15, 1.1, 0.10, 0.20, [Color(0.95, 0.85, 0.74), Color(0.9, 0.62, 0.5), Color(0.8, 0.72, 0.66)])
	_semer(h, _etoile(), 26, 0.12, 0.6, 0.16, 0.28, [Color(0.85, 0.32, 0.14), Color(0.72, 0.2, 0.2)])
	_semer(h, _algue(), 130, 0.10, 0.45, 0.22, 0.5, [Color(0.1, 0.13, 0.05), Color(0.17, 0.12, 0.05), Color(0.12, 0.18, 0.07)])
	_semer(h, _galet(), 240, 0.10, 1.3, 0.06, 0.2, [Color(0.4, 0.38, 0.35), Color(0.55, 0.5, 0.44), Color(0.28, 0.28, 0.29)])
	_semer(h, _bois_flotte(), 20, 0.25, 1.0, 0.8, 1.9, [Color(0.62, 0.55, 0.47), Color(0.5, 0.43, 0.35)])


func _semer(h: RandomNumberGenerator, forme: Mesh, nombre: int, bas: float, haut: float, petit: float, grand: float, couleurs: Array) -> void:
	var espace := get_world_3d().direct_space_state
	var poses: Array[Transform3D] = []
	nombre = int(nombre * quantite * rayon / 60.0)
	for essai in nombre * 6:
		if poses.size() >= nombre:
			break
		var a := h.randf() * TAU
		var r := rayon * h.randf_range(0.8, 1.06)
		var p := global_position + Vector3(cos(a) * r, 12, sin(a) * r)
		var touche := espace.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 14))
		if touche.is_empty() or touche.position.y < bas or touche.position.y > haut or not String(touche.collider.name) in sols:
			continue
		var n: Vector3 = touche.normal
		var x := n.cross(Vector3.FORWARD).normalized()
		var base := (Basis(x, n, x.cross(n)) * Basis(Vector3.UP, h.randf() * TAU)).scaled_local(Vector3.ONE * h.randf_range(petit, grand))
		poses.append(Transform3D(base, touche.position - global_position))
	if poses.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = forme
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i, poses[i])
		mm.set_instance_color(i, (couleurs[i % couleurs.size()] as Color) * h.randf_range(0.85, 1.1))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	var matiere := StandardMaterial3D.new()
	matiere.vertex_color_use_as_albedo = true
	matiere.vertex_color_is_srgb = true
	matiere.roughness = 0.7
	matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = matiere
	add_child(m)


static func _outil() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	return st


## Coquille en éventail, côtes marquées, bombée.
static func _coquillage() -> Mesh:
	var st := _outil()
	var n := 14
	for i in n:
		var a := lerpf(-1.15, 1.15, float(i) / n)
		var b := lerpf(-1.15, 1.15, float(i + 1) / n)
		var hi := 0.22 if i % 2 == 0 else 0.28
		var hj := 0.28 if i % 2 == 0 else 0.22
		var c := Vector3(0, 0.05, -0.4)
		var m1 := c + Vector3(sin(a) * 0.55, hi, cos(a) * 0.55)
		var m2 := c + Vector3(sin(b) * 0.55, hj, cos(b) * 0.55)
		var e1 := c + Vector3(sin(a), -0.05, cos(a))
		var e2 := c + Vector3(sin(b), -0.05, cos(b))
		for v in [c, m2, m1, m1, m2, e1, m2, e2, e1]:
			st.set_color(Color.WHITE if v != e1 and v != e2 else Color(0.78, 0.7, 0.66))
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _etoile() -> Mesh:
	var st := _outil()
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var ra := 1.0 if i % 2 == 0 else 0.36
		var rb := 0.36 if i % 2 == 0 else 1.0
		for v in [Vector3(0, 0.26, 0), Vector3(cos(b) * rb, 0.02, sin(b) * rb), Vector3(cos(a) * ra, 0.02, sin(a) * ra)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Un petit tas de rubans d'algue.
static func _algue() -> Mesh:
	var st := _outil()
	var h := RandomNumberGenerator.new()
	h.seed = 3
	for r in 26:
		var p := Vector3(h.randf_range(-0.5, 0.5), 0.03 + r * 0.004, h.randf_range(-0.16, 0.16))
		var cap := h.randf() * TAU
		var d := Vector3(cos(cap), 0, sin(cap))
		for s in 6:
			cap += h.randf_range(0.2, 1.3) * (1.0 if r % 2 == 0 else -1.0)
			var d2 := Vector3(cos(cap), 0, sin(cap))
			var q := p + d2 * 0.085
			q.y = 0.02 + r * 0.004 + h.randf() * 0.06
			var l := 0.026 * (1.0 - s / 6.0) + 0.01
			var c1 := Vector3(-d.z, 0, d.x) * l
			var c2 := Vector3(-d2.z, 0, d2.x) * l * 0.85
			for v in [p - c1, p + c1, q + c2, p - c1, q + c2, q - c2]:
				st.add_vertex(v)
			p = q
			d = d2
	st.generate_normals()
	return st.commit()


static func _galet() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 0.55
	s.radial_segments = 10
	s.rings = 5
	return s


## Une branche tordue, blanchie par le sel, avec un moignon.
static func _bois_flotte() -> Mesh:
	var st := _outil()
	for branche in [[Vector3(-0.5, 0.04, 0), Vector3(0.5, 0.07, 0.1), 0.055, 0.12], [Vector3(0.05, 0.06, 0.02), Vector3(0.3, 0.2, -0.22), 0.03, 0.03]]:
		var avant := []
		for i in 9:
			var s := i / 8.0
			var c: Vector3 = (branche[0] as Vector3).lerp(branche[1], s) + Vector3(0, sin(s * 5.0) * 0.02, sin(s * PI) * branche[3])
			var r: float = branche[2] * lerpf(1.0, 0.35, s) * (1.0 + 0.18 * sin(i * 2.7))
			var anneau := []
			for k in 8:
				var a := TAU * k / 7.0
				anneau.append(c + Vector3(0, cos(a), sin(a)) * r)
			if not avant.is_empty():
				for k in 7:
					st.set_color(Color.WHITE if k % 2 == 0 else Color(0.72, 0.7, 0.68))
					for v in [avant[k], avant[k + 1], anneau[k], avant[k + 1], anneau[k + 1], anneau[k]]:
						st.add_vertex(v)
			avant = anneau
	st.generate_normals()
	return st.commit()
