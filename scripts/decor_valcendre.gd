extends Node3D
## Le volcan de Valcendre (nœud « Decor » du royaume) : lac de lave, coulée jusqu'à la mer, panaches, Chéneau de feu qui mène la lave
## au palais-forge, aqueduc des Cent-Marches, évents de vapeur. La lave brûle qui marche dedans.

const Donnees := preload("res://scripts/valcendre.gd")
const Batisses := preload("res://scripts/batisses_valcendre.gd")
const Event := preload("res://scripts/event_vapeur.gd")
const LAC_DE_LAVE := 110.0
const LARGE := 9.0
const TRONCON := 27.0

var royaume: Node3D

var _sol: Node
var _a_batir: Array[Callable] = []
var _brulure := 0.0
var _trace: PackedVector3Array = []


func _ready() -> void:
	_sol = royaume.terrain
	_lac()
	_coulee()
	_panache()
	for i in Donnees.EVENTS.size():
		var e: Node3D = Event.new()
		e.name = "Event%d" % (i + 1)
		e.numero = i
		var p: Vector3 = Donnees.EVENTS[i]
		e.position = Vector3(p.x, _sol.altitude(p.x, p.z), p.z)
		add_child(e)
	# Les ouvrages de pierre se bâtissent un par image, pour ne pas figer l'arrivée.
	_ouvrage(Donnees.CHENEAU[0], Donnees.CHENEAU[1], false)
	_ouvrage(Donnees.AQUEDUC[0], Donnees.AQUEDUC[1], true)


func _process(delta: float) -> void:
	if not _a_batir.is_empty():
		_a_batir.pop_front().call()
	_bruler(delta)


## Un lac de lave au fond du cratère.
func _lac() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/lave.gdshader")
	m.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	var disque := CylinderMesh.new()
	disque.top_radius = Donnees.CRATERE + 3.0
	disque.bottom_radius = disque.top_radius
	disque.height = 0.2
	disque.material = m
	var lac := MeshInstance3D.new()
	lac.name = "LacDeLave"
	lac.mesh = disque
	lac.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lac.position = Vector3(Donnees.VOLCAN.x, LAC_DE_LAVE, Donnees.VOLCAN.y)
	add_child(lac)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.36, 0.1)
	l.light_energy = 9.0
	l.omni_range = 62.0
	l.position = lac.position + Vector3.UP * 14.0
	add_child(l)


## Le ruban de lave, du cratère à la mer, posé dans son lit.
func _coulee() -> void:
	var c := Curve2D.new()
	var points: Array = Donnees.COULEE
	for i in points.size():
		var p: Vector2 = points[i]
		var t := Vector2.ZERO
		if i > 0 and i < points.size() - 1:
			t = (points[i + 1] - points[i - 1]) * 0.18
		c.add_point(p, -t, t)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(c.get_baked_length() / 2.5)
	const COLONNES := 6
	var haut := 1000.0
	for i in n + 1:
		var d := c.get_baked_length() * i / n
		var p := c.sample_baked(d)
		var q := c.sample_baked(minf(d + 1.0, c.get_baked_length())) - c.sample_baked(maxf(d - 1.0, 0.0))
		var cote := q.normalized().orthogonal()
		var fond := 1000.0
		for k in 5:
			var b := p + cote * (k - 2) * 1.6
			fond = minf(fond, _sol.altitude(b.x, b.y))
		haut = minf(haut, maxf(fond + 1.0, -0.6))  # la lave ne remonte jamais
		_trace.append(Vector3(p.x, haut, p.y))
		for k in COLONNES + 1:
			var u := float(k) / COLONNES
			var b := p + cote * (u - 0.5) * LARGE
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(u, d))
			st.add_vertex(Vector3(b.x, maxf(haut, _sol.altitude(b.x, b.y) + 0.12) + 0.22 * (1.0 - pow(absf(u - 0.5) * 2.0, 2.0)), b.y))
		if i > 0:
			for k in COLONNES:
				var a := (i - 1) * (COLONNES + 1) + k
				var b := a + COLONNES + 1
				for v in [a, a + 1, b, b, a + 1, b + 1]:
					st.add_index(v)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "Coulee"
	m.mesh = st.commit()
	var lave: ShaderMaterial = Batisses.lave(LARGE, 0.45, 0.5).duplicate()
	lave.render_priority = 0
	m.material_override = lave
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	for i in range(8, _trace.size(), 11):
		var l := Batisses.lueur(3.2, 20.0)
		l.position = _trace[i] + Vector3.UP * 3.0
		add_child(l)
	# Là où la lave entre dans la mer : un grand nuage de vapeur.
	for p in _trace:
		if p.y < 0.4:
			var v := Batisses.fumee(7.0, 34.0, Color(0.93, 0.92, 0.9, 0.3), 22, 1.2)
			v.position = Vector3(p.x, 0.0, p.z)
			v.emission_sphere_radius = 6.0
			add_child(v)
			break


func _panache() -> void:
	for c: Array in [[Donnees.VOLCAN, 122.0, 34.0, 230.0, 64, 0.72], [Vector2(28, -262), 60.0, 7.0, 60.0, 14, 0.25], [Vector2(292, 142), 54.0, 6.0, 50.0, 12, 0.22]]:
		var ou: Vector2 = c[0]
		var f := Batisses.fumee(c[2], c[3], Color(0.13, 0.11, 0.11, c[5]), c[4], 1.6)
		f.position = Vector3(ou.x, c[1], ou.y)
		f.emission_sphere_radius = c[2] * 0.5
		f.lifetime = c[3] / 4.0
		f.preprocess = f.lifetime
		f.initial_velocity_min = 3.4
		f.initial_velocity_max = 4.6
		add_child(f)
	# Le pied du panache, éclairé par en dessous : on voit de loin que la montagne vit.
	var lueur := Batisses.fumee(20.0, 46.0, Color(0.95, 0.3, 0.08, 0.16), 40, 0.8)
	lueur.position = Vector3(Donnees.VOLCAN.x, 116.0, Donnees.VOLCAN.y)
	lueur.emission_sphere_radius = 24.0
	add_child(lueur)


func _ouvrage(a: Vector3, b: Vector3, eau: bool) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / TRONCON))
	for i in n:
		_a_batir.append(_troncon.bind(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), eau))


func _troncon(a: Vector3, b: Vector3, eau: bool) -> void:
	var o := Vector3(a.x, 0, a.z)
	var t: Node3D = Batisses.creer("viaduc", {"palette": Donnees.PALETTE, "a": a - o, "b": b - o, "eau": eau, "large": 1.6 if eau else 2.8,
		"sol": func(x: float, z: float) -> float: return _sol.altitude(x + o.x, z + o.z)})
	t.position = o
	add_child(t)
	if not eau:
		var l := Batisses.lueur(2.6, 17.0)
		l.position = a.lerp(b, 0.5) + Vector3.UP * 2.0
		add_child(l)


## Le joueur brûle dans le lac, dans la coulée et dans la rigole du viaduc.
func _bruler(delta: float) -> void:
	_brulure -= delta
	if _brulure > 0.0:
		return
	_brulure = 0.25
	var joueur: Node3D = get_tree().get_first_node_in_group("player")
	if joueur == null:
		return
	var p := to_local(joueur.global_position)
	if absf(p.x) > 420.0 or absf(p.z) > 420.0 or p.y > 130.0:
		return
	if _dans_la_lave(p):
		_brulure = 0.7
		joueur.subir_degats(12, joueur.global_position)
		GameState.afficher_message("La lave ! Sors de là !")


func _dans_la_lave(p: Vector3) -> bool:
	if Vector2(p.x, p.z).distance_to(Donnees.VOLCAN) < Donnees.CRATERE + 2.0 and p.y < LAC_DE_LAVE + 0.6:
		return true
	for i in range(0, _trace.size() - 2, 2):
		var q := Geometry3D.get_closest_point_to_segment(p, _trace[i], _trace[i + 2])
		if Vector2(p.x - q.x, p.z - q.z).length() < LARGE * 0.4 and absf(p.y - q.y) < 1.3:
			return true
	var v := Geometry3D.get_closest_point_to_segment(p, Donnees.CHENEAU[0], Donnees.CHENEAU[1])
	return Vector2(p.x - v.x, p.z - v.z).length() < 1.4 and absf(p.y - v.y) < 0.7
