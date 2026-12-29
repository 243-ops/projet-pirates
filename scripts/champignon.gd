extends RefCounted
## Champignons géants dessinés en code : pied fibreux et courbé, volve, jupe déchirée, chapeau bosselé, verrues en relief,
## vraies lamelles, mousse et terre au pied. De loin, un modèle léger (enfant « Loin »). Ils ne luisent que la nuit (`regler_nuit`).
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
## centre, bord, pied, lueur, force de la lueur la nuit, verrues, chapeau humide (0 = mat).
const PALETTES := {
	"pourpre": [Color(0.27, 0.045, 0.03), Color(0.46, 0.13, 0.055), Color(0.74, 0.67, 0.53), Color(1.0, 0.62, 0.28), 0.8, 1.0, 0.6],
	"rouille": [Color(0.17, 0.08, 0.035), Color(0.4, 0.22, 0.09), Color(0.62, 0.52, 0.36), Color(1.0, 0.7, 0.35), 0.35, 0.0, 0.4],
	"azur": [Color(0.075, 0.12, 0.14), Color(0.22, 0.32, 0.32), Color(0.5, 0.56, 0.54), Color(0.25, 0.85, 0.95), 1.0, 0.0, 0.7],
	"violet": [Color(0.12, 0.07, 0.1), Color(0.3, 0.2, 0.24), Color(0.56, 0.48, 0.48), Color(0.72, 0.45, 0.95), 0.6, 0.0, 0.5],
	"ivoire": [Color(0.4, 0.28, 0.15), Color(0.62, 0.53, 0.38), Color(0.66, 0.59, 0.46), Color(1.0, 0.8, 0.5), 0.3, 0.6, 0.15],
}
const TEXTURES := "res://assets/polyhaven/textures/"

static var _matieres := {}
static var _nuit := 0.0


## Part de nuit (0 à 1), donnée par cycle_jour.gd : les lamelles luisent.
static func regler_nuit(n: float) -> void:
	if absf(n - _nuit) < 0.01:
		return
	_nuit = n
	for m: ShaderMaterial in _matieres.values():
		m.set_shader_parameter("nuit", n)


static func matiere(palette: String, grandeur: float, pores := false) -> ShaderMaterial:
	var taille := 0 if grandeur < 0.8 else 1 if grandeur < 6.0 else 2
	var cle := "%s_%d_%s" % [palette, taille, pores]
	if not _matieres.has(cle):
		var p: Array = PALETTES[palette]
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/champignon.gdshader")
		m.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
		for t in [["peau", "terre_normale"], ["fibres", "poutre_normale"], ["mousse", "sousbois_couleur"], ["mousse_relief", "sousbois_normale"]]:
			m.set_shader_parameter(t[0], load(TEXTURES + t[1] + ".jpg"))
		for i in 5:
			m.set_shader_parameter(["centre", "bord", "pied", "lueur", "force_lueur"][i], p[i])
		m.set_shader_parameter("humide", p[6])
		m.set_shader_parameter("pores", pores)
		m.set_shader_parameter("maille", [3.2, 0.8, 0.42][taille])
		m.set_shader_parameter("moussu", [0.0, 0.75, 1.0][taille])
		m.set_shader_parameter("nuit", _nuit)
		_matieres[cle] = m
	return _matieres[cle]


## Un point d'un profil, t de 0 à 1.
static func _profil(points: Array, u: float) -> Vector2:
	var t := clampf(u, 0.0, 1.0) * (points.size() - 1)
	var k := mini(int(t), points.size() - 2)
	return (points[k] as Vector2).cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, points.size() - 1)], t - k)


## Le maillage ; `fin` = version détaillée (sinon : vue de loin).
static func maillage(hauteur: float, rayon: float, forme: String, palette: String, graine: int, avec_pied := true, fin := true) -> ArrayMesh:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var bosses := FastNoiseLite.new()
	bosses.seed = graine
	bosses.frequency = 0.9
	var petit := rayon < 0.8
	var phase := hasard.randf() * TAU
	var courbe := Vector2.from_angle(phase) * hauteur * hasard.randf_range(0.05, 0.15)
	var ventre := Vector2.from_angle(phase + 2.0) * hauteur * hasard.randf_range(0.01, 0.035)
	var penche := Basis(Vector3(sin(phase), 0, -cos(phase)), -hasard.randf_range(0.04, 0.16))
	var profil: Array = FORMES[forme]
	var attache := hauteur - rayon * (0.72 if forme == "dome" else 0.4 if forme == "parasol" else 0.9 if forme == "cloche" else 0.4)
	var tige := rayon * (0.15 if forme == "parasol" else 0.13 if forme == "cloche" else 0.2)
	var haut_pied := Vector3(courbe.x, attache, courbe.y)
	var chute := hasard.randf() * TAU
	var pores := palette == "rouille" and forme == "dome"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Un point du chapeau : face 0 = dessus, 1 = dessous ; t = du centre au bord (dessus) ou du bord au pied (dessous).
	var chapeau := func(face: int, t: float, a: float) -> Vector3:
		var q := _profil(profil[face], t)
		var o := Vector3(cos(a), 0, sin(a)) * q.x
		var bord := q.x * q.x
		var onde := 1.0 + bord * (0.045 * sin(a * 3.0 + phase) + 0.03 * sin(a * 5.0 + phase * 3.0) + 0.012 * sin(a * 17.0 + phase))
		var y := q.y + bord * (0.045 * sin(a * 4.0 + phase * 2.0) + 0.05 * bosses.get_noise_2d(cos(a) * 3.0, sin(a) * 3.0))
		y += 0.09 * bosses.get_noise_3d(o.x * 1.6, 7.0, o.z * 1.6) * (0.4 + q.x)
		# Un côté s'affaisse.
		y -= 0.13 * bord * pow(maxf(cos(a - chute), 0.0), 3.0)
		return haut_pied + penche * (Vector3(o.x * onde, y, o.z * onde) * rayon)

	var tri := func(p: Array, uv: Array, uv2: Array, ombre: Array, ordre: Array) -> void:
		for i in ordre:
			st.set_uv(uv[i])
			st.set_uv2(uv2[i])
			st.set_color(Color(ombre[i], 0, 0))
			st.add_vertex(p[i])
	# Une nappe d'anneaux : f(t, angle) -> point ; mesure(t, angle, point) -> UV en mètres ; ombre(t) -> 0 à 1.
	var nappe := func(anneaux: int, cotes: int, part: float, f: Callable, mesure: Callable, ombre: Callable, envers: bool) -> void:
		st.set_smooth_group(int(part) + 1)
		var ordre := [0, 2, 1, 0, 3, 2] if envers else [0, 1, 2, 0, 2, 3]
		var avant := []
		for i in anneaux + 1:
			var t := float(i) / anneaux
			var ligne := []
			for k in cotes + 1:
				var a := TAU * (k % cotes) / cotes
				var p: Vector3 = f.call(t, a)
				ligne.append([p, mesure.call(t, TAU * k / cotes, p), Vector2(float(k) / cotes, part + 0.999 * t), ombre.call(t)])
			if i > 0:
				for k in cotes:
					var c := [avant[k], avant[k + 1], ligne[k + 1], ligne[k]]
					tri.call(c.map(func(x): return x[0]), c.map(func(x): return x[1]), c.map(func(x): return x[2]), c.map(func(x): return x[3]), ordre)
			avant = ligne
	var cotes := (24 if petit else 48 if rayon < 6.0 else 72) if fin else 14
	var plan := func(_t: float, _a: float, p: Vector3) -> Vector2: return Vector2(p.x, p.z)
	nappe.call((8 if petit else 18) if fin else 7, cotes, 0.0, func(t: float, a: float) -> Vector3: return chapeau.call(0, t, a), plan, func(_t: float) -> float: return 1.0, false)
	nappe.call((5 if petit else 9) if fin else 4, cotes, 1.0, func(t: float, a: float) -> Vector3: return chapeau.call(1, t, a), plan,
		func(t: float) -> float: return (0.85 - 0.5 * t) if pores or not fin else 0.3 - 0.15 * t, false)

	# Lamelles : des voiles minces pendus sous le chapeau, une sur deux n'atteint pas le pied.
	if fin and not pores:
		var n := 44 if petit else 90 if rayon < 6.0 else 150
		var pas := 4 if petit else 7
		var creux := 0.075 if forme != "coupe" else 0.045
		for k in n:
			var a := TAU * (k + hasard.randf_range(-0.2, 0.2)) / n
			var fond := 0.96 if k % 2 == 0 else hasard.randf_range(0.42, 0.62)
			var bas := penche * Vector3.DOWN * rayon * creux * hasard.randf_range(0.85, 1.1)
			st.set_smooth_group(100 + k)
			var avant := []
			for i in pas + 1:
				var t := lerpf(0.02, fond, float(i) / pas)
				var p: Vector3 = chapeau.call(1, t, a)
				var h := pow(sin(PI * clampf(float(i) / pas * 0.86 + 0.07, 0.0, 1.0)), 0.6)
				if forme == "coupe":  # plis qui courent le long du pied
					bas = penche * Vector3(cos(a), -0.6, sin(a)) * rayon * creux
				var b := p + bas * h
				avant.append([p, b, t])
			for i in pas:
				var c := [avant[i][0], avant[i + 1][0], avant[i + 1][1], avant[i][1]]
				var u := float(k) / n
				var t0: float = avant[i][2]
				var t1: float = avant[i + 1][2]
				tri.call(c, [Vector2(t0, 0) * rayon, Vector2(t1, 0) * rayon, Vector2(t1, creux) * rayon, Vector2(t0, creux) * rayon],
					[Vector2(u, 2.0 + t0 * 0.99), Vector2(u, 2.0 + t1 * 0.99), Vector2(u, 2.0 + t1 * 0.99), Vector2(u, 2.0 + t0 * 0.99)],
					[0.25, 0.18, 0.8 - 0.35 * t1, 0.8 - 0.35 * t0], [0, 1, 2, 0, 2, 3])

	# Verrues : lambeaux de voile restés collés au chapeau.
	if PALETTES[palette][5] > 0.0 and fin and forme != "coupe":
		var n := int((16 if petit else 70 if rayon < 6.0 else 150) * PALETTES[palette][5])
		for i in n:
			var t := sqrt((i + hasard.randf_range(0.1, 0.9)) / n) * 0.95
			var a := i * 2.39996 + hasard.randf_range(-0.35, 0.35)
			var p: Vector3 = chapeau.call(0, t, a)
			var u: Vector3 = (chapeau.call(0, t, a + 0.03) - chapeau.call(0, t, a - 0.03)).normalized()
			var v: Vector3 = (chapeau.call(0, minf(t + 0.03, 1.0), a) - chapeau.call(0, t - 0.03, a)).normalized()
			var dehors := v.cross(u).normalized()
			if dehors.dot(penche.y) < 0.0:
				dehors = -dehors
			var large := rayon * hasard.randf_range(0.022, 0.062) * (1.15 - 0.5 * t) * (1.6 if petit else 1.0)
			var tour := hasard.randf() * TAU
			var bas := []
			var haut := []
			for k in 7:
				var e := TAU * k / 7.0 + tour
				var ecart := large * hasard.randf_range(0.65, 1.25)
				bas.append(p + (u * cos(e) + v * sin(e)) * ecart - dehors * large * 0.12)
				haut.append(p + (u * cos(e) + v * sin(e)) * ecart * 0.62 + dehors * large * hasard.randf_range(0.28, 0.62))
			var sommet := p + dehors * large * hasard.randf_range(0.5, 0.75)
			st.set_smooth_group(-1)
			for k in 7:
				var l := (k + 1) % 7
				for f in [[bas[k], bas[l], haut[l]], [bas[k], haut[l], haut[k]], [haut[k], haut[l], sommet]]:
					var sens := [0, 1, 2] if ((f[1] - f[0]).cross(f[2] - f[0]) as Vector3).dot(dehors + (f[0] - p) * 0.3 / large) < 0.0 else [0, 2, 1]
					tri.call(f, f.map(func(x): return Vector2(x.x, x.z)), [Vector2(0, 7.1), Vector2(0, 7.1), Vector2(0, 7.6)], [0.55, 0.55, 1.0], sens)

	if avec_pied:
		var bout: float = (_profil(profil[1], 1.0).y + 0.04) * rayon
		var volve: float = 0.9 if PALETTES[palette][5] > 0.0 else 0.35
		var axe := func(t: float) -> Vector3:
			var y := lerpf(-0.35 * minf(hauteur, 2.0), haut_pied.y + bout, t)
			var e := clampf(y / haut_pied.y, 0.0, 1.1)
			return Vector3(courbe.x * e * e + ventre.x * sin(PI * e), y, courbe.y * e * e + ventre.y * sin(PI * e))
		var fut := func(t: float, a: float) -> Vector3:
			var gros := 1.0 + 0.55 * pow(1.0 - t, 2.5) + 0.4 * pow(t, 7.0)
			# Bulbe, anneaux de la volve et côtes irrégulières.
			gros += volve * exp(-pow((t - 0.1) / 0.075, 2.0)) * (0.62 + 0.12 * sin(t * 90.0 + sin(a * 3.0 + phase) * 1.5))
			gros *= 1.0 + 0.05 * sin(a * 3.0 + phase + t * 4.0) + 0.018 * sin(a * 11.0 + t * 3.0) + 0.1 * bosses.get_noise_3d(cos(a) * 1.2, t * 5.0, sin(a) * 1.2)
			return axe.call(t) + Vector3(cos(a), 0, sin(a)) * tige * gros
		nappe.call((9 if petit else 26) if fin else 6, (12 if petit else 30) if fin else 9, 3.0, fut,
			func(t: float, a: float, _p: Vector3) -> Vector2: return Vector2(a * tige, t * haut_pied.y),
			func(t: float) -> float: return 1.0 - 0.45 * smoothstep(0.75, 1.0, t), true)
		if forme in ["parasol", "dome"] and not pores and fin:
			var h0 := 0.77
			var plis := 13.0 + graine % 5
			nappe.call(5, 24 if petit else 60, 5.0, func(t: float, a: float) -> Vector3:
				var tombe := t * (1.0 + 0.5 * bosses.get_noise_2d(cos(a) * 4.0 + 9.0, sin(a) * 4.0)) * (0.72 + 0.3 * absf(sin(a * 7.5 + phase)) * t)
				return axe.call(h0 - 0.085 * tombe * tombe - 0.01 * t) + Vector3(cos(a), 0, sin(a)) * tige * (0.98 + 1.15 * t + 0.13 * t * sin(a * plis)),
				func(t: float, a: float, _p: Vector3) -> Vector2: return Vector2(a * tige * 1.6, t * tige), func(t: float) -> float: return 0.7 + 0.3 * t, false)
	st.generate_normals()
	st.generate_tangents()
	st.index()
	st.set_material(matiere(palette, rayon, pores))
	return st.commit()


static func creer(hauteur: float, rayon: float, forme: String, palette: String, graine: int, avec_pied := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = maillage(hauteur, rayon, forme, palette, graine, avec_pied)
	var loin := MeshInstance3D.new()
	loin.name = "Loin"
	loin.mesh = maillage(hauteur, rayon, forme, palette, graine, avec_pied, false)
	m.visibility_range_end = 26.0 + rayon * 2.2
	loin.visibility_range_begin = m.visibility_range_end
	m.add_child(loin)
	return m


## Le même, avec un pied solide.
static func poser(parent: Node3D, position: Vector3, hauteur: float, rayon: float, forme: String, palette: String, graine: int) -> MeshInstance3D:
	var m := creer(hauteur, rayon, forme, palette, graine)
	m.position = position
	parent.add_child(m)
	if hauteur > 1.5:
		var corps := StaticBody3D.new()
		corps.add_to_group("modele_solide")
		var f := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = rayon * 0.2
		c.height = hauteur
		f.shape = c
		f.position.y = hauteur * 0.5
		corps.add_child(f)
		m.add_child(corps)
	return m
