extends RefCounted
## Pierres dressées de l'Île Sablier, taillées par le vent : arches et cheminées de grès coiffées d'une dalle dure. Même roche que les
## buttes du sol (gres.gdshaderinc). Chaque pierre est un StaticBody3D prêt à poser, pied en y = 0 (à enfoncer d'un bon mètre).

static var _matiere: ShaderMaterial


static func matiere() -> ShaderMaterial:
	if _matiere == null:
		_matiere = ShaderMaterial.new()
		_matiere.shader = load("res://scenes/world/gres.gdshader")
		_matiere.set_shader_parameter("roche", load("res://assets/polyhaven/textures/roche_couleur.jpg"))
		_matiere.set_shader_parameter("roche_relief", load("res://assets/polyhaven/textures/roche_normale.jpg"))
		_matiere.set_shader_parameter("bruit", load("res://scripts/atelier.gd")._nuages())
	return _matiere


## Une arche : `portee` entre les pieds, `haut` sous le ciel, `gros` rayon des piles.
static func arche(portee: float, haut: float, gros: float, graine: int) -> StaticBody3D:
	var centre := func(v: float) -> Vector3:
		var a := PI * v
		return Vector3(-cos(a) * portee * 0.5, pow(maxf(sin(a), 0.0), 0.72) * (haut - gros), sin(a * 2.0 + graine) * gros * 0.35)
	var rayon := func(v: float) -> float:
		return gros * (1.35 - 0.62 * sin(PI * v) + 0.18 * sin(v * 9.0 + graine))
	return _corps(_peau(centre, rayon, 64, 40, graine, 0.34), "Arche")


## Une cheminée : fût rongé lit par lit, dalle plus dure en chapeau.
static func cheminee(haut: float, gros: float, graine: int) -> StaticBody3D:
	var centre := func(v: float) -> Vector3:
		return Vector3(sin(v * 2.6 + graine) * gros * 0.3 * v, v * haut, cos(v * 2.1 + graine * 1.7) * gros * 0.3 * v)
	var rayon := func(v: float) -> float:
		var fut := lerpf(1.35, 0.62, smoothstep(0.0, 0.75, v)) + 0.13 * sin(v * haut * 2.4 + graine)
		var chapeau := smoothstep(0.79, 0.83, v) * 0.62
		return gros * (fut + chapeau) * (1.0 - smoothstep(0.965, 1.0, v) * 0.9)
	return _corps(_peau(centre, rayon, 54, 30, graine, 0.24), "Cheminee")


## Une pierre levée, équarrie autrefois : plate, un peu plus étroite en haut.
static func borne(haut: float, large: float, graine: int) -> StaticBody3D:
	var centre := func(v: float) -> Vector3: return Vector3(0, v * haut, 0)
	var rayon := func(v: float) -> float: return large * (1.0 - 0.2 * v) * (1.0 - 0.97 * smoothstep(0.955, 1.0, v))
	return _corps(_peau(centre, rayon, 30, 24, graine, 0.12, 0.5), "Pierre")


## Un tube bosselé le long d'un axe ; `rude` = profondeur des bosses, en part du rayon ; `plat` < 1 : pierre
## équarrie, moins profonde que large ; `canaux` : cannelures.
static func _peau(centre: Callable, rayon: Callable, nv: int, nu: int, graine: int, rude: float, plat := 1.0, canaux := 0) -> ArrayMesh:
	var bruit := FastNoiseLite.new()
	bruit.seed = graine
	bruit.frequency = 0.24
	bruit.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		var v := float(j) / nv
		var c: Vector3 = centre.call(v)
		var axe: Vector3 = (centre.call(minf(v + 0.02, 1.0)) - centre.call(maxf(v - 0.02, 0.0))).normalized()
		var cote := axe.cross(Vector3.BACK).normalized()
		var avant := cote.cross(axe).normalized()
		var r: float = rayon.call(v)
		for i in nu + 1:
			var a := TAU * (i % nu) / nu
			var d := cote * cos(a) + avant * sin(a)
			var p := c + d * r
			var bosse := bruit.get_noise_3d(p.x, p.y * 0.6, p.z)
			# Les lits tendres reculent.
			var lits := bruit.get_noise_2d(p.y * 5.5, 40.0)
			var q := p + d * r * (bosse * rude + lits * (0.24 if plat == 1.0 and canaux == 0 else 0.07) * (1.0 - absf(d.y)))
			if canaux > 0:
				q -= d * r * 0.09 * maxf(cos(a * canaux), 0.0)
			st.add_vertex(q if plat == 1.0 else _equarrir(q, r, plat))
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			for s: int in [0, nu + 1, 1, 1, nu + 1, nu + 2]:
				st.add_index(k + s)
	st.generate_normals()
	return st.commit()


## Ramène un cercle vers un rectangle aux angles usés.
static func _equarrir(q: Vector3, r: float, plat: float) -> Vector3:
	var k := maxf(absf(q.x), absf(q.z)) / maxf(Vector2(q.x, q.z).length(), 0.001)
	var e := lerpf(1.0, 1.0 / maxf(k, 0.7), 0.75) * 0.82
	return Vector3(q.x * e, q.y, q.z * e * plat)


static func _corps(maille: ArrayMesh, nom: String) -> StaticBody3D:
	var corps := StaticBody3D.new()
	corps.name = nom
	corps.add_to_group("modele_solide")
	var vue := MeshInstance3D.new()
	vue.mesh = maille
	vue.material_override = matiere()
	corps.add_child(vue)
	var forme := CollisionShape3D.new()
	forme.shape = maille.create_trimesh_shape()
	corps.add_child(forme)
	return corps


## Une colonne rompue, cannelée, usée par le sable.
static func colonne(haut: float, graine: int) -> StaticBody3D:
	var centre := func(v: float) -> Vector3: return Vector3(0, v * haut, 0)
	var rayon := func(v: float) -> float: return 0.62 * (1.0 - 0.12 * v) * (1.0 - 0.96 * smoothstep(0.97, 1.0, v)) * (1.0 + 0.16 * (1.0 - smoothstep(1.0, 1.5, v * haut)))
	return _corps(_peau(centre, rayon, 44, 40, graine, 0.2, 1.0, 10), "Colonne")
