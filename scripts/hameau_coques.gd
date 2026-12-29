extends "res://scripts/hameau_mycelia.gd"
## Le camp d'Octave le récupérateur (Cimetière des Coques) : une coque retournée calée sur des étais lui sert de toit ; dessous, sa couchette ;
## devant, le feu, l'établi où il range les affaires des noyés, l'ancre, un canon à demi ensablé. Et, à l'autre bout de l'île, les tombes des
## marins qu'il a enterrés. Posé par ile_thematique.gd (+Z regarde le centre de l'île).

const Epave := preload("res://scripts/epave.gd")
const FEU := Vector3(0.6, 0, 1.9)
const COQUE := Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, PI * 5.0 / 6.0), Vector3(0, 2.42, -5.0))
const ETAIS := [-3.9, -1.2, 1.7, 4.2]
const ETABLI := Vector3(5.0, 0, 0.7)
const COUCHE := Vector3(-3.3, 0, -4.0)
const ANCRE := Vector3(-5.6, 0, 1.6)
const CANON := Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.16), Vector3(-4.6, 0.2, 4.7))
const LAMPES := [Vector3(3.5, 4.8, -1.0), Vector3(-2.9, 5.6, 1.0)]
const SIEGES := [[-1.6, 2.5, 0.95, 80.0, 0.2], [0.8, 4.2, 1.0, 5.0, 0.2]]
const AFFAIRES := [
	["mantel_clock_01", 0, 5.05, -0.35, 0.86, -80.0, 1.0], ["seadogs_compass", 0, 4.8, 0.2, 0.86, -60.0, 1.3], ["brass_goblets", 0, 5.1, 0.65, 0.86, 0.0, 1.0],
	["wooden_handle_saber", 0, 4.75, 1.15, 0.88, 95.0, 1.0], ["wine_bottles_01", 0, 5.15, 1.65, 0.86, -90.0, 1.0], ["marble_bust_01", 0, 5.9, 2.6, 0.0, -110.0, 1.0],
	["ornate_mirror_01", 0, 5.75, -1.5, 0.0, -75.0, 1.0], ["wooden_crate_01", 0, 3.2, -4.4, 0.0, 12.0, 1.0], ["treasure_chest", 0, 1.3, -4.6, 0.0, 5.0, 1.0],
	["wooden_barrels_01", 0, 4.6, -4.2, 0.0, 60.0, 1.0], ["wooden_stool_01", 0, -1.7, -3.6, 0.0, 30.0, 1.0], ["wooden_lantern_01", 0, -1.7, -3.6, 0.46, 0.0, 1.0],
	["wooden_bucket_01", 0, 2.2, 1.2, 0.0, 40.0, 1.0], ["brass_pot_01", 0, 1.5, 2.6, 0.0, 10.0, 1.0], ["wicker_basket_01", 0, 4.4, 2.7, 0.0, 75.0, 1.1],
]
## Tombes, dans le repère de l'île : x, z ; puis chaque tertre : x, z, tour, signe (0 rames, 1 planche, 2 gouvernail).
const CIMETIERE := Vector2(-22.7, 7.7)
const TERTRES := [[-4.7, -1.6, 34.0, 0], [-3.4, -3.2, 22.0, 1], [-1.7, -4.2, 9.0, 2], [0.2, -4.5, -2.0, 0], [2.1, -4.1, -12.0, 1], [3.7, -3.0, -24.0, 0], [4.9, -1.3, -36.0, 1]]


func _ready() -> void:
	_hasard.seed = 613
	_accrocher(LAMPES, 0.0)
	_garnir(AFFAIRES, 0.0)
	var abri := Epave.echouer("retournee")
	abri.name = "Abri"
	abri.transform = COQUE
	add_child(abri)
	_bloc(ETABLI + Vector3.UP * 0.43, Vector3(0.8, 0.86, 2.9), "Etabli")
	_bloc(COUCHE + Vector3.UP * 0.25, Vector3(1.9, 0.5, 0.9), "Couchette")
	_bloc(ANCRE + Vector3.UP * 0.8, Vector3(1.3, 1.6, 0.7), "Ancre")
	_bloc(CANON * Vector3(0, 0.1, 0), Vector3(0.45, 0.5, 2.1), "Canon", 40.0)
	for b: Array in SIEGES:
		_bloc(Vector3(b[0], 0.18, b[1]), Vector3(b[2] * 2.0, 0.4, 0.4), "Bois", -b[3])
	for x: float in ETAIS:
		_bloc(Vector3(x, 0.95, -2.45), Vector3(0.2, 1.9, 0.2), "Etai")
	var ile := transform.affine_inverse()
	var sol := get_parent().get_node("Plage")
	var tombes := ile * Transform3D(Basis(Vector3.UP, atan2(-CIMETIERE.x, -CIMETIERE.y)), Vector3(CIMETIERE.x, sol.altitude(CIMETIERE.x, CIMETIERE.y), CIMETIERE.y))
	_bloc(tombes * Vector3(0, 0.8, -6.3), Vector3(1.2, 1.6, 1.2), "Ancre")
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	_dessiner(_sous_la_coque, 90.0)
	_dessiner(_autour_du_feu, 80.0)
	_dessiner(_etabli, 70.0)
	_dessiner(_debris, 90.0)
	_ardeur = 2.2
	_flammes(FEU, 0.85)
	_dessiner(_tombes, 110.0, tombes)
	var veilleuse := OmniLight3D.new()
	veilleuse.light_color = Color(1.0, 0.68, 0.36)
	veilleuse.light_energy = 0.7
	veilleuse.omni_range = 6.0
	veilleuse.distance_fade_enabled = true
	veilleuse.distance_fade_begin = 40.0
	veilleuse.position = tombes * Vector3(0, 0.9, -3.2)
	add_child(veilleuse)


## Étais qui tiennent le plat-bord, couchette de voile, plancher de fortune, filet et lanterne pendue.
func _sous_la_coque() -> void:
	var gris := Epave.matiere()
	for x: float in ETAIS:
		_a._tube(gris, Vector3(x, -0.2, -2.42), Vector3(x + _hasard.randf_range(-0.08, 0.08), 2.12, -2.5), 0.085, 0.07, 9)
		_enrouler(Vector3(x, 1.86, -2.47), 0.1, 4)
		_a._poutre(gris, Vector3(x - 0.3, 0.02, -2.42), Vector3(x + 0.3, 0.02, -2.42), 0.2, 0.07)
	for i in 9:
		var z := -3.1 - i * 0.24
		_a._poutre(_bois(_hasard.randf_range(0.7, 1.0)), Vector3(-4.6 + _hasard.randf() * 0.4, 0.03, z), Vector3(-1.2 + _hasard.randf() * 0.4, 0.03, z), 0.22, 0.05)
	# Couchette : cadre de planches, paillasse, couverture, traversin.
	for s in [-1.0, 1.0]:
		_a._poutre(_bois(0.8), COUCHE + Vector3(-0.95, 0.28, s * 0.42), COUCHE + Vector3(0.95, 0.28, s * 0.42), 0.05, 0.2)
		_a._poutre(_bois(0.8), COUCHE + Vector3(s * 0.93, 0.0, 0), COUCHE + Vector3(s * 0.93, 0.62 if s < 0.0 else 0.4, 0), 0.06, 0.86)
	_a._boite(_toile(Color(0.5, 0.45, 0.35)), Vector3(1.82, 0.16, 0.78), Transform3D(Basis.IDENTITY, COUCHE + Vector3(0, 0.36, 0)))
	_a._boite(_toile(Color(0.2, 0.26, 0.3)), Vector3(1.2, 0.05, 0.84), Transform3D(Basis(Vector3.BACK, 0.02), COUCHE + Vector3(0.28, 0.46, 0)))
	_sac(_toile(Color(0.55, 0.5, 0.4)), Transform3D(Basis(Vector3.BACK, PI / 2.0).scaled(Vector3(0.55, 0.55, 0.55)), COUCHE + Vector3(-0.55, 0.47, 0)))
	_a._lover(Vector3(0.2, 0.03, -3.6), 0.3)
	_a._lover(Vector3(-5.2, 0.03, -2.6), 0.36)
	# Pagaies et espars appuyés contre la coque.
	for i in 3:
		_rame(Transform3D(Basis(Vector3.RIGHT, -0.3) * Basis(Vector3.BACK, 0.08 * i - 0.05), Vector3(5.6 + i * 0.25, 0.0, -2.0)), 2.6)


## Une rame dressée selon +Y, pelle en l'air.
func _rame(tr: Transform3D, long: float) -> void:
	var gris := Epave.matiere()
	_a._tube(gris, tr * Vector3.ZERO, tr * Vector3(0, long * 0.72, 0), 0.026, 0.03, 8)
	_a._boite(gris, Vector3(0.15, long * 0.3, 0.024), tr * Transform3D(Basis.IDENTITY, Vector3(0, long * 0.85, 0)))


func _autour_du_feu() -> void:
	_braises(FEU, 0.95)
	for b: Array in SIEGES:
		var axe := Vector3(1, 0, 0.06) if absf(b[0]) < 1.0 else Vector3(0.2 * signf(b[0]), 0, 1).normalized()
		var p := Vector3(b[0], b[4] * 0.8, b[1])
		_a._tube(Epave.matiere(), p - axe * b[2], p + axe * b[2], b[4], b[4] * 0.92, 12)


## Un panneau d'écoutille posé sur deux tonneaux ; un drap où sèchent les affaires des noyés.
func _etabli() -> void:
	for s in [-1.0, 1.0]:
		_a._poutre(_bois(0.7), ETABLI + Vector3(-0.3, 0.0, s), ETABLI + Vector3(0.0, 0.8, s), 0.09, 0.09)
		_a._poutre(_bois(0.7), ETABLI + Vector3(0.3, 0.0, s), ETABLI + Vector3(0.0, 0.8, s), 0.09, 0.09)
		_a._poutre(_bois(0.75), ETABLI + Vector3(-0.38, 0.78, s), ETABLI + Vector3(0.38, 0.78, s), 0.08, 0.08)
	for i in 4:
		_a._poutre(Epave.matiere(), ETABLI + Vector3(-0.3 + i * 0.2, 0.835, -1.45 + _hasard.randf() * 0.08), ETABLI + Vector3(-0.3 + i * 0.2, 0.835, 1.45 - _hasard.randf() * 0.08), 0.19, 0.045)


## L'ancre, le canon, des membrures et des planches triées contre l'abri.
func _debris() -> void:
	_ancre(ANCRE)
	_canon_ensable(CANON)
	var gris := Epave.matiere()
	for i in 9:
		var y := 0.06 + (i / 4) * 0.09
		var x := -6.5 + (i % 4) * 0.24 + (i / 4) * 0.1
		_a._poutre(gris, Vector3(x, y, -1.2 + _hasard.randf_range(-0.2, 0.2)), Vector3(x + _hasard.randf_range(-0.05, 0.05), y, -3.7 + _hasard.randf_range(-0.3, 0.3)), 0.21, 0.06)


func _ancre(o: Vector3) -> void:
	var fonte := Atelier._unie(Color(0.2, 0.1, 0.06), 0.9, 0.25)
	var haut := o + Vector3(0.28, 1.6, -0.45)
	_a._tube(fonte, o + Vector3(0, 0.05, 0), haut, 0.07, 0.05, 10)
	_a._poutre(Epave.matiere(), haut + Vector3(-0.68, -0.14, -0.3), haut + Vector3(0.68, -0.14, 0.3), 0.13, 0.14)
	_anneau(fonte, haut + Vector3(0.02, 0.2, -0.04), 0.12, 0.022)
	for cote in [-1.0, 1.0]:
		var avant := o + Vector3(0, 0.05, 0)
		for k in range(1, 8):
			var a := k / 7.0 * 1.15
			var ici := o + Vector3(sin(a) * 0.8 * cote, 0.05 + (1.0 - cos(a)) * 0.8, sin(a) * -0.1)
			_a._tube(fonte, avant, ici, 0.068 - 0.005 * k, 0.063 - 0.005 * k, 8)
			avant = ici
		_a._boite(fonte, Vector3(0.05, 0.3, 0.27), Transform3D(Basis.from_euler(Vector3(0, 0, -0.5 * cote)), avant + Vector3(-0.04 * cote, -0.05, 0)))


## Canon de fonte rouillée, sans affût, la gueule vers -Z.
func _canon_ensable(tr: Transform3D) -> void:
	var rouille := Atelier._unie(Color(0.17, 0.085, 0.055), 0.92, 0.2)
	var profil := [Vector2(0.0, -1.22), Vector2(0.05, -1.2), Vector2(0.065, -1.14), Vector2(0.04, -1.08), Vector2(0.2, -1.02), Vector2(0.24, -0.98), Vector2(0.24, -0.9), Vector2(0.215, -0.88), Vector2(0.2, -0.35),
		Vector2(0.225, -0.33), Vector2(0.225, -0.27), Vector2(0.185, -0.25), Vector2(0.16, 0.55), Vector2(0.18, 0.57), Vector2(0.18, 0.61), Vector2(0.15, 0.63), Vector2(0.14, 0.95), Vector2(0.19, 1.06), Vector2(0.18, 1.12), Vector2(0.09, 1.12), Vector2(0.085, 0.7), Vector2(0.0, 0.7)]
	_a._tour(rouille, profil, tr * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO), 20)
	_a._tube(rouille, tr * Vector3(-0.32, 0, -0.05), tr * Vector3(0.32, 0, -0.05), 0.055, 0.055, 10)


## Les marins sans nom : un tertre chacun, bordé de pierres, une croix de rames ou une planche gravée, et des bougies.
func _tombes() -> void:
	var sable := _pierre("sable", Color(0.55, 0.58, 0.62), 0.55, 0.0, 0.9)
	var gris := Epave.matiere()
	var cire := Atelier._unie(Color(0.78, 0.7, 0.55), 0.6, 0.0)
	var feu := Atelier._unie(Color(1.0, 0.72, 0.3), 0.5, 0.0, 3.0)
	for t: Array in TERTRES:
		var tr := Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), Vector3(t[0], 0, t[1]))
		_a._tour(sable, [Vector2(1.0, -0.06), Vector2(0.92, 0.04), Vector2(0.74, 0.12), Vector2(0.5, 0.18), Vector2(0.25, 0.205), Vector2(0.0, 0.21)], tr * Transform3D(Basis.from_scale(Vector3(0.46, 1, 1.02)), Vector3.ZERO), 22)
		for k in 15:
			var a := TAU * k / 15.0 + _hasard.randf_range(-0.08, 0.08)
			Nature.poser(self, "rock_moss_set_02", _ou * (tr * Vector3(sin(a) * 0.52, -0.02, cos(a) * 1.08)), _hasard.randf() * 360.0, _hasard.randf_range(0.16, 0.26), k)
		var tete := tr * Transform3D(Basis(Vector3.RIGHT, _hasard.randf_range(-0.12, 0.06)) * Basis(Vector3.BACK, _hasard.randf_range(-0.1, 0.1)), Vector3(0, -0.1, -1.12))
		if t[3] == 0:
			for s in [-1.0, 1.0]:
				_rame(tete * Transform3D(Basis(Vector3.BACK, 0.5 * s), Vector3(0.42 * s, 0, 0.03 * s)), 1.75)
			_enrouler(tete * Vector3(0, 0.77, 0), 0.055, 3)
		elif t[3] == 1:
			_a._boite(gris, Vector3(0.42, 1.0, 0.05), tete * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)))
			_a._boite(gris, Vector3(0.66, 0.16, 0.06), tete * Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0, 0.82, 0.03)))
			# Traits gravés au couteau : un par jour passé en mer.
			var noir := Atelier._unie(Color(0.05, 0.045, 0.04), 1.0, 0.0)
			for k in 7:
				_a._boite(noir, Vector3(0.012, 0.1, 0.006), tete * Transform3D(Basis(Vector3.BACK, _hasard.randf_range(-0.12, 0.12)), Vector3(-0.13 + k * 0.043, 0.6, 0.027)))
		else:
			_a._tube(gris, tete * Vector3.ZERO, tete * Vector3(0, 0.95, 0), 0.05, 0.045, 9)
			_barre(tete * Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0.06)))
		for k in 1 + _hasard.randi() % 3:
			var p := tr * Vector3(-0.24 + k * 0.2, 0.0, 1.26 + _hasard.randf() * 0.12)
			var h := _hasard.randf_range(0.07, 0.17)
			_a._tube(cire, p, p + Vector3.UP * h, 0.03, 0.026, 9)
			_a._tour(feu, [Vector2(0.0, 0.0), Vector2(0.011, 0.014), Vector2(0.0, 0.055)], Transform3D(Basis.IDENTITY, p + Vector3.UP * (h + 0.008)), 7)
	_ancre(Vector3(0, 0, -6.3))


## Roue de gouvernail à huit rayons, face à +Z.
func _barre(tr: Transform3D) -> void:
	var gris := Epave.matiere()
	_a._tour(gris, [Vector2(0.0, 0.05), Vector2(0.075, 0.05), Vector2(0.09, 0.0), Vector2(0.075, -0.05), Vector2(0.0, -0.05)], tr * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 12)
	for k in 8:
		# Un rayon a cassé.
		if k == 5:
			continue
		var d := Vector3(cos(k * TAU / 8.0), sin(k * TAU / 8.0), 0)
		_a._tube(gris, tr * (d * 0.06), tr * (d * 0.52), 0.017, 0.022, 7)
	for k in 24:
		var a := TAU * k / 24.0
		var b := TAU * (k + 1) / 24.0
		_a._poutre(gris, tr * (Vector3(cos(a), sin(a), 0) * 0.36), tr * (Vector3(cos(b), sin(b), 0) * 0.36), 0.05, 0.05)
