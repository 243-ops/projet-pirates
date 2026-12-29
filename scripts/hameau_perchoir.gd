extends "res://scripts/camp_code.gd"
## Le village des Aigrettes, sur le grand piton du Haut-Perchoir : huttes d'osier à toit de joncs, foyer, métier à voiles, carillons, manches à
## air et cerfs-volants en vol. Posé par ile_thematique.gd au sommet (+Z regarde l'arrivée).

const Tourneur := preload("res://scripts/tourneur.gd")
const FEU := Vector3(0.2, 0, 0.6)
## Huttes : x, z, rayon, hauteur des murs. La porte regarde le foyer.
const HUTTES := [[0.7, -6.5, 1.95, 1.95], [-6.4, -2.4, 1.7, 1.8], [6.9, 0.2, 1.75, 1.85], [-3.9, 6.2, 1.55, 1.75]]
const LAMPES := [Vector3(3.1, 7.2, -1.0), Vector3(-3.4, -4.7, 1.0)]
## Manches à air : x, z, hauteur du mât, couleur 1, couleur 2.
const MANCHES := [[8.0, 3.4, 4.6, Color(0.5, 0.07, 0.045), Color(0.72, 0.64, 0.48)], [-8.1, 1.5, 5.2, Color(0.06, 0.2, 0.28), Color(0.72, 0.64, 0.48)],
	[-3.3, -7.6, 4.2, Color(0.62, 0.33, 0.05), Color(0.33, 0.05, 0.05)]]
## Cerfs-volants : attache (x, y, z), longueur du fil, taille, deux couleurs.
const VOLANTS := [[Vector3(5.6, 1.0, 5.9), 21.0, 1.5, Color(0.6, 0.08, 0.05), Color(0.8, 0.56, 0.14)], [Vector3(-7.2, 1.0, -5.0), 26.0, 1.9, Color(0.05, 0.24, 0.32), Color(0.78, 0.72, 0.58)],
	[Vector3(4.2, 1.0, -7.4), 17.0, 1.2, Color(0.7, 0.36, 0.05), Color(0.12, 0.2, 0.12)]]
const AFFAIRES := [
	["brass_pot_01", 0, 0.95, 1.1, 0.0, 30.0, 0.9], ["tree_stump_01", 0, -1.5, 1.9, -0.1, 0.0, 0.5], ["tree_stump_01", 0, 1.7, -0.9, -0.1, 90.0, 0.46],
	["wicker_basket_01", 0, 3.0, 3.6, 0.0, 15.0, 1.1], ["wicker_basket_02", 0, 3.6, 4.1, 0.0, 70.0, 1.1], ["wicker_basket_01", 0, 3.7, 3.2, 0.0, 130.0, 0.8],
	["jug_01", 0, 4.9, 1.6, 0.0, 70.0, 1.2], ["ceramic_pot", 0, -4.5, -3.3, 0.0, 0.0, 0.8], ["wooden_crate_02", 0, 2.9, -5.2, 0.0, -20.0, 0.9],
	["wooden_bowl_01", 0, -0.8, 1.3, 0.02, 0.0, 1.2],
]

var _temps_vent := 0.0
var _vols := []


func _ready() -> void:
	_hasard.seed = 2024
	_accrocher(LAMPES, 0.0)
	_garnir(AFFAIRES, 0.0)
	for h: Array in HUTTES:
		var tr := _seuil(h)
		var r: float = h[2]
		# Le mur en facettes, ouvert à la porte.
		for i in 10:
			var a := TAU * i / 10.0
			if i != 0:
				_bloc(tr * Vector3(sin(a) * r, h[3] * 0.5, cos(a) * r), Vector3(r * 0.66, h[3], 0.16), "Bois", rad_to_deg(tr.basis.get_euler().y + a))
	_bloc(Vector3(-5.1, 0.9, 2.9), Vector3(0.3, 1.8, 1.9), "Bois", 20.0)
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	for h: Array in HUTTES:
		_dessiner(_hutte.bind(h), 200.0, _seuil(h))
	_dessiner(_foyer, 80.0)
	_dessiner(_metier, 90.0, Transform3D(Basis(Vector3.UP, deg_to_rad(20.0)), Vector3(-5.1, 0, 2.9)))
	_dessiner(_carillon, 90.0, Transform3D(Basis.IDENTITY, Vector3(5.0, 0, -4.2)))
	for l: Vector3 in LAMPES:
		_dessiner(_poteau.bind(l, 0.0), 90.0)
	for m: Array in MANCHES:
		_dessiner(_mat.bind(m), 200.0)
		manche(self, Vector3(m[0], m[2], m[1]), 1.9, m[3], m[4])
	for v: Array in VOLANTS:
		_lancer(v)
	_ardeur = 1.8
	_flammes(FEU, 0.6)


func _seuil(h: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(FEU.x - h[0], FEU.z - h[1])), Vector3(h[0], 0, h[1]))


func _osier(clair: Color, sombre: Color, chaume := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/osier.gdshader")
	m.set_shader_parameter("bruit", Atelier._nuages())
	m.set_shader_parameter("clair", Vector3(clair.r, clair.g, clair.b))
	m.set_shader_parameter("sombre", Vector3(sombre.r, sombre.g, sombre.b))
	m.set_shader_parameter("chaume", chaume)
	return m


## Nappe tournée : `profil(v)` → Vector2(rayon, hauteur), de l'angle `a0` à `a1` ; UV en mètres.
func _nappe(m: Material, profil: Callable, a0: float, a1: float, nu: int, nv: int, tremble := 0.0) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = _hasard.randi()
	var ecarts := []
	for i in nu + 1:
		ecarts.append(g.randfn(0.0, tremble))
	if is_equal_approx(a1 - a0, TAU):
		ecarts[nu] = ecarts[0]
	var long := 0.0
	for j in nv:
		var p: Vector2 = profil.call(float(j) / nv)
		var q: Vector2 = profil.call(float(j + 1) / nv)
		var suite := long + p.distance_to(q)
		for i in nu:
			var u0 := lerpf(a0, a1, float(i) / nu)
			var u1 := lerpf(a0, a1, float(i + 1) / nu)
			var d0 := Vector3(sin(u0), 0, cos(u0))
			var d1 := Vector3(sin(u1), 0, cos(u1))
			var e0: float = ecarts[i]
			var e1: float = ecarts[i + 1]
			var r0 := maxf(p.x, q.x)
			var pts := [d0 * (p.x + e0) + Vector3.UP * p.y, d1 * (p.x + e1) + Vector3.UP * p.y, d1 * (q.x + e1) + Vector3.UP * q.y, d0 * (q.x + e0) + Vector3.UP * q.y]
			_a._quad(m, pts, (d0 + d1) + Vector3.UP * 0.3, [Vector2(u0 * r0, long), Vector2(u1 * r0, long), Vector2(u1 * r0, suite), Vector2(u0 * r0, suite)], [], true)
		long = suite


func _hutte(h: Array) -> void:
	var r: float = h[2]
	var haut: float = h[3]
	var bois := _bois(0.62)
	var osier := _osier(Color(0.56, 0.41, 0.23), Color(0.22, 0.13, 0.065))
	var porte := 0.32
	# Mur tressé, un peu ventru ; au-dessus de la porte, une bande.
	_nappe(osier, func(v: float) -> Vector2: return Vector2(r * (0.97 + 0.055 * sin(PI * v)), v * haut), porte, TAU - porte, 44, 8, 0.012)
	_nappe(osier, func(v: float) -> Vector2: return Vector2(r * (0.97 + 0.055 * sin(PI * lerpf(0.86, 1.0, v))), lerpf(0.86, 1.0, v) * haut), -porte, porte, 8, 1)
	# L'intérieur reste noir : fond sombre juste derrière la porte.
	_a._tour(Atelier._unie(Color(0.018, 0.013, 0.01), 1.0, 0.0), [Vector2(r * 0.9, 0.01), Vector2(r * 0.9, haut)], Transform3D.IDENTITY, 20)
	for i in 15:
		var a := lerpf(porte, TAU - porte, i / 14.0)
		var d := Vector3(sin(a), 0, cos(a))
		_a._tube(bois, d * r * 1.01 - Vector3.UP * 0.2, d * r * 1.03 + Vector3.UP * (haut + 0.08), 0.045 if i in [0, 14] else 0.028, 0.026, 7)
	for y: float in [0.12, 0.5, 0.96]:
		_ceinture(r * (0.99 + 0.05 * sin(PI * y)), haut * y, 0.03, porte if y < 0.9 else 0.0)
	# Toit : cône creusé, débord large, bout noué ; l'avant se relève au-dessus de la porte.
	var toit := _osier(Color(0.5, 0.42, 0.27), Color(0.17, 0.13, 0.08), true)
	var faite := haut + r * 1.55
	var profil := func(v: float) -> Vector2:
		return Vector2(lerpf(0.05, r * 1.42, pow(v, 0.9)), faite - (faite - haut + 0.28) * (0.72 * v + 0.28 * pow(v, 0.55)))
	_nappe(toit, profil, 0.0, TAU, 56, 14, 0.02)
	# Frange inégale et dessous sombre.
	for i in 150:
		var a := TAU * i / 150.0 + _hasard.randfn(0, 0.012)
		var d := Vector3(sin(a), 0, cos(a))
		var p := d * r * 1.4 + Vector3.UP * (haut - 0.27)
		_a._tube(toit, p, p + d * 0.035 - Vector3.UP * _hasard.randf_range(0.06, 0.17), 0.02, 0.006, 4)
	_nappe(Atelier._unie(Color(0.06, 0.042, 0.028), 1.0, 0.0), func(v: float) -> Vector2: return Vector2(lerpf(r * 0.9, r * 1.4, v), haut + 0.06 - 0.34 * v), 0.0, TAU, 28, 1)
	_a._tour(toit, [Vector2(0.1, 0), Vector2(0.075, 0.12), Vector2(0.13, 0.32), Vector2(0.02, 0.36)], Transform3D(Basis.IDENTITY, Vector3(0, faite - 0.14, 0)), 10)
	_enrouler(Vector3(0, faite + 0.0, 0), 0.088, 5)
	_a._tube(bois, Vector3(0, faite + 0.1, 0), Vector3(0.02, faite + 0.85, 0), 0.02, 0.012, 6)
	# Cordes qui tiennent les joncs.
	for v: float in [0.35, 0.68, 0.93]:
		var p: Vector2 = profil.call(v)
		_ceinture(p.x + 0.02, p.y + 0.012, 0.013, 0.0)
	# Linteau, seuil et rideau de perles et de plumes.
	var s := sin(porte) * r
	var z := cos(porte) * r
	_a._tube(bois, Vector3(-s - 0.12, haut * 0.86, z + 0.02), Vector3(s + 0.12, haut * 0.87, z + 0.02), 0.045, 0.04, 8)
	_a._boite(_bois(0.8), Vector3(s * 2.1, 0.07, 0.34), _a._ici(Vector3(0, 0.03, z + 0.05)))
	var tons := [Color(0.55, 0.1, 0.06), Color(0.72, 0.64, 0.5), Color(0.08, 0.22, 0.28), Color(0.62, 0.36, 0.08)]
	for i in 11:
		var x := lerpf(-s * 0.92, s * 0.92, i / 10.0)
		var bas := haut * _hasard.randf_range(0.34, 0.5)
		_a._tube(_a._corde, Vector3(x, haut * 0.85, z), Vector3(x, bas, z + 0.02), 0.005, 0.005, 4)
		for k in 3:
			var y := lerpf(haut * 0.8, bas, k / 2.0)
			var m := Atelier._unie(tons[(i + k) % 4], 0.7, 0.0)
			_a._tour(m, [Vector2(0, -0.035), Vector2(0.02, -0.01), Vector2(0.02, 0.015), Vector2(0, 0.035)], _a._ici(Vector3(x, y, z + 0.01)), 7)


## Corde ou perche ployée autour du mur, coupée à la porte.
func _ceinture(r: float, y: float, gros: float, trou: float) -> void:
	var n := 30
	for i in n:
		var a := lerpf(trou, TAU - trou, float(i) / n)
		var b := lerpf(trou, TAU - trou, float(i + 1) / n)
		_a._tube(_a._corde if gros < 0.02 else _bois(0.7), Vector3(sin(a) * r, y, cos(a) * r), Vector3(sin(b) * r, y, cos(b) * r), gros, gros, 6)


func _foyer() -> void:
	_braises(FEU, 0.62)


## Grand cadre où l'on tisse les toiles de cerf-volant, une pièce à moitié faite dessus.
func _metier() -> void:
	var bois := _bois(0.72)
	for z: float in [-0.85, 0.85]:
		_a._tube(bois, Vector3(-0.1, -0.3, z), Vector3(0.12, 2.0, z), 0.05, 0.042, 8)
		_a._tube(bois, Vector3(-0.75, -0.1, z), Vector3(0.05, 1.35, z), 0.035, 0.03, 7)
	for y: float in [0.35, 1.85]:
		_a._tube(bois, Vector3(0.01 + 0.055 * y, y, -1.0), Vector3(0.01 + 0.055 * y, y, 1.0), 0.04, 0.04, 8)
	for i in 34:
		var z := -0.76 + 1.52 * i / 33.0
		_a._tube(_a._corde, Vector3(0.05, 0.36, z), Vector3(0.13, 1.84, z), 0.004, 0.004, 3)
	var tons := [Color(0.5, 0.07, 0.045), Color(0.74, 0.66, 0.5), Color(0.06, 0.22, 0.3), Color(0.68, 0.4, 0.08)]
	for i in 9:
		_a._boite(_toile(tons[[0, 0, 1, 2, 2, 1, 3, 0, 1][i]]), Vector3(0.018, 0.085, 1.5), Transform3D(Basis(Vector3.BACK, -0.05), Vector3(0.055 + 0.0047 * i, 0.44 + 0.086 * i, 0)))
	for i in 4:
		var t := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.55, 0.09, -0.6 + 0.24 * i))
		_a._tour(_toile(tons[i]), [Vector2(0, -0.1), Vector2(0.075, -0.09), Vector2(0.09, 0), Vector2(0.075, 0.09), Vector2(0, 0.1)], t, 12)


## Portique de bambou où pendent des clochettes et des tubes : le vent y joue.
func _carillon() -> void:
	var bois := _bois(0.66)
	for x: float in [-0.8, 0.8]:
		_a._tube(bois, Vector3(x * 1.15, -0.3, 0), Vector3(x, 2.3, 0), 0.05, 0.04, 8)
	_a._tube(bois, Vector3(-1.05, 2.2, 0), Vector3(1.05, 2.26, 0), 0.035, 0.035, 7)
	var bronze := Atelier._unie(Color(0.36, 0.23, 0.1), 0.4, 0.85)
	for i in 7:
		var x := -0.66 + 0.22 * i
		var l := 0.35 + 0.08 * ((i * 3) % 5)
		_a._tube(_a._corde, Vector3(x, 2.22, 0), Vector3(x, 2.22 - l, 0), 0.006, 0.006, 4)
		var t := _a._ici(Vector3(x, 2.22 - l, 0), Vector3(0.05 * sin(i * 2.0), 0, 0.06 * cos(i * 3.0)))
		if i % 2:
			_a._tour(bronze, [Vector2(0, 0), Vector2(0.03, -0.012), Vector2(0.045, -0.06), Vector2(0.066, -0.11), Vector2(0.06, -0.112), Vector2(0.03, -0.03)], t, 14)
		else:
			_a._tube(_bois(1.1), t.origin, t * Vector3(0, -0.42 - 0.04 * i, 0), 0.022, 0.022, 8)


func _mat(m: Array) -> void:
	var p := Vector3(m[0], 0, m[1])
	_a._tube(_bois(0.7), p - Vector3.UP * 0.4, p + Vector3.UP * (m[2] + 0.12), 0.065, 0.035, 9)
	_enrouler(p + Vector3.UP * 0.5, 0.068, 5)
	_enrouler(p + Vector3.UP * (m[2] - 0.05), 0.042, 4)


static func _toile_vent(ampleur: float, vitesse: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/etoffe_vent.gdshader")
	m.set_shader_parameter("ampleur", ampleur)
	m.set_shader_parameter("vitesse", vitesse)
	m.set_shader_parameter("trame", Atelier.TISSU)
	return m


## Manche à air rayée, gonflée, couchée dans le lit du vent (+X du monde).
static func manche(parent: Node3D, p: Vector3, long: float, c1: Color, c2: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 14
	var nv := 22
	for j in nv + 1:
		for i in nu + 1:
			var v := float(j) / nv
			var a := TAU * i / nu
			var r := lerpf(0.24, 0.11, v) * (1.0 + 0.06 * sin(v * 18.0))
			st.set_color(c1 if int(v * 6.99) % 2 == 0 else c2)
			st.set_uv(Vector2(float(i) / nu, v))
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r - 0.5 * v * v * long * 0.4, -v * long - 0.05))
	for j in nv:
		for i in nu:
			var o := j * (nu + 1) + i
			for c in [0, 1, nu + 1, 1, nu + 2, nu + 1]:
				st.add_index(o + c)
	st.generate_normals()
	var vue := MeshInstance3D.new()
	vue.mesh = st.commit()
	vue.material_override = _toile_vent(0.32, 5.5)
	vue.visibility_range_end = 200.0
	parent.add_child(vue)
	vue.position = p
	vue.global_rotation = Vector3(0, -PI / 2.0 + 0.35, 0)


## Un cerf-volant en losange : toile en quatre quartiers, baguettes, queue à nœuds.
static func cerf_volant(taille: float, c1: Color, c2: Color) -> Node3D:
	var racine := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var haut := Vector3(0, 0.62, 0) * taille
	var bas := Vector3(0, -0.9, 0) * taille
	var g := Vector3(-0.62, 0.12, -0.1) * taille
	var d := Vector3(0.62, 0.12, -0.1) * taille
	var o := Vector3(0, 0.12, 0.05) * taille
	for t: Array in [[haut, d, c1], [d, bas, c2], [bas, g, c1], [g, haut, c2]]:
		for q: Vector3 in [o, t[1], t[0]]:
			st.set_color(t[2])
			st.set_uv(Vector2(q.x / taille, 0.0 if q == o else 0.45))
			st.add_vertex(q)
	# Queue : un ruban et ses nœuds.
	var n := 22
	for i in n:
		for q: Array in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
			var v := float(i + q[1]) / n
			st.set_color(c2)
			st.set_uv(Vector2(q[0], v * 1.6))
			st.add_vertex(bas + Vector3((q[0] - 0.5) * 0.035, -v * 2.1, -0.5 * v) * taille)
	for i in 6:
		var v := (i + 1) / 6.0
		var c := bas + Vector3(0, -v * 2.1, -0.5 * v) * taille
		for s: float in [-1.0, 1.0]:
			for q: Vector3 in [Vector3.ZERO, Vector3(s * 0.15, 0.06, 0), Vector3(s * 0.15, -0.06, 0)]:
				st.set_color(c1)
				st.set_uv(Vector2(0.5, v * 1.6))
				st.add_vertex(c + q * taille)
	st.generate_normals()
	var vue := MeshInstance3D.new()
	vue.mesh = st.commit()
	vue.material_override = _toile_vent(0.13 * taille, 4.0)
	racine.add_child(vue)
	var a := Atelier.new()
	var bois := Atelier._unie(Color(0.3, 0.2, 0.1), 0.8, 0.0)
	a._tube(bois, haut, bas, 0.014 * taille, 0.014 * taille, 5)
	a._tube(bois, g, o, 0.012 * taille, 0.012 * taille, 5)
	a._tube(bois, o, d, 0.012 * taille, 0.012 * taille, 5)
	var os := MeshInstance3D.new()
	os.mesh = a._fondre()
	racine.add_child(os)
	return racine


func _lancer(v: Array) -> void:
	var kv := cerf_volant(v[2], v[3], v[4])
	add_child(kv)
	var fil := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.008
	c.bottom_radius = 0.008
	c.height = 1.0
	c.radial_segments = 4
	c.rings = 1
	fil.mesh = c
	fil.material_override = Atelier._unie(Color(0.6, 0.55, 0.45), 1.0, 0.0)
	fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fil.visibility_range_end = 60.0
	add_child(fil)
	_vols.append([kv, fil, v[0], v[1], _hasard.randf() * 20.0])
	_a = Atelier.new()
	_a._tube(_bois(0.6), v[0] - Vector3.UP * 1.3, v[0], 0.05, 0.04, 8)
	_enrouler(v[0] - Vector3.UP * 0.08, 0.045, 5)
	var piquet := MeshInstance3D.new()
	piquet.mesh = _a._fondre()
	add_child(piquet)


func _process(delta: float) -> void:
	super(delta)
	_temps_vent += delta
	# Le même vent pour tous : ils dansent autour d'un point sous le vent de leur attache.
	var vent := global_basis.inverse() * Vector3(0.94, 0, 0.34)
	for v: Array in _vols:
		var t: float = _temps_vent * 0.45 + v[4]
		var travers := vent.cross(Vector3.UP)
		var dir := (vent * 0.62 + Vector3.UP * (0.78 + 0.07 * sin(t * 1.3)) + travers * (0.2 * sin(t) + 0.06 * sin(t * 3.1))).normalized()
		var p: Vector3 = v[2] + dir * float(v[3])
		var kv: Node3D = v[0]
		kv.position = p
		kv.basis = Basis.looking_at(dir * 0.7 + vent * 0.5, Vector3.UP) * Basis(Vector3.BACK, 0.3 * cos(t) + 0.1 * sin(t * 3.7))
		var fil: Node3D = v[1]
		fil.position = (p + v[2]) * 0.5
		fil.basis = Basis(Quaternion(Vector3.UP, dir)).scaled_local(Vector3(1, v[3], 1))
