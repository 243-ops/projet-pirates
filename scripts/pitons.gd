extends RefCounted
## Les pitons du Haut-Perchoir : tours de pierre pâle fendues de joints, plates et vertes au sommet. Coordonnées dans le repère de l'île.
## `sommet(k, x, z)` = hauteur du dessus ; `bord(k, angle)` = rayon du bord. Les ponts (ponts_perchoir.gd) et les souffles (souffle.gd) partent de là.

## x, z, rayon, hauteur du dessus.
const PITONS := [
	[-20.0, 4.0, 10.0, 17.0],    # 0 : le village
	[-4.0, -26.0, 6.0, 20.0],    # 1 : nord
	[-6.0, 28.0, 6.5, 20.0],     # 2 : sud
	[4.0, 1.0, 5.0, 14.0],       # 3 : l'arrivée
	[-42.0, -18.0, 5.0, 23.0],   # 4 : la Harpe des Vents
	[-40.0, 24.0, 4.6, 15.0],    # 5 : ouest
	[20.0, 30.0, 3.7, 16.0],     # 6 : celui sans pont (coffre)
	# Aiguilles : on n'y monte pas.
	[22.0, -31.0, 2.4, 13.0], [29.0, -36.5, 1.5, 7.5], [-24.0, -41.0, 2.9, 18.0], [-19.0, -45.5, 1.6, 9.0], [-50.5, 3.0, 2.3, 13.5], [-15.0, 47.0, 2.0, 12.0],
	[46.0, 25.0, 2.6, 15.0], [42.0, 30.5, 1.6, 8.0], [24.0, -49.0, 2.5, 14.0], [-33.0, 43.0, 2.2, 11.0], [14.0, -42.0, 1.3, 6.0],
]
## Ponts de corde : d'un piton à l'autre.
const PONTS := [[3, 0], [0, 1], [0, 2], [0, 4], [0, 5]]
## Colonnes de vent : x, z, hauteur où l'on flotte.
const SOUFFLES := [[11.3, -0.8, 16.4], [2.9, -21.0, 22.4], [-36.4, 30.1, 17.4], [8.0, 29.6, 27.0]]

static var _matiere: ShaderMaterial
static var _bruit: FastNoiseLite


static func matiere() -> ShaderMaterial:
	if _matiere == null:
		var t := "res://assets/polyhaven/textures/"
		_matiere = ShaderMaterial.new()
		_matiere.shader = load("res://scenes/world/piton.gdshader")
		for paire: Array in [["roche", "falaise"], ["grain", "roche"], ["vert", "rocher_moussu"], ["pre", "lande"]]:
			_matiere.set_shader_parameter(paire[0], load(t + paire[1] + "_couleur.jpg"))
			_matiere.set_shader_parameter(paire[0] + "_relief", load(t + paire[1] + "_normale.jpg"))
		_matiere.set_shader_parameter("bruit", load("res://scripts/atelier.gd")._nuages())
	return _matiere


static func _n(x: float, y: float, z: float) -> float:
	if _bruit == null:
		_bruit = FastNoiseLite.new()
		_bruit.seed = 77
		_bruit.frequency = 0.16
		_bruit.fractal_octaves = 3
	return _bruit.get_noise_3d(x, y, z)


static func bord(k: int, angle: float) -> float:
	var p: Array = PITONS[k]
	var g := k * 2.7
	return p[2] * (1.0 + 0.055 * sin(angle * 2.0 + g) + 0.045 * sin(angle * 3.0 + g * 1.7) + 0.025 * sin(angle * 7.0 + g * 2.3))


static func sommet(k: int, x: float, z: float) -> float:
	var p: Array = PITONS[k]
	var d := Vector2(x - p[0], z - p[1])
	var r := d.length() / bord(k, d.angle())
	return p[3] + 0.28 * _n(x * 2.0, 5.0, z * 2.0) - 0.4 * smoothstep(0.86, 1.0, r)


## Un point du bord, `retrait` mètres à l'intérieur, dans la direction `angle`.
static func lisiere(k: int, angle: float, retrait: float) -> Vector3:
	var p: Array = PITONS[k]
	var r := bord(k, angle) - retrait
	var x: float = p[0] + cos(angle) * r
	var z: float = p[1] + sin(angle) * r
	return Vector3(x, sommet(k, x, z), z)


## Le piton entier, de y = -4 au sommet, avec sa collision exacte.
static func dresser(k: int) -> StaticBody3D:
	var p: Array = PITONS[k]
	var gros: float = p[2]
	var haut: float = p[3]
	var pas := clampf(gros * 0.085, 0.3, 0.55)
	var nu := int(TAU * gros / pas)
	var nv := int((haut + 4.0) / (pas * 1.15))
	var anneaux := maxi(int(gros / 0.7), 3)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Joints : des pans verticaux plus ou moins avancés, de largeur inégale.
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 40 + k
	var pans := []
	var tour := 0.0
	while tour < TAU:
		pans.append([tour, hasard.randf_range(-1.0, 1.0), hasard.randf_range(0.35, 1.0)])
		tour += hasard.randf_range(0.8, 2.2) / gros
	for j in nv + 1 + anneaux:
		for i in nu + 1:
			var a := TAU * (i % nu) / nu
			var dir := Vector3(cos(a), 0, sin(a))
			var b := bord(k, a)
			var q := Vector3.ZERO
			if j <= nv:
				var v := float(j) / nv
				var y := lerpf(-4.0, haut, v)
				var pan: Array = pans[0]
				for n: Array in pans:
					if n[0] <= a:
						pan = n
				var profil := 1.0 - 0.1 * sin(PI * smoothstep(0.25, 1.0, v)) + 0.3 * pow(1.0 - v, 2.6)
				var u := Vector3(p[0], 0, p[1]) + dir * gros
				# Les pans s'arrêtent à des hauteurs différentes : corniches et éboulements.
				var saillie: float = pan[1] * 0.34 * smoothstep(0.0, 0.06, float(pan[2]) - v)
				var gros_relief := _n(u.x * 0.9, y * 0.35, u.z * 0.9) * 0.9 + _n(u.x * 3.2, y * 1.1, u.z * 3.2) * 0.42
				var lit := _n(y * 6.0, k * 9.0, 0.0) * 0.32
				var libre := 1.0 - smoothstep(0.955, 1.0, v)
				var r := b * profil + (saillie + gros_relief + lit) * minf(gros * 0.2, 1.0) * libre
				q = dir * r + Vector3.UP * (y if j < nv else sommet(k, p[0] + dir.x * b, p[1] + dir.z * b))
			else:
				var part := 1.0 - float(j - nv) / anneaux
				part = 1.0 - pow(1.0 - part, 1.25)
				var x: float = dir.x * b * part
				var z: float = dir.z * b * part
				q = Vector3(x, sommet(k, p[0] + x, p[1] + z), z)
			st.add_vertex(q)
	for j in nv + anneaux:
		for i in nu:
			var o := j * (nu + 1) + i
			for c in [0, 1, nu + 1, 1, nu + 2, nu + 1]:
				st.add_index(o + c)
	st.generate_normals()
	var maille := st.commit()
	var corps := StaticBody3D.new()
	corps.name = "Piton"
	corps.position = Vector3(p[0], 0, p[1])
	var vue := MeshInstance3D.new()
	vue.mesh = maille
	vue.material_override = matiere()
	corps.add_child(vue)
	var forme := CollisionShape3D.new()
	forme.shape = maille.create_trimesh_shape()
	corps.add_child(forme)
	return corps
