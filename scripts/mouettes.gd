extends Node3D
## Les mouettes (réglées d'origine pour le Récif) : une bande qui tourne autour de l'aiguille, d'autres posées sur les corniches, les rochers et le
## sable, qui s'envolent quand on approche et reviennent plus tard ; et leurs nids. Tout est dessiné en code.

const EFFET := "res://scenes/world/mouette.gdshader"
const ENVERGURE := 0.62
const BLANC := Color(0.82, 0.82, 0.8)
const GRIS := Color(0.36, 0.4, 0.45)
const NOIR := Color(0.03, 0.03, 0.035)
const JAUNE := Color(0.85, 0.5, 0.06)
const PATTE := Color(0.7, 0.36, 0.3)
## La bande tourne autour de `axe`. Les `perchees` premières se posent en hauteur près de lui, les autres entre `rive.x` et `rive.y`.
@export var axe := Vector3(-12, 0, -14)
@export var en_vol := 16
@export var posees := 15
@export var perchees := 7
@export var rive := Vector2(18, 34)
## Nids au sol : x, z.
@export var nids: Array[Vector2] = [Vector2(-19.4, -11.2), Vector2(-10.6, -20.2), Vector2(-17.6, -5.2), Vector2(-4.4, -16.6), Vector2(6.6, -12.4)]

var oiseaux: Array = []
var _hasard := RandomNumberGenerator.new()
static var _formes := {}


func _ready() -> void:
	_hasard.seed = 71
	_lancer_la_bande()
	for i in 4:
		await get_tree().physics_frame
	for essai in 220:
		if oiseaux.size() >= posees:
			break
		var ou := Vector2.from_angle(_hasard.randf() * TAU)
		# D'abord les corniches, puis n'importe où sur l'île.
		var p := Vector3(axe.x, 0, axe.z) + Vector3(ou.x, 0, ou.y) * _hasard.randf_range(0.0, 7.5) if oiseaux.size() < perchees else Vector3(ou.x, 0, ou.y) * _hasard.randf_range(rive.x, rive.y)
		var sol := _sol(p)
		if sol.is_empty() or sol.normal.y < 0.72 or sol.position.y < 0.25 or oiseaux.size() < perchees and sol.position.y < 3.0:
			continue
		var m := MeshInstance3D.new()
		m.mesh = forme(false)
		m.material_override = _matiere(0.0)
		m.visibility_range_end = 95.0
		m.position = to_local(sol.position)
		m.rotation.y = _hasard.randf() * TAU
		add_child(m)
		oiseaux.append({"vue": m, "nid": m.position, "etat": "posee", "temps": _hasard.randf_range(1.0, 5.0), "cap": Vector3.ZERO})
	for n in nids:
		var sol := _sol(Vector3(n.x, 0, n.y))
		if not sol.is_empty():
			var nid := MeshInstance3D.new()
			nid.mesh = _nid()
			nid.position = to_local(sol.position)
			nid.rotation.y = n.x
			nid.visibility_range_end = 40.0
			add_child(nid)


func _sol(p: Vector3) -> Dictionary:
	var g := to_global(p)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * 40.0, g + Vector3.DOWN * 3.0, 1))


func _matiere(ardeur: float, bande := false) -> ShaderMaterial:
	var cle := [ardeur, bande]
	if not _formes.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load(EFFET)
		m.set_shader_parameter("ardeur", ardeur)
		m.set_shader_parameter("en_bande", bande)
		_formes[cle] = m
	return _formes[cle]


func _lancer_la_bande() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = forme(true)
	mm.instance_count = en_vol
	for i in en_vol:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _hasard.randf_range(0.92, 1.12)), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(_hasard.randf_range(8.0, 21.0), _hasard.randf(), float(i % 3 > 0), _hasard.randf_range(9.0, 29.0)))
	var vue := MultiMeshInstance3D.new()
	vue.name = "Bande"
	vue.multimesh = mm
	vue.material_override = _matiere(0.0, true)
	vue.position = axe
	vue.custom_aabb = AABB(Vector3(-26, 0, -26), Vector3(52, 34, 52))
	vue.visibility_range_end = 260.0
	add_child(vue)


func _process(delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or global_position.distance_squared_to(joueur.global_position) > 90.0 * 90.0:
		return
	var ici := to_local(joueur.global_position)
	for o in oiseaux:
		var vue: MeshInstance3D = o["vue"]
		o["temps"] -= delta
		if o["etat"] == "posee":
			if ici.distance_squared_to(vue.position) < 36.0:
				# Elle décolle à l'opposé du pirate, vers le large.
				var fuite: Vector3 = (vue.position - ici) * Vector3(1, 0, 1)
				o["cap"] = (fuite.normalized() + Vector3(_hasard.randf_range(-0.5, 0.5), 0.75, _hasard.randf_range(-0.5, 0.5))).normalized()
				o["etat"] = "envol"
				o["temps"] = _hasard.randf_range(7.0, 10.0)
				vue.mesh = forme(true)
				vue.material_override = _matiere(1.0)
				if _hasard.randf() < 0.5:
					Sons.jouer("mouette", vue.global_position)
			elif o["temps"] < 0.0:
				# Un petit pas, un regard ailleurs.
				o["temps"] = _hasard.randf_range(1.5, 6.0)
				var tour := vue.rotation.y + _hasard.randf_range(-0.9, 0.9)
				create_tween().tween_property(vue, "rotation:y", tour, 0.25)
		elif o["etat"] == "envol":
			var cap: Vector3 = o["cap"]
			cap.y = lerpf(cap.y, 0.12, delta * 0.3)
			o["cap"] = cap.rotated(Vector3.UP, delta * 0.12)
			vue.position += o["cap"] * 8.5 * delta
			vue.look_at_from_position(vue.global_position, vue.global_position + o["cap"] * Vector3(1, 0.4, 1))
			if o["temps"] < 0.0:
				vue.visible = false
				o["etat"] = "loin"
				o["temps"] = _hasard.randf_range(25.0, 50.0)
		elif o["temps"] < 0.0 and ici.distance_to(o["nid"]) > 16.0:
			o["etat"] = "posee"
			vue.position = o["nid"]
			vue.rotation = Vector3(0, _hasard.randf() * TAU, 0)
			vue.mesh = forme(false)
			vue.material_override = _matiere(0.0)
			vue.visible = true


# --- Dessin -------------------------------------------------------------------------------------

## L'oiseau, tête vers -Z ; en vol (ailes ouvertes, pattes rentrées) ou posé.
static func forme(en_vol: bool) -> Mesh:
	if _formes.has(en_vol):
		return _formes[en_vol]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var haut := 0.0 if en_vol else 0.2
	var penche := Basis(Vector3.RIGHT, 0.0 if en_vol else 0.2)
	var place := func(p: Vector3) -> Vector3: return penche * p + Vector3(0, haut, 0)
	# Corps : profil le long du dos, de la queue au cou.
	var corps := [Vector3(0.012, 0.0, 0.2), Vector3(0.045, 0.004, 0.14), Vector3(0.072, -0.004, 0.05), Vector3(0.078, -0.01, -0.04), Vector3(0.062, 0.0, -0.12), Vector3(0.042, 0.016, -0.17), Vector3(0.03, 0.03, -0.2)]
	_boudin(st, corps, BLANC, place)
	# Cou et tête : tendus en vol, relevés au repos.
	var tete := Vector3(0, 0.036, -0.245) if en_vol else Vector3(0, 0.1, -0.2)
	if not en_vol:
		_boudin(st, [Vector3(0.05, 0.0, -0.12), Vector3(0.042, 0.04, -0.16), Vector3(0.036, 0.075, -0.185), Vector3(0.036, 0.1, -0.2)], BLANC, place)
	_boule(st, tete, Vector3(0.036, 0.035, 0.046), BLANC, place)
	for c in [-1.0, 1.0]:
		_boule(st, tete + Vector3(c * 0.031, 0.008, -0.016), Vector3.ONE * 0.007, NOIR, place)
	_boudin(st, [Vector3(0.013, tete.y - 0.002, tete.z - 0.038), Vector3(0.009, tete.y - 0.004, tete.z - 0.07), Vector3(0.002, tete.y - 0.016, tete.z - 0.092)], JAUNE, place)
	# Queue en éventail.
	_plaque(st, [Vector3(-0.022, 0.006, 0.17), Vector3(0.022, 0.006, 0.17), Vector3(0.055, 0.002, 0.29), Vector3(-0.055, 0.002, 0.29)], BLANC, place)
	for c in [-1.0, 1.0]:
		if en_vol:
			_aile(st, c, place)
		else:
			_aile_pliee(st, c, place)
			for k in [[Vector3(c * 0.03, 0.15, 0.0), Vector3(c * 0.032, 0.005, 0.0)], [Vector3(c * 0.032, 0.005, 0.01), Vector3(c * 0.034, 0.002, -0.05)], [Vector3(c * 0.032, 0.005, 0.01), Vector3(c * 0.055, 0.002, -0.04)], [Vector3(c * 0.032, 0.005, 0.01), Vector3(c * 0.013, 0.002, -0.04)]]:
				var de: Vector3 = k[0]
				var a: Vector3 = k[1]
				var cote := (a - de).cross(Vector3(0.3, 1, 0.5)).normalized() * 0.005
				var plat := func(p: Vector3) -> Vector3: return p
				_plaque(st, [de - cote, de + cote, a + cote, a - cote], PATTE, plat)
	st.generate_normals()
	_formes[en_vol] = st.commit()
	return _formes[en_vol]


static func _point(st: SurfaceTool, p: Vector3, c: Color, bout := 0.0) -> void:
	st.set_color(c)
	st.set_uv2(Vector2(bout, 0))
	st.add_vertex(p)


static func _plaque(st: SurfaceTool, p: Array, c: Color, place: Callable) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		_point(st, place.call(p[i]), c)


## Suite d'anneaux : (rayon, y, z).
static func _boudin(st: SurfaceTool, anneaux: Array, c: Color, place: Callable) -> void:
	const N := 10
	for i in anneaux.size() - 1:
		for k in N:
			var coin := func(j: int, l: int) -> Vector3:
				var a: Vector3 = anneaux[j]
				var t := TAU * l / N
				return place.call(Vector3(cos(t) * a.x, a.y + sin(t) * a.x * 0.92, a.z))
			var q := [coin.call(i, k), coin.call(i, k + 1), coin.call(i + 1, k + 1), coin.call(i + 1, k)]
			for l in [0, 2, 1, 0, 3, 2]:
				_point(st, q[l], c)


static func _boule(st: SurfaceTool, centre: Vector3, r: Vector3, c: Color, place: Callable) -> void:
	var coin := func(i: int, j: int) -> Vector3:
		var a := PI * i / 6.0
		var b := TAU * j / 9.0
		return place.call(centre + Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * r)
	for i in 6:
		for j in 9:
			var q := [coin.call(i, j), coin.call(i, j + 1), coin.call(i + 1, j + 1), coin.call(i + 1, j)]
			for l in [0, 1, 2, 0, 2, 3]:
				_point(st, q[l], c)


## Aile ouverte : étroite, coudée au poignet, bout noir.
static func _aile(st: SurfaceTool, cote: float, place: Callable) -> void:
	# Distance à l'épaule, bord d'attaque (z), bord de fuite (z).
	var coupes := [Vector3(0.0, -0.09, 0.075), Vector3(0.12, -0.12, 0.07), Vector3(0.26, -0.135, 0.05), Vector3(0.38, -0.095, 0.055), Vector3(0.5, -0.035, 0.07), Vector3(0.58, 0.02, 0.082), Vector3(ENVERGURE, 0.075, 0.09)]
	for i in coupes.size() - 1:
		for k in 3:
			var coin := func(j: int, t: float) -> Vector3:
				var c: Vector3 = coupes[j]
				return place.call(Vector3(cote * (c.x + 0.045), 0.03 + 0.022 * sin(t * PI) * (1.0 - c.x), lerpf(c.y, c.z, t)))
			var a := k / 3.0
			var b := (k + 1) / 3.0
			var teinte := NOIR if coupes[i].x > 0.45 else (BLANC if k == 2 else GRIS)
			var q := [[coin.call(i, a), coupes[i].x], [coin.call(i + 1, a), coupes[i + 1].x], [coin.call(i + 1, b), coupes[i + 1].x], [coin.call(i, b), coupes[i].x]]
			for l in ([0, 1, 2, 0, 2, 3] if cote > 0.0 else [0, 2, 1, 0, 3, 2]):
				_point(st, q[l][0], teinte, q[l][1])


## Aile repliée contre le flanc, dont la pointe noire dépasse la queue.
static func _aile_pliee(st: SurfaceTool, cote: float, place: Callable) -> void:
	var coupes := [[-0.11, 0.028, 0.035], [-0.04, 0.045, 0.062], [0.05, 0.045, 0.06], [0.14, 0.034, 0.036], [0.22, 0.026, 0.018], [0.32, 0.018, 0.004]]
	for i in coupes.size() - 1:
		for k in 4:
			var coin := func(j: int, t: float) -> Vector3:
				var c: Array = coupes[j]
				var a := lerpf(1.35, -0.45, t)
				var large: float = 0.084 if j in [1, 2] else (0.066 if j in [0, 3] else 0.03)
				return place.call(Vector3(cote * cos(a) * large, c[1] * 0.4 + sin(a) * (0.05 + c[2] * 0.5), c[0]))
			var q := [coin.call(i, k / 4.0), coin.call(i + 1, k / 4.0), coin.call(i + 1, (k + 1) / 4.0), coin.call(i, (k + 1) / 4.0)]
			for l in ([0, 1, 2, 0, 2, 3] if cote > 0.0 else [0, 2, 1, 0, 3, 2]):
				_point(st, q[l], NOIR if i >= 3 else GRIS)


## Un nid : brindilles et algues sèches en couronne, trois œufs tachetés.
static func _nid() -> Mesh:
	if _formes.has("nid"):
		return _formes["nid"]
	var h := RandomNumberGenerator.new()
	h.seed = 6
	var a = preload("res://scripts/atelier.gd").new()
	var pailles := [a._unie(Color(0.34, 0.27, 0.16), 0.95, 0.0), a._unie(Color(0.22, 0.17, 0.1), 0.95, 0.0), a._unie(Color(0.42, 0.36, 0.24), 0.95, 0.0)]
	for i in 150:
		var t := h.randf() * TAU
		var r := h.randf_range(0.12, 0.22)
		var p := Vector3(cos(t) * r, h.randf_range(0.0, 0.09) * (1.0 - absf(r - 0.17) * 9.0) + 0.015, sin(t) * r)
		var sens := Vector3(-sin(t), h.randf_range(-0.2, 0.25), cos(t)).rotated(Vector3.UP, h.randf_range(-0.5, 0.5)) * h.randf_range(0.05, 0.13)
		a._tube(pailles[i % 3], p - sens, p + sens, 0.0045, 0.002, 4)
	a._tour(pailles[1], [Vector2(0.19, 0.0), Vector2(0.15, 0.03), Vector2(0.0, 0.018)], Transform3D.IDENTITY, 12)
	var oeuf: Material = a._unie(Color(0.42, 0.44, 0.32), 0.6, 0.0)
	for i in 3:
		var t := TAU * i / 3.0
		a._tour(oeuf, [Vector2(0, -0.03), Vector2(0.017, -0.022), Vector2(0.024, 0.0), Vector2(0.018, 0.022), Vector2(0, 0.036)], Transform3D(Basis(Vector3(cos(t), 0, sin(t)), 1.3), Vector3(cos(t) * 0.034, 0.042, sin(t) * 0.034)), 10)
	_formes["nid"] = a._fondre()
	return _formes["nid"]
