extends "res://scripts/hameau_mycelia.gd"
## Chez Firmin l'allumeur (Marais des Lanternes) : cabane de planches sur pilotis au toit de bardeaux moussus, perron et escalier,
## appentis à huile (fûts, fioles, lanternes à réparer), feu, canot tiré au sec, guirlande de lanternes. Posé par ile_thematique.gd.

const Navire := preload("res://scripts/navire.gd")
## Pied de la cabane, largeur, profondeur, hauteur du plancher et des murs.
const CABANE := Vector3(2.2, 0, -4.0)
const LARGE := 4.6
const PROFOND := 3.6
const PLANCHER := 1.05
const MUR := 2.35
const FEU := Vector3(-0.2, 0, 1.7)
const TRONCS := [[1.9, 2.6, 0.95, 70.0, 0.22], [-0.3, 4.0, 1.0, 4.0, 0.24]]
const APPENTIS := Vector3(-4.3, 0, -2.2)
const MATS := [Vector3(-4.6, 0, 4.2), Vector3(4.6, 0, 3.6), Vector3(5.6, 0, -1.0)]
const AFFAIRES := [
	["wooden_barrels_01", 0, -5.6, -3.6, 0.0, 20.0, 1.0], ["wooden_crate_01", 0, -3.0, -3.7, 0.0, 12.0, 1.0], ["wooden_crate_02", 0, 5.4, -4.4, 0.0, 30.0, 1.0],
	["wooden_bucket_01", 0, -2.6, -1.0, 0.0, 70.0, 1.0], ["wicker_basket_02", 0, 5.2, -2.6, 0.0, 130.0, 1.1], ["ceramic_pot", 0, 4.05, -1.55, 1.07, 0.0, 0.9],
	["wooden_stool_01", 0, -5.4, -0.9, 0.0, 15.0, 1.0], ["wicker_basket_01", 0, 0.55, -1.65, 1.07, 10.0, 0.9], ["jug_01", 0, 1.9, 2.6, 0.4, 40.0, 1.0],
]


func _ready() -> void:
	_hasard.seed = 731
	for l in [Vector3(-6.0, -0.2, 1.0), Vector3(6.6, 1.6, -1.0)]:
		_accrocher([l], 0.0)
	var perron := Node3D.new()
	perron.name = "Lanterne"
	perron.position = CABANE + Vector3(1.0, PLANCHER + 1.9, PROFOND / 2.0 + 0.8)
	add_child(perron)
	_bloc(CABANE + Vector3(0, PLANCHER + MUR / 2.0, 0), Vector3(LARGE, MUR, PROFOND), "Maison")
	_bloc(CABANE + Vector3(0, PLANCHER / 2.0, 0.65), Vector3(LARGE, PLANCHER, PROFOND + 1.3), "Bois")
	# Rampe invisible sur l'escalier.
	var rampe := StaticBody3D.new()
	rampe.name = "Bois"
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	forme.shape.size = Vector3(1.2, 0.1, 2.0)
	rampe.add_child(forme)
	var haut := CABANE + Vector3(0, PLANCHER - 0.05, PROFOND / 2.0 + 1.3)
	var bas := haut + Vector3(0, -PLANCHER, 1.55)
	rampe.transform = Transform3D(Basis.looking_at(bas - haut), (haut + bas) / 2.0)
	add_child(rampe, true)
	for b: Array in TRONCS:
		_bloc(Vector3(b[0], 0.2, b[1]), Vector3(b[2] * 2.0, 0.46, 0.44), "Bois", -b[3])
	_bloc(APPENTIS + Vector3(0, 0.45, 0), Vector3(2.4, 0.9, 0.8), "Etal")
	_bloc(FEU + Vector3.UP * 0.2, Vector3(1.1, 0.5, 1.1), "Foyer")
	_garnir(AFFAIRES, 0.0)
	var canot: Node3D = Navire.construire("canot")
	canot.transform = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.16), Vector3(-6.3, 0.22, 2.6))
	add_child(canot)
	_bloc(canot.position + Vector3.UP * 0.15, Vector3(1.6, 0.9, 4.0), "Canot", rad_to_deg(0.5))
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	_dessiner(_cabane, 160.0)
	_dessiner(_toit, 160.0)
	_dessiner(_appentis, 80.0)
	_dessiner(_feu_commun, 90.0)
	_dessiner(_poteaux, 90.0)
	_dessiner(_guirlande, 90.0)
	_ardeur = 1.4
	_flammes(FEU, 0.8)


func _poteaux() -> void:
	_poteau(Vector3(-6.0, -0.2, 1.0), 0.0)
	_poteau(Vector3(6.6, 1.6, -1.0), 0.0)


func _petite_lanterne(p: Vector3, k: float) -> void:
	_poser("wooden_lantern_01", 0, p - Vector3.UP * 0.55 * k, _hasard.randf() * 360.0, k)
	_a._tour(Atelier._unie(Color(1.0, 0.62, 0.22), 1.0, 0.0, 2.6), [Vector2(0, 0), Vector2(0.022, 0.024), Vector2(0.016, 0.06), Vector2(0, 0.11)], Transform3D(Basis.IDENTITY, p - Vector3.UP * 0.45 * k), 7)


## Mur de planches verticales inégales entre x0 et x1, percé des `trous` (x, y bas, y haut, demi-largeur).
func _pan(t: Transform3D, long: float, trous: Array, pignon: float) -> void:
	var bois := [_bois(0.6), _bois(0.72), _bois(0.5), _bois(0.8)]
	var x := -long / 2.0
	while x < long / 2.0 - 0.03:
		var l := minf(_hasard.randf_range(0.15, 0.25), long / 2.0 - x)
		var c := x + l / 2.0
		var y1 := MUR + pignon * (1.0 - absf(c) / (long / 2.0))
		var morceaux := [[-0.06, y1]]
		for f: Array in trous:
			if absf(c - f[0]) < f[3]:
				morceaux = [[-0.06, f[1]], [f[2], y1]]
		for m: Array in morceaux:
			if m[1] - m[0] > 0.05:
				_a._boite(bois[_hasard.randi() % 4], Vector3(l - 0.012, m[1] - m[0], 0.045), t * Transform3D(Basis(Vector3.BACK, _hasard.randfn(0, 0.004)), Vector3(c, (m[0] + m[1]) / 2.0, _hasard.randf_range(-0.012, 0.012))))
		x += l
	# Lambourdes et noir derrière les fentes.
	_a._boite(Atelier._unie(Color(0.02, 0.016, 0.012), 1.0, 0.0), Vector3(long - 0.1, MUR, 0.01), t * Transform3D(Basis.IDENTITY, Vector3(0, MUR / 2.0, -0.09)))
	for y in [0.14, MUR - 0.1]:
		_a._boite(bois[2], Vector3(long + 0.05, 0.13, 0.05), t * Transform3D(Basis.IDENTITY, Vector3(0, y, 0.045)))


func _cabane() -> void:
	var bois := [_bois(0.62), _bois(0.74), _bois(0.5), _bois(0.82)]
	var pierre := _pierre("rocher_moussu", Color(0.8, 0.82, 0.72), 0.5)
	var o := CABANE + Vector3.UP * PLANCHER
	# Pilotis sur leurs pierres, croisillons.
	for i in 4:
		for j in 3:
			var p := CABANE + Vector3(-LARGE / 2.0 + 0.15 + (LARGE - 0.3) * i / 3.0, 0, -PROFOND / 2.0 + 0.15 + (PROFOND + 1.0) * j / 2.0)
			_a._tube(bois[(i + j) % 4], p - Vector3.UP * 0.4, p + Vector3.UP * (PLANCHER - 0.1), 0.12, 0.1, 9)
			_a._tour(pierre, [Vector2(0.24, -0.1), Vector2(0.25, 0.05), Vector2(0.16, 0.12), Vector2(0, 0.12)], Transform3D(Basis(Vector3.UP, _hasard.randf()), p), 8)
	for i in 3:
		var x := CABANE.x - LARGE / 2.0 + 0.15 + (LARGE - 0.3) * i / 3.0
		_a._poutre(bois[2], Vector3(x, 0.15, CABANE.z + PROFOND / 2.0 + 1.1), Vector3(x + LARGE / 3.0, PLANCHER - 0.2, CABANE.z + PROFOND / 2.0 + 1.1), 0.07, 0.07)
	for z in [-PROFOND / 2.0, 0.3, PROFOND / 2.0 + 1.2]:
		_a._poutre(bois[1], CABANE + Vector3(-LARGE / 2.0 - 0.15, PLANCHER - 0.13, z), CABANE + Vector3(LARGE / 2.0 + 0.15, PLANCHER - 0.13, z), 0.14, 0.16)
	# Plancher du perron.
	var x := -LARGE / 2.0 - 0.08
	while x < LARGE / 2.0:
		var l := _hasard.randf_range(0.16, 0.24)
		_a._boite(bois[_hasard.randi() % 4], Vector3(l - 0.014, 0.05, 1.42 + _hasard.randf_range(-0.04, 0.05)), Transform3D(Basis.IDENTITY, o + Vector3(x + l / 2.0, -0.025, PROFOND / 2.0 + 0.66)))
		x += l
	# Murs.
	var porte := [0.0, -0.1, 1.95, 0.46]
	_pan(_a._ici(o + Vector3(0, 0, PROFOND / 2.0)), LARGE, [porte, [-1.5, 0.85, 1.6, 0.38], [1.5, 0.85, 1.6, 0.38]], 0.0)
	_pan(_a._ici(o + Vector3(0, 0, -PROFOND / 2.0), Vector3(0, PI, 0)), LARGE, [], 0.0)
	_pan(_a._ici(o + Vector3(LARGE / 2.0, 0, 0), Vector3(0, PI / 2.0, 0)), PROFOND, [[0.0, 0.85, 1.6, 0.4]], 1.6)
	_pan(_a._ici(o + Vector3(-LARGE / 2.0, 0, 0), Vector3(0, -PI / 2.0, 0)), PROFOND, [[0.0, 0.85, 1.6, 0.4]], 1.6)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_a._poutre(bois[2], o + Vector3(sx * LARGE / 2.0, -0.1, sz * PROFOND / 2.0), o + Vector3(sx * LARGE / 2.0, MUR + 0.05, sz * PROFOND / 2.0), 0.15, 0.15)
	_huis(o + Vector3(0, 0, PROFOND / 2.0))
	_vitres(_a._ici(o + Vector3(-1.5, 1.22, PROFOND / 2.0)), 0.38)
	_vitres(_a._ici(o + Vector3(1.5, 1.22, PROFOND / 2.0)), 0.38)
	_vitres(_a._ici(o + Vector3(LARGE / 2.0, 1.22, 0), Vector3(0, PI / 2.0, 0)), 0.4)
	_vitres(_a._ici(o + Vector3(-LARGE / 2.0, 1.22, 0), Vector3(0, -PI / 2.0, 0)), 0.4)
	# Escalier et garde-corps.
	var h := o + Vector3(0, 0, PROFOND / 2.0 + 1.36)
	for i in 5:
		_a._boite(bois[i % 4], Vector3(1.16, 0.05, 0.3), _a._ici(h + Vector3(0, -0.2 - 0.19 * i, 0.12 + 0.29 * i), Vector3(0, _hasard.randfn(0, 0.02), _hasard.randfn(0, 0.012))))
	for s in [-1.0, 1.0]:
		_a._poutre(bois[2], h + Vector3(s * 0.58, -0.1, 0), h + Vector3(s * 0.58, -PLANCHER - 0.08, 1.52), 0.06, 0.2)
		_a._tube(bois[1], h + Vector3(s * 0.62, -PLANCHER, 1.45), h + Vector3(s * 0.62, -PLANCHER + 0.95, 1.45), 0.05, 0.045, 8)
		_a._tube(bois[0], h + Vector3(s * 0.62, 0.84, -0.06), h + Vector3(s * 0.62, -PLANCHER + 0.9, 1.45), 0.035, 0.035, 7)
		for k in 3:
			var p := h + Vector3(s * lerpf(0.64, LARGE / 2.0, k / 2.0), 0, -0.08)
			_a._tube(bois[k], p, p + Vector3.UP * 0.9, 0.05, 0.045, 8)
		_a._tube(bois[0], h + Vector3(s * 0.6, 0.86, -0.08), h + Vector3(s * (LARGE / 2.0 + 0.1), 0.88, -0.08), 0.04, 0.035, 7)
		_a._cordage(h + Vector3(s * 0.64, 0.5, -0.08), h + Vector3(s * LARGE / 2.0, 0.5, -0.08), 0.018, 0.12)
		_a._cordage(h + Vector3(s * LARGE / 2.0, 0.6, -0.08), o + Vector3(s * LARGE / 2.0, 0.6, PROFOND / 2.0), 0.018, 0.1)
		# Poteaux qui portent l'avancée du toit.
		_a._tube(bois[2], h + Vector3(s * LARGE / 2.0, -0.05, -0.12), h + Vector3(s * LARGE / 2.0, 1.72, -0.12), 0.07, 0.06, 9)
	_petite_lanterne(CABANE + Vector3(1.0, PLANCHER + 1.98, PROFOND / 2.0 + 0.8), 1.2)


func _huis(p: Vector3) -> void:
	var bois := _bois(0.9)
	var cadre := _bois(0.5)
	var fer := Atelier._unie(Color(0.09, 0.075, 0.065), 0.7, 0.5)
	for i in 5:
		_a._boite(bois, Vector3(0.166, 1.86, 0.045), _a._ici(p + Vector3(-0.34 + 0.17 * i, 0.96, 0.0)))
	for y in [0.4, 1.55]:
		_a._boite(cadre, Vector3(0.8, 0.12, 0.03), _a._ici(p + Vector3(0, y, 0.035)))
		_a._boite(fer, Vector3(0.5, 0.045, 0.012), _a._ici(p + Vector3(-0.18, y, 0.055)))
	for s in [-1.0, 1.0]:
		_a._boite(cadre, Vector3(0.12, 2.05, 0.12), _a._ici(p + Vector3(s * 0.5, 1.0, 0.03)))
	_a._boite(cadre, Vector3(1.24, 0.14, 0.14), _a._ici(p + Vector3(0, 2.0, 0.03)))
	_anneau_fer(fer, p + Vector3(0.28, 0.95, 0.06), Basis.IDENTITY)


## Fenêtre à quatre carreaux et volets de guingois.
func _vitres(t: Transform3D, l: float) -> void:
	var cadre := _bois(0.5)
	_a._boite(Batisseur.vitre(), Vector3(l * 2.0, 0.76, 0.012), t)
	for s in [-1.0, 1.0]:
		_a._boite(cadre, Vector3(0.07, 0.9, 0.11), t * _a._ici(Vector3(s * (l + 0.02), 0, 0.02)))
		_a._boite(cadre, Vector3(l * 2.0 + 0.2, 0.07, 0.13), t * _a._ici(Vector3(0, s * 0.41, 0.025)))
		var v := t * _a._ici(Vector3(s * (l + 0.24), -0.01, 0.06), Vector3(0, -s * 0.14, s * _hasard.randf_range(-0.03, 0.05)))
		for k in 3:
			_a._boite(_bois(0.85), Vector3(0.125, 0.78, 0.028), v * _a._ici(Vector3(-0.13 + 0.13 * k, 0, 0)))
		for y in [-0.25, 0.25]:
			_a._boite(cadre, Vector3(0.38, 0.07, 0.02), v * _a._ici(Vector3(0, y, 0.022)))
	_a._boite(cadre, Vector3(0.035, 0.76, 0.03), t)
	_a._boite(cadre, Vector3(l * 2.0, 0.035, 0.03), t)


## Deux pans de bardeaux gris, moussus ; le pan avant couvre le perron.
func _toit() -> void:
	var o := CABANE + Vector3.UP * (PLANCHER + MUR)
	var bardeaux := [_bois(0.42), _bois(0.52), _bois(0.62), _bois(0.48), _pierre("rocher_moussu", Color(0.62, 0.7, 0.42), 0.6)]
	var faite := o + Vector3(0, 1.62, 0)
	var dessous := _bois(0.35)
	for pan in [[faite, o + Vector3(0, -0.55, PROFOND / 2.0 + 1.55)], [faite, o + Vector3(0, -0.3, -PROFOND / 2.0 - 0.4)]]:
		var a: Vector3 = pan[0]
		var b: Vector3 = pan[1]
		var long := a.distance_to(b)
		var d := (b - a) / long
		var n := Vector3.RIGHT.cross(d)
		n = n if n.y > 0.0 else -n
		var base := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
		var demi := LARGE / 2.0 + 0.4
		_a._boite(dessous, Vector3(demi * 2.0 - 0.04, 0.04, long), Transform3D(base, (a + b) / 2.0))
		for i in 6:
			var x := lerpf(-demi + 0.1, demi - 0.1, i / 5.0)
			_a._poutre(dessous, a + Vector3(x, -0.08, 0), b + Vector3(x, -0.08, 0), 0.08, 0.1)
		var rangs := int(long / 0.27)
		for r in rangs + 1:
			var x := -demi - _hasard.randf() * 0.1
			while x < demi:
				var l := _hasard.randf_range(0.13, 0.26)
				var c := a + d * minf(0.27 * r + _hasard.randf_range(-0.02, 0.05), long) + Vector3(x + l / 2.0, 0, 0) + n * (0.05 + _hasard.randf_range(0.0, 0.012))
				var mousse := sin(x * 1.7 + r * 0.6) + sin(r * 1.1 - x * 0.8) + _hasard.randf_range(-0.8, 0.8) > 1.25
				if _hasard.randf() > 0.02:
					_a._boite(bardeaux[4 if mousse else _hasard.randi() % 4], Vector3(l - 0.01, 0.024, 0.38), Transform3D(base * Basis.from_euler(Vector3(0.06 * signf(d.z), _hasard.randfn(0, 0.02), _hasard.randfn(0, 0.02))), c))
				x += l
	for s in [-1.0, 1.0]:
		_a._boite(bardeaux[0], Vector3(LARGE + 0.9, 0.03, 0.2), _a._ici(faite + Vector3(0, 0.07, s * 0.07), Vector3(s * 0.65, 0, 0)))
	# Tuyau de poêle.
	var fer := Atelier._unie(Color(0.07, 0.055, 0.045), 0.75, 0.5)
	var p := o + Vector3(-1.4, 0.6, -0.8)
	_a._tube(fer, p, p + Vector3(0, 1.7, 0), 0.09, 0.09, 12)
	_a._tour(fer, [Vector2(0.19, 1.82), Vector2(0, 1.96)], Transform3D(Basis.IDENTITY, p), 12)
	for i in 3:
		var a := TAU * i / 3.0
		_a._tube(fer, p + Vector3(cos(a) * 0.08, 1.65, sin(a) * 0.08), p + Vector3(cos(a) * 0.14, 1.85, sin(a) * 0.14), 0.007, 0.007, 4)


## L'atelier de l'allumeur : toit de planches, établi, fût d'huile couché et son robinet, fioles, lanternes en réparation.
func _appentis() -> void:
	var bois := [_bois(0.62), _bois(0.76), _bois(0.5)]
	var o := APPENTIS
	for s in [-1.0, 1.0]:
		_a._tube(bois[0], o + Vector3(s * 1.45, -0.3, 0.75), o + Vector3(s * 1.45, 2.15, 0.75), 0.07, 0.06, 9)
		_a._tube(bois[1], o + Vector3(s * 1.45, -0.3, -0.75), o + Vector3(s * 1.45, 2.6, -0.75), 0.07, 0.06, 9)
		_a._poutre(bois[2], o + Vector3(s * 1.45, 2.66, -1.0), o + Vector3(s * 1.45, 2.08, 1.1), 0.09, 0.09)
	for i in 12:
		_a._boite(bois[i % 3], Vector3(3.3 + _hasard.randf_range(-0.1, 0.1), 0.03, 0.22), _a._ici(o + Vector3(0, 2.75 - 0.055 * i, -1.0 + 0.18 * i), Vector3(0.27, _hasard.randfn(0, 0.01), 0)))
	for i in 5:
		_a._boite(bois[(i + 1) % 3], Vector3(2.9, 0.2, 0.03), _a._ici(o + Vector3(0, 0.3 + 0.24 * i, -0.8)))
	# Établi.
	for i in 4:
		_a._boite(bois[i % 3], Vector3(2.4, 0.05, 0.19), _a._ici(o + Vector3(0, 0.88, -0.3 + 0.2 * i)))
	for x in [-1.1, 1.1]:
		for z in [-0.3, 0.3]:
			_a._poutre(bois[2], o + Vector3(x, -0.05, z), o + Vector3(x, 0.86, z), 0.08, 0.08)
	_a._boite(bois[0], Vector3(2.7, 0.04, 0.24), _a._ici(o + Vector3(0, 1.55, -0.66)))
	var laiton := Atelier._unie(Color(0.5, 0.34, 0.13), 0.4, 0.8)
	var verre := StandardMaterial3D.new()
	verre.albedo_color = Color(0.42, 0.24, 0.05, 0.82)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	verre.roughness = 0.08
	verre.metallic_specular = 0.7
	var bouchon := Atelier._unie(Color(0.42, 0.29, 0.17), 0.95, 0.0)
	for i in 14:
		var p := o + (Vector3(-1.2 + 0.19 * i, 1.57, -0.66) if i < 13 else Vector3(0.1, 0.905, 0.1)) + Vector3(_hasard.randfn(0, 0.02), 0, _hasard.randfn(0, 0.02))
		var k := _hasard.randf_range(0.8, 1.15)
		_a._tour(verre, [Vector2(0, 0), Vector2(0.055 * k, 0.005), Vector2(0.06 * k, 0.11 * k), Vector2(0.022, 0.165 * k), Vector2(0.022, 0.21 * k)], Transform3D(Basis.IDENTITY, p), 11)
		_a._tour(bouchon, [Vector2(0.019, 0.19 * k), Vector2(0.023, 0.235 * k), Vector2(0, 0.237 * k)], Transform3D(Basis.IDENTITY, p), 7)
	_poser("wooden_barrels_01", 0, o + Vector3(0.75, 0.9, 0.0), 90.0, 0.42)
	_a._tube(laiton, o + Vector3(0.75, 1.02, 0.22), o + Vector3(0.75, 1.0, 0.34), 0.014, 0.012, 7)
	_poser("wooden_lantern_01", 0, o + Vector3(-0.8, 0.905, 0.05), 20.0, 0.9)
	_poser("wooden_lantern_01", 0, o + Vector3(-0.35, 0.905, -0.1), 75.0, 0.75)
	_petite_lanterne(o + Vector3(-1.0, 1.98, 0.85), 0.9)
	_poser("wooden_lantern_01", 0, o + Vector3(0.3, 1.45, 0.85), 40.0, 0.9)


func _feu_commun() -> void:
	_braises(FEU, 0.85)
	var fer := Atelier._unie(Color(0.07, 0.065, 0.06), 0.6, 0.7)
	for s in [-1.0, 1.0]:
		_a._tube(_bois(0.7), FEU + Vector3(s * 0.95, -0.2, 0), FEU + Vector3(s * 0.93, 1.25, 0), 0.04, 0.034, 7)
		_a._tube(_bois(0.7), FEU + Vector3(s * 0.93, 1.1, 0), FEU + Vector3(s * 0.93, 1.32, 0.12), 0.025, 0.02, 6)
	_a._tube(_bois(0.8), FEU + Vector3(-1.15, 1.24, 0), FEU + Vector3(1.15, 1.27, 0), 0.03, 0.026, 7)
	_a._tube(fer, FEU + Vector3(0, 1.25, 0), FEU + Vector3(0, 0.92, 0), 0.009, 0.009, 5)
	_a._tour(fer, [Vector2(0, 0), Vector2(0.17, 0.03), Vector2(0.24, 0.14), Vector2(0.24, 0.24), Vector2(0.2, 0.31), Vector2(0.22, 0.34), Vector2(0.18, 0.33), Vector2(0, 0.28)], Transform3D(Basis.IDENTITY, FEU + Vector3.UP * 0.58), 18)
	for b: Array in TRONCS:
		var axe: Vector3 = Vector3(cos(deg_to_rad(b[3])), 0, sin(deg_to_rad(b[3]))) * b[2]
		_rondin(Vector3(b[0], b[4] * 0.86, b[1]) - axe, Vector3(b[0], b[4] * 0.86, b[1]) + axe, b[4])


func _guirlande() -> void:
	var tetes := [CABANE + Vector3(LARGE / 2.0, PLANCHER + 1.9, PROFOND / 2.0 + 1.24)]
	for m: Vector3 in [MATS[2], MATS[1]]:
		_a._tube(_bois(0.66), m - Vector3.UP * 0.4, m + Vector3(0.05, 3.0, 0.03), 0.075, 0.055, 9)
		tetes.append(m + Vector3(0.05, 2.95, 0.03))
	for i in tetes.size() - 1:
		var a: Vector3 = tetes[i]
		var b: Vector3 = tetes[i + 1]
		_a._cordage(a, b, 0.016, 0.4)
		_petite_lanterne((a + b) / 2.0 - Vector3.UP * 0.4, 0.75)
