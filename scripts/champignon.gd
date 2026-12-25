extends RefCounted
## Champignons géants dessinés en code : pied courbé, jupe, chapeau bosselé, vraies lamelles.
## creer(hauteur, rayon du chapeau, forme, palette, graine) donne un MeshInstance3D posé en y = 0.

## Profils (rayon, hauteur) en parts du rayon du chapeau : le dessus du centre au bord, puis le dessous.
const FORMES := {
	"parasol": [[Vector2(0, 0.42), Vector2(0.12, 0.4), Vector2(0.35, 0.32), Vector2(0.6, 0.22), Vector2(0.82, 0.08), Vector2(1, -0.1)],
		[Vector2(0.97, -0.13), Vector2(0.8, -0.03), Vector2(0.55, 0.05), Vector2(0.3, 0.08), Vector2(0.1, 0.06)]],
	"dome": [[Vector2(0, 0.72), Vector2(0.25, 0.69), Vector2(0.52, 0.56), Vector2(0.78, 0.32), Vector2(0.95, 0.03), Vector2(1, -0.16)],
		[Vector2(0.95, -0.18), Vector2(0.78, 0.0), Vector2(0.5, 0.12), Vector2(0.28, 0.16), Vector2(0.1, 0.14)]],
	"cloche": [[Vector2(0, 1.35), Vector2(0.14, 1.27), Vector2(0.36, 0.98), Vector2(0.6, 0.55), Vector2(0.82, 0.12), Vector2(1, -0.25)],
		[Vector2(0.95, -0.26), Vector2(0.74, 0.12), Vector2(0.5, 0.4), Vector2(0.28, 0.58), Vector2(0.1, 0.6)]],
	"coupe": [[Vector2(0, -0.08), Vector2(0.25, -0.04), Vector2(0.5, 0.08), Vector2(0.74, 0.26), Vector2(0.92, 0.4), Vector2(1, 0.38)],
		[Vector2(0.97, 0.32), Vector2(0.74, 0.1), Vector2(0.48, -0.12), Vector2(0.25, -0.36), Vector2(0.1, -0.62)]],
}
## centre, bord, pied, lueur, force de la lueur, verrues.
const PALETTES := {
	"pourpre": [Color(0.36, 0.09, 0.17), Color(0.66, 0.27, 0.27), Color(0.84, 0.75, 0.62), Color(1.0, 0.66, 0.3), 0.7, 1.0],
	"rouille": [Color(0.42, 0.17, 0.07), Color(0.74, 0.44, 0.2), Color(0.86, 0.77, 0.6), Color(1.0, 0.72, 0.35), 0.35, 0.0],
	"azur": [Color(0.07, 0.17, 0.3), Color(0.2, 0.47, 0.55), Color(0.62, 0.72, 0.74), Color(0.25, 0.85, 1.0), 0.9, 0.0],
	"violet": [Color(0.2, 0.11, 0.33), Color(0.47, 0.33, 0.6), Color(0.76, 0.68, 0.76), Color(0.8, 0.45, 1.0), 0.6, 1.0],
	"ivoire": [Color(0.62, 0.5, 0.35), Color(0.88, 0.8, 0.64), Color(0.85, 0.78, 0.66), Color(1.0, 0.8, 0.5), 0.25, 0.0],
}
const COTES := 40

static var _matieres := {}


static func matiere(palette: String, grandeur: float) -> ShaderMaterial:
	var cle := "%s_%d" % [palette, roundi(grandeur)]
	if not _matieres.has(cle):
		var p: Array = PALETTES[palette]
		var m := ShaderMaterial.new()
		m.shader = preload("res://scenes/world/champignon.gdshader")
		m.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
		for i in 5:
			m.set_shader_parameter(["centre", "bord", "pied", "lueur", "force_lueur"][i], p[i])
		m.set_shader_parameter("points", p[5])
		m.set_shader_parameter("grandeur", maxf(roundf(grandeur) * 0.28, 0.4))
		m.set_shader_parameter("lamelles", 56.0 if grandeur < 3.0 else 110.0)
		_matieres[cle] = m
	return _matieres[cle]


static func _lisse(points: Array, n: int) -> Array[Vector2]:
	var r: Array[Vector2] = []
	for i in n + 1:
		var t := float(i) / n * (points.size() - 1)
		var k := mini(int(t), points.size() - 2)
		var a: Vector2 = points[maxi(k - 1, 0)]
		var b: Vector2 = points[k]
		var c: Vector2 = points[k + 1]
		var d: Vector2 = points[mini(k + 2, points.size() - 1)]
		r.append(b.cubic_interpolate(c, a, d, t - k))
	return r


static func creer(hauteur: float, rayon: float, forme: String, palette: String, graine: int, avec_pied := true) -> MeshInstance3D:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var phase := hasard.randf() * TAU
	var courbe := Vector2.from_angle(phase) * hauteur * hasard.randf_range(0.04, 0.13)
	var penche := Basis(Vector3(cos(phase * 2.0), 0, sin(phase * 2.0)), hasard.randf_range(0.03, 0.14))
	var profil: Array = FORMES[forme]
	var bas_dessous: float = profil[1][-1].y
	var attache := hauteur - rayon * (0.72 if forme == "dome" else 0.4 if forme == "parasol" else 0.9 if forme == "cloche" else 0.4)
	var tige := rayon * (0.16 if forme != "cloche" else 0.13)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := [0]
	# Une bande d'anneaux : chaque anneau = fonction (angle) -> point.
	var bande := func(anneaux: int, part: float, f: Callable, envers: bool) -> void:
		st.set_smooth_group(base[0])
		var depart: int = base[0]
		for i in anneaux + 1:
			for k in COTES + 1:
				st.set_uv(Vector2(float(k) / COTES, part + 0.999 * i / anneaux))
				st.add_vertex(f.call(float(i) / anneaux, TAU * (k % COTES) / COTES, i))
		for i in anneaux:
			for k in COTES:
				var a := depart + i * (COTES + 1) + k
				var l := [a, a + 1, a + COTES + 1, a + 1, a + COTES + 2, a + COTES + 1]
				if envers:
					l.reverse()
				for x in l:
					st.add_index(x)
		base[0] += (anneaux + 1) * (COTES + 1)
	var haut_pied := Vector3(courbe.x, attache, courbe.y)
	var chapeau := func(liste: Array[Vector2]) -> Callable:
		return func(_t: float, a: float, i: int) -> Vector3:
			var q := liste[i]
			var onde := 1.0 + q.x * (0.05 * sin(a * 3.0 + phase) + 0.03 * sin(a * 7.0 + phase * 3.0))
			var y := q.y + q.x * q.x * 0.05 * sin(a * 5.0 + phase * 2.0) + 0.03 * sin(a * 4.0 + q.x * 6.0) * q.x
			return haut_pied + penche * (Vector3(cos(a) * q.x * onde, y, sin(a) * q.x * onde) * rayon)
	bande.call(16, 0.0, chapeau.call(_lisse(profil[0], 16)), false)
	bande.call(10, 1.0, chapeau.call(_lisse(profil[1], 10)), false)
	if avec_pied:
		var fin := haut_pied + Vector3.UP * bas_dessous * rayon
		bande.call(12, 3.0, func(t: float, a: float, _i: int) -> Vector3:
			var gros := tige * (1.0 + 0.75 * pow(1.0 - t, 3.0) + 0.5 * pow(t, 6.0)) * (1.0 + 0.06 * sin(a * 4.0 + phase + t * 3.0))
			var c := Vector3(courbe.x * t * t, fin.y * t - 0.4 * (1.0 - t), courbe.y * t * t)
			return c + Vector3(cos(a), 0, sin(a)) * gros, true)
		if forme != "coupe":
			bande.call(4, 5.0, func(t: float, a: float, _i: int) -> Vector3:
				var h := 0.74 - 0.09 * t * t
				var c := Vector3(courbe.x * h * h, fin.y * h, courbe.y * h * h)
				return c + Vector3(cos(a), 0, sin(a)) * tige * (0.95 + 1.1 * t + 0.12 * t * sin(a * 9.0)), false)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = matiere(palette, rayon)
	return m


## Le même, avec un pied solide.
static func poser(parent: Node3D, position: Vector3, hauteur: float, rayon: float, forme: String, palette: String, graine: int) -> MeshInstance3D:
	var m := creer(hauteur, rayon, forme, palette, graine)
	m.position = position
	parent.add_child(m)
	if hauteur > 1.5:
		var corps := StaticBody3D.new()
		var f := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = rayon * 0.2
		c.height = hauteur
		f.shape = c
		f.position.y = hauteur * 0.5
		corps.add_child(f)
		m.add_child(corps)
	return m
