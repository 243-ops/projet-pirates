extends "res://scripts/decor_mycelia.gd"
## Nature de Dent-de-Givre : sapins chargés de neige, rochers coiffés, bois morts, herbes sèches qui percent, posés d'après le plan du sol
## (assets/textures/givre_sol.png, outils/masque_givre.py). Les sapins sont montés par outils/sapins.py.

const PLAN_GIVRE := preload("res://assets/textures/givre_sol.png")
const Glaces := preload("res://scripts/glaces.gd")
const PLAN_COTE := 92.0
const LIMITE := 38.0
const HAUTEURS_SAPINS := [8.0, 7.0, 5.1]
const PIERRES_GIVRE := [["namaqualand_boulder_04", 1.2], ["rock_moss_set_01", 1.1], ["namaqualand_boulder_02", 1.4], ["boulder_01", 1.1], ["rock_moss_set_02", 1.4], ["namaqualand_boulder_05", 1.3]]
var _sapins := []


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_GIVRE.get_image()
	_zones = Lieux.zones("givre")
	_hasard.seed = 264
	_teintes = [Color(0.42, 0.48, 0.56), Color(0.5, 0.52, 0.56)]
	for k in 3:
		var verte: Mesh = Nature.variantes("sapin_%d" % (k + 1))[0]
		_sapins.append([_enneiger(verte), verte])
	_disposer_pierres()
	for c in get_children():
		if c is StaticBody3D:
			c.get_child(0).material_overlay = Glaces.neige(0.52)
	_disposer_sapins()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_semer_hiver()
	for cle: Array in _semis:
		var maille: Mesh = _sapins[cle[2]][cle[1]] if cle[0] == "jeune" else Nature.variantes(cle[0], cle[1])[cle[2]]
		Nature.semer(self, maille, _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


## Le même arbre, branches ployées sous la neige.
func _enneiger(maille: Mesh) -> Mesh:
	var copie := maille.duplicate() as ArrayMesh
	for k in copie.get_surface_count():
		if copie.surface_get_material(k) == Nature.matiere("sapin_branches"):
			copie.surface_set_material(k, Nature.matiere("sapin_neige"))
	return copie


func _disposer_pierres() -> void:
	var liste := []
	for essai in 2500:
		if liste.size() >= 40:
			break
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 41.0
		var x := cos(a) * r
		var z := sin(a) * r
		var y := _haut(x, z)
		if plan(_plan, x, z, PLAN_COTE).r > 0.05 or _pris(x, z, 1.7) or y < 0.0 or y > 16.0 or _plage.normale(x, z).y < 0.84:
			continue
		var pied := _pente(x, z, 2.6) < 0.8
		if not pied and (liste.size() % 3 > 0 or y > 1.6):
			continue
		if liste.any(func(b: Array) -> bool: return Vector2(b[2] - x, b[3] - z).length() < 2.8):
			continue
		var p: Array = PIERRES_GIVRE[liste.size() % PIERRES_GIVRE.size()]
		liste.append([p[0], _hasard.randi() % Nature.variantes(p[0]).size(), x, z, 0.28, _hasard.randf() * 360.0, p[1] * _hasard.randf_range(0.5, 1.2)])
		occupes.append(Vector3(x, z, 0.9))
	# Quelques troncs abattus par les tempêtes.
	for s in [["dead_tree_trunk", -6.0, -9.0, 40.0, 1.15], ["tree_stump_01", -10.5, 9.0, 10.0, 1.1], ["dead_tree_trunk_02", -20.0, -17.0, 130.0, 0.8], ["tree_stump_01", -12.6, -14.5, 200.0, 0.9]]:
		if not _pris(s[1], s[2], 0.8):
			liste.append([s[0], 0, s[1], s[2], 0.06, s[3], s[4]])
			occupes.append(Vector3(s[1], s[2], 1.2))
	_poser_rochers(liste)


func _disposer_sapins() -> void:
	var poses: Array[Vector2] = []
	var echecs := 0
	for essai in 4000:
		echecs += 1
		if poses.size() >= 52:
			break
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 35.5
		var p := Vector2(cos(a), sin(a)) * r
		var y := _haut(p.x, p.y)
		if plan(_plan, p.x, p.y, PLAN_COTE).g < 0.4 or _pris(p.x, p.y, 1.1) or y < 0.85 or y > 24.0 or _plage.normale(p.x, p.y).y < 0.78 or _pente(p.x, p.y, 1.0) < 0.62:
			continue
		if poses.any(func(q: Vector2) -> bool: return p.distance_to(q) < 1.9) or (poses.size() % 5 and echecs < 100 and not poses.any(func(q: Vector2) -> bool: return p.distance_to(q) < 3.8)):
			continue
		echecs = 0
		poses.append(p)
		var k := _hasard.randi() % 3
		var taille := _hasard.randf_range(0.72, 1.3) * (0.7 if y > 10.0 else 1.0)
		var corps := StaticBody3D.new()
		corps.name = "Sapin"
		corps.add_to_group("modele_solide")
		var vue := MeshInstance3D.new()
		# Les plus exposés plient sous la neige ; à l'abri, on voit encore du vert.
		vue.mesh = _sapins[k][1 if poses.size() % 4 == 0 and y < 4.0 else 0]
		corps.add_child(vue)
		var forme := CollisionShape3D.new()
		var cylindre := CylinderShape3D.new()
		cylindre.radius = 0.2
		cylindre.height = HAUTEURS_SAPINS[k] * 0.6
		forme.shape = cylindre
		forme.position.y = cylindre.height / 2.0
		corps.add_child(forme)
		var base := Basis(Vector3(_hasard.randfn(0, 1), 0, _hasard.randfn(0, 1)).normalized(), _hasard.randfn(0, 0.03)) * Basis(Vector3.UP, _hasard.randf() * TAU)
		corps.transform = Transform3D(base.scaled(Vector3.ONE * taille), _ile + Vector3(p.x, y - 0.12, p.y))
		add_child(corps, true)
		occupes.append(Vector3(p.x, p.y, 0.35))


func _semer_hiver() -> void:
	var pas := 0.8
	var n := int(LIMITE / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.7, 1.3)
			var y := _haut(x, z)
			if y < 0.3 or y > 16.0 or x * x + z * z > LIMITE * LIMITE or _plage.normale(x, z).y < 0.76 or _pris(x, z, 0.1):
				continue
			var c := plan(_plan, x, z, PLAN_COTE)
			var gx := x + _ile.x
			var gz := z + _ile.z
			if c.r > 0.25:
				continue
			if c.b > 0.4:
				# L'herbe rase et les cailloux percent la neige maigre.
				if de < 0.3:
					_planter("grass_medium_01", gx, gz, taille * 1.25, 38.0, false, "mid")
				elif de < 0.38:
					_planter("wild_rooibos_bush", gx, gz, taille * 0.5, 45.0)
				elif de > 0.9:
					_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.08, 0.26), 50.0, true)
			elif c.g > 0.4:
				if de < 0.022 and _pente(x, z, 0.8) > 0.7:
					_jeune(gx, gz, taille)
				elif de > 0.985:
					_planter("dry_branches_medium_01", gx, gz, taille * 0.55, 40.0)
			elif de < 0.05:
				_planter("grass_medium_01", gx, gz, taille * 1.5, 38.0, false, "tall")


## Jeunes sapins au pied des grands.
func _jeune(x: float, z: float, taille: float) -> void:
	var sol := _sol(x, z)
	if sol.is_empty():
		return
	var cle := ["jeune", _hasard.randi() % 2, _hasard.randi() % 3, 90.0, true]
	if not _semis.has(cle):
		_semis[cle] = []
	var base := Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * taille * _hasard.randf_range(0.16, 0.34))
	_semis[cle].append(Transform3D(base, sol.position - Vector3(0, 0.05, 0)))
