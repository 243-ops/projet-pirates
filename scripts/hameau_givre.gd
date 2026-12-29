extends "res://scripts/hameau_mycelia.gd"
## Le camp de Siv la trappeuse (Dent-de-Givre) : tentes de peaux sur perches, grand feu, bancs, claie à poissons, peau tendue sur son cadre,
## traîneau chargé, bois coupé, mur de neige contre le vent ; trou de pêche sur le lac gelé ; et son navire, pris dans la glace.
## Posé par ile_thematique.gd (+Z regarde le centre de l'île).

const Glaces := preload("res://scripts/glaces.gd")
const Navire := preload("res://scripts/navire.gd")
const FEU := Vector3(0, 0, 1.1)
## Tentes : x, z, orientation de la porte, rayon, hauteur, teinte des peaux.
const TENTES := [[-3.9, -2.9, 48.0, 2.1, 3.5, Color(0.36, 0.25, 0.155)], [3.7, -3.2, -44.0, 1.75, 3.0, Color(0.42, 0.33, 0.23)]]
const LAMPES := [Vector3(3.6, 4.6, -1.0), Vector3(-4.9, 4.2, 1.0)]
const CLAIE := Vector3(5.3, 0, 1.0)
const CADRE := Vector3(-5.9, 0, 0.6)
const TRAINEAU := Transform3D(Basis(Vector3(0.82, 0, 0.57), Vector3.UP, Vector3(-0.57, 0, 0.82)), Vector3(-3.2, 0, 5.2))
const BOIS := Vector3(0.1, 0, -4.9)
const SIEGES := [[-2.3, 1.7, 0.95, 80.0, 0.22], [2.5, 2.0, 0.9, 104.0, 0.2], [0.2, 3.7, 1.0, 5.0, 0.22]]
const OBJETS_CAMP := [
	["wooden_barrels_01", 0, 1.9, -5.0, 0.0, 20.0, 1.0], ["wooden_crate_01", 0, -1.6, -4.7, 0.0, 14.0, 1.0], ["wooden_bucket_01", 0, 4.3, 2.4, 0.0, 40.0, 1.0],
	["wicker_basket_02", 0, 5.9, 2.5, 0.0, 75.0, 1.1], ["wooden_stool_01", 0, -4.7, 1.5, 0.0, 30.0, 1.0], ["brass_pot_01", 0, 0.75, 0.35, 0.0, 10.0, 1.0],
	["wooden_crate_02", 0, 5.8, -1.0, 0.0, 65.0, 1.0],
]
## Trou de pêche et navire, dans le repère de l'île.
const TROU := Vector3(-21.4, 0.725, 10.2)
const NAVIRE := Vector3(5.6, 0.75, -33.6)
const CAP_NAVIRE := 63.0


func _ready() -> void:
	_hasard.seed = 477
	_accrocher(LAMPES, 0.0)
	_garnir(OBJETS_CAMP, 0.0)
	for t: Array in TENTES:
		var r: float = t[3]
		for k in 7:
			var a := deg_to_rad(t[2]) + TAU * (k + 1.0) / 8.0
			_bloc(Vector3(t[0] + sin(a) * r * 0.86, 0.8, t[1] + cos(a) * r * 0.86), Vector3(r * 0.72, 1.6, 0.14), "Tente", rad_to_deg(a))
	_bloc(CLAIE + Vector3.UP * 0.9, Vector3(0.3, 1.8, 2.6), "Claie")
	_bloc(CADRE + Vector3.UP * 0.9, Vector3(0.25, 1.8, 1.6), "Cadre", 20.0)
	_bloc(TRAINEAU * Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 2.6), "Traineau", rad_to_deg(TRAINEAU.basis.get_euler().y))
	_bloc(BOIS + Vector3.UP * 0.5, Vector3(2.2, 1.0, 0.9), "Bois")
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	_dessiner(_perches_tentes, 130.0)
	for t: Array in TENTES:
		_peaux(t)
	_dessiner(_foyer_commun, 80.0)
	_dessiner(_claie_a_poissons, 80.0)
	_dessiner(_cadre_a_peau, 80.0)
	_dessiner(_traineau, 80.0)
	_dessiner(_reserve, 90.0)
	_dessiner(_rempart, 130.0)
	_dessiner(_lampes, 90.0)
	_tendre_peau()
	# La neige s'est posée sur tout ce qui reste dehors, sauf autour du feu.
	for c in get_children():
		if c is MeshInstance3D and c.name != "Foyer Commun" and c.name != "Rempart":
			c.material_overlay = Glaces.neige(0.36 if c.name.begins_with("Peaux") else 0.3, 0.01)
	_ardeur = 2.8
	_flammes(FEU, 0.95)
	var ile := transform.affine_inverse()
	_dessiner(_trou_de_peche, 80.0, ile * Transform3D(Basis.IDENTITY, TROU))
	_navire_pris(ile)


func _lampes() -> void:
	for l: Vector3 in LAMPES:
		_poteau(l, 0.0)


func _corde(a: Vector3, b: Vector3, r: float, mou := 0.0) -> void:
	var chanvre := Atelier._unie(Color(0.5, 0.39, 0.24), 0.95, 0.0)
	for i in 6:
		var u := i / 6.0
		var v := (i + 1) / 6.0
		_a._tube(chanvre, a.lerp(b, u) + Vector3.DOWN * mou * sin(PI * u), a.lerp(b, v) + Vector3.DOWN * mou * sin(PI * v), r, r, 5)


## Perches croisées au sommet, liées, qui dépassent des peaux.
func _perches_tentes() -> void:
	for t: Array in TENTES:
		var c := Vector3(t[0], 0, t[1])
		for k in 11:
			var a := deg_to_rad(t[2]) + TAU * (k + 0.5) / 11.0
			var d := Vector3(sin(a), 0, cos(a))
			var pied: Vector3 = c + d * (t[3] - 0.05) - Vector3.UP * 0.1
			var croix: Vector3 = c + Vector3.UP * t[4] + d * 0.05
			_a._tube(_bois(0.95), pied, pied.lerp(croix, 1.0 + _hasard.randf_range(0.14, 0.28)), 0.042, 0.022, 7)
		_enrouler(c + Vector3.UP * (t[4] - 0.03), 0.13, 4)
		# Pierres qui tiennent le bas des peaux.
		for k in 12:
			var a := deg_to_rad(t[2]) + TAU * (k + 1.2) / 13.4
			Nature.poser(self, "rock_moss_set_02", c + Vector3(sin(a), 0, cos(a)) * (t[3] + 0.16) - Vector3.UP * 0.05, _hasard.randf() * 360.0, _hasard.randf_range(0.14, 0.24), k)


## Cône de peaux cousues, ouvert devant, un pan de porte rabattu.
func _peaux(t: Array) -> void:
	var c := Vector3(t[0], 0, t[1])
	var r: float = t[3]
	var h: float = t[4]
	var nuages := FastNoiseLite.new()
	nuages.frequency = 0.9
	var forme := func(u: float, v: float) -> Vector3:
		# v : du haut vers le bas. L'ouverture s'élargit vers le sol.
		var fente := 0.34 * smoothstep(0.35, 1.0, v)
		var a := deg_to_rad(t[2]) + fente + u * (TAU - fente * 2.0) + 0.06 * (1.0 - v)
		var ray := lerpf(0.11, r + 0.06, v)
		# Les peaux creusent entre les perches.
		var creux := (0.5 - 0.5 * cos((u * 11.0 + 0.5) * TAU)) * 0.1 * v * r * 0.5
		ray -= creux - nuages.get_noise_2d(u * 14.0, v * 3.0) * 0.07 * v
		return c + Vector3(sin(a) * ray, h * (1.0 - v) + 0.02 + 0.05 * sin(u * 40.0) * v * v, cos(a) * ray)
	var bord := func(u: float, v: float) -> Vector2:
		return Vector2(minf(minf(u, 1.0 - u) * TAU * r * v, (1.0 - v) * h) + 0.02, 0.03 * sin(u * 11.0 * PI) * sin(v * PI))
	var vue := _tendre(TAU * r, h, 110, 26, forme, bord, _voile(t[5]))
	vue.name = "Peaux"
	var pan := func(u: float, v: float) -> Vector3:
		var a := deg_to_rad(t[2]) - 0.34 - u * 0.36
		var ray := lerpf(0.11, r + 0.12, lerpf(0.42, 0.98, v)) + 0.05 + 0.05 * sin(u * PI)
		return c + Vector3(sin(a) * ray, h * (1.0 - lerpf(0.42, 0.98, v)) + 0.04, cos(a) * ray)
	var porte := _tendre(0.8, 1.7, 10, 14, pan, func(u: float, _v: float) -> Vector2: return Vector2(minf(u, 1.0 - u) + 0.03, 0.02), _voile(t[5] * 0.7))
	porte.name = "Peaux"


func _foyer_commun() -> void:
	_braises(FEU, 1.0)
	for b: Array in SIEGES:
		var d := Vector3(sin(deg_to_rad(b[3])), 0, cos(deg_to_rad(b[3])))
		var axe := Vector3(d.z, 0, -d.x) if absf(b[0]) < 1.0 else Vector3(0.18 * signf(b[0]), 0, 1).normalized()
		if absf(b[0]) < 1.0:
			axe = Vector3(1, 0, 0.06)
		var p := Vector3(b[0], b[4] * 0.8, b[1])
		_rondin(p - axe * b[2], p + axe * b[2], b[4])


## Deux chevalets, trois barres, des morues qui gèlent en séchant.
func _claie_a_poissons() -> void:
	for s in [-1.25, 1.25]:
		for c in [-1.0, 1.0]:
			_a._tube(_bois(0.95), CLAIE + Vector3(c * 0.55, -0.1, s), CLAIE + Vector3(-c * 0.1, 2.05, s), 0.045, 0.034, 7)
		_enrouler(CLAIE + Vector3(0, 1.8, s), 0.09, 3)
	for b in [[0.0, 1.88], [-0.3, 1.18], [0.3, 1.18]]:
		_a._tube(_bois(1.1), CLAIE + Vector3(b[0], b[1], -1.45), CLAIE + Vector3(b[0], b[1], 1.45), 0.028, 0.024, 7)
		for i in 9:
			if _hasard.randf() < 0.16:
				continue
			var p := CLAIE + Vector3(b[0], b[1], -1.1 + i * 0.275 + _hasard.randfn(0, 0.02))
			_corde(p, p + Vector3.DOWN * 0.07, 0.004)
			_morue(Transform3D(Basis(Vector3.UP, _hasard.randf_range(-0.4, 0.4)) * Basis(Vector3.RIGHT, PI), p + Vector3.DOWN * 0.05).scaled_local(Vector3.ONE * _hasard.randf_range(1.3, 1.8)))


func _morue(t: Transform3D) -> void:
	var ecaille := Atelier._unie(Color(0.4, 0.37, 0.31), 0.5, 0.2)
	var plat := t * Transform3D(Basis.from_scale(Vector3(0.38, 1, 1)), Vector3.ZERO)
	_a._tour(ecaille, [Vector2(0, 0), Vector2(0.02, 0.012), Vector2(0.036, 0.06), Vector2(0.04, 0.11), Vector2(0.026, 0.18), Vector2(0.01, 0.23), Vector2(0.008, 0.24)], plat, 9)
	for s in [-1.0, 1.0]:
		_a._quad(ecaille, [plat * Vector3(0, 0.23, 0), plat * Vector3(0, 0.245, 0), plat * Vector3(0, 0.3, 0.05), plat * Vector3(0, 0.3, -0.05)], t.basis.x * s)


func _cadre_a_peau() -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(110.0)) * Basis(Vector3.RIGHT, -0.16), CADRE)
	for s in [-1.0, 1.0]:
		_a._tube(_bois(1.0), t * Vector3(s * 0.85, -0.1, 0), t * Vector3(s * 0.8, 2.1, 0), 0.04, 0.032, 7)
	for y in [0.32, 1.95]:
		_a._tube(_bois(1.0), t * Vector3(-1.0, y, 0.03), t * Vector3(1.0, y + 0.03, 0.03), 0.034, 0.03, 7)
	_a._tube(_bois(0.9), CADRE + t.basis.z * -1.1 - Vector3.UP * 0.1, t * Vector3(0, 1.9, 0), 0.036, 0.03, 7)
	# Lacets qui tirent la peau vers le cadre.
	for i in 22:
		var a := TAU * i / 22.0
		var p := _contour(a)
		var q := Vector2(clampf(p.x * 2.2, -0.82, 0.82), clampf(1.13 + (p.y - 1.13) * 2.0, 0.34, 1.94))
		_corde(t * Vector3(p.x * 0.97, p.y, 0.02), t * Vector3(q.x, q.y, 0.03), 0.004)


func _contour(a: float) -> Vector2:
	# Une peau de bête étalée : quatre pattes, le cou et la queue.
	var r := 0.46 + 0.17 * pow(absf(sin(a * 2.0)), 3.0) + 0.1 * pow(maxf(sin(a), 0.0), 9.0) + 0.09 * pow(maxf(-sin(a), 0.0), 14.0)
	return Vector2(cos(a) * r * 0.95, 1.13 + sin(a) * r * 1.12)


func _tendre_peau() -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(110.0)) * Basis(Vector3.RIGHT, -0.16), CADRE)
	var forme := func(u: float, v: float) -> Vector3:
		var p := _contour(u * TAU)
		return t * Vector3(p.x * v, 1.13 + (p.y - 1.13) * v, 0.02 + 0.05 * (1.0 - v * v))
	_tendre(2.6, 0.55, 66, 8, forme, func(_u: float, v: float) -> Vector2: return Vector2((1.0 - v) * 0.5 + 0.03, 0.01), _voile(Color(0.5, 0.36, 0.23), 0.0))


## Traîneau de bois courbé, chargé de sacs et de peaux roulées.
func _traineau() -> void:
	var t := TRAINEAU
	for s in [-1.0, 1.0]:
		var x: float = s * 0.36
		var profil := [Vector3(x, 0.05, -1.3), Vector3(x, 0.03, 0.8), Vector3(x, 0.08, 1.15), Vector3(x, 0.22, 1.4), Vector3(x, 0.45, 1.5), Vector3(x, 0.62, 1.42)]
		for i in profil.size() - 1:
			_a._tube(_bois(1.15), t * profil[i], t * profil[i + 1], 0.035, 0.035, 7)
		for z in [-1.1, -0.35, 0.4, 1.0]:
			_a._tube(_bois(1.0), t * Vector3(x, 0.05, z), t * Vector3(x * 0.92, 0.36, z), 0.024, 0.022, 6)
		_a._tube(_bois(1.1), t * Vector3(x * 0.92, 0.36, -1.35), t * Vector3(x * 0.92, 0.38, 1.35), 0.026, 0.024, 7)
		_a._tube(_bois(1.0), t * Vector3(x * 0.92, 0.3, -1.25), t * Vector3(x * 0.92, 1.1, -1.5), 0.026, 0.022, 7)
	_a._tube(_bois(1.0), t * Vector3(-0.4, 1.08, -1.5), t * Vector3(0.4, 1.08, -1.5), 0.026, 0.026, 7)
	_a._tube(_bois(1.0), t * Vector3(-0.36, 0.6, 1.42), t * Vector3(0.36, 0.6, 1.42), 0.026, 0.026, 7)
	for i in 9:
		var z := -1.15 + i * 0.28
		_a._tube(_bois(1.2), t * Vector3(-0.36, 0.385, z), t * Vector3(0.36, 0.385, z), 0.03, 0.03, 6)
	for i in 3:
		_sac(_toile(Color(0.42, 0.34, 0.23)), t * Transform3D(Basis(Vector3.UP, 0.15 * i - 0.1), Vector3(0, 0.56, -0.75 + i * 0.5)))
	for i in 2:
		_a._tube(_toile(Color(0.3, 0.21, 0.14)), t * Vector3(-0.38, 0.84, -0.55 + i * 0.42), t * Vector3(0.38, 0.84, -0.5 + i * 0.42), 0.13, 0.13, 12)
	for z in [-0.6, 0.0, 0.45]:
		var y := 0.98 if z < 0.2 else 0.76
		_corde(t * Vector3(-0.35, 0.4, z), t * Vector3(-0.2, y, z), 0.01)
		_corde(t * Vector3(-0.2, y, z), t * Vector3(0.2, y, z), 0.01)
		_corde(t * Vector3(0.2, y, z), t * Vector3(0.35, 0.4, z), 0.01)
	_corde(t * Vector3(0, 0.6, 1.44), t * Vector3(0.5, 0.03, 2.5), 0.012, 0.12)


## Bois coupé en pile, hache et billot.
func _reserve() -> void:
	for rang in 5:
		for i in 8 - rang:
			var p := BOIS + Vector3((i - (7 - rang) / 2.0) * 0.25 + _hasard.randfn(0, 0.01), 0.12 + rang * 0.21, _hasard.randfn(0, 0.04))
			_rondin(p - Vector3(0, 0, 0.42), p + Vector3(0, 0, 0.42), _hasard.randf_range(0.1, 0.128))


## Mur de blocs de neige taillés, en arc derrière les tentes.
func _rempart() -> void:
	var m := Glaces.neige_tassee()
	for rang in 3:
		for i in 17:
			var a := PI + deg_to_rad(-74.0 + (i + 0.5 * (rang % 2)) * 9.2)
			if absf(i - 8.0) > 8.6 - rang * 1.6 or (rang == 2 and _hasard.randf() < 0.3):
				continue
			var p := Vector3(sin(a) * 7.0, rang * 0.4 - 0.12, cos(a) * 7.0 + 0.2)
			Glaces._tailler(_a, _hasard, Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1.0, 1.0, 0.52)), p), 0.62, 0.46, 0.05, m)
	for i in 9:
		var a := PI + deg_to_rad(-66.0 + i * 16.5)
		if not has_node("Rempart%d" % i):
			_bloc(Vector3(sin(a) * 7.0, 0.5, cos(a) * 7.0 + 0.2), Vector3(2.0, 1.2, 0.55), "Rempart%d" % i, rad_to_deg(a))


## Trou de pêche dans la glace du lac : eau noire, éclats, ligne sur une fourche, prises du jour.
func _trou_de_peche() -> void:
	var glace := Glaces.matiere(0.0, 0.0)
	var noir := Atelier._unie(Color(0.008, 0.016, 0.022), 0.04, 0.0)
	_a._tour(noir, [Vector2(0.36, 0.012), Vector2(0, 0.012)], Transform3D.IDENTITY, 18)
	for i in 34:
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(0.36, 0.5) if i < 20 else _hasard.randf_range(0.5, 1.1)
		var l := _hasard.randf_range(0.05, 0.13)
		Glaces._tailler(_a, _hasard, Transform3D(Basis.from_euler(Vector3(_hasard.randfn(0, 0.4), a, _hasard.randfn(0, 0.4))), Vector3(cos(a) * r, -0.02, sin(a) * r)), l, l * 0.9, 0.02, glace)
	for s in [-1.0, 1.0]:
		_a._tube(_bois(1.0), Vector3(s * 0.22, 0, 0.62), Vector3(0, 0.55, 0.5), 0.016, 0.012, 6)
	_a._tube(_bois(1.1), Vector3(0, 0.02, 1.3), Vector3(0, 0.78, 0.12), 0.016, 0.008, 6)
	_corde(Vector3(0, 0.78, 0.12), Vector3(0, 0.02, 0.02), 0.0025)
	for i in 4:
		_morue(Transform3D(Basis(Vector3.UP, 0.5 + i * 0.35) * Basis(Vector3.FORWARD, PI / 2.0), Vector3(-0.85 - i * 0.12, 0.05, 0.4 + i * 0.13)).scaled_local(Vector3.ONE * 1.5))
	Nature.poser(self, "wooden_stool_01", _ou * Vector3(0.12, 0, 1.75), 20.0)
	Nature.poser(self, "wooden_bucket_01", _ou * Vector3(0.95, 0, 0.75), 80.0)


## Le navire de Siv, soulevé et couché par la banquise.
func _navire_pris(ile: Transform3D) -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(CAP_NAVIRE)) * Basis(Vector3.BACK, deg_to_rad(-21.0)) * Basis(Vector3.RIGHT, deg_to_rad(4.0)), NAVIRE)
	var n: Node3D = Navire.construire("captif")
	n.name = "NavireDeSiv"
	n.transform = ile * t
	add_child(n)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = Glaces.neige(0.45, 0.02)
	var infos: Dictionary = Navire.TYPES["captif"]
	var corps := StaticBody3D.new()
	corps.name = "CoquePrise"
	corps.add_to_group("modele_solide")
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	forme.shape.size = Vector3(infos["B"] * 1.7, infos["H"] * 2.2, infos["L"] * 0.92)
	corps.add_child(forme)
	n.add_child(corps)
	_dessiner(_glaces_du_navire, 200.0, ile)


## Dalles redressées contre la coque, glaçons sous les plats-bords.
func _glaces_du_navire() -> void:
	var m := Glaces.matiere()
	var cap := Basis(Vector3.UP, deg_to_rad(CAP_NAVIRE))
	for i in 34:
		var s := -1.0 if i % 2 else 1.0
		var long := _hasard.randf_range(-6.6, 6.6)
		var large := s * (2.0 * sqrt(maxf(1.0 - pow(long / 7.2, 2.0), 0.05)) + _hasard.randf_range(0.2, 1.3))
		var p := NAVIRE + cap * Vector3(large, 0, long)
		p.y = _hasard.randf_range(-0.35, 0.1)
		var penche := cap * Basis(Vector3.BACK, -s * _hasard.randf_range(0.15, 0.85)) * Basis(Vector3.UP, _hasard.randf() * TAU)
		Glaces._tailler(_a, _hasard, Transform3D(penche, p), _hasard.randf_range(0.6, 1.4), _hasard.randf_range(0.35, 0.7), 0.05, m)
