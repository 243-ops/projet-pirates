extends "res://scripts/decor_mycelia.gd"
## Nature du Haut-Perchoir : éboulis moussus au pied des pitons, prés ras, buissons couchés, pins tordus et fleurs sur les sommets.

const Pitons := preload("res://scripts/pitons.gd")
const PLAN_PERCHOIR := preload("res://assets/textures/perchoir_sol.png")
const LARGE_PERCHOIR := 125.0
const CAILLOUX := [["rock_moss_set_01", 3, 1.2], ["rock_moss_set_02", 6, 1.0], ["namaqualand_boulder_02", 0, 1.1], ["rock_moss_set_01", 0, 1.3], ["namaqualand_boulder_04", 0, 1.2],
	["rock_moss_set_02", 3, 1.1], ["boulder_01", 0, 1.1], ["rock_moss_set_02", 0, 1.3]]
## Arbres des sommets : piton, angle (degrés), distance au bord, modèle, hauteur.
const PERCHES := [[0, 100.0, 1.7, "island_tree_03", 4.6], [0, 203.0, 1.5, "island_tree_01", 3.6], [1, 250.0, 1.6, "island_tree_03", 4.2], [1, 20.0, 1.7, "island_tree_02", 3.0], [2, 40.0, 1.7, "island_tree_03", 4.8],
	[2, 130.0, 1.5, "island_tree_01", 3.4], [3, 100.0, 1.4, "island_tree_03", 3.2], [4, 190.0, 1.4, "island_tree_03", 3.4], [5, 150.0, 1.4, "island_tree_03", 3.8], [6, 60.0, 1.2, "island_tree_03", 2.8]]
## Arbres de la vallée : modèle, angle, distance, hauteur.
const VALLEE := [["tree_small_02", 60.0, 21.0, 6.5], ["island_tree_02", 75.0, 38.0, 5.5], ["tree_small_02", 205.0, 46.0, 7.0], ["island_tree_01", 300.0, 42.0, 5.0], ["tree_small_02", 232.0, 34.0, 6.0],
	["island_tree_02", 172.0, 39.0, 6.0], ["tree_small_02", 110.0, 42.0, 6.2], ["island_tree_01", 262.0, 47.0, 4.6], ["tree_small_02", 138.0, 26.0, 7.0], ["island_tree_02", 330.0, 41.0, 5.0]]


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_PERCHOIR.get_image()
	_zones = Lieux.zones("perchoir")
	_hasard.seed = 1313
	_teintes = [Color(0.78, 0.86, 0.92), Color(1.0, 0.97, 0.9)]
	_ebouler()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_mousser()
	_percher()
	_semer_vallee()
	_semer_sommets()
	for cle: Array in _semis:
		var v := Nature.variantes(cle[0], cle[1])
		Nature.semer(self, v[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


## Blocs tombés des flancs : contre chaque piton, jamais sur un sentier ni sous un souffle.
func _ebouler() -> void:
	var liste := []
	for k in Pitons.PITONS.size():
		var p: Array = Pitons.PITONS[k]
		for i in 3 + int(p[2] * 0.7):
			var a := _hasard.randf() * TAU
			var r: float = p[2] * 1.3 + _hasard.randf_range(0.0, 2.2)
			var x: float = p[0] + cos(a) * r
			var z: float = p[1] + sin(a) * r
			var c: Array = CAILLOUX[_hasard.randi() % CAILLOUX.size()]
			var tour := _hasard.randf() * 360.0
			var taille: float = c[2] * _hasard.randf_range(0.6, 1.25)
			if plan(_plan, x, z, LARGE_PERCHOIR).r > 0.05 or _haut(x, z) < 0.3 or not _libre(x, z, -1.0 if k > 0 else -20.0):
				continue
			if liste.any(func(b: Array) -> bool: return Vector2(b[2] - x, b[3] - z).length() < 1.9):
				continue
			liste.append([c[0], c[1], x, z, 0.25, tour, taille])
	_poser_rochers(liste)


func _tronc(arbre: Node3D, p: Vector3, penche: float) -> void:
	# Tous couchés par le même vent (+X).
	arbre.transform = Transform3D(Basis(Vector3(0.34, 0, -0.94).normalized(), deg_to_rad(penche)) * Basis(Vector3.UP, _hasard.randf() * TAU), p)
	add_child(arbre)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	forme.shape = CylinderShape3D.new()
	forme.shape.radius = 0.18
	forme.shape.height = 2.4
	forme.position.y = 1.2
	corps.add_child(forme)
	arbre.add_child(corps)


func _percher() -> void:
	for a: Array in PERCHES:
		_tronc(Nature.arbre(a[3], a[4]), _ile + Pitons.lisiere(a[0], deg_to_rad(a[1]), a[2]) - Vector3.UP * 0.1, 17.0)
	for a: Array in VALLEE:
		var q := Vector2.from_angle(deg_to_rad(a[1])) * float(a[2])
		if _haut(q.x, q.y) > 0.6 and not _pris(q.x, q.y, 0.3) and plan(_plan, q.x, q.y, LARGE_PERCHOIR).r < 0.2:
			_tronc(Nature.arbre(a[0], a[3]), _ile + Vector3(q.x, _haut(q.x, q.y) - 0.1, q.y), 6.0)


func _semer_vallee() -> void:
	var pas := 0.95
	var n := int(52.0 / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.75, 1.35)
			if x * x + z * z > 2700.0 or _haut(x, z) < 0.6 or not _libre(x, z, -3.0) or _dedans(x, z):
				continue
			var c := plan(_plan, x, z, LARGE_PERCHOIR)
			var tache := sin(x * 0.31 + 2.0 * sin(z * 0.19)) * sin(z * 0.27 + 1.7 * sin(x * 0.15))
			var gx := x + _ile.x
			var gz := z + _ile.z
			if c.r > 0.25:
				if de > 0.985:
					_planter("rock_moss_set_02", gx, gz, taille * 0.12, 30.0)
			elif c.b > 0.4:
				if de < 0.14:
					_planter("moss_01", gx, gz, taille * 14.0, 28.0, false, "", 1.0)
				elif de < 0.34:
					_planter("fern_02", gx, gz, taille * 1.25, 46.0, true)
				elif de < 0.4:
					_planter("nettle_plant", gx, gz, taille * 3.0, 32.0)
				elif de > 0.93:
					_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.12, 0.4), 50.0, true)
			elif c.g > 0.3:
				if tache > 0.45 and de < 0.12:
					_planter("shrub_02", gx, gz, taille * 1.0, 60.0, true)
				elif de < 0.16:
					_planter("grass_medium_01", gx, gz, taille * 1.5, 40.0, false, "tall")
				elif tache < -0.3 and de < 0.42:
					_planter("celandine_01", gx, gz, taille * 1.2, 32.0)
				elif de > 0.95:
					_planter("shrub_sorrel_01", gx, gz, taille * 4.0, 28.0)
			elif de < 0.05:
				_planter("grass_medium_01", gx, gz, taille * 1.6, 40.0, false, "tall")


## Vrai au-dessous d'un piton.
func _dedans(x: float, z: float) -> bool:
	return Pitons.PITONS.any(func(p: Array) -> bool: return Vector2(x - p[0], z - p[1]).length() < p[2] * 1.12)


## Les sommets : touffes, pervenches, buissons bas ; le bord retombe en franges. Le village garde son sol nu au milieu.
func _semer_sommets() -> void:
	for k in Pitons.PITONS.size():
		var p: Array = Pitons.PITONS[k]
		var gros: float = p[2]
		for i in int(gros * gros * (8.5 if k > 0 else 6.0)):
			var a := _hasard.randf() * TAU
			var part := sqrt(_hasard.randf())
			var retrait := gros * (1.0 - part) + 0.12
			var taille := _hasard.randf_range(0.75, 1.3)
			var q := Pitons.lisiere(k, a, retrait)
			if k == 0 and retrait > 3.0 and _hasard.randf() < 0.85 or _sur_un_pont(k, a):
				continue
			var de := _hasard.randf()
			var g := _ile + q
			if de < 0.55:
				for j in 5:
					var ou := Vector2(q.x + _hasard.randfn(0, 0.22), q.z + _hasard.randfn(0, 0.22))
					var d := ou - Vector2(p[0], p[1])
					if d.length() < Pitons.bord(k, d.angle()) - 0.08:
						_touffe(_ile + Vector3(ou.x, Pitons.sommet(k, ou.x, ou.y), ou.y), Vector3.UP, taille * _hasard.randf_range(1.1, 2.0))
			elif de < 0.72:
				_coller("celandine_01", g, Vector3.UP, taille * 1.2, 32.0)
			elif de < 0.8:
				_coller("moss_01", g, Vector3.UP, taille * 13.0, 30.0)
			elif de < 0.87 and retrait < 1.6:
				_coller("shrub_02", g, Vector3.UP, taille * 0.7, 70.0)
			elif de > 0.96 and retrait < 2.0:
				_coller("rock_moss_set_02", g, Vector3.UP, taille * 0.3, 50.0)
		# Le bord : verdure qui déborde dans le vide.
		for i in int(gros * 9.0):
			var a := TAU * i / int(gros * 9.0) + _hasard.randfn(0, 0.03)
			if _sur_un_pont(k, a):
				continue
			var n := (Vector3(cos(a), 0, sin(a)) * _hasard.randf_range(0.8, 1.6) + Vector3.UP).normalized()
			var bord := _ile + Pitons.lisiere(k, a, 0.05)
			if i % 5 == 0:
				_coller("fern_02", bord, n, _hasard.randf_range(0.9, 1.5), 60.0)
			else:
				_touffe(bord, n, _hasard.randf_range(1.7, 2.6))


func _touffe(p: Vector3, n: Vector3, taille: float) -> void:
	var cle := ["grass_medium_01", "tall", _hasard.randi() % Nature.variantes("grass_medium_01", "tall").size(), 55.0, false]
	if not _semis.has(cle):
		_semis[cle] = []
	var base := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _hasard.randf() * TAU)
	_semis[cle].append(Transform3D(base.scaled(Vector3.ONE * taille), p - n * 0.02))


func _sur_un_pont(k: int, a: float) -> bool:
	for pont: Array in Pitons.PONTS:
		if k in pont:
			var autre: Array = Pitons.PITONS[pont[0] if pont[1] == k else pont[1]]
			var p: Array = Pitons.PITONS[k]
			if absf(angle_difference(a, Vector2(autre[0] - p[0], autre[1] - p[1]).angle())) < 1.3 / float(p[2]):
				return true
	return false
