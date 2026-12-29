extends RefCounted
## Vieux arbres du Marais des Lanternes, dessinés en code : racines en échasses, tronc vrillé, branches étalées en parasol,
## rameaux retombants et rideaux de mousse (assets/textures/marais, outils/textures_marais.py). De loin, un modèle léger (enfant « Loin »).
## poser(parent, p, hauteur, espece, tour) : `espece` choisit la forme ; les arbres d'une même espèce partagent leur maillage.

const DOSSIER := "res://assets/textures/marais/"
const TEXTURES := "res://assets/polyhaven/textures/"
const PORTEE := 62.0

static var _matieres := {}
static var _maillages := {}
## Points d'accroche sous les branches, par espèce (pour les lanternes), pour un arbre de 1 m de haut.
static var crochets := {}


static func _matiere(nom: String) -> ShaderMaterial:
	if not _matieres.has(nom):
		var m := ShaderMaterial.new()
		if nom == "ecorce":
			m.shader = load("res://scenes/world/ecorce_moussue.gdshader")
			m.set_shader_parameter("couleur", load(TEXTURES + "ecorce_couleur.jpg"))
			m.set_shader_parameter("relief", load(TEXTURES + "ecorce_normale.jpg"))
			m.set_shader_parameter("mousse", load(TEXTURES + "rocher_moussu_couleur.jpg"))
			m.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
		else:
			m.shader = load("res://scenes/world/plante.gdshader")
			m.set_shader_parameter("couleur", load(DOSSIER + nom + ".webp"))
			m.set_shader_parameter("souple", 0.0025)
			m.set_shader_parameter("seuil", 0.42)
			m.set_shader_parameter("regonfle", 0.1)
			m.set_shader_parameter("teinte", Vector3(1.0, 1.05, 0.62) if nom == "rameau" else Vector3(0.86, 0.84, 0.72))
		_matieres[nom] = m
	return _matieres[nom]


static func poser(parent: Node3D, p: Vector3, h: float, espece: int, tour := 0.0) -> MeshInstance3D:
	var arbre := MeshInstance3D.new()
	arbre.name = "Arbre"
	arbre.mesh = maillage(h, espece, true)
	arbre.visibility_range_end = PORTEE * (1.6 if h > 18.0 else 1.0)
	var loin := MeshInstance3D.new()
	loin.name = "Loin"
	loin.mesh = maillage(h, espece, false)
	loin.visibility_range_begin = arbre.visibility_range_end
	arbre.add_child(loin)
	var corps := StaticBody3D.new()
	corps.add_to_group("modele_solide")
	var forme := CollisionShape3D.new()
	forme.shape = CylinderShape3D.new()
	forme.shape.radius = _gros(h) * 1.3
	forme.shape.height = h * 0.5
	forme.position.y = h * 0.25
	corps.add_child(forme)
	arbre.add_child(corps)
	arbre.position = p
	arbre.rotation.y = tour
	parent.add_child(arbre, true)
	return arbre


static func _gros(h: float) -> float:
	return h * 0.042 + 0.12


static func maillage(h: float, espece: int, fin: bool) -> ArrayMesh:
	var cle := "%d_%.1f_%s" % [espece, h, fin]
	if _maillages.has(cle):
		return _maillages[cle]
	var de := RandomNumberGenerator.new()
	de.seed = 900 + espece
	var bois := _debut()
	var feuilles := _debut()
	var mousse := _debut()
	var r0 := _gros(h)
	var k := de.randf() * 9.0
	# Tronc vrillé.
	var axe := []
	var gros := []
	for i in 13:
		var t := i / 12.0
		axe.append(Vector3(sin(t * 3.4 + k) - sin(k), 0, cos(t * 2.7 + k * 1.3) - cos(k * 1.3)) * h * 0.045 * t + Vector3.UP * (h * 0.56 * t - 0.5 * (1.0 - t)))
		gros.append(r0 * (1.0 - 0.52 * t))
	_tuyau(bois, axe, gros, 26 if fin else 9, 1.0, k)
	# Racines en échasses.
	var nr := 8 if fin else 5
	for i in nr:
		var a := TAU * (i + de.randf_range(-0.3, 0.3)) / nr
		var d := Vector3(cos(a), 0, sin(a))
		var cote := d.cross(Vector3.UP) * de.randf_range(-0.5, 0.5)
		var long := r0 * de.randf_range(2.6, 4.4)
		var haut := r0 * de.randf_range(1.6, 3.4)
		var pts := []
		var ray := []
		for j in 8:
			var t := j / 7.0
			pts.append(d * (r0 * 0.55 + long * t) + cote * long * t * t + Vector3.UP * (haut * pow(1.0 - t, 1.7) - 0.75 * t * t))
			ray.append(r0 * lerpf(0.36, 0.13, t))
		_tuyau(bois, pts, ray, 8 if fin else 4, 0.0, k + i)
	# Branches maîtresses, puis rameaux.
	var accroches := []
	var nb := (9 if h < 18.0 else 13)
	var coeur := Vector3(axe[12].x, h * 0.6, axe[12].z)
	for i in nb:
		var t0 := lerpf(0.55, 1.0, float(i) / (nb - 1))
		var depart: Vector3 = _sur(axe, t0)
		var a := i * 2.4 + de.randf_range(-0.35, 0.35) + k
		var d := Vector3(cos(a), 0, sin(a))
		var portee := h * de.randf_range(0.27, 0.4) * (1.0 if t0 < 0.95 else 0.7)
		var monte := h * lerpf(0.13, 0.34, t0) * de.randf_range(0.8, 1.15)
		var tord := d.cross(Vector3.UP) * de.randf_range(-0.35, 0.35)
		var pts := []
		var ray := []
		for j in 9:
			var t := j / 8.0
			var coude := sin(t * 7.0 + a * 3.0) * 0.03 * h * t
			pts.append(depart + d * portee * t + tord * portee * sin(t * PI) * 0.6 + Vector3.UP * (monte * (1.0 - pow(1.0 - t, 2.2)) - h * 0.05 * t * t + coude * 0.5) + d.cross(Vector3.UP) * coude)
			ray.append(lerpf(r0 * 0.42, 0.03, pow(t, 0.75)))
		_tuyau(bois, pts, ray, 9 if fin else 4, 0.0, k + i * 2.0)
		accroches.append((pts[4] as Vector3) / h)
		accroches.append((pts[6] as Vector3) / h)
		for s in 6:
			var ts := lerpf(0.3, 1.0, s / 5.0)
			var o: Vector3 = _sur(pts, ts)
			var b := a + (1.0 if s % 2 else -1.0) * de.randf_range(0.5, 1.2) * (1.0 if s < 5 else 0.1)
			var e := Vector3(cos(b), de.randf_range(0.0, 0.5), sin(b))
			var l := h * de.randf_range(0.09, 0.16)
			var fil := []
			var fr := []
			for j in 5:
				var t := j / 4.0
				fil.append(o + e * l * t - Vector3.UP * l * 0.35 * t * t)
				fr.append(lerpf(0.045 * h * 0.1, 0.012, t))
			if fin:
				_tuyau(bois, fil, fr, 5, 0.0, k)
			var n := 15 if fin else 6
			for q in n:
				var p: Vector3 = _sur(fil, de.randf_range(0.15, 1.0))
				var c := de.randf() * TAU
				var sens := (Vector3(cos(c), 0, sin(c)) * de.randf_range(0.5, 1.1) + e * 0.5 + Vector3.UP * de.randf_range(-0.9, 0.45)).normalized()
				var t := de.randf_range(0.8, 1.3) * (0.75 + h * 0.022) * (1.0 if fin else 1.5)
				_carte(feuilles, p - sens * 0.1, sens, t, t * 1.05, Vector2(0, 1), coeur, de.randf() * PI, 1)
			if s % 2 == 0 or h > 18.0:
				var p: Vector3 = _sur(fil, 0.4)
				var l2 := de.randf_range(0.09, 0.2) * h * (0.7 if h > 18.0 else 1.0)
				var u := de.randi() % 3 / 3.0
				if fin or s == 0:
					_carte(mousse, p, Vector3.DOWN, l2 * 0.42, l2, Vector2(u, u + 0.333), coeur, de.randf() * PI, 3 if fin else 1)
		for s in (4 if fin else 1):
			var p: Vector3 = _sur(pts, de.randf_range(0.2, 0.85))
			var l2 := de.randf_range(0.1, 0.24) * h * (0.7 if h > 18.0 else 1.0)
			var u := de.randi() % 3 / 3.0
			_carte(mousse, p, Vector3.DOWN, l2 * 0.45, l2, Vector2(u, u + 0.333), coeur, a + PI / 2.0 + de.randfn(0, 0.4), 3 if fin else 1)
	if fin:
		crochets[espece] = accroches
	var m := ArrayMesh.new()
	bois.generate_normals()
	bois.generate_tangents()
	bois.index()
	bois.commit(m)
	for st: SurfaceTool in [feuilles, mousse]:
		st.generate_tangents()
		st.commit(m)
	m.surface_set_material(0, _matiere("ecorce"))
	m.surface_set_material(1, _matiere("rameau"))
	m.surface_set_material(2, _matiere("mousse"))
	_maillages[cle] = m
	return m


static func _debut() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	return st


static func _sur(pts: Array, t: float) -> Vector3:
	var x := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(x), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], x - i)


## Tuyau d'écorce le long de `pts` ; `pied` = empattement en contreforts au départ.
static func _tuyau(st: SurfaceTool, pts: Array, ray: Array, cotes: int, pied: float, k: float) -> void:
	var tours := maxf(roundf(TAU * float(ray[0]) * 0.55), 1.0)
	var u := Vector3.RIGHT
	var anneaux := []
	var long := 0.0
	for j in pts.size():
		var d: Vector3 = ((pts[mini(j + 1, pts.size() - 1)] as Vector3) - (pts[maxi(j - 1, 0)] as Vector3)).normalized()
		u = (u - d * u.dot(d)).normalized() if absf(u.dot(d)) < 0.98 else d.cross(Vector3.BACK).normalized()
		var v := d.cross(u)
		if j:
			long += (pts[j] as Vector3).distance_to(pts[j - 1])
		var t := float(j) / (pts.size() - 1)
		var rang := []
		for i in cotes + 1:
			var a := TAU * (i % cotes) / cotes
			var torsade := a + t * 1.6
			var r: float = ray[j] * (1.0 + 0.07 * sin(torsade * 3.0 + k) + 0.05 * sin(torsade * 7.0 + k * 2.0) + 0.05 * sin(j * 1.9 + k))
			r *= 1.0 + pied * (0.12 + 0.75 * pow(absf(sin(torsade * 2.5 + k)), 1.5)) * pow(1.0 - t, 7.0)
			rang.append([(pts[j] as Vector3) + (u * cos(a) + v * sin(a)) * r, Vector2(tours * i / cotes, long * 0.55)])
		anneaux.append(rang)
	for j in pts.size() - 1:
		for i in cotes:
			for q: Array in [anneaux[j][i], anneaux[j + 1][i], anneaux[j + 1][i + 1], anneaux[j][i], anneaux[j + 1][i + 1], anneaux[j][i + 1]]:
				st.set_uv(q[1])
				st.add_vertex(q[0])


## Feuillage à plat, accroché par le haut en `p`, qui part vers `sens`.
static func _carte(st: SurfaceTool, p: Vector3, sens: Vector3, large: float, long: float, bande: Vector2, coeur: Vector3, tour: float, plis: int) -> void:
	var w := sens.cross(Vector3.UP if absf(sens.y) < 0.95 else Vector3.RIGHT).normalized().rotated(sens, tour) * large * 0.5
	var bombe := sens.cross(w).normalized() * long * 0.06
	for j in plis:
		var a := float(j) / plis
		var b := float(j + 1) / plis
		var coins := []
		for c: Vector2 in [Vector2(0, a), Vector2(1, a), Vector2(1, b), Vector2(0, b)]:
			coins.append([p + w * (c.x * 2.0 - 1.0) + sens * long * c.y + bombe * sin(c.y * 4.0), Vector2(lerpf(bande.x, bande.y, c.x), c.y)])
		for i in [0, 1, 2, 0, 2, 3]:
			var q: Vector3 = coins[i][0]
			st.set_normal((q - coeur + Vector3.UP * long).normalized())
			st.set_uv(coins[i][1])
			st.add_vertex(q)
