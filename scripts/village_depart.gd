extends "res://scripts/decor_quais.gd"
## Village, rue commerçante et parvis du palais de l'Île du Départ : places pavées et bordées, puits, chemins dallés et leurs
## pierres de bordure, étals, potager, linge, bois de chauffe, jardinières, bannières. Origine = centre de l'île.
## Les chemins suivent le plan du sol (assets/textures/depart_sol.png) : le redessiner déplace dalles et bordures.

const Depart := preload("res://scripts/decor_depart.gd")
const Auvent := preload("res://scripts/auvent.gd")

const SOL := 1.0
const PLACE := Vector3(-36, SOL, 0)
const RAYON := 7.0
const RUE := Vector3(-19, SOL, 30)
const PALAIS := Vector3(-28, SOL, -38)
const LANTERNES := [Vector3(-36.4, 15.4, -1), Vector3(-30.6, 6.2, -1), Vector3(-42.4, -4.6, 1), Vector3(-30.2, -6.4, -1), Vector3(-31.6, -27.6, 1), Vector3(-24.4, -27.6, -1)]
## Chemins bordés de pierres : étapes (x, z), comme dans outils/masque_depart.py.
const CHEMINS := [[Vector2(-37, 30), Vector2(-40, 22), Vector2(-38, 14), Vector2(-36, 6)], [Vector2(-36.5, -5), Vector2(-38, -10), Vector2(-38.3, -16), Vector2(-33.5, -23), Vector2(-28.5, -28.5)],
	[Vector2(0, 50), Vector2(0, 48), Vector2(-3, 41), Vector2(-4, 33)]]
## Zones dallées : x et z du coin, largeur, profondeur ; part de dalles.
const DALLAGES := [[Rect2(-44, 6, 11, 21), 0.9], [Rect2(-42, -29, 17, 23), 0.9], [Rect2(-35, -32.4, 14, 8), 1.0], [Rect2(-7, 33, 9, 14), 0.7]]
## Marchandises : modèle, variante, x, z, hauteur, tour, taille.
const OBJETS := [
	# Derrière l'étal de Margot
	["wooden_crate_02", 0, -27.6, 7.6, 0.0, 48.0, 1.2], ["wooden_crate_01", 0, -27.5, 7.7, 0.55, 30.0, 1.2], ["wooden_barrels_01", 0, -28.3, 9.3, 0.0, 20.0, 1.0],
	["wicker_basket_01", 0, -28.4, 8.5, 0.0, 70.0, 1.6],
	# Maisons du village
	["wine_barrel_01", 0, -40.6, -9.6, 0.0, 15.0, 1.05], ["wooden_bucket_01", 0, -40.3, -8.8, 0.0, 80.0, 0.8],
	["wooden_barrels_01", 1, -45.4, 5.0, 0.0, 60.0, 1.0], ["wicker_basket_01", 0, -45.3, 4.2, 0.0, 15.0, 1.7],
	["wooden_crate_01", 0, -39.6, 13.4, 0.0, 70.0, 1.3], ["wooden_bucket_01", 0, -34.5, 0.9, 0.0, 0.0, 0.8],
	["wooden_barrels_01", 0, -27.2, -11.4, 0.0, 0.0, 1.0],
	# Rue commerçante
	["wine_barrel_01", 0, -33.6, 32.75, 0.0, 10.0, 1.1], ["wine_barrel_01", 0, -34.5, 32.7, 0.0, 100.0, 1.1], ["wine_barrel_01", 0, -26.2, 32.75, 0.0, 200.0, 1.1],
	["wooden_crate_02", 0, -10.2, 33.0, 0.0, 88.0, 1.2], ["wooden_barrels_01", 0, -9.1, 32.95, 0.0, 30.0, 1.05], ["wooden_bucket_01", 0, -16.6, 33.0, 0.0, 30.0, 0.85],
	["wooden_crate_01", 0, -15.9, 33.05, 0.0, 4.0, 1.3], ["wicker_basket_01", 0, -15.9, 33.05, 0.44, 40.0, 1.5],
	["wooden_crate_02", 0, -0.2, 33.0, 0.0, 85.0, 1.2], ["wooden_barrels_01", 1, 0.9, 33.0, 0.0, 85.0, 1.0],
	["wooden_crate_01", 0, -30.7, 25.1, 0.0, 96.0, 1.3], ["wicker_basket_01", 0, -26.6, 25.2, 0.0, 15.0, 1.7], ["wicker_basket_01", 0, -25.9, 25.0, 0.0, 80.0, 1.7],
	["wooden_barrels_01", 0, -16.7, 25.0, 0.0, 130.0, 1.0], ["wooden_bucket_01", 0, -12.6, 25.1, 0.0, 30.0, 0.85],
]
const FLEURS := ["flower_gazania", "flower_empodium", "celandine_01", "periwinkle_plant"]

var _plan: Image
var _semis := {}  # maille → [transforms]


func _ready() -> void:
	_hasard.seed = 137
	_accrocher(LANTERNES, SOL)
	for i in 2:
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	_plan = Depart.image()
	_dessiner(_place, 0.0)
	_dessiner(_puits, 0.0)
	_dessiner(_rue, 0.0)
	_dessiner(_poteaux, 0.0)
	_dessiner(_etal_margot, 80.0)
	_dessiner(_etal_ophelie, 80.0)
	_dessiner(_maisons, 80.0)
	_dessiner(_potager, 70.0)
	_dessiner(_linge, 80.0)
	_dessiner(_parvis, 0.0)
	_pots()
	_dallages()
	_bordures()
	_muret(Vector2(-42.7, 17.2), Vector2(-43.0, 23.6))
	_muret(Vector2(-35.3, -17.3), Vector2(-31.3, -22.4))
	for maille: Mesh in _semis:
		Nature.semer(self, maille, _semis[maille], 60.0, false)
	_semis.clear()
	_garnir(OBJETS, SOL)


func _noeud(chemin: String) -> Node3D:
	return get_parent().get_parent().get_node_or_null(chemin) as Node3D


func _cacher(chemin: String) -> void:
	var n := _noeud(chemin)
	if n:
		n.hide()


## Hauteur du sol naturel, ou -1 (toit, ponton, eau).
func _hauteur(x: float, z: float) -> float:
	var requete := PhysicsRayQueryParameters3D.create(Vector3(x, 30, z), Vector3(x, 0.2, z))
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	if touche.is_empty() or not String(touche.collider.name).get_slice("@", 0) in ["Plage", "Colline"]:
		return -1.0
	return touche.position.y


func _semer_piece(maille: Mesh, t: Transform3D) -> void:
	if not _semis.has(maille):
		_semis[maille] = []
	_semis[maille].append(t)


func _solide(t: Transform3D, taille: Vector3, nom := "Bois") -> void:
	_bloc(t.origin, taille, nom, rad_to_deg(t.basis.get_euler().y))


# --- Pierres ----------------------------------------------------------------------

func _maille(partie: Callable) -> Mesh:
	_a = Atelier.new()
	partie.call()
	return _a._fondre()


## Dalle plate au contour irrégulier, aux bords usés (rayon ≈ 1, dessus à y = 0).
func _plaque(m: Material) -> void:
	var n := _hasard.randi_range(6, 8)
	var tour: Array[Vector3] = []
	for k in n:
		var a := TAU * (k + _hasard.randf_range(-0.24, 0.24)) / n
		tour.append(Vector3(cos(a), 0, sin(a)) * _hasard.randf_range(0.88, 1.12))
	for k in n:
		var p := tour[k]
		var q := tour[(k + 1) % n]
		var dehors := p + q
		_a._quad(m, [Vector3.ZERO, p * 0.45, (p + q) * 0.225, q * 0.45], Vector3.UP, [], [], true)
		_a._quad(m, [p * 0.45, p * 0.88, q * 0.88, q * 0.45], Vector3.UP, [], [], true)
		_a._quad(m, [p * 0.88, p + Vector3.DOWN * 0.07, q + Vector3.DOWN * 0.07, q * 0.88], dehors + Vector3.UP * 2.0, [], [], true)
		_a._quad(m, [p + Vector3.DOWN * 0.07, p + Vector3.DOWN * 0.4, q + Vector3.DOWN * 0.4, q + Vector3.DOWN * 0.07], dehors)


## Pierre des champs (demi-côté ≈ 1) : un bloc aux faces de travers, coins et arêtes cassés.
func _moellon(m: Material) -> void:
	var nu := 16
	var nv := 8
	var coupes: Array[Vector4] = []
	for n: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var v := (n + Vector3(_hasard.randf_range(-0.16, 0.16), _hasard.randf_range(-0.1, 0.1), _hasard.randf_range(-0.16, 0.16))).normalized()
		coupes.append(Vector4(v.x, v.y, v.z, _hasard.randf_range(0.9, 1.02)))
	for k in 12:
		var v := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1) * Vector3(_hasard.randf_range(0.3, 1.0), _hasard.randf_range(0.3, 1.0), _hasard.randf_range(0.3, 1.0))
		v = v.normalized()
		coupes.append(Vector4(v.x, v.y, v.z, _hasard.randf_range(1.08, 1.3)))
	var point := func(i: int, j: int) -> Vector3:
		var a := TAU * i / nu
		var h := PI * j / nv - PI / 2.0
		var d := Vector3(cos(a) * cos(h), sin(h), sin(a) * cos(h))
		var r := 2.0
		for c in coupes:
			var face := d.dot(Vector3(c.x, c.y, c.z))
			if face > 0.05:
				r = minf(r, c.w / face)
		return d * r
	for i in nu:
		for j in nv:
			var p := [point.call(i, j), point.call(i + 1, j), point.call(i + 1, j + 1), point.call(i, j + 1)]
			_a._quad(m, p, p[0] + p[2], [], [], true)


func _plaques() -> Array[Mesh]:
	var liste: Array[Mesh] = []
	for c in [0.9, 1.0, 1.12]:
		var d := _pierre("roche", Color(1.55, 1.42, 1.22) * c, 0.55, 0.0, 0.8)
		for k in 3:
			liste.append(_maille(_plaque.bind(d)))
	return liste


func _moellons() -> Array[Mesh]:
	var liste: Array[Mesh] = []
	for c in [Vector3(1.35, 1.3, 1.2), Vector3(1.1, 1.08, 1.04)]:
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/moellon.gdshader")
		m.set_shader_parameter("couleur", load(TEXTURES + "roche_couleur.jpg"))
		m.set_shader_parameter("teinte", c)
		for k in 5:
			liste.append(_maille(_moellon.bind(m)))
	return liste


func _pave(x: float, z: float) -> bool:
	return Vector2(x - PLACE.x, z - PLACE.z).length() < RAYON + 0.75 or (absf(x - RUE.x) < 19.6 and absf(z - RUE.z) < 3.6) or (absf(x + 24.0) < 5.5 and absf(z - 28.0) < 5.5)


## Dalles posées dans la terre des chemins, serrées au milieu, plus rares sur les bords.
func _dallages() -> void:
	var formes := _plaques()
	var pas := 0.56
	var vues := {}
	for zone in DALLAGES:
		var r: Rect2 = zone[0]
		for i in range(floori(r.position.x / pas), ceili(r.end.x / pas)):
			for j in range(floori(r.position.y / pas), ceili(r.end.y / pas)):
				if vues.has(Vector2i(i, j)):
					continue
				var x := (i + 0.5 * (j % 2) + _hasard.randf_range(-0.13, 0.13)) * pas
				var z := (j + _hasard.randf_range(-0.13, 0.13)) * pas
				var usure := Depart.plan(_plan, x, z).r
				var seuil := _hasard.randf_range(0.5, 0.95)
				var seuil_porte := absf(x - PALAIS.x) < 2.6 and z < -29.0
				if (usure < seuil and not seuil_porte) or _hasard.randf() > zone[1] or _pave(x, z):
					continue
				vues[Vector2i(i, j)] = true
				var y := _hauteur(x, z)
				if y < 0.5:
					continue
				var taille := _hasard.randf_range(0.25, 0.32)
				var t := Transform3D(Basis.from_euler(Vector3(_hasard.randf_range(-0.03, 0.03), _hasard.randf() * TAU, _hasard.randf_range(-0.03, 0.03))), Vector3(x, y + _hasard.randf_range(0.015, 0.035), z))
				_semer_piece(formes[_hasard.randi() % formes.size()], t.scaled_local(Vector3(taille, 0.22, taille * _hasard.randf_range(0.82, 1.05))))


## Pierres de bordure : on part du milieu du chemin et on s'arrête où l'herbe commence.
func _bordures() -> void:
	var formes := _moellons()
	var posees: Array[Vector2] = []
	for etapes: Array in CHEMINS:
		var courbe := Curve2D.new()
		for k in etapes.size():
			var avant: Vector2 = etapes[maxi(k - 1, 0)]
			var apres: Vector2 = etapes[mini(k + 1, etapes.size() - 1)]
			courbe.add_point(etapes[k], (avant - apres) / 6.0, (apres - avant) / 6.0)
		for cote in [-1.0, 1.0]:
			var s := 0.0
			while s < courbe.get_baked_length() - 0.2:
				var taille := _hasard.randf_range(0.13, 0.25)
				s += taille * 1.75
				if _hasard.randf() < 0.07:
					s += _hasard.randf_range(0.3, 1.1)
				var p := courbe.sample_baked(s)
				var sens := (courbe.sample_baked(s + 0.2) - courbe.sample_baked(s - 0.2)).normalized()
				var travers := sens.orthogonal() * float(cote)
				var d := 0.7
				while d < 3.2 and Depart.plan(_plan, p.x + travers.x * d, p.y + travers.y * d).r > 0.42:
					d += 0.1
				if d >= 3.2:
					continue
				var q := p + travers * (d + _hasard.randf_range(-0.04, 0.06))
				if _pave(q.x, q.y) or posees.any(func(v: Vector2) -> bool: return v.distance_to(q) < taille * 1.4):
					continue
				var y := _hauteur(q.x, q.y)
				if y < 0.5:
					continue
				posees.append(q)
				var base := Basis.from_euler(Vector3(_hasard.randf_range(-0.12, 0.12), -sens.angle() + _hasard.randf_range(-0.25, 0.25), _hasard.randf_range(-0.12, 0.12)))
				var haut := taille * _hasard.randf_range(0.5, 0.8)
				_semer_piece(formes[_hasard.randi() % formes.size()], Transform3D(base, Vector3(q.x, y + haut * 0.35, q.y)).scaled_local(Vector3(taille, haut, taille * 0.72)))


## Muret de pierres sèches, d'une épaisseur, trois rangs et quelques pierres tombées.
func _muret(a: Vector2, b: Vector2) -> void:
	var formes := _moellons()
	var sens := (b - a).normalized()
	var long := a.distance_to(b)
	for rang in 4:
		var s := 0.18 * (rang % 2)
		while s < long:
			var l := _hasard.randf_range(0.17, 0.3)
			var p := a + sens * (s + l) + sens.orthogonal() * _hasard.randf_range(-0.04, 0.04)
			s += l * 1.86
			var usee := rang == 3 and _hasard.randf() < 0.35
			var y := _hauteur(p.x, p.y)
			if y < 0.5 or usee:
				continue
			var t := Transform3D(Basis.from_euler(Vector3(_hasard.randf_range(-0.07, 0.07), -sens.angle() + _hasard.randf_range(-0.1, 0.1), _hasard.randf_range(-0.07, 0.07))), Vector3(p.x, y + 0.08 + 0.205 * rang, p.y))
			_semer_piece(formes[_hasard.randi() % formes.size()], t.scaled_local(Vector3(l, 0.118, 0.24 - 0.02 * rang)))
	for k in 5:
		var p := a.lerp(b, _hasard.randf()) + sens.orthogonal() * _hasard.randf_range(0.35, 0.6) * (1.0 if _hasard.randf() < 0.5 else -1.0)
		var y := _hauteur(p.x, p.y)
		if y > 0.5:
			_semer_piece(formes[k], Transform3D(Basis.from_euler(Vector3(0.2, k, 0.1)), Vector3(p.x, y + 0.03, p.y)).scaled_local(Vector3(0.2, 0.12, 0.15)))
	var milieu := (a + b) / 2.0
	_bloc(Vector3(milieu.x, SOL + 0.42, milieu.y), Vector3(long, 0.85, 0.45), "Pierre", rad_to_deg(-sens.angle()))


# --- Place et rue -----------------------------------------------------------------

## Rangée de dalles d'un point à un autre.
func _rangee(dalles: Array[ShaderMaterial], de: Vector3, vers: Vector3, large: float, haut: float) -> void:
	var sens := (vers - de).normalized()
	var s := 0.0
	while s < de.distance_to(vers) - 0.15:
		var l: float = minf(_hasard.randf_range(0.55, 1.05), de.distance_to(vers) - s)
		var p := de + sens * (s + l / 2.0) + Vector3.DOWN * (haut / 2.0 + _hasard.randf_range(0.0, 0.015)) + sens.cross(Vector3.UP) * _hasard.randf_range(-0.02, 0.02)
		_dalle(dalles[_hasard.randi() % 3], Vector3(large, haut, l - 0.02), Transform3D(Basis.looking_at(sens) * Basis.from_euler(Vector3(_hasard.randf_range(-0.008, 0.008), _hasard.randf_range(-0.012, 0.012), 0)), p))
		s += l


## Couronne de dalles autour d'un centre.
func _couronne(dalles: Array[ShaderMaterial], c: Vector3, r: float, large: float, haut: float, nombre: int) -> void:
	for k in nombre:
		var a := TAU * (k + _hasard.randf_range(-0.06, 0.06)) / nombre
		var t := Transform3D(Basis.from_euler(Vector3(0, -a, 0)), c + Vector3(cos(a) * r, -haut / 2.0 + _hasard.randf_range(-0.012, 0.008), sin(a) * r))
		_dalle(dalles[_hasard.randi() % 3], Vector3(large * _hasard.randf_range(0.93, 1.07), haut, TAU * r / nombre * 0.97), t)


func _place() -> void:
	_cacher("Village/Place")
	var dalles := _dalles()
	var paves := _pierre("paves", Color(0.76, 0.71, 0.64), 0.42, 0.75)
	var y := Vector3.UP * 0.035
	for k in 48:
		var a := Vector3(cos(TAU * k / 48.0), 0, sin(TAU * k / 48.0)) * RAYON
		var b := Vector3(cos(TAU * (k + 1) / 48.0), 0, sin(TAU * (k + 1) / 48.0)) * RAYON
		_a._quad(paves, [PLACE + y, PLACE + a * 0.5 + y, PLACE + (a + b) * 0.25 + y, PLACE + b * 0.5 + y], Vector3.UP)
		_a._quad(paves, [PLACE + a * 0.5 + y, PLACE + a + y, PLACE + b + y, PLACE + b * 0.5 + y], Vector3.UP)
	_couronne(dalles, PLACE + Vector3.UP * 0.075, RAYON + 0.12, 0.46, 0.24, 46)
	_couronne(dalles, PLACE + Vector3.UP * 0.055, 4.2, 0.3, 0.1, 36)
	_couronne(dalles, PLACE + Vector3.UP * 0.075, 1.75, 0.62, 0.14, 15)
	# Bancs de pierre tournés vers le puits.
	for angle in [2.5, 4.35, 0.55]:
		var t := Transform3D(Basis.from_euler(Vector3(0, PI / 2.0 - angle, 0)), PLACE + Vector3(cos(angle), 0, sin(angle)) * 5.9)
		_dalle(dalles[0], Vector3(1.75, 0.12, 0.48), t.translated_local(Vector3(0, 0.46, 0)))
		for c in [-0.62, 0.62]:
			_dalle(dalles[1], Vector3(0.22, 0.42, 0.4), t.translated_local(Vector3(c, 0.21, 0)))
		_solide(t.translated_local(Vector3(0, 0.26, 0)), Vector3(1.75, 0.52, 0.48), "Pierre")


## Puits maçonné, coiffé d'un petit toit de bardeaux.
func _puits() -> void:
	_cacher("Village/PuitsModele")
	var dalles := _dalles()
	var c := PLACE + Vector3.UP * 0.05
	for rang in 3:
		for k in 13:
			var a := TAU * (k + 0.5 * (rang % 2) + _hasard.randf_range(-0.05, 0.05)) / 13.0
			var t := Transform3D(Basis.from_euler(Vector3(_hasard.randf_range(-0.02, 0.02), -a, _hasard.randf_range(-0.02, 0.02))), c + Vector3(cos(a), 0, sin(a)) * _hasard.randf_range(0.93, 0.965) + Vector3.UP * (0.14 + 0.265 * rang))
			_dalle(dalles[_hasard.randi() % 3], Vector3(0.3, 0.255, 0.45), t)
	_couronne(dalles, c + Vector3.UP * 0.94, 0.95, 0.44, 0.14, 11)
	var noir := Atelier._unie(Color(0.02, 0.02, 0.02), 1.0, 0.0)
	_a._tour(noir, [Vector2(0.8, 0.1), Vector2(0.8, 0.79)], Transform3D(Basis.IDENTITY, c), 16)
	for k in 16:  # l'intérieur, tourné vers le centre
		var u := Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * 0.79
		var v := Vector3(cos(TAU * (k + 1) / 16.0), 0, sin(TAU * (k + 1) / 16.0)) * 0.79
		_a._quad(dalles[1], [c + u, c + v, c + v + Vector3.UP * 0.8, c + u + Vector3.UP * 0.8], -u)
	_a._tour(Atelier._unie(Color(0.01, 0.05, 0.06), 0.04, 0.0), [Vector2(0.8, 0.3), Vector2(0, 0.3)], Transform3D(Basis.IDENTITY, c), 16)
	var clair := _bois(0.85)
	var fonce := _bois(0.6)
	var fer := Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6)
	for s in [-1.0, 1.0]:
		var pied := c + Vector3(s * 0.98, 0.9, 0)
		_a._poutre(fonce, pied, pied + Vector3.UP * 1.75, 0.15, 0.15)
		for d in [-1.0, 1.0]:
			_a._poutre(fonce, pied + Vector3(0, 1.3, 0), pied + Vector3(0, 1.72, d * 0.42), 0.08, 0.09)
			_a._poutre(clair, pied + Vector3(0, 2.27, 0), pied + Vector3(0, 1.62, d * 0.78), 0.1, 0.1)
		_a._poutre(clair, pied + Vector3(0, 1.75, -0.7), pied + Vector3(0, 1.75, 0.7), 0.1, 0.12)
		_a._poutre(clair, pied + Vector3(0, 1.75, 0), pied + Vector3(0, 2.25, 0), 0.1, 0.1)
	_a._poutre(clair, c + Vector3(-1.3, 3.2, 0), c + Vector3(1.3, 3.2, 0), 0.1, 0.1)
	# Bardeaux, rang par rang, du bas vers le faîte.
	var bardeaux := [_bois(0.55), _bois(0.68), _bois(0.45), _bois(0.78)]
	for d in [-1.0, 1.0]:
		var penche := Basis(Vector3.RIGHT, d * atan2(0.65, 0.78))
		for rang in 6:
			var x := -1.35 + (0.09 if rang % 2 else 0.0)
			while x < 1.33:
				var l := _hasard.randf_range(0.15, 0.24)
				var u := 0.98 - rang * 0.165
				var p := c + Vector3(x + l / 2.0, 3.27 - 0.65 / 0.78 * u * 0.78 + 0.045, d * u * 0.78)
				_a._boite(bardeaux[_hasard.randi() % 4], Vector3(l - 0.012, 0.024, 0.3 + _hasard.randf_range(-0.02, 0.02)), Transform3D(penche * Basis.from_euler(Vector3(d * 0.07, _hasard.randf_range(-0.03, 0.03), 0)), p))
				x += l
	_a._poutre(bardeaux[2], c + Vector3(-1.38, 3.3, 0), c + Vector3(1.38, 3.3, 0), 0.14, 0.05)
	# Treuil, corde et seau.
	var axe := c + Vector3(0, 1.85, 0)
	_a._tube(clair, axe + Vector3(-0.92, 0, 0), axe + Vector3(0.92, 0, 0), 0.05, 0.05, 8)
	_a._tube(clair, axe + Vector3(-0.42, 0, 0), axe + Vector3(0.42, 0, 0), 0.11, 0.11, 12)
	for k in 9:
		_enrouler_x(axe + Vector3(-0.2 + 0.05 * k, 0, 0), 0.115)
	_a._tube(fer, axe + Vector3(1.0, 0, 0), axe + Vector3(1.22, 0, 0), 0.02, 0.02, 6)
	_a._tube(fer, axe + Vector3(1.22, 0, 0), axe + Vector3(1.22, -0.3, 0.08), 0.02, 0.02, 6)
	_a._tube(clair, axe + Vector3(1.22, -0.3, 0.08), axe + Vector3(1.42, -0.3, 0.08), 0.028, 0.028, 7)
	var seau := c + Vector3(0.02, 1.0, 0.13)
	_a._cordage(axe + Vector3(0.02, 0, 0.13), seau + Vector3(0, 0.44, 0), 0.014)
	_poser("wooden_bucket_01", 0, seau, 20.0, 0.8)


func _rue() -> void:
	var paves := _pierre("paves", Color(0.72, 0.67, 0.6), 0.42, 0.7)
	for nom in ["Rue", "Place"]:
		var n := _noeud("Quartier/" + nom)
		if n is CSGBox3D:
			n.material = paves
	var dalles := _dalles()
	var y := Vector3.UP * 0.075
	var g := RUE + y + Vector3(-19.0, 0, 0)
	var d := RUE + y + Vector3(19.0, 0, 0)
	_rangee(dalles, g + Vector3(0, 0, 3.1), d + Vector3(0, 0, 3.1), 0.3, 0.2)
	_rangee(dalles, g + Vector3(0, 0, -3.1), Vector3(-29.1, g.y, 26.9), 0.3, 0.2)
	_rangee(dalles, Vector3(-18.9, g.y, 26.9), d + Vector3(0, 0, -3.1), 0.3, 0.2)
	for x in [-29.12, -18.88]:
		_rangee(dalles, Vector3(x, g.y, 27.0), Vector3(x, g.y, 23.0), 0.28, 0.2)
	_rangee(dalles, Vector3(-29.0, g.y, 22.9), Vector3(-19.0, g.y, 22.9), 0.28, 0.2)
	for x in [-38.1, 0.1]:
		_rangee(dalles, Vector3(x, SOL + 0.055, 27.0), Vector3(x, SOL + 0.055, 33.0), 0.3, 0.2)
	# Rigole au milieu de la rue et anneau autour de la fontaine.
	_rangee(dalles, g + Vector3(0.2, -0.03, 0), d + Vector3(-0.2, -0.03, 0), 0.24, 0.1)
	_couronne(dalles, Vector3(-24, SOL + 0.065, 28.5), 1.95, 0.5, 0.12, 16)


func _poteaux() -> void:
	for l in LANTERNES:
		_poteau(l)


# --- Étals ------------------------------------------------------------------------

## Comptoir de planches : dessus épais, façade de lattes, pieds et étagère basse. `t` = milieu, au sol.
func _comptoir(t: Transform3D, taille: Vector3) -> void:
	var teintes := [_bois(0.95), _bois(0.8), _bois(1.08), _bois(0.68)]
	var n := 4
	for k in n:
		var z := (-0.5 + (k + 0.5) / n) * (taille.z + 0.12)
		_a._boite(teintes[k % 4], Vector3(taille.x + _hasard.randf_range(0.08, 0.2), 0.05, (taille.z + 0.12) / n - 0.012), t * _a._ici(Vector3(_hasard.randf_range(-0.03, 0.03), taille.y - 0.026, z), Vector3(0, _hasard.randf_range(-0.008, 0.008), 0)))
	var x := -taille.x / 2.0
	while x < taille.x / 2.0 - 0.05:
		var l := minf(_hasard.randf_range(0.16, 0.27), taille.x / 2.0 - x)
		var h := taille.y - 0.1 - _hasard.randf_range(0.0, 0.07)
		_a._boite(teintes[_hasard.randi() % 4], Vector3(l - 0.014, h, 0.03), t * _a._ici(Vector3(x + l / 2.0, taille.y - 0.05 - h / 2.0, -taille.z / 2.0 + 0.03), Vector3(0, 0, _hasard.randf_range(-0.012, 0.012))))
		x += l
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_a._boite(teintes[3], Vector3(0.09, taille.y - 0.05, 0.09), t * _a._ici(Vector3(cx * (taille.x / 2.0 - 0.06), (taille.y - 0.05) / 2.0, cz * (taille.z / 2.0 - 0.09))))
		_a._boite(teintes[1], Vector3(0.03, 0.12, taille.z - 0.1), t * _a._ici(Vector3(cx * (taille.x / 2.0 - 0.03), taille.y - 0.12, 0)))
	_a._boite(teintes[1], Vector3(taille.x - 0.1, 0.03, taille.z * 0.7), t * _a._ici(Vector3(0, 0.28, 0.08)))


## Fruits en tas : rayon, nombre, couleurs.
func _fruits(c: Vector3, large: Vector2, r: float, couleurs: Array, tr: Transform3D) -> void:
	for couche in 2:
		var x := -large.x / 2.0 + r * couche
		while x <= large.x / 2.0 - r * couche:
			var z := -large.y / 2.0 + r * couche
			while z <= large.y / 2.0 - r * couche:
				var p := c + Vector3(x + _hasard.randf_range(-0.2, 0.2) * r, r * (0.9 + 1.4 * couche), z + _hasard.randf_range(-0.2, 0.2) * r)
				var teinte: Color = couleurs[_hasard.randi() % couleurs.size()]
				_a._tour(Atelier._unie(teinte, 0.55, 0.0), [Vector2(0, -r * 0.92), Vector2(r * 0.72, -r * 0.66), Vector2(r, 0), Vector2(r * 0.74, r * 0.66), Vector2(r * 0.2, r * 0.9), Vector2(0, r * 0.82)],
					tr * _a._ici(p, Vector3(_hasard.randf_range(-0.6, 0.6), 0, _hasard.randf_range(-0.6, 0.6))), 8)
				z += r * 2.05
			x += r * 2.05


## Cageot plat posé sur l'étal.
func _cageot(t: Transform3D, x: float, z: float, y: float, couleurs: Array, r: float) -> void:
	var bois := _bois(1.0)
	var c := Vector3(x, y, z)
	var penche := t * _a._ici(c, Vector3(-0.12, 0, 0))
	_a._boite(bois, Vector3(0.52, 0.02, 0.4), penche * _a._ici(Vector3(0, 0.01, 0)))
	for s in [-1.0, 1.0]:
		_a._boite(bois, Vector3(0.54, 0.09, 0.018), penche * _a._ici(Vector3(0, 0.05, s * 0.2)))
		_a._boite(bois, Vector3(0.018, 0.09, 0.4), penche * _a._ici(Vector3(s * 0.26, 0.05, 0)))
	_fruits(Vector3(0, 0.02, 0), Vector2(0.4, 0.28), r, couleurs, penche)


func _etal_margot() -> void:
	var n := _noeud("Village/Etal")
	if n == null:
		return
	for nom in ["Comptoir", "ComptoirModele", "PoteauG", "PoteauD"]:
		_cacher("Village/Etal/" + nom)
	var t := n.global_transform
	_comptoir(t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Vector3(3.0, 1.0, 1.0))
	for x in [-1.42, 1.42]:
		_a._tube(_bois(0.72), t * Vector3(x, 0, 1.3), t * Vector3(x + 0.02, 2.62, 1.3), 0.06, 0.05, 8)
		_a._tube(_bois(0.72), t * Vector3(x, 0, -0.55), t * Vector3(x, 2.75, -0.55), 0.055, 0.045, 8)
		_a._tube(_bois(0.8), t * Vector3(x, 2.72, -0.6), t * Vector3(x, 2.56, 1.4), 0.035, 0.035, 6)
		_enrouler(t * Vector3(x, 2.5, 1.3), 0.05, 3)
		_enrouler(t * Vector3(x, 2.58, -0.55), 0.046, 3)
	_cageot(t, -0.28, -0.24, 1.0, [Color(0.85, 0.42, 0.06), Color(0.9, 0.5, 0.1)], 0.048)
	_cageot(t, -1.05, 0.32, 1.0, [Color(0.62, 0.1, 0.06), Color(0.7, 0.22, 0.08), Color(0.55, 0.5, 0.12)], 0.045)
	# Régime de bananes et ails pendus à la traverse, sac de grain au pied.
	var jaune := Atelier._unie(Color(0.8, 0.62, 0.12), 0.6, 0.0)
	var bout := t * Vector3(-0.9, 2.2, 1.0)
	_a._cordage(bout + Vector3.UP * 0.42, bout, 0.012)
	for e in 4:
		for k in 8:
			var a := TAU * k / 8.0 + e * 0.4
			var o := Vector3(cos(a), 0, sin(a))
			var b := bout + Vector3.DOWN * (0.05 + 0.1 * e)
			_a._tube(jaune, b + o * 0.03, b + o * 0.1 + Vector3.UP * 0.02, 0.012, 0.02, 6)
			_a._tube(jaune, b + o * 0.1 + Vector3.UP * 0.02, b + o * 0.13 + Vector3.UP * 0.12, 0.02, 0.008, 6)
	var toiles := _toiles()
	_sac(toiles[0], t * _a._ici(Vector3(1.95, 0.14, 0.1), Vector3(0, 1.4, 0)))
	_sac(toiles[2], t * _a._ici(Vector3(1.98, 0.38, 0.15), Vector3(0, 1.7, 0.05)))


## Étal d'Ophélie : coupons pliés, rouleaux debout, étoffes pendues, auvent.
func _etal_ophelie() -> void:
	var n := _noeud("Quartier/EtalTissus")
	if n == null:
		return
	n.hide()
	var t := Transform3D(Basis.IDENTITY, Vector3(n.global_position.x, SOL, n.global_position.z))
	_tissus(t, Color(0.12, 0.24, 0.3), Color(0.78, 0.7, 0.54))


## Étal de tissus : `t` = milieu, au sol ; couleurs de l'auvent.
func _tissus(t: Transform3D, couleur_1: Color, couleur_2: Color) -> void:
	_comptoir(t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Vector3(2.6, 0.9, 1.0))
	var teintes := [Color(0.42, 0.08, 0.07), Color(0.08, 0.17, 0.32), Color(0.6, 0.43, 0.13), Color(0.13, 0.27, 0.17), Color(0.62, 0.55, 0.42), Color(0.3, 0.13, 0.27)]
	var etoffes: Array[StandardMaterial3D] = []
	for c: Color in teintes:
		etoffes.append(_toile(c))
	for pile in 3:
		for e in 4 + pile % 2:
			var c := Vector3(-0.95 + 0.62 * pile + _hasard.randf_range(-0.02, 0.02), 0.93 + 0.062 * e, 0.12 + _hasard.randf_range(-0.02, 0.02))
			var m := etoffes[(pile * 2 + e) % 6]
			_a._boite(m, Vector3(0.5, 0.05, 0.36), t * _a._ici(c, Vector3(0, _hasard.randf_range(-0.05, 0.05), 0)))
			_a._tube(m, t * (c + Vector3(-0.25, 0, 0.18)), t * (c + Vector3(0.25, 0, 0.18)), 0.025, 0.025, 8)
	for k in 5:
		var c := t * Vector3(0.78 + 0.13 * (k % 3), 0.96 + 0.1 * (k / 3), 0.0) + Vector3(0.065 * (k / 3), 0, 0)
		_a._tube(etoffes[(k + 1) % 6], c + Vector3(0, 0, -0.4), c + Vector3(0, 0, 0.42), 0.062, 0.062, 10)
		_a._tube(etoffes[(k + 1) % 6], c + Vector3(0, 0, 0.42), c + Vector3(0, 0, 0.421), 0.062, 0.0, 10)
	# Montants et étoffes pendues derrière la couturière.
	for x in [-1.4, 1.4]:
		_a._tube(_bois(0.72), t * Vector3(x, 0, 0.62), t * Vector3(x, 2.4, 0.62), 0.05, 0.045, 8)
		_a._tube(_bois(0.72), t * Vector3(x, 0, -0.62), t * Vector3(x, 2.75, -0.62), 0.05, 0.045, 8)
		_a._tube(_bois(0.8), t * Vector3(x, 2.72, -0.7), t * Vector3(x, 2.36, 0.72), 0.035, 0.035, 6)
	_a._tube(_bois(0.8), t * Vector3(-1.5, 2.36, 0.62), t * Vector3(1.5, 2.36, 0.62), 0.03, 0.03, 6)
	_a._tube(_bois(0.8), t * Vector3(-1.5, 2.6, -0.62), t * Vector3(1.5, 2.6, -0.62), 0.03, 0.03, 6)
	for k in 2:
		_etoffe(etoffes[[0, 3][k]], t * _a._ici(Vector3([-1.12, 1.12][k], 2.36, 0.62)), 0.42, 0.75 + 0.15 * k)
	var toile := MeshInstance3D.new()
	toile.set_script(Auvent)
	toile.set("taille", Vector2(3.1, 1.75))
	toile.set("couleur_1", couleur_1)
	toile.set("couleur_2", couleur_2)
	toile.transform = t * _a._ici(Vector3(0, 2.62, 0.05), Vector3(0.25, 0, 0))
	add_child(toile)


## Étoffe pendue à une perche, avec ses plis (largeur, hauteur) ; `t` = milieu du bord haut.
func _etoffe(m: StandardMaterial3D, t: Transform3D, large: float, haut: float) -> void:
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var nx := 12
	var ny := 6
	var phase := _hasard.randf() * TAU
	var forme := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx
		var v := float(j) / ny
		return Vector3((u - 0.5) * large * (1.0 - 0.06 * v), -v * haut - 0.02 * sin(u * PI) * v, (sin(u * 14.0 + phase) * 0.03 + sin(u * 5.0 + phase + v) * 0.035) * (0.25 + v))
	for i in nx:
		for j in ny:
			_a._quad(m, [t * forme.call(i, j), t * forme.call(i + 1, j), t * forme.call(i + 1, j + 1), t * forme.call(i, j + 1)], t.basis.z, [], [], true)


# --- Maisons, potager, linge --------------------------------------------------------

## Jardinière de bois et ses fleurs ; `t` = milieu du bas.
func _jardiniere(t: Transform3D, long: float) -> void:
	var bois := _bois(0.7)
	for s in [-1.0, 1.0]:
		_a._boite(bois, Vector3(long, 0.2, 0.025), t * _a._ici(Vector3(0, 0.1, s * 0.12)))
		_a._boite(bois, Vector3(0.025, 0.2, 0.24), t * _a._ici(Vector3(s * long / 2.0, 0.1, 0)))
	_a._boite(Atelier._unie(Color(0.09, 0.06, 0.04), 1.0, 0.0), Vector3(long - 0.03, 0.15, 0.22), t * _a._ici(Vector3(0, 0.09, 0)))
	_fleurir(t.translated_local(Vector3(0, 0.15, 0)), Vector2(long - 0.2, 0.1), int(long * 16.0), 1.9)


func _fleurir(t: Transform3D, large: Vector2, nombre: int, taille: float) -> void:
	for k in nombre:
		var v := Nature.variantes(FLEURS[_hasard.randi() % FLEURS.size()])
		var p := Vector3(((k + 0.5) / nombre - 0.5) * large.x, 0, _hasard.randf_range(-0.5, 0.5) * large.y)
		_semer_piece(v[_hasard.randi() % v.size()], (t * _a._ici(p, Vector3(0, _hasard.randf() * TAU, 0))).scaled_local(Vector3.ONE * taille * _hasard.randf_range(0.8, 1.25)))


## Les pots de terre de la rue et du village (tournés par mobilier.gd).
func _pots() -> void:
	for pot: Node3D in get_tree().get_nodes_in_group("pot_a_planter"):
		if not get_parent().get_parent().is_ancestor_of(pot):
			continue
		var t := pot.global_transform.orthonormalized()
		for k in 5:
			var a := TAU * k / 5.0
			_fleurir(t.translated_local(Vector3(cos(a) * 0.07, 0.03, sin(a) * 0.07)), Vector2.ZERO, 1, 2.2)


## Bûches rangées contre un mur ; le tas s'étend selon X, les bouts regardent +Z.
func _buches(t: Transform3D, long: float) -> void:
	var ecorce := _bois(0.5)
	var coupe := Atelier._unie(Color(0.55, 0.38, 0.21), 0.9, 0.0)
	for rang in 6:
		var x := -long / 2.0 + 0.09 + (0.08 if rang % 2 else 0.0)
		while x < long / 2.0 - 0.05:
			var r := _hasard.randf_range(0.066, 0.092)
			var z := _hasard.randf_range(-0.03, 0.03)
			var c := Vector3(x, 0.09 + 0.148 * rang, z)
			_a._tube(ecorce, t * (c + Vector3(0, 0, -0.24)), t * (c + Vector3(0, 0, 0.24)), r, r, 7)
			_a._tube(coupe, t * (c + Vector3(0, 0, 0.24)), t * (c + Vector3(0, 0, 0.243)), r, 0.0, 7)
			x += r * 2.0 + 0.008
	for s in [-1.0, 1.0]:
		_a._poutre(_bois(0.7), t * Vector3(s * (long / 2.0 + 0.07), 0, 0), t * Vector3(s * (long / 2.0 + 0.07), 1.05, 0), 0.07, 0.07)
	_solide(t.translated_local(Vector3(0, 0.5, 0)), Vector3(long + 0.2, 1.0, 0.5))


func _maisons() -> void:
	var dalles := _dalles()
	var rang := 0
	for nom in ["MaisonBleue", "MaisonJaune", "MaisonRose"]:
		var n := _noeud("Village/" + nom)
		if n == null:
			continue
		var t := n.global_transform
		_dalle(dalles[rang], Vector3(1.7, 0.16, 0.6), t * _a._ici(Vector3(0, 0.06, 2.95)))
		_dalle(dalles[(rang + 1) % 3], Vector3(1.25, 0.1, 0.5), t * _a._ici(Vector3(0.08, 0.02, 3.5), Vector3(0, 0.08, 0)))
		for x in [-2.0, 2.0]:
			_jardiniere(t * _a._ici(Vector3(x, 0.83, 2.82)), 1.25)
			for c in [-0.45, 0.45]:
				_a._poutre(_bois(0.6), t * Vector3(x + c, 0.55, 2.62), t * Vector3(x + c, 0.82, 2.86), 0.05, 0.05)
		match rang:
			0, 2:
				_buches(t * _a._ici(Vector3(3.4, 0, -0.9), Vector3(0, PI / 2.0, 0)), 1.7)
			1:  # une échelle contre le mur
				for z in [-0.2, 0.2]:
					_a._tube(_bois(0.9), t * Vector3(3.95, 0, z - 1.2), t * Vector3(3.2, 3.0, z - 1.2), 0.03, 0.026, 6)
				for k in 8:
					var u := (k + 0.7) / 8.4
					var c := Vector3(3.95, 0, -1.2).lerp(Vector3(3.2, 3.0, -1.2), u)
					_a._tube(_bois(0.8), t * (c + Vector3(0, 0, -0.22)), t * (c + Vector3(0, 0, 0.22)), 0.016, 0.016, 5)
		# Banc de bois près de la porte.
		var b := t * _a._ici(Vector3(-2.0, 0, 3.15))
		_a._boite(_bois(0.9), Vector3(1.3, 0.05, 0.28), b * _a._ici(Vector3(0, 0.44, 0)))
		for c in [-0.5, 0.5]:
			_a._boite(_bois(0.65), Vector3(0.06, 0.42, 0.24), b * _a._ici(Vector3(c, 0.21, 0)))
		_solide(b.translated_local(Vector3(0, 0.23, 0)), Vector3(1.3, 0.46, 0.3))
		rang += 1


## Petit potager clôturé derrière la maison bleue, au bord du chemin du palais.
func _potager() -> void:
	var coin := Vector3(-44.7, 0, -19.4)
	var taille := Vector2(4.0, 3.2)
	var terre := _pierre("terre", Color(1.0, 0.82, 0.64), 0.7)
	var y0 := _hauteur(coin.x + 2.0, coin.z + 1.6)
	if y0 < 0.5:
		return
	for k in 4:
		var z := coin.z + 0.5 + 0.73 * k
		var n := 10
		for i in n:
			var a := coin.x + 0.3 + 3.4 * i / n
			var b := coin.x + 0.3 + 3.4 * (i + 1) / n
			for j in 6:
				var u := j / 6.0
				var v := (j + 1) / 6.0
				var h := func(x: float, w: float) -> Vector3: return Vector3(x, y0 - 0.03 + sin(PI * w) * (0.16 + 0.02 * sin(x * 9.0 + k)), z + (w - 0.5) * 0.56)
				_a._quad(terre, [h.call(a, u), h.call(b, u), h.call(b, v), h.call(a, v)], Vector3.UP, [], [], true)
		for i in 8:
			var p := Vector3(coin.x + 0.5 + 0.42 * i, y0 + 0.11, z)
			if k in [0, 2]:
				_chou(p, _hasard.randf_range(0.15, 0.2))
				continue
			var v := Nature.variantes(["", "fern_02", "", "weed_plant_02"][k])
			_semer_piece(v[i % v.size()], _a._ici(p, Vector3(0, i * 2.1, 0)).scaled_local(Vector3.ONE * [0.0, 0.45, 0.0, 1.8][k] * _hasard.randf_range(0.85, 1.15)))
	var c := [coin, coin + Vector3(taille.x, 0, 0), coin + Vector3(taille.x, 0, taille.y), coin + Vector3(0, 0, taille.y)]
	_cloture(c[1], c[0])
	_cloture(c[0], c[3])
	_cloture(c[3], c[2])
	_cloture(c[2], c[2].lerp(c[1], 0.6))


## Chou : couronnes de feuilles ondulées, de plus en plus serrées autour du cœur.
func _chou(p: Vector3, r: float) -> void:
	var tour := _hasard.randf() * TAU
	for rang in 3:
		var m := Atelier._unie([Color(0.13, 0.24, 0.12), Color(0.2, 0.34, 0.15), Color(0.34, 0.46, 0.2)][rang], 0.55, 0.0)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		for k in 6:
			var t := Transform3D(Basis.from_euler(Vector3(0, tour + TAU * (k + 0.5 * rang) / 6.0, 0)), p)
			var feuille := func(i: int, j: int) -> Vector3:
				var u := i / 4.0
				var v := j / 4.0 - 0.5
				var large: float = r * (1.25 - 0.25 * rang) * sin(PI * (0.12 + 0.8 * u))
				var leve: float = [0.35, 0.85, 1.25][rang]
				return Vector3(v * large, r * (0.1 + leve * u - 0.5 * u * u * (2 - rang) * 0.5 + 0.5 * v * v + 0.05 * sin(i * 2.6 + j * 2.1)), r * [1.35, 0.95, 0.5][rang] * sin(u * PI * [0.5, 0.55, 0.85][rang]))
			for i in 4:
				for j in 4:
					_a._quad(m, [t * feuille.call(i, j), t * feuille.call(i + 1, j), t * feuille.call(i + 1, j + 1), t * feuille.call(i, j + 1)], t.basis.y + t.basis.z * 0.2, [], [], true)


## Clôture de piquets et de branches.
func _cloture(a: Vector3, b: Vector3) -> void:
	var long := a.distance_to(b)
	var n := ceili(long / 0.62)
	var tete := Vector3.ZERO
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		p.y = maxf(_hauteur(p.x, p.z), 0.6)
		var h := p + Vector3(_hasard.randf_range(-0.05, 0.05), _hasard.randf_range(0.78, 0.95), _hasard.randf_range(-0.05, 0.05))
		_a._tube(_bois(_hasard.randf_range(0.6, 0.62)), p + Vector3.DOWN * 0.1, h, 0.04, 0.032, 6)
		if k > 0:
			for y in [0.36, 0.68]:
				_a._tube(_bois(0.78), Vector3(tete.x, tete.y + y, tete.z), p + Vector3.UP * (y + _hasard.randf_range(-0.05, 0.05)), 0.026, 0.02, 6)
		tete = p
	var m := (a + b) / 2.0
	_bloc(Vector3(m.x, SOL + 0.4, m.z), Vector3(long, 0.9, 0.12), "Bois", -rad_to_deg(Vector2(b.x - a.x, b.z - a.z).angle()))


## Linge qui sèche derrière la charrette.
func _linge() -> void:
	var a := Vector3(-52.6, 0, 7.4)
	var b := Vector3(-48.0, 0, 10.6)
	a.y = _hauteur(a.x, a.z)
	b.y = _hauteur(b.x, b.z)
	if minf(a.y, b.y) < 0.5:
		return
	for p: Vector3 in [a, b]:
		_a._tube(_bois(0.72), p + Vector3.DOWN * 0.2, p + Vector3.UP * 2.3, 0.055, 0.045, 8)
		_bloc(p + Vector3.UP, Vector3(0.15, 2.0, 0.15))
	var ha := a + Vector3.UP * 2.2
	var hb := b + Vector3.UP * 2.2
	_etendre(ha, hb)


## Corde à linge garnie entre deux points.
func _etendre(ha: Vector3, hb: Vector3) -> void:
	_a._cordage(ha, hb, 0.01, 0.2)
	var teintes := [Color(0.74, 0.69, 0.58), Color(0.32, 0.4, 0.46), Color(0.68, 0.62, 0.5), Color(0.5, 0.2, 0.15), Color(0.78, 0.74, 0.65)]
	for k in 5:
		var u := (k + 0.7) / 5.4
		var p := ha.lerp(hb, u) + Vector3.DOWN * 0.2 * sin(PI * u)
		_etoffe(_toile(teintes[k]), Transform3D(Basis(Vector3.UP, -Vector2(hb.x - ha.x, hb.z - ha.z).angle()), p), [0.95, 0.6, 0.85, 0.55, 0.9][k], [1.35, 0.8, 1.2, 0.75, 1.3][k])


# --- Palais -----------------------------------------------------------------------

func _parvis() -> void:
	var dalles := _dalles()
	var devant := PALAIS + Vector3(0, 0, 5.5)
	for k in 2:
		_dalle(dalles[k], Vector3(3.8 - 0.7 * k, 0.13, 0.9 - 0.4 * k), _a._ici(devant + Vector3(0, 0.0 + 0.07 * k, 0.75 - 0.2 * k)))
	# Massifs de fleurs bordés de pierre, au pied de la façade.
	var terre := _pierre("terre", Color(0.42, 0.35, 0.28), 0.7)
	for s in [-1.0, 1.0]:
		var c := devant + Vector3(s * 4.4, 0, 0.95)
		_a._quad(terre, [c + Vector3(-1.9, 0.16, -0.75), c + Vector3(1.9, 0.16, -0.75), c + Vector3(1.9, 0.16, 0.6), c + Vector3(-1.9, 0.16, 0.6)], Vector3.UP)
		_rangee(dalles, c + Vector3(-2.05, 0.24, 0.65), c + Vector3(2.05, 0.24, 0.65), 0.22, 0.34)
		for x in [-1.98, 1.98]:
			_rangee(dalles, c + Vector3(x, 0.24, 0.6), c + Vector3(x, 0.24, -0.8), 0.2, 0.34)
		for r in 3:
			_fleurir(_a._ici(c + Vector3(0, 0.15, 0.4 - 0.3 * r)), Vector2(3.6, 0.2), 26, 2.3 + 0.35 * r)
		var buissons := Nature.variantes("shrub_02")
		for x in [-1.35, 0.1, 1.4]:
			_semer_piece(buissons[_hasard.randi() % 4], _a._ici(c + Vector3(x, 0.12, -0.35), Vector3(0, x * 3.0, 0)).scaled_local(Vector3.ONE * 0.5))
		_bloc(c + Vector3(0, 0.1, 0), Vector3(4.1, 0.3, 1.5), "Pierre")
		_banniere(PALAIS + Vector3(s * 8.9, 8.3, 9.62))


## Bannière bleu nuit frangée d'or : un soleil levant au-dessus d'une vague (armes de l'île).
func _banniere(p: Vector3) -> void:
	var bleu := _toile(Color(0.05, 0.12, 0.22))
	var or_ := _toile(Color(0.72, 0.5, 0.16))
	for m: StandardMaterial3D in [bleu, or_]:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fer := Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6)
	_a._tube(fer, p + Vector3(-0.72, 0.04, 0.05), p + Vector3(0.72, 0.04, 0.05), 0.03, 0.03, 8)
	for x in [-0.6, 0.6]:
		_a._tube(fer, p + Vector3(x, 0.04, -0.35), p + Vector3(x, 0.04, 0.05), 0.022, 0.022, 6)
	var haut := 3.9
	var surface := func(x: float, y: float, dehors: float) -> Vector3:
		return p + Vector3(x, -y, 0.05 + dehors + sin(x * 5.0 + y * 0.8) * 0.03 * minf(y, 1.0) + sin(y * 1.7) * 0.03)
	var bande := func(m: Material, x0: float, x1: float, y0: float, y1: float, dehors: float) -> void:
		var nx := maxi(1, ceili((x1 - x0) / 0.12))
		var ny := maxi(1, ceili((y1 - y0) / 0.3))
		for i in nx:
			for j in ny:
				var a := lerpf(x0, x1, float(i) / nx)
				var b := lerpf(x0, x1, float(i + 1) / nx)
				var c := lerpf(y0, y1, float(j) / ny)
				var d := lerpf(y0, y1, float(j + 1) / ny)
				_a._quad(m, [surface.call(a, c, dehors), surface.call(b, c, dehors), surface.call(b, d, dehors), surface.call(a, d, dehors)], Vector3.BACK, [], [], true)
	bande.call(bleu, -0.55, 0.55, 0.0, haut, 0.0)
	for x in [-0.55, 0.47]:
		bande.call(or_, x, x + 0.08, 0.0, haut, 0.012)
	bande.call(or_, -0.55, 0.55, 0.0, 0.1, 0.014)
	# Deux pointes au bas.
	for s in [-1.0, 1.0]:
		_a._quad(bleu, [surface.call(s * 0.55, haut, 0.0), surface.call(0.0, haut, 0.0), surface.call(s * 0.275, haut + 0.5, 0.0), surface.call(s * 0.4, haut + 0.28, 0.0)], Vector3.BACK)
		_a._quad(or_, [surface.call(s * 0.55, haut, 0.012), surface.call(s * 0.47, haut, 0.012), surface.call(s * 0.275, haut + 0.4, 0.012), surface.call(s * 0.275, haut + 0.52, 0.012)], Vector3.BACK)
		_a._quad(or_, [surface.call(0.0, haut, 0.012), surface.call(s * 0.08, haut, 0.012), surface.call(s * 0.275, haut + 0.4, 0.012), surface.call(s * 0.275, haut + 0.52, 0.012)], Vector3.BACK)
	# Demi-soleil et ses rayons.
	var centre := Vector2(0, 1.75)
	for k in 12:
		var a := PI + PI * k / 12.0
		var b := PI + PI * (k + 1) / 12.0
		var u := centre + Vector2(cos(a), sin(a)) * 0.2
		var v := centre + Vector2(cos(b), sin(b)) * 0.2
		_a._quad(or_, [surface.call(0.0, 1.75, 0.014), surface.call(u.x, u.y, 0.014), surface.call((u.x + v.x) / 2.0, (u.y + v.y) / 2.0, 0.014), surface.call(v.x, v.y, 0.014)], Vector3.BACK)
	for k in 7:
		var a := PI + PI * (k + 0.5) / 7.0
		var sens := Vector2(cos(a), sin(a))
		var cote := sens.orthogonal() * 0.035
		var u := centre + sens * 0.26
		var v := centre + sens * (0.44 if k % 2 else 0.38)
		_a._quad(or_, [surface.call(u.x - cote.x, u.y - cote.y, 0.014), surface.call(u.x + cote.x, u.y + cote.y, 0.014), surface.call(v.x + cote.x * 0.2, v.y + cote.y * 0.2, 0.014), surface.call(v.x - cote.x * 0.2, v.y - cote.y * 0.2, 0.014)], Vector3.BACK)
	for l in 2:
		for k in 14:
			var a := -0.4 + 0.8 * k / 14.0
			var b := -0.4 + 0.8 * (k + 1) / 14.0
			var ya := 1.9 + 0.16 * l + 0.04 * sin(a * 16.0)
			var yb := 1.9 + 0.16 * l + 0.04 * sin(b * 16.0)
			_a._quad(or_, [surface.call(a, ya, 0.014), surface.call(b, yb, 0.014), surface.call(b, yb + 0.055, 0.014), surface.call(a, ya + 0.055, 0.014)], Vector3.BACK)
