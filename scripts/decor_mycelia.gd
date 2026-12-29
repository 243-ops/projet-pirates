extends "res://scripts/decor_recif.gd"
## Sous-bois de Mycélia : rochers au pied des falaises, troncs couchés, racines, mousses en coussins, fougères, oseille, orties et
## bouquets de petits champignons, posés d'après le plan du sol (assets/textures/mycelia_sol.png, outils/masque_mycelia.py).

const PLAN_MYCELIA := preload("res://assets/textures/mycelia_sol.png")
const Champignon := preload("res://scripts/champignon.gd")
const LARGE_PLAN := 92.0
const RIVAGE := 40.0
const PIERRES := [["rock_moss_set_01", 0, 1.0], ["rock_moss_set_01", 3, 1.0], ["namaqualand_boulder_04", 0, 1.1], ["rock_moss_set_02", 0, 1.3], ["namaqualand_boulder_02", 0, 1.3],
	["rock_moss_set_02", 6, 1.1], ["boulder_01", 0, 1.0], ["rock_moss_set_02", 3, 1.4], ["namaqualand_boulder_05", 0, 1.2], ["rock_moss_set_02", 5, 1.3]]
const SOUCHES := [["dead_tree_trunk_02", 0.8], ["tree_stump_01", 1.3], ["dead_tree_trunk", 1.25], ["root_cluster_01", 0.62], ["tree_stump_01", 1.0], ["dead_tree_trunk_02", 0.62], ["dead_tree_trunk", 1.0]]
## Petits champignons : hauteur, chapeau, forme, palette.
const PETITS := [[0.2, 0.075, "parasol", "rouille"], [0.13, 0.055, "dome", "rouille"], [0.24, 0.05, "cloche", "ivoire"], [0.3, 0.13, "parasol", "pourpre"], [0.17, 0.035, "cloche", "violet"],
	[0.42, 0.17, "dome", "rouille"], [0.1, 0.045, "coupe", "azur"]]
const MOYENS := [[0.8, 0.36, "parasol", "pourpre"], [0.6, 0.3, "dome", "rouille"], [1.0, 0.27, "cloche", "ivoire"], [0.7, 0.3, "coupe", "azur"], [0.9, 0.24, "cloche", "violet"]]

## Endroits déjà pris par les géants, l'étang… (x, z, rayon), donnés par ile_thematique.gd.
var occupes: Array[Vector3] = []
var etang := Vector3.ZERO
var _petits := {}
var _moyens := {}


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_MYCELIA.get_image()
	_zones = Lieux.zones("mycelia")
	_hasard.seed = 731
	_teintes = [Color(0.55, 0.68, 0.7), Color(0.85, 0.95, 0.85)]
	_disposer_pierres()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_mousser()
	_semer_sous_bois()
	_semer_pieds()
	for cle: Array in _semis:
		var v := Nature.variantes(cle[0], cle[1])
		Nature.semer(self, v[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	for k: int in _petits:
		var g: Array = PETITS[k % PETITS.size()]
		Nature.semer(self, Champignon.maillage(g[0], g[1], g[2], g[3], 200 + k, true, false), _petits[k], 26.0 + 60.0 * g[0], false)
	_petits.clear()
	for k: int in _moyens:
		var g: Array = MOYENS[k]
		Nature.semer(self, Champignon.maillage(g[0], g[1], g[2], g[3], 300 + k, true, true), _moyens[k], 75.0, true)
	_moyens.clear()
	regler_densite(_part)


func _haut(x: float, z: float) -> float:
	return _plage.altitude(x, z)


## Place prise par un géant, l'arène ou un hameau.
func _pris(x: float, z: float, marge: float) -> bool:
	if not _libre(x, z, marge):
		return true
	for o in occupes:
		if Vector2(x - o.x, z - o.y).length() < o.z + marge:
			return true
	return false


## Le point de la pente la plus raide autour de (x, z) : 1 = plat, 0 = falaise.
func _pente(x: float, z: float, r: float) -> float:
	var n := 1.0
	for i in 6:
		n = minf(n, _plage.normale(x + cos(i * TAU / 6.0) * r, z + sin(i * TAU / 6.0) * r).y)
	return n


## Rochers au pied et au bord des falaises, bois morts dans les creux : jamais sur un sentier.
func _disposer_pierres() -> void:
	var liste := []
	var essais := 0
	while liste.size() < 34 and essais < 900:
		essais += 1
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 36.0
		var x := cos(a) * r
		var z := sin(a) * r
		var tour := _hasard.randf() * 360.0
		var bois := liste.size() >= 26
		if plan(_plan, x, z, LARGE_PLAN).r > 0.06 or _pris(x, z, 1.4) or _haut(x, z) < 0.8 or _plage.normale(x, z).y < 0.9:
			continue
		# Les pierres roulent au pied des falaises, le bois tombe à plat.
		if not bois and (_pente(x, z, 2.2) > 0.75) or bois and _pente(x, z, 1.8) < 0.86:
			continue
		if liste.any(func(b: Array) -> bool: return Vector2(b[2] - x, b[3] - z).length() < (4.5 if bois else 2.4)):
			continue
		if bois:
			var s: Array = SOUCHES[(liste.size() - 26) % SOUCHES.size()]
			liste.append([s[0], 0, x, z, 0.08, tour, s[1] * _hasard.randf_range(0.9, 1.1)])
		else:
			var p: Array = PIERRES[liste.size() % PIERRES.size()]
			liste.append([p[0], p[1], x, z, 0.25, tour, p[2] * _hasard.randf_range(0.7, 1.15)])
	_poser_rochers(liste)


## La mousse gagne le dessus des rochers et des troncs.
func _mousser() -> void:
	var espace := get_world_3d().direct_space_state
	for r in get_children():
		if not r is StaticBody3D:
			continue
		var boite: AABB = r.transform * (r.get_child(0) as MeshInstance3D).mesh.get_aabb()
		var bois: bool = String((r.get_child(0) as MeshInstance3D).mesh.resource_name).contains("t") and boite.size.y < 1.2
		for i in clampi(int(boite.size.x * boite.size.z * 7.0), 6, 60):
			var x := boite.position.x + _hasard.randf() * boite.size.x
			var z := boite.position.z + _hasard.randf() * boite.size.z
			var t := espace.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, boite.end.y + 0.3, z), Vector3(x, boite.position.y, z)))
			if t.is_empty() or t.collider != r or t.normal.y < 0.55:
				continue
			_coller("moss_01", t.position, t.normal, _hasard.randf_range(6.0, 15.0), 34.0)
			if bois and i % 5 == 0:
				_bouquet(t.position, _hasard.randi() % PETITS.size(), 2, 0.08)


func _coller(nom: String, p: Vector3, n: Vector3, taille: float, portee: float) -> void:
	var cle := [nom, "", _hasard.randi() % Nature.variantes(nom).size(), portee, false]
	if not _semis.has(cle):
		_semis[cle] = []
	var base := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _hasard.randf() * TAU)
	_semis[cle].append(Transform3D(base.scaled(Vector3.ONE * taille), p - n * 0.004 * taille))


## Quelques petits champignons de la même espèce (`k`) serrés autour de `p`.
func _bouquet(p: Vector3, k: int, nombre: int, large: float) -> void:
	for i in nombre:
		var q := p + Vector3(_hasard.randfn(0, large), 0, _hasard.randfn(0, large))
		if large > 0.1:
			q.y = _haut(q.x - _ile.x, q.z - _ile.z)
		var espece := k + PETITS.size() * (_hasard.randi() % 2)
		if not _petits.has(espece):
			_petits[espece] = []
		var penche := Basis(Vector3(_hasard.randfn(0, 1), 0, _hasard.randfn(0, 1) + 0.01).normalized(), _hasard.randf_range(0.0, 0.22))
		_petits[espece].append(Transform3D((penche * Basis(Vector3.UP, _hasard.randf() * TAU)).scaled(Vector3.ONE * _hasard.randf_range(0.55, 1.25)), q - Vector3.UP * 0.01))


## Des champignons à hauteur de genou ou de taille, par familles de deux ou trois.
func _grandir(p: Vector3, k: int) -> void:
	for i in _hasard.randi_range(1, 3):
		var q := p + Vector3(_hasard.randfn(0, 0.45), 0, _hasard.randfn(0, 0.45)) * (1.0 if i else 0.0)
		q.y = _haut(q.x - _ile.x, q.z - _ile.z) - 0.02
		var espece := k % MOYENS.size()
		if not _moyens.has(espece):
			_moyens[espece] = []
		_moyens[espece].append(Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * _hasard.randf_range(0.45, 1.15)), q))


func _semer_sous_bois() -> void:
	var pas := 0.72
	var n := int(RIVAGE / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.75, 1.35)
			var y := _haut(x, z)
			if y < 0.6 or x * x + z * z > RIVAGE * RIVAGE or _plage.normale(x, z).y < 0.72 or not _libre(x, z, -4.0):
				continue
			var c := plan(_plan, x, z, LARGE_PLAN)
			var tache := sin(x * 0.41 + 2.0 * sin(z * 0.23)) * sin(z * 0.37 + 1.7 * sin(x * 0.19))
			var gx := x + _ile.x
			var gz := z + _ile.z
			var p := Vector3(gx, y, gz)
			if c.r + c.g + c.b < 0.2:
				# Haut de plage : quelques touffes et du bois sec.
				if de < 0.06:
					_planter("grass_medium_01", gx, gz, taille * 1.6, 40.0, false, "tall")
				elif de > 0.994:
					_planter("dry_branches_medium_01", gx, gz, taille * 0.7, 36.0)
			elif c.r > 0.3:
				if c.r < 0.65 and de < 0.12:
					_planter("shrub_sorrel_01", gx, gz, taille * 3.0, 22.0)
				elif de > 0.985:
					_planter("rock_moss_set_02", gx, gz, taille * 0.1, 26.0)
			elif c.b > 0.45:
				# Terre noire sous les géants : fougères, branches mortes, champignons.
				if de < 0.12 + 0.2 * maxf(tache, 0.0):
					_planter("fern_02", gx, gz, taille * 1.2, 46.0, true)
				elif de < 0.17:
					_bouquet(p, int(absf(tache) * 40.0) % PETITS.size(), _hasard.randi_range(3, 8), 0.2)
				elif de < 0.175:
					_planter("dry_branches_medium_01", gx, gz, taille * 0.62, 40.0)
				elif de < 0.26:
					_herbe_folle(gx, gz, taille)
				elif de < 0.36:
					_planter("moss_01", gx, gz, taille * 13.0, 26.0, false, "", 1.0)
				elif de > 0.955 and c.r < 0.02:
					_grandir(p, int(absf(tache) * 40.0))
				elif de > 0.94:
					_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.12, 0.34), 50.0, true)
			else:
				if de < 0.17:
					_planter("moss_01", gx, gz, taille * 15.0, 28.0, false, "", 1.0)
				elif de < 0.3:
					_planter("shrub_sorrel_01", gx, gz, taille * 4.4, 26.0)
				elif de < 0.37 + 0.2 * maxf(tache, 0.0):
					_planter("fern_02", gx, gz, taille * 1.05, 46.0, true)
				elif de < 0.42 + 0.2 * maxf(tache, 0.0):
					_bouquet(p, int(absf(tache) * 40.0) % PETITS.size(), _hasard.randi_range(2, 6), 0.22)
				elif tache < -0.4 and de < 0.7:
					_planter("celandine_01", gx, gz, taille * 1.2, 32.0)
				elif de > 0.985 and c.r < 0.02:
					_grandir(p, int(absf(tache) * 40.0))
				elif de > 0.93:
					_planter("grass_medium_01", gx, gz, taille * 1.4, 36.0, false, "tall")


## Plante haute des clairières (chaque île a la sienne).
func _herbe_folle(x: float, z: float, taille: float) -> void:
	_planter("nettle_plant", x, z, taille * 3.2, 30.0)


## Mousse et fougères serrées au pied des géants ; joncs autour de l'étang.
func _semer_pieds() -> void:
	for o in occupes:
		if o.z > 8.0:
			continue
		for i in int(8 + o.z * 5):
			var a := _hasard.randf() * TAU
			var r := o.z * _hasard.randf_range(0.42, 0.9)
			var gx := _ile.x + o.x + cos(a) * r
			var gz := _ile.z + o.y + sin(a) * r
			if i % 3:
				_planter("moss_01", gx, gz, _hasard.randf_range(10.0, 20.0), 28.0, false, "", 1.0)
			elif i % 2:
				_planter("fern_02", gx, gz, _hasard.randf_range(0.7, 1.2), 46.0, true)
			else:
				_bouquet(Vector3(gx, 0, gz), i % PETITS.size(), 5, 0.16)
	for i in 420:
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(4.0, 9.5)
		var x := etang.x + cos(a) * r
		var z := etang.z + sin(a) * r
		var y := _haut(x, z)
		if y > 0.5 and y < 0.98 and sin(a * 5.0) + sin(a * 2.0 + 1.0) > -0.5:
			_planter("grass_medium_01", _ile.x + x, _ile.z + z, _hasard.randf_range(1.8, 3.0), 50.0, false, "tall", 0.0)
