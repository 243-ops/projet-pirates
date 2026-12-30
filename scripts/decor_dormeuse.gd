extends "res://scripts/decor_mycelia.gd"
## Nature de la Vieille Dormeuse : mousse, fougères et fleurs dans les joints de la carapace, vieux arbres accrochés aux écailles, palmiers,
## blocs et herbes de dune sur la plage qui fait le tour.

const Carapace := preload("res://scripts/carapace.gd")
const Palmier := preload("res://scripts/palmier.gd")
const PLAN_DORMEUSE := preload("res://assets/textures/dormeuse_sol.png")
const LARGE_DORMEUSE := 136.0
const CAILLOUX := [["namaqualand_boulder_02", 0, 1.1], ["rock_moss_set_01", 0, 1.1], ["boulder_01", 0, 1.0], ["namaqualand_boulder_04", 0, 1.1], ["rock_moss_set_02", 0, 1.2], ["rock_moss_set_01", 3, 1.1]]
## Arbres de la carapace, dans les joints : repère de la tortue (x, z), modèle, hauteur.
const VIEUX_ARBRES := [[19.5, 0.8, "island_tree_03", 5.6], [16.6, 9.0, "island_tree_01", 4.6], [-19.4, -1.0, "island_tree_03", 6.2], [0.2, 16.5, "island_tree_02", 4.6], [-22.5, 9.0, "island_tree_03", 4.8],
	[13.2, 15.0, "island_tree_03", 4.2], [-13.4, -13.2, "island_tree_01", 5.0], [20.6, -9.6, "island_tree_03", 5.0], [7.0, -11.6, "island_tree_02", 3.6], [-7.0, 24.0, "island_tree_03", 4.4], [26.5, 10.0, "island_tree_01", 3.8]]


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_DORMEUSE.get_image()
	_zones = Lieux.zones("dormeuse")
	_hasard.seed = 1100
	_teintes = [Color(0.95, 0.95, 0.72), Color(1.0, 0.86, 0.6)]
	_semer_blocs()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_mousser()
	_planter_vieux_arbres()
	_planter_palmiers()
	_semer_carapace()
	_semer_plage()
	for cle: Array in _semis:
		var v := Nature.variantes(cle[0], cle[1])
		Nature.semer(self, v[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


## Distance (0 au milieu, 1 au bord de la carapace).
func _dos(x: float, z: float) -> float:
	return (Carapace.dans(Vector2(x, z)) / Carapace.DEMI).length()


func _semer_blocs() -> void:
	var liste := []
	for essai in 600:
		if liste.size() >= 30:
			break
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(34.0, 62.0)
		var x := cos(a) * r
		var z := sin(a) * r
		var c: Array = CAILLOUX[_hasard.randi() % CAILLOUX.size()]
		if _dos(x, z) < 1.05 or plan(_plan, x, z, LARGE_DORMEUSE).r > 0.05 or _pris(x, z, 1.2) or _haut(x, z) < -0.3:
			continue
		if liste.any(func(b: Array) -> bool: return Vector2(b[2] - x, b[3] - z).length() < 2.6):
			continue
		liste.append([c[0], c[1], x, z, 0.25, _hasard.randf() * 360.0, c[2] * _hasard.randf_range(0.55, 1.3)])
	_poser_rochers(liste)


func _tronc_solide(arbre: Node3D, r: float) -> void:
	var corps := StaticBody3D.new()
	corps.add_to_group("modele_solide")
	var forme := CollisionShape3D.new()
	forme.shape = CylinderShape3D.new()
	forme.shape.radius = r
	forme.shape.height = 2.4
	forme.position.y = 1.2
	corps.add_child(forme)
	arbre.add_child(corps)


func _planter_vieux_arbres() -> void:
	for v: Array in VIEUX_ARBRES:
		var p := Carapace.ici(Vector2(v[0], v[1]))
		var arbre := Nature.arbre(v[2], v[3] * _hasard.randf_range(0.92, 1.1))
		# Ils poussent un peu de travers, vers le dehors.
		var dehors := Vector3(p.x, 0, p.y).normalized()
		arbre.transform = Transform3D(Basis(Vector3.UP.cross(dehors).normalized(), _hasard.randf_range(0.05, 0.2)) * Basis(Vector3.UP, _hasard.randf() * TAU), _ile + Vector3(p.x, _haut(p.x, p.y) - 0.15, p.y))
		add_child(arbre)
		_tronc_solide(arbre, 0.2)
		for i in 5:
			_planter("fern_02", p.x + _hasard.randfn(0, 0.8), p.y + _hasard.randfn(0, 0.8), _hasard.randf_range(0.7, 1.2), 70.0)


func _planter_palmiers() -> void:
	var poses: Array[Vector2] = []
	for essai in 700:
		if poses.size() >= 15:
			break
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(36.0, 57.0)
		var p := Vector2(cos(a) * r, sin(a) * r)
		var y := _haut(p.x, p.y)
		if y < 0.75 or _dos(p.x, p.y) < 1.09 or _pris(p.x, p.y, 1.0) or plan(_plan, p.x, p.y, LARGE_DORMEUSE).r > 0.25 or poses.any(func(q: Vector2) -> bool: return q.distance_to(p) < 3.4):
			continue
		var pied := Node3D.new()
		pied.name = "Palmier"
		pied.add_child(Palmier.creer(_hasard.randi() % 100, _hasard.randf_range(5.0, 8.5)))
		pied.position = _ile + Vector3(p.x, y - 0.12, p.y)
		pied.rotation.y = _hasard.randf() * TAU
		add_child(pied, true)
		_tronc_solide(pied, 0.22)
		poses.append(p)


## La vie s'accroche dans les joints : mousse épaisse, fougères, chélidoines ; quelques buissons ras sur les écailles.
func _semer_carapace() -> void:
	for i in 5200:
		var q := Vector2(_hasard.randf_range(-38.0, 38.0), _hasard.randf_range(-33.0, 33.0))
		var e := (q / Carapace.DEMI).length()
		if e > 0.985 or Carapace.reste(q) < 0.95:
			continue
		var p := Carapace.ici(q)
		var c := plan(_plan, p.x, p.y, LARGE_DORMEUSE)
		if c.r > 0.2 or not _libre(p.x, p.y, -2.2):
			continue
		var j := Carapace.joint(q)
		var d := _hasard.randf()
		if j < 1.2:
			if d < 0.5:
				_planter("moss_01", p.x, p.y, _hasard.randf_range(9.0, 17.0), 55.0, false, "", 0.9)
			elif d < 0.72:
				_planter("fern_02", p.x, p.y, _hasard.randf_range(0.5, 1.1), 65.0)
			elif d < 0.86:
				_planter("celandine_01", p.x, p.y, _hasard.randf_range(1.0, 1.6), 45.0)
			elif d < 0.93:
				_planter("shrub_sorrel_01", p.x, p.y, _hasard.randf_range(2.2, 4.0), 50.0)
			elif d < 0.95:
				_planter("shrub_02", p.x, p.y, _hasard.randf_range(0.5, 0.9), 110.0, true)
		elif c.g > 0.35 and d < 0.4:
			_planter("moss_01", p.x, p.y, _hasard.randf_range(7.0, 14.0), 45.0, false, "", 0.9)


func _semer_plage() -> void:
	for i in 2600:
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(32.0, 60.0)
		var x := cos(a) * r
		var z := sin(a) * r
		var c := plan(_plan, x, z, LARGE_DORMEUSE)
		if _dos(x, z) < 1.02 or c.g < 0.35 or c.r > 0.12 or _haut(x, z) < 0.7 or _pris(x, z, 0.2):
			continue
		var d := _hasard.randf()
		if d < 0.6:
			_planter("grass_medium_01", x, z, _hasard.randf_range(1.0, 1.7), 60.0, false, "tall")
		elif d < 0.7:
			_planter("shrub_sorrel_01", x, z, _hasard.randf_range(2.5, 4.0), 50.0)
		elif d < 0.76:
			_planter("shrub_02", x, z, _hasard.randf_range(0.6, 1.2), 110.0, true)
