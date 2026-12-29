extends "res://scripts/camp_code.gd"
## Le campement d'Yvon, sur l'Îlot du Naufragé : abri en voile de fortune, feu et poissons, jours comptés sur une planche,
## toile à eau de pluie, mât de détresse, bûcher de signal, radeau inachevé et reste de son navire sur la grève.
## Repère : centre de l'îlot, plateau à y = 1.

const Carcasse := preload("res://scripts/carcasse.gd")
const SOL := 1.0
const FEU := Vector3(1.9, SOL, 2.1)
const ABRI := Vector3(0.55, SOL, -1.3)
const TOUR_ABRI := 22.0
const EAU := Vector3(4.5, SOL, -0.9)
const MAT := Vector3(3.4, SOL, -4.6)
const BUCHER := Vector3(0.9, SOL, 6.0)
const RADEAU := Vector3(-0.9, SOL, -5.4)
const TOUR_RADEAU := 8.0
const PLANCHE := Vector3(2.55, SOL, -1.0)
const PALMIER := Vector3(-3, SOL, -2)
## Les autres palmiers, abattus pour le radeau.
const SOUCHES := [Vector3(-4.6, 0.34, -4.3), Vector3(-2.7, 0.42, -4.9), Vector3(-5.6, 0.28, -0.6)]
const JOURS := 43
## Sous l'abri et autour : modèle, variante, x, z, hauteur, tour, taille.
const AFFAIRES := [["wicker_basket_02", 0, -0.75, -1.35, 0.0, 10.0, 0.9], ["jug_01", 0, 1.75, -1.3, 0.0, 200.0, 1.0], ["wooden_bowl_01", 0, 0.95, 1.55, 0.0, 0.0, 0.8],
	["wooden_barrels_01", 0, 4.5, -0.9, 0.0, 30.0, 0.9], ["wooden_bucket_01", 0, 3.75, -0.35, 0.0, 70.0, 1.0], ["sledgehammer_01", 0, 0.75, -5.0, 0.02, 60.0, 1.0]]
## Rejeté par la mer : modèle, variante, x, z, enfoncement, tour, penchant, taille.
const EPAVES := [["wooden_crate_01", 0, 5.1, 5.4, 0.12, 35.0, 14.0, 1.0], ["wooden_barrels_01", 1, 7.6, 1.5, 0.18, 80.0, 62.0, 1.0], ["wooden_crate_02", 0, 4.0, 7.2, 0.14, 120.0, -11.0, 1.0],
	["wooden_barrels_01", 2, 6.0, 3.0, 0.05, 15.0, 5.0, 1.0], ["wine_bottles_01", 1, 8.4, -2.4, 0.03, 40.0, 78.0, 1.0], ["wine_barrel_01", 0, -7.4, 2.0, 0.25, 10.0, 80.0, 1.0]]


func _ready() -> void:
	_hasard.seed = 43
	_ardeur = 1.7
	_dessiner(_foyer, 60.0)
	_dessiner(_abri, 110.0)
	_dessiner(_jours, 45.0)
	_dessiner(_eau, 70.0)
	_dessiner(_mature, 200.0)
	_dessiner(_souches, 70.0)
	_dessiner(_sechoir, 45.0)
	_dessiner(_radeau, 90.0)
	_dessiner(_bucher, 110.0)
	_toiles_tendues()
	_flammes(FEU, 0.72)
	_garnir(AFFAIRES, SOL)
	for m in find_children("Marchandise*", "MeshInstance3D", false, false):
		_delaver(m)
	_bloc(FEU + Vector3.UP * 0.15, Vector3(0.8, 0.4, 0.8), "Feu")
	_bloc(MAT + Vector3.UP * 2.0, Vector3(0.26, 4.0, 0.26))
	_bloc(PLANCHE + Vector3.UP * 0.7, Vector3(0.4, 1.4, 0.12), "Bois", -20.0)
	# Rien ne se ramasse au sommet du bûcher ou du radeau.
	for corps in find_children("*", "StaticBody3D", false, false):
		corps.add_to_group("modele_solide")
	for i in 3:
		await get_tree().physics_frame
	_epave()
	_echouer()


func _chanvre() -> Material:
	return Atelier._unie(Color(0.5, 0.39, 0.24), 0.95, 0.0)


## Filin de chanvre, un peu mou.
func _filin(a: Vector3, b: Vector3, r: float, mou := 0.0) -> void:
	for i in 6:
		var u := i / 6.0
		var v := (i + 1) / 6.0
		_a._tube(_chanvre(), a.lerp(b, u) + Vector3.DOWN * mou * sin(PI * u), a.lerp(b, v) + Vector3.DOWN * mou * sin(PI * v), r, r, 5)


func _repere(p: Vector3, tour: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(tour)), p)


## Bois blanchi par la mer, un peu tordu.
func _branche(m: Material, a: Vector3, b: Vector3, r: float) -> void:
	var milieu := a.lerp(b, 0.5) + Vector3(_hasard.randf_range(-1, 1), _hasard.randf_range(-0.4, 0.6), _hasard.randf_range(-1, 1)) * a.distance_to(b) * 0.05
	_a._tube(m, a, milieu, r, r * 0.88, 7)
	_a._tube(m, milieu, b, r * 0.88, r * 0.5, 7)


## Une palme sèche posée de `a` vers `b`.
func _palme(a: Vector3, b: Vector3, large := 0.34) -> void:
	var paille := Atelier._unie(Color(0.34, 0.24, 0.11), 0.95, 0.0)
	var claire := Atelier._unie(Color(0.45, 0.35, 0.18), 0.95, 0.0)
	var axe := (b - a).normalized()
	var cote := axe.cross(Vector3.UP).normalized()
	_a._tube(claire, a, b, 0.02, 0.006, 5)
	for i in 15:
		var s := (i + 1) / 16.0
		var p := a.lerp(b, s)
		for c in [-1.0, 1.0]:
			var l := large * sin(PI * lerpf(0.25, 0.95, s)) * _hasard.randf_range(0.8, 1.15)
			var fin: Vector3 = p + cote * c * l + axe * l * 0.75 + Vector3.DOWN * l * _hasard.randf_range(0.05, 0.25)
			_a._quad(paille if i % 3 else claire, [p - axe * 0.02, p + axe * 0.02, fin, fin - axe * 0.012], Vector3.UP)
			_a._quad(paille if i % 3 else claire, [p - axe * 0.02, p + axe * 0.02, fin, fin - axe * 0.012], Vector3.DOWN)


func _poisson(t: Transform3D) -> void:
	var ecaille := Atelier._unie(Color(0.42, 0.33, 0.22), 0.45, 0.25)
	var plat := t * Transform3D(Basis.from_scale(Vector3(0.38, 1, 1)), Vector3.ZERO)
	_a._tour(ecaille, [Vector2(0, 0), Vector2(0.02, 0.012), Vector2(0.036, 0.06), Vector2(0.04, 0.11), Vector2(0.026, 0.18), Vector2(0.01, 0.23), Vector2(0.008, 0.24)], plat, 10)
	for s in [-1.0, 1.0]:
		_a._quad(ecaille, [plat * Vector3(0, 0.23, 0), plat * Vector3(0, 0.245, 0), plat * Vector3(0, 0.3, 0.05), plat * Vector3(0, 0.3, -0.05)], t.basis.x * s)


func _foyer() -> void:
	_braises(FEU, 0.72)
	var bois := _bois(1.3)
	# Poissons piqués sur des baguettes, penchés vers la braise.
	for i in 3:
		var a := 0.5 + i * 0.62
		var pied := FEU + Vector3(cos(a), 0, sin(a)) * 0.86
		var haut := FEU + Vector3(cos(a) * 0.42, 0.7, sin(a) * 0.42)
		_a._tube(bois, pied, haut, 0.011, 0.007, 5)
		_poisson(Transform3D(Basis(Quaternion(Vector3.UP, (haut - pied).normalized())), pied.lerp(haut, 0.52)))
	# Un tronc de palmier pour s'asseoir, une réserve de bois, des noix ouvertes.
	_tronc(FEU + Vector3(1.5, 0.17, 0.75), FEU + Vector3(0.75, 0.16, 2.0), 0.18)
	_bloc(FEU + Vector3(1.12, 0.16, 1.37), Vector3(0.36, 0.36, 1.5), "Tronc", -31.0)
	for i in 11:
		var p := Vector3(3.55, SOL + 0.05 + 0.075 * (i / 4), 0.75) + Vector3(0.12 * (i % 4), 0, 0)
		var d := Vector3(_hasard.randf_range(-0.07, 0.07), 0, 0.42).rotated(Vector3.UP, 0.7)
		_branche(_bois(_hasard.randf_range(1.0, 1.6)), p - d, p + d, _hasard.randf_range(0.03, 0.05))
	var ecorce := Atelier._unie(Color(0.17, 0.1, 0.05), 0.9, 0.0)
	var chair := Atelier._unie(Color(0.8, 0.77, 0.68), 0.6, 0.0)
	for c in [Vector3(0.75, 0, 1.0), Vector3(0.45, 0, 0.75), Vector3(-0.1, 0, 1.2), Vector3(2.35, 0, 0.95)]:
		var t := Transform3D(Basis(Vector3(_hasard.randf(), 0, 1).normalized(), _hasard.randf_range(-0.6, 0.6)), Vector3(c.x, SOL + 0.02, c.z))
		_a._tour(ecorce, [Vector2(0, 0), Vector2(0.055, 0.012), Vector2(0.092, 0.05), Vector2(0.1, 0.1), Vector2(0.088, 0.1)], t, 14)
		_a._tour(chair, [Vector2(0.088, 0.1), Vector2(0.07, 0.055), Vector2(0, 0.03)], t, 14)


static var _ecorces := {}


func _ecorce(c: float) -> StandardMaterial3D:
	if not _ecorces.has(c):
		var m: StandardMaterial3D = Atelier._boiserie(Color(1.12, 1.05, 0.95) * c).duplicate()
		m.normal_scale = 1.6
		_ecorces[c] = m
	return _ecorces[c]


## Tronc de palmier couché, avec ses anneaux.
func _tronc(a: Vector3, b: Vector3, r: float) -> void:
	# Des anneaux irréguliers, à peine marqués, et un fût qui n'est jamais tout à fait droit.
	var gris := [_ecorce(1.15), _ecorce(1.3), _ecorce(1.42)]
	var n := maxi(4, int(a.distance_to(b) / 0.085))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var k := lerpf(r, r * 0.9, float(i) / n) * _hasard.randf_range(0.97, 1.03)
		_a._tube(gris[_hasard.randi() % 3], p, q, k, k * 0.93, 12)
	var axe := (b - a).normalized()
	for bout in [[a, -axe, r], [b, axe, r * 0.9]]:
		_a._tube(_bois(1.7), bout[0] - bout[1] * 0.02, bout[0] + bout[1] * 0.004, bout[2] * 0.99, bout[2] * 0.96, 12)
		var o: Vector3 = bout[0] + bout[1] * 0.005
		var u: Vector3 = (bout[1] as Vector3).cross(Vector3.RIGHT if absf(bout[1].y) > 0.9 else Vector3.UP).normalized()
		var v: Vector3 = (bout[1] as Vector3).cross(u)
		for k in 6:
			var f := [o]
			for e in [k, k + 0.5, k + 1.0]:
				f.append(o + (u * cos(TAU * e / 6.0) + v * sin(TAU * e / 6.0)) * bout[2] * 0.965)
			_a._quad(_bois(1.7), f, bout[1])


func _abri() -> void:
	var t := _repere(ABRI, TOUR_ABRI)
	var bois := _bois(1.35)
	for c in [-1.0, 1.0]:
		_branche(bois, t * Vector3(c * 1.62, -0.2, 0.95), t * Vector3(c * 1.5, 2.05, 0.8), 0.055)
		_branche(bois, t * Vector3(c * 1.5, 1.8, 0.8), t * Vector3(c * 1.72, 0.02, -1.75), 0.04)
		_bloc(t * Vector3(c * 1.58, 0.9, 0.9), Vector3(0.14, 1.8, 0.14))
		_filin(t * Vector3(c * 1.5, 1.86, 0.82), t * Vector3(c * 2.25, 0.03, 1.75), 0.011)
		_a._tube(bois, t * Vector3(c * 2.25, -0.1, 1.75), t * Vector3(c * 2.32, 0.2, 1.84), 0.022, 0.018, 6)
		for k in 3:
			_a._tour(Atelier._unie(Color(0.55, 0.42, 0.25), 0.95, 0.0), [Vector2(0.055, 0), Vector2(0.075, 0.015), Vector2(0.055, 0.03)], t * Transform3D(Basis.IDENTITY, Vector3(c * 1.51, 1.76 + 0.03 * k, 0.81)), 9)
	# Un espar de son navire fait le faîtage.
	_a._tube(_bois(1.2), t * Vector3(-1.95, 1.9, 0.82), t * Vector3(1.9, 1.94, 0.8), 0.06, 0.045, 10)
	# Palmes en renfort sur le bas du toit, et couche de feuilles sèches.
	for i in 9:
		var x := lerpf(-1.6, 1.6, i / 8.0) + _hasard.randf_range(-0.08, 0.08)
		_palme(t * Vector3(x, 1.52, -0.1), t * Vector3(x + _hasard.randf_range(-0.2, 0.2), 0.27, -2.05), 0.36)
	for i in 14:
		var p := t * Vector3(_hasard.randf_range(-1.0, 0.9), 0.05 + 0.005 * i, _hasard.randf_range(-0.9, -0.3))
		var d := Vector3(_hasard.randf_range(0.6, 0.85), 0, _hasard.randf_range(-0.25, 0.25)).rotated(Vector3.UP, deg_to_rad(TOUR_ABRI)) * (1.0 if i % 2 else -1.0)
		_palme(p - d, p + d, 0.3)
	_bloc(t * Vector3(0, 0.55, -1.65), Vector3(3.3, 1.1, 0.2), "Tente", TOUR_ABRI)
	# Caisse de bord et ses trésors : une lanterne et un compas.
	_poser("wooden_crate_02", 0, t * Vector3(-1.1, 0, 0.1), TOUR_ABRI + 8.0, 0.85)
	_poser("seadogs_compass", 0, t * Vector3(-1.05, 0.4, 0.3), 70.0, 1.5)
	_poser("Lantern_01", 0, t * Vector3(-1.12, 0.4, -0.15), 20.0, 1.1)


## Les jours, gravés par paquets de cinq sur un bordage planté dans le sable.
func _jours() -> void:
	var t := _repere(PLANCHE, -20.0) * Transform3D(Basis(Vector3.RIGHT, -0.12) * Basis(Vector3.BACK, 0.06), Vector3.ZERO)
	_a._boite(_bois(1.0), Vector3(0.42, 1.75, 0.055), t * Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0)))
	var trait_ := Atelier._unie(Color(0.72, 0.62, 0.46), 0.95, 0.0)
	for i in JOURS:
		var paquet := i / 5
		var o := Vector3(-0.1 if paquet % 2 == 0 else 0.095, 1.35 - 0.145 * (paquet / 2), 0.0285)
		var k := i % 5
		var t2 := Transform3D(Basis(Vector3.BACK, -1.15 if k == 4 else _hasard.randf_range(-0.1, 0.1)), o + Vector3(0.0 if k == 4 else (k - 1.5) * 0.034, _hasard.randf_range(-0.006, 0.006), 0.003 if k == 4 else 0.0))
		_a._boite(trait_, Vector3(0.0075, 0.16 if k == 4 else _hasard.randf_range(0.075, 0.095), 0.003), t * t2)


func _eau() -> void:
	var bois := _bois(1.4)
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var haut := EAU + Vector3(c.x * 0.8, 1.62, c.y * 0.8)
		_branche(bois, EAU + Vector3(c.x * 0.9, -0.2, c.y * 0.9), haut + Vector3.UP * 0.12, 0.035)
		_bloc(EAU + Vector3(c.x * 0.85, 0.75, c.y * 0.85), Vector3(0.1, 1.5, 0.1))
		for k in 3:
			_a._tube(_chanvre(), haut + Vector3(0.045, -0.02 * k, -0.04), haut + Vector3(-0.045, -0.02 * k, 0.04), 0.012, 0.012, 5)
	Nature.poser(self, "rock_moss_set_02", EAU + Vector3(0, 1.2, 0), 40.0, 0.09, 2)


func _mature() -> void:
	var bois := _bois(1.15)
	var pied := MAT + Vector3(0, -0.3, 0)
	var tete := MAT + Vector3(0.3, 5.6, -0.12)
	_a._tube(bois, pied, tete, 0.12, 0.075, 12)
	# Cassé net : des esquilles.
	for i in 7:
		var a := TAU * i / 7.0
		var o := tete + Vector3(cos(a), 0, sin(a)) * 0.045
		_a._tube(_bois(1.6), o - Vector3.UP * 0.05, o + Vector3(cos(a) * 0.03, _hasard.randf_range(0.08, 0.34), sin(a) * 0.03), 0.03, 0.004, 5)
	var coin := MAT + Vector3(0.24, 4.6, -0.1)
	_a._tube(bois, coin + Vector3(-0.75, -0.1, 0.13), coin + Vector3(0.95, 0.16, 0.13), 0.042, 0.032, 8)
	for h in [0.0, 4.55]:
		_enrouler(MAT + Vector3(h * 0.052, h + 0.25 if h == 0.0 else h, -h * 0.02), 0.12 if h == 0.0 else 0.09, 5)
	for a in [0.4, 2.3, 4.5]:
		var bas := MAT + Vector3(cos(a) * 1.7, 0.02, sin(a) * 1.7)
		_filin(coin + Vector3.UP * 0.1, bas, 0.012, 0.05)
		_a._tube(bois, bas + Vector3.DOWN * 0.15, bas + Vector3(cos(a) * 0.06, 0.2, sin(a) * 0.06), 0.028, 0.022, 6)
	for i in 6:
		var a := TAU * i / 6.0
		Nature.poser(self, "rock_moss_set_02", MAT + Vector3(cos(a) * 0.3, -0.04, sin(a) * 0.3), i * 70.0, 0.2, i)


func _souches() -> void:
	for s: Vector3 in SOUCHES:
		var p := Vector3(s.x, SOL - 0.1, s.z)
		_a._tour(_bois(0.7), [Vector2(0.34, 0), Vector2(0.24, 0.14), Vector2(0.2, 0.24)], Transform3D(Basis.IDENTITY, p), 14)
		_tronc(p + Vector3.UP * 0.2, p + Vector3(0.02, s.y + 0.1, 0.03), 0.2)
		_bloc(p + Vector3.UP * 0.25, Vector3(0.4, 0.6, 0.4), "Souche")
		for i in 5:
			var a := _hasard.randf() * TAU
			var o := Vector3(s.x + cos(a) * 0.5, SOL + 0.01, s.z + sin(a) * 0.5)
			_a._boite(_bois(1.7), Vector3(0.07, 0.012, 0.03), _a._ici(o, Vector3(0, a, 0.2)))


## Fil tendu du palmier à l'abri : poissons qui sèchent.
func _sechoir() -> void:
	var a := PALMIER + Vector3(0.25, 1.75, 0.15)
	var b := _repere(ABRI, TOUR_ABRI) * Vector3(-1.5, 1.8, 0.8)
	_filin(a, b, 0.008, 0.1)
	for i in 5:
		var s := 0.2 + i * 0.15
		var p := a.lerp(b, s) + Vector3.DOWN * 0.1 * sin(PI * s)
		_filin(p, p + Vector3.DOWN * 0.08, 0.004)
		_poisson(Transform3D(Basis(Vector3.UP, _hasard.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, PI), p + Vector3.DOWN * 0.07))
	_enrouler(PALMIER + Vector3(0.02, 1.7, 0), 0.19, 3)


func _toiles_tendues() -> void:
	var t := _repere(ABRI, TOUR_ABRI)
	var bruit := FastNoiseLite.new()
	bruit.frequency = 0.6
	var toit := func(u: float, v: float) -> Vector3:
		var c := u * 2.0 - 1.0
		var creux := sin(v * PI) * (0.1 + 0.1 * cos(c * 3.0)) + bruit.get_noise_2d(c * 4.0, v * 5.0) * 0.1 * sin(v * PI)
		var debord := 0.0
		var y := lerpf(1.98, 0.1, v)
		var z := lerpf(0.82, -1.95, v)
		if v < 0.12:
			# Le pan de devant retombe par-dessus l'espar.
			debord = (0.12 - v) / 0.12
			y = lerpf(1.98, 0.1, 0.12) + 0.2 - debord * (0.26 + 0.07 * sin(c * 9.0) + 0.05 * c)
			z = lerpf(0.82, -1.95, 0.12) + 0.36 + debord * 0.05
		return t * Vector3(c * lerpf(1.72, 1.86, v) * (1.0 - 0.03 * sin(v * PI)), y - creux * (1.0 - debord), z)
	_tendre(3.6, 3.7, 34, 30, toit, func(u: float, v: float) -> Vector2: return Vector2(minf(minf(u, 1.0 - u) * 3.6, v * 3.7 + 0.01), 0.35 * maxf(0.0, 0.12 - v) / 0.12), _voile(Color(0.5, 0.42, 0.29)))
	var bassin := func(u: float, v: float) -> Vector3:
		var c := Vector2(u, v) * 2.0 - Vector2.ONE
		var bord := (1.0 - c.x * c.x) * (1.0 - c.y * c.y)
		var pince := 1.0 - 0.1 * (1.0 - c.y * c.y) if absf(c.x) > absf(c.y) else 1.0 - 0.1 * (1.0 - c.x * c.x)
		return EAU + Vector3(c.x * 0.8 * pince, 1.62 - 0.1 * (2.0 - c.x * c.x - c.y * c.y) - 0.34 * pow(bord, 1.6), c.y * 0.8 * pince)
	_tendre(1.7, 1.7, 20, 20, bassin, func(u: float, v: float) -> Vector2: return Vector2(minf(minf(u, 1.0 - u), minf(v, 1.0 - v)) * 1.7 + 0.03, 0.0), _voile(Color(0.46, 0.4, 0.3)))
	# Le signal de détresse : sa chemise rouge et un lambeau de voile.
	var signal_ := _voile(Color(0.42, 0.06, 0.035), 0.0)
	var coin := MAT + Vector3(0.3, 5.5, -0.1)
	_tendre(1.5, 1.0, 24, 12, func(u: float, v: float) -> Vector3: return coin + Vector3(0.08 + u * 1.45, -v * (1.0 - 0.25 * u) - u * u * 0.28, 0.12 * sin(u * 7.0 + v) * u),
		func(u: float, v: float) -> Vector2: return Vector2((1.0 - u) * 1.5, u * 1.3), signal_)


func _epave() -> void:
	var bois := StandardMaterial3D.new()
	bois.albedo_texture = load(TEXTURES + "bois_couleur.jpg")
	bois.normal_enabled = true
	bois.normal_texture = load(TEXTURES + "bois_normale.jpg")
	bois.uv1_triplanar = true
	bois.uv1_scale = Vector3.ONE * 0.6
	bois.albedo_color = Color(1.6, 1.62, 1.5)
	bois.roughness = 0.92
	var k := Carcasse.creer(7.0, 2.8, 2.0, bois, 12)
	var p := Vector3(8.0, 0, 5.0)
	k.transform = Transform3D(Basis(Vector3.UP, 0.75) * Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.BACK, 0.42), Vector3(p.x, _sol(p.x, p.z) - 0.55, p.z))
	add_child(k)
	for corps in k.find_children("*", "StaticBody3D", true, false):
		corps.add_to_group("modele_solide")


## Le soleil et le sel ont mangé la couleur du bois.
func _delaver(m: MeshInstance3D) -> void:
	for k in m.mesh.get_surface_count():
		var matiere := m.mesh.surface_get_material(k) as BaseMaterial3D
		if matiere:
			var pale := matiere.duplicate() as BaseMaterial3D
			pale.albedo_color = matiere.albedo_color * Color(1.0, 1.35, 1.75)
			pale.roughness = 1.0
			m.set_surface_override_material(k, pale)


func _echouer() -> void:
	for e in EPAVES:
		var p := Vector3(e[2], _sol(e[2], e[3]) - e[4], e[3])
		var m := _poser(e[0], e[1], p, e[5], e[7])
		m.basis = Basis(Vector3.UP, deg_to_rad(e[5])) * Basis(Vector3.BACK, deg_to_rad(e[6])) * Basis.from_scale(Vector3.ONE * float(e[7]))
		_delaver(m)
		var boite: AABB = m.mesh.get_aabb()
		# Couché, un tonneau repose sur son flanc.
		if absf(e[6]) > 45.0:
			m.position += Vector3.UP * boite.size.x * 0.42
		if boite.size.y > 0.4:
			var corps := StaticBody3D.new()
			corps.name = "Bois"
			corps.add_to_group("modele_solide")
			var forme := CollisionShape3D.new()
			forme.shape = BoxShape3D.new()
			forme.shape.size = boite.size
			corps.add_child(forme)
			corps.transform = m.transform * Transform3D(Basis.IDENTITY, boite.get_center())
			add_child(corps, true)


## Radeau inachevé : troncs de palmier et bordages liés, un tonneau pour flotter, deux troncs qui attendent.
func _radeau() -> void:
	var t := _repere(RADEAU + Vector3.UP * 0.14, TOUR_RADEAU)
	for i in 6:
		var x := (i - 2.5) * 0.37
		var l := _hasard.randf_range(1.35, 1.6)
		_tronc(t * Vector3(x, 0, -l), t * Vector3(x, 0.02, l), 0.17)
	for z in [-1.0, 0.0, 1.0]:
		_a._boite(_bois(1.25), Vector3(2.3, 0.05, 0.22), t * Transform3D(Basis(Vector3.UP, 0.05 * z), Vector3(0, 0.19, z)))
		for i in 6:
			var x := (i - 2.5) * 0.37
			for s in [-0.07, 0.0, 0.07]:
				for c in [-1.0, 1.0]:
					_a._tube(_chanvre(), t * Vector3(x - 0.15, 0.1, z + c * 0.12 + s * 0.5), t * Vector3(x + 0.15 * c * 0.5, 0.23, z - c * 0.12 + s), 0.012, 0.012, 5)
	_a._lover(t * Vector3(0.5, 0.17, 0.5), 0.2)
	_tronc(Vector3(1.75, SOL + 0.12, -6.4), Vector3(1.3, SOL + 0.15, -4.4), 0.17)
	_bloc(t * Vector3(0, 0.03, 0), Vector3(2.25, 0.34, 2.9), "Radeau", TOUR_RADEAU)
	var fut := _poser("wooden_barrels_01", 1, t * Vector3(-0.68, 0.52, -0.95), 0.0, 0.8)
	fut.basis = t.basis * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.8)


## Le bûcher : du bois flotté en cône et des palmes sèches, prêt à flamber au premier mât à l'horizon.
func _bucher() -> void:
	var o := BUCHER
	for i in 26:
		var a := TAU * i / 26.0 * 2.0 + _hasard.randf_range(-0.12, 0.12)
		var r := 0.85 if i < 13 else 0.6
		var h := _hasard.randf_range(1.15, 1.75)
		_branche(_bois(_hasard.randf_range(0.95, 1.7)), o + Vector3(cos(a) * r, -0.05, sin(a) * r), o + Vector3(-cos(a) * 0.14, h, -sin(a) * 0.14), _hasard.randf_range(0.03, 0.06))
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		_palme(o + Vector3(cos(a) * 0.15, 1.35, sin(a) * 0.15), o + Vector3(cos(a + 0.3) * 0.95, 0.12, sin(a + 0.3) * 0.95), 0.3)
	_bloc(o + Vector3.UP * 0.6, Vector3(1.1, 1.3, 1.1), "Bucher")
