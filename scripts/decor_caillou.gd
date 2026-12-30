extends "res://scripts/decor_mycelia.gd"
## Nature du Caillou-du-Phare : blocs mouillés tout autour, herbe salée, fleurs de falaise dans les creux.

const PLAN_CAILLOU := preload("res://assets/textures/caillou_sol.png")
const LARGE_CAILLOU := 44.0
const BLOCS_CAILLOU := [["rock_moss_set_02", 0, 1.3], ["namaqualand_boulder_02", 0, 1.0], ["rock_moss_set_01", 0, 1.1], ["boulder_01", 0, 1.0], ["rock_moss_set_02", 3, 1.3], ["namaqualand_boulder_04", 0, 1.1], ["rock_moss_set_01", 3, 1.1]]


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_CAILLOU.get_image()
	_zones = Lieux.zones("caillou")
	_hasard.seed = 918
	_teintes = [Color(0.6, 0.68, 0.76), Color(0.88, 0.92, 0.95)]
	_semer_blocs()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_mousser()
	_semer_creux()
	for cle: Array in _semis:
		var v := Nature.variantes(cle[0], cle[1])
		Nature.semer(self, v[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


## Une ceinture de blocs à fleur d'eau, ouverte du côté de la grève où l'on accoste.
func _semer_blocs() -> void:
	var liste := []
	var vers := Vector2(-_ile.x, -_ile.z).angle()
	for k in 60:
		var a := TAU * k / 60.0 + _hasard.randfn(0, 0.05)
		var ecart := absf(angle_difference(a, vers))
		var r := _hasard.randf_range(11.5, 18.5)
		var q := Vector2.from_angle(a) * r
		var h := _haut(q.x, q.y)
		var c: Array = BLOCS_CAILLOU[_hasard.randi() % BLOCS_CAILLOU.size()]
		var taille: float = c[2] * _hasard.randf_range(0.55, 1.35)
		var tour := _hasard.randf() * 360.0
		if ecart < 0.75 or h < -0.9 or h > 2.6 or _pris(q.x, q.y, 0.8):
			continue
		if liste.any(func(b: Array) -> bool: return Vector2(b[2] - q.x, b[3] - q.y).length() < 1.7):
			continue
		liste.append([c[0], c[1], q.x, q.y, 0.25, tour, taille])
	_poser_rochers(liste)


func _semer_creux() -> void:
	var pas := 0.55
	var n := int(17.0 / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.7, 1.25)
			if _haut(x, z) < 0.75 or _pris(x, z, -0.4):
				continue
			var c := plan(_plan, x, z, LARGE_CAILLOU)
			var gx := x + _ile.x
			var gz := z + _ile.z
			var tache := sin(x * 0.7 + 2.0 * sin(z * 0.5)) * sin(z * 0.6 + 1.7 * sin(x * 0.4))
			if c.r > 0.25:
				continue
			if c.b > 0.4:
				if de < 0.12:
					_planter("moss_01", gx, gz, taille * 11.0, 28.0, false, "", 1.0)
				elif de < 0.2:
					_planter("fern_02", gx, gz, taille * 0.8, 40.0, true)
				elif de > 0.94:
					_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.1, 0.25), 40.0, true)
			elif c.g > 0.3:
				if tache > 0.25 and de < 0.42:
					_planter("flower_empodium", gx, gz, taille * 1.3, 40.0)
				elif de < 0.3:
					_planter("grass_medium_01", gx, gz, taille * 1.3, 40.0, false, "tall")
				elif de > 0.96:
					_planter("shrub_sorrel_01", gx, gz, taille * 3.2, 28.0)
			elif de < 0.06:
				_planter("grass_medium_01", gx, gz, taille * 1.2, 36.0, false, "tall")
