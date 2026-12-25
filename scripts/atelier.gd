extends RefCounted
## Boîte à outils pour dessiner en code des objets détaillés (navires, intérieurs) : planches, cylindres, objets tournés,
## cordages… Tout ce qui partage une matière finit dans la même surface : un seul objet à dessiner par matière.

const BOIS := preload("res://assets/materiaux/bois.tres")
const TISSU := preload("res://assets/textures/tissu_normale.png")

static var _matieres := {}

var _outils := {}
var _corde: StandardMaterial3D = _unie(Color(0.17, 0.12, 0.08), 0.95, 0.0)


static func _nuages() -> NoiseTexture2D:
	if not _matieres.has("bruit"):
		var n := NoiseTexture2D.new()
		n.seamless = true
		n.width = 256
		n.height = 256
		n.noise = FastNoiseLite.new()
		n.noise.frequency = 0.018
		n.noise.fractal_octaves = 5
		_matieres["bruit"] = n
	return _matieres["bruit"]


static func _boiserie(teinte: Color) -> StandardMaterial3D:
	if not _matieres.has(teinte):
		var m: StandardMaterial3D = BOIS.duplicate()
		m.uv1_world_triplanar = false
		m.albedo_color = teinte
		_matieres[teinte] = m
	return _matieres[teinte]


static func _unie(c: Color, rugosite: float, metal: float, lumiere := 0.0) -> StandardMaterial3D:
	var cle := [c, rugosite, metal, lumiere]
	if not _matieres.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rugosite
		m.metallic = metal
		if lumiere > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = lumiere
		_matieres[cle] = m
	return _matieres[cle]


# --- Briques de base --------------------------------------------------------------

func _st(m: Material) -> SurfaceTool:
	if not _outils.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_outils[m] = st
	return _outils[m]


## Quadrilatère tourné vers « dehors ». p = quatre coins dans l'ordre du tour ; uv et uv2 facultatifs.
func _quad(m: Material, p: Array, dehors: Vector3, uv := [], uv2 := [], lisse := false) -> void:
	var st := _st(m)
	var ordre := [0, 1, 2, 0, 2, 3]
	var n: Vector3 = (p[0] - p[2]).cross(p[1] - p[3])
	if n.dot(dehors) > 0.0:
		ordre = [0, 2, 1, 0, 3, 2]
	st.set_smooth_group(0 if lisse else -1)
	for i in ordre:
		st.set_uv(uv[i] if uv else Vector2.ZERO)
		st.set_uv2(uv2[i] if uv2 else Vector2.ZERO)
		st.add_vertex(p[i])


func _boite(m: Material, taille: Vector3, tr: Transform3D) -> void:
	var d := taille / 2.0
	for axe in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axe] = s
			var u := Vector3.ZERO
			u[(axe + 1) % 3] = d[(axe + 1) % 3]
			var v := Vector3.ZERO
			v[(axe + 2) % 3] = d[(axe + 2) % 3]
			var c := n * d
			_quad(m, [tr * (c - u - v), tr * (c + u - v), tr * (c + u + v), tr * (c - u + v)], tr.basis * n)


func _ici(p: Vector3, tourne := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(tourne), p)


## Pièce de bois droite de a vers b.
func _poutre(m: Material, a: Vector3, b: Vector3, large: float, haut: float) -> void:
	var d := b - a
	if d.length() < 0.001:
		return
	var haut_v := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.BACK
	_boite(m, Vector3(large, haut, d.length() + large * 0.3), Transform3D(Basis.looking_at(d, haut_v), (a + b) / 2.0))


## Cylindre (ou cône) de a vers b.
func _tube(m: Material, a: Vector3, b: Vector3, ra: float, rb: float, cotes := 8) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for k in cotes:
		var o1 := u * cos(TAU * k / cotes) + v * sin(TAU * k / cotes)
		var o2 := u * cos(TAU * (k + 1) / cotes) + v * sin(TAU * (k + 1) / cotes)
		_quad(m, [a + o1 * ra, a + o2 * ra, b + o2 * rb, b + o1 * rb], o1 + o2, [], [], true)


## Objet tourné : profil (rayon, hauteur) du bas vers le haut.
func _tour(m: Material, profil: Array, tr: Transform3D, cotes := 12) -> void:
	for i in profil.size() - 1:
		var p1: Vector2 = profil[i]
		var p2: Vector2 = profil[i + 1]
		var d := p2 - p1
		for k in cotes:
			var o1 := Vector3(cos(TAU * k / cotes), 0, sin(TAU * k / cotes))
			var o2 := Vector3(cos(TAU * (k + 1) / cotes), 0, sin(TAU * (k + 1) / cotes))
			var n := (o1 + o2) * d.y - Vector3.UP * d.x * 2.0
			_quad(m, [tr * (o1 * p1.x + Vector3.UP * p1.y), tr * (o2 * p1.x + Vector3.UP * p1.y), tr * (o2 * p2.x + Vector3.UP * p2.y), tr * (o1 * p2.x + Vector3.UP * p2.y)], tr.basis * n)


func _cordage(a: Vector3, b: Vector3, r := 0.018, mou := 0.0) -> void:
	var n := 1 if mou == 0.0 else 6
	for i in n:
		var u := float(i) / n
		var v := float(i + 1) / n
		_tube(_corde, a.lerp(b, u) + Vector3.DOWN * mou * sin(PI * u), a.lerp(b, v) + Vector3.DOWN * mou * sin(PI * v), r, r, 4)


## Cordage lové sur le pont.
func _lover(p: Vector3, r: float) -> void:
	var chanvre := _unie(Color(0.55, 0.42, 0.25), 0.95, 0.0)
	for e in 3:
		for k in 12:
			var a := TAU * k / 12.0
			var b := TAU * (k + 1) / 12.0
			var q := r * (1.0 - 0.1 * e)
			_tube(chanvre, p + Vector3(cos(a) * q, 0.04 + 0.065 * e, sin(a) * q), p + Vector3(cos(b) * q, 0.04 + 0.065 * e, sin(b) * q), 0.036, 0.036, 5)


## Rend le maillage de tout ce qui a été dessiné.
func _fondre() -> ArrayMesh:
	var forme := ArrayMesh.new()
	for m: Material in _outils:
		var st: SurfaceTool = _outils[m]
		st.generate_normals()
		st.index()
		st.set_material(m)
		st.commit(forme)
	return forme
