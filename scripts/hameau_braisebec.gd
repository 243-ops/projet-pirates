extends "res://scripts/hameau_mycelia.gd"
## La forge de Brunehaut (Braisebec) : foyer de pierre de lave et sa hotte, soufflet, enclume sur son billot, bac de trempe, charbon et
## minerai ; étal d'armes d'Aldric et sa meule ; maison basse en pierres sèches ; porche de basalte. Posé par ile_thematique.gd (+Z regarde le volcan).

const Armes := preload("res://scripts/armes.gd")
const Ressources := preload("res://scripts/ressources_modeles.gd")
const FORGE := Vector3(1.4, 0, -4.2)
const FEU := Vector3(1.4, 0.86, -5.0)
const LARGE := 6.4
const PROFOND := 4.4
const MAISON := Transform3D(Basis(Vector3(0.5, 0, 0.866), Vector3.UP, Vector3(-0.866, 0, 0.5)), Vector3(6.7, 0, 2.6))
const ENCLUME := Vector3(1.9, 0, -2.4)
const BAC := Vector3(3.4, 0, -3.0)
const ARMURIER := Vector3(-4.9, 0, 1.7)
const MEULE := Vector3(-3.0, 0, 3.4)
const PORCHE := Transform3D(Basis(Vector3(0.44, 0, 0.898), Vector3.UP, Vector3(-0.898, 0, 0.44)), Vector3(-7.2, 0, 3.9))
const LUMIERES := [Vector3(3.6, 5.2, -1.0), Vector3(-0.8, 6.2, 1.0)]
const AFFAIRES := [
	["wooden_barrels_01", 0, 5.0, -5.2, 0.0, 20.0, 1.0], ["wooden_bucket_01", 0, 2.7, -2.0, 0.0, 70.0, 1.0], ["wooden_crate_01", 0, 5.6, -3.8, 0.0, 12.0, 1.0],
	["wooden_crate_02", 0, -5.9, 0.2, 0.0, 80.0, 1.0], ["wooden_stool_01", 0, -2.2, 2.7, 0.0, 15.0, 1.0], ["bench_vice_01", 0, -0.75, -4.9, 0.92, 90.0, 1.0],
	["cross_pein_hammer", 0, -0.7, -4.3, 0.92, 40.0, 1.0], ["wicker_basket_02", 0, 4.6, 0.3, 0.0, 130.0, 1.2], ["wicker_basket_01", 0, -4.2, -1.6, 0.0, 10.0, 1.0],
	["kite_shield", 0, -6.05, 2.05, 0.35, 90.0, 1.0],
]


func _ready() -> void:
	_hasard.seed = 912
	_accrocher(LUMIERES, 0.0)
	_bloc(FORGE + Vector3(0, 1.3, -PROFOND / 2.0), Vector3(LARGE, 2.6, 0.55), "Pierre")
	for s in [-1.0, 1.0]:
		_bloc(FORGE + Vector3(s * LARGE / 2.0, 0.7, -0.9), Vector3(0.5, 1.4, 2.4), "Pierre")
		_bloc(FORGE + Vector3(s * LARGE / 2.0, 1.4, PROFOND / 2.0), Vector3(0.28, 2.8, 0.28), "Bois")
	_bloc(FEU - Vector3(0, 0.43, 0), Vector3(1.9, 0.95, 1.3), "Foyer")
	_bloc(ENCLUME + Vector3.UP * 0.45, Vector3(0.75, 0.9, 0.5), "Enclume")
	_bloc(BAC + Vector3.UP * 0.3, Vector3(0.7, 0.6, 1.5), "Bac")
	_bloc(Vector3(-0.75, 0.45, -4.6), Vector3(0.8, 0.9, 1.9), "Etabli")
	_bloc(ARMURIER + Vector3.UP * 0.5, Vector3(0.9, 1.0, 2.4), "Etal")
	_bloc(MEULE + Vector3.UP * 0.4, Vector3(0.5, 0.9, 1.1), "Meule")
	_bloc(MAISON.origin + Vector3.UP * 1.3, Vector3(4.4, 2.6, 3.4), "Maison", rad_to_deg(MAISON.basis.get_euler().y))
	for s in [-1.0, 1.0]:
		_bloc(PORCHE * Vector3(s * 1.7, 1.6, 0), Vector3(1.0, 3.2, 0.9), "Pierre", rad_to_deg(PORCHE.basis.get_euler().y))
		_bloc(PORCHE * Vector3(s * 3.1, 0.5, 0), Vector3(2.0, 1.0, 0.6), "Pierre", rad_to_deg(PORCHE.basis.get_euler().y))
	_garnir(AFFAIRES, 0.0)
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	_dessiner(_forge, 170.0)
	_dessiner(_couverture, 170.0)
	_dessiner(_foyer_de_forge, 90.0)
	_dessiner(_travail, 70.0)
	_dessiner(_armurerie, 80.0)
	_dessiner(_maison_basse, 170.0)
	_dessiner(_porche, 150.0)
	_dessiner(_lumieres, 90.0)
	_ardeur = 2.6
	_flammes(FEU + Vector3.UP * 0.02, 0.62)


func _lumieres() -> void:
	for l: Vector3 in LUMIERES:
		_poteau(l, 0.0)


## Pierre de lave taillée grossièrement, trois tons.
func _laves() -> Array:
	return [_pierre("roche", Color(0.6, 0.57, 0.56), 0.6, 0.0, 0.85), _pierre("roche", Color(0.42, 0.4, 0.4), 0.6, 0.0, 0.85), _pierre("roche", Color(0.62, 0.53, 0.48), 0.6, 0.0, 0.65)]


## Mur de pierres sèches dans le plan XY de `t`, centré en x ; `haut` peut être une fonction de x ; `trou` = (x, demi-largeur, haut).
func _mur(t: Transform3D, long: float, haut: Callable, epais: float, trou := Vector3.ZERO) -> void:
	var laves := _laves()
	# Au cœur du mur, un blocage de terre sombre : on ne voit pas le jour entre les pierres.
	var terre := _pierre("terre", Color(0.32, 0.29, 0.27), 0.5, 0.0, 0.6)
	var pas := long / 10.0
	for i in 10:
		var c := -long / 2.0 + pas * (i + 0.5)
		var h: float = maxf(haut.call(c - pas / 2.0), 0.1)
		h = minf(h, maxf(haut.call(c + pas / 2.0), 0.1)) - 0.1
		var bas := trou.z if trou.y > 0.0 and absf(c - trou.x) < trou.y + pas * 0.4 else -0.1
		if h > bas:
			_a._boite(terre, Vector3(pas, h - bas, epais * 0.72), t * Transform3D(Basis.IDENTITY, Vector3(c, (h + bas) / 2.0, 0)))
	var y := -0.12
	while y < 6.0:
		var h := _hasard.randf_range(0.15, 0.36)
		var x := -long / 2.0 + _hasard.randf_range(-0.08, 0.04)
		var pose := false
		while x < long / 2.0 - 0.04:
			var l := minf(h * _hasard.randf_range(0.8, 2.3), long / 2.0 + 0.05 - x)
			var c := x + l / 2.0
			x += l
			if y + h * 0.6 > float(haut.call(c)):
				continue
			pose = true
			if trou.y > 0.0 and absf(c - trou.x) < trou.y and y < trou.z:
				continue
			var m: Material = laves[_hasard.randi() % 7 % 3]
			_dalle(m, Vector3(l - 0.02, h - 0.015, epais * _hasard.randf_range(0.92, 1.1)), t * Transform3D(Basis.from_euler(Vector3(_hasard.randfn(0, 0.035), _hasard.randfn(0, 0.05), _hasard.randfn(0, 0.035))), Vector3(c, y + h / 2.0 + _hasard.randfn(0, 0.012), 0)))
		y += h
		if not pose:
			break


func _forge() -> void:
	var o := FORGE
	# Soubassement : la forge avance sur la grève.
	for i in 14:
		for j in 7:
			for q: Array in [[Vector3(-3.35 + 0.515 * i, -0.2 - 0.3 * j, PROFOND / 2.0 + 0.2), 0.0], [Vector3(-3.35 + 0.515 * i, -0.2 - 0.3 * j, -PROFOND / 2.0 - 0.25), 0.0],
				[Vector3(-LARGE / 2.0 - 0.2, -0.2 - 0.3 * j, -2.2 + 0.34 * i), PI / 2.0], [Vector3(LARGE / 2.0 + 0.2, -0.2 - 0.3 * j, -2.2 + 0.34 * i), PI / 2.0]]:
				_dalle(_laves()[(i * 5 + j) % 3], Vector3(0.52, 0.31, 0.5), _a._ici(o + q[0], Vector3(_hasard.randfn(0, 0.04), q[1] + _hasard.randfn(0, 0.06), 0)))
	# Sol de dalles de lave, usé.
	var dalles := _pierre("dalles_lave", Color(0.95, 0.9, 0.86), 0.34, 0.0, 0.4)
	for i in 9:
		for j in 7:
			_dalle(dalles, Vector3(0.7, 0.14, 0.7), _a._ici(o + Vector3(-2.85 + 0.72 * i, -0.02 + _hasard.randfn(0, 0.012), -2.1 + 0.7 * j), Vector3(_hasard.randfn(0, 0.012), _hasard.randfn(0, 0.02), 0)))
	_mur(_a._ici(o + Vector3(0, 0, -PROFOND / 2.0)), LARGE + 0.4, func(_x: float) -> float: return 2.65, 0.5)
	for s in [-1.0, 1.0]:
		_mur(_a._ici(o + Vector3(s * LARGE / 2.0, 0, -0.9), Vector3(0, PI / 2.0, 0)), 2.5, func(x: float) -> float: return 1.35 + 0.35 * s * x, 0.45)
	# Charpente : poteaux équarris, sablières, liens.
	var bois := [_bois(0.42), _bois(0.5), _bois(0.36)]
	for s in [-1.0, 0.0, 1.0]:
		var x: float = s * LARGE / 2.0
		if s != 0.0:
			_a._poutre(bois[0], o + Vector3(x, -0.3, PROFOND / 2.0), o + Vector3(x, 2.75, PROFOND / 2.0), 0.21, 0.21)
			_a._poutre(bois[1], o + Vector3(x, 1.95, PROFOND / 2.0), o + Vector3(x * 0.72, 2.72, PROFOND / 2.0), 0.13, 0.13)
			_a._poutre(bois[1], o + Vector3(x, 1.95, PROFOND / 2.0), o + Vector3(x, 2.85, PROFOND / 2.0 - 0.9), 0.13, 0.13)
			_a._poutre(bois[0], o + Vector3(x, 1.2, 0.1), o + Vector3(x, 3.1, 0.1), 0.19, 0.19)
		_a._poutre(bois[2], o + Vector3(x, 3.42, -PROFOND / 2.0 - 0.45), o + Vector3(x, 2.62, PROFOND / 2.0 + 0.75), 0.15, 0.19)
	_a._poutre(bois[0], o + Vector3(-LARGE / 2.0 - 0.5, 2.8, PROFOND / 2.0), o + Vector3(LARGE / 2.0 + 0.5, 2.8, PROFOND / 2.0), 0.2, 0.22)
	_a._poutre(bois[1], o + Vector3(-LARGE / 2.0 - 0.5, 3.26, -PROFOND / 2.0 + 0.1), o + Vector3(LARGE / 2.0 + 0.5, 3.26, -PROFOND / 2.0 + 0.1), 0.2, 0.22)
	# Établi contre le mur de gauche.
	for i in 4:
		_a._boite(bois[i % 3], Vector3(0.19, 0.07, 1.9), _a._ici(Vector3(-1.05 + 0.2 * i, 0.88, -4.6)))
	for x in [-1.05, -0.45]:
		for z in [-5.4, -3.8]:
			_a._poutre(bois[2], Vector3(x, 0, z), Vector3(x, 0.86, z), 0.1, 0.1)


## Toit de lauzes noires en un pan, posé sur des voliges ; quelques pierres le lestent.
func _couverture() -> void:
	var o := FORGE
	var a := o + Vector3(0, 3.6, -PROFOND / 2.0 - 0.5)
	var b := o + Vector3(0, 2.78, PROFOND / 2.0 + 0.8)
	_lauzes(a, b, LARGE / 2.0 + 0.6, Vector3(FEU.x, 0.62, FEU.z))


func _lauzes(a: Vector3, b: Vector3, demi: float, conduit := Vector3.ZERO) -> void:
	var long := a.distance_to(b)
	var d := (b - a) / long
	var n := Vector3.RIGHT.cross(d)
	n = n if n.y > 0.0 else -n
	var base := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
	var volige := _bois(0.3)
	var laves := _laves()
	var larg := 0.24
	for i in int(demi * 2.0 / larg):
		var x := -demi + larg * (i + 0.5)
		if conduit.y > 0.0 and absf(a.x + x - conduit.x) < conduit.y:
			# Percé pour la cheminée.
			var z0 := (conduit.z - conduit.y - a.z) / d.z
			var z1 := (conduit.z + conduit.y - a.z) / d.z
			for m: Array in [[0.0, maxf(z0, 0.0)], [z1, long]]:
				if m[1] - m[0] > 0.05:
					_a._boite(volige, Vector3(larg - 0.012, 0.035, m[1] - m[0]), Transform3D(base, a + d * (m[0] + m[1]) / 2.0 + Vector3.RIGHT * x))
			continue
		_a._boite(volige, Vector3(larg - 0.012, 0.035, long), Transform3D(base, (a + b) / 2.0 + Vector3.RIGHT * x))
	var rangs := int(long / 0.34)
	for r in rangs + 1:
		var x := -demi - _hasard.randf() * 0.15
		while x < demi:
			var l := _hasard.randf_range(0.28, 0.6)
			var c := a + d * minf(0.34 * r + _hasard.randf_range(-0.03, 0.05), long) + Vector3(x + l / 2.0, 0, 0) + n * (0.055 + _hasard.randf_range(0.0, 0.02))
			x += l
			if conduit.y > 0.0 and absf(c.x - conduit.x) < conduit.y - 0.05 and absf(c.z - conduit.z) < conduit.y - 0.05:
				continue
			_a._boite(laves[_hasard.randi() % 7 % 3], Vector3(l - 0.012, 0.035, 0.52), Transform3D(base * Basis.from_euler(Vector3(0.06 * signf(d.z), _hasard.randfn(0, 0.03), _hasard.randfn(0, 0.02))), c))


## Le foyer : massif de lave, lit de braises, hotte et conduit, soufflet de cuir.
func _foyer_de_forge() -> void:
	var laves := _laves()
	var f := FEU
	for y in 4:
		var x := -0.98
		var h := 0.215
		while x < 0.94:
			var l := minf(_hasard.randf_range(0.3, 0.55), 0.98 - x)
			_dalle(laves[_hasard.randi() % 3], Vector3(l - 0.015, h - 0.012, 1.34 + _hasard.randfn(0, 0.02)), _a._ici(Vector3(f.x + x + l / 2.0, h * (y + 0.5) - 0.02, f.z)))
			x += l
	for s in [-1.0, 1.0]:
		_dalle(laves[0], Vector3(0.24, 0.2, 1.3), _a._ici(f + Vector3(s * 0.84, 0.09, 0)))
	_dalle(laves[1], Vector3(1.9, 0.2, 0.2), _a._ici(f + Vector3(0, 0.08, 0.56)))
	var braise := Atelier._unie(Color(1.0, 0.2, 0.025), 1.0, 0.0, 3.2)
	var vif := Atelier._unie(Color(1.0, 0.5, 0.12), 1.0, 0.0, 4.5)
	var charbon := Atelier._unie(Color(0.025, 0.022, 0.02), 0.9, 0.0)
	for i in 150:
		var p := Vector3(_hasard.randf_range(-0.7, 0.7), 0, _hasard.randf_range(-0.5, 0.44))
		var r := Vector2(p.x * 0.8, p.z).length()
		var t := _hasard.randf_range(0.05, 0.1)
		p.y = 0.03 + 0.12 * (1.0 - smoothstep(0.1, 0.6, r)) + _hasard.randf() * 0.03
		_a._boite(vif if r < 0.17 and i % 2 == 0 else braise if r < 0.4 and i % 3 > 0 else charbon, Vector3(t, t * 0.8, t * 1.2), _a._ici(f + p, Vector3(_hasard.randf() * 3.0, _hasard.randf() * 3.0, 0)))
	# Une lame qui chauffe.
	_a._boite(vif, Vector3(0.045, 0.012, 0.4), _a._ici(f + Vector3(0.12, 0.19, 0.2), Vector3(-0.12, 0.3, 0)))
	_a._boite(Atelier._unie(Color(0.12, 0.1, 0.1), 0.6, 0.7), Vector3(0.03, 0.014, 0.5), _a._ici(f + Vector3(0.25, 0.25, 0.63), Vector3(-0.12, 0.3, 0)))
	# Hotte pyramidale de pierre noircie, sur deux jambages, puis le conduit.
	var suie := _pierre("dalles_lave", Color(0.55, 0.5, 0.48), 0.5, 0.0, 0.5)
	for s in [-1.0, 1.0]:
		_a._boite(suie, Vector3(0.22, 1.15, 0.4), _a._ici(f + Vector3(s * 0.85, 0.7, -0.45)))
	var bas := [Vector3(-1.0, 1.2, -0.68), Vector3(1.0, 1.2, -0.68), Vector3(1.0, 1.2, 0.5), Vector3(-1.0, 1.2, 0.5)]
	var haut := [Vector3(-0.42, 2.25, -0.55), Vector3(0.42, 2.25, -0.55), Vector3(0.42, 2.25, 0.2), Vector3(-0.42, 2.25, 0.2)]
	for i in 4:
		var j := (i + 1) % 4
		var dehors: Vector3 = (bas[i] + bas[j]) * Vector3(1, 0, 1) + Vector3(0, 0.3, 0.09)
		_a._quad(suie, [f + bas[i], f + bas[j], f + haut[j], f + haut[i]], dehors)
		_a._quad(suie, [f + bas[i] * Vector3(0.9, 1, 0.9), f + bas[j] * Vector3(0.9, 1, 0.9), f + haut[j], f + haut[i]], -dehors)
		_a._quad(suie, [f + bas[i], f + bas[j], f + bas[j] * Vector3(0.9, 1, 0.9), f + bas[i] * Vector3(0.9, 1, 0.9)], Vector3.DOWN)
	_a._poutre(_bois(0.3), f + Vector3(-1.1, 1.24, 0.5), f + Vector3(1.1, 1.24, 0.5), 0.16, 0.2)
	var c := f + Vector3(0, 0, -0.17)
	var y := 2.25
	while y < 4.7:
		var h := _hasard.randf_range(0.2, 0.3)
		for q in 4:
			var u := Vector3(1, 0, 0).rotated(Vector3.UP, PI / 2.0 * q)
			_dalle(laves[_hasard.randi() % 3], Vector3(0.62, h - 0.015, 0.3), _a._ici(c + u * 0.0 + Vector3(0, y + h / 2.0, 0) + u.cross(Vector3.UP) * 0.3, Vector3(0, PI / 2.0 * q + _hasard.randfn(0, 0.02), 0)))
		y += h
	_dalle(laves[1], Vector3(1.15, 0.12, 1.1), _a._ici(c + Vector3(0, y + 0.03, 0)))
	_a._boite(Atelier._unie(Color(0.01, 0.01, 0.01), 1.0, 0.0), Vector3(0.45, 0.02, 0.45), _a._ici(c + Vector3(0, y + 0.1, 0)))
	_soufflet(f + Vector3(1.75, 0.3, -0.1))


func _soufflet(p: Vector3) -> void:
	var bois := _bois(0.7)
	var cuir := Atelier._unie(Color(0.2, 0.1, 0.055), 0.75, 0.0)
	var fer := Atelier._unie(Color(0.07, 0.06, 0.055), 0.6, 0.6)
	var tour := func(k: float, l: float) -> Array:
		var liste := []
		for i in 13:
			var a := PI * (i / 12.0 - 0.5) * 1.35
			liste.append(Vector3(cos(a) * l * 1.35 - 0.35, k, sin(a) * l))
		return liste
	for e in [[-0.2, 0.0], [0.22, 0.12]]:
		for i in 7:
			var z := -0.36 + 0.12 * i
			_a._boite(bois, Vector3(0.95 * sqrt(maxf(1.0 - z * z * 4.5, 0.15)), 0.04, 0.115), _a._ici(p + Vector3(0, e[0], z), Vector3(0, 0, e[1])))
	# Cuir plissé.
	var avant: Array = tour.call(-0.18, 0.38)
	for j in range(1, 7):
		var apres: Array = tour.call(-0.18 + 0.4 * j / 6.0, 0.38 if j % 2 == 0 else 0.33)
		for i in 12:
			_a._quad(cuir, [p + avant[i], p + avant[i + 1], p + apres[i + 1], p + apres[i]], Vector3(avant[i].x + 0.3, 0, avant[i].z))
		avant = apres
	_a._tube(fer, p + Vector3(-0.4, 0.02, 0), p + Vector3(-1.0, 0.0, 0.05), 0.07, 0.035, 9)
	for z in [-0.45, 0.45]:
		_a._poutre(bois, p + Vector3(0.1, -1.15, z), p + Vector3(0.1, 1.05, z), 0.1, 0.1)
	_a._poutre(bois, p + Vector3(0.1, 1.05, -0.55), p + Vector3(0.1, 1.05, 0.55), 0.1, 0.1)
	_a._poutre(bois, p + Vector3(-0.3, 1.18, 0.1), p + Vector3(1.0, 0.95, 0.1), 0.07, 0.07)
	_a._cordage(p + Vector3(0.36, 1.05, 0.1), p + Vector3(0.36, 0.28, 0.1), 0.014, 0.0)


## Enclume, bac de trempe, râtelier d'outils, tas de charbon et de minerai, lingots.
func _travail() -> void:
	var fer := Atelier._unie(Color(0.17, 0.16, 0.16), 0.42, 0.85)
	var use := Atelier._unie(Color(0.42, 0.41, 0.4), 0.28, 0.9)
	var e := ENCLUME
	_a._tour(_pierre("poutre", Color(0.62, 0.52, 0.42), 0.8), [Vector2(0.36, -0.1), Vector2(0.34, 0.1), Vector2(0.33, 0.5), Vector2(0.31, 0.53)], Transform3D(Basis.IDENTITY, e), 16)
	_a._tour(_bois(0.8), [Vector2(0.31, 0.53), Vector2(0, 0.53)], Transform3D(Basis.IDENTITY, e), 16)
	for y in [0.14, 0.42]:
		_a._tour(fer, [Vector2(0.345, y), Vector2(0.352, y + 0.005), Vector2(0.35, y + 0.05), Vector2(0.33, y + 0.055)], Transform3D(Basis.IDENTITY, e), 18)
	_a._boite(fer, Vector3(0.36, 0.07, 0.26), _a._ici(e + Vector3(0, 0.565, 0)))
	_a._boite(fer, Vector3(0.2, 0.12, 0.15), _a._ici(e + Vector3(0, 0.65, 0)))
	_a._boite(fer, Vector3(0.44, 0.1, 0.17), _a._ici(e + Vector3(0, 0.75, 0)))
	_a._boite(use, Vector3(0.45, 0.02, 0.175), _a._ici(e + Vector3(0, 0.805, 0)))
	_a._tour(fer, [Vector2(0.075, 0), Vector2(0.068, 0.1), Vector2(0.045, 0.2), Vector2(0, 0.3)], Transform3D(Basis(Vector3.BACK, PI / 2.0 - 0.08), e + Vector3(-0.21, 0.755, 0)), 12)
	var rouge := Atelier._unie(Color(1.0, 0.24, 0.03), 1.0, 0.0, 2.4)
	_a._boite(rouge, Vector3(0.34, 0.016, 0.045), _a._ici(e + Vector3(0.05, 0.825, 0.0), Vector3(0, 0.25, 0)))
	_poser("cross_pein_hammer", 0, e + Vector3(0.12, 0.815, 0.06), 200.0, 1.0)
	_poser("sledgehammer_01", 0, e + Vector3(-0.55, 0.0, 0.35), 25.0, 1.0)
	# Bac de trempe en pierre, eau noire.
	var laves := _laves()
	for s in [-1.0, 1.0]:
		_dalle(laves[1], Vector3(0.12, 0.6, 1.5), _a._ici(BAC + Vector3(s * 0.3, 0.28, 0)))
		_dalle(laves[0], Vector3(0.6, 0.6, 0.12), _a._ici(BAC + Vector3(0, 0.28, s * 0.7)))
	var eau := Atelier._unie(Color(0.012, 0.014, 0.016), 0.05, 0.0)
	_a._boite(eau, Vector3(0.5, 0.02, 1.32), _a._ici(BAC + Vector3(0, 0.46, 0)))
	# Pinces et marteaux pendus au fond.
	var o := FORGE + Vector3(-1.9, 1.75, -PROFOND / 2.0 + 0.32)
	_a._poutre(_bois(0.5), o + Vector3(-0.9, 0, 0), o + Vector3(0.9, 0, 0), 0.05, 0.1)
	for i in 7:
		var p := o + Vector3(-0.78 + 0.26 * i, -0.02, 0.05)
		var l := _hasard.randf_range(0.42, 0.68)
		if i % 3 == 1:
			_a._tube(_bois(0.8), p, p - Vector3.UP * l, 0.014, 0.017, 7)
			_a._boite(fer, Vector3(0.15, 0.055, 0.055), _a._ici(p + Vector3(0, 0.03, 0)))
		else:
			for s in [-1.0, 1.0]:
				_a._tube(fer, p + Vector3(s * 0.03, 0, 0), p + Vector3(-s * 0.012, -l * 0.72, 0), 0.007, 0.009, 5)
				_a._tube(fer, p + Vector3(-s * 0.012, -l * 0.72, 0), p + Vector3(s * 0.035, -l * 0.86, 0), 0.01, 0.009, 5)
				_a._tube(fer, p + Vector3(s * 0.035, -l * 0.86, 0), p + Vector3(s * 0.004, -l, 0), 0.009, 0.006, 5)
	# Tas de charbon et de minerai.
	var charbon := Atelier._unie(Color(0.022, 0.02, 0.02), 0.5, 0.0)
	var minerai := [_pierre("roche", Color(0.72, 0.42, 0.3), 1.4), _pierre("roche", Color(0.45, 0.4, 0.4), 1.4)]
	for t: Array in [[Vector3(3.75, 0, -5.5), 0.75, 210], [Vector3(6.0, 0, -1.6), 0.8, 90]]:
		for i in int(t[2]):
			var a := _hasard.randf() * TAU
			var r := sqrt(_hasard.randf())
			var k := _hasard.randf_range(0.06, 0.13) * (1.0 if t[2] == 210 else 1.7)
			var h := 0.62 * (1.0 - r) * (0.85 + 0.15 * _hasard.randf())
			_a._boite(charbon if t[2] == 210 else minerai[i % 2], Vector3(k, k * 0.75, k * 1.2), _a._ici(t[0] + Vector3(cos(a) * r * t[1], h, sin(a) * r * t[1]), Vector3(_hasard.randf() * 3.0, _hasard.randf() * 3.0, _hasard.randf())))
	# Lingots empilés sur l'établi.
	for i in 6:
		_a._boite(use if i % 2 else fer, Vector3(0.3, 0.06, 0.085), _a._ici(Vector3(-0.72 + (0.05 if i > 2 else 0.0), 0.95 + 0.062 * float(i > 2), -3.98 + 0.1 * (i % 3)), Vector3(0, _hasard.randfn(0, 0.05), 0)))


## L'étal d'Aldric : tréteaux, drap, lames présentées ; la meule à pédale.
func _armurerie() -> void:
	var o := ARMURIER
	var bois := [_bois(0.56), _bois(0.68)]
	for i in 4:
		_a._boite(bois[i % 2], Vector3(0.2, 0.05, 2.4), _a._ici(o + Vector3(-0.31 + 0.205 * i, 0.9, 0)))
	for z in [-0.95, 0.95]:
		for s in [-1.0, 1.0]:
			_a._poutre(bois[0], o + Vector3(s * 0.38, 0, z), o + Vector3(s * 0.12, 0.88, z), 0.08, 0.08)
		_a._poutre(bois[1], o + Vector3(-0.3, 0.3, z), o + Vector3(0.3, 0.3, z), 0.06, 0.06)
	_a._boite(_toile(Color(0.2, 0.035, 0.03)), Vector3(0.7, 0.012, 1.9), _a._ici(o + Vector3(0, 0.931, 0)))
	var k := 0
	for nom: String in ["Weapon_Cutlass", "Weapon_Dagger", "Weapon_Sword_1", "Weapon_Axe", "Weapon_Sword_2"]:
		_exposer(nom, Transform3D(Basis.from_euler(Vector3(0, PI / 2.0 + 0.12 * (k % 2), 0)) * Basis(Vector3.RIGHT, PI / 2.0), o + Vector3(0.28, 0.955, -0.72 + 0.36 * k)), 0.75)
		k += 1
	# Râtelier : trois montants, armes debout.
	var r := o + Vector3(-1.0, 0, 0)
	for z in [-1.1, 1.1]:
		_a._poutre(bois[0], r + Vector3(0, -0.2, z), r + Vector3(0, 1.75, z), 0.1, 0.1)
	for y in [0.45, 1.45]:
		_a._poutre(bois[1], r + Vector3(0.04, y, -1.2), r + Vector3(0.04, y, 1.2), 0.07, 0.1)
	k = 0
	for nom: String in ["Weapon_DoubleAxe", "Weapon_Sword_1", "Weapon_Cutlass", "Weapon_Axe"]:
		_exposer(nom, Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -0.1), r + Vector3(0.16, 0.5, -0.8 + 0.52 * k)), 1.05)
		k += 1
	# Meule de grès dans son bâti.
	var m := MEULE
	_a._tour(_pierre("roche", Color(1.1, 1.0, 0.88), 0.9), [Vector2(0, -0.06), Vector2(0.36, -0.06), Vector2(0.375, -0.045), Vector2(0.375, 0.045), Vector2(0.36, 0.06), Vector2(0, 0.06)], Transform3D(Basis(Vector3.BACK, PI / 2.0), m + Vector3(0, 0.72, 0)), 26)
	for s in [-1.0, 1.0]:
		for z in [-0.45, 0.45]:
			_a._poutre(bois[0], m + Vector3(s * 0.2, 0, z), m + Vector3(s * 0.14, 0.75, z * 0.4), 0.07, 0.07)
		_a._poutre(bois[1], m + Vector3(s * 0.15, 0.72, -0.35), m + Vector3(s * 0.15, 0.72, 0.35), 0.07, 0.08)
	var fer := Atelier._unie(Color(0.1, 0.09, 0.085), 0.5, 0.7)
	_a._tube(fer, m + Vector3(-0.22, 0.72, 0), m + Vector3(0.3, 0.72, 0), 0.02, 0.02, 7)
	_a._tube(fer, m + Vector3(0.3, 0.72, 0), m + Vector3(0.3, 0.52, 0.05), 0.014, 0.014, 6)
	_a._tube(bois[1], m + Vector3(0.28, 0.52, 0.05), m + Vector3(0.44, 0.52, 0.05), 0.02, 0.022, 7)


func _exposer(nom: String, t: Transform3D, long: float) -> void:
	var arme := Armes.forger(nom)
	if arme == null:
		return
	arme.transform = Transform3D(t.basis.scaled(Vector3.ONE * long), t.origin)
	add_child(arme)
	for v: MeshInstance3D in arme.find_children("*", "MeshInstance3D", true, false):
		v.visibility_range_end = 40.0


## Maison basse en pierres sèches : murs épais, porte de planches, une fenêtre, toit de lauzes à deux pentes.
func _maison_basse() -> void:
	var t := MAISON
	var l := 4.4
	var p := 3.4
	var h := 2.05
	var noir := Atelier._unie(Color(0.02, 0.018, 0.016), 1.0, 0.0)
	_mur(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, p / 2.0)), l, func(_x: float) -> float: return h, 0.45, Vector3(-0.6, 0.52, 1.8))
	_mur(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -p / 2.0)), l, func(_x: float) -> float: return h, 0.45)
	for s in [-1.0, 1.0]:
		_mur(t * Transform3D(Basis(Vector3.UP, PI / 2.0 * s), Vector3(s * l / 2.0, 0, 0)), p, func(x: float) -> float: return h + 1.35 * (1.0 - absf(x) / (p / 2.0)), 0.45)
	_a._boite(noir, Vector3(l - 0.3, h - 0.1, p - 0.4), t * Transform3D(Basis.IDENTITY, Vector3(0, h / 2.0, 0)))
	# Porte, linteau, fenêtre posée dans l'épaisseur.
	var bois := _bois(0.62)
	var cadre := _bois(0.42)
	for i in 5:
		_a._boite(bois, Vector3(0.186, 1.78, 0.05), t * _a._ici(Vector3(-0.98 + 0.19 * i, 0.88, p / 2.0 + 0.02)))
	var fer := Atelier._unie(Color(0.09, 0.075, 0.065), 0.7, 0.5)
	for y in [0.45, 1.4]:
		_a._boite(fer, Vector3(0.8, 0.05, 0.015), t * _a._ici(Vector3(-0.66, y, p / 2.0 + 0.055)))
	_a._boite(cadre, Vector3(1.4, 0.2, 0.5), t * _a._ici(Vector3(-0.6, 1.88, p / 2.0 + 0.02)))
	_dalle(_laves()[1], Vector3(1.3, 0.16, 0.6), t * _a._ici(Vector3(-0.6, 0.0, p / 2.0 + 0.5)))
	var f := t * _a._ici(Vector3(1.0, 1.15, p / 2.0 + 0.24))
	_a._boite(Batisseur.vitre(), Vector3(0.62, 0.62, 0.012), f)
	for s in [-1.0, 1.0]:
		_a._boite(cadre, Vector3(0.08, 0.78, 0.1), f * _a._ici(Vector3(s * 0.33, 0, 0.01)))
		_a._boite(cadre, Vector3(0.82, 0.09, 0.12), f * _a._ici(Vector3(0, s * 0.35, 0.01)))
	_a._boite(cadre, Vector3(0.035, 0.64, 0.03), f)
	_a._boite(cadre, Vector3(0.64, 0.035, 0.03), f)
	# Toit : les deux pans sont dessinés dans le repère de la maison.
	var vieux := _a
	_a = Atelier.new()
	_lauzes(Vector3(0, h + 1.42, 0), Vector3(0, h - 0.28, p / 2.0 + 0.45), l / 2.0 + 0.3)
	_lauzes(Vector3(0, h + 1.42, 0), Vector3(0, h - 0.28, -p / 2.0 - 0.45), l / 2.0 + 0.3)
	for i in 9:
		_dalle(_laves()[i % 3], Vector3(0.52, 0.09, 0.42), _a._ici(Vector3(-2.2 + 0.55 * i, h + 1.53, 0), Vector3(0, _hasard.randfn(0, 0.05), _hasard.randfn(0, 0.03))))
	var toit := MeshInstance3D.new()
	toit.name = "ToitDeLauzes"
	toit.mesh = _a._fondre()
	toit.transform = t
	toit.visibility_range_end = 170.0
	add_child(toit)
	_a = vieux


## Deux piles de colonnes de basalte, un linteau de fer forgé et ses lanternes, amorces de murets éboulés.
func _porche() -> void:
	var laves := _laves()
	# Dalles de lave semées du porche à la forge, enfoncées dans la cendre.
	var dalles := _pierre("dalles_lave", Color(0.8, 0.76, 0.73), 0.34, 0.0, 0.5)
	for i in 34:
		var u := i / 33.0
		var p: Vector3 = PORCHE.origin.lerp(Vector3(-1.0, 0, 1.9), minf(u * 1.8, 1.0)) if u < 0.56 else Vector3(-1.0, 0, 1.9).lerp(Vector3(1.4, 0, -1.6), (u - 0.56) / 0.44)
		for s in [-0.5, 0.45]:
			if _hasard.randf() < 0.86:
				_dalle(dalles, Vector3(_hasard.randf_range(0.5, 0.85), 0.12, _hasard.randf_range(0.45, 0.7)), _a._ici(p + Vector3(_hasard.randfn(0, 0.1), -0.035, s + _hasard.randfn(0, 0.12)), Vector3(_hasard.randfn(0, 0.02), _hasard.randf_range(-0.5, 0.5), _hasard.randfn(0, 0.02))))
	for s in [-1.0, 1.0]:
		for i in 7:
			var a := TAU * i / 6.0
			var r := 0.0 if i == 6 else 0.36
			var h: float = (3.3 if i == 6 else _hasard.randf_range(2.2, 3.1)) + 0.15 * s
			var p := PORCHE * Vector3(s * 1.7 + cos(a) * r, 0, sin(a) * r)
			_a._tour(laves[i % 3], [Vector2(0.21, -0.2), Vector2(0.205, h - 0.05), Vector2(0.17, h), Vector2(0, h + 0.02)], Transform3D(Basis(Vector3.UP, 0.5), p), 6)
		_mur(PORCHE * Transform3D(Basis.IDENTITY, Vector3(s * 3.2, 0, 0)), 2.2, func(x: float) -> float: return 1.15 - 0.42 * (x * s + 1.1) + 0.12 * sin(x * 7.0), 0.5)
	var fer := Atelier._unie(Color(0.09, 0.075, 0.065), 0.55, 0.7)
	_a._poutre(_bois(0.36), PORCHE * Vector3(-2.15, 3.2, 0), PORCHE * Vector3(2.15, 3.3, 0), 0.24, 0.26)
	# L'enseigne : une enclume découpée et un marteau.
	var c := PORCHE * Transform3D(Basis.IDENTITY, Vector3(0, 2.72, 0))
	for s in [-1.0, 1.0]:
		_a._tube(fer, PORCHE * Vector3(s * 0.32, 3.15, 0), c * Vector3(s * 0.32, 0.14, 0), 0.01, 0.01, 5)
	_a._boite(fer, Vector3(0.95, 0.12, 0.05), c * _a._ici(Vector3(0, 0.1, 0)))
	_a._boite(fer, Vector3(0.34, 0.16, 0.05), c * _a._ici(Vector3(0, -0.03, 0)))
	_a._boite(fer, Vector3(0.6, 0.1, 0.05), c * _a._ici(Vector3(0, -0.15, 0)))
