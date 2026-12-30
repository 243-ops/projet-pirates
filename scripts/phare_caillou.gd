extends "res://scripts/decor_code.gd"
## Le phare du Caillou : une tour chaulée, son escalier extérieur en colimaçon, la galerie et la lampe.
## Une fois les éclats de lentille rendus à Rosmonde (mission « eclats_lentille »), le joueur monte la rallumer :
## la brume recule alors sur toute la Mer des Brumes (cycle_jour.gd, drapeau « phare_caillou »).
## Repère : +X = vers la grève, y = 0 au sol ; l'escalier part de +X et tourne vers +Z.

const HAUT := 13.0
const LARGE := 1.25
const MARCHES := 65
const PART := 0.12     # angle de la première marche
const TOURNE := 7.6    # angle parcouru par l'escalier
const LIBRE := 1.55    # secteur sans galerie, au-dessus des dernières marches
const GALERIE := 3.35
const MISSION := "eclats_lentille"

var _lampe_haute: Node3D
var _tourne_feu: Node3D
var _lueur: OmniLight3D
var _coeur: MeshInstance3D
var _nuit := 0.0
var _allume := false


static func rayon(y: float) -> float:
	return lerpf(2.75, 2.05, pow(clampf(y / HAUT, 0.0, 1.0), 0.85))


func _ready() -> void:
	_hasard.seed = 285
	_solides()
	_dessiner(_tour_chaulee, 0.0)
	_dessiner(_escalier, 260.0)
	_dessiner(_galerie, 420.0)
	_dessiner(_lanterne, 0.0)
	_verriere()
	_feu_du_phare()
	add_to_group("cite_nuit")
	GameState.partie_chargee.connect(_relire)
	_relire()


static func _bout_s(a: float, r: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


func _bout(a: float, r: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


# --- Collisions ----------------------------------------------------------------------------------------

func _solide(faces: PackedVector3Array, nom: String) -> void:
	var corps := StaticBody3D.new()
	corps.name = nom
	var forme := CollisionShape3D.new()
	var f := ConcavePolygonShape3D.new()
	f.backface_collision = true
	f.set_faces(faces)
	forme.shape = f
	corps.add_child(forme)
	add_child(corps, true)


func _carreau(f: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	f.append_array([a, b, c, a, c, d])


func _solides() -> void:
	var tour := PackedVector3Array()
	var pas := PackedVector3Array()
	for k in 32:
		var a := TAU * k / 32.0
		var b := TAU * (k + 1) / 32.0
		for e in 4:
			var y1 := -1.5 if e == 0 else HAUT * e / 4.0
			var y2 := HAUT * (e + 1) / 4.0
			_carreau(tour, _bout(a, rayon(y1), y1), _bout(b, rayon(y1), y1), _bout(b, rayon(y2), y2), _bout(a, rayon(y2), y2))
	# Une rampe lisse sous les marches, et un garde-corps invisible au-dehors.
	var n := 96
	for k in n:
		var t1 := float(k) / n
		var t2 := float(k + 1) / n
		var a := PART + TOURNE * t1
		var b := PART + TOURNE * t2
		var y1 := HAUT * t1
		var y2 := HAUT * t2
		_carreau(pas, _bout(a, rayon(y1) - 0.2, y1), _bout(b, rayon(y2) - 0.2, y2), _bout(b, rayon(y2) + LARGE, y2), _bout(a, rayon(y1) + LARGE, y1))
		if y1 > 0.5:
			_carreau(pas, _bout(a, rayon(y1) + LARGE - 0.08, y1 - 0.3), _bout(b, rayon(y2) + LARGE - 0.08, y2 - 0.3), _bout(b, rayon(y2) + LARGE - 0.08, y2 + 1.4), _bout(a, rayon(y1) + LARGE - 0.08, y1 + 1.4))
	# La galerie, ouverte là où l'escalier arrive ; le dessus de la tour.
	var debut := PART + TOURNE
	for k in 40:
		var a := debut + (TAU - LIBRE) * k / 40.0
		var b := debut + (TAU - LIBRE) * (k + 1) / 40.0
		_carreau(pas, _bout(a, 1.9, HAUT), _bout(b, 1.9, HAUT), _bout(b, GALERIE, HAUT), _bout(a, GALERIE, HAUT))
		_carreau(pas, _bout(a, GALERIE - 0.12, HAUT), _bout(b, GALERIE - 0.12, HAUT), _bout(b, GALERIE - 0.12, HAUT + 1.5), _bout(a, GALERIE - 0.12, HAUT + 1.5))
	for k in 32:
		pas.append_array([Vector3(0, HAUT, 0), _bout(TAU * k / 32.0, 2.05, HAUT), _bout(TAU * (k + 1) / 32.0, 2.05, HAUT)])
	var fin := debut + TAU - LIBRE
	_carreau(pas, _bout(fin, 2.0, HAUT), _bout(fin, GALERIE, HAUT), _bout(fin, GALERIE, HAUT + 1.5), _bout(fin, 2.0, HAUT + 1.5))
	for k in 12:
		var a := fin + LIBRE * k / 12.0
		var b := fin + LIBRE * (k + 1) / 12.0
		if k < 9:
			_carreau(pas, _bout(a, 2.02, HAUT), _bout(b, 2.02, HAUT), _bout(b, 2.02, HAUT + 1.5), _bout(a, 2.02, HAUT + 1.5))
	_solide(tour, "Tour")
	_solide(pas, "Marches")
	var verre := CollisionShape3D.new()
	verre.shape = CylinderShape3D.new()
	verre.shape.radius = 1.28
	verre.shape.height = 2.8
	verre.position.y = HAUT + 1.4
	var corps := StaticBody3D.new()
	corps.name = "Verriere"
	corps.add_child(verre)
	add_child(corps, true)


# --- Dessin --------------------------------------------------------------------------------------------

func _chaux(bas: float, bande: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/phare.gdshader")
	m.set_shader_parameter("couleur", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + "roche_normale.jpg"))
	m.set_shader_parameter("bruit", load("res://assets/textures/ecume.png"))
	m.set_shader_parameter("bas", bas)
	m.set_shader_parameter("bande", bande)
	m.set_shader_parameter("teinte_bande", Vector3(0.035, 0.085, 0.12))
	return m


func _tour_chaulee() -> void:
	var m := _chaux(0.95, 3.45)
	const COTES := 44
	for e in 14:
		var y1 := -1.5 if e == 0 else HAUT * e / 14.0
		var y2 := HAUT * (e + 1) / 14.0
		for k in COTES:
			var u := TAU * k / COTES
			var v := TAU * (k + 1) / COTES
			_a._quad(m, [_bout(u, rayon(y1), y1), _bout(v, rayon(y1), y1), _bout(v, rayon(y2), y2), _bout(u, rayon(y2), y2)], _bout((u + v) / 2.0, 1, 0),
				[Vector2(u * 2.6, y1), Vector2(v * 2.6, y1), Vector2(v * 2.6, y2), Vector2(u * 2.6, y2)], [], true)
	var dalles := _dalles()
	for k in 26:
		var a := TAU * k / 26.0
		var t := Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO)
		_dalle(dalles[k % 3], Vector3(0.62, 0.55, 0.72), t * _a._ici(Vector3(2.72, 0.12 + 0.05 * (k % 2), 0)))
	# La porte, au pied, à côté de la première marche ; de petites fenêtres au-dessus de l'escalier.
	var porte := Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.62), _bout(-0.62, rayon(0) - 0.12, 0.0))
	var chene := _bois(0.46)
	var fer := Atelier._unie(Color(0.09, 0.08, 0.075), 0.6, 0.6)
	_dalle(dalles[1], Vector3(1.7, 0.2, 0.7), porte * _a._ici(Vector3(0, 0.1, 0.4)))
	for s: float in [-1.0, 1.0]:
		for e in 4:
			_dalle(dalles[(e + 1) % 3], Vector3(0.28 + 0.07 * (e % 2), 0.48, 0.4), porte * _a._ici(Vector3(s * 0.62, 0.42 + 0.49 * e, 0.1)))
	_dalle(dalles[2], Vector3(1.7, 0.34, 0.46), porte * _a._ici(Vector3(0, 2.3, 0.1)))
	for k in 5:
		_a._boite(chene, Vector3(0.196, 1.95, 0.07), porte * _a._ici(Vector3(-0.4 + 0.2 * k, 1.17, 0.12)))
	for y: float in [0.65, 1.7]:
		_a._boite(fer, Vector3(0.9, 0.07, 0.02), porte * _a._ici(Vector3(0, y, 0.165)))
	_anneau(fer, porte * Vector3(0.28, 1.15, 0.18), 0.07, 0.012)
	var verre := Atelier._unie(Color(0.42, 0.27, 0.12), 0.25, 0.0, 0.5)
	for k in 4:
		var a := 1.6 + k * 1.75
		var y := HAUT * (a - PART) / TOURNE + 1.75
		if y > HAUT - 0.8:
			continue
		var t := Transform3D(Basis(Vector3.UP, PI / 2.0 - a), _bout(a, rayon(y) - 0.02, y))
		_a._boite(verre, Vector3(0.42, 0.7, 0.1), t)
		for s: float in [-1.0, 1.0]:
			_dalle(dalles[k % 3], Vector3(0.17, 0.86, 0.3), t * _a._ici(Vector3(s * 0.29, 0, 0)))
		_dalle(dalles[(k + 1) % 3], Vector3(0.84, 0.2, 0.34), t * _a._ici(Vector3(0, 0.5, 0.01)))
		_dalle(dalles[(k + 2) % 3], Vector3(0.88, 0.13, 0.42), t * _a._ici(Vector3(0, -0.45, 0.04)))
		_a._boite(chene, Vector3(0.04, 0.7, 0.05), t * _a._ici(Vector3(0, 0, 0.06)))


## Marches de pierre scellées dans la tour, chacune sur son corbeau ; piquets de fer et cordage au-dehors.
func _escalier() -> void:
	var dalles := _dalles()
	var fer := Atelier._unie(Color(0.1, 0.075, 0.06), 0.75, 0.5)
	var dernier := Vector3.ZERO
	for k in MARCHES:
		var y := HAUT * (k + 0.5) / MARCHES
		var a := PART + TOURNE * (k + 0.5) / MARCHES
		var r := rayon(y)
		var t := Transform3D(Basis(Vector3.UP, -a + _hasard.randfn(0, 0.012)), Vector3.ZERO)
		_dalle(dalles[_hasard.randi() % 3], Vector3(LARGE + 0.3, 0.2, 0.46), t * _a._ici(Vector3(r + LARGE / 2.0 - 0.15, y - 0.02, 0)))
		_dalle(dalles[k % 3], Vector3(0.75, 0.26, 0.3), t * _a._ici(Vector3(r + 0.2, y - 0.22, 0)))
		if y < 1.4:
			# Le bas de la volée est plein.
			_dalle(dalles[(k + 1) % 3], Vector3(LARGE + 0.25, y + 0.8, 0.44), t * _a._ici(Vector3(r + LARGE / 2.0 - 0.18, (y - 0.8) / 2.0 - 0.08, 0)))
		if k % 4 == 1 and k > 1:
			var p := _bout(a, r + LARGE - 0.1, y)
			_a._tube(fer, p, p + Vector3.UP * 1.02, 0.022, 0.018, 6)
			_a._tour(fer, [Vector2(0, -0.04), Vector2(0.036, 0), Vector2(0, 0.04)], _a._ici(p + Vector3.UP * 1.04), 7)
			if dernier != Vector3.ZERO:
				_a._cordage(dernier + Vector3.UP * 0.96, p + Vector3.UP * 0.96, 0.02, 0.06)
				_a._cordage(dernier + Vector3.UP * 0.5, p + Vector3.UP * 0.5, 0.014, 0.08)
			dernier = p


func _galerie() -> void:
	var dalles := _dalles()
	var fer := Atelier._unie(Color(0.1, 0.075, 0.06), 0.7, 0.5)
	var debut := PART + TOURNE
	var n := 26
	var large := (TAU - LIBRE) / n
	for k in n:
		var a := debut + large * (k + 0.5)
		var t := Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO)
		_dalle(dalles[k % 3], Vector3(0.95, 0.2, large * 3.0), t * _a._ici(Vector3(2.88, HAUT - 0.1, 0)))
		_dalle(dalles[(k + 1) % 3], Vector3(0.75, 0.2, large * 2.1), t * _a._ici(Vector3(2.08, HAUT - 0.1, 0)))
		_dalle(dalles[(k + 1) % 3], Vector3(1.0, 0.3, 0.24), t * _a._ici(Vector3(2.45, HAUT - 0.34, 0)))
		_dalle(dalles[(k + 2) % 3], Vector3(0.6, 0.28, 0.22), t * _a._ici(Vector3(2.25, HAUT - 0.6, 0)))
	for k in 14:
		var t := Transform3D(Basis(Vector3.UP, -TAU * k / 14.0), Vector3.ZERO)
		_dalle(dalles[k % 3], Vector3(1.0, 0.2, 0.92), t * _a._ici(Vector3(1.55, HAUT - 0.1, 0)))
	var points: Array[Vector3] = []
	for k in n + 1:
		points.append(_bout(debut + large * k, GALERIE - 0.1, HAUT))
	var fin := debut + TAU - LIBRE
	points.append(_bout(fin, 2.1, HAUT))
	for k in points.size():
		_a._tube(fer, points[k], points[k] + Vector3.UP * 1.06, 0.022, 0.02, 6)
		if k > 0:
			for y: float in [0.36, 0.7, 1.06]:
				_a._tube(fer, points[k - 1] + Vector3.UP * y, points[k] + Vector3.UP * y, 0.026 if y > 1.0 else 0.013, 0.026 if y > 1.0 else 0.013, 6)


## Muret, montants de bronze, coupole de cuivre et girouette en forme de barque.
func _lanterne() -> void:
	var dalles := _dalles()
	var bronze := Atelier._unie(Color(0.2, 0.15, 0.08), 0.45, 0.8)
	var cuivre := Atelier._unie(Color(0.2, 0.4, 0.34), 0.55, 0.45)
	var laiton := Atelier._unie(Color(0.5, 0.35, 0.13), 0.35, 0.85)
	for k in 12:
		_dalle(dalles[k % 3], Vector3(0.24, 0.5, 0.66), Transform3D(Basis(Vector3.UP, -TAU * k / 12.0), Vector3.ZERO) * _a._ici(Vector3(1.16, HAUT + 0.25, 0)))
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 1) / 10.0
		_a._tube(bronze, _bout(a, 1.18, HAUT + 0.5), _bout(a, 1.18, HAUT + 2.75), 0.035, 0.035, 7)
		for y: float in [0.52, 1.6, 2.72]:
			_a._tube(bronze, _bout(a, 1.18, HAUT + y), _bout(b, 1.18, HAUT + y), 0.03, 0.03, 6)
		_a._tube(cuivre, _bout(a, 1.44, HAUT + 2.88), _bout(a, 0.3, HAUT + 3.86), 0.03, 0.02, 6)
	_a._tour(cuivre, [Vector2(1.1, 2.7), Vector2(1.52, 2.74), Vector2(1.52, 2.84), Vector2(1.36, 2.96), Vector2(1.1, 3.28), Vector2(0.7, 3.64), Vector2(0.28, 3.86), Vector2(0.24, 4.06), Vector2(0.34, 4.1), Vector2(0.1, 4.22)],
		_a._ici(Vector3(0, HAUT, 0)), 30)
	_a._tube(bronze, Vector3(0, HAUT + 4.15, 0), Vector3(0, HAUT + 5.7, 0), 0.03, 0.015, 7)
	_a._tour(laiton, [Vector2(0, -0.13), Vector2(0.1, -0.08), Vector2(0.13, 0), Vector2(0.1, 0.08), Vector2(0, 0.13)], _a._ici(Vector3(0, HAUT + 4.42, 0)), 14)
	var g := Transform3D(Basis(Vector3.UP, 0.7), Vector3(0, HAUT + 5.25, 0))
	for k in 8:
		var u := -0.42 + 0.12 * k
		_a._poutre(laiton, g * Vector3(u, 0.16 * pow(u / 0.42, 2.0), 0), g * Vector3(u + 0.12, 0.16 * pow((u + 0.12) / 0.42, 2.0), 0), 0.02, 0.09)
	_a._quad(laiton, [g * Vector3(0.03, 0.1, 0), g * Vector3(0.38, 0.16, 0), g * Vector3(0.03, 0.62, 0), g * Vector3(0.03, 0.6, 0)], g.basis.z)
	_a._quad(laiton, [g * Vector3(0.03, 0.1, 0.004), g * Vector3(0.38, 0.16, 0.004), g * Vector3(0.03, 0.62, 0.004), g * Vector3(0.03, 0.6, 0.004)], -g.basis.z)
	# Le pied de la lampe.
	_a._tour(laiton, [Vector2(0.34, 0.0), Vector2(0.34, 0.08), Vector2(0.12, 0.2), Vector2(0.09, 0.7), Vector2(0.3, 0.82), Vector2(0.42, 0.86), Vector2(0.42, 0.93), Vector2(0.0, 0.93)], _a._ici(Vector3(0, HAUT, 0)), 24)


func _objet(matiere: Material, dessin: Callable) -> MeshInstance3D:
	_a = Atelier.new()
	dessin.call(matiere)
	var vue := MeshInstance3D.new()
	vue.mesh = _a._fondre()
	vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vue.visibility_range_end = 160.0
	add_child(vue)
	return vue


## Vitres, puis la lentille : des anneaux de verre taillé empilés autour de la flamme.
func _verriere() -> void:
	var vitre := StandardMaterial3D.new()
	vitre.albedo_color = Color(0.7, 0.84, 0.86, 0.13)
	vitre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vitre.roughness = 0.04
	vitre.cull_mode = BaseMaterial3D.CULL_DISABLED
	_objet(vitre, func(m: Material) -> void: _a._tour(m, [Vector2(1.17, 0.5), Vector2(1.17, 2.72)], _a._ici(Vector3(0, HAUT, 0)), 10))
	var taille := StandardMaterial3D.new()
	taille.albedo_color = Color(0.62, 0.86, 0.84, 0.42)
	taille.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	taille.roughness = 0.05
	taille.metallic_specular = 0.9
	_lampe_haute = _objet(taille, func(m: Material) -> void:
		for k in 9:
			var y := 1.02 + 0.135 * k
			var r := 0.34 + 0.16 * sin(PI * (k + 0.5) / 9.0)
			_a._tour(m, [Vector2(r - 0.05, y), Vector2(r + 0.05, y + 0.03), Vector2(r + 0.02, y + 0.115), Vector2(r - 0.05, y + 0.12)], _a._ici(Vector3(0, HAUT, 0)), 28))


func _feu_du_phare() -> void:
	_coeur = _objet(Atelier._unie(Color(1.0, 0.72, 0.36), 1.0, 0.0, 7.0), func(m: Material) -> void:
		_a._tour(m, [Vector2(0, 1.0), Vector2(0.1, 1.12), Vector2(0.13, 1.35), Vector2(0.07, 1.75), Vector2(0, 2.05)], _a._ici(Vector3(0, HAUT, 0)), 14))
	_coeur.visibility_range_end = 0.0
	_lueur = OmniLight3D.new()
	_lueur.position.y = HAUT + 1.6
	_lueur.light_color = Color(1.0, 0.78, 0.48)
	_lueur.omni_range = 26.0
	add_child(_lueur)
	_tourne_feu = Node3D.new()
	_tourne_feu.position.y = HAUT + 1.55
	add_child(_tourne_feu)
	var rayon_feu := ShaderMaterial.new()
	rayon_feu.shader = load("res://scenes/world/faisceau.gdshader")
	for cote: float in [0.0, PI]:
		var c := CylinderMesh.new()
		c.top_radius = 0.35
		c.bottom_radius = 7.5
		c.height = 120.0
		c.radial_segments = 32
		c.cap_top = false
		c.cap_bottom = false
		var f := MeshInstance3D.new()
		f.mesh = c
		f.material_override = rayon_feu
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.transform = Transform3D(Basis(Vector3.UP, cote) * Basis(Vector3.RIGHT, -PI / 2.0), Basis(Vector3.UP, cote) * Vector3(0, 0, 60.4))
		_tourne_feu.add_child(f)


func _process(delta: float) -> void:
	if _allume:
		_tourne_feu.rotation.y = fposmod(_tourne_feu.rotation.y + delta * TAU / 18.0, TAU)


func regler_nuit(nuit: float) -> void:
	_nuit = nuit
	_coeur.visible = _allume
	_lueur.visible = _allume
	_lueur.light_energy = lerpf(0.5, 3.2, nuit)
	_tourne_feu.visible = _allume and nuit > 0.05
	(_tourne_feu.get_child(0) as MeshInstance3D).material_override.set_shader_parameter("force", nuit * 0.13)


# --- Allumer -------------------------------------------------------------------------------------------

func _relire() -> void:
	_allume = GameState.drapeaux.get("phare_caillou", false)
	_lampe_haute.visible = _allume
	regler_nuit(_nuit)
	if not _allume and not has_node("Mecanisme"):
		var m: Node3D = load("res://scripts/lampe_caillou.gd").new()
		m.name = "Mecanisme"
		m.position.y = HAUT + 0.9
		add_child(m)


func rallumer() -> void:
	GameState.drapeaux["phare_caillou"] = true
	_relire()
	Sons.jouer("cloche_3", global_position + Vector3.UP * HAUT)
	GameState.afficher_message("Le phare du Caillou brûle de nouveau. La brume recule sur toute la Mer des Brumes.")
	GameState.gagner_xp(80)
	GameState.sauvegarder()
