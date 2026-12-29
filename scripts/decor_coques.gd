extends "res://scripts/decor_mycelia.gd"
## Nature du Cimetière des Coques : rochers noirs, dunes à oyats, arbres morts, bois flotté, tonneaux et caisses à demi ensablés, espars brisés,
## posés d'après le plan du sol (assets/textures/coques_sol.png, outils/masque_coques.py).

const PLAN_COQUES := preload("res://assets/textures/coques_sol.png")
const Epave := preload("res://scripts/epave.gd")
const PLAN_COTE := 92.0
const LIMITE := 35.0
const PIERRES_COQUES := [["namaqualand_boulder_04", 1.1], ["rock_moss_set_01", 1.0], ["namaqualand_boulder_02", 1.3], ["boulder_01", 1.0], ["rock_moss_set_02", 1.4], ["namaqualand_boulder_05", 1.2]]
## Cargaison rejetée par la mer : objet, part enfouie, taille.
const CARGAISON := [["wooden_barrels_01", 0.22, 1.0], ["wooden_crate_01", 0.2, 1.0], ["wine_barrel_01", 0.3, 1.0], ["wooden_crate_02", 0.25, 1.0], ["wooden_bucket_01", 0.1, 1.0]]


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_COQUES.get_image()
	_zones = Lieux.zones("coques")
	_hasard.seed = 731
	_teintes = [Color(0.36, 0.37, 0.36), Color(0.45, 0.42, 0.37)]
	_disposer_pierres()
	_disposer_espars()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_semer_dunes()
	for cle: Array in _semis:
		Nature.semer(self, Nature.variantes(cle[0], cle[1])[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


func _disposer_pierres() -> void:
	var liste := []
	for essai in 2500:
		if liste.size() >= 34:
			break
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 36.0
		var x := cos(a) * r
		var z := sin(a) * r
		var y := _haut(x, z)
		if plan(_plan, x, z, PLAN_COTE).r > 0.05 or _pris(x, z, 1.6) or y < -0.3 or y > 12.0 or _plage.normale(x, z).y < 0.84:
			continue
		# Au pied des aiguilles et sur la rive ; peu dans les dunes.
		if _pente(x, z, 2.6) > 0.8 and y > 0.7 and liste.size() % 5 > 0:
			continue
		if liste.any(func(b: Array) -> bool: return Vector2(b[2] - x, b[3] - z).length() < 2.6):
			continue
		var p: Array = PIERRES_COQUES[liste.size() % PIERRES_COQUES.size()]
		liste.append([p[0], _hasard.randi() % Nature.variantes(p[0]).size(), x, z, 0.3, _hasard.randf() * 360.0, p[1] * _hasard.randf_range(0.45, 1.25)])
		occupes.append(Vector3(x, z, 0.9))
	# Arbres morts et cargaison, le long de la laisse de mer et dans la vase.
	var genres := [["dead_tree_trunk", 0.1, 0.9], ["dead_tree_trunk_02", 0.1, 0.75], ["tree_stump_01", 0.1, 0.9]] + CARGAISON + CARGAISON
	for essai in 900:
		if genres.is_empty():
			break
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(8.0, 33.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if plan(_plan, x, z, PLAN_COTE).r > 0.05 or _pris(x, z, 1.1) or _haut(x, z) < 0.15 or _pente(x, z, 1.0) < 0.9 or (r < 26.0 and plan(_plan, x, z, PLAN_COTE).b < 0.4):
			continue
		var g: Array = genres.pop_back()
		if Nature.variantes(g[0]).is_empty():
			continue
		liste.append([g[0], 0, x, z, g[1], _hasard.randf() * 360.0, g[2] * _hasard.randf_range(0.9, 1.1)])
		occupes.append(Vector3(x, z, 1.0))
	_poser_rochers(liste)


## Mâts et vergues brisés, plantés de travers dans le sable.
func _disposer_espars() -> void:
	var poses := 0
	for essai in 400:
		if poses >= 9:
			break
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(10.0, 33.5)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if plan(_plan, p.x, p.z, PLAN_COTE).r > 0.03 or _pris(p.x, p.z, 0.9) or _pente(p.x, p.z, 0.8) < 0.9:
			continue
		p.y = _haut(p.x, p.z)
		if p.y < 0.0:
			continue
		var corps := Epave.espar(_hasard.randf_range(2.6, 7.5), 40 + poses)
		corps.transform = Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU) * Basis(Vector3.RIGHT, _hasard.randf_range(0.12, 0.6)), _ile + p + Vector3.DOWN * 0.6)
		add_child(corps, true)
		occupes.append(Vector3(p.x, p.z, 0.8))
		poses += 1


func _semer_dunes() -> void:
	var pas := 0.6
	var n := int(LIMITE / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.7, 1.3)
			var y := _haut(x, z)
			if y < 0.25 or y > 14.0 or x * x + z * z > LIMITE * LIMITE or _plage.normale(x, z).y < 0.76 or _pris(x, z, 0.05):
				continue
			var c := plan(_plan, x, z, PLAN_COTE)
			var gx := x + _ile.x
			var gz := z + _ile.z
			if c.r > 0.25:
				continue
			if c.g > 0.35:
				# Les oyats eux-mêmes sont des brins (herbe.gd) ; ici, ce qui pousse entre eux.
				if de < 0.12:
					_planter("grass_medium_01", gx, gz, taille * 1.5, 42.0, false, "mid")
				elif de > 0.985:
					_planter("wild_rooibos_bush", gx, gz, taille * 0.6, 45.0)
			elif c.b > 0.4:
				if de < 0.02:
					_planter("dry_branches_medium_01", gx, gz, taille * 0.6, 40.0)
				elif de > 0.955:
					_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.07, 0.22), 45.0, true)
			elif de < 0.012:
				_planter("grass_medium_01", gx, gz, taille * 1.2, 38.0, false, "mid")
			elif de > 0.99:
				_planter("rock_moss_set_02", gx, gz, taille * 0.1, 40.0, true)
