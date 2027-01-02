extends "res://scripts/interieur.gd"
## La salle du trône d'un royaume : pierre sombre, hautes fenêtres d'un seul côté, arcades, grand foyer, trône sous sa rosace,
## et la table du royaume (d'où l'on gouvernera). Porte en +Z, trône en -Z. Couleurs propres à chaque royaume.

const DX := 9.5
const DZ := 13.0
const DH := 9.2
## Les deux rangées de piliers, et leur pas.
const PILIER := 5.3
const TRAVEES := [-9.0, -3.0, 3.0, 9.0]
const FENETRES := [-6.0, 0.0, 6.0]
const TABLE := Vector3(7.1, 0.06, 5.6)
const TRONE := Vector3(0, 0.66, -11.0)

var fond := Color(0.05, 0.1, 0.19)
var second := Color(0.33, 0.035, 0.06)
var dorure := Color(0.72, 0.5, 0.2)


static func batir(couleurs: Array) -> Node3D:
	var d = load("res://scripts/decor_trone.gd").new()
	d.fond = couleurs[0]
	d.second = couleurs[1]
	d.dorure = couleurs[2]
	d.X = DX
	d.Z = DZ
	d.H = DH
	d.larg = DX * 2.0
	d.prof = DZ * 2.0
	d.porte = 1.7
	d._preparer("palais")
	d._la_salle()
	d._achever(80.0)
	return d.racine


func _la_salle() -> void:
	_clarte = Clarte.new()
	racine.add_child(_clarte)
	var sonde := ReflectionProbe.new()
	sonde.interior = true
	sonde.visible = false
	sonde.box_projection = true
	sonde.size = Vector3(X * 2.0 + 1.6, H + 1.0, Z * 2.0 + 1.2)
	sonde.blend_distance = 0.12
	sonde.position.y = H / 2.0 - 0.1
	sonde.origin_offset = Vector3(0, -1.5, 2.0)
	sonde.max_distance = 30.0
	sonde.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	sonde.ambient_color = Color(0.62, 0.55, 0.5)
	_clarte.sonde = sonde
	_clarte.clarte = 0.5
	_clarte.add_child(sonde)
	var dore := Usees.metal(Color(1.0, 0.68, 0.3), 0.5)
	var pierre := _pierre()
	var taille := _marbre(false, Color(0.34, 0.31, 0.27), Color(0.06, 0.055, 0.05))
	_plancher(_marbre(true, Color(0.25, 0.21, 0.17), Color(0.06, 0.05, 0.045)))
	_murs(pierre, taille)
	_plafond()
	_arcades(pierre, taille, dore)
	_estrade(taille, dore)
	_bas_cotes(taille, dore)
	_table_du_royaume()
	for z in [-5.5, 5.0]:
		_grand_lustre(Vector3(0, 5.3, z), dore)
		_lampe(Vector3(0, 4.9, z), 2.6, 13.0, z > 0.0)
	_lampe(TRONE + Vector3(0, 3.6, 2.2), 2.2, 7.5)


# --- Les murs --------------------------------------------------------------------------

func _murs(pierre: Material, taille: Material) -> void:
	var e := 0.7
	# Fond, entrée, côté du foyer : pleins.
	_boite(pierre, Vector3(X * 2.0 + e * 2.0, H, e), _ici(Vector3(0, H / 2.0, -Z - e / 2.0)))
	_boite(pierre, Vector3(e, H, Z * 2.0), _ici(Vector3(X + e / 2.0, H / 2.0, 0)))
	for c in [-1.0, 1.0]:
		_boite(pierre, Vector3(X + e - porte, H, e), _ici(Vector3(c * (porte + X + e) / 2.0, H / 2.0, Z + e / 2.0)))
	_boite(pierre, Vector3(porte * 2.0, H - 4.9, e), _ici(Vector3(0, (H + 4.9) / 2.0, Z + e / 2.0)))
	_ogive(taille, Vector3(0, 3.1, Z), Vector3.RIGHT, Vector3.FORWARD, porte, 1.8, 0.34)
	for c in [-1.0, 1.0]:
		_boite(taille, Vector3(0.34, 3.1, 0.2), _ici(Vector3(c * (porte + 0.1), 1.55, Z - 0.06)))
	# Les deux battants de chêne, cloutés.
	for c in [-1.0, 1.0]:
		for k in 5:
			_boite(_boise, Vector3(0.33, 4.7, 0.12), _ici(Vector3(c * (0.18 + 0.335 * k), 2.35, Z + 0.3)))
		for y in [0.7, 2.1, 3.5]:
			_boite(_fer, Vector3(1.5, 0.13, 0.05), _ici(Vector3(c * 0.92, y, Z + 0.22)))
			for k in 5:
				_tour(_fer, [Vector2(0.04, 0), Vector2(0.03, 0.025), Vector2(0, 0.032)], Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(c * (0.32 + 0.3 * k), y, Z + 0.195)), 7)
		var anneau := []
		for k in 13:
			anneau.append(Vector3(c * 0.3 + sin(TAU * k / 12.0) * 0.12, 1.35 + cos(TAU * k / 12.0) * 0.12, Z + 0.17))
		for k in 12:
			_tube(_laiton, anneau[k], anneau[k + 1], 0.014, 0.014, 6)
	# Côté des fenêtres : le mur entre elles, leur appui, leur ogive.
	var w := 1.15
	var bords := [-Z]
	for z: float in FENETRES:
		bords.append_array([z - w, z + w])
	bords.append(Z)
	for i in range(0, bords.size(), 2):
		var l: float = bords[i + 1] - bords[i]
		_boite(pierre, Vector3(e, H, l), _ici(Vector3(-X - e / 2.0, H / 2.0, bords[i] + l / 2.0)))
	for z: float in FENETRES:
		_boite(pierre, Vector3(e, 2.1, w * 2.0), _ici(Vector3(-X - e / 2.0, 1.05, z)))
		_boite(taille, Vector3(e + 0.25, 0.14, w * 2.0 + 0.5), _ici(Vector3(-X - e / 2.0 + 0.14, 2.14, z)))
		_ecoincon(pierre, Vector3(-X, 5.6, z), w, 1.9, H)
		_ogive(taille, Vector3(-X, 5.6, z), Vector3.BACK, Vector3.RIGHT, w, 1.9, 0.26)
		for c in [-1.0, 1.0]:
			_boite(taille, Vector3(0.18, 3.5, 0.26), _ici(Vector3(-X + 0.04, 3.85, z + c * (w + 0.06))))
		_vitrail(z, w)
		for k in 2:
			_rai_long(Vector3(-X + 0.1, 5.4 - 1.5 * k, z), Vector3(8.4, -5.2 + 1.2 * k, -1.2), Vector3(0, 0, 0.72), Vector3(0, 0.7, 0), 9.0 if k == 0 else 0.0)
	# Plinthe et cordon de pierre taillée.
	for c in [-1.0, 1.0]:
		_boite(taille, Vector3(0.16, 0.34, Z * 2.0), _ici(Vector3(c * (X - 0.06), 0.2, 0)))
		_boite(taille, Vector3((X - porte) - 0.3, 0.34, 0.16), _ici(Vector3(c * (porte + 0.3 + (X - porte) / 2.0), 0.2, Z - 0.06)))
	_boite(taille, Vector3(X * 2.0, 0.34, 0.16), _ici(Vector3(0, 0.2, -Z + 0.06)))
	# Ce qui arrête les pas.
	for c in [-1.0, 1.0]:
		_solide(Vector3(0.8, H, Z * 2.0 + 2.0), Vector3(c * (X + 0.38), H / 2.0, 0))
		_solide(Vector3(X * 2.0 + 2.0, H, 0.8), Vector3(0, H / 2.0, c * (Z + 0.38)))
	_solide(Vector3(X * 2.0 + 2.0, 1.0, Z * 2.0 + 2.0), Vector3(0, SOL - 0.5, 0))


## Points d'un arc brisé : `w` demi-largeur, `r` hauteur de l'arc.
static func _brise(w: float, r: float, pas := 8) -> Array:
	var pts := []
	for k in pas * 2 + 1:
		var u := float(k) / pas - 1.0
		pts.append(Vector2(u * w, r * pow(maxf(1.0 - pow(absf(u), 1.7), 0.0), 0.72)))
	return pts


## L'arc en pierre taillée, en saillie du mur.
func _ogive(m: Material, p: Vector3, t: Vector3, n: Vector3, w: float, r: float, large: float) -> void:
	var pts := _brise(w + large * 0.3, r + large * 0.3)
	for k in pts.size() - 1:
		_poutre(m, p + t * pts[k].x + Vector3.UP * pts[k].y + n * 0.05, p + t * pts[k + 1].x + Vector3.UP * pts[k + 1].y + n * 0.05, 0.24, large)


## Le mur au-dessus d'un arc, le long de Z.
func _ecoincon(m: Material, p: Vector3, w: float, r: float, haut: float, epais := 0.7, dehors := -1.0) -> void:
	var pts := _brise(w, r)
	for k in pts.size() - 1:
		var a := p + Vector3(0, pts[k].y, pts[k].x)
		var b := p + Vector3(0, pts[k + 1].y, pts[k + 1].x)
		var fa := Vector3(a.x, haut, a.z)
		var fb := Vector3(b.x, haut, b.z)
		var d := Vector3(epais * dehors, 0, 0)
		_quad(m, [a, b, fb, fa], Vector3(-dehors, 0, 0))
		_quad(m, [a + d, b + d, fb + d, fa + d], Vector3(dehors, 0, 0))
		_quad(m, [a, b, b + d, a + d], Vector3.DOWN)


## Vitrail : ciel derrière, verres de couleur, plombs.
func _vitrail(z: float, w: float) -> void:
	var x := -X - 0.52
	_quad(Clarte.ciel(), [Vector3(x, 2.1, z - w), Vector3(x, 2.1, z + w), Vector3(x, 7.6, z + w), Vector3(x, 7.6, z - w)], Vector3.RIGHT)
	var couleurs := [fond * 2.6, dorure * 1.25, second * 2.0, Color(0.5, 0.6, 0.62), Color(0.7, 0.72, 0.66)]
	var pas := 0.46
	for i in 5:
		for j in 12:
			var a := Vector3(x + 0.04, 2.2 + j * pas, z - w + i * pas)
			var centre := i == 2 and j in [4, 5, 6]
			var k: int = 1 if centre else (0 if i in [0, 4] or j % 6 == 5 else [3, 4, 3, 2][(i * 3 + j * 5 + int(absf(z))) % 4])
			_quad(_vitre(couleurs[k]), [a, a + Vector3(0, 0, pas), a + Vector3(0, pas, pas), a + Vector3(0, pas, 0)], Vector3.RIGHT)
	for i in 6:
		var large := 0.05 if i in [0, 5] else 0.022
		_boite(_noir, Vector3(0.05, 5.5, large), _ici(Vector3(x + 0.07, 4.85, z - w + i * pas)))
	for j in 12:
		_boite(_noir, Vector3(0.05, 0.02 if j % 3 else 0.05, w * 2.0), _ici(Vector3(x + 0.07, 2.2 + j * pas, z)))


static var _verres := {}


static func _vitre(c: Color) -> StandardMaterial3D:
	if not _verres.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(c.r, c.g, c.b).clamp()
		m.disable_fog = true
		_verres[c] = m
	return _verres[c]


## Un rai qui traverse la nef (ceux des petites pièces s'arrêtent à six mètres).
func _rai_long(p: Vector3, d: Vector3, u: Vector3, v: Vector3, force: float) -> void:
	_rai(p, d, u, v, force)
	var l: SpotLight3D = _clarte.projecteurs[-1]
	l.spot_range = 15.0
	l.spot_angle = 24.0
	l.distance_fade_enabled = false
	l.shadow_enabled = force > 0.0
	l.visible = force > 0.0


# --- Charpente et piliers ---------------------------------------------------------------

func _plafond() -> void:
	_boite(_noir, Vector3(X * 2.2, 0.1, Z * 2.2), _ici(Vector3(0, H + 0.1, 0)))
	for k in 24:
		_boite(_boise, Vector3(X * 2.0, 0.05, 1.04), _ici(Vector3(0, H + 0.02 + 0.006 * (k % 3), -Z + 0.54 + 1.083 * k)))
	for k in 9:
		_poutre(_boise, Vector3(lerpf(-X, X, k / 8.0), H - 0.12, -Z), Vector3(lerpf(-X, X, k / 8.0), H - 0.12, Z), 0.2, 0.24)
	# Une ferme au-dessus de chaque pilier, avec ses aisseliers courbes.
	for z: float in TRAVEES + [-Z + 0.3, Z - 0.3]:
		_poutre(_boise, Vector3(-X, H - 0.42, z), Vector3(X, H - 0.42, z), 0.36, 0.42)
		for c in [-1.0, 1.0]:
			var avant := Vector3(c * PILIER, 6.9, z)
			for k in range(1, 7):
				var a := PI / 2.0 * k / 6.0
				var q := Vector3(c * (PILIER - 2.3 * (1.0 - cos(a))), 6.9 + 1.75 * sin(a), z)
				_poutre(_boise, avant, q, 0.24, 0.26)
				avant = q


func _arcades(pierre: Material, taille: Material, dore: Material) -> void:
	for c in [-1.0, 1.0]:
		for z: float in TRAVEES:
			_colonne(Vector3(c * PILIER, SOL, z), 5.0, taille, dore)
			_solide(Vector3(0.85, 5.0, 0.85), Vector3(c * PILIER, 2.5, z))
		for i in TRAVEES.size() - 1:
			var m: float = (TRAVEES[i] + TRAVEES[i + 1]) / 2.0
			_ecoincon(pierre, Vector3(c * (PILIER - 0.28), 5.06, m), 2.62, 1.75, H - 0.6, 0.56, 1.0)
			for s in [-1.0, 1.0]:
				_ogive(taille, Vector3(c * PILIER + s * 0.27, 5.06, m), Vector3.BACK, Vector3(s, 0, 0), 2.62, 1.75, 0.2)
		for z: float in TRAVEES:
			_boite(pierre, Vector3(0.56, H - 5.64, 0.78), _ici(Vector3(c * PILIER, 5.06 + (H - 5.64) / 2.0, z)))
			_boite(taille, Vector3(0.86, 0.16, 0.96), _ici(Vector3(c * PILIER, 5.1, z)))
			_applique(Vector3(c * (PILIER - 0.36), 2.3, z), Vector3(-c, 0, 0), 0.9 if absf(z) < 4.0 else 0.0)
			# Les bannières du royaume, entre les arcs.
			_banniere(Vector3(c * (PILIER - 0.3), 7.9, z), Vector3(-c, 0, 0), 0.95, 2.5, fond if int(z) % 2 == 0 or absf(z) > 4.0 else second, dorure, second)


# --- Le trône ---------------------------------------------------------------------------

func _estrade(taille: Material, dore: Material) -> void:
	for k in 3:
		var l := 7.6 - 0.9 * k
		var p := 4.4 - 0.55 * k
		_boite(taille, Vector3(l, 0.2, p), _ici(Vector3(0, SOL + 0.1 + 0.2 * k, -Z + p / 2.0)))
		_boite(dore, Vector3(l + 0.02, 0.03, 0.02), _ici(Vector3(0, SOL + 0.19 + 0.2 * k, -Z + p + 0.005)))
		_solide(Vector3(l, 0.2, p), Vector3(0, SOL + 0.1 + 0.2 * k, -Z + p / 2.0))
	# Une pente discrète : on monte sans buter sur les marches.
	var pente := CollisionShape3D.new()
	var coin := ConvexPolygonShape3D.new()
	coin.points = PackedVector3Array([Vector3(-2.8, SOL, -Z + 4.95), Vector3(2.8, SOL, -Z + 4.95), Vector3(-2.8, SOL + 0.6, -Z + 3.3), Vector3(2.8, SOL + 0.6, -Z + 3.3), Vector3(-2.8, SOL, -Z + 3.3), Vector3(2.8, SOL, -Z + 3.3)])
	pente.shape = coin
	corps.add_child(pente)
	_tapis(Vector3(0, SOL + 0.005, 2.0), Vector2(2.4, 19.6), second, dorure, fond)
	for k in 3:
		_tapis(Vector3(0, SOL + 0.205 + 0.2 * k, -Z + 4.4 - 0.55 * k - (0.28 if k < 2 else 1.5)), Vector2(2.4, 0.56 if k < 2 else 3.0), second, dorure, fond)
	_trone(TRONE, dore, second)
	_solide(Vector3(1.1, 1.0, 0.9), TRONE + Vector3(0, 0.5, 0))
	# La rosace, loin au-dessus du trône.
	var centre := Vector3(0, 7.0, -Z + 0.03)
	for k in 12:
		var a := TAU * k / 12.0
		var b := TAU * (k + 1) / 12.0
		var oa := Vector3(sin(a), cos(a), 0)
		var ob := Vector3(sin(b), cos(b), 0)
		_quad(Clarte.ciel(), [centre, centre + oa * 1.3, centre + ob * 1.3, centre], Vector3.BACK)
		for anneau: Array in [[0.3, 0.72, 1], [0.72, 1.3, 0 if k % 2 else 2]]:
			var dz := Vector3(0, 0, 0.03)
			_quad(_vitre([fond * 2.6, dorure * 1.25, second * 2.0][anneau[2]]), [centre + oa * anneau[0] + dz, centre + oa * anneau[1] + dz, centre + ob * anneau[1] + dz, centre + ob * anneau[0] + dz], Vector3.BACK)
		_poutre(taille, centre + oa * 0.28, centre + oa * 1.3, 0.05, 0.1)
		_poutre(taille, centre + oa * 1.38, centre + ob * 1.38, 0.24, 0.22)
		_poutre(taille, centre + oa * 0.3, centre + ob * 0.3, 0.07, 0.1)
		_poutre(taille, centre + oa * 0.74, centre + ob * 0.74, 0.05, 0.08)
	# Dais : tenture, baldaquin, velours retenus.
	_banniere(Vector3(0, 5.3, -Z), Vector3.BACK, 2.6, 4.0, fond, dorure, second)
	_boite(dore, Vector3(3.5, 0.16, 1.3), _ici(Vector3(0, 5.4, -Z + 0.65)))
	_boite(_boise, Vector3(3.4, 0.1, 1.24), _ici(Vector3(0, 5.5, -Z + 0.65)))
	var velours := _etoffe(0, second, dorure, second, Vector2(1.0, 3.0))
	_drap(velours, Vector3(-1.72, 5.32, -Z + 1.28), Vector3(1.72, 5.32, -Z + 1.28), Vector3(-1.72, 4.86, -Z + 1.28), Vector3(1.72, 4.86, -Z + 1.28), Vector3.BACK, 9.0, 0.04, Vector2(3.4, 0.46))
	for k in 9:
		_tour(dore, [Vector2(0.03, 0), Vector2(0.075, 0.08), Vector2(0.03, 0.2), Vector2(0.045, 0.24), Vector2(0, 0.34)], _ici(Vector3(-1.6 + 0.4 * k, 5.53, -Z + 1.2)), 8)
	for c in [-1.0, 1.0]:
		var na := Vector3(c * 2.05, 2.6, -Z + 0.2)
		var nb := Vector3(c * 1.8, 2.5, -Z + 0.7)
		_drap(velours, Vector3(c * 1.72, 5.3, -Z + 0.1), Vector3(c * 1.5, 5.3, -Z + 1.2), na, nb, Vector3(c * 0.5, 0, 0.9), 4.0, 0.06, Vector2(1.1, 2.8))
		_drap(velours, na, nb, Vector3(c * 2.3, 0.7, -Z + 0.15), Vector3(c * 1.75, 0.7, -Z + 0.85), Vector3(c * 0.5, 0, 0.9), 4.0, 0.07, Vector2(0.9, 1.9))
		_tour(dore, [Vector2(0.25, -0.04), Vector2(0.27, 0.0), Vector2(0.25, 0.04)], _ici(Vector3(c * 1.92, 2.56, -Z + 0.45)), 12)
		_vasque(Vector3(c * 4.3, SOL, -Z + 4.9), dore, taille)
		# Deux lions de pierre et les sièges du Conseil, au pied du trône.
		_boite(taille, Vector3(0.6, 1.1, 0.6), _ici(Vector3(c * 2.6, SOL + 0.95, -Z + 1.0)))
		_objet("lion_head", Vector3(c * 2.6, SOL + 1.75, -Z + 1.0), 0.0, 1.5)


# --- Les bas-côtés ----------------------------------------------------------------------

func _bas_cotes(taille: Material, dore: Material) -> void:
	# Le grand foyer, à l'opposé des fenêtres.
	_cheminee(Vector3(X, 0, -3.0), Vector3.LEFT, 3.0, 0.95)
	_brasier(Vector3(X - 0.45, 0.3, -3.0), 1.5, 3.4, true)
	_bouclier(Vector3(X - 0.75, 2.6, -3.0), Vector3.LEFT, 0.5, 1)
	_solide(Vector3(1.4, 3.0, 3.3), Vector3(X - 0.6, 1.5, -3.0))
	_disposer([["ArmChair_01", 6.6, SOL, -4.3, 60.0], ["ArmChair_01", 6.5, SOL, -1.8, 115.0], ["round_wooden_table_01", 6.2, SOL, -3.0, 20.0, 0.75],
		["brass_goblets", 6.2, SOL + 0.56, -2.95, 40.0], ["jug_01", 6.35, SOL + 0.56, -3.15, 10.0],
		["mantel_clock_01", X - 0.55, 1.58, -3.0, -90.0], ["brass_vase_01", X - 0.55, 1.58, -3.9, 0.0], ["brass_candleholders", X - 0.55, 1.58, -2.1, 90.0, 1.0, 1],
		["GothicCabinet_01", X - 0.5, SOL, 1.0, -90.0], ["wooden_bookshelf_worn", X - 0.4, SOL, 10.6, -90.0], ["wooden_bookshelf_worn", X - 0.4, SOL, 8.9, -90.0],
		["marble_bust_01", X - 0.6, SOL + 1.1, -7.6, -90.0, 1.2], ["GothicCommode_01", X - 0.4, SOL, -10.2, -90.0],
		["GothicCommode_01", -X + 0.4, SOL, -3.0, 90.0], ["brass_candleholders", -X + 0.4, SOL + 1.2, -3.0, 0.0, 1.0, 2], ["GothicCabinet_01", -X + 0.5, SOL, 3.0, 90.0],
		["marble_bust_01", -X + 0.6, SOL + 1.1, 9.6, 90.0, 1.2], ["marble_bust_01", -X + 0.6, SOL + 1.1, -9.6, 90.0, 1.2],
		["painted_wooden_bench", -7.6, SOL, 0.0, 90.0], ["painted_wooden_bench", -7.6, SOL, 6.0, 90.0], ["painted_wooden_bench", -7.6, SOL, -6.0, 90.0],
		["treasure_chest", -6.7, SOL, -11.6, 30.0], ["brass_vase_01", -5.9, SOL, -12.2, 0.0, 1.4], ["kite_shield", 5.9, SOL + 0.5, -12.6, 0.0, 1.1, 0]])
	for p: Vector3 in [Vector3(X - 0.6, 0, -7.6), Vector3(-X + 0.6, 0, 9.6), Vector3(-X + 0.6, 0, -9.6)]:
		_boite(taille, Vector3(0.5, 1.1, 0.5), _ici(p + Vector3(0, SOL + 0.55, 0)))
		_solide(Vector3(0.5, 1.8, 0.5), p + Vector3(0, 0.9, 0))
	for p: Vector3 in [Vector3(X - 0.5, 1.0, 1.0), Vector3(X - 0.4, 1.0, 9.75), Vector3(X - 0.4, 0.6, -10.2), Vector3(-X + 0.4, 0.6, -3.0), Vector3(-X + 0.5, 1.0, 3.0)]:
		_solide(Vector3(0.8, p.y * 2.0, 3.4 if absf(p.z - 9.75) < 0.1 else 1.3), p)
	for c in [-1.0, 1.0]:
		_urne(Vector3(c * 3.2, SOL, Z - 0.9), taille, dore)
		_solide(Vector3(0.6, 1.2, 0.6), Vector3(c * 3.2, 0.6, Z - 0.9))
		_banniere(Vector3(c * 6.6, 6.4, Z), Vector3.FORWARD, 1.6, 3.8, fond, dorure, second)
		_banniere(Vector3(c * 6.6, 6.4, -Z), Vector3.BACK, 1.6, 3.8, second, dorure, fond)
		_bouclier(Vector3(c * 3.3, 3.6, Z - 0.02), Vector3.FORWARD, 0.45, 0 if c < 0 else 2)
	for z in [-8.6, 3.0, 8.4]:
		_applique(Vector3(X - 0.03, 2.3, z), Vector3.LEFT, 0.9 if z > 5.0 else 0.0)
	_tableau(Vector3(X - 0.02, 3.5, 5.6), Vector3.LEFT, 2.4, 1.6, true)
	_tableau(Vector3(X - 0.02, 3.6, 1.2), Vector3.LEFT, 1.2, 1.6)
	_tapis(Vector3(6.9, SOL + 0.004, -3.0), Vector2(2.6, 3.6), fond, dorure, second)


## La table du royaume : la carte en relief, les pions, les bougies. C'est ici que l'on gouverne.
func _table_du_royaume() -> void:
	var p := TABLE
	_tapis(p + Vector3(0, 0.004, 0), Vector2(3.4, 4.6), fond, dorure, second)
	_boite(_clair, Vector3(1.7, 0.1, 3.0), _ici(p + Vector3(0, 0.86, 0)))
	_boite(_boise, Vector3(1.5, 0.14, 2.8), _ici(p + Vector3(0, 0.75, 0)))
	for cx in [-0.62, 0.62]:
		for cz in [-1.25, 1.25]:
			_tour(_boise, [Vector2(0.09, 0), Vector2(0.11, 0.05), Vector2(0.05, 0.12), Vector2(0.09, 0.3), Vector2(0.1, 0.42), Vector2(0.05, 0.56), Vector2(0.08, 0.7)], _ici(p + Vector3(cx, 0, cz)), 12)
	_poutre(_boise, p + Vector3(0, 0.16, -1.25), p + Vector3(0, 0.16, 1.25), 0.12, 0.08)
	_solide(Vector3(1.7, 0.92, 3.0), p + Vector3(0, 0.46, 0))
	# La carte : une mer de velours, l'île sculptée dans le tilleul, des collines en couches.
	var y := 0.915
	_boite(_unie(fond * 1.6, 0.9, 0.0), Vector3(1.24, 0.012, 1.9), _ici(p + Vector3(0, y, 0)))
	for c in [-1.0, 1.0]:
		_boite(_laiton, Vector3(0.03, 0.03, 1.96), _ici(p + Vector3(c * 0.63, y, 0)))
		_boite(_laiton, Vector3(1.29, 0.03, 0.03), _ici(p + Vector3(0, y, c * 0.965)))
	var terres := [_unie(Color(0.47, 0.36, 0.2), 0.8, 0.0), _unie(Color(0.27, 0.3, 0.13), 0.9, 0.0), _unie(Color(0.36, 0.38, 0.17), 0.9, 0.0), _unie(Color(0.42, 0.39, 0.34), 0.9, 0.0)]
	for couche: Array in [[0.0, 0.0, 0.0, 0.52, 0.014], [1, 0.01, 0.02, 0.47, 0.026], [2, 0.16, -0.2, 0.2, 0.05], [1, -0.2, 0.34, 0.16, 0.045], [3, 0.2, -0.24, 0.12, 0.085], [3, -0.16, -0.4, 0.1, 0.07], [2, 0.14, 0.42, 0.13, 0.05]]:
		var bord := []
		for k in 24:
			var a := TAU * k / 24.0
			var r: float = couche[3] * (1.0 + 0.1 * sin(a * 3.0 + couche[1] * 9.0) + 0.07 * sin(a * 7.0 + couche[3] * 20.0))
			bord.append(p + Vector3(couche[1] + cos(a) * r, y + 0.006, couche[2] + sin(a) * r * 1.4))
		var h := Vector3(0, couche[4], 0)
		var sommet: Vector3 = p + Vector3(couche[1], y + 0.006 + couche[4] * 1.15, couche[2])
		for k in 24:
			var q: Vector3 = bord[k]
			var s: Vector3 = bord[(k + 1) % 24]
			var qh := q.lerp(sommet, 0.12) * Vector3(1, 0, 1) + Vector3(0, q.y, 0) + h
			var sh := s.lerp(sommet, 0.12) * Vector3(1, 0, 1) + Vector3(0, s.y, 0) + h
			_quad(terres[int(couche[0])], [q, s, sh, qh], q - sommet)
			_quad(terres[int(couche[0])], [qh, sh, sommet, sommet], Vector3.UP)
	# Un pion doré par grand lieu, quelques bougies, des livres.
	for q: Array in [[-0.42, 0.06], [-0.2, 0.0], [-0.06, 0.38], [0.3, 0.2], [0.13, -0.22], [-0.15, -0.5]]:
		_tour(_laiton, [Vector2(0.022, 0), Vector2(0.024, 0.01), Vector2(0.009, 0.025), Vector2(0.007, 0.06), Vector2(0.016, 0.075), Vector2(0, 0.095)], _ici(p + Vector3(q[0], y + 0.04, q[1])), 10)
	for q: Vector3 in [Vector3(-0.72, 0.91, -1.2), Vector3(0.7, 0.91, 1.25), Vector3(-0.68, 0.91, 1.32), Vector3(0.74, 0.91, -1.3)]:
		_bougie(p + q, 0.16 + 0.05 * absf(q.x))
	_disposer([["book_encyclopedia_set_01", p.x + 0.45, p.y + 0.91, p.z - 1.22, 15.0, 0.8], ["seadogs_compass", p.x - 0.3, p.y + 0.91, p.z + 1.22, 30.0], ["brass_goblets", p.x + 0.3, p.y + 0.91, p.z + 1.25, 0.0],
		["ArmChair_01", p.x, SOL, p.z + 2.2, 180.0], ["wooden_stool_01", p.x - 1.35, SOL, p.z - 0.8, 20.0], ["wooden_stool_01", p.x - 1.3, SOL, p.z + 0.7, 70.0], ["wooden_stool_01", p.x + 1.3, SOL, p.z, 10.0]])
	_lampe(p + Vector3(0, 1.9, 0), 1.5, 5.5)
