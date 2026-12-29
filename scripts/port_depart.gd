extends "res://scripts/decor_quais.gd"
## Le port de l'Île du Départ : quai de pierre, ponton de planches sur pilotis, grue de chargement, cordages, filets
## qui sèchent, marchandises (scans Poly Haven) et barque en réparation chez Maître Calfat. Origine = centre de l'île.
## Les collisions et les lanternes sont posées tout de suite ; ce qui se voit est dessiné juste après la première image.

## Quai : demi-largeur, bord côté sable, bord côté mer.
const DEMI := 13.0
const Z_TERRE := 50.0
const Z_MER := 61.0
## Bout du ponton, qui prolonge le quai.
const Z_BOUT := 71.0
## Bornes d'amarrage au bord du quai (x), et lanternes sur poteau : x, z, sens du bras.
const BORNES := [-10.5, -6.4, -2.6, 2.6, 6.4, 10.5]
const LANTERNES := [Vector3(-2.5, 58.6, -1), Vector3(-12.3, 51.2, 1), Vector3(12.3, 51.2, -1), Vector3(1.62, 70.4, -1), Vector3(12.2, 59.6, -1)]
## Marchandises : modèle, variante, x, z, hauteur du dessous, tour en degrés, taille.
const MARCHANDISES := [
	# Au pied de la grue
	["wooden_crate_02", 0, -11.4, 56.2, 0.0, 4.0, 1.25], ["wooden_crate_02", 0, -10.7, 56.3, 0.0, -3.0, 1.25], ["wooden_crate_02", 0, -11.1, 56.1, 0.575, 82.0, 1.2],
	["wooden_crate_01", 0, -11.5, 54.7, 0.0, 12.0, 1.35], ["wooden_crate_01", 0, -11.45, 54.7, 0.455, -8.0, 1.25],
	["wooden_barrels_01", 0, -10.1, 54.7, 0.0, 40.0, 1.1], ["wooden_barrels_01", 1, -9.3, 55.2, 0.0, 160.0, 1.1], ["wine_barrel_01", 0, -9.5, 54.2, 0.0, 10.0, 1.1],
	# Près d'Anselme
	["wicker_basket_01", 0, -5.9, 53.5, 0.0, 20.0, 1.9], ["wicker_basket_01", 0, -6.6, 52.9, 0.0, 75.0, 1.8], ["wooden_bucket_01", 0, -4.1, 54.0, 0.0, 0.0, 0.85],
	# De l'autre côté : tonneaux à embarquer
	["wine_barrel_01", 0, 11.6, 55.0, 0.0, 30.0, 1.15], ["wine_barrel_01", 0, 10.7, 55.3, 0.0, 130.0, 1.15], ["wooden_barrels_01", 0, 11.5, 56.0, 0.0, 200.0, 1.1],
	["wooden_crate_01", 0, 9.4, 55.4, 0.0, -14.0, 1.4], ["wooden_bucket_01", 0, 8.6, 54.9, 0.0, 60.0, 0.85],
	["wooden_crate_02", 0, 10.9, 53.0, 0.0, 86.0, 1.25], ["wooden_crate_02", 0, 10.8, 53.75, 0.0, 93.0, 1.25], ["wooden_crate_01", 0, 10.6, 53.3, 0.575, 15.0, 1.3],
	["wooden_crate_02", 0, 4.7, 52.3, 0.0, 30.0, 1.2], ["wicker_basket_01", 0, 4.75, 52.35, 0.55, 48.0, 1.7],
	# Sur le ponton
	["wooden_crate_01", 0, -0.95, 69.6, -0.02, 88.0, 1.1], ["wooden_bucket_01", 0, -1.05, 66.0, -0.02, 30.0, 0.8],
	# Chantier de Maître Calfat
	["wooden_barrels_01", 1, 13.9, 49.4, -0.02, 70.0, 1.05], ["wooden_bucket_01", 0, 14.6, 49.0, -0.02, 10.0, 0.85], ["wooden_barrels_01", 2, 21.8, 47.4, -0.02, 25.0, 1.0],
]


func _ready() -> void:
	_hasard.seed = 61
	_bloc(Vector3(0, HAUT - 1.5, (Z_TERRE + Z_MER) / 2.0), Vector3(DEMI * 2.0, 3.0, Z_MER - Z_TERRE), "Quai")
	_bloc(GRUE + Vector3(0, 1.5, 0), Vector3(0.9, 3.0, 0.9))
	_bloc(CALE + Vector3(0, 0.9, 0), Vector3(2.3, 1.8, 6.0), "Bois", CALE_TOUR)
	_bloc(Vector3(-10.2, 1.9, 52.3), Vector3(3.8, 1.8, 0.4))
	_accrocher(LANTERNES, HAUT)
	for x: float in BORNES:
		_bloc(Vector3(x, HAUT + 0.3, Z_MER - 0.75), Vector3(0.4, 0.6, 0.4))
	# Les sols et la première image du jeu d'abord (voir nature.gd).
	for i in 2:
		await get_tree().process_frame
	_dessiner(_quai, 0.0)
	_dessiner(_ponton, 0.0)
	_dessiner(_amarres, 70.0)
	_dessiner(_grue, 0.0)
	_dessiner(_sechoir, 90.0)
	_dessiner(_chantier, 90.0)
	_dessiner(_poteaux, 0.0)
	_dessiner(_sacs, 75.0)
	_garnir(MARCHANDISES, HAUT)


func _quai() -> void:
	var paves := _pierre("paves", Color(0.72, 0.68, 0.62), 0.42, 1.0)
	var mur := _pierre("pierre", Color(0.66, 0.63, 0.58), 0.4)
	var dalles := _dalles()
	var bas := -2.2
	_a._quad(paves, [Vector3(-DEMI, HAUT, Z_TERRE), Vector3(DEMI, HAUT, Z_TERRE), Vector3(DEMI, HAUT, Z_MER), Vector3(-DEMI, HAUT, Z_MER)], Vector3.UP)
	_a._quad(mur, [Vector3(-DEMI, bas, Z_MER), Vector3(DEMI, bas, Z_MER), Vector3(DEMI, HAUT, Z_MER), Vector3(-DEMI, HAUT, Z_MER)], Vector3.BACK)
	for cote in [-1.0, 1.0]:
		_a._quad(mur, [Vector3(cote * DEMI, bas, Z_TERRE), Vector3(cote * DEMI, bas, Z_MER), Vector3(cote * DEMI, HAUT, Z_MER), Vector3(cote * DEMI, HAUT, Z_TERRE)], Vector3(cote, 0, 0))
	# Grosses dalles de bordure, usées et jamais tout à fait alignées.
	for bord in [[Vector3(-DEMI, 0, Z_MER), Vector3(DEMI, 0, Z_MER), 0.62, 0.34], [Vector3(-DEMI, 0, Z_TERRE), Vector3(-DEMI, 0, Z_MER - 0.5), 0.5, 0.3],
			[Vector3(DEMI, 0, Z_TERRE), Vector3(DEMI, 0, Z_MER - 0.5), 0.5, 0.3], [Vector3(-DEMI, 0, Z_TERRE), Vector3(DEMI, 0, Z_TERRE), 0.42, 0.2]]:
		var de: Vector3 = bord[0]
		var vers: Vector3 = bord[1]
		var sens := (vers - de).normalized()
		var s := 0.0
		while s < de.distance_to(vers) - 0.2:
			var l: float = minf(_hasard.randf_range(0.8, 1.45), de.distance_to(vers) - s)
			var p: Vector3 = de + sens * (s + l / 2.0) + Vector3.UP * (HAUT + 0.025 - bord[3] / 2.0 + _hasard.randf_range(-0.012, 0.012))
			p += sens.cross(Vector3.UP) * _hasard.randf_range(-0.03, 0.03)
			var t := Transform3D(Basis.looking_at(sens) * Basis.from_euler(Vector3(_hasard.randf_range(-0.006, 0.006), _hasard.randf_range(-0.012, 0.012), 0)), p)
			_dalle(dalles[_hasard.randi() % 3], Vector3(bord[2], bord[3], l - 0.025), t)
			s += l
	# Contreforts et échelle de fer, côté mer.
	for x in [-12.6, -8.4, -4.2, 4.2, 8.4, 12.6]:
		_dalle(dalles[1], Vector3(0.7, 2.6, 0.36), Transform3D(Basis.IDENTITY, Vector3(x, -0.62, Z_MER + 0.1)))
	var fer := Atelier._unie(Color(0.16, 0.12, 0.1), 0.75, 0.5)
	for x in [5.45, 5.95]:
		_a._tube(fer, Vector3(x, -1.4, Z_MER + 0.14), Vector3(x, HAUT + 0.1, Z_MER + 0.14), 0.025, 0.025, 6)
	for i in 8:
		_a._tube(fer, Vector3(5.45, -1.2 + 0.29 * i, Z_MER + 0.14), Vector3(5.95, -1.2 + 0.29 * i, Z_MER + 0.14), 0.018, 0.018, 6)
	# Anneaux d'amarrage scellés dans le mur.
	for x in [-10.4, -6.3, 2.9, 7.4, 10.6]:
		_anneau(fer, Vector3(x, 0.52, Z_MER + 0.07), 0.12, 0.018)


func _ponton() -> void:
	var teintes := [_bois(1.0), _bois(0.84), _bois(1.16), _bois(0.7)]
	var z := Z_MER + 0.16
	while z < Z_BOUT:
		var l := _hasard.randf_range(0.21, 0.29)
		var t := Transform3D(Basis.from_euler(Vector3(_hasard.randf_range(-0.012, 0.012), _hasard.randf_range(-0.02, 0.02), _hasard.randf_range(-0.006, 0.006))),
			Vector3(_hasard.randf_range(-0.05, 0.05), 0.965, z + l / 2.0))
		_a._boite(teintes[_hasard.randi() % 4], Vector3(_hasard.randf_range(3.05, 3.25), 0.07, l - 0.02), t)
		z += l
	for x in [-1.25, 0.0, 1.25]:
		_a._poutre(teintes[3], Vector3(x, 0.83, Z_MER), Vector3(x, 0.83, Z_BOUT), 0.16, 0.2)
	var mouille := _bois(0.42)
	for i in 5:
		var pz := Z_MER + 1.0 + 2.25 * i
		_a._poutre(teintes[3], Vector3(-1.8, 0.62, pz), Vector3(1.8, 0.62, pz), 0.18, 0.2)
		_a._poutre(mouille, Vector3(-1.6, -1.2, pz + 0.1), Vector3(1.6, 0.5, pz + 0.1), 0.1, 0.12)
		for cote in [-1.0, 1.0]:
			var haut := 1.85 if i % 2 == 0 else 1.25
			var pied := Vector3(cote * 1.78, 0, pz)
			var penche := Vector3(_hasard.randf_range(-0.05, 0.05), 0, _hasard.randf_range(-0.05, 0.05))
			_a._tube(mouille, pied + Vector3.DOWN * 4.0, pied + Vector3.UP * 0.45, 0.17, 0.155, 10)
			_a._tube(teintes[1], pied + Vector3.UP * 0.45, pied + penche + Vector3.UP * haut, 0.155, 0.14, 10)
			_a._tube(teintes[2], pied + penche + Vector3.UP * haut, pied + penche + Vector3.UP * (haut + 0.05), 0.14, 0.07, 10)
			_a._tube(teintes[2], pied + penche + Vector3.UP * (haut + 0.05), pied + penche + Vector3.UP * (haut + 0.052), 0.07, 0.0, 10)
			if i % 2 == 0:
				_enrouler(pied + penche * 0.8 + Vector3.UP * 1.35, 0.15, 4)
	# Cordes d'une tête de pilotis à l'autre.
	for cote in [-1.78, 1.78]:
		for i in 2:
			var c := Z_MER + 1.0 + 4.5 * i
			if cote > 0.0 and i == 0:
				continue  # place libre pour monter à bord
			_a._cordage(Vector3(cote, 1.42, c), Vector3(cote, 1.42, c + 4.5), 0.024, 0.3)


func _amarres() -> void:
	var fonte := Atelier._unie(Color(0.09, 0.085, 0.085), 0.55, 0.6)
	for i in BORNES.size():
		_borne(Vector3(BORNES[i], HAUT, Z_MER - 0.75), i % 2 == 0)
	_ancre(Vector3(4.6, HAUT, 57.2))
	_a._lover(Vector3(3.7, HAUT, 57.0), 0.36)
	# Boulets en pile à côté du canon.
	for b in [Vector3(0, 0, 0), Vector3(0.21, 0, 0), Vector3(0.105, 0, 0.18), Vector3(0.105, 0.17, 0.06)]:
		var profil := []
		for k in 7:
			profil.append(Vector2(sin(PI * k / 6.0), -cos(PI * k / 6.0)) * 0.1)
		_a._tour(fonte, profil, Transform3D(Basis.IDENTITY, Vector3(9.0, HAUT + 0.1, 58.2) + b), 10)


## Sacs de grain empilés et tonneaux couchés, calés par des coins de bois.
func _sacs() -> void:
	var toiles := _toiles()
	for g in [Vector3(-12.0, HAUT, 57.9), Vector3(8.4, HAUT, 56.4), Vector3(-1.05, 0.995, 68.4)]:
		for s in [Vector3(0, 0, 0), Vector3(0.05, 0, 0.52), Vector3(0.02, 0, -0.5), Vector3(0.02, 0.25, 0.25), Vector3(-0.02, 0.25, -0.27), Vector3(0, 0.49, 0.02)]:
			if g.z > Z_MER and (s.y > 0.3 or s.z < -0.3):
				continue
			var t := Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.25, 0.25), _hasard.randf_range(-0.07, 0.07))), g + s + Vector3.UP * 0.14)
			_sac(toiles[_hasard.randi() % 3], t)
	_bloc(Vector3(-12.0, HAUT + 0.35, 57.9), Vector3(0.9, 0.7, 1.5))
	_bloc(Vector3(8.4, HAUT + 0.35, 56.4), Vector3(0.9, 0.7, 1.5))
	var cale := _bois(0.7)
	for k in 5:
		var p := Vector3(-5.9 + 0.86 * k, HAUT + 0.42, 57.4) if k < 3 else Vector3(-5.47 + 0.86 * (k - 3), HAUT + 1.16, 57.4)
		var m := _poser("wine_barrel_01", 0, p + Vector3(0, 0, -0.48), 0.0, 1.1)
		m.basis = Basis(Vector3.BACK, 0.7 * k) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.1)
	for z in [57.1, 57.7]:
		_a._poutre(cale, Vector3(-6.5, HAUT + 0.03, z), Vector3(-3.6, HAUT + 0.03, z), 0.12, 0.08)
		for x in [-6.4, -3.68]:
			_a._boite(cale, Vector3(0.18, 0.2, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, HAUT + 0.14, z)))
	_bloc(Vector3(-5.04, HAUT + 0.7, 57.4), Vector3(2.7, 1.4, 1.0))


func _poteaux() -> void:
	for l in LANTERNES:
		_poteau(l)
