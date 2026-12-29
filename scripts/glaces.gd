extends RefCounted
## La glace de Dent-de-Givre, dessinée en code : blocs et séracs, plaques de banquise, cascades gelées, stalactites, neige posée.

const Atelier := preload("res://scripts/atelier.gd")

static var _faites := {}


static func matiere(lac := 0.0, neige := 1.0, coulee := 0.0) -> ShaderMaterial:
	var cle := "%s|%s|%s" % [lac, neige, coulee]
	if not _faites.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/glace_vive.gdshader")
		m.set_shader_parameter("bruit", Atelier._nuages())
		m.set_shader_parameter("relief", load("res://assets/polyhaven/textures/roche_normale.jpg"))
		m.set_shader_parameter("lac", lac)
		m.set_shader_parameter("coulee", coulee)
		m.set_shader_parameter("neige", neige)
		_faites[cle] = m
	return _faites[cle]


## Neige à mettre dans `material_overlay` de tout ce qui reste dehors.
static func neige(quantite := 0.5, epaisseur := 0.012) -> ShaderMaterial:
	var cle := "neige%s|%s" % [quantite, epaisseur]
	if not _faites.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/neige_posee.gdshader")
		m.set_shader_parameter("bruit", Atelier._nuages())
		m.set_shader_parameter("quantite", quantite)
		m.set_shader_parameter("epaisseur", epaisseur)
		_faites[cle] = m
	return _faites[cle]


## Neige tassée et taillée en blocs.
static func neige_tassee() -> StandardMaterial3D:
	if not _faites.has("neige_tassee"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 1.04, 1.1) * 1.25
		m.albedo_texture = load("res://assets/polyhaven/textures/neige_couleur.jpg")
		m.normal_enabled = true
		m.normal_texture = load("res://assets/polyhaven/textures/neige_normale.jpg")
		m.normal_scale = 1.4
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.6
		m.roughness = 0.75
		m.metallic_specular = 0.35
		_faites["neige_tassee"] = m
	return _faites["neige_tassee"]


static func regler_nuit(nuit: float) -> void:
	for cle: String in _faites:
		if not cle.begins_with("neige"):
			_faites[cle].set_shader_parameter("jour", lerpf(1.0, 0.12, nuit))


## Bloc cassé : contour irrégulier, arêtes abattues, dessus en biais. `biais` = dénivelé du dessus.
static func bloc(h: RandomNumberGenerator, large: float, haut: float, biais: float, m: Material) -> ArrayMesh:
	var a := Atelier.new()
	_tailler(a, h, Transform3D.IDENTITY, large, haut, biais, m)
	return a._fondre()


static func _tailler(a: Atelier, h: RandomNumberGenerator, t: Transform3D, large: float, haut: float, biais: float, m: Material) -> void:
	var n := h.randi_range(6, 9)
	var tourne := h.randf() * TAU
	var sens := Vector2.from_angle(h.randf() * TAU)
	var etages := [[0.0, 0.94], [0.45, 1.05], [0.88, 0.97], [1.0, 0.86]]
	var rangs := []
	for e: Array in etages:
		rangs.append([])
	for k in n:
		var b := tourne + TAU * (k + h.randf_range(-0.28, 0.28)) / n
		var r := large * h.randf_range(0.72, 1.08)
		for e in etages.size():
			var c: Vector2 = Vector2.from_angle(b) * r * (etages[e][1] + h.randfn(0, 0.035))
			var y: float = etages[e][0] * haut
			if e >= 2:
				y += c.dot(sens) / large * biais
			rangs[e].append(t * Vector3(c.x, y, c.y))
	var bas: Vector3 = t * Vector3.ZERO
	var axe := (t.basis * Vector3.UP).normalized()
	for e in etages.size() - 1:
		for k in n:
			var j := (k + 1) % n
			var milieu: Vector3 = (rangs[e][k] + rangs[e][j]) / 2.0
			var dehors := milieu - bas
			dehors -= axe * dehors.dot(axe)
			a._quad(m, [rangs[e][k], rangs[e][j], rangs[e + 1][j], rangs[e + 1][k]], dehors + axe * (0.4 * large if e == 2 else 0.0))
	var haut_milieu := Vector3.ZERO
	for p: Vector3 in rangs[-1]:
		haut_milieu += p / n
	haut_milieu += axe * haut * h.randf_range(0.0, 0.04)
	for k in n:
		a._quad(m, [rangs[-1][k], rangs[-1][(k + 1) % n], haut_milieu, haut_milieu], axe)


## Sérac : lames de glace dressées, serrées et penchées.
static func serac(h: RandomNumberGenerator, haut: float, m: Material) -> ArrayMesh:
	var a := Atelier.new()
	for i in 7:
		var k: float = 1.0 if i == 0 else h.randf_range(0.25, 0.72)
		var d := Vector2.from_angle(h.randf() * TAU) * (0.0 if i == 0 else haut * h.randf_range(0.2, 0.42))
		var penche := Basis(Vector3(d.y, 0, -d.x).normalized() if i else Vector3.RIGHT, h.randf_range(0.02, 0.32))
		var t := Transform3D(penche.scaled(Vector3(1, 1, h.randf_range(0.55, 1.0))), Vector3(d.x, -0.35, d.y))
		_tailler(a, h, t, haut * k * h.randf_range(0.2, 0.3), haut * k, haut * k * h.randf_range(0.05, 0.3), m)
	return a._fondre()


## Cascade gelée : des colonnes qui suivent la paroi, du haut `depart` vers le bas, `vers` = direction de la pente (x, z).
static func cascade(h: RandomNumberGenerator, sol: Callable, depart: Vector2, vers: Vector2, large: float, m: Material) -> ArrayMesh:
	var a := Atelier.new()
	var cote := vers.orthogonal()
	var n := int(large / 0.34)
	for i in n:
		var u := (i + 0.5) / n * 2.0 - 1.0
		var p := depart + cote * (u * large * 0.5 + h.randfn(0, 0.12)) + vers * h.randf_range(-0.6, 0.5) * (1.0 + absf(u))
		var points: Array[Vector3] = []
		for k in 40:
			var q := p + vers * k * 0.28
			var y: float = sol.call(q.x, q.y)
			points.append(Vector3(q.x, y, q.y) + Vector3(vers.x, 0.5, vers.y) * 0.1)
			if y < 1.25 and k > 3:
				break
		var gros := h.randf_range(0.2, 0.42) * (1.0 - 0.45 * absf(u))
		var avant := gros * 0.4
		# Les marches de la paroi font des draperies : la glace saute droit d'un point au suivant.
		for k in points.size() - 1:
			var r := gros * (0.75 + 0.45 * absf(sin(k * 1.1 + i * 2.3))) * lerpf(0.7, 1.35, float(k) / points.size())
			a._tube(m, points[k], points[k + 1], avant, r, 8)
			if points[k].y - points[k + 1].y > 0.7 and h.randf() < 0.75:
				var s := points[k] + Vector3(vers.x, 0, vers.y) * h.randf_range(0.15, 0.4)
				a._tube(m, s, s + Vector3.DOWN * h.randf_range(0.5, 1.7), gros * 0.45, 0.01, 6)
			avant = r
	# Bourrelet au pied.
	for i in int(large * 2.2):
		var q := depart + cote * h.randf_range(-0.6, 0.6) * large
		for k in 60:
			q += vers * 0.25
			if sol.call(q.x, q.y) < 1.3:
				break
		var r := h.randf_range(0.35, 0.8)
		a._tour(m, [Vector2(r * 1.25, -0.1), Vector2(r, 0.14 * r), Vector2(r * 0.62, 0.34 * r), Vector2(r * 0.2, 0.45 * r), Vector2(0, 0.46 * r)],
			Transform3D(Basis.IDENTITY, Vector3(q.x, sol.call(q.x, q.y), q.y)), 12)
	return a._fondre()


## Frange de stalactites de `a` vers `b`.
static func frange(atelier: Atelier, h: RandomNumberGenerator, a: Vector3, b: Vector3, long: float, m: Material) -> void:
	for i in int(a.distance_to(b) / 0.09):
		var p := a.lerp(b, h.randf())
		var l := long * h.randf_range(0.15, 1.0) * h.randf_range(0.4, 1.0)
		atelier._tube(m, p + Vector3.UP * 0.03, p + Vector3.DOWN * l, 0.012 + l * 0.05, 0.002, 6)
