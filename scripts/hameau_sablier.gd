extends "res://scripts/hameau_mycelia.gd"
## Le caravansérail de l'Île Sablier : grandes tentes de laine sombre, tapis, coussins, théières sur la braise, puits de Tamarek, étal de dattes
## et de poteries, fanions. Posé par ile_thematique.gd (+Z regarde le centre de l'île).

const Gres := preload("res://scripts/gres.gd")
const FEU := Vector3(-0.4, 0, -0.5)
## Tentes : x, z, tour, largeur, profondeur, teinte.
const TENTES := [[0.2, -6.4, 0.0, 9.0, 5.0, Color(0.2, 0.13, 0.095)], [-8.0, -1.4, 82.0, 5.6, 4.0, Color(0.34, 0.17, 0.09)], [8.0, -1.8, -78.0, 5.6, 4.0, Color(0.27, 0.2, 0.14)]]
const PUITS := Vector3(-5.9, 0, 5.2)
const TABLE := Vector3(5.6, 0, 4.0)
const LAMPES := [Vector3(3.6, 7.4, -1.0), Vector3(-2.8, 7.6, 1.0)]
const BRIQUE := Color(0.42, 0.1, 0.05)
const SAFRAN := Color(0.72, 0.42, 0.1)
const NUIT := Color(0.07, 0.12, 0.2)
const CREME := Color(0.74, 0.62, 0.44)
## Tapis : x, z, tour, largeur, longueur, fond, motif, second.
const TAPIS := [[-1.6, -6.2, 4.0, 2.2, 3.4, BRIQUE, SAFRAN, NUIT], [1.7, -6.4, -3.0, 2.0, 3.2, NUIT, CREME, BRIQUE], [-0.2, -2.5, 88.0, 1.5, 2.6, Color(0.5, 0.25, 0.08), CREME, BRIQUE],
	[-7.6, -1.3, 78.0, 1.8, 2.6, BRIQUE, CREME, SAFRAN], [7.6, -1.7, -80.0, 1.8, 2.6, Color(0.12, 0.18, 0.12), SAFRAN, BRIQUE], [1.9, 0.9, 40.0, 1.2, 1.7, NUIT, SAFRAN, CREME]]
## Coussins : x, z, tour, couleur.
const COUSSINS := [[-2.5, -7.4, 20.0, SAFRAN], [-1.7, -7.7, -8.0, BRIQUE], [-0.8, -7.5, 12.0, CREME], [1.2, -7.7, -15.0, SAFRAN], [2.2, -7.6, 8.0, BRIQUE], [2.9, -7.0, 50.0, NUIT],
	[-1.0, -2.2, 0.0, BRIQUE], [0.8, -2.4, 30.0, SAFRAN], [-8.8, -0.6, 80.0, CREME], [-8.9, -1.7, 95.0, BRIQUE], [8.8, -1.2, 85.0, SAFRAN], [8.7, -2.3, 100.0, BRIQUE]]
const AFFAIRES := [
	["brass_pot_01", 0, -1.25, -0.2, 0.0, 30.0, 1.0], ["round_wooden_table_01", 0, 0.1, -6.0, 0.0, 0.0, 0.62], ["brass_goblets", 0, 0.1, -6.0, 0.34, 0.0, 1.0],
	["brass_vase_01", 0, 3.7, -7.6, 0.0, 0.0, 1.0], ["treasure_chest", 0, -3.6, -7.3, 0.0, 25.0, 1.0], ["mantel_clock_01", 0, -3.6, -7.3, 0.62, 25.0, 0.9],
	["ceramic_pot", 0, 4.2, 5.4, 0.0, 0.0, 1.0], ["jug_01", 0, 4.6, 5.9, 0.0, 70.0, 1.2], ["wicker_basket_01", 0, 7.0, 4.6, 0.0, 15.0, 1.1], ["wicker_basket_02", 0, 6.8, 3.4, 0.0, 70.0, 1.1],
	["brass_pan_01", 0, 5.2, 4.0, 0.52, 0.0, 1.0], ["metal_jug", 0, 6.0, 4.15, 0.52, 40.0, 1.0], ["wooden_bowl_01", 0, 5.62, 3.85, 0.52, 0.0, 1.2],
	["jug_01", 0, -4.8, 6.4, 0.0, 10.0, 1.4], ["ceramic_pot", 0, -7.3, 4.7, 0.0, 0.0, 0.9], ["wooden_crate_02", 0, 9.4, 1.8, 0.0, -20.0, 1.0], ["wooden_crate_01", 0, -9.6, 1.9, 0.0, 12.0, 1.0],
	["wooden_lantern_01", 0, 0.35, -5.7, 0.34, 0.0, 0.8],
]


func _ready() -> void:
	_hasard.seed = 818
	_accrocher(LAMPES, 0.0)
	_garnir(AFFAIRES, 0.0)
	_bloc(PUITS + Vector3.UP * 0.42, Vector3(1.9, 0.85, 1.9), "Pierre")
	_bloc(TABLE + Vector3.UP * 0.25, Vector3(1.9, 0.5, 0.9), "Table")
	for t: Array in TENTES:
		var tr := _pied(t)
		var l: float = t[3]
		var p: float = t[4]
		_bloc(tr * Vector3(0, 0.75, -p * 0.5), Vector3(l, 1.5, 0.2), "Toile", t[2])
		for s in [-1.0, 1.0]:
			_bloc(tr * Vector3(s * l * 0.5, 0.75, -p * 0.12), Vector3(0.2, 1.5, p * 0.76), "Toile", t[2])
		for x: float in _mats(l):
			_bloc(tr * Vector3(x, 1.2, 0), Vector3(0.14, 2.4, 0.14), "Bois", t[2])
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	for t: Array in TENTES:
		_tente(t)
	_dessiner(_tapisserie, 80.0)
	_dessiner(_sieges, 70.0)
	_dessiner(_autour_du_foyer, 80.0)
	_dessiner(_puits, 110.0)
	_dessiner(_etal_dattes, 80.0)
	for l: Vector3 in LAMPES:
		_dessiner(_poteau.bind(l, 0.0), 90.0)
	_ardeur = 1.8
	_flammes(FEU, 0.6)
	_fanions()


func _pied(t: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), Vector3(t[0], 0, t[1]))


func _mats(large: float) -> Array:
	return [-large * 0.3, 0.0, large * 0.3] if large > 7.0 else [-large * 0.24, large * 0.24]


## Hauteur du toit : haute aux mâts, creusée entre eux, basse derrière, relevée devant.
func _faite(x: float, v: float, large: float) -> float:
	var haut := 0.0
	for m: float in _mats(large):
		haut = maxf(haut, exp(-absf(x - m) * 0.95))
	var bord := smoothstep(0.0, 1.0, absf(x) / (large * 0.5))
	var arete := 2.05 + 0.85 * haut - 0.35 * bord
	var bas := 0.95 if v < 0.5 else 1.75 + 0.12 * haut
	var k := absf(v - 0.5) * 2.0
	return lerpf(arete, bas, pow(k, 0.72))


func _tente(t: Array) -> void:
	var tr := _pied(t)
	var large: float = t[3]
	var prof: float = t[4]
	var teinte: Color = t[5]
	var laine := _voile(teinte, 0.6)
	_tendre(large, prof * 1.3, 40, 20, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * large
		return tr * Vector3(x * (1.0 + 0.05 * absf(v - 0.5)), _faite(x, v, large), (v - 0.5) * prof),
		func(u: float, v: float) -> Vector2: return Vector2(minf(minf(u, 1.0 - u) * large, (1.0 - v) * prof), 0.12 * smoothstep(0.8, 1.0, v)), laine)
	# Les parois : le fond, puis les deux côtés, ouverts devant.
	var paroi := _voile(teinte.lerp(CREME, 0.18), 1.0)
	_tendre(large, 1.0, 26, 6, func(u: float, v: float) -> Vector3:
		var x := (0.5 - u) * large
		return tr * Vector3(x, _faite(x, 0.0, large) * (1.0 - v) - 0.05 * v, -prof * 0.5 - 0.14 * v + 0.05 * sin(u * 34.0) * v),
		func(_u: float, v: float) -> Vector2: return Vector2((1.0 - v), 0.05 * v), paroi)
	for s: float in [-1.0, 1.0]:
		_tendre(prof * 0.76, 1.6, 16, 6, func(u: float, v: float) -> Vector3:
			var w := u * 0.76 if s < 0.0 else (1.0 - u) * 0.76
			var x := s * large * 0.5
			return tr * Vector3(x * (1.0 + 0.05 * absf(w - 0.5)) + s * (0.16 * v + 0.05 * sin(u * 26.0) * v), _faite(x, w, large) * (1.0 - v) - 0.05 * v, (w - 0.5) * prof),
			func(_u: float, v: float) -> Vector2: return Vector2((1.0 - v), 0.05 * v), paroi)
	_dessiner(_gres.bind(t), 110.0, tr)


## Mâts, perches de devant, cordes et piquets, frange de laine au bord du toit.
func _gres(t: Array) -> void:
	var large: float = t[3]
	var prof: float = t[4]
	var bois := _bois(0.7)
	for x: float in _mats(large):
		_a._tube(bois, Vector3(x, -0.2, 0), Vector3(x + 0.02, _faite(x, 0.5, large) + 0.12, 0), 0.055, 0.045, 9)
		_a._tour(_bois(0.5), [Vector2(0.0, -0.05), Vector2(0.13, -0.03), Vector2(0.1, 0.03), Vector2(0.0, 0.05)], Transform3D(Basis.IDENTITY, Vector3(x, _faite(x, 0.5, large) - 0.05, 0)), 10)
	var frange := _toile((t[5] as Color).lerp(SAFRAN, 0.45))
	for i in 5:
		var x := (i / 4.0 - 0.5) * large
		var y := _faite(x, 1.0, large)
		_a._tube(bois, Vector3(x, -0.2, prof * 0.5 + 0.05), Vector3(x, y + 0.05, prof * 0.5 - 0.02), 0.035, 0.03, 7)
		var piquet := Vector3(x * 1.12, 0.0, prof * 0.5 + 2.1)
		if i in [0, 4]:
			_a._cordage(Vector3(x, y, prof * 0.5), piquet + Vector3.UP * 0.14, 0.012, 0.05)
			_a._tube(bois, piquet + Vector3(0, -0.2, 0.1), piquet + Vector3(0, 0.22, -0.04), 0.03, 0.024, 6)
		var arriere := Vector3(x * 1.1, 0.0, -prof * 0.5 - 1.5)
		_a._cordage(Vector3(x, _faite(x, 0.0, large), -prof * 0.5), arriere + Vector3.UP * 0.12, 0.012, 0.03)
		_a._tube(bois, arriere + Vector3(0, -0.2, -0.1), arriere + Vector3(0, 0.2, 0.04), 0.03, 0.024, 6)
	var n := int(large / 0.16)
	for i in n:
		var x := ((i + 0.5) / n - 0.5) * large
		var y := _faite(x, 1.0, large)
		_a._tube(frange, Vector3(x, y + 0.01, prof * 0.5), Vector3(x + _hasard.randf_range(-0.02, 0.02), y - 0.17, prof * 0.5 + 0.015), 0.012, 0.02, 5)


func _etoffe(fond: Color, motif: Color, second: Color, taille: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/etoffe.gdshader")
	for paire: Array in [["fond", fond], ["motif", motif], ["second", second], ["genre", 1], ["taille", taille], ["tissu", Atelier.TISSU], ["bruit", Atelier._nuages()]]:
		m.set_shader_parameter(paire[0], paire[1])
	return m


## Les tapis épousent un peu le sable : une grille souple, pas une planche.
func _tapisserie() -> void:
	for t: Array in TAPIS:
		var taille := Vector2(t[3], t[4])
		var tr := Transform3D(Basis(Vector3.UP, deg_to_rad(t[2])), Vector3(t[0], 0.035, t[1]))
		var m := _etoffe(t[5], t[6], t[7], taille)
		var decale := _hasard.randf() * 9.0
		var point := func(u: float, v: float) -> Vector3:
			return tr * Vector3((u - 0.5) * taille.x, 0.012 * sin(u * 7.0 + decale) * sin(v * 9.0 + decale * 2.0), (v - 0.5) * taille.y)
		for i in 6:
			for j in 8:
				var c := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)].map(func(q: Vector2) -> Vector2: return q / Vector2(6, 8))
				_a._quad(m, c.map(func(q: Vector2) -> Vector3: return point.call(q.x, q.y)), Vector3.UP, c, c.map(func(q: Vector2) -> Vector2: return q * taille))
		var frange := _toile(CREME)
		for s in [-0.5, 0.5]:
			var n := int(taille.x / 0.08)
			for i in n:
				var p := tr * Vector3(((i + 0.5) / n - 0.5) * taille.x, 0.0, s * taille.y)
				_a._tube(frange, p, p + tr.basis.z * signf(s) * 0.1 + tr.basis.x * _hasard.randf_range(-0.02, 0.02) - Vector3.UP * 0.012, 0.007, 0.009, 4)


func _sieges() -> void:
	for c: Array in COUSSINS:
		var tr := Transform3D(Basis(Vector3.UP, deg_to_rad(c[2])).scaled_local(Vector3(0.8, 1.0, 1.0)), Vector3(c[0], 0.17, c[1]))
		_sac(_toile(c[3]), tr)
	# Sacs d'épices ouverts devant la tente de droite.
	for i in 3:
		var p := Vector3(6.1 + i * 0.62, 0, 1.0 + 0.12 * i)
		_a._tour(_toile(Color(0.5, 0.4, 0.26)), [Vector2(0.16, 0.0), Vector2(0.25, 0.08), Vector2(0.26, 0.26), Vector2(0.22, 0.38), Vector2(0.26, 0.42), Vector2(0.27, 0.36)], Transform3D(Basis.IDENTITY, p), 18)
		_a._tour(Atelier._unie([Color(0.65, 0.2, 0.04), Color(0.78, 0.5, 0.08), Color(0.36, 0.13, 0.05)][i], 0.95, 0.0), [Vector2(0.24, 0.36), Vector2(0.15, 0.43), Vector2(0.0, 0.5)], Transform3D(Basis.IDENTITY, p), 18)


## Pierres du foyer, braises, trépied de fer et bouilloire.
func _autour_du_foyer() -> void:
	_braises(FEU, 0.7)
	var pierre := Gres.matiere()
	for i in 11:
		var a := TAU * i / 11.0
		var r := _hasard.randf_range(0.11, 0.17)
		_a._tour(pierre, [Vector2(r, -0.08), Vector2(r * 1.1, r * 0.5), Vector2(r * 0.6, r), Vector2(0.0, r * 1.1)], Transform3D(Basis(Vector3.UP, i * 1.7).scaled_local(Vector3(1.3, 1, 0.9)), FEU + Vector3(cos(a), 0, sin(a)) * 0.62), 8)
	var fer := Atelier._unie(Color(0.1, 0.09, 0.085), 0.6, 0.6)
	var haut := FEU + Vector3.UP * 1.45
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		_a._tube(fer, FEU + Vector3(cos(a) * 0.75, -0.05, sin(a) * 0.75), haut, 0.016, 0.014, 6)
	_a._tube(fer, haut, haut - Vector3.UP * 0.55, 0.006, 0.006, 4)
	var laiton := Atelier._unie(Color(0.55, 0.34, 0.12), 0.35, 0.85)
	var t := Transform3D(Basis.IDENTITY, haut - Vector3.UP * 0.86)
	_a._tour(laiton, [Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.15, 0.06), Vector2(0.145, 0.13), Vector2(0.07, 0.2), Vector2(0.05, 0.24), Vector2(0.02, 0.27), Vector2(0.0, 0.3)], t, 22)
	_a._tube(laiton, t * Vector3(0.13, 0.08, 0), t * Vector3(0.26, 0.21, 0), 0.026, 0.012, 8)
	for i in 6:
		var a := PI * i / 6.0
		var b := PI * (i + 1) / 6.0
		_a._tube(laiton, t * Vector3(cos(a) * 0.11, 0.17 + sin(a) * 0.15, 0), t * Vector3(cos(b) * 0.11, 0.17 + sin(b) * 0.15, 0), 0.008, 0.008, 5)


## Le puits : margelle de grès, deux montants, treuil, corde et seau de cuir.
func _puits() -> void:
	var pierre := Gres.matiere()
	for rang in 3:
		for i in 12:
			var a := TAU * (i + 0.5 * (rang % 2)) / 12.0
			var r := 0.86 + _hasard.randf_range(-0.02, 0.02)
			_dalle(pierre, Vector3(0.45, 0.27, 0.27), Transform3D(Basis(Vector3.UP, PI * 0.5 - a), PUITS + Vector3(cos(a) * r, 0.12 + rang * 0.285, sin(a) * r)))
	_a._tour(Atelier._unie(Color(0.01, 0.018, 0.02), 0.08, 0.0), [Vector2(0.74, 0.3), Vector2(0.0, 0.3)], Transform3D(Basis.IDENTITY, PUITS), 24)
	var bois := _bois(0.75)
	for s in [-1.0, 1.0]:
		_a._poutre(bois, PUITS + Vector3(s * 1.05, -0.2, 0), PUITS + Vector3(s * 0.95, 2.15, 0), 0.13, 0.13)
	_a._tube(bois, PUITS + Vector3(-1.2, 1.95, 0), PUITS + Vector3(1.2, 1.95, 0), 0.075, 0.075, 10)
	_enrouler_x(PUITS + Vector3(-0.1, 1.95, 0), 0.085)
	_a._cordage(PUITS + Vector3(0.05, 1.9, 0.08), PUITS + Vector3(0.05, 1.12, 0.08), 0.014)
	var cuir := Atelier._unie(Color(0.2, 0.1, 0.05), 0.7, 0.0)
	_a._tour(cuir, [Vector2(0.0, 0.0), Vector2(0.12, 0.01), Vector2(0.17, 0.24), Vector2(0.16, 0.25), Vector2(0.11, 0.05)], Transform3D(Basis.IDENTITY, PUITS + Vector3(0.05, 0.82, 0.08)), 16)


## Une table basse couverte d'une étoffe ; dattes, figues, galettes.
func _etal_dattes() -> void:
	var bois := _bois(0.65)
	for x in [-0.85, 0.85]:
		for z in [-0.36, 0.36]:
			_a._poutre(bois, TABLE + Vector3(x, -0.05, z), TABLE + Vector3(x, 0.46, z), 0.08, 0.08)
	_a._boite(bois, Vector3(1.9, 0.05, 0.9), Transform3D(Basis.IDENTITY, TABLE + Vector3.UP * 0.48))
	var nappe := _etoffe(NUIT, SAFRAN, BRIQUE, Vector2(0.8, 1.2))
	var y := TABLE.y + 0.512
	_a._quad(nappe, [Vector3(TABLE.x - 0.4, y, TABLE.z - 0.46), Vector3(TABLE.x + 0.4, y, TABLE.z - 0.46), Vector3(TABLE.x + 0.4, y, TABLE.z + 0.46), Vector3(TABLE.x - 0.4, y, TABLE.z + 0.46)], Vector3.UP,
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], [Vector2.ZERO, Vector2(0.8, 0), Vector2(0.8, 0.92), Vector2(0, 0.92)])
	var datte := Atelier._unie(Color(0.2, 0.075, 0.03), 0.35, 0.0)
	for i in 34:
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 0.17
		var b := Basis.from_euler(Vector3(PI * 0.5, a * 3.0, 0))
		_a._tour(datte, [Vector2(0.0, -0.028), Vector2(0.013, -0.016), Vector2(0.014, 0.012), Vector2(0.0, 0.028)], Transform3D(b, TABLE + Vector3(-0.72 + cos(a) * r, 0.525 + (0.17 - r) * 0.35, 0.12 + sin(a) * r)), 7)
	var pain := Atelier._unie(Color(0.6, 0.38, 0.17), 0.9, 0.0)
	for i in 4:
		_a._tour(pain, [Vector2(0.0, 0.0), Vector2(0.13, 0.004), Vector2(0.14, 0.016), Vector2(0.1, 0.03), Vector2(0.0, 0.032)], Transform3D(Basis.IDENTITY, TABLE + Vector3(0.72 + _hasard.randf_range(-0.02, 0.02), 0.51 + i * 0.03, -0.2)), 18)


## De mât en mât, des fanions qui battent.
func _fanions() -> void:
	var bouts := [Vector3(-2.8, 2.75, 7.6), Vector3(0.0, 2.45, 7.9), Vector3(3.6, 2.75, 7.4)]
	var couleurs := [SAFRAN, BRIQUE, CREME, NUIT.lightened(0.15)]
	for k in 2:
		var a: Vector3 = bouts[k]
		var b: Vector3 = bouts[k + 1]
		for i in 5:
			var v := (i + 0.5) / 5.0
			var p := a.lerp(b, v) + Vector3.DOWN * 0.25 * sin(PI * v)
			var axe := (b - a).normalized() * 0.17
			_tendre(0.34, 0.42, 3, 5, func(u: float, w: float) -> Vector3: return p + axe * (2.0 * u - 1.0) * (1.0 - w * 0.92) + Vector3.DOWN * w * 0.42,
				func(_u: float, w: float) -> Vector2: return Vector2(0.3, w * 0.5), _voile(couleurs[(i + k) % 4], 0.0))
	_dessiner(func() -> void:
		for k in 2:
			_a._cordage(bouts[k], bouts[k + 1], 0.01, 0.25)
		_a._tube(_bois(0.7), Vector3(0, -0.2, 7.9), Vector3(0, 2.5, 7.9), 0.045, 0.035, 8), 90.0)
