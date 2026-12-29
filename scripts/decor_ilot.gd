extends "res://scripts/decor_recif.gd"
## Nature de l'Îlot du Naufragé : rochers scannés de la grève, broussailles et herbes de dune autour du seul palmier,
## posés d'après le plan du sol (assets/textures/ilot_sol.png, outils/masque_ilot.py). Positions dans le repère de l'îlot.

const PLAN_ILOT := preload("res://assets/textures/ilot_sol.png")
const LARGEUR_ILOT := 28.0
const PIERRES := [
	# L'éperon de l'ouest, qui casse la houle.
	["namaqualand_boulder_04", 0, -8.0, -3.0, 0.45, 20.0, 0.95], ["rock_moss_set_02", 4, -7.0, -1.5, 0.2, 80.0, 0.85], ["namaqualand_boulder_02", 0, -9.4, -1.2, 0.2, 140.0, 1.1],
	["rock_moss_set_02", 0, -7.0, -4.7, 0.15, 10.0, 0.9], ["boulder_01", 0, -10.2, -3.6, 0.15, 60.0, 0.9], ["namaqualand_boulder_05", 0, -6.1, -5.8, 0.08, 200.0, 0.9],
	# Récifs isolés au sud et au nord.
	["namaqualand_boulder_04", 0, -2.6, 9.4, 0.5, 250.0, 0.7], ["rock_moss_set_02", 3, -4.4, 8.6, 0.15, 300.0, 0.7], ["namaqualand_boulder_05", 0, -1.2, 8.3, 0.08, 40.0, 0.8],
	["boulder_01", 0, 5.2, -9.4, 0.25, 110.0, 0.7], ["rock_moss_set_02", 6, 3.6, -8.8, 0.25, 30.0, 0.6],
]
## Broussailles : modèle, morceau, x, z, tour, taille.
const BUISSONS := [["searsia_lucida", 1, -5.3, -2.5, 30.0, 0.75], ["searsia_lucida", 3, -4.5, -1.2, 140.0, 0.8], ["shrub_02", 1, -4.0, -3.4, 60.0, 0.6], ["searsia_lucida", 4, -6.0, -3.6, 220.0, 0.85],
	["shrub_02", 3, -3.7, -0.7, 10.0, 0.45], ["searsia_lucida", 5, 2.6, -2.6, 90.0, 0.8]]


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_ILOT.get_image()
	_zones = Lieux.zones("ilot")
	_zones[-1].z = 2.0
	_hasard.seed = 411
	_teintes = [Color(0.62, 0.78, 0.92), Color(1.1, 1.07, 1.0)]
	_poser_rochers(PIERRES)
	for b in BUISSONS:
		var m := Nature.poser(self, b[0], _ile + Vector3(b[2], _haut(b[2], b[3]) - 0.04, b[3]), b[4], b[5], b[1])
		m.visibility_range_end = 90.0
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_semer_dune()
	for cle: Array in _semis:
		var v := Nature.variantes(cle[0], cle[1])
		Nature.semer(self, v[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


## Hauteur du sol, calculée (même profil que plage.gd).
func _haut(x: float, z: float) -> float:
	var r: float = Vector2(x, z).length() + _plage._crique(atan2(z, x)) - 11.0
	var y := 1.0
	var profil := [Vector2(-3, 1), Vector2(-2.1, 0.88), Vector2(-1.05, 0.45), Vector2(0, 0), Vector2(3, -0.55), Vector2(8, -1.7)]
	for i in profil.size() - 1:
		if r > profil[i].x:
			y = lerpf(profil[i].y, profil[i + 1].y, minf((r - profil[i].x) / (profil[i + 1].x - profil[i].x), 1.0))
	return y


func _semer_dune() -> void:
	const PAS := 0.4
	for i in range(-21, 22):
		for j in range(-21, 22):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * PAS
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * PAS
			var c := plan(_plan, x, z, LARGEUR_ILOT)
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.75, 1.35)
			if not _libre(x, z):
				continue
			var gx := x + _ile.x
			var gz := z + _ile.z
			if c.b > 0.3 and de < 0.16:
				_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.06, 0.2), 45.0, true)
			elif c.g > 0.35:
				if de < 0.3:
					_planter("grass_medium_01", gx, gz, taille * 1.9, 45.0, false, "tall")
				elif de < 0.42:
					_planter("grass_medium_02", gx, gz, taille * 2.4, 35.0)
				elif de < 0.5:
					_planter("periwinkle_plant", gx, gz, taille * 0.9, 30.0)
			elif c.g > 0.08 and de < 0.12:
				_planter("grass_medium_01", gx, gz, taille * 1.5, 40.0, false, "tall")
