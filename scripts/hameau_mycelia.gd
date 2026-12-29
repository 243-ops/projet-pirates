extends "res://scripts/camp_code.gd"
## Hameau de Mycélia, dessiné en code : trois maisons creusées dans de gros champignons (porte cintrée, fenêtres à croisillons,
## cheminée, perron), feu commun et ses troncs, étal de la cueillette, claies à sécher, lanternes. Posé par ile_thematique.gd
## au milieu du hameau (lieux.gd garde les habitants) ; le sol y est plat, à y = 0 dans ce repère.

const Champignon := preload("res://scripts/champignon.gd")
const Batisseur := preload("res://scripts/batisseur.gd")
const Auvent := preload("res://scripts/auvent.gd")
## x, z, tour (degrés), rayon du pied, hauteur du pied, palette, côté de la cheminée.
const MAISONS := [[-5.0, -2.5, 25.0, 1.62, 3.4, "pourpre", 1.0], [5.0, -2.5, -25.0, 1.45, 3.0, "rouille", -1.0], [0.5, -6.1, 0.0, 1.85, 4.0, "ivoire", 1.0]]
const FOYER := Vector3(0, 0, 1.5)
## Troncs couchés : x, z, demi-longueur, tour (degrés), rayon.
const BANCS := [[-2.35, 1.9, 0.95, 78.0, 0.24], [2.35, 1.7, 0.9, 98.0, 0.22], [0.1, 4.0, 1.0, 4.0, 0.25]]
const LANTERNES := [Vector3(3.6, 4.9, -1.0), Vector3(-3.0, 6.1, 1.0)]
const ETAL := [-5.6, 3.5, 60.0]
## Objet, variante, x, z, hauteur, tour, taille.
const OBJETS := [
	["wooden_barrels_01", 0, 3.0, -4.9, 0.0, 20.0, 1.0], ["wooden_bucket_01", 0, 3.3, -3.3, 0.0, 70.0, 1.0], ["wicker_basket_01", 0, -2.9, -1.5, 0.0, 10.0, 1.1],
	["wicker_basket_02", 0, -7.3, 1.6, 0.0, 130.0, 1.1], ["wooden_crate_01", 0, -7.6, 4.6, 0.0, 65.0, 1.0], ["wooden_crate_02", 0, -7.0, 5.7, 0.0, 30.0, 1.0],
	["ceramic_pot", 0, 6.0, 0.2, 0.0, 0.0, 1.0], ["jug_01", 0, 2.35, 1.7, 0.44, 40.0, 1.0], ["wooden_bowl_01", 0, -2.35, 1.75, 0.47, 0.0, 1.0],
	["wooden_stool_01", 0, -1.4, -4.2, 0.0, 15.0, 1.0], ["wicker_basket_01", 0, 6.8, 2.4, 0.0, 200.0, 1.0],
]

static var _chairs := {}
var _temps_fumee := 0.0


func _ready() -> void:
	_hasard.seed = 555
	_accrocher(LANTERNES, 0.0)
	for m: Array in MAISONS:
		_solides(m)
	for b: Array in BANCS:
		_bloc(Vector3(b[0], 0.2, b[1]), Vector3(b[2] * 2.0, 0.46, 0.44), "Bois", -b[3])
	_bloc(Vector3(ETAL[0], 0.5, ETAL[1]), Vector3(2.5, 1.0, 0.95), "Etal", ETAL[2])
	_bloc(FOYER + Vector3.UP * 0.2, Vector3(1.1, 0.5, 1.1), "Foyer")
	_garnir(OBJETS, 0.0)
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	for m: Array in MAISONS:
		_dessiner(_maison.bind(m), 150.0)
		_coiffer(m)
	_dessiner(_foyer, 90.0)
	_dessiner(_etal, 80.0)
	_dessiner(_claies, 70.0)
	_dessiner(_poteaux, 90.0)
	_ardeur = 1.4
	_flammes(FOYER, 0.8)
	_auvent()


func _repere(m: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(m[2])), Vector3(m[0], 0, m[1]))


func _solides(m: Array) -> void:
	var t := _repere(m)
	var corps := StaticBody3D.new()
	corps.name = "Maison"
	corps.transform = t
	var pied := CollisionShape3D.new()
	pied.shape = CylinderShape3D.new()
	pied.shape.radius = m[3] * 1.04
	pied.shape.height = m[4]
	pied.position.y = m[4] / 2.0
	corps.add_child(pied)
	var toit := CollisionShape3D.new()
	toit.shape = CylinderShape3D.new()
	toit.shape.radius = m[3] * 1.9
	toit.shape.height = 1.0
	toit.position.y = m[4] + 0.7
	corps.add_child(toit)
	var perron := CollisionShape3D.new()
	perron.shape = BoxShape3D.new()
	perron.shape.size = Vector3(1.5, 0.16, 0.7)
	perron.position = Vector3(0, 0.08, m[3] * 1.12 + 0.3)
	corps.add_child(perron)
	add_child(corps, true)


## Le grand chapeau, posé en toit (même matière que les géants de l'île).
func _coiffer(m: Array) -> void:
	var r: float = m[3]
	var forme: String = "parasol" if m[5] == "pourpre" else "dome"
	var bas := 0.32 if forme == "parasol" else 0.58
	var chapeau := Champignon.creer(m[4] + r * 2.35 * bas, r * 2.35, forme, m[5], int(r * 100.0), false)
	chapeau.transform = _repere(m)
	add_child(chapeau)


## La chair du pied, comme un vieux crépi strié.
func _chair(palette: String) -> ShaderMaterial:
	if not _chairs.has(palette):
		var c: Color = Champignon.PALETTES[palette][2]
		_chairs[palette] = _pierre("enduit", c * 1.5, 0.5, 0.0, 0.35)
	return _chairs[palette]


## Rayon du pied ventru à la hauteur `v` (0 à 1) et à l'angle `a`.
func _galbe(m: Array, v: float, a: float) -> float:
	var g: float = m[2]
	var plis := 0.022 * sin(a * 9.0 + g) + 0.014 * sin(a * 17.0 + g * 2.0 + v * 3.0) + 0.03 * sin(a * 2.0 + g)
	return m[3] * (1.0 + 0.32 * pow(1.0 - v, 5.0) - 0.16 * v + 0.12 * pow(v, 6.0) + plis)


func _sur(m: Array, t: Transform3D, a: float, y: float, plus := 0.0) -> Vector3:
	var r := _galbe(m, y / m[4], a) + plus
	return t * Vector3(sin(a) * r, y, cos(a) * r)


func _maison(m: Array) -> void:
	var t := _repere(m)
	var chair := _chair(m[5])
	var nu := 56
	var nv := 22
	for i in nu:
		for j in nv:
			var p := []
			for q: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				p.append(_sur(m, t, TAU * q.x / nu, lerpf(-0.15, m[4], q.y / nv)))
			_a._quad(chair, p, (p[0] + p[2]) / 2.0 - t * Vector3(0, p[0].y, 0), [], [], true)
	# Soubassement de pierres moussues.
	for i in 22:
		var a := TAU * i / 22.0
		if absf(wrapf(a, -PI, PI)) < 0.42:
			continue
		var p := _sur(m, t, a, 0.05, 0.05)
		_poser("rock_moss_set_02", i % 7, p - Vector3.UP * 0.05, _hasard.randf() * 360.0, _hasard.randf_range(0.17, 0.27))
	# Socle de pierres sèches, qui rattrape la pente du côté de la mer.
	var assise := _pierre("rocher_moussu", Color(0.6, 0.6, 0.54), 0.5, 0.0, 0.35)
	var large: float = _sur(m, t, PI, 0.05).distance_to(t.origin) + 0.16
	_a._tour(assise, [Vector2(large + 0.4, -1.7), Vector2(large + 0.22, -0.8), Vector2(large + 0.1, -0.12), Vector2(large, -0.02), Vector2(0, -0.02)], t, 40)
	for i in 34:
		var a := lerpf(PI * 0.45, PI * 1.55, _hasard.randf())
		var y := _hasard.randf_range(-1.35, -0.1)
		_poser("rock_moss_set_02", i % 7, t * (Vector3(sin(a), 0, cos(a)) * (large + 0.12 - y * 0.18) + Vector3.UP * (y - 0.12)), _hasard.randf() * 360.0, _hasard.randf_range(0.22, 0.36))
	_porte(m, t)
	for a in [-1.05, 1.05, 2.5]:
		_fenetre(m, t, a + _hasard.randf_range(-0.1, 0.1), m[4] * 0.47, 0.3)
	_fenetre(m, t, 0.12, m[4] * 0.86, 0.17)
	_cheminee(m, t)
	# Bardeaux au-dessus de la porte, étagère à bûches contre le mur.
	var stock := _bois(1.15)
	var fendu := _bois(1.6)
	var cote: float = 1.75 * m[6]
	for rang in 3:
		for k in 5 - rang % 2:
			var a: float = cote + (k - 2 + 0.5 * (rang % 2)) * 0.17 / m[3]
			var y := 0.13 + rang * 0.15
			var p := _sur(m, t, a, y, -0.02)
			var q := _sur(m, t, a, y, 0.34 + _hasard.randf_range(-0.04, 0.05))
			var r := _hasard.randf_range(0.062, 0.08)
			_a._tube(stock, p, q, r, r, 8)
			_a._tube(fendu, q, q + (q - p).normalized() * 0.004, r * 0.97, 0.0, 8)


## Cadre local d'une ouverture : l'axe Z sort du mur.
func _face(m: Array, t: Transform3D, a: float, y: float) -> Transform3D:
	var dehors := (t.basis * Vector3(sin(a), 0, cos(a))).normalized()
	return Transform3D(Basis(Vector3.UP.cross(dehors), Vector3.UP, dehors), _sur(m, t, a, y))


func _porte(m: Array, t: Transform3D) -> void:
	var f := _face(m, t, 0.0, 0.0)
	f.origin = t * Vector3(0, 0, _galbe(m, 0.25, 0.0) + 0.03)
	var cadre := _bois(0.6)
	var planches := [_bois(0.95), _bois(1.1), _bois(0.82), _bois(1.0), _bois(0.9), _bois(1.05)]
	var fer := Atelier._unie(Color(0.1, 0.09, 0.085), 0.55, 0.6)
	var noir := Atelier._unie(Color(0.02, 0.016, 0.012), 1.0, 0.0)
	var large := 0.47
	var droit := 1.45
	# Tableau : un cadre profond, engagé dans le mur ventru, et son arc.
	for s in [-1.0, 1.0]:
		_a._boite(cadre, Vector3(0.15, droit + 0.15, 0.62), f * _a._ici(Vector3(s * (large + 0.07), droit / 2.0, -0.14)))
	for i in 9:
		var a := PI * i / 9.0
		var b := PI * (i + 1) / 9.0
		var p := Vector3(cos(a), sin(a), 0) * (large + 0.07)
		var q := Vector3(cos(b), sin(b), 0) * (large + 0.07)
		var tr := Transform3D(Basis(Vector3.BACK, (a + b) / 2.0 + PI / 2.0), (p + q) / 2.0 + Vector3(0, droit, -0.14))
		_a._boite(cadre, Vector3(p.distance_to(q) + 0.05, 0.15, 0.62), f * tr)
	_a._boite(noir, Vector3(large * 2.0, droit + large, 0.02), f * _a._ici(Vector3(0, (droit + large) / 2.0 - 0.02, -0.1)))
	for i in 6:
		var x := -large + (i + 0.5) * large / 3.0
		var haut := droit + sqrt(maxf(large * large - x * x, 0.0)) * 0.97
		_a._boite(planches[i], Vector3(large / 3.0 - 0.01, haut, 0.05), f * _a._ici(Vector3(x, haut / 2.0 + 0.02, -0.04 + 0.004 * (i % 2))))
	for y in [0.42, 1.35]:
		_a._boite(fer, Vector3(0.78, 0.055, 0.014), f * _a._ici(Vector3(-0.07, y, -0.008)))
		for k in 4:
			_a._tour(fer, [Vector2(0.018, 0), Vector2(0.014, 0.01), Vector2(0, 0.013)], f * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.36 + 0.19 * k, y, 0.0)), 6)
	_anneau_fer(fer, f * Vector3(large - 0.13, 0.95, 0.03), f.basis)
	# Perron de deux dalles usées et paillasson de mousse.
	var pierre := _dalles_perron()
	_dalle(pierre, Vector3(1.45, 0.14, 0.62), f * _a._ici(Vector3(0, 0.07, 0.42)))
	_dalle(pierre, Vector3(1.8, 0.07, 0.55), f * _a._ici(Vector3(0.06, 0.03, 0.9), Vector3(0, 0.05, 0)))
	# Lanterne au-dessus de l'épaule.
	var clou := f * Vector3(large + 0.32, 1.98, -0.1)
	var bout := f * Vector3(large + 0.32, 2.02, 0.32)
	_a._tube(fer, clou, bout, 0.014, 0.012, 6)
	_poser("wooden_lantern_01", 0, bout - Vector3.UP * 0.6, m[2] + 45.0, 1.05)
	_a._tour(Atelier._unie(Color(1.0, 0.62, 0.22), 1.0, 0.0, 2.6), [Vector2(0, 0), Vector2(0.022, 0.024), Vector2(0.016, 0.06), Vector2(0, 0.11)], Transform3D(Basis.IDENTITY, bout - Vector3.UP * 0.5), 7)


func _dalles_perron() -> ShaderMaterial:
	return _pierre("rocher_moussu", Color(0.62, 0.62, 0.55), 0.5, 0.0, 0.4)


func _anneau_fer(fer: Material, p: Vector3, b: Basis) -> void:
	for i in 10:
		var u := TAU * i / 10.0
		var v := TAU * (i + 1) / 10.0
		_a._tube(fer, p + b * Vector3(cos(u), sin(u) - 1.0, 0.0) * 0.06, p + b * Vector3(cos(v), sin(v) - 1.0, 0.0) * 0.06, 0.009, 0.009, 5)


## Fenêtre ronde à croisillon, volet entrouvert et appui de bois ; le verre s'éclaire la nuit avec celui des autres maisons.
func _fenetre(m: Array, t: Transform3D, a: float, y: float, r: float) -> void:
	var f := _face(m, t, a, y)
	var cadre := _bois(0.68)
	var verre := Batisseur.vitre()
	var fond := Atelier._unie(Color(0.03, 0.022, 0.016), 1.0, 0.0)
	for i in 14:
		var u := TAU * i / 14.0
		var v := TAU * (i + 1) / 14.0
		var p := Vector3(cos(u), sin(u), 0) * (r + 0.05)
		var q := Vector3(cos(v), sin(v), 0) * (r + 0.05)
		_a._boite(cadre, Vector3(p.distance_to(q) + 0.03, 0.1, 0.34), f * Transform3D(Basis(Vector3.BACK, (u + v) / 2.0 + PI / 2.0), (p + q) / 2.0 + Vector3(0, 0, -0.07)))
		var o := Vector3(0, 0, 0.02)
		_a._quad(verre, [f * o, f * (p * 0.95 + o), f * (q * 0.95 + o), f * o], f.basis.z)
		o.z = -0.02
		_a._quad(fond, [f * o, f * (p * 0.95 + o), f * (q * 0.95 + o), f * o], f.basis.z)
	_a._boite(cadre, Vector3(0.035, r * 2.0, 0.04), f * _a._ici(Vector3(0, 0, 0.035)))
	_a._boite(cadre, Vector3(r * 2.0, 0.035, 0.04), f * _a._ici(Vector3(0, 0, 0.035)))
	if r < 0.2:
		return
	_a._boite(_bois(0.8), Vector3(r * 2.7, 0.05, 0.26), f * _a._ici(Vector3(0, -r - 0.13, 0.1)))
	for k in 3:
		_a._tour(Atelier._unie(Color(0.32, 0.14, 0.08), 0.9, 0.0), [Vector2(0.045, 0), Vector2(0.062, 0.09), Vector2(0.066, 0.1), Vector2(0.052, 0.095), Vector2(0, 0.085)], f * _a._ici(Vector3((k - 1) * 0.2, -r - 0.105, 0.14)), 10)
		_poser("shrub_sorrel_01", k, f * Vector3((k - 1) * 0.2, -r - 0.02, 0.14), 90.0 * k, 2.2)


## Tuyau de pierre qui grimpe le long du mur, perce le chapeau et fume.
func _cheminee(m: Array, t: Transform3D) -> void:
	var a: float = 2.0 * m[6]
	var o := t * Vector3(sin(a) * m[3] * 1.22, 0, cos(a) * m[3] * 1.22)
	var haut: float = m[4] + m[3] * 1.8
	var pierre := _pierre("pierre", Color(0.62, 0.58, 0.52), 0.5, 0.0, 0.3)
	var profil := []
	for k in 13:
		var v := k / 12.0
		profil.append(Vector2(lerpf(0.44, 0.24, smoothstep(0.0, 0.45, v)) + _hasard.randf_range(-0.02, 0.02), v * haut))
	profil.append(Vector2(0.31, haut + 0.02))
	profil.append(Vector2(0.31, haut + 0.12))
	profil.append(Vector2(0.2, haut + 0.13))
	profil.append(Vector2(0.17, haut - 0.1))
	_a._tour(pierre, profil, Transform3D(Basis.IDENTITY, o), 14)
	var f := CPUParticles3D.new()
	f.amount = 12
	f.lifetime = 6.0
	f.preprocess = 6.0
	f.direction = Vector3(0.25, 1, 0.1)
	f.spread = 9.0
	f.gravity = Vector3(0.05, 0.03, 0)
	f.initial_velocity_min = 0.45
	f.initial_velocity_max = 0.7
	f.scale_amount_min = 0.5
	f.scale_amount_max = 1.0
	var gonfle := Curve.new()
	gonfle.add_point(Vector2(0, 0.3))
	gonfle.add_point(Vector2(1, 1.0))
	f.scale_amount_curve = gonfle
	var fondu := Gradient.new()
	fondu.set_color(0, Color(1, 1, 1, 0.0))
	fondu.add_point(0.12, Color(1, 1, 1, 0.3))
	fondu.set_color(fondu.get_point_count() - 1, Color(1, 1, 1, 0.0))
	f.color_ramp = fondu
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * 1.5
	var voile := StandardMaterial3D.new()
	voile.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	voile.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	voile.vertex_color_use_as_albedo = true
	voile.albedo_color = Color(0.5, 0.49, 0.47)
	voile.albedo_texture = load("res://scripts/cycle_jour.gd")._rond_doux()
	carre.material = voile
	f.mesh = carre
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.position = o + Vector3.UP * haut
	f.visibility_range_end = 90.0
	add_child(f)


func _foyer() -> void:
	_braises(FOYER, 0.85)
	# Trépied et marmite de soupe.
	var fer := Atelier._unie(Color(0.07, 0.065, 0.06), 0.6, 0.7)
	var noeud := FOYER + Vector3(0, 1.75, 0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		_a._tube(_bois(0.85), FOYER + Vector3(cos(a) * 0.95, 0, sin(a) * 0.95), noeud + Vector3(-cos(a) * 0.1, 0.18, -sin(a) * 0.1), 0.035, 0.028, 7)
	_enrouler(noeud, 0.05, 4)
	_a._tube(fer, noeud, noeud - Vector3.UP * 0.62, 0.009, 0.009, 5)
	_a._tour(fer, [Vector2(0, 0), Vector2(0.17, 0.03), Vector2(0.25, 0.14), Vector2(0.255, 0.24), Vector2(0.215, 0.33), Vector2(0.235, 0.36), Vector2(0.2, 0.355), Vector2(0.19, 0.3), Vector2(0, 0.29)], Transform3D(Basis.IDENTITY, noeud - Vector3.UP * 1.04), 18)
	for b: Array in BANCS:
		var axe: Vector3 = Vector3(cos(deg_to_rad(b[3])), 0, sin(deg_to_rad(b[3]))) * b[2]
		_rondin(Vector3(b[0], b[4] * 0.86, b[1]) - axe, Vector3(b[0], b[4] * 0.86, b[1]) + axe, b[4])


## Tronc couché : écorce crevassée, bois clair aux deux bouts.
func _rondin(a: Vector3, b: Vector3, r: float) -> void:
	var ecorce := _pierre("poutre", Color(0.62, 0.55, 0.46), 0.7)
	var axe := (b - a).normalized()
	var u := axe.cross(Vector3.UP).normalized()
	var v := axe.cross(u)
	var nu := 18
	var nv := 10
	var k := _hasard.randf() * 9.0
	var f := func(i: float, j: float) -> Vector3:
		var w := TAU * i / nu
		var c := r * (1.0 + 0.05 * sin(w * 3.0 + k) + 0.035 * sin(w * 7.0 + j * 0.6 + k) + 0.04 * sin(j * 1.3 + k))
		return a.lerp(b, j / nv) + (u * cos(w) + v * sin(w)) * c
	for i in nu:
		for j in nv:
			var p := [f.call(i, j), f.call(i + 1, j), f.call(i + 1, j + 1), f.call(i, j + 1)]
			_a._quad(ecorce, p, (p[0] + p[2]) / 2.0 - a.lerp(b, (j + 0.5) / nv), [], [], true)
	for bout in [[a, -axe, 0], [b, axe, nv]]:
		for i in nu:
			_a._quad(_bois(1.0), [bout[0], f.call(i, bout[2]), f.call(i + 1, bout[2]), bout[0]], bout[1])


## L'étal de la cueillette : cagettes de cèpes, girolles et bolets, tresses de champignons secs.
func _etal() -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(ETAL[2])), Vector3(ETAL[0], 0, ETAL[1]))
	var teintes := [_bois(0.95), _bois(0.8), _bois(1.08), _bois(0.68)]
	for k in 4:
		_a._boite(teintes[k], Vector3(2.6 + _hasard.randf_range(0.0, 0.12), 0.05, 0.26), t * _a._ici(Vector3(0, 0.93, -0.41 + 0.273 * k)))
	for k in 13:
		_a._boite(teintes[(k * 3) % 4], Vector3(0.185, _hasard.randf_range(0.76, 0.82), 0.03), t * _a._ici(Vector3(-1.2 + 0.2 * k, 0.51, 0.46), Vector3(0, 0, _hasard.randf_range(-0.012, 0.012))))
	for x in [-1.24, 1.24]:
		_a._tube(teintes[3], t * Vector3(x, 0, 0.52), t * Vector3(x, 2.12, 0.52), 0.05, 0.042, 8)
		_a._tube(teintes[3], t * Vector3(x, 0, -0.52), t * Vector3(x, 2.5, -0.52), 0.05, 0.042, 8)
		_a._tube(teintes[1], t * Vector3(x, 2.5, -0.62), t * Vector3(x, 2.06, 0.66), 0.03, 0.03, 6)
		_enrouler(t * Vector3(x, 2.05, 0.52), 0.048, 3)
	_a._tube(teintes[1], t * Vector3(-1.35, 2.0, 0.52), t * Vector3(1.35, 2.0, 0.52), 0.026, 0.026, 6)
	var genres := [["dome", "rouille", 0.042, 0.09], ["coupe", "ivoire", 0.04, 0.075], ["parasol", "violet", 0.04, 0.08], ["dome", "ivoire", 0.045, 0.085]]
	for k in 4:
		var c := t * _a._ici(Vector3(-0.93 + 0.62 * k, 0.99, 0.1), Vector3(0.22, 0, 0))
		var bois := _bois(1.15)
		_a._boite(bois, Vector3(0.54, 0.02, 0.44), c)
		for s in [-1.0, 1.0]:
			_a._boite(bois, Vector3(0.56, 0.1, 0.018), c * _a._ici(Vector3(0, 0.045, s * 0.22)))
			_a._boite(bois, Vector3(0.018, 0.1, 0.44), c * _a._ici(Vector3(s * 0.27, 0.045, 0)))
		var g: Array = genres[k]
		var places := []
		for i in 58:
			var p := Vector3(_hasard.randf_range(-0.22, 0.22), 0.03 + 0.07 * (i / 58.0), _hasard.randf_range(-0.17, 0.17))
			places.append(c * _a._ici(p, Vector3(_hasard.randfn(0, 0.8), _hasard.randf() * TAU, _hasard.randfn(0, 0.8))))
		Nature.semer(self, Champignon.maillage(g[3], g[2], g[0], g[1], 60 + k, true, false), places, 26.0)
	# Tresses de champignons secs pendues à la barre.
	for k in 5:
		var haut := t * Vector3(-1.0 + 0.5 * k, 2.0, 0.52)
		var n := 5 + k % 3
		_a._cordage(haut, haut - Vector3.UP * 0.1 * (n + 0.5), 0.005)
		var places := []
		for i in n * 3:
			places.append(Transform3D(Basis.from_euler(Vector3(PI / 2.0 + _hasard.randfn(0, 0.3), _hasard.randf() * TAU, 0)), haut - Vector3.UP * (0.1 + 0.033 * i)))
		Nature.semer(self, Champignon.maillage(0.07, 0.036, "dome", "ivoire" if k % 2 else "rouille", 70, true, false), places, 24.0)
	_poser("wicker_basket_02", 0, t * Vector3(1.55, 0, 0.75), 20.0, 1.0)


func _auvent() -> void:
	var toile := MeshInstance3D.new()
	toile.set_script(Auvent)
	toile.taille = Vector2(2.9, 1.5)
	toile.couleur_1 = Color(0.3, 0.12, 0.09)
	toile.couleur_2 = Color(0.62, 0.55, 0.42)
	toile.rayures = 6
	toile.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(ETAL[2])), Vector3(ETAL[0], 0, ETAL[1])) * Transform3D(Basis(Vector3.RIGHT, 0.332), Vector3(0, 2.32, 0.02))
	add_child(toile)


## Deux claies où sèche la récolte, près de la maison de l'est.
func _claies() -> void:
	var bois := _bois(1.0)
	for k in 2:
		var t := _a._ici(Vector3(7.0, 0, 0.0 + 1.6 * k), Vector3(0, -0.35 + 0.2 * k, 0))
		for s in [-1.0, 1.0]:
			for z in [-0.35, 0.35]:
				_a._tube(bois, t * Vector3(s * 0.6, 0, z), t * Vector3(s * 0.58, 1.05, z * 0.9), 0.026, 0.022, 6)
		for y in [0.5, 0.98]:
			for s in [-1.0, 1.0]:
				_a._tube(bois, t * Vector3(-0.68, y, s * 0.33), t * Vector3(0.68, y, s * 0.33), 0.02, 0.02, 6)
			for i in 17:
				_a._tube(bois, t * Vector3(-0.6 + 0.075 * i, y + 0.02, -0.4), t * Vector3(-0.6 + 0.075 * i, y + 0.02, 0.4), 0.008, 0.008, 4)
			var places := []
			for i in 44:
				places.append(t * _a._ici(Vector3(_hasard.randf_range(-0.56, 0.56), y + 0.045, _hasard.randf_range(-0.32, 0.32)), Vector3(PI / 2.0 + _hasard.randfn(0, 0.25), _hasard.randf() * TAU, 0)))
			Nature.semer(self, Champignon.maillage(0.09, 0.045, "dome" if y > 0.6 else "parasol", ["rouille", "ivoire"][(k + int(y * 2.0)) % 2], 75 + k, true, false), places, 24.0)
	for k in 2:
		_bloc(Vector3(7.0, 0.5, 1.6 * k), Vector3(1.3, 1.0, 0.8), "Claie", -20.0 + 11.0 * k)


func _poteaux() -> void:
	for l: Vector3 in LANTERNES:
		_poteau(l, 0.0)
