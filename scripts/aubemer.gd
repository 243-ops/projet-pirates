extends "res://scripts/decor_quais.gd"
## Aubemer, la cité des Fondeurs (quête principale, scripts/recit.gd) : trois terrasses de pierre pâle sorties de la mer après soixante ans.
## En bas les quais, la fonderie d'Avoine et le marché ; au milieu les maisons ; en haut les sept arches vides et le clocher de la Mère-Cloche.
## Posée par ile_thematique.gd (repère de l'île). Les lieux se donnent en angle (0 = vers le centre du monde, comme lieux.gd) et distance.
## `ile_thematique.gd` lit `altitude()` ; `saga.gd` fait remonter l'île avec `surgir()` et sonne `cloche`.

const Lieux := preload("res://scripts/lieux.gd")
const Cloche := preload("res://scripts/cloche.gd")
const RessourcesModeles := preload("res://scripts/ressources_modeles.gd")
const VAGUES := preload("res://assets/textures/vagues_normale.png")
## Terrasses : rayon, hauteur du sol.
const ETAGES := [[58.0, 1.25], [38.0, 5.7], [22.0, 10.8]]
const PAS_MARCHE := 0.335
## Escaliers : angle, étage d'arrivée (1 ou 2). Cales qui descendent dans l'eau : angle.
const ESCALIERS := [[0.0, 1], [120.0, 1], [240.0, 1], [60.0, 2], [180.0, 2], [300.0, 2]]
const CALES := [20.0, 140.0, 262.0]
const LARGE := 5.0
const LONG := 7.2
## Maisons : angle, distance, largeur, profondeur, étages, toit (« dome », « pans », « tour »).
const MAISONS := [
	[13.0, 42.6, 7.0, 6.0, 2, "pans"], [24.5, 42.4, 6.0, 5.6, 1, "dome"], [36.0, 42.6, 7.4, 6.0, 2, "pans"], [48.0, 42.4, 6.0, 5.4, 2, "tour"], [100.0, 42.5, 6.4, 6.0, 2, "pans"],
	[109.5, 42.0, 4.6, 4.6, 1, "dome"], [133.0, 42.6, 7.0, 6.0, 2, "dome"], [145.0, 42.4, 6.2, 5.6, 1, "pans"], [156.0, 42.6, 6.6, 6.0, 2, "pans"], [168.0, 42.2, 5.6, 5.4, 3, "tour"],
	[179.0, 42.6, 7.4, 6.0, 2, "pans"], [191.0, 42.4, 6.0, 5.6, 1, "dome"], [203.0, 42.6, 7.2, 6.0, 2, "pans"], [215.0, 42.4, 6.4, 5.6, 2, "dome"], [226.5, 42.3, 5.6, 5.4, 1, "pans"],
	[253.0, 42.6, 7.0, 6.0, 2, "pans"], [265.0, 42.2, 5.6, 5.4, 2, "tour"], [334.0, 42.5, 6.6, 6.0, 2, "pans"], [345.5, 42.2, 5.8, 5.6, 1, "dome"],
	[14.0, 26.2, 5.8, 5.4, 2, "dome"], [31.0, 26.0, 5.4, 5.0, 1, "pans"], [90.0, 26.2, 6.0, 5.4, 2, "pans"], [108.0, 26.0, 5.6, 5.0, 2, "tour"], [126.0, 26.2, 6.0, 5.4, 1, "dome"],
	[144.0, 26.0, 5.2, 5.0, 2, "pans"], [212.0, 26.2, 6.0, 5.4, 2, "pans"], [231.0, 26.0, 5.6, 5.2, 1, "dome"], [250.0, 26.2, 6.0, 5.4, 2, "pans"], [268.0, 26.0, 5.2, 5.0, 3, "tour"],
	[329.0, 26.0, 5.6, 5.2, 2, "pans"], [346.0, 26.2, 5.6, 5.4, 1, "dome"],
]
## Lampadaires de bronze : angle, distance ; le 3e nombre = vraie lumière.
const LAMPES := [[7.0, 47.0, 1], [-7.0, 47.0, 1], [42.0, 50.0, 1], [62.0, 53.0, 0], [90.0, 55.0, 1], [127.0, 47.0, 1], [113.0, 47.0, 0], [150.0, 50.0, 0], [172.0, 51.0, 1], [200.0, 50.0, 0],
	[233.0, 47.0, 1], [247.0, 47.0, 0], [270.0, 51.0, 0], [296.0, 47.0, 1], [320.0, 53.0, 1], [66.0, 31.0, 1], [54.0, 31.0, 0], [100.0, 33.0, 0], [135.0, 33.0, 1], [174.0, 31.0, 1], [186.0, 31.0, 0],
	[222.0, 33.0, 1], [294.0, 31.0, 1], [306.0, 31.0, 0], [338.0, 33.0, 1], [22.0, 33.0, 0]]
## Campaniles : angle, distance, étages (0 = brisé net, jamais relevé).
const CAMPANILES := [[78.0, 34.0, 4], [160.0, 33.8, 5], [198.0, 34.2, 0], [284.0, 33.8, 4], [318.0, 34.0, 3], [88.0, 51.5, 0], [226.0, 52.0, 3]]
const FONDERIE := [76.0, 45.4]
const FONTAINE := [310.0, 46.0]
const ETALS := [[286.0, 47.5], [296.0, 52.0], [322.0, 47.0]]

var cloche: Node3D
var pret := false
var _pave: ShaderMaterial
var _mur: ShaderMaterial
var _fonce: ShaderMaterial
var _toits: Array[ShaderMaterial] = []
var _lueur: StandardMaterial3D
var _vitre: StandardMaterial3D
var _bronze: StandardMaterial3D
var _vieux: StandardMaterial3D


## Direction (à plat) d'un angle de l'île.
static func vers(angle: float) -> Vector3:
	var d: Vector2 = Lieux._direction("aubemer", angle)
	return Vector3(d.x, 0, d.y)


## Hauteur du sol en un point du repère de l'île (les escaliers comptent comme l'étage du dessous).
static func altitude(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var h := -5.0
	for e: Array in ETAGES:
		if r < e[0]:
			h = e[1]
	return h


## Repère d'un lieu : posé au sol, +Z tourné vers le large.
static func place(angle: float, distance: float) -> Transform3D:
	var d := vers(angle)
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), d * distance + Vector3.UP * altitude(d.x * distance, d.z * distance))


func _ready() -> void:
	_hasard.seed = 7060
	_matieres()
	_collisions()
	_poser_cloche()
	_lumieres()
	for partie: Array in [[_dallage, 0.0], [_escaliers, 0.0], [_maisons_basses, 0.0], [_maisons_hautes, 0.0], [_clocher, 0.0], [_campaniles, 0.0], [_arches, 0.0], [_fonderie, 0.0], [_lampadaires, 150.0],
			[_marche, 120.0], [_port, 120.0], [_varech, 90.0]]:
		_dessiner(partie[0], partie[1])
		await get_tree().process_frame
	_coraux()
	_filets_d_eau()
	pret = true


func _matieres() -> void:
	var c := Vector2(global_position.x, global_position.z)
	_pave = _calcaire(Color(0.8, 0.76, 0.66), 1.0, 0.56, 1.0, c)
	_mur = _calcaire(Color(0.93, 0.88, 0.77), 0.0, 0.4, 1.0, c)
	_fonce = _calcaire(Color(0.6, 0.6, 0.55), 0.0, 0.66, 0.8, c)
	for t: Array in [[Color(0.2, 0.43, 0.36), 0.42], [Color(0.24, 0.42, 0.4), 0.58], [Color(0.17, 0.37, 0.3), 0.8]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/toit_bronze.gdshader")
		m.set_shader_parameter("bruit", Atelier._nuages())
		m.set_shader_parameter("patine", t[0])
		m.set_shader_parameter("poli", t[1])
		_toits.append(m)
	_lueur = Atelier._unie(Color(1.0, 0.66, 0.3), 1.0, 0.0, 2.2).duplicate()
	_vitre = Atelier._unie(Color(0.045, 0.055, 0.055), 0.08, 0.0, 1.0).duplicate()
	_vitre.emission = Color(1.0, 0.6, 0.26)
	regler_nuit(0.0)
	add_to_group("cite_nuit")
	_bronze = Atelier._unie(Color(0.5, 0.34, 0.16), 0.38, 0.85)
	_vieux = Atelier._unie(Color(0.2, 0.37, 0.31), 0.7, 0.3)


## Le jour, les fenêtres ne font que rougeoyer ; la nuit, toute la cité s'allume (cycle_jour.gd).
func regler_nuit(n: float) -> void:
	_lueur.emission_energy_multiplier = 0.9 + 1.6 * n
	_vitre.emission_energy_multiplier = 0.012 + 1.94 * n


func _calcaire(teinte: Color, rond: float, algues: float, taille: float, c: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/engloutie.gdshader")
	m.set_shader_parameter("pierre", load(TEXTURES + "pierre_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + "pierre_normale.jpg"))
	m.set_shader_parameter("bruit", Atelier._nuages())
	m.set_shader_parameter("teinte", teinte)
	m.set_shader_parameter("centre", c)
	m.set_shader_parameter("rond", rond)
	m.set_shader_parameter("algues", algues)
	m.set_shader_parameter("taille", taille)
	return m


# --- Sol et collisions ------------------------------------------------------------

func _collisions() -> void:
	var corps := StaticBody3D.new()
	corps.name = "Plage"
	add_child(corps)
	for e: Array in ETAGES:
		var tour := CylinderShape3D.new()
		tour.radius = e[0]
		tour.height = e[1] + 6.0
		var f := CollisionShape3D.new()
		f.shape = tour
		f.position.y = (e[1] - 6.0) / 2.0
		corps.add_child(f)
	for e: Array in ESCALIERS:
		_rampe(_pied(e[0], e[1]), ETAGES[e[1]][1] - ETAGES[e[1] - 1][1])
		for s in [-1.0, 1.0]:
			_bloc(_pied(e[0], e[1]) * Vector3(s * (LARGE / 2.0 + 0.3), 1.3, -LONG / 2.0), Vector3(0.6, 3.6, LONG), "Pierre", rad_to_deg(_pied(e[0], e[1]).basis.get_euler().y))
	for a: float in CALES:
		_rampe(_cale(a), 3.2)
	for m: Array in MAISONS:
		var t := place(m[0], m[1])
		_bloc(t.origin + Vector3.UP * 3.0, Vector3(m[2], 6.4, m[3]), "Mur", rad_to_deg(t.basis.get_euler().y))
	for c: Array in CAMPANILES:
		var t := place(c[0], c[1])
		_bloc(t.origin + Vector3.UP * 4.0, Vector3(3.6, 8.4, 3.6), "Mur", rad_to_deg(t.basis.get_euler().y))
	for i in 8:
		_bloc(_colonne(i) + Vector3.UP * 3.0, Vector3(0.85, 6.0, 0.85), "Pierre")
	var f := place(FONTAINE[0], FONTAINE[1])
	_bloc(f.origin + Vector3.UP * 0.4, Vector3(4.4, 0.8, 4.4), "Pierre", 20.0)
	var g := place(FONDERIE[0], FONDERIE[1])
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [-3.2, 3.2]:
			_bloc(g * Vector3(x, 2.2, z), Vector3(0.7, 4.4, 0.7), "Pierre")
	_bloc(g * Vector3(-3.4, 1.3, -1.6), Vector3(2.8, 2.6, 2.8), "Pierre", rad_to_deg(g.basis.get_euler().y))
	_bloc(g * Vector3(3.1, 0.9, -0.4), Vector3(2.6, 1.8, 2.6), "Pierre")
	for i in 7:
		var t := _arche(i)
		for s in [-1.0, 1.0]:
			_bloc(t * Vector3(1.25 * s, 1.5, 0), Vector3(0.6, 3.0, 0.7), "Pierre", rad_to_deg(t.basis.get_euler().y))
	for e: Array in ETALS:
		var t := place(e[0], e[1])
		_bloc(t.origin + Vector3.UP * 0.5, Vector3(2.8, 1.0, 1.3), "Bois", rad_to_deg(t.basis.get_euler().y))
	for l: Array in LAMPES:
		_bloc(place(l[0], l[1]).origin + Vector3.UP, Vector3(0.25, 2.0, 0.25), "Fer")
	for c in get_children():
		if c is StaticBody3D and c != corps:
			c.add_to_group("modele_solide")


## Haut d'un escalier : l'étage d'arrivée est à z = 0, on descend vers +Z.
func _pied(angle: float, etage: int) -> Transform3D:
	var d := vers(angle)
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), d * (float(ETAGES[etage][0]) - 0.3 + LONG) + Vector3.UP * float(ETAGES[etage - 1][1]))


func _cale(angle: float) -> Transform3D:
	var d := vers(angle)
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), d * (float(ETAGES[0][0]) - 0.3 + LONG) + Vector3.UP * (float(ETAGES[0][1]) - 3.2))


## Pente solide sous les marches : pied à z = 0, haut à z = -LONG.
func _rampe(t: Transform3D, haut: float) -> void:
	var corps := StaticBody3D.new()
	corps.name = "Marches"
	var coin := ConvexPolygonShape3D.new()
	var l := LARGE / 2.0
	coin.points = PackedVector3Array([Vector3(-l, 0.02, 0), Vector3(l, 0.02, 0), Vector3(-l, haut, -LONG), Vector3(l, haut, -LONG), Vector3(-l, -1.0, 0), Vector3(l, -1.0, 0),
		Vector3(-l, -1.0, -LONG), Vector3(l, -1.0, -LONG)])
	var f := CollisionShape3D.new()
	f.shape = coin
	corps.add_child(f)
	corps.transform = t
	add_child(corps, true)


func _dallage() -> void:
	var cotes := 120
	var bas := -5.0
	for k in cotes:
		var u := Vector3(cos(TAU * k / cotes), 0, sin(TAU * k / cotes))
		var v := Vector3(cos(TAU * (k + 1) / cotes), 0, sin(TAU * (k + 1) / cotes))
		for i in ETAGES.size():
			var r: float = ETAGES[i][0]
			var y: float = ETAGES[i][1]
			var dedans: float = ETAGES[i + 1][0] if i + 1 < ETAGES.size() else 0.0
			var pas := maxi(1, int((r - dedans) / 5.0))
			for j in pas:
				var a := lerpf(r, dedans, float(j) / pas)
				var b := lerpf(r, dedans, float(j + 1) / pas)
				_a._quad(_pave, [u * a + Vector3.UP * y, v * a + Vector3.UP * y, v * b + Vector3.UP * y, u * b + Vector3.UP * y], Vector3.UP, [], [], true)
			# Mur de soutènement, avec un bandeau et une bordure.
			var pied: float = float(ETAGES[i - 1][1]) - 0.05 if i > 0 else bas  # un peu enfoui : sinon le mur et le sol partagent leurs normales
			for z: Array in [[r, pied, r, y - 0.42], [r, y - 0.42, r + 0.14, y - 0.36], [r + 0.14, y - 0.36, r + 0.14, y + 0.03], [r + 0.14, y + 0.03, r - 0.5, y + 0.03]]:
				var n: Vector3 = (u + v) * (z[3] - z[1]) - Vector3.UP * (z[2] - z[0]) * 2.0
				_a._quad(_pave if z[1] == pied else _mur, [u * z[0] + Vector3.UP * z[1], v * z[0] + Vector3.UP * z[1], v * z[2] + Vector3.UP * z[3], u * z[2] + Vector3.UP * z[3]], n, [], [], true)
	# Pied de la cité : éboulis et rochers couverts d'algues, sous l'eau et juste au ras.
	for k in 70:
		var a := TAU * k / 70.0 + _hasard.randf_range(-0.03, 0.03)
		if CALES.any(func(c: float) -> bool: return vers(c).angle_to(Vector3(cos(a), 0, sin(a))) < 0.09):
			continue
		var p := Vector3(cos(a), 0, sin(a)) * _hasard.randf_range(58.6, 61.4)
		var rocher := _poser(["namaqualand_boulder_04", "rock_moss_set_02"][k % 2], 0 if k % 2 == 0 else k % 3, p + Vector3.DOWN * _hasard.randf_range(1.0, 2.0), _hasard.randf() * 360.0, _hasard.randf_range(0.8, 2.0))
		rocher.material_override = _fonce
		rocher.visibility_range_end = 220.0


func _escaliers() -> void:
	var liste := []
	for e: Array in ESCALIERS:
		liste.append([_pied(e[0], e[1]), float(ETAGES[e[1]][1]) - float(ETAGES[e[1] - 1][1]), true])
	for a: float in CALES:
		liste.append([_cale(a), 3.2, false])
	for e: Array in liste:
		var t: Transform3D = e[0]
		var haut: float = e[1]
		var n := int(round(haut / (PAS_MARCHE * 0.5)))
		for i in n:
			var y := haut * (i + 1) / n
			var z := -LONG * i / n
			var fond := LONG / n * 1.5
			_dalle(_mur, Vector3(LARGE, 0.34, fond), t * _a._ici(Vector3(0, y - 0.17, z - fond / 2.0)))
		if not e[2]:
			continue
		for s in [-1.0, 1.0]:
			# Rampe de pierre pleine, boules de bronze aux deux bouts.
			var x: float = s * (LARGE / 2.0 + 0.3)
			for k in 4:
				var z0 := -LONG * k / 4.0
				var y0 := haut * (k + 1) / 4.0
				_dalle(_mur, Vector3(0.56, y0 + 0.75, LONG / 4.0), t * _a._ici(Vector3(x, (y0 + 0.75) / 2.0, z0 - LONG / 8.0)))
			for z: float in [-0.35, -LONG + 0.35]:
				var y := haut / 4.0 + 0.75 if z > -1.0 else haut + 0.75
				_a._tour(_bronze, [Vector2(0.17, 0), Vector2(0.17, 0.04), Vector2(0.11, 0.07), Vector2(0.11, 0.1), Vector2(0.2, 0.16), Vector2(0.255, 0.25), Vector2(0.27, 0.34), Vector2(0.255, 0.43), Vector2(0.2, 0.52), Vector2(0.1, 0.59), Vector2(0.05, 0.61), Vector2(0.035, 0.68), Vector2(0, 0.74)], t * _a._ici(Vector3(x, y, z)), 24)


# --- Maisons ----------------------------------------------------------------------

func _maisons_basses() -> void:
	for m: Array in MAISONS:
		if m[1] > 35.0:
			_maison(place(m[0], m[1]), m)


func _maisons_hautes() -> void:
	for m: Array in MAISONS:
		if m[1] < 35.0:
			_maison(place(m[0], m[1]), m)


## Une maison de fondeur : murs blancs, corniche, baies en plein cintre éclairées, porte peinte, toit de bronze. Façade vers +Z.
func _maison(t: Transform3D, f: Array) -> void:
	var l: float = f[2] / 2.0
	var p: float = f[3] / 2.0
	var etages: int = f[4]
	var haut := 3.1 * etages + 0.5
	var k := _hasard.randi() % 3
	_a._boite(_mur, Vector3(l * 2.0, haut + 0.4, p * 2.0), t * _a._ici(Vector3(0, haut / 2.0 - 0.2, 0)))
	_dalle(_fonce, Vector3(l * 2.0 + 0.3, 0.7, p * 2.0 + 0.3), t * _a._ici(Vector3(0, 0.2, 0)))
	for e in range(1, etages):
		_dalle(_mur, Vector3(l * 2.0 + 0.24, 0.22, p * 2.0 + 0.24), t * _a._ici(Vector3(0, 3.1 * e + 0.25, 0)))
	_dalle(_mur, Vector3(l * 2.0 + 0.5, 0.26, p * 2.0 + 0.5), t * _a._ici(Vector3(0, haut - 0.05, 0)))
	# Chaînes d'angle.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for i in int(haut / 0.55):
				var large := 0.62 if i % 2 else 0.42
				_dalle(_mur, Vector3(large, 0.5, 1.04 - large), t * _a._ici(Vector3(sx * (l - large / 2.0 + 0.06), 0.8 + 0.55 * i, sz * (p - 0.52 + large / 2.0 + 0.06))))
	# Façade : une porte, des baies ; une baie par étage sur les côtés.
	var porte := _hasard.randf_range(-0.3, 0.3) * l
	_porte(t * _a._ici(Vector3(porte, 0, p)), k)
	for s in [-1.0, 1.0]:
		var x: float = s * l * 0.66
		if absf(x - porte) > 1.35:
			_baie(t * _a._ici(Vector3(x, 1.35, p)), 0.8, 1.05, k)
		for e in etages:
			_baie(t * Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(s * l, 1.35 + 3.1 * e, 0.2)), 0.85, 1.05, k)
	for e in range(1, etages):
		for i in (3 if l > 3.2 else 2):
			_baie(t * _a._ici(Vector3((i - (1.0 if l > 3.2 else 0.5)) * l * 0.66 * (1.0 if l > 3.2 else 1.3), 1.25 + 3.1 * e, p)), 0.85, 1.15, k)
	match f[5]:
		"dome": _dome(t * _a._ici(Vector3(0, haut, 0)), minf(l, p) * 0.94, _toits[k])
		"pans": _pans(t * _a._ici(Vector3(0, haut + 0.06, 0)), l + 0.55, p + 0.55, 1.9, _toits[k])
		"tour":
			_a._boite(_mur, Vector3(3.0, 2.6, 3.0), t * _a._ici(Vector3(0, haut + 1.2, 0)))
			_dalle(_mur, Vector3(3.4, 0.24, 3.4), t * _a._ici(Vector3(0, haut + 2.5, 0)))
			_baie(t * _a._ici(Vector3(0, haut + 0.75, 1.5)), 0.8, 1.0, k)
			_dome(t * _a._ici(Vector3(0, haut + 2.6, 0)), 1.5, _toits[k])
			for s in [-1.0, 1.0]:
				_a._tour(_bronze, [Vector2(0.1, 0), Vector2(0.17, 0.12), Vector2(0.1, 0.3), Vector2(0, 0.42)], t * _a._ici(Vector3(s * (l - 0.1), haut + 0.06, p - 0.1)), 10)


## Coupole de bronze côtelée et son épi : une petite cloche.
func _dome(t: Transform3D, r: float, m: Material) -> void:
	var tambour := 0.7
	_a._tour(_mur, [Vector2(r, 0), Vector2(r, tambour), Vector2(r + 0.14, tambour + 0.06), Vector2(r + 0.14, tambour + 0.2), Vector2(r - 0.05, tambour + 0.22)], t, 24)
	var cotes := 24
	var rangs := 9
	var point := func(i: int, j: int) -> Vector3:
		var b := j / float(rangs) * PI / 2.0
		var a := TAU * i / cotes
		return Vector3(cos(a) * cos(b) * r, tambour + 0.2 + sin(b) * r * 1.02 + pow(sin(b), 6.0) * r * 0.12, sin(a) * cos(b) * r)
	for i in cotes:
		for j in rangs:
			var q := [t * point.call(i, j), t * point.call(i + 1, j), t * point.call(i + 1, j + 1), t * point.call(i, j + 1)]
			var arc := TAU * r / cotes
			var y0 := (rangs - j) / float(rangs) * r * 1.6
			var y1 := (rangs - j - 1) / float(rangs) * r * 1.6
			var a := TAU * (i + 0.5) / cotes
			_a._quad(m, q, t.basis * Vector3(cos(a), 0.6 + j * 0.3, sin(a)), [Vector2(i * arc, y0), Vector2((i + 1) * arc, y0), Vector2((i + 1) * arc, y1), Vector2(i * arc, y1)], [], true)
	for i in 8:
		var a := TAU * i / 8.0
		var avant := Vector3.ZERO
		for j in rangs + 1:
			var b := j / float(rangs) * PI / 2.0
			var ici := t * (Vector3(cos(a) * cos(b), 0, sin(a) * cos(b)) * (r + 0.03) + Vector3.UP * (tambour + 0.22 + sin(b) * r * 1.02 + pow(sin(b), 6.0) * r * 0.12))
			if j > 0:
				_a._tube(_vieux, avant, ici, 0.055, 0.055, 6)
			avant = ici
	_a._tour(_bronze, [Vector2(0.22, 0), Vector2(0.24, 0.05), Vector2(0.19, 0.16), Vector2(0.14, 0.4), Vector2(0.06, 0.5), Vector2(0.03, 0.62), Vector2(0.025, 1.1), Vector2(0, 1.2)],
		t * _a._ici(Vector3(0, tambour + 0.2 + r * 1.1, 0)), 12)


## Toit à quatre pans en écailles de bronze ; l et p = demi-largeur et demi-profondeur.
func _pans(t: Transform3D, l: float, p: float, h: float, m: Material) -> void:
	var faite := l - p * 0.8
	for s in [-1.0, 1.0]:
		var pente := Vector2(p, h).length()
		_a._quad(m, [t * Vector3(-l, 0, s * p), t * Vector3(l, 0, s * p), t * Vector3(faite, h, 0), t * Vector3(-faite, h, 0)], t.basis * Vector3(0, 1, s),
			[Vector2(-l, pente), Vector2(l, pente), Vector2(faite, 0), Vector2(-faite, 0)])
		var cote := Vector2(l - faite, h).length()
		_a._quad(m, [t * Vector3(s * l, 0, -p), t * Vector3(s * l, 0, p), t * Vector3(s * faite, h, 0.01), t * Vector3(s * faite, h, -0.01)], t.basis * Vector3(s, 1, 0),
			[Vector2(-p, cote), Vector2(p, cote), Vector2(0.01, 0), Vector2(-0.01, 0)])
		for z in [-1.0, 1.0]:
			_a._tube(_vieux, t * Vector3(s * l, 0.02, z * p), t * Vector3(s * faite, h + 0.02, 0), 0.07, 0.06, 7)
		_a._tour(_bronze, [Vector2(0.09, 0), Vector2(0.14, 0.12), Vector2(0.05, 0.3), Vector2(0.03, 0.5), Vector2(0, 0.62)], t * _a._ici(Vector3(s * faite, h, 0)), 9)
	_a._tube(_vieux, t * Vector3(-faite, h + 0.03, 0), t * Vector3(faite, h + 0.03, 0), 0.09, 0.09, 8)
	_a._boite(_fonce, Vector3(l * 2.0 - 0.1, 0.08, p * 2.0 - 0.1), t * _a._ici(Vector3(0, -0.03, 0)))


## Arc de claveaux de demi-ouverture `r`, posé à la hauteur `y`.
func _arc(t: Transform3D, r: float, y: float, gros: float, saillie: float, m: Material) -> void:
	var n := 9
	for i in n:
		var a := PI * (i + 0.5) / n
		var long := PI * (r + gros / 2.0) / n * 0.97
		var plus := 0.07 if i == n / 2 else 0.0
		_dalle(m, Vector3(gros + plus, saillie + plus, long), t * Transform3D(Basis(Vector3(cos(a), sin(a), 0), Vector3(0, 0, 1), Vector3(sin(a), -cos(a), 0)),
			Vector3(cos(a) * (r + gros / 2.0), y + sin(a) * (r + gros / 2.0), 0.0)))


## Le plein d'une baie cintrée, à plat dans le mur.
func _plein(t: Transform3D, r: float, y: float, bas: float, z: float, m: Material) -> void:
	_a._quad(m, [t * Vector3(-r, bas, z), t * Vector3(r, bas, z), t * Vector3(r, y, z), t * Vector3(-r, y, z)], t.basis.z)
	for i in 10:
		var a := PI * i / 10.0
		var b := PI * (i + 1) / 10.0
		var c := Vector3(0, y, z)
		_a._quad(m, [t * c, t * (c + Vector3(cos(a), sin(a), 0) * r), t * (c + Vector3(cos(b), sin(b), 0) * r), t * (c + Vector3(0, 0.001, 0))], t.basis.z)


## Fenêtre cintrée, allumée une fois sur trois ou presque, barreaux de bronze et volets.
func _baie(t: Transform3D, large: float, haut: float, k: int) -> void:
	var r := large / 2.0
	var allumee := _hasard.randf() < 0.62
	_plein(t, r, haut, 0.0, 0.02, _vitre if allumee else Atelier._unie(Color(0.035, 0.05, 0.055), 0.12, 0.0))
	_arc(t, r, haut, 0.17, 0.2, _mur)
	for s in [-1.0, 1.0]:
		_dalle(_mur, Vector3(0.17, haut, 0.2), t * _a._ici(Vector3(s * (r + 0.085), haut / 2.0, 0)))
		_a._tube(_vieux, t * Vector3(s * r * 0.36, 0, 0.05), t * Vector3(s * r * 0.36, haut + r * 0.9, 0.05), 0.016, 0.016, 5)
	_a._tube(_vieux, t * Vector3(-r, haut * 0.55, 0.05), t * Vector3(r, haut * 0.55, 0.05), 0.016, 0.016, 5)
	_a._tube(_vieux, t * Vector3(-r, haut, 0.05), t * Vector3(r, haut, 0.05), 0.02, 0.02, 5)
	_dalle(_mur, Vector3(large + 0.5, 0.13, 0.34), t * _a._ici(Vector3(0, -0.06, 0.05)))
	if _hasard.randf() < 0.5:
		var peint := _peinture(k)
		for s in [-1.0, 1.0]:
			var v := t * Transform3D(Basis(Vector3.UP, s * 0.14), Vector3(s * (r + 0.17 + large * 0.27), haut / 2.0, 0.1))
			_a._boite(peint, Vector3(large * 0.5, haut, 0.045), v)
			for y: float in [-0.3, 0.3]:
				_a._boite(_vieux, Vector3(large * 0.5, 0.05, 0.02), v * _a._ici(Vector3(0, y * haut, 0.03)))


func _peinture(k: int) -> StandardMaterial3D:
	return Atelier._boiserie([Color(0.32, 0.62, 0.78), Color(1.0, 0.5, 0.34), Color(0.95, 0.78, 0.42)][k])


func _porte(t: Transform3D, k: int) -> void:
	var r := 0.62
	var y := 1.72
	_plein(t, r, y, 0.0, 0.03, _peinture(k))
	for i in 5:
		var x := -r + r * 2.0 * i / 4.0
		_a._boite(Atelier._unie(Color(0.05, 0.04, 0.035), 0.9, 0.0), Vector3(0.018, y, 0.02), t * _a._ici(Vector3(x, y / 2.0, 0.035)))
	for h: float in [0.5, 1.45]:
		_a._boite(_vieux, Vector3(r * 1.8, 0.07, 0.025), t * _a._ici(Vector3(0, h, 0.05)))
	# Heurtoir en forme de cloche.
	_a._tour(_bronze, [Vector2(0.085, 0), Vector2(0.09, 0.015), Vector2(0.06, 0.1), Vector2(0.03, 0.14), Vector2(0, 0.15)], t * _a._ici(Vector3(0.24, 0.98, 0.1)), 10)
	_arc(t, r, y, 0.24, 0.34, _mur)
	for s in [-1.0, 1.0]:
		_dalle(_mur, Vector3(0.24, y, 0.34), t * _a._ici(Vector3(s * (r + 0.12), y / 2.0, 0)))
	for i in 2:
		_dalle(_fonce, Vector3(1.9 + 0.5 * i, 0.16, 0.5 + 0.4 * i), t * _a._ici(Vector3(0, 0.24 - 0.16 * i, 0.3 + 0.18 * i)))
	# Lampe au-dessus de la porte : elle ne s'est jamais éteinte.
	var bout := t * Vector3(0.0, y + r + 0.62, 0.5)
	_a._tube(_bronze, t * Vector3(0, y + r + 0.72, 0), bout + Vector3.UP * 0.1, 0.022, 0.018, 6)
	_globe(bout, 0.13)


## Globe de verre soufflé dans sa cage de bronze.
func _globe(p: Vector3, r: float) -> void:
	_a._tour(_lueur, [Vector2(0, -r), Vector2(r * 0.38, -r * 0.92), Vector2(r * 0.7, -r * 0.7), Vector2(r * 0.92, -r * 0.38), Vector2(r, 0), Vector2(r * 0.92, r * 0.38), Vector2(r * 0.7, r * 0.7), Vector2(0, r)], _a._ici(p), 16)
	_a._tour(_bronze, [Vector2(r * 0.8, r * 0.62), Vector2(r * 0.95, r * 0.75), Vector2(r * 0.5, r * 1.25), Vector2(0, r * 1.6)], _a._ici(p), 10)
	for i in 4:
		var d := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0)) * r * 1.06
		_a._tube(_bronze, p + d * 0.8 + Vector3.UP * r * 0.7, p + d, r * 0.09, r * 0.09, 4)
		_a._tube(_bronze, p + d, p + Vector3.DOWN * r * 1.1, r * 0.09, r * 0.09, 4)


# --- En haut : le clocher et les sept arches --------------------------------------

func _colonne(i: int) -> Vector3:
	var a := TAU * (i + 0.5) / 8.0
	return Vector3(cos(a) * 4.1, ETAGES[2][1] + 0.5, sin(a) * 4.1)


func _clocher() -> void:
	var sol: float = ETAGES[2][1]
	var o := _a._ici(Vector3(0, sol, 0))
	for i in 3:
		_a._tour(_mur, [Vector2(5.9 - 0.45 * i, -0.2), Vector2(5.9 - 0.45 * i, 0.14 + 0.17 * i), Vector2(5.86 - 0.45 * i, 0.17 + 0.17 * i), Vector2(0, 0.171 + 0.17 * i)], o, 48)
	for i in 8:
		var c := _colonne(i)
		_a._tour(_mur, [Vector2(0.62, 0), Vector2(0.62, 0.2), Vector2(0.5, 0.26), Vector2(0.54, 0.36), Vector2(0.44, 0.44), Vector2(0.46, 1.6), Vector2(0.38, 6.0), Vector2(0.42, 6.05), Vector2(0.4, 6.12),
			Vector2(0.62, 6.45), Vector2(0.62, 6.6)], _a._ici(c), 18)
		for h: float in [1.0, 5.6]:
			_a._tour(_bronze, [Vector2(0.47, h - 0.09), Vector2(0.5, h - 0.05), Vector2(0.5, h + 0.05), Vector2(0.44, h + 0.09)], _a._ici(c), 18)
	var y := 7.1
	_a._tour(_mur, [Vector2(3.4, y), Vector2(4.8, y), Vector2(4.8, y + 0.4), Vector2(4.9, y + 0.45), Vector2(4.9, y + 0.95), Vector2(5.2, y + 1.1), Vector2(5.2, y + 1.3), Vector2(3.4, y + 1.35)], o, 48)
	_a._tour(_mur, [Vector2(3.4, y + 1.35), Vector2(3.4, y)], o, 48)
	# La frise : une vague de bronze qui court tout autour.
	var avant := Vector3.ZERO
	for i in 193:
		var a := TAU * i / 192.0
		var ici := Vector3(cos(a) * 4.93, sol + y + 0.7 + 0.13 * sin(a * 24.0), sin(a) * 4.93)
		if i > 0:
			_a._tube(_bronze, avant, ici, 0.045, 0.045, 5)
		avant = ici
	_dome(o * _a._ici(Vector3(0, y + 1.2, 0)), 4.5, _toits[1])
	# Le lanternon, tout en haut : c'est lui qu'on voit remonter le premier.
	var l := o * _a._ici(Vector3(0, y + 1.2 + 0.7 + 4.5 * 1.12, 0))
	_a._tour(_mur, [Vector2(0.9, -0.3), Vector2(0.9, 0.2), Vector2(0.7, 0.25)], l, 20)
	for i in 6:
		var d := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.6
		_a._tube(_bronze, l * d, l * (d + Vector3.UP * 1.9), 0.06, 0.05, 7)
	_globe(l.origin + Vector3.UP * 1.0, 0.42)
	_a._tour(_toits[2], [Vector2(0.85, 1.85), Vector2(0.7, 2.1), Vector2(0.2, 2.7), Vector2(0.05, 3.4), Vector2(0, 4.6)], l, 16)
	# La charpente qui porte la Mère-Cloche.
	for a: float in [0.0, PI / 2.0]:
		var d := Vector3(cos(a), 0, sin(a)) * 3.6
		_a._poutre(_bois(0.5), o.origin + Vector3.UP * (y + 0.3) - d, o.origin + Vector3.UP * (y + 0.3) + d, 0.4, 0.45)
	_a._tube(_bronze, o.origin + Vector3.UP * (y + 0.2), o.origin + Vector3.UP * 6.45, 0.16, 0.16, 12)


## Campaniles élancés : fûts carrés à arcades aveugles, chambre ouverte, coupole ; deux sont brisés, leurs blocs au pied.
func _campaniles() -> void:
	for c: Array in CAMPANILES:
		var t := place(c[0], c[1])
		var etages: int = c[2]
		var l := 1.5
		_dalle(_fonce, Vector3(3.8, 0.9, 3.8), t * _a._ici(Vector3(0, 0.3, 0)))
		var haut := 3.4 * maxi(etages, 2)
		_a._boite(_mur, Vector3(l * 2.0, haut + 0.4, l * 2.0), t * _a._ici(Vector3(0, haut / 2.0, 0)))
		for e in maxi(etages, 2):
			_dalle(_mur, Vector3(l * 2.0 + 0.34, 0.26, l * 2.0 + 0.34), t * _a._ici(Vector3(0, 3.4 * (e + 1), 0)))
			for q in 4:
				var face := t * Transform3D(Basis(Vector3.UP, q * PI / 2.0), Vector3(sin(q * PI / 2.0), 0, cos(q * PI / 2.0)) * l + Vector3.UP * (3.4 * e + 1.1))
				if e > 0:
					_baie(face, 0.7, 1.25, 1)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_dalle(_mur, Vector3(0.46, 3.1, 0.46), t * _a._ici(Vector3(sx * (l - 0.14), 3.4 * e + 1.7, sz * (l - 0.14))))
		if etages == 0:
			# Brisé : dents de pierre au sommet, blocs tombés au pied.
			for i in 14:
				var a := TAU * i / 14.0
				var h := _hasard.randf_range(0.3, 2.6) * (0.6 + 0.5 * cos(a))
				if h > 0.25:
					_dalle(_mur, Vector3(0.75, h, 0.62), t * Transform3D(Basis(Vector3.UP, _hasard.randf_range(-0.1, 0.1)), Vector3(clampf(cos(a) * 1.9, -1.15, 1.15), haut + h / 2.0, clampf(sin(a) * 1.9, -1.15, 1.15))))
			for i in 9:
				var a := _hasard.randf() * TAU
				var gros := _hasard.randf_range(0.35, 0.85)
				_dalle(_mur, Vector3(gros * 1.4, gros, gros), t * Transform3D(Basis.from_euler(Vector3(_hasard.randf_range(-0.4, 0.4), a, _hasard.randf_range(-0.4, 0.4))),
					Vector3(cos(a), 0, sin(a)) * _hasard.randf_range(2.3, 3.6) + Vector3.UP * gros * 0.35))
			continue
		# La chambre des cloches, vide, ouverte aux quatre vents.
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_dalle(_mur, Vector3(0.62, 2.6, 0.62), t * _a._ici(Vector3(sx * (l - 0.24), haut + 1.4, sz * (l - 0.24))))
		for q in 4:
			_arc(t * Transform3D(Basis(Vector3.UP, q * PI / 2.0), Vector3(sin(q * PI / 2.0), 0, cos(q * PI / 2.0)) * (l - 0.1) + Vector3.UP * haut), 0.95, 1.7, 0.26, 0.4, _mur)
		_dalle(_mur, Vector3(l * 2.0 + 0.5, 0.34, l * 2.0 + 0.5), t * _a._ici(Vector3(0, haut + 2.85, 0)))
		_globe(t * Vector3(0, haut + 1.3, 0), 0.3)
		_dome(t * _a._ici(Vector3(0, haut + 2.95, 0)), 1.42, _toits[etages % 3])


func _arche(i: int) -> Transform3D:
	return place(360.0 * i / 7.0 + 25.7, 19.3)


## Les sept arches d'où l'on a décroché les cloches. Sous chacune, l'anneau vide.
func _arches() -> void:
	for i in 7:
		var t := _arche(i)
		for s in [-1.0, 1.0]:
			_dalle(_fonce, Vector3(0.9, 0.34, 0.95), t * _a._ici(Vector3(s * 1.25, 0.15, 0)))
			_dalle(_mur, Vector3(0.6, 2.7, 0.66), t * _a._ici(Vector3(s * 1.25, 1.6, 0)))
			_dalle(_mur, Vector3(0.8, 0.2, 0.86), t * _a._ici(Vector3(s * 1.25, 3.0, 0)))
		_arc(t, 0.95, 3.1, 0.55, 0.66, _mur)
		_a._tube(_bronze, t * Vector3(0, 4.1, 0), t * Vector3(0, 3.72, 0), 0.05, 0.05, 8)
		var avant := t * Vector3(0.13, 3.6, 0)
		for k in range(1, 15):
			var a := TAU * k / 14.0
			var ici := t * Vector3(0.13 * cos(a), 3.6 + 0.13 * sin(a), 0)
			_a._tube(_bronze, avant, ici, 0.026, 0.026, 6)
			avant = ici
		# Plaque gravée : le rang de la cloche, en points de bronze.
		_a._boite(_vieux, Vector3(0.5, 0.3, 0.03), t * _a._ici(Vector3(1.25, 1.7, 0.34)))
		for k in i + 1:
			_a._tour(_bronze, [Vector2(0.022, 0), Vector2(0.015, 0.02), Vector2(0, 0.024)], t * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(1.25 + 0.06 * (k - i / 2.0), 1.7, 0.355)), 8)


func _poser_cloche() -> void:
	cloche = Cloche.new()
	cloche.name = "MereCloche"
	cloche.nom = "la Mère-Cloche"
	cloche.rang = 0
	cloche.cadre = "nue"
	cloche.taille = 2.7
	cloche.distance_interaction = 7.8
	cloche.position = Vector3(0, ETAGES[2][1] + 6.3, 0)
	cloche.verrou = "La Mère-Cloche. Son bronze est tiède. Ce n'est pas encore le moment."
	add_child(cloche)


## La cloche se fend et tombe, penchée, sur les dalles ; `doucement` = on la voit tomber.
func briser(doucement := false) -> void:
	if cloche.has_meta("brisee"):
		return
	cloche.set_meta("brisee", true)
	var pose := Vector3(0.3, ETAGES[2][1] + 0.5 + 2.55, 0)
	var fente := MeshInstance3D.new()
	var trace := Atelier.new()
	var noir := Atelier._unie(Color(0.01, 0.008, 0.006), 1.0, 0.0)
	var avant := Vector3(0.0, -0.2, 0.36)
	for i in 9:
		var u := (i + 1) / 9.0
		var ici := Vector3(0.05 * sin(i * 2.3), -0.2 - 0.95 * u, lerpf(0.36, 0.66, u * u))
		trace._tube(noir, avant, ici, 0.012 + 0.012 * u, 0.012 + 0.014 * u, 5)
		avant = ici
	fente.mesh = trace._fondre()
	cloche.add_child(fente)
	if not doucement:
		cloche.position = pose
		cloche.rotation = Vector3(0.12, 0.4, 0.16)
		return
	var chute := create_tween()
	chute.tween_property(cloche, "position", pose, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	chute.parallel().tween_property(cloche, "rotation", Vector3(0.12, 0.4, 0.16), 0.75)
	chute.tween_callback(func() -> void:
		Sons.jouer("explosion", cloche.global_position)
		load("res://scripts/effets.gd").poussiere(get_tree().current_scene, to_global(Vector3(0, ETAGES[2][1] + 0.6, 0)), 30, 1.6))


# --- La fonderie d'Avoine ---------------------------------------------------------

func _fonderie() -> void:
	var g := place(FONDERIE[0], FONDERIE[1])
	_dalle(_fonce, Vector3(14.4, 0.3, 8.4), g * _a._ici(Vector3(0, -0.02, 0)))
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [-3.2, 3.2]:
			_dalle(_mur, Vector3(0.9, 0.5, 0.9), g * _a._ici(Vector3(x, 0.35, z)))
			_dalle(_mur, Vector3(0.62, 3.8, 0.62), g * _a._ici(Vector3(x, 2.3, z)))
			_dalle(_mur, Vector3(0.95, 0.28, 0.95), g * _a._ici(Vector3(x, 4.25, z)))
	for z: float in [-3.2, 3.2]:
		_a._poutre(_bois(0.55), g * Vector3(-7.0, 4.55, z), g * Vector3(7.0, 4.55, z), 0.34, 0.36)
	for x: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		_a._poutre(_bois(0.5), g * Vector3(x, 4.7, -3.9), g * Vector3(x, 4.7, 3.9), 0.24, 0.28)
	_pans(g * _a._ici(Vector3(0, 4.9, 0)), 7.7, 4.6, 2.6, _toits[0])
	# Le four : une coupole de pierre, sa gueule rouge, son creuset.
	var four := g * _a._ici(Vector3(-3.4, 0.1, -1.6))
	_a._tour(_fonce, [Vector2(1.5, 0), Vector2(1.5, 1.1), Vector2(1.6, 1.15), Vector2(1.6, 1.3), Vector2(1.4, 1.4), Vector2(1.2, 2.0), Vector2(0.75, 2.5), Vector2(0.5, 2.7), Vector2(0.46, 6.6), Vector2(0.6, 6.7),
		Vector2(0.6, 6.95), Vector2(0.36, 7.0)], four, 26)
	var gueule := four * _a._ici(Vector3(0, 0.35, 1.5))
	_plein(gueule, 0.42, 0.4, 0.0, 0.06, Atelier._unie(Color(1.0, 0.3, 0.05), 1.0, 0.0, 3.0))
	_arc(gueule, 0.42, 0.4, 0.2, 0.3, _mur)
	_a._tour(Atelier._unie(Color(0.1, 0.085, 0.08), 0.6, 0.5), [Vector2(0.3, 0), Vector2(0.42, 0.1), Vector2(0.46, 0.6), Vector2(0.52, 0.64), Vector2(0.52, 0.7), Vector2(0.4, 0.68), Vector2(0.38, 0.56)],
		g * _a._ici(Vector3(-0.6, 0.12, -1.0)), 18)
	_a._tour(Atelier._unie(Color(1.0, 0.5, 0.12), 1.0, 0.0, 3.0), [Vector2(0.4, 0.6), Vector2(0, 0.61)], g * _a._ici(Vector3(-0.6, 0.12, -1.0)), 18)
	# Une cloche inachevée dans sa fosse : le moule de terre à demi cassé.
	var terre := Atelier._unie(Color(0.36, 0.22, 0.14), 0.95, 0.0)
	var fosse := g * _a._ici(Vector3(3.1, 0.12, -0.4))
	_a._tour(_fonce, [Vector2(1.7, 0), Vector2(1.7, 0.3), Vector2(1.4, 0.34), Vector2(1.4, 0.05)], fosse, 26)
	_a._tour(_bronze, [Vector2(0.95, 0.1), Vector2(1.03, 0.16), Vector2(0.94, 0.36), Vector2(0.8, 0.8), Vector2(0.66, 1.4), Vector2(0.6, 1.62), Vector2(0.4, 1.8), Vector2(0, 1.86)], fosse, 30)
	for i in 13:
		var a := TAU * i / 26.0 + 2.6
		for j in 4:
			if j == 3 and i % 3 != 1 or _hasard.randf() < 0.12:
				continue
			var y := 0.1 + 0.42 * j
			var r := lerpf(1.18, 0.88, j / 3.0)
			_dalle(terre, Vector3(0.16, 0.42, 0.3 * r), fosse * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * r, y + 0.2, sin(a) * r)))
	# Palan au-dessus de la fosse, ancres à refondre, lingots.
	_a._tube(Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6), g * Vector3(3.1, 4.6, -0.4), g * Vector3(3.1, 2.3, -0.4), 0.03, 0.03, 6)
	_a._tour(_bois(0.6), [Vector2(0, 0), Vector2(0.17, 0.03), Vector2(0.17, 0.2), Vector2(0, 0.23)], g * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(3.1, 3.1, -0.5)), 12)
	for i in 5:
		_ancre(g * Vector3(-6.4 + 0.75 * i, 0.12, 2.4 + 0.25 * (i % 2)))
	for i in 9:
		_dalle(_bronze, Vector3(0.5, 0.13, 0.2), g * Transform3D(Basis(Vector3.UP, 0.08 * (i % 3) + (PI / 2.0 if i / 3 % 2 else 0.0)), Vector3(5.6 + (0.0 if i / 3 % 2 else 0.24 * (i % 3 - 1)), 0.2 + 0.14 * (i / 3), 2.2 + (0.24 * (i % 3 - 1) if i / 3 % 2 else 0.0))))
	# Petites cloches d'essai pendues à une tringle.
	_a._tube(_vieux, g * Vector3(0.4, 3.3, 3.2), g * Vector3(5.7, 3.3, 3.2), 0.03, 0.03, 6)
	for i in 7:
		var e := 0.62 - 0.06 * i
		var p := Vector3(1.0 + 0.68 * i, 3.26, 3.2)
		_a._tour(_bronze, [Vector2(0.34, -0.62), Vector2(0.36, -0.58), Vector2(0.29, -0.4), Vector2(0.21, -0.1), Vector2(0.1, 0.0), Vector2(0.03, 0.02), Vector2(0.03, 0.12)],
			g * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), p + Vector3.DOWN * 0.08), 16)


# --- Vie des quais ----------------------------------------------------------------

func _lampadaires() -> void:
	for l: Array in LAMPES:
		var t := place(l[0], l[1])
		_a._tour(_vieux, [Vector2(0.24, 0), Vector2(0.24, 0.12), Vector2(0.14, 0.2), Vector2(0.11, 0.5), Vector2(0.06, 0.62), Vector2(0.05, 2.7), Vector2(0.1, 2.76), Vector2(0.03, 2.84)], t, 12)
		_a._tube(_bronze, t * Vector3(0, 2.8, 0), t * Vector3(0, 3.0, 0), 0.03, 0.03, 6)
		_globe(t * Vector3(0, 3.16, 0), 0.2)
	# Guirlandes de clochettes entre les lampadaires du marché et des escaliers.
	for paire: Array in [[0, 1], [13, 14], [5, 6], [10, 11]]:
		var a: Vector3 = place(LAMPES[paire[0]][0], LAMPES[paire[0]][1]) * Vector3(0, 2.8, 0)
		var b: Vector3 = place(LAMPES[paire[1]][0], LAMPES[paire[1]][1]) * Vector3(0, 2.8, 0)
		_a._cordage(a, b, 0.014, 0.6)
		for i in range(1, 12):
			var p := a.lerp(b, i / 12.0) + Vector3.DOWN * 0.6 * sin(PI * i / 12.0)
			_a._tour(_bronze, [Vector2(0.066, -0.17), Vector2(0.076, -0.172), Vector2(0.066, -0.145), Vector2(0.052, -0.11), Vector2(0.045, -0.065), Vector2(0.036, -0.035), Vector2(0.015, -0.018), Vector2(0.01, 0), Vector2(0, 0.012)], _a._ici(p), 16)


func _lumieres() -> void:
	for l: Array in LAMPES:
		if l[2] == 1:
			_eclairage(place(l[0], l[1]) * Vector3(0, 3.1, 0), Color(1.0, 0.7, 0.38), 1.3, 9.0)
	_eclairage(place(FONDERIE[0], FONDERIE[1]) * Vector3(-1.8, 1.6, 0.6), Color(1.0, 0.42, 0.14), 2.6, 10.0)
	_eclairage(Vector3(0, ETAGES[2][1] + 2.2, 0), Color(1.0, 0.72, 0.4), 1.8, 11.0)


func _eclairage(p: Vector3, c: Color, force: float, portee: float) -> void:
	var o := OmniLight3D.new()
	o.light_color = c
	o.light_energy = force
	o.omni_range = portee
	o.distance_fade_enabled = true
	o.distance_fade_begin = 45.0
	o.distance_fade_length = 12.0
	o.position = p
	add_child(o)


func _marche() -> void:
	var f := place(FONTAINE[0], FONTAINE[1])
	_a._tour(_mur, [Vector2(2.5, -0.1), Vector2(2.5, 0.2), Vector2(2.3, 0.24), Vector2(2.3, 0.72), Vector2(2.42, 0.78), Vector2(2.42, 0.9), Vector2(2.02, 0.9), Vector2(2.0, 0.3), Vector2(0, 0.3)], f, 36)
	var onde := StandardMaterial3D.new()
	onde.albedo_color = Color(0.05, 0.13, 0.13)
	onde.roughness = 0.05
	onde.normal_enabled = true
	onde.normal_texture = VAGUES
	onde.normal_scale = 0.4
	onde.uv1_triplanar = true
	onde.uv1_scale = Vector3.ONE * 0.6
	_a._tour(onde, [Vector2(2.03, 0.72), Vector2(0, 0.721)], f, 36)
	# La vague de bronze, qui porte une cloche au creux de la main.
	for i in 5:
		var a := TAU * i / 5.0
		var avant := f * Vector3(cos(a) * 0.85, 0.3, sin(a) * 0.85)
		for k in range(1, 15):
			var u := k / 14.0
			var b := a + u * 2.4
			var r := 0.85 * (1.0 - u * 0.62) + 0.5 * maxf(u - 0.72, 0.0)
			var ici := f * Vector3(cos(b) * r, 0.3 + 2.0 * u - 1.6 * pow(maxf(u - 0.75, 0.0), 1.2), sin(b) * r)
			_a._tube(_bronze, avant, ici, 0.17 * (1.1 - u), 0.17 * (1.1 - u - 0.07), 8)
			avant = ici
	_a._tour(_bronze, [Vector2(0.3, 1.72), Vector2(0.32, 1.76), Vector2(0.24, 2.0), Vector2(0.17, 2.22), Vector2(0, 2.32)], f, 18)
	var toiles := [Color(0.2, 0.42, 0.5), Color(0.72, 0.33, 0.22), Color(0.78, 0.6, 0.3)]
	for i in ETALS.size():
		var t := place(ETALS[i][0], ETALS[i][1])
		_a._boite(_bois(0.8), Vector3(2.8, 0.08, 1.2), t * _a._ici(Vector3(0, 0.92, 0)))
		for x: float in [-1.25, 1.25]:
			for z: float in [-0.5, 0.5]:
				_a._poutre(_bois(0.6), t * Vector3(x, 0, z), t * Vector3(x, 0.92, z), 0.09, 0.09)
			_a._poutre(_bois(0.6), t * Vector3(x, 0.9, -0.6), t * Vector3(x, 2.6, -0.6), 0.08, 0.08)
			_a._poutre(_bois(0.6), t * Vector3(x, 0.9, 0.75), t * Vector3(x, 2.15, 0.75), 0.08, 0.08)
		var rayee := _toile(toiles[i])
		var claire := _toile(Color(0.7, 0.66, 0.56))
		for k in 10:
			var x0 := -1.5 + 0.3 * k
			var m := rayee if k % 2 else claire
			for s: Array in [[2.64, -0.75, 2.34, 0.15], [2.34, 0.15, 2.12, 1.0], [2.12, 1.0, 1.9, 1.04]]:
				_a._quad(m, [t * Vector3(x0, s[0], s[1]), t * Vector3(x0 + 0.3, s[0], s[1]), t * Vector3(x0 + 0.3, s[2], s[3]), t * Vector3(x0, s[2], s[3])], Vector3.UP)
				_a._quad(m, [t * Vector3(x0, s[0] - 0.01, s[1]), t * Vector3(x0 + 0.3, s[0] - 0.01, s[1]), t * Vector3(x0 + 0.3, s[2] - 0.01, s[3]), t * Vector3(x0, s[2] - 0.01, s[3])], Vector3.DOWN)
		for k in 6:
			var e := _hasard.randf_range(0.5, 1.0)
			_a._tour(_bronze if k % 2 else _vieux, [Vector2(0.13, 0), Vector2(0.14, 0.02), Vector2(0.1, 0.14), Vector2(0.07, 0.22), Vector2(0.02, 0.25), Vector2(0.02, 0.3), Vector2(0, 0.3)],
				t * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3(-1.1 + 0.44 * k, 0.96, _hasard.randf_range(-0.3, 0.3))), 14)
	for p: Array in [["wooden_crate_01", 291.0, 49.8, 1.0], ["wicker_basket_01", 292.6, 49.4, 1.2], ["wooden_barrels_01", 315.0, 42.6, 1.0], ["wooden_crate_01", 325.5, 47.6, 1.0]]:
		_poser(p[0], 0, place(p[1], p[2]).origin, _hasard.randf() * 360.0, p[3])


func _port() -> void:
	for i in 24:
		var a := 15.0 * i + 6.0
		if CALES.any(func(c: float) -> bool: return absf(a - c) < 5.0):
			continue
		_borne(place(a, 56.9).origin, i % 3 == 0)
	for p: Array in [[34.0, 55.0], [158.0, 54.0], [212.0, 55.0]]:
		_ancre(place(p[0], p[1]).origin)
	for p: Array in [["wooden_crate_01", 28.0, 54.0], ["wooden_barrels_01", 31.0, 53.5], ["wooden_crate_01", 104.0, 50.0], ["wooden_barrels_01", 163.0, 47.5], ["wooden_crate_01", 196.0, 53.5], ["wicker_basket_01", 197.5, 53.0],
			["wooden_barrels_01", 256.0, 53.0], ["wooden_crate_01", 341.0, 54.5], ["wooden_bucket_01", 338.0, 54.0]]:
		_poser(p[0], 0, place(p[1], p[2]).origin, _hasard.randf() * 360.0, 1.0)


## Longs rubans de varech restés accrochés aux bordures, aux corniches et sur le pavé.
func _varech() -> void:
	var brun := Atelier._unie(Color(0.15, 0.13, 0.045), 0.35, 0.0)
	var vert := Atelier._unie(Color(0.09, 0.17, 0.05), 0.35, 0.0)
	for m: StandardMaterial3D in [brun, vert]:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var points := []
	for e: Array in ETAGES:
		for i in int(e[0] * 0.9):
			points.append([_hasard.randf() * 360.0, float(e[0]) + 0.17, float(e[1]) + 0.05, 0.35 * float(e[1])])
	for m: Array in MAISONS:
		var t := place(m[0], m[1])
		for i in 3:
			points.append([t * Vector3(_hasard.randf_range(-0.5, 0.5) * m[2], 3.1 * m[4] + 0.6, m[3] / 2.0 + 0.27), t.basis.z, 1.1])
	for p: Array in points:
		var d: Vector3 = vers(p[0]) if p.size() == 4 else p[1]
		var o: Vector3 = d * p[1] + Vector3.UP * p[2] if p.size() == 4 else p[0]
		var cote := d.cross(Vector3.UP)
		for k in _hasard.randi_range(2, 5):
			var large := _hasard.randf_range(0.03, 0.075)
			var long: float = minf(_hasard.randf_range(0.4, 1.0) * p[-1], 1.8)
			var x := _hasard.randf_range(-0.3, 0.3)
			var phase := _hasard.randf() * TAU
			var m := brun if _hasard.randf() < 0.6 else vert
			var a := o + cote * x - d * 0.2
			var b := o + cote * x + d * 0.02
			_a._quad(m, [a - cote * large, a + cote * large, b + cote * large, b - cote * large], Vector3.UP)
			for j in 5:
				var c := o + cote * (x + 0.05 * sin(phase + j)) + d * (0.02 + 0.03 * sin(phase * 2.0 + j * 1.3)) + Vector3.DOWN * long * (j + 1) / 5.0
				var l2 := large * (1.0 - 0.17 * j)
				_a._quad(m, [b - cote * large, b + cote * large, c + cote * l2, c - cote * l2], d, [], [], true)
				b = c
				large = l2


## Coraux, coquillages et rochers que la mer a laissés sur les pavés.
func _coraux() -> void:
	var places := {}
	for i in 230:
		var angle := _hasard.randf() * 360.0
		var etage := 0 if i % 5 else 1
		var r: float = _hasard.randf_range(45.8, 57.0) if etage == 0 else _hasard.randf_range(30.0, 37.2)
		if ESCALIERS.any(func(e: Array) -> bool: return absf(angle_difference(deg_to_rad(angle), deg_to_rad(e[0]))) < 0.1) or absf(angle - FONTAINE[0]) < 5.0 or absf(angle - FONDERIE[0]) < 12.0 and r < 51.0:
			continue
		# Surtout au bord et au pied des murs : le milieu des quais est balayé.
		if absf(r - 51.5) < 3.6 and i % 4 and etage == 0:
			r = 57.0 if r > 51.5 else 46.0
		var quoi: String = ["corail", "corail", "nacre", "coquillage"][i % 4]
		var cle := [quoi, i % 3]
		if not places.has(cle):
			places[cle] = []
		var taille := _hasard.randf_range(1.6, 4.2) if quoi == "corail" else _hasard.randf_range(1.0, 1.8)
		places[cle].append(Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * taille), place(angle, r).origin))
	for cle: Array in places:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = RessourcesModeles.modele(cle[0], cle[1])
		mm.instance_count = places[cle].size()
		for i in places[cle].size():
			mm.set_instance_transform(i, places[cle][i])
		var vue := MultiMeshInstance3D.new()
		vue.multimesh = mm
		vue.visibility_range_end = 95.0
		add_child(vue)


## L'eau qui finit de quitter la cité : elle coule des gargouilles de bronze, d'une terrasse à l'autre.
func _filets_d_eau() -> void:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
void fragment() {
	float n = texture(bruit, vec2(UV.x * 0.5, UV.y * 0.22 - TIME * 0.55)).r * 0.6 + texture(bruit, vec2(UV.x * 1.3 + 0.3, UV.y * 0.5 - TIME * 0.9)).r * 0.4;
	ALBEDO = mix(vec3(0.5, 0.64, 0.64), vec3(0.93, 0.97, 0.97), smoothstep(0.45, 0.62, n));
	ALPHA = smoothstep(0.36, 0.6, n) * smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x) * 0.75;
	ROUGHNESS = 0.08;
}"
	m.set_shader_parameter("bruit", Atelier._nuages())
	_a = Atelier.new()
	var gouttes: Array[Vector3] = []
	for e: Array in [[1, 72.0], [1, 98.0], [1, 200.0], [1, 278.0], [1, 326.0], [2, 40.0], [2, 158.0], [2, 236.0], [2, 338.0], [0, 55.0], [0, 100.0], [0, 185.0], [0, 230.0], [0, 330.0]]:
		var y: float = float(ETAGES[e[0]][1]) - 0.5
		var bas: float = ETAGES[e[0] - 1][1] if e[0] > 0 else -0.3
		var d := vers(e[1])
		var o: Vector3 = d * float(ETAGES[e[0]][0]) + Vector3.UP * y
		var cote := d.cross(Vector3.UP)
		_a._tube(_bronze, o - d * 0.3, o + d * 0.75, 0.13, 0.16, 12)
		var avant := o + d * 0.7
		var n := 7
		for j in n:
			var u := (j + 1) / float(n)
			var ici := o + d * (0.7 + 0.55 * u) + Vector3.DOWN * (y - bas) * u * u
			var l0 := 0.1 + 0.1 * j / n
			var l1 := 0.1 + 0.1 * (j + 1) / n
			_a._quad(m, [avant - cote * l0, avant + cote * l0, ici + cote * l1, ici - cote * l1], d, [Vector2(0, j), Vector2(1, j), Vector2(1, j + 1), Vector2(0, j + 1)], [], true)
			avant = ici
		gouttes.append(avant)
	var vue := MeshInstance3D.new()
	vue.name = "Gargouilles"
	vue.mesh = _a._fondre()
	vue.visibility_range_end = 130.0
	add_child(vue)


# --- La remontée ------------------------------------------------------------------

## Toute l'île sort de l'eau, dans l'écume. À appeler une fois `pret`.
func surgir(duree: float) -> void:
	var ile := get_parent() as Node3D
	var effets = load("res://scripts/effets.gd")
	ile.position.y = -34.0
	ile.show()
	var a := create_tween()
	a.tween_property(ile, "position:y", 0.0, duree).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Sons.jouer("cloche_mere", ile.global_position, 6.0, 0.0)
	var fois := int(duree / 0.45)
	for i in fois:
		load("res://scripts/sensations.gd").secouer(0.12)
		for k in 7:
			var d := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			var p := Vector3(ile.position.x, 0.5, ile.position.z) + d * randf_range(35.0, 64.0)
			effets.bouffee(get_tree().current_scene, p, Color(0.93, 0.98, 1.0, 0.8), 16, 3.4, 2.6, 13.0, Vector3.DOWN * 6.0)
		if i % 6 == 2:
			Sons.jouer("plouf", ile.global_position, 6.0)
		await get_tree().create_timer(duree / fois, false).timeout
	ile.position.y = 0.0
