extends "res://scripts/ouvrages_regne.gd"
## Les bâtisses propres à Valcendre, le pays des forgerons : palais-forge, viaduc de lave, haut fourneau, fournaise de quartier,
## thermes, bassins chauds, jacquemart, pressoir, treille. Choisi par la PALETTE de scripts/valcendre.gd ; connaît aussi tous les
## genres de batisses_royaume.gd et d'ouvrages_regne.gd.

const COULEE := preload("res://scenes/world/coulee.gdshader")
const BRUIT_LAVE := preload("res://assets/textures/ecume.png")

static var _laves := {}


## Lave qui coule (UV : voir coulee.gdshader).
static func lave(large: float, vitesse := 0.5, croute := 0.3, force := 1.0) -> ShaderMaterial:
	var cle := [large, vitesse, croute, force]
	if not _laves.has(cle):
		var m := ShaderMaterial.new()
		m.shader = COULEE
		m.set_shader_parameter("bruit", BRUIT_LAVE)
		m.set_shader_parameter("large", large)
		m.set_shader_parameter("vitesse", vitesse)
		m.set_shader_parameter("croute", croute)
		m.set_shader_parameter("force", force)
		_laves[cle] = m
	return _laves[cle]


## Fumée ou vapeur qui monte sans fin.
static func fumee(taille: float, hauteur: float, teinte: Color, nombre := 18, derive := 0.35) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.name = "Fumee"
	f.amount = nombre
	f.lifetime = hauteur / 2.4
	f.preprocess = f.lifetime
	f.fixed_fps = 15
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * taille
	carre.material = _nuee()
	f.mesh = carre
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = taille * 0.2
	f.direction = Vector3.UP
	f.spread = 6.0
	f.gravity = Vector3(derive, 0.0, derive * 0.3)
	f.initial_velocity_min = 2.0
	f.initial_velocity_max = 2.8
	f.angle_max = 360.0
	f.angular_velocity_max = 14.0
	var vie := Curve.new()
	vie.max_value = 3.0
	vie.add_point(Vector2(0, 0.45))
	vie.add_point(Vector2(1, 2.6))
	f.scale_amount_curve = vie
	var degrade := Gradient.new()
	degrade.set_color(0, Color(teinte, 0.0))
	degrade.set_color(1, Color(teinte, 0.0))
	degrade.add_point(0.12, teinte)
	degrade.add_point(0.55, Color(teinte, teinte.a * 0.55))
	f.color_ramp = degrade
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.extra_cull_margin = hauteur
	return f


static func _nuee() -> StandardMaterial3D:
	if not _murs.has("nuee"):
		_murs["nuee"] = preload("res://scripts/effets.gd").matiere_particule(false)
	return _murs["nuee"]


static func lueur(force: float, portee: float, teinte := Color(1.0, 0.42, 0.12)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = teinte
	l.light_energy = force
	l.omni_range = portee
	l.distance_fade_enabled = true
	l.distance_fade_begin = 90.0
	l.distance_fade_length = 30.0
	return l


func _poser_lueur(p: Vector3, force: float, portee: float, teinte := Color(1.0, 0.42, 0.12)) -> void:
	var l := lueur(force, portee, teinte)
	l.position = p
	racine.add_child(l)


func _fumer(p: Vector3, taille: float, hauteur: float, teinte := Color(0.2, 0.18, 0.18, 0.4), nombre := 18) -> void:
	var f := fumee(taille, hauteur, teinte, nombre)
	f.position = p
	racine.add_child(f)


func _braise() -> StandardMaterial3D:
	return _unie(Color(1.0, 0.34, 0.06), 0.8, 0.0, 3.2)


## Cheminée de brique cerclée de cuivre, au cœur rougeoyant.
func _cheminee(p: Vector3, r: float, h: float, fume := true) -> void:
	_tour(_pierre(), [Vector2(r * 1.5, 0), Vector2(r * 1.42, h * 0.12), Vector2(r * 1.15, h * 0.16), Vector2(r * 0.84, h - 1.2), Vector2(r * 1.06, h - 0.7), Vector2(r * 1.06, h), Vector2(r * 0.7, h), Vector2(r * 0.66, h - 1.4)], _ici(p), 18)
	_tour(_braise(), [Vector2(r * 0.7, h - 1.0), Vector2(0.0, h - 0.9)], _ici(p), 14)
	for k in 3:
		var y := h * (0.34 + 0.22 * k)
		var rr := r * lerpf(1.15, 0.84, (y / h - 0.16) / 0.84) + 0.06
		_tour(_precieux(0.4, 0.75), [Vector2(rr - 0.1, y), Vector2(rr + 0.05, y), Vector2(rr + 0.03, y + 0.36), Vector2(rr - 0.1, y + 0.36)], _ici(p), 18)
	if fume:
		_fumer(p + Vector3.UP * (h + 0.4), r * 2.0, 30.0, Color(0.16, 0.14, 0.14, 0.42), 16)


## Arche pleine lueur : ouverture en plein cintre qui donne sur le feu.
func _gueule(p: Vector3, angle: float, l: float, h: float) -> void:
	var t := _ici(p, Vector3(0, angle, 0))
	var n := 9
	var points: Array[Vector3] = []
	for i in n + 1:
		var a := PI * i / n
		points.append(t * Vector3(-cos(a) * l * 0.5, h - l * 0.5 + sin(a) * l * 0.5, 0.04))
	var bas1 := t * Vector3(-l * 0.5, 0, 0.04)
	var bas2 := t * Vector3(l * 0.5, 0, 0.04)
	var m := _braise()
	for i in n:
		var b1 := bas1.lerp(bas2, float(i) / n)
		var b2 := bas1.lerp(bas2, float(i + 1) / n)
		_quad(m, [b1, b2, points[i + 1], points[i]], t.basis.z)
	for i in 11:
		var a := PI * (i + 0.5) / 11.0
		_boite(_pierre_claire(), Vector3(0.5, 0.6, 0.7), t * Transform3D(Basis(Vector3.BACK, PI * 0.5 - a), Vector3(-cos(a) * (l * 0.5 + 0.25), h - l * 0.5 + sin(a) * (l * 0.5 + 0.25), 0.1)))
	for s in [-1.0, 1.0]:
		_boite(_pierre_claire(), Vector3(0.6, h - l * 0.5, 0.7), t * _ici(Vector3(s * (l * 0.5 + 0.25), (h - l * 0.5) * 0.5, 0.1)))
	# Grille de fer devant le feu.
	for i in range(1, 6):
		var x := -l * 0.5 + l * i / 6.0
		var haut := h - l * 0.5 + sqrt(maxf(0.0, l * l * 0.25 - x * x))
		_boite(_fer_noir(), Vector3(0.1, haut, 0.1), t * _ici(Vector3(x, haut * 0.5, 0.2)))


## Le palais-forge des Maîtres : une nef de basalte, trois hautes cheminées, une rosace de feu, un marteau de cuivre au fronton.
## La lave du viaduc arrive par l'arrière.
func _forge_royale(_r: Dictionary) -> void:
	var L := 30.0
	var P := 15.0
	var H := 14.0
	_bloc(_pierre(), Vector3(L, H + SOUS_SOL, P), Vector3(0, -SOUS_SOL, 0))
	_bloc(_pierre(), Vector3(12.0, H + 6.0 + SOUS_SOL, P + 3.4), Vector3(0, -SOUS_SOL, 0))
	for y in [5.4, H]:
		_boite(_pierre_claire(), Vector3(L + 0.7, 0.5, P + 0.7), _ici(Vector3(0, y, 0)))
	_boite(_pierre_claire(), Vector3(12.8, 0.6, P + 4.2), _ici(Vector3(0, H + 6.0, 0)))
	_toit(true, P + 1.8, L + 1.8, 6.5, _ici(Vector3(0, H + 0.2, 0), Vector3(0, PI * 0.5, 0)), 4.0)
	_toit(true, 13.6, P + 5.0, 7.0, _ici(Vector3(0, H + 6.2, 0)), 0.0)
	# Pignon de la nef, avec la rosace.
	var z := P * 0.5 + 1.7
	for s in [1.0, -1.0]:
		_quad(_pierre(), [Vector3(-6.0, H + 6.2, s * z), Vector3(6.0, H + 6.2, s * z), Vector3(0, H + 12.6, s * z), Vector3(0, H + 12.6, s * z)], Vector3(0, 0, s))
	_rosace(Vector3(0, H + 1.4, z + 0.06), 3.3)
	_marteau_de_cuivre(Vector3(0, H + 8.6, z + 0.25), 3.4)
	# Contreforts et hautes fenêtres de feu.
	for i in 5:
		for s in [-1.0, 1.0]:
			var x: float = s * (6.9 + 2.0 * i)
			if i % 2 == 0:
				_bloc(_pierre(), Vector3(1.2, H - 1.5 + SOUS_SOL, 1.6), Vector3(x, -SOUS_SOL, P * 0.5 + 0.6))
				_boite(_pierre_claire(), Vector3(1.4, 0.35, 1.9), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x, H - 1.4, P * 0.5 + 0.6)))
			else:
				_fenetre(Vector3(x, 7.0, P * 0.5), 0.0, 1.2, 4.6)
				_fenetre(Vector3(x, 1.4, P * 0.5), 0.0, 1.0, 2.2)
			if i % 2 == 1:
				_fenetre(Vector3(x, 7.0, -P * 0.5), PI, 1.2, 4.6)
	# Perron et grand portail entre deux gueules de feu.
	for k in 5:
		_bloc(_pierre_claire(), Vector3(10.0 - k * 0.6, 0.22, 3.4 - k * 0.55), Vector3(0, 0.22 * k, z + 1.7 - k * 0.27), 0.0, k == 4)
	_solide(Vector3(8.0, 0.3, 3.2), Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 0.42, z + 2.4)))
	_porte(Vector3(0, 1.1, z + 0.05), 0.0, 3.8, 5.4)
	for s in [-1.0, 1.0]:
		_gueule(Vector3(s * 4.3, 1.1, z + 0.02), 0.0, 1.7, 4.0)
		_poser_lueur(Vector3(s * 4.3, 3.0, z + 2.2), 2.6, 11.0)
		_banniere(Vector3(s * 4.3, H + 3.4, z), 0.0, 1.6, 6.4)
		_fut(Vector3(s * L * 0.5, 0, P * 0.5), 2.2, H + 3.0, true)
		_fut(Vector3(s * L * 0.5, 0, -P * 0.5), 2.2, H + 1.5, true)
	for c in [[-9.5, -4.6, 1.9, 33.0], [0.0, -7.4, 2.5, 43.0], [9.5, -4.6, 1.9, 35.0]]:
		_cheminee(Vector3(c[0], 0, c[1]), c[2], c[3])
	_oriflamme(Vector3(-6.0, H + 6.0, z - 0.6), 5.0, 3.0)
	_oriflamme(Vector3(6.0, H + 6.0, z - 0.6), 5.0, 3.0)


func _rosace(p: Vector3, r: float) -> void:
	_tour(_braise(), [Vector2(r, 0.02), Vector2(0, 0.02)], _ici(p, Vector3(PI * 0.5, 0, 0)), 24)
	_tour(_pierre_claire(), [Vector2(r, 0.0), Vector2(r, 0.35), Vector2(r + 0.55, 0.35), Vector2(r + 0.55, 0.0)], _ici(p, Vector3(PI * 0.5, 0, 0)), 24)
	for k in 12:
		var a := TAU * k / 12.0
		var d := Vector3(sin(a), cos(a), 0)
		_poutre(_pierre_claire(), p + d * 0.9 + Vector3.BACK * 0.12, p + d * r + Vector3.BACK * 0.12, 0.16, 0.2)
	for q in [0.9, r * 0.66]:
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			_poutre(_pierre_claire(), p + Vector3(sin(a), cos(a), 0) * q + Vector3.BACK * 0.12, p + Vector3(sin(b), cos(b), 0) * q + Vector3.BACK * 0.12, 0.14, 0.2)


func _marteau_de_cuivre(p: Vector3, h: float) -> void:
	var m := _precieux(0.35, 0.8)
	_boite(m, Vector3(h * 0.1, h, 0.24), _ici(p))
	_boite(m, Vector3(h * 0.56, h * 0.26, 0.34), _ici(p + Vector3(0, h * 0.4, 0)))
	_boite(m, Vector3(h * 0.1, h * 0.36, 0.4), _ici(p + Vector3(h * 0.27, h * 0.4, 0)))


## Viaduc à deux étages d'arches, d'une extrémité à l'autre (repère de la bâtisse), qui porte une rigole de lave ou d'eau.
## r : a, b (Vector3, niveau du courant), sol(x, z) → hauteur, large, eau.
func _viaduc(r: Dictionary) -> void:
	var a: Vector3 = r["a"]
	var b: Vector3 = r["b"]
	var sol: Callable = r["sol"]
	var l: float = r.get("large", 2.6)
	var eau: bool = r.get("eau", false)
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var long := d.length()
	d /= long
	var cote := Vector3(-d.z, 0, d.x)
	var tourne := atan2(d.x, d.z)
	var pas: float = r.get("pas", 9.0)
	var n := maxi(1, roundi(long / pas))
	pas = long / n
	var ep := l + 1.0
	# Le tablier, ses bords et le courant.
	_poutre(_pierre(), a - Vector3.UP * 0.75, b - Vector3.UP * 0.75, ep, 1.1)
	_poutre(_pierre_claire(), a - Vector3.UP * 1.35, b - Vector3.UP * 1.35, ep + 0.5, 0.26)
	for s in [-1.0, 1.0]:
		_poutre(_pierre(), a + cote * s * (l * 0.5 + 0.25) + Vector3.UP * 0.25, b + cote * s * (l * 0.5 + 0.25) + Vector3.UP * 0.25, 0.5, 1.0)
		_poutre(_pierre_claire(), a + cote * s * (l * 0.5 + 0.25) + Vector3.UP * 0.8, b + cote * s * (l * 0.5 + 0.25) + Vector3.UP * 0.8, 0.66, 0.16)
	var m: Material = _unie(Color(0.1, 0.26, 0.27), 0.05, 0.1) if eau else lave(l, 1.6, 0.12, 1.3)
	_quad(m, [a - cote * l * 0.5, a + cote * l * 0.5, b + cote * l * 0.5, b - cote * l * 0.5], Vector3.UP, [Vector2(0, 0), Vector2(1, 0), Vector2(1, long), Vector2(0, long)])
	# Piles, puis arches entre les piles ; un deuxième étage d'arches là où le vide est grand.
	var bas: Array[float] = []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var y := minf(sol.call(p.x, p.z), minf(sol.call(p.x + cote.x * 1.5, p.z + cote.z * 1.5), sol.call(p.x - cote.x * 1.5, p.z - cote.z * 1.5)))
		bas.append(y)
		var h := p.y - 1.2 - y
		if h < 0.6:
			continue
		var t := _ici(Vector3(p.x, y - 1.5 + (h + 1.5) * 0.5, p.z), Vector3(0, tourne, 0))
		_boite(_pierre(), Vector3(ep, h + 1.5, 1.5), t)
		_solide(Vector3(ep, h + 1.5, 1.5), t)
		if h > 9.0:
			var q := h * 0.42
			_boite(_pierre(), Vector3(ep + 1.2, q + 1.5, 2.3), _ici(Vector3(p.x, y - 1.5 + (q + 1.5) * 0.5, p.z), Vector3(0, tourne, 0)))
			_boite(_pierre_claire(), Vector3(ep + 1.5, 0.3, 2.6), _ici(Vector3(p.x, y + q, p.z), Vector3(0, tourne, 0)))
			_solide(Vector3(ep + 1.2, q + 1.5, 2.3), _ici(Vector3(p.x, y - 1.5 + (q + 1.5) * 0.5, p.z), Vector3(0, tourne, 0)))
	for i in n:
		var p1 := a.lerp(b, float(i) / n)
		var p2 := a.lerp(b, float(i + 1) / n)
		_arche(p1, p2, p1.y - 1.2, p2.y - 1.2, cote, ep, pas - 1.5, bas[i], bas[i + 1])
		var etage1 := bas[i] + (p1.y - 1.2 - bas[i]) * 0.42
		var etage2 := bas[i + 1] + (p2.y - 1.2 - bas[i + 1]) * 0.42
		if p1.y - bas[i] > 14.0 and p2.y - bas[i + 1] > 14.0:
			_arche(p1, p2, etage1, etage2, cote, ep + 0.6, pas - 2.3, bas[i], bas[i + 1])


## Une arche pleine entre deux piles : tympan et voûte, du dessus (y1, y2) jusqu'à un demi-cercle dessous.
func _arche(p1: Vector3, p2: Vector3, y1: float, y2: float, cote: Vector3, ep: float, ouvre: float, sol1: float, sol2: float) -> void:
	var r := ouvre * 0.5
	if minf(y1 - sol1, y2 - sol2) < r + 0.6:
		return
	var d := Vector3(p2.x - p1.x, 0, p2.z - p1.z)
	var long := d.length()
	d /= long
	var m := _pierre()
	var n := 10
	var avant_bas := Vector3.ZERO
	var avant_haut := Vector3.ZERO
	for i in n + 1:
		var c := cos(PI * i / n)
		var x := long * 0.5 - c * r
		var k := x / long
		var ou := Vector3(p1.x, 0, p1.z) + d * x
		var haut := lerpf(y1, y2, k)
		var dessous := haut - 0.7 - r + sin(PI * i / n) * r
		var ba := ou + Vector3.UP * dessous
		var ha := ou + Vector3.UP * haut
		if i > 0:
			for s in [-1.0, 1.0]:
				var e: Vector3 = cote * s * ep * 0.5
				_quad(m, [avant_bas + e, ba + e, ha + e, avant_haut + e], cote * s)
			var w := cote * ep * 0.5
			_quad(m, [avant_bas - w, avant_bas + w, ba + w, ba - w], Vector3.DOWN)
			if ep > 4.0:
				_quad(m, [avant_haut - w, avant_haut + w, ha + w, ha - w], Vector3.UP)
		avant_bas = ba
		avant_haut = ha


## Haut fourneau : tour trapue d'où coule la fonte, avec son monte-charge de bois.
func _haut_fourneau(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(4.4, -SOUS_SOL), Vector2(4.2, 0.0), Vector2(3.5, 4.5), Vector2(2.5, 9.6), Vector2(2.8, 10.0), Vector2(2.8, 11.0), Vector2(1.9, 11.0), Vector2(1.8, 9.8)], Transform3D(), 20)
	_tour(_braise(), [Vector2(1.9, 10.3), Vector2(0, 10.4)], Transform3D(), 16)
	_solide_rond(4.0, 11.0 + SOUS_SOL, Vector3.DOWN * SOUS_SOL)
	for y in [1.6, 4.4, 7.2]:
		var rr: float = lerpf(4.1, 2.5, y / 9.6) + 0.08
		_tour(_fer_noir(), [Vector2(rr - 0.15, y), Vector2(rr + 0.06, y), Vector2(rr + 0.02, y + 0.3), Vector2(rr - 0.2, y + 0.3)], Transform3D(), 20)
	# Avancée de coulée : voûte rouge, rigole et moules.
	_bloc(_pierre(), Vector3(4.6, 3.6, 2.4), Vector3(0, 0, 3.7))
	_gueule(Vector3(0, 0.1, 4.92), 0.0, 2.2, 2.7)
	_quad(lave(0.6, 0.8, 0.0, 1.3), [Vector3(-0.3, 0.14, 4.9), Vector3(0.3, 0.14, 4.9), Vector3(0.3, 0.1, 8.6), Vector3(-0.3, 0.1, 8.6)], Vector3.UP, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 3.7), Vector2(0, 3.7)])
	for s in [-1.0, 1.0]:
		_boite(_pierre_claire(), Vector3(0.3, 0.34, 3.9), _ici(Vector3(s * 0.48, 0.1, 6.8)))
		for k in 3:
			_boite(_pierre(), Vector3(1.3, 0.3, 0.55), _ici(Vector3(s * 1.5, 0.1, 6.2 + k * 0.9)))
			_boite(_braise() if k == 2 else _fer_noir(), Vector3(1.05, 0.05, 0.32), _ici(Vector3(s * 1.5, 0.27, 6.2 + k * 0.9)))
	_poser_lueur(Vector3(0, 1.9, 6.6), 3.0, 13.0)
	# Monte-charge.
	var bois := _charpente(Color(0.5, 0.38, 0.27))
	for s in [-1.0, 1.0]:
		_poutre(bois, Vector3(-9.4, -1.5, s * 1.1), Vector3(-2.6, 10.6, s * 0.9), 0.3, 0.34)
		for k in 3:
			var q := 0.25 + 0.28 * k
			var p := Vector3(-9.4, -1.5, s * 1.1).lerp(Vector3(-2.6, 10.6, s * 0.9), q)
			_poutre(bois, Vector3(p.x, -1.5, p.z), p, 0.24, 0.24)
	for k in 16:
		var p := Vector3(-9.4, -1.5, 0).lerp(Vector3(-2.6, 10.6, 0), (k + 0.5) / 16.0)
		_boite(bois, Vector3(0.24, 0.1, 2.2), Transform3D(Basis(Vector3.BACK, 1.06), p + Vector3.UP * 0.2))
	_boite(_vieux(), Vector3(1.4, 0.9, 1.3), Transform3D(Basis(Vector3.BACK, 1.06), Vector3(-6.2, 4.9, 0)))
	_boite(_sombre(), Vector3(1.2, 0.5, 1.1), Transform3D(Basis(Vector3.BACK, 1.06), Vector3(-6.45, 5.15, 0)))
	_fumer(Vector3(0, 11.2, 0), 3.0, 24.0, Color(0.2, 0.17, 0.16, 0.45))


## Fournaise de quartier : un auvent ouvert, le foyer, l'enclume, les outils au mur, des bacs de trempe.
func _fournaise(_r: Dictionary) -> void:
	var bois := _charpente(Color(0.48, 0.35, 0.25))
	_bloc(_pierre(), Vector3(7.6, 0.5 + SOUS_SOL, 5.6), Vector3(0, -SOUS_SOL - 0.25, 0))
	_bloc(_pierre(), Vector3(7.4, 3.4, 0.5), Vector3(0, 0.2, -2.5))
	_bloc(_pierre(), Vector3(0.5, 3.4, 3.0), Vector3(-3.45, 0.2, -1.2))
	for x in [-3.3, 0.0, 3.3]:
		_bloc(bois, Vector3(0.3, 3.2, 0.3), Vector3(x, 0.2, 2.5))
		_poutre(bois, Vector3(x, 2.5, 2.5), Vector3(x, 3.5, 1.6), 0.16, 0.16)
	_poutre(bois, Vector3(-3.9, 3.5, 2.5), Vector3(3.9, 3.5, 2.5), 0.28, 0.3)
	_toit(false, 6.6, 8.6, 2.0, _ici(Vector3(0, 3.6, 0), Vector3(0, PI * 0.5, 0)))
	# Foyer et hotte.
	_bloc(_pierre_claire(), Vector3(2.4, 0.9, 1.6), Vector3(-1.4, 0.2, -1.5))
	_boite(_braise(), Vector3(1.7, 0.16, 1.0), _ici(Vector3(-1.4, 1.14, -1.4)))
	_tour(_pierre(), [Vector2(1.45, 2.1), Vector2(0.62, 3.4), Vector2(0.55, 6.6), Vector2(0.7, 6.7), Vector2(0.7, 7.1), Vector2(0.4, 7.1)], _ici(Vector3(-1.4, 0, -1.7), Vector3(0, PI * 0.25, 0)), 4)
	_fumer(Vector3(-1.4, 7.3, -1.7), 0.9, 12.0, Color(0.3, 0.28, 0.27, 0.35), 10)
	_poser_lueur(Vector3(-1.4, 1.9, -0.6), 2.0, 8.0)
	# Enclume sur son billot.
	_tube(_vieux(), Vector3(0.9, 0.2, -0.2), Vector3(0.9, 0.85, -0.2), 0.38, 0.34, 10)
	_boite(_fer_noir(), Vector3(0.5, 0.16, 0.26), _ici(Vector3(0.9, 0.94, -0.2)))
	_boite(_fer_noir(), Vector3(0.72, 0.16, 0.3), _ici(Vector3(0.9, 1.18, -0.2)))
	_tube(_fer_noir(), Vector3(1.24, 1.2, -0.2), Vector3(1.66, 1.24, -0.2), 0.1, 0.02, 8)
	_solide(Vector3(0.8, 1.1, 0.7), _ici(Vector3(0.9, 0.75, -0.2)))
	# Bac de trempe et râtelier.
	_tube(_vieux(), Vector3(2.5, 0.2, -1.5), Vector3(2.5, 1.0, -1.5), 0.5, 0.56, 14)
	_tour(_unie(Color(0.05, 0.1, 0.1), 0.05, 0.2), [Vector2(0.5, 0.92), Vector2(0, 0.92)], _ici(Vector3(2.5, 0, -1.5)), 14)
	for k in 7:
		var x := 0.5 + 0.42 * k
		var long := 0.7 + 0.16 * float((k * 5) % 4)
		_poutre(_vieux(), Vector3(x, 2.9, -2.2), Vector3(x, 2.9 - long, -2.2), 0.05, 0.05)
		_boite(_fer_noir(), Vector3(0.2, 0.12, 0.1), _ici(Vector3(x, 2.9 - long, -2.18)))


## Bassin chaud : margelle ronde, eau laiteuse, vapeur.
func _bassin_chaud(r: Dictionary) -> void:
	var q: float = r.get("rayon", 4.0)
	_tour(_pierre_claire(), [Vector2(q + 0.9, -1.4), Vector2(q + 0.9, 0.4), Vector2(q + 0.75, 0.5), Vector2(q + 0.1, 0.5), Vector2(q, 0.4), Vector2(q - 0.1, -0.3)], Transform3D(), 28)
	_tour(_eau_laiteuse(), [Vector2(q + 0.05, 0.16), Vector2(0, 0.16)], Transform3D(), 28)
	for k in 7:
		var a := TAU * k / 7.0 + q
		if k % 2 == 0:
			_bloc(_pierre(), Vector3(0.8, 0.9, 0.6), Vector3(cos(a), 0, sin(a)) * (q + 1.3) - Vector3.UP * 0.3, -a, true)
	_fumer(Vector3(0, 0.4, 0), q * 0.62, 6.0, Color(0.92, 0.95, 0.96, 0.15), 12)


static func _eau_laiteuse() -> StandardMaterial3D:
	return _unie(Color(0.2, 0.55, 0.55), 0.08, 0.0)


## Les thermes : une coupole de cuivre sur sa colonnade, deux ailes basses, un grand bassin au milieu.
func _thermes(_r: Dictionary) -> void:
	_bloc(_pierre(), Vector3(24.0, SOUS_SOL + 0.5, 12.0), Vector3(0, -SOUS_SOL, 0))
	_tour(_pierre(), [Vector2(8.6, -SOUS_SOL), Vector2(8.6, 0.5), Vector2(0, 0.5)], Transform3D(), 32)
	_solide_rond(8.6, SOUS_SOL + 0.5, Vector3.DOWN * SOUS_SOL)
	for k in 3:
		_bloc(_pierre_claire(), Vector3(6.0, 0.17, 2.0 - 0.5 * k), Vector3(0, 0.17 * k, 9.1 - 0.25 * k), 0.0, false)
	_solide(Vector3(6.0, 0.2, 2.4), Transform3D(Basis(Vector3.RIGHT, 0.24), Vector3(0, 0.2, 9.2)))
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		var p := Vector3(sin(a) * 7.6, 0.5, cos(a) * 7.6)
		_tour(_pierre_claire(), [Vector2(0.55, 0), Vector2(0.55, 0.25), Vector2(0.36, 0.4), Vector2(0.31, 4.4), Vector2(0.54, 4.8), Vector2(0.54, 5.1), Vector2(0, 5.1)], _ici(p), 12)
		_solide_rond(0.4, 5.0, p)
	_tour(_pierre(), [Vector2(6.9, 5.6), Vector2(8.3, 5.6), Vector2(8.5, 6.1), Vector2(8.5, 6.5), Vector2(7.6, 6.7), Vector2(7.2, 6.8), Vector2(7.2, 8.0), Vector2(7.4, 8.2)], Transform3D(), 32)
	var bombe := [Vector2(7.4, 8.2)]
	for k in range(1, 9):
		var a := PI * 0.5 * k / 9.0
		bombe.append(Vector2(cos(a) * 7.3, 8.2 + sin(a) * 5.4))
	bombe.append(Vector2(1.5, 13.5))
	_toit_rond(true, bombe, Vector3.ZERO, 32)
	_tour(_precieux(0.4, 0.7), [Vector2(1.7, 13.4), Vector2(1.5, 13.6), Vector2(1.5, 15.0), Vector2(1.8, 15.1), Vector2(0.0, 16.6)], Transform3D(), 12)
	_tour(_drap(Color(0.5, 0.4, 0.32)), [Vector2(7.2, 8.0), Vector2(0, 11.5)], Transform3D(), 24)
	# Le grand bassin rond, sous la coupole.
	_tour(_pierre_claire(), [Vector2(4.6, 0.5), Vector2(4.6, 0.95), Vector2(4.1, 0.95), Vector2(4.0, 0.6)], Transform3D(), 28)
	_solide_rond(4.5, 0.9, Vector3.ZERO)
	_tour(_eau_laiteuse(), [Vector2(4.1, 0.78), Vector2(0, 0.78)], Transform3D(), 28)
	_fumer(Vector3(0, 1.0, 0), 2.6, 7.0, Color(0.95, 0.96, 0.96, 0.16), 12)
	_poser_lueur(Vector3(0, 4.5, 0), 1.6, 12.0, Color(1.0, 0.72, 0.42))
	for s in [-1.0, 1.0]:
		_bloc(_crepi(), Vector3(6.4, 4.0, 9.0), Vector3(s * 11.0, 0.5, -0.6))
		_boite(_pierre_claire(), Vector3(6.8, 0.3, 9.4), _ici(Vector3(s * 11.0, 4.5, -0.6)))
		_toit(false, 7.2, 10.0, 1.9, _ici(Vector3(s * 11.0, 4.6, -0.6)), 2.0)
		for z in [-3.2, -0.6, 2.0]:
			_fenetre(Vector3(s * 14.2, 2.0, z), s * PI * 0.5, 0.8, 1.5)
		_fenetre(Vector3(s * 11.0, 2.0, 3.9), 0.0, 1.0, 1.7)
		# Soubassement de basalte, chaînes d'angle et baies sur l'arrière.
		_boite(_pierre(), Vector3(6.6, 1.3, 9.2), _ici(Vector3(s * 11.0, 1.1, -0.6)))
		for x in [-3.2, 3.2]:
			for z in [-5.1, 3.9]:
				_boite(_pierre_claire(), Vector3(0.6, 4.0, 0.6), _ici(Vector3(s * 11.0 + x, 2.5, z)))
		for x in [-1.5, 1.5]:
			_fenetre(Vector3(s * 11.0 + x, 2.0, -5.1), PI, 0.8, 1.5)
		_poser_lueur(Vector3(s * 11.0, 2.6, 5.2), 0.9, 6.0, Color(1.0, 0.72, 0.42))


## Le jacquemart : tour d'horloge où un forgeron de cuivre frappe la cloche.
func _jacquemart(_r: Dictionary) -> void:
	_bloc(_pierre(), Vector3(5.0, 13.0 + SOUS_SOL, 5.0), Vector3(0, -SOUS_SOL, 0))
	for y in [4.6, 9.4, 13.0]:
		_boite(_pierre_claire(), Vector3(5.5, 0.4, 5.5), _ici(Vector3(0, y, 0)))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_boite(_pierre_claire(), Vector3(0.7, 13.0, 0.7), _ici(Vector3(x * 2.3, 6.5, z * 2.3)))
	_porte(Vector3(0, 0, 2.55), 0.0, 1.8, 3.0)
	for a in [0.0, PI * 0.5, PI, -PI * 0.5]:
		var t := _ici(Vector3.ZERO, Vector3(0, a, 0))
		_fenetre(t * Vector3(0, 6.2, 2.5), a, 0.7, 1.7)
		var f := t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 11.2, 2.55))
		_tour(_unie(Color(0.85, 0.8, 0.68), 0.6, 0.0, 0.25), [Vector2(1.45, 0.06), Vector2(0, 0.06)], f, 24)
		_tour(_precieux(0.35, 0.8), [Vector2(1.45, 0.0), Vector2(1.45, 0.2), Vector2(1.7, 0.2), Vector2(1.7, 0.0)], f, 24)
		for k in 12:
			var b := TAU * k / 12.0
			_boite(_fer_noir(), Vector3(0.09, 0.28, 0.05), t * Transform3D(Basis(Vector3.BACK, -b), Vector3(sin(b) * 1.2, 11.2 + cos(b) * 1.2, 2.65)))
		_poutre(_fer_noir(), t * Vector3(0, 11.2, 2.68), t * Vector3(0.45, 11.75, 2.68), 0.1, 0.05)
		_poutre(_fer_noir(), t * Vector3(0, 11.2, 2.68), t * Vector3(-0.3, 12.3, 2.68), 0.07, 0.05)
		for s in [-1.0, 1.0]:
			_bloc(_pierre(), Vector3(0.7, 3.4, 0.7), t * Vector3(s * 2.1, 13.2, 2.1), 0.0, false)
	_toit_rond(true, [Vector2(4.0, 16.4), Vector2(2.9, 17.6), Vector2(1.4, 19.8), Vector2(0.0, 23.0)], Vector3.ZERO, 4)
	var cloche := preload("res://scripts/jacquemart.gd").new()
	cloche.name = "Jacquemart"
	cloche.position = Vector3(0, 13.2, 0)
	racine.add_child(cloche)


## Pressoir du clos : une grande vis de bois sur sa maie, des cuves, des tonneaux.
func _pressoir(_r: Dictionary) -> void:
	_halle({})
	var bois := _vieux()
	_tube(bois, Vector3(0, -0.2, -1.6), Vector3(0, 0.5, -1.6), 1.7, 1.75, 20)
	_tube(_unie(Color(0.2, 0.03, 0.06), 0.3, 0.0), Vector3(0, 0.5, -1.6), Vector3(0, 0.95, -1.6), 1.2, 1.2, 20)
	_tube(bois, Vector3(0, 0.95, -1.6), Vector3(0, 1.15, -1.6), 1.25, 1.25, 20)
	_tube(_charpente(Color(0.55, 0.42, 0.3)), Vector3(0, 1.1, -1.6), Vector3(0, 3.6, -1.6), 0.17, 0.17, 10)
	_poutre(bois, Vector3(-1.9, 2.1, -1.6), Vector3(1.9, 2.1, -1.6), 0.16, 0.16)
	_solide_rond(1.75, 2.0, Vector3(0, -0.2, -1.6))
	for k in 3:
		_tube(bois, Vector3(-1.7 + 1.7 * k, 0.55, 3.0), Vector3(-1.7 + 1.7 * k, 0.55, 4.3), 0.55, 0.55, 14)
		for z in [3.15, 3.65, 4.15]:
			_tube(_fer_noir(), Vector3(-1.7 + 1.7 * k, 0.55, z - 0.04), Vector3(-1.7 + 1.7 * k, 0.55, z + 0.04), 0.57, 0.57, 14)
	_solide(Vector3(4.8, 1.2, 1.4), _ici(Vector3(0, 0.5, 3.6)))


## Bouche de forge dans un mur de ville : petit sanctuaire du feu au coin des rues.
func _brasero(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(0.55, -1.0), Vector2(0.5, 0.2), Vector2(0.28, 0.4), Vector2(0.24, 1.0), Vector2(0.3, 1.1)], Transform3D(), 10)
	_tour(_precieux(0.45, 0.7), [Vector2(0.2, 1.05), Vector2(0.62, 1.4), Vector2(0.66, 1.5), Vector2(0.55, 1.5), Vector2(0.3, 1.25)], Transform3D(), 16)
	_tour(_braise(), [Vector2(0.56, 1.44), Vector2(0.3, 1.56), Vector2(0, 1.6)], Transform3D(), 10)
	_solide_rond(0.5, 1.5, Vector3.ZERO)
	_poser_lueur(Vector3(0, 2.1, 0), 1.8, 9.0)


## L'enclume du Marteleur : un bloc de fer haut comme une maison, fendu, au cœur encore rouge.
func _enclume_geante(_r: Dictionary) -> void:
	var fer := _fer_noir()
	_bloc(_pierre(), Vector3(7.0, 1.4 + SOUS_SOL, 4.6), Vector3(0, -SOUS_SOL, 0))
	_bloc(fer, Vector3(5.0, 0.8, 3.0), Vector3(0, 1.4, 0))
	_bloc(fer, Vector3(2.8, 1.5, 1.9), Vector3(0, 2.2, 0))
	_bloc(fer, Vector3(5.8, 1.5, 2.7), Vector3(0, 3.7, 0))
	_tube(fer, Vector3(2.8, 4.6, 0), Vector3(6.2, 5.0, 0), 1.0, 0.12, 14)
	_boite(_braise(), Vector3(0.16, 1.54, 2.76), Transform3D(Basis(Vector3.BACK, 0.24), Vector3(-0.9, 4.45, 0)))
	_boite(_braise(), Vector3(0.1, 1.2, 2.74), Transform3D(Basis(Vector3.BACK, -0.5), Vector3(-0.35, 4.6, 0)))
	# Un marteau oublié dessus, et des chaînes.
	_poutre(_vieux(), Vector3(1.1, 5.3, 0.3), Vector3(-2.8, 7.2, 1.6), 0.26, 0.26)
	_boite(fer, Vector3(1.1, 1.0, 1.7), Transform3D(Basis(Vector3.UP, -0.32) * Basis(Vector3.BACK, 0.42), Vector3(1.3, 5.6, 0.2)))
	_poser_lueur(Vector3(-0.8, 5.0, 2.6), 2.4, 12.0)


## Évent du volcan : un cône de roche soufrée, percé.
func _event(_r: Dictionary) -> void:
	_tour(_unie(Color(0.3, 0.27, 0.22), 0.95, 0.0), [Vector2(2.3, -1.0), Vector2(1.9, 0.1), Vector2(1.2, 0.75), Vector2(0.95, 1.0), Vector2(0.7, 0.9), Vector2(0.6, -0.3)], Transform3D(), 13)
	_tour(_unie(Color(0.55, 0.47, 0.16), 0.9, 0.0), [Vector2(1.06, 0.93), Vector2(0.95, 1.06), Vector2(0.72, 0.98)], Transform3D(), 13)
	_tour(_unie(Color(0.02, 0.015, 0.015), 1.0, 0.0), [Vector2(0.72, 0.5), Vector2(0, 0.45)], Transform3D(), 13)
	_solide_rond(1.5, 0.8, Vector3.ZERO)


func _bouchon(_r: Dictionary) -> void:
	var r := _unie(Color(0.2, 0.17, 0.16), 0.9, 0.0)
	_boite(r, Vector3(1.3, 0.9, 1.1), _ici(Vector3(0, 0.45, 0), Vector3(0.2, 0.4, 0.15)))
	_boite(r, Vector3(0.9, 0.8, 1.2), _ici(Vector3(0.2, 0.5, 0.1), Vector3(-0.3, 1.3, 0.3)))
	_boite(_braise(), Vector3(1.5, 0.05, 1.4), _ici(Vector3(0, 0.34, 0), Vector3(0.1, 0.7, 0.0)))
