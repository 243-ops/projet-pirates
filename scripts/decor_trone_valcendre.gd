extends "res://scripts/decor_trone.gd"
## La salle du trône de Valcendre : une nef de basalte cerclée de fer, deux rigoles de lave sous des grilles le long du tapis, un creuset pendu à ses
## chaînes, et le trône-enclume devant la gueule du grand fourneau. Mêmes mesures que decor_trone.gd (piliers, table, trône au même endroit).

const GUEULE := 2.1
const MOULES := 9
var _roche: Material
var _coulis: ShaderMaterial


static func batir(couleurs: Array) -> Node3D:
	return monter(load("res://scripts/decor_trone_valcendre.gd").new(), couleurs)


func _lave() -> ShaderMaterial:
	if _coulis == null:
		_coulis = ShaderMaterial.new()
		_coulis.shader = load("res://scenes/world/lave.gdshader")
		_coulis.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	return _coulis


## Le marbre des autres palais devient ici du basalte poli, presque noir.
func _marbre(damier: bool, _clair_: Color, _fonce: Color) -> ShaderMaterial:
	return super._marbre(damier, Color(0.15, 0.125, 0.115), Color(0.04, 0.034, 0.033))


## Un pilier de basalte à huit pans, cerclé de fer riveté.
func _colonne(p: Vector3, h: float, m: Material, _dore: Material) -> void:
	_tour(m, [Vector2(0.56, 0), Vector2(0.56, 0.35), Vector2(0.42, 0.5), Vector2(0.4, h - 0.5), Vector2(0.55, h - 0.25), Vector2(0.55, h)], _ici(p, Vector3(0, PI / 8.0, 0)), 8)
	for y in [0.75, 1.9, 3.5, h - 0.7]:
		_tour(_fer, [Vector2(0.40, -0.09), Vector2(0.445, -0.08), Vector2(0.445, 0.08), Vector2(0.40, 0.09)], _ici(p + Vector3(0, y, 0), Vector3(0, PI / 8.0, 0)), 8)
		for k in 8:
			var a := TAU * k / 8.0
			_tour(_laiton, [Vector2(0.03, 0), Vector2(0.022, 0.018), Vector2(0, 0.026)], _ici(p + Vector3(cos(a) * 0.412, y, sin(a) * 0.412), Vector3(0, -a, -PI / 2.0)), 6)


## Une charpente de fer en treillis, des chaînes, et le creuset de la couronne.
func _plafond() -> void:
	_boite(_noir, Vector3(X * 2.2, 0.1, Z * 2.2), _ici(Vector3(0, H + 0.1, 0)))
	for k in 24:
		_boite(_boise, Vector3(X * 2.0, 0.05, 1.0), _ici(Vector3(0, H + 0.02, -Z + 0.54 + 1.083 * k)))
	for z: float in TRAVEES + [-Z + 0.3, Z - 0.3, 0.0]:
		for y in [H - 0.25, H - 1.15]:
			_boite(_fer, Vector3(X * 2.0, 0.14, 0.2), _ici(Vector3(0, y, z)))
		for k in 16:
			var x0 := lerpf(-X, X, k / 16.0)
			var x1 := lerpf(-X, X, (k + 1) / 16.0)
			_poutre(_fer, Vector3(x0, H - (0.25 if k % 2 else 1.15), z), Vector3(x1, H - (1.15 if k % 2 else 0.25), z), 0.07, 0.09)
	for x in [-PILIER, 0.0, PILIER]:
		_boite(_fer, Vector3(0.16, 0.2, Z * 2.0), _ici(Vector3(x, H - 0.4, 0)))
	# Le creuset.
	var c := Vector3(0, 5.3, 0)
	_tour(_fer, [Vector2(0, 0), Vector2(0.45, 0.04), Vector2(0.78, 0.35), Vector2(0.92, 0.95), Vector2(1.0, 1.0), Vector2(0.98, 1.1), Vector2(0.86, 1.1), Vector2(0.84, 0.95)], _ici(c), 24)
	_tour(_laiton, [Vector2(0.86, 0.6), Vector2(0.93, 0.62), Vector2(0.93, 0.72), Vector2(0.88, 0.74)], _ici(c), 24)
	_tour(_lave(), [Vector2(0.86, 1.0), Vector2(0, 1.0)], _ici(c), 24)
	for s in [-1.0, 1.0]:
		_chaine(Vector3(s * 0.95, c.y + 1.05, 0), Vector3(s * 0.5, H - 0.4, 0))
		_tube(_fer, c + Vector3(s * 0.85, 0.8, 0), c + Vector3(s * 1.15, 0.8, 0), 0.07, 0.07)
	_lampe(c + Vector3(0, -0.5, 0), 1.6, 8.0, false, Color(1.0, 0.45, 0.18))
	# Des chaînes et des crochets qui pendent, dans les travées.
	for q: Array in [[-3.2, -6.4, 2.2], [3.4, -7.6, 3.0], [3.0, 7.0, 1.8], [-3.4, 8.0, 2.6]]:
		var haut := Vector3(q[0], H - 1.15, q[1])
		_chaine(haut, haut - Vector3(0, q[2], 0))
		var bas := haut - Vector3(0, q[2], 0)
		for k in 6:
			var a := PI * k / 6.0
			var b := PI * (k + 1) / 6.0
			_tube(_fer, bas + Vector3(0.12 * cos(a) - 0.12, -0.12 * sin(a) - 0.1, 0), bas + Vector3(0.12 * cos(b) - 0.12, -0.12 * sin(b) - 0.1, 0), 0.022, 0.018, 6)


func _chaine(a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	var d := (b - a) / l
	var cote := d.cross(Vector3.BACK).normalized()
	var n := int(l / 0.2)
	for k in n:
		var m := a + d * (k + 0.5) * l / n
		var w := (cote if k % 2 else Vector3.BACK) * 0.055
		for s in [-1.0, 1.0]:
			_poutre(_fer, m - d * 0.12 + w * s, m + d * 0.12 + w * s, 0.028, 0.028)


func _estrade(taille: Material, dore: Material) -> void:
	for k in 3:
		var l := 7.6 - 0.9 * k
		var p := 4.4 - 0.55 * k
		_boite(taille, Vector3(l, 0.2, p), _ici(Vector3(0, SOL + 0.1 + 0.2 * k, -Z + p / 2.0)))
		_boite(_fer, Vector3(l + 0.03, 0.05, 0.04), _ici(Vector3(0, SOL + 0.18 + 0.2 * k, -Z + p + 0.005)))
		_solide(Vector3(l, 0.2, p), Vector3(0, SOL + 0.1 + 0.2 * k, -Z + p / 2.0))
	var pente := CollisionShape3D.new()
	var coin := ConvexPolygonShape3D.new()
	coin.points = PackedVector3Array([Vector3(-2.8, SOL, -Z + 4.95), Vector3(2.8, SOL, -Z + 4.95), Vector3(-2.8, SOL + 0.6, -Z + 3.3), Vector3(2.8, SOL + 0.6, -Z + 3.3), Vector3(-2.8, SOL, -Z + 3.3), Vector3(2.8, SOL, -Z + 3.3)])
	pente.shape = coin
	corps.add_child(pente)
	_tapis(Vector3(0, SOL + 0.005, 2.0), Vector2(2.2, 19.6), second, dorure, fond)
	for k in 3:
		_tapis(Vector3(0, SOL + 0.205 + 0.2 * k, -Z + 4.4 - 0.55 * k - (0.28 if k < 2 else 1.5)), Vector2(2.2, 0.56 if k < 2 else 3.0), second, dorure, fond)
	_rigoles()
	_trone(TRONE, dore, second)
	_solide(Vector3(1.5, 1.0, 0.9), TRONE + Vector3(0, 0.5, 0))
	_gueule_du_fourneau(taille)
	for c in [-1.0, 1.0]:
		_banniere(Vector3(c * 3.35, 6.3, -Z), Vector3.BACK, 1.2, 3.6, fond, dorure, second)
		_vasque(Vector3(c * 4.3, SOL, -Z + 4.9), _fer, taille)
		_enclume_de_maitre(Vector3(c * 2.7, SOL + 0.6, -Z + 1.1), 0.9, -c * 25.0)


## La lave court de la gueule du fourneau jusqu'à la porte, sous une grille où l'on marche sans danger.
func _rigoles() -> void:
	var za := -Z + 4.9
	var zb := Z - 3.0
	for c in [-1.0, 1.0]:
		var x: float = c * 1.75
		_boite(_lave(), Vector3(0.62, 0.02, zb - za), _ici(Vector3(x, SOL + 0.004, (za + zb) / 2.0)))
		for s in [-1.0, 1.0]:
			_boite(_fer, Vector3(0.1, 0.05, zb - za + 0.1), _ici(Vector3(x + s * 0.35, SOL + 0.022, (za + zb) / 2.0)))
		for s in [-0.12, 0.12]:
			_boite(_fer, Vector3(0.035, 0.03, zb - za), _ici(Vector3(x + s, SOL + 0.03, (za + zb) / 2.0)))
		var n := int((zb - za) / 0.3)
		for k in n + 1:
			_boite(_fer, Vector3(0.64, 0.035, 0.05 if k % 5 else 0.16), _ici(Vector3(x, SOL + 0.034, lerpf(za, zb, float(k) / n))))
		for z in [-4.0, 3.4]:
			_lampe(Vector3(x, 0.5, z), 1.1, 5.0, false, Color(1.0, 0.36, 0.1))


## Derrière le trône, le grand fourneau : voûte de gros claveaux, barreaux, hotte de fer jusqu'au toit.
func _gueule_du_fourneau(taille: Material) -> void:
	var c := Vector3(0, 2.9, -Z + 0.04)
	var bas := SOL + 0.6
	_quad(_lave(), [Vector3(-GUEULE, bas, c.z), Vector3(-GUEULE, c.y, c.z), Vector3(GUEULE, c.y, c.z), Vector3(GUEULE, bas, c.z)], Vector3.BACK)
	for k in 12:
		var a := PI * k / 12.0
		var b := PI * (k + 1) / 12.0
		var oa := Vector3(cos(a), sin(a), 0)
		var ob := Vector3(cos(b), sin(b), 0)
		_quad(_lave(), [c, c + oa * GUEULE, c + ob * GUEULE, c], Vector3.BACK)
		_poutre(taille if k % 2 else _pierre(), c + oa * (GUEULE + 0.28) + Vector3.BACK * 0.3, c + ob * (GUEULE + 0.28) + Vector3.BACK * 0.3, 0.7, 0.62)
	for s in [-1.0, 1.0]:
		for k in 4:
			_boite(taille if k % 2 else _pierre(), Vector3(0.62, 0.56, 0.72), _ici(Vector3(s * (GUEULE + 0.3), bas + 0.28 + 0.57 * k, -Z + 0.34)))
		_solide(Vector3(0.7, 3.0, 0.8), Vector3(s * (GUEULE + 0.3), bas + 1.5, -Z + 0.4))
	# Le marteau de cuivre des Maîtres, sur la clef de voûte.
	_boite(_laiton, Vector3(0.95, 0.42, 0.34), _ici(c + Vector3(0, GUEULE + 0.62, 0.6)))
	_boite(_laiton, Vector3(0.16, 0.9, 0.16), _ici(c + Vector3(0, GUEULE + 0.1, 0.72)))
	for k in range(-5, 6):
		var x := k * 0.38
		_tube(_fer, Vector3(x, bas, c.z + 0.2), Vector3(x, c.y + sqrt(maxf(GUEULE * GUEULE - x * x, 0.0)), c.z + 0.2), 0.035, 0.035, 6)
	for y in [1.5, 3.0]:
		_boite(_fer, Vector3(GUEULE * 2.0, 0.09, 0.05), _ici(Vector3(0, y, c.z + 0.22)))
	# La hotte.
	var y0 := c.y + GUEULE + 0.95
	for q: Array in [[y0, H, 2.5, 1.0, 1.25, 0.7]]:
		var w0: float = q[2]
		var w1: float = q[3]
		var d0: float = -Z + q[4]
		var d1: float = -Z + q[5]
		_quad(_fer, [Vector3(-w0, q[0], d0), Vector3(-w1, q[1], d1), Vector3(w1, q[1], d1), Vector3(w0, q[0], d0)], Vector3.BACK)
		for s in [-1.0, 1.0]:
			_quad(_fer, [Vector3(s * w0, q[0], -Z), Vector3(s * w1, q[1], -Z), Vector3(s * w1, q[1], d1), Vector3(s * w0, q[0], d0)], Vector3(s, 0, 0))
		_boite(_laiton, Vector3(w0 * 2.0 + 0.12, 0.14, q[4] + 0.1), _ici(Vector3(0, q[0], -Z + q[4] / 2.0)))
	_lampe(Vector3(0, 2.6, -Z + 1.6), 3.4, 11.0, true, Color(1.0, 0.42, 0.14))


## Le trône : une enclume royale. Socle de basalte, table d'acier pour siège, dossier en lame de basalte fendue où la braise affleure.
func _trone(p: Vector3, dore: Material, _pourpre: Color) -> void:
	var acier := Usees.metal(Color(0.3, 0.3, 0.32), 0.34)
	var noire := super._marbre(false, Color(0.1, 0.085, 0.08), Color(0.03, 0.026, 0.026))
	_boite(noire, Vector3(1.3, 0.16, 0.95), _ici(p + Vector3(0, 0.08, 0)))
	_boite(acier, Vector3(0.9, 0.2, 0.66), _ici(p + Vector3(0, 0.26, 0)))
	_boite(acier, Vector3(1.16, 0.15, 0.84), _ici(p + Vector3(0, 0.435, 0.02)))
	_boite(_unie(Color(0.1, 0.035, 0.02), 0.7, 0.0), Vector3(0.78, 0.07, 0.7), _ici(p + Vector3(0, 0.54, 0.04)))
	for s in [-1.0, 1.0]:
		# Les accoudoirs sont deux bigornes.
		_tour(acier, [Vector2(0.09, 0), Vector2(0.085, 0.2), Vector2(0.05, 0.42), Vector2(0.0, 0.52)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(s * 0.5, 0.82, 0.02)), 14)
		_boite(acier, Vector3(0.18, 0.15, 0.44), _ici(p + Vector3(s * 0.5, 0.81, -0.18)))
		_boite(dore, Vector3(0.19, 0.03, 0.45), _ici(p + Vector3(s * 0.5, 0.9, -0.18)))
		_boite(noire, Vector3(0.14, 0.3, 0.3), _ici(p + Vector3(s * 0.5, 0.6, -0.18)))
		# Les deux montants du dossier, en colonnes de basalte.
		for k in 3:
			_tour(noire, [Vector2(0.11, 0), Vector2(0.11, 1.9 + 0.34 * k), Vector2(0.07, 1.96 + 0.34 * k), Vector2(0, 1.96 + 0.34 * k)], _ici(p + Vector3(s * (0.62 - 0.2 * k), 0.1, -0.42)), 6)
	_boite(noire, Vector3(0.8, 1.7, 0.1), _ici(p + Vector3(0, 1.3, -0.4)))
	# La fente où la braise affleure.
	var fente := [Vector3(0.03, 0.66, 0), Vector3(-0.09, 0.95, 0), Vector3(0.07, 1.22, 0), Vector3(-0.04, 1.55, 0), Vector3(0.1, 1.85, 0), Vector3(0.02, 2.1, 0)]
	for i in fente.size() - 1:
		_poutre(_lave(), p + fente[i] + Vector3(0, 0, -0.345), p + fente[i + 1] + Vector3(0, 0, -0.345), 0.035, 0.03)
	# Le marteau d'or, au sommet.
	_boite(dore, Vector3(0.62, 0.24, 0.22), _ici(p + Vector3(0, 2.62, -0.38)))
	_boite(dore, Vector3(0.09, 0.5, 0.09), _ici(p + Vector3(0, 2.3, -0.33)))


func _enclume_de_maitre(p: Vector3, e: float, angle: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(angle)).scaled(Vector3.ONE * e), p)
	var acier := Usees.metal(Color(0.27, 0.265, 0.28), 0.38)
	_tour(_boise, [Vector2(0.3, 0), Vector2(0.28, 0.45), Vector2(0, 0.45)], t, 14)
	_tour(_fer, [Vector2(0.295, 0.34), Vector2(0.305, 0.35), Vector2(0.3, 0.4), Vector2(0.285, 0.41)], t, 14)
	_boite(acier, Vector3(0.42, 0.08, 0.3), t * Transform3D(Basis(), Vector3(0, 0.49, 0)))
	_boite(acier, Vector3(0.24, 0.12, 0.17), t * Transform3D(Basis(), Vector3(0, 0.58, 0)))
	_boite(acier, Vector3(0.52, 0.13, 0.2), t * Transform3D(Basis(), Vector3(-0.03, 0.7, 0)))
	_tour(acier, [Vector2(0.085, 0), Vector2(0.075, 0.1), Vector2(0.04, 0.24), Vector2(0, 0.32)], t * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0.23, 0.7, 0)), 12)
	_solide(Vector3(0.7, 0.8, 0.5) * e, p + Vector3(0, 0.4 * e, 0))


func _bas_cotes(taille: Material, dore: Material) -> void:
	# La forge des Maîtres, à droite.
	_cheminee(Vector3(X, 0, -3.0), Vector3.LEFT, 3.0, 0.95)
	_brasier(Vector3(X - 0.45, 0.3, -3.0), 1.9, 3.6, true)
	_solide(Vector3(1.4, 3.0, 3.3), Vector3(X - 0.6, 1.5, -3.0))
	_enclume_de_maitre(Vector3(6.9, SOL, -3.3), 1.05, 70.0)
	_enclume_de_maitre(Vector3(6.6, SOL, -6.2), 1.0, 110.0)
	# Le bac de trempe.
	var bac := Vector3(7.2, SOL, -0.4)
	for s in [-1.0, 1.0]:
		_boite(_boise, Vector3(0.9, 0.6, 0.07), _ici(bac + Vector3(0, 0.3, s * 0.7)))
		_boite(_boise, Vector3(0.07, 0.6, 1.4), _ici(bac + Vector3(s * 0.42, 0.3, 0)))
		_boite(_fer, Vector3(0.98, 0.07, 1.5), _ici(bac + Vector3(0, 0.3 + 0.2 * s, 0)))
	_boite(_unie(Color(0.02, 0.05, 0.06), 0.05, 0.2), Vector3(0.8, 0.02, 1.36), _ici(bac + Vector3(0, 0.515, 0)))
	_solide(Vector3(0.95, 0.65, 1.5), bac + Vector3(0, 0.32, 0))
	_disposer([["sledgehammer_01", 7.9, SOL + 0.02, -5.2, 30.0], ["cross_pein_hammer", 6.95, SOL + 0.82, -3.3, 20.0], ["bench_vice_01", X - 0.6, SOL + 0.86, 1.6, -90.0],
		["wooden_bucket_01", 7.9, SOL, 0.9, 0.0], ["wooden_barrels_01", X - 0.8, SOL, -7.9, -90.0], ["wooden_crate_01", X - 0.6, SOL, -9.8, 10.0], ["wooden_crate_02", X - 0.6, SOL, -11.0, 80.0],
		["GothicCabinet_01", X - 0.5, SOL, 10.3, -90.0], ["wooden_table_02", X - 0.6, SOL, 1.6, -90.0],
		["painted_wooden_bench", -7.6, SOL, 0.0, 90.0], ["painted_wooden_bench", -7.6, SOL, 6.0, 90.0],
		["treasure_chest", -6.7, SOL, -11.6, 30.0], ["brass_vase_01", -5.9, SOL, -12.2, 0.0, 1.4], ["metal_jug", 7.3, SOL, 1.0, 50.0]])
	for p: Vector3 in [Vector3(X - 0.6, 0.5, 1.6), Vector3(X - 0.7, 0.6, -7.9), Vector3(X - 0.6, 0.5, -10.4), Vector3(X - 0.5, 1.0, 10.3)]:
		_solide(Vector3(1.0, p.y * 2.0, 1.6), p)
	# À gauche, le mur des règnes : le moule d'argile de chaque couronne d'autrefois, et une place vide.
	_mur_des_moules(taille)
	for c in [-1.0, 1.0]:
		_enclume_de_maitre(Vector3(c * 3.2, SOL, Z - 0.9), 1.0, 90.0 - c * 20.0)
		_banniere(Vector3(c * 6.6, 6.4, Z), Vector3.FORWARD, 1.6, 3.8, fond, dorure, second)
		_banniere(Vector3(c * 6.6, 6.4, -Z), Vector3.BACK, 1.6, 3.8, second, dorure, fond)
		_bouclier(Vector3(c * 3.3, 3.6, Z - 0.02), Vector3.FORWARD, 0.45, 0 if c < 0 else 2)
	for z in [-8.6, 4.4, 8.4]:
		_applique(Vector3(X - 0.03, 2.3, z), Vector3.LEFT, 0.9 if z > 5.0 else 0.0)
	_tableau(Vector3(X - 0.02, 3.5, 5.9), Vector3.LEFT, 2.4, 1.6, true)
	var _inutile := dore


func _mur_des_moules(taille: Material) -> void:
	var argile := _unie(Color(0.42, 0.2, 0.11), 0.95, 0.0)
	var cuite := _unie(Color(0.28, 0.13, 0.08), 0.95, 0.0)
	var x := -X + 0.34
	for k in MOULES + 1:
		var z := lerpf(-10.6, 10.6, k / float(MOULES))
		if FENETRES.any(func(f: float) -> bool: return absf(f - z) < 1.5):
			continue
		_boite(taille, Vector3(0.66, 1.15, 0.66), _ici(Vector3(x, SOL + 0.575, z)))
		_boite(_fer, Vector3(0.7, 0.05, 0.7), _ici(Vector3(x, SOL + 1.1, z)))
		_solide(Vector3(0.7, 1.5, 0.7), Vector3(x, 0.75, z))
		if k == MOULES:
			continue
		var p := Vector3(x, SOL + 1.17, z)
		_tour(argile, [Vector2(0.27, 0), Vector2(0.28, 0.1), Vector2(0.235, 0.12), Vector2(0.2, 0.07), Vector2(0.15, 0.07), Vector2(0.12, 0.13), Vector2(0, 0.14)], _ici(p), 20)
		var pointes := 5 + k % 4
		for i in pointes:
			var a := TAU * i / pointes
			_poutre(cuite, p + Vector3(cos(a) * 0.12, 0.13, sin(a) * 0.12), p + Vector3(cos(a) * 0.03, 0.17, sin(a) * 0.03), 0.025, 0.03)
