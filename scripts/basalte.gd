extends RefCounted
## Orgues basaltiques de Braisebec : colonnes à peu près hexagonales, jointives, coupées de joints horizontaux, aux têtes cassées.
## Le côté +Z est une falaise en marches ; des tronçons tombés jonchent son pied.

const R := 0.46


## `rayon` et `hauteur` du massif ; `sol(x, z)` = hauteur du terrain sous lui (les colonnes y descendent). Rend le maillage (avec sa collision simplifiée).
static func orgues(rayon: float, hauteur: float, matiere: Material, graine: int, sol := Callable()) -> MeshInstance3D:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var bruit := FastNoiseLite.new()
	bruit.seed = graine
	bruit.frequency = 0.11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solide := SurfaceTool.new()
	solide.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(rayon / R)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := Vector2(i * R * 1.5, (j + 0.5 * (i & 1)) * R * 1.732)
			var e := p.length() / rayon + 0.25 * bruit.get_noise_2d(p.x * 2.2, p.y * 2.2)
			if e > 1.0:
				continue
			# Un plateau qui descend doucement vers -Z et casse net vers +Z, par paquets de colonnes.
			var paquet := bruit.get_noise_2d(p.x * 1.6 + 40.0, p.y * 1.6)
			var face := p.y / rayon + 0.55 * paquet
			var h := hauteur * (0.86 + 0.32 * paquet) * lerpf(1.0, 0.62, clampf(-p.y / rayon, 0.0, 1.0))
			if face > 0.12:
				h *= maxf(1.0 - ceilf((face - 0.12) * 5.0) * 0.27, 0.04)
			h *= 1.0 - smoothstep(0.7, 1.0, e) * 0.75
			h = maxf(h + hasard.randf_range(-0.3, 0.3), 0.12)
			var pied: float = sol.call(p.x, p.y) if sol.is_valid() else 0.0
			if h < pied - 0.1:
				continue
			var coins: Array[Vector2] = []
			for k in 6:
				var c := p + Vector2.from_angle(TAU * k / 6.0) * R
				# Le même coin bouge pareil pour les trois colonnes qui le partagent.
				var cle := Vector2i((c * 20.0).round())
				c += Vector2(_de(cle, graine) - 0.5, _de(cle, graine + 7) - 0.5) * R * 0.62
				coins.append(p + (c - p) * 0.965)
			_colonne(st, coins, p, h, hasard, true, Transform3D.IDENTITY, pied - 1.2)
			_colonne(solide, coins, p, h, hasard, false, Transform3D.IDENTITY, pied - 1.2)
	# Tronçons tombés.
	for i in int(rayon * 2.6):
		var a := hasard.randf_range(0.15, PI - 0.15)
		var r := rayon * hasard.randf_range(0.8, 1.35)
		var coins: Array[Vector2] = []
		for k in 6:
			coins.append(Vector2.from_angle(TAU * k / 6.0 + hasard.randf_range(-0.12, 0.12)) * R * hasard.randf_range(0.84, 0.96))
		var t := Transform3D(Basis.from_euler(Vector3(PI / 2.0 + hasard.randfn(0, 0.16), hasard.randf() * TAU, hasard.randf() * TAU)), Vector3(cos(a) * r, 0.2 + (sol.call(cos(a) * r, sin(a) * r) if sol.is_valid() else 0.0), sin(a) * r))
		var h := hasard.randf_range(0.4, 1.6)
		_colonne(st, coins, Vector2.ZERO, h, hasard, true, t, 0.0, true)
		_colonne(solide, coins, Vector2.ZERO, h, hasard, false, t, 0.0)
	var m := MeshInstance3D.new()
	m.name = "Orgues"
	st.generate_tangents()
	m.mesh = st.commit()
	m.material_override = matiere
	var corps := StaticBody3D.new()
	corps.add_to_group("modele_solide")
	var forme := CollisionShape3D.new()
	forme.shape = solide.commit().create_trimesh_shape()
	corps.add_child(forme)
	m.add_child(corps)
	return m


static func _de(c: Vector2i, graine: int) -> float:
	return float(absi(hash(Vector3i(c.x, c.y, graine))) % 1000) / 1000.0


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, dehors: Vector3, t: Transform3D) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(dehors) > 0.0:
		var x := b
		b = c
		c = x
	else:
		n = -n
	n = t.basis * n
	for p: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.set_uv(Vector2(p.x + p.z, p.y))
		st.add_vertex(t * p)


## Une colonne : tronçons légèrement décalés aux joints, tête bombée et ébréchée.
static func _colonne(st: SurfaceTool, coins: Array[Vector2], p: Vector2, h: float, hasard: RandomNumberGenerator, fin: bool, t := Transform3D.IDENTITY, bas := -1.4, couchee := false) -> void:
	var y := bas
	var creux := hasard.randf_range(-0.05, 0.07) if fin else 0.0
	while y < h - 0.01:
		var y2 := minf(y + hasard.randf_range(0.5, 1.15), h) if fin else h
		if h - y2 < 0.25:
			y2 = h
		var d := Vector2(hasard.randfn(0, 0.014), hasard.randfn(0, 0.014)) if fin else Vector2.ZERO
		var tete := y2 >= h
		var tour_bas: Array[Vector3] = []
		var tour_haut: Array[Vector3] = []
		var bord: Array[Vector3] = []
		for k in 6:
			var c: Vector2 = coins[k] + d
			var rogne := (0.05 if not tete else hasard.randf_range(0.04, 0.16)) if fin else 0.0
			tour_bas.append(Vector3(c.x, y, c.y))
			tour_haut.append(Vector3(c.x, y2 - rogne * (0.5 if not tete else 1.0), c.y))
			var dedans := c.lerp(p, 0.07 if not tete else 0.16) if fin else c
			bord.append(Vector3(dedans.x, y2, dedans.y))
		for k in 6:
			var l := (k + 1) % 6
			var dehors := Vector3((coins[k] + coins[l]).x / 2.0 - p.x, 0, (coins[k] + coins[l]).y / 2.0 - p.y)
			_tri(st, tour_bas[k], tour_bas[l], tour_haut[l], dehors, t)
			_tri(st, tour_bas[k], tour_haut[l], tour_haut[k], dehors, t)
			if fin:
				_tri(st, tour_haut[k], tour_haut[l], bord[l], dehors + Vector3.UP * 0.3, t)
				_tri(st, tour_haut[k], bord[l], bord[k], dehors + Vector3.UP * 0.3, t)
			if tete:
				_tri(st, bord[k], bord[l], Vector3(p.x + d.x, y2 + creux, p.y + d.y), Vector3.UP, t)
		if couchee and y == bas:
			for k in 6:
				_tri(st, tour_bas[k], tour_bas[(k + 1) % 6], Vector3(p.x, y, p.y), Vector3.DOWN, t)
		y = y2
