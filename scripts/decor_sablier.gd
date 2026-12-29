extends "res://scripts/decor_mycelia.gd"
## Nature de l'Île Sablier : palmiers et roseaux de l'oasis, éboulis de grès au pied des buttes, buissons secs et bois mort dans le reg,
## touffes au creux des dunes, colonnes à demi ensablées autour de l'arène. D'après assets/textures/sablier_sol.png (outils/masque_sablier.py).

const PLAN_SABLE := preload("res://assets/textures/sablier_sol.png")
const Palmier := preload("res://scripts/palmier.gd")
const Gres := preload("res://scripts/gres.gd")
const PLAN_COTE := 160.0
const LIMITE := 68.0
const ROCHES := [["namaqualand_boulder_02", 1.3], ["namaqualand_boulder_04", 1.2], ["namaqualand_boulder_05", 1.3], ["boulder_01", 1.0]]


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_SABLE.get_image()
	_zones = Lieux.zones("sablier")
	_hasard.seed = 4242
	_teintes = [Color(1.05, 1.0, 0.92), Color(1.0, 0.72, 0.48)]
	_disposer_pierres()
	_planter_palmiers()
	_dresser_colonnes()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_semer_desert()
	for cle: Array in _semis:
		Nature.semer(self, Nature.variantes(cle[0], cle[1])[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


func _disposer_pierres() -> void:
	var liste := []
	for essai in 4000:
		if liste.size() >= 62:
			break
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 68.0
		var x := cos(a) * r
		var z := sin(a) * r
		var y := _haut(x, z)
		var c := plan(_plan, x, z, PLAN_COTE)
		if c.r > 0.05 or _pris(x, z, 1.8) or y < -0.2 or y > 5.0 or _plage.normale(x, z).y < 0.84:
			continue
		if c.b < 0.5 and y > 0.8 and liste.size() % 9 > 0:
			continue
		if liste.any(func(b: Array) -> bool: return Vector2(b[2] - x, b[3] - z).length() < 3.0):
			continue
		var p: Array = ROCHES[liste.size() % ROCHES.size()]
		liste.append([p[0], _hasard.randi() % Nature.variantes(p[0]).size(), x, z, 0.32, _hasard.randf() * 360.0, p[1] * _hasard.randf_range(0.4, 1.35)])
		occupes.append(Vector3(x, z, 1.0))
	var troncs := 5
	for essai in 300:
		if troncs == 0:
			break
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(24.0, 60.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if plan(_plan, x, z, PLAN_COTE).r > 0.05 or _pris(x, z, 1.6) or _haut(x, z) < 0.6 or _pente(x, z, 1.2) > 0.9:
			continue
		liste.append([["dead_tree_trunk", "dead_tree_trunk_02"][troncs % 2], 0, x, z, 0.12, _hasard.randf() * 360.0, 0.9])
		occupes.append(Vector3(x, z, 1.2))
		troncs -= 1
	_poser_rochers(liste)


## Les palmiers se serrent autour de l'eau ; quelques-uns, isolés, près du caravansérail et de la grève.
func _planter_palmiers() -> void:
	var poses: Array[Vector2] = []
	for essai in 900:
		if poses.size() >= 27:
			break
		var isole := poses.size() >= 21
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(8.6, 16.5) if not isole else _hasard.randf_range(17.0, 34.0)
		var p := Vector2(etang.x + cos(a) * r, etang.z + sin(a) * r)
		var y := _haut(p.x, p.y)
		var ecart := 2.3 if not isole else 5.0
		if y < 0.7 or y > 3.5 or _pris(p.x, p.y, 0.9) or plan(_plan, p.x, p.y, PLAN_COTE).r > 0.4 or poses.any(func(q: Vector2) -> bool: return q.distance_to(p) < ecart):
			continue
		var haut := _hasard.randf_range(5.0, 9.5)
		var corps := StaticBody3D.new()
		corps.name = "Palmier"
		corps.add_to_group("modele_solide")
		corps.add_child(Palmier.creer(_hasard.randi() % 100, haut))
		var forme := CollisionShape3D.new()
		forme.shape = CylinderShape3D.new()
		forme.shape.radius = 0.22
		forme.shape.height = 2.4
		forme.position.y = 1.2
		corps.add_child(forme)
		corps.position = _ile + Vector3(p.x, y - 0.12, p.y)
		corps.rotation.y = _hasard.randf() * TAU
		add_child(corps, true)
		poses.append(p)
		occupes.append(Vector3(p.x, p.y, 0.5))


## Une colonnade rompue en demi-cercle autour de l'arène, ouverte vers la grève et vers le Grand Sablier.
func _dresser_colonnes() -> void:
	var vers := Vector3(-0.82, 0, -0.57)
	var c := Vector3(-26.5, 0, -18.6)
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var d := Vector3(cos(a), 0, sin(a))
		if absf(d.dot(vers)) > 0.8:
			continue
		var p := c + d * 11.6
		var h: float = [4.8, 1.3, 3.2, 5.6, 0.9, 2.2][i % 6]
		var corps := Gres.colonne(h + 1.0, i * 7 + 3)
		corps.transform = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, _hasard.randf_range(-0.09, 0.09)), _ile + p + Vector3.UP * (_haut(p.x, p.z) - 1.0))
		add_child(corps, true)
		occupes.append(Vector3(p.x, p.z, 1.0))


func _semer_desert() -> void:
	var pas := 0.85
	var n := int(LIMITE / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.7, 1.35)
			if x * x + z * z > LIMITE * LIMITE:
				continue
			var y := _haut(x, z)
			if y < 0.35 or y > 11.0 or _plage.normale(x, z).y < 0.8 or _pris(x, z, 0.05):
				continue
			var c := plan(_plan, x, z, PLAN_COTE)
			var gx := x + _ile.x
			var gz := z + _ile.z
			if c.r > 0.3:
				continue
			if c.g > 0.4:
				if de < 0.4:
					_planter("grass_medium_01", gx, gz, taille * 1.5, 46.0, false, "tall" if y < 1.1 else "mid")
				elif de < 0.47:
					_planter("flower_gazania", gx, gz, taille * 1.2, 40.0)
				elif de > 0.975:
					_planter("searsia_lucida", gx, gz, taille * 0.45, 70.0, true)
			elif c.b > 0.45:
				if de < 0.03:
					_planter("wild_rooibos_bush", gx, gz, taille * 0.75, 60.0, true)
				elif de < 0.05:
					_planter("dry_branches_medium_01", gx, gz, taille * 0.7, 45.0)
				elif de > 0.93:
					_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.06, 0.2), 45.0, true)
			elif de < 0.006:
				_planter("wild_rooibos_bush", gx, gz, taille * 0.6, 55.0, true)
			elif de > 0.99:
				_planter("grass_medium_01", gx, gz, taille * 1.7, 42.0, false, "mid")
