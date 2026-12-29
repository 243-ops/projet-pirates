extends "res://scripts/decor_mycelia.gd"
## Nature du Marais des Lanternes : rochers moussus et bois morts au bord de l'eau, souches noyées, joncs, nénuphars et leurs fleurs,
## fougères et mousses sous les vieux arbres, posés d'après le plan du sol (assets/textures/marais_sol.png, outils/masque_marais.py).

const PLAN_MARAIS := preload("res://assets/textures/marais_sol.png")
const EAU := 0.72


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_MARAIS.get_image()
	_zones = Lieux.zones("marais")
	_hasard.seed = 417
	_teintes = [Color(0.5, 0.6, 0.6), Color(0.72, 0.8, 0.7)]
	_disposer_pierres()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_mousser()
	_semer_sous_bois()
	_semer_pieds()
	_semer_joncs()
	for cle: Array in _semis:
		var v := Nature.variantes(cle[0], cle[1])
		Nature.semer(self, v[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	for k: int in _petits:
		var g: Array = PETITS[k % PETITS.size()]
		Nature.semer(self, Champignon.maillage(g[0], g[1], g[2], g[3], 200 + k, true, false), _petits[k], 26.0 + 60.0 * g[0], false)
	_petits.clear()
	_moyens.clear()
	_nenuphars()
	regler_densite(_part)


func _disposer_pierres() -> void:
	var liste := []
	for essai in 1600:
		if liste.size() >= 46:
			break
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 36.0
		var x := cos(a) * r
		var z := sin(a) * r
		var y := _haut(x, z)
		var bois := liste.size() % 3 == 2
		if plan(_plan, x, z, LARGE_PLAN).r > 0.05 or _pris(x, z, 1.3) or _plage.normale(x, z).y < 0.88:
			continue
		# Les pierres bordent l'eau et les buttes ; le bois pourrit dans les creux.
		var rive := y > 0.35 and y < 0.95
		if not rive and (bois or _pente(x, z, 2.2) > 0.78):
			continue
		if _passage(Vector2(x, z)) < 1.9 or liste.any(func(b: Array) -> bool: return Vector2(b[2] - x, b[3] - z).length() < 3.6):
			continue
		var tour := _hasard.randf() * 360.0
		if bois:
			var s: Array = SOUCHES[(liste.size() / 3) % SOUCHES.size()]
			liste.append([s[0], 0, x, z, 0.12, tour, s[1] * _hasard.randf_range(0.9, 1.15)])
		else:
			var p: Array = PIERRES[liste.size() % PIERRES.size()]
			liste.append([p[0], p[1], x, z, 0.25, tour, p[2] * _hasard.randf_range(0.5, 1.0)])
	_poser_rochers(liste)


## Distance à la passerelle la plus proche.
func _passage(p: Vector2) -> float:
	var d := 99.0
	for l: Array in get_parent().PASSERELLES:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[0], l[1])))
	return d


## Un brin de mousse isolé fait une tache sombre dans la lumière du marais : herbe rase à la place.
func _planter(nom: String, x: float, z: float, taille: float, portee: float, ombre := false, filtre := "", penche := 0.5) -> void:
	if nom == "moss_01":
		super("grass_medium_01", x, z, taille * 0.085, portee, false, "mid", penche)
	else:
		super(nom, x, z, taille, portee, ombre, filtre, penche)


## Ici, des laîches : les orties font des taches noires sur la mousse claire.
func _herbe_folle(x: float, z: float, taille: float) -> void:
	_planter("grass_medium_01", x, z, taille * 2.4, 34.0, false, "tall")


## Joncs et massettes en touffes, les pieds dans l'eau, serrés près des rives ; laîches dans la mousse.
func _semer_joncs() -> void:
	var pas := 0.42
	var n := int(33.0 / pas)
	var joncs := Nature.variantes("grass_medium_01", "tall")
	var massettes := []
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var de := _hasard.randf()
			var y := _haut(x, z)
			if x * x + z * z > 31.0 * 31.0:
				continue
			var touffe := sin(x * 0.55 + 1.7 * sin(z * 0.31)) + sin(z * 0.62 + 1.3 * sin(x * 0.27))
			var taille := 0.0
			if y > 0.96:
				var c := plan(_plan, x, z, LARGE_PLAN)
				if c.g > 0.35 and c.r < 0.1 and _libre(x, z, -3.0) and de < 0.16 + 0.22 * touffe:
					taille = _hasard.randf_range(1.3, 2.7)
			elif touffe > -0.1 and _passage(Vector2(x, z)) > 1.25:
				var bord := 9.0
				for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					for r in [0.8, 1.6, 2.6]:
						if _haut(x + d.x * r, z + d.y * r) > 0.8:
							bord = minf(bord, r)
				if de < (0.5 + touffe * 0.25) * (1.0 if bord < 1.0 else 0.6 if bord < 2.0 else 0.25 if bord < 3.0 else 0.0):
					taille = _hasard.randf_range(3.6, 6.0)
					if de < 0.09 + 0.05 * touffe:
						massettes.append(Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * _hasard.randf_range(0.8, 1.2)), Vector3(x + _ile.x, y + _ile.y, z + _ile.z)))
						continue
			if taille > 0.0:
				var cle := ["grass_medium_01", "tall", _hasard.randi() % joncs.size(), 34.0 if y > 0.96 else 70.0, false]
				if not _semis.has(cle):
					_semis[cle] = []
				_semis[cle].append(Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3(1.0, _hasard.randf_range(0.85, 1.15), 1.0) * taille), Vector3(x + _ile.x, y + _ile.y - 0.03, z + _ile.z)))
	Nature.semer(self, _massette(), massettes, 80.0, true)


static func _vert(teinte: Vector3) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/plante.gdshader")
	m.set_shader_parameter("teinte", teinte)
	return m


## Touffe de massettes : tiges droites à l'épi brun, longues feuilles qui retombent.
func _massette() -> ArrayMesh:
	var a := preload("res://scripts/atelier.gd").new()
	var tige := _vert(Vector3(0.17, 0.2, 0.06))
	var feuille := _vert(Vector3(0.13, 0.19, 0.045))
	var seche := _vert(Vector3(0.36, 0.3, 0.13))
	var epi := _vert(Vector3(0.11, 0.045, 0.018))
	for i in 5:
		var b := TAU * i / 5.0 + _hasard.randf()
		var p := Vector3(cos(b), 0, sin(b)) * _hasard.randf_range(0.03, 0.16)
		var h := _hasard.randf_range(1.5, 2.15)
		var t := p + Vector3(cos(b), 0, sin(b)) * 0.12 + Vector3.UP * h
		a._tube(tige, p, t, 0.009, 0.006, 5)
		var d := (t - p).normalized()
		if i < 4:
			a._tour(epi, [Vector2(0.004, -0.3), Vector2(0.019, -0.285), Vector2(0.021, -0.16), Vector2(0.018, -0.09), Vector2(0, -0.08)], Transform3D(Basis(Quaternion(Vector3.UP, d)), t), 8)
			a._tube(seche, t - d * 0.09, t + d * 0.06, 0.005, 0.002, 4)
	for i in 13:
		var b := TAU * i / 13.0 + _hasard.randfn(0, 0.2)
		var d := Vector3(cos(b), 0, sin(b))
		var c := d.cross(Vector3.UP)
		var h := _hasard.randf_range(1.1, 1.9)
		var chute := _hasard.randf_range(0.15, 0.75)
		var avant: Array = []
		for j in 7:
			var v := j / 6.0
			var p := d * (0.05 + chute * v * v * 0.8) + Vector3.UP * h * (v - 0.32 * chute * v * v * v)
			var l := 0.013 * (1.0 - v * v) + 0.001
			var coins := [p - c * l, p + c * l]
			if j:
				a._quad(seche if i % 5 == 0 else feuille, [avant[0], avant[1], coins[1], coins[0]], Vector3.UP + d * 0.2, [], [], true)
			avant = coins
	return a._fondre()


func _nenuphars() -> void:
	var feuille := _feuille_flottante()
	var fleur := _fleur()
	var feuilles := []
	var fleurs := []
	for essai in 2600:
		if feuilles.size() >= 330:
			break
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 27.0
		var x := cos(a) * r
		var z := sin(a) * r
		if _haut(x, z) > EAU - 0.2 or sin(x * 0.4 + 1.0) + sin(z * 0.47 + 0.6 * sin(x * 0.3)) < 0.1 or _passage(Vector2(x, z)) < 1.1:
			continue
		var t := _hasard.randf_range(0.22, 0.52)
		var p := Vector3(x + _ile.x, _ile.y + EAU + 0.012 + 0.012 * _hasard.randf(), z + _ile.z)
		feuilles.append(Transform3D((Basis(Vector3(1, 0, _hasard.randf()).normalized(), _hasard.randf_range(-0.05, 0.05)) * Basis(Vector3.UP, _hasard.randf() * TAU)).scaled(Vector3.ONE * t), p))
		if _hasard.randf() < 0.09:
			fleurs.append(Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * _hasard.randf_range(0.8, 1.25)), p + Vector3(t * 0.8, 0.01, 0)))
	Nature.semer(self, feuille, feuilles, 90.0, false)
	Nature.semer(self, fleur, fleurs, 60.0, false)


## Une feuille ronde au bord relevé.
func _feuille_flottante() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for c in 3:
		for k in 18:
			var coins := []
			for q: Vector2 in [Vector2(c, k), Vector2(c + 1, k), Vector2(c + 1, k + 1), Vector2(c, k + 1)]:
				coins.append([q.x / 3.0, TAU * fmod(q.y, 18.0) / 18.0])
			for i in [0, 1, 2, 0, 2, 3]:
				var r: float = coins[i][0]
				var a: float = coins[i][1]
				st.set_uv(Vector2(cos(a), sin(a)) * r * 0.5 + Vector2(0.5, 0.5))
				st.add_vertex(Vector3(cos(a) * r, 0.05 * r * r + 0.03 * r * sin(a * 3.0), sin(a) * r))
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/marais/nenuphar.webp")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.34
	m.metallic_specular = 0.45
	st.set_material(m)
	return st.commit()


## Fleur blanche à trois rangs de pétales, cœur d'or.
func _fleur() -> ArrayMesh:
	var a := preload("res://scripts/atelier.gd").new()
	var blanc := StandardMaterial3D.new()
	blanc.albedo_color = Color(0.78, 0.7, 0.7)
	blanc.cull_mode = BaseMaterial3D.CULL_DISABLED
	blanc.roughness = 0.6
	blanc.backlight_enabled = true
	blanc.backlight = Color(0.3, 0.25, 0.25)
	for rang in 3:
		var n: int = [9, 8, 6][rang]
		var leve: float = [0.35, 0.8, 1.15][rang]
		var long: float = [0.13, 0.115, 0.085][rang]
		for i in n:
			var b := TAU * (i + 0.5 * rang) / n
			var d := Vector3(cos(b), 0, sin(b))
			var c := d.cross(Vector3.UP)
			var f := func(u: float, v: float) -> Vector3:
				var l := long * 0.2 * sin(PI * (0.12 + 0.88 * v)) + 0.002
				var h := leve * long * pow(v, 1.4)
				return d * long * v * cos(leve * 0.8) + c * u * l + Vector3.UP * (h * 0.8 + absf(u) * 0.012 + 0.012)
			for j in 4:
				for s in [-1.0, 0.0]:
					var p := [f.call(s, j / 4.0), f.call(s + 1.0, j / 4.0), f.call(s + 1.0, (j + 1) / 4.0), f.call(s, (j + 1) / 4.0)]
					a._quad(blanc, p, Vector3.UP - d * 0.5, [], [], true)
	var or_ := preload("res://scripts/atelier.gd")._unie(Color(0.8, 0.5, 0.06), 0.8, 0.0)
	a._tour(or_, [Vector2(0.026, 0.01), Vector2(0.03, 0.04), Vector2(0.012, 0.05), Vector2(0, 0.046)], Transform3D.IDENTITY, 9)
	return a._fondre()
