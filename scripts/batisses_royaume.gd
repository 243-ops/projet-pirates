extends "res://scripts/atelier.gd"
## Grandes bâtisses d'un royaume, dessinées en code : moulin, ruche, rempart, tour, donjon, abbaye en ruine,
## fanal, halle, palissade, ronces, ponton. `creer(genre, réglages)` rend un nœud posé à l'origine,
## façade vers +Z, avec ses collisions. Les pierres descendent sous le sol pour suivre le terrain.

const KIT := "res://assets/quaternius/village-megakit/T_%s.png"
const SOUS_SOL := 5.0

static var _murs := {}
## Couleurs et motifs du royaume en train d'être bâti (constante PALETTE de ses données ; vide = Orvelane) :
## batisses (script à utiliser), pierre, claire, crepi, toit, tuiles, drap, metal, drapeau [2 couleurs], motif (« epis » ou « marteau »).
static var _habit := {}

var _corps := StaticBody3D.new()
var racine := Node3D.new()


static func creer(genre: String, reglages := {}) -> Node3D:
	var avant := _habit
	_habit = reglages.get("palette", avant)
	var b = load(_habit.get("batisses", "res://scripts/batisses_royaume.gd")).new()
	b.call("_" + genre, reglages)
	var forme: ArrayMesh = b._fondre()
	if forme.get_surface_count() > 0:
		var m := MeshInstance3D.new()
		m.name = "Formes"
		m.mesh = forme
		b.racine.add_child(m)
	b.racine.add_child(b._corps)
	_habit = avant
	return b.racine


# --- Matières et collisions ----------------------------------------------------------

## Pierre, crépi… : image du Village MegaKit répétée tous les `metres`, sans coordonnées à calculer.
static func _mur(image: String, metres: float, teinte: Color) -> StandardMaterial3D:
	var cle := [image, metres, teinte]
	if not _murs.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(KIT % (image + "_BaseColor"))
		m.albedo_color = teinte
		m.normal_enabled = true
		m.normal_texture = load(KIT % (image + "_Normal"))
		m.roughness = 0.92
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / metres
		_murs[cle] = m
	return _murs[cle]


static func _pierre() -> StandardMaterial3D:
	return _mur("UnevenBrick", 3.2, _habit.get("pierre", Color(1.12, 1.08, 1.0)))


static func _pierre_claire() -> StandardMaterial3D:
	return _mur("Brick", 2.6, _habit.get("claire", Color(1.0, 0.97, 0.9)))


static func _crepi(c := Color(1.25, 1.2, 1.1)) -> StandardMaterial3D:
	return _mur("Plaster", 4.0, c * _habit.get("crepi", Color.WHITE))


## Tuiles (rouges) ou ardoises ; demandent des coordonnées de texture.
static func _couverture(ardoise: bool) -> StandardMaterial3D:
	var teinte: Color = _habit.get("toit" if ardoise else "tuiles", Color.WHITE)
	var cle := [ardoise, teinte]
	if not _murs.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/royaume/ardoises.png" if ardoise else KIT % "RoundTiles_BaseColor")
		m.albedo_color = teinte
		m.normal_enabled = true
		m.normal_texture = load(KIT % "RoundTiles_Normal")
		m.roughness = 0.75 if ardoise else 0.88
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_murs[cle] = m
	return _murs[cle]


## Le métal précieux du pays (épis de faîtage, franges) : or, ou cuivre.
static func _precieux(rugosite: float, metal: float) -> StandardMaterial3D:
	return _unie(_habit.get("metal", Color(0.85, 0.62, 0.2)), rugosite, metal)


static func _vitre() -> StandardMaterial3D:
	return _unie(Color(1.0, 0.74, 0.4), 0.3, 0.0, 0.9)


static func _drap(c: Color) -> StandardMaterial3D:
	var m := _unie(c, 0.95, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _solide(taille: Vector3, tr: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = taille
	c.transform = tr
	_corps.add_child(c)


func _solide_rond(r: float, h: float, p: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = CylinderShape3D.new()
	c.shape.radius = r
	c.shape.height = h
	c.position = p + Vector3.UP * h * 0.5
	_corps.add_child(c)


## Bloc plein et solide posé sur y = `bas`.
func _bloc(m: Material, taille: Vector3, p: Vector3, tourne := 0.0, solide := true) -> void:
	var t := _ici(p + Vector3.UP * taille.y * 0.5, Vector3(0, tourne, 0))
	_boite(m, taille, t)
	if solide:
		_solide(taille, t)


# --- Morceaux partagés ----------------------------------------------------------------

## Toit tourné (cône, bulbe) avec ses tuiles.
func _toit_rond(ardoise: bool, profil: Array, p: Vector3, cotes := 16) -> void:
	var m := _couverture(ardoise)
	var large := 0.0
	for q in profil:
		large = maxf(large, q.x)
	var tours := maxf(2.0, roundf(TAU * large / 3.0))
	var v := 0.0
	for i in profil.size() - 1:
		var a: Vector2 = profil[i]
		var b: Vector2 = profil[i + 1]
		var v2 := v + a.distance_to(b) / 3.0
		for k in cotes:
			var o1 := Vector3(cos(TAU * k / cotes), 0, sin(TAU * k / cotes))
			var o2 := Vector3(cos(TAU * (k + 1) / cotes), 0, sin(TAU * (k + 1) / cotes))
			var u1 := tours * k / cotes
			var u2 := tours * (k + 1) / cotes
			_quad(m, [p + o1 * a.x + Vector3.UP * a.y, p + o2 * a.x + Vector3.UP * a.y, p + o2 * b.x + Vector3.UP * b.y, p + o1 * b.x + Vector3.UP * b.y],
				(o1 + o2) * absf(b.y - a.y) + Vector3.UP * large, [Vector2(u1, -v), Vector2(u2, -v), Vector2(u2, -v2), Vector2(u1, -v2)], [], true)
		v = v2


## Toit à deux pans (faîte selon Z) ou à quatre pans (`croupe` > 0) : largeur, longueur, hauteur.
func _toit(ardoise: bool, l: float, p: float, h: float, tr: Transform3D, croupe := 0.0) -> void:
	var m := _couverture(ardoise)
	var x := l * 0.5
	var z := p * 0.5
	var f := z - croupe
	var pan := Vector2(x, h).length() / 3.0
	for s in [-1.0, 1.0]:
		_quad(m, [tr * Vector3(s * x, 0, -z), tr * Vector3(s * x, 0, z), tr * Vector3(0, h, f), tr * Vector3(0, h, -f)], tr.basis * Vector3(s * h, x, 0),
			[Vector2(-z / 3.0, 0), Vector2(z / 3.0, 0), Vector2(f / 3.0, -pan), Vector2(-f / 3.0, -pan)])
		if croupe > 0.0:
			var bout := Vector2(croupe, h).length() / 3.0
			_quad(m, [tr * Vector3(-x, 0, s * z), tr * Vector3(x, 0, s * z), tr * Vector3(0.01, h, s * f), tr * Vector3(-0.01, h, s * f)], tr.basis * Vector3(0, croupe, s * h),
				[Vector2(-x / 3.0, 0), Vector2(x / 3.0, 0), Vector2(0, -bout), Vector2(0, -bout)])


## Fenêtre étroite en plein cintre, tournée vers `dehors`.
func _fenetre(p: Vector3, angle: float, large := 0.9, haut := 1.9) -> void:
	var t := _ici(p, Vector3(0, angle, 0))
	_boite(_vitre(), Vector3(large, haut, 0.12), t)
	var cadre := _pierre_claire()
	for s in [-1.0, 1.0]:
		_boite(cadre, Vector3(0.24, haut + 0.2, 0.34), t * _ici(Vector3(s * (large * 0.5 + 0.1), 0, 0.02)))
	_boite(cadre, Vector3(large + 0.7, 0.26, 0.44), t * _ici(Vector3(0, -haut * 0.5 - 0.1, 0.04)))
	for k in 5:
		var a := PI * (k + 0.5) / 5.0
		_boite(cadre, Vector3(0.3, large * 0.42, 0.36), t * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * large * 0.55, haut * 0.5 + sin(a) * large * 0.5 - 0.1, 0.02)))
	var plomb := _unie(Color(0.13, 0.12, 0.12), 0.6, 0.5)
	_boite(plomb, Vector3(0.05, haut, 0.16), t)
	for k in 3:
		_boite(plomb, Vector3(large, 0.05, 0.16), t * _ici(Vector3(0, haut * (k - 1) * 0.28, 0)))


## Pan de mur percé d'une arche : le mur va de -l/2 à l/2, l'arche a ses pieds à y = pied.
func _pan_arche(m: Material, tr: Transform3D, l: float, h: float, ep: float, ouverture: float, bas: float, pied: float, h_gauche := -1.0) -> void:
	var r := ouverture * 0.5
	var hg := h if h_gauche < 0.0 else h_gauche
	var haut := func(x: float) -> float: return lerpf(hg, h, x / l + 0.5)
	for s in [-1.0, 1.0]:
		var large := l * 0.5 - r
		var x: float = s * (r + large * 0.5)
		var y1: float = haut.call(x)
		var taille := Vector3(large, y1 + SOUS_SOL, ep)
		var ou: Transform3D = tr * _ici(Vector3(x, (y1 - SOUS_SOL) * 0.5, 0))
		_boite(m, taille, ou)
		_solide(taille, ou)
	if bas > -SOUS_SOL:
		var ou := tr * _ici(Vector3(0, (bas - SOUS_SOL) * 0.5, 0))
		_boite(m, Vector3(ouverture, bas + SOUS_SOL, ep), ou)
		_solide(Vector3(ouverture, bas + SOUS_SOL, ep), ou)
	if minf(h, hg) <= pied + r:
		return
	var n := 8
	for k in n:
		var a := PI * k / n
		var b := PI * (k + 1) / n
		var pa := Vector3(cos(a) * r, pied + sin(a) * r, 0)
		var pb := Vector3(cos(b) * r, pied + sin(b) * r, 0)
		var ha := Vector3(pa.x, haut.call(pa.x), 0)
		var hb := Vector3(pb.x, haut.call(pb.x), 0)
		for s in [-1.0, 1.0]:
			var e := Vector3(0, 0, s * ep * 0.5)
			_quad(m, [tr * (pa + e), tr * (pb + e), tr * (hb + e), tr * (ha + e)], tr.basis * Vector3(0, 0, s))
		var e := Vector3(0, 0, ep * 0.5)
		_quad(m, [tr * (pa - e), tr * (pa + e), tr * (pb + e), tr * (pb - e)], tr.basis * -Vector3(cos((a + b) * 0.5), sin((a + b) * 0.5), 0))
		_quad(m, [tr * (ha - e), tr * (ha + e), tr * (hb + e), tr * (hb - e)], tr.basis * Vector3.UP)
	# Claveaux : l'arc de pierre claire autour de l'ouverture.
	for k in 9:
		var a := PI * (k + 0.5) / 9.0
		_boite(_pierre_claire(), Vector3(0.42, r * 0.36, ep + 0.14), tr * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * (r + 0.16), pied + sin(a) * (r + 0.16), 0)))


func _creneaux(a: Vector3, b: Vector3, ep: float) -> void:
	var d := b - a
	var n := maxi(1, int(d.length() / 1.8))
	var tourne := atan2(d.x, d.z)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		_boite(_pierre(), Vector3(ep, 1.0, 0.95), _ici(p + Vector3.UP * 0.5, Vector3(0, tourne, 0)))
		_boite(_pierre_claire(), Vector3(ep + 0.12, 0.14, 1.05), _ici(p + Vector3.UP * 1.05, Vector3(0, tourne, 0)))


## Banderole pendue à un mur, aux couleurs du royaume (bleu nuit et or, trois épis).
func _banniere(p: Vector3, angle: float, l: float, h: float) -> void:
	var t := _ici(p, Vector3(0, angle, 0))
	var or_ := _precieux(0.5, 0.4)
	_boite(_charpente(Color(0.4, 0.28, 0.18)), Vector3(l + 0.5, 0.12, 0.12), t * _ici(Vector3(0, 0, 0.3)))
	var m := _drap(_habit.get("drap", Color(0.07, 0.13, 0.32)))
	var z := 0.3
	_quad(m, [t * Vector3(-l / 2, 0, z), t * Vector3(l / 2, 0, z), t * Vector3(l / 2, -h, z), t * Vector3(0, -h - l * 0.4, z)], t.basis.z)
	_quad(m, [t * Vector3(-l / 2, 0, z), t * Vector3(0, -h - l * 0.4, z), t * Vector3(-l / 2, -h, z), t * Vector3(-l / 2, -h * 0.5, z)], t.basis.z)
	for s in [-1.0, 1.0]:
		_boite(or_, Vector3(l * 0.06, h, 0.03), t * _ici(Vector3(s * l * 0.44, -h * 0.5, z)))
	if _habit.get("motif", "epis") == "marteau":
		# Un marteau dressé au-dessus d'une flamme.
		_boite(or_, Vector3(l * 0.09, l * 0.78, 0.03), t * _ici(Vector3(0, -h * 0.55, z + 0.02)))
		_boite(or_, Vector3(l * 0.5, l * 0.24, 0.04), t * _ici(Vector3(0, -h * 0.55 + l * 0.36, z + 0.02)))
		_boite(or_, Vector3(l * 0.1, l * 0.34, 0.04), t * _ici(Vector3(l * 0.24, -h * 0.55 + l * 0.36, z + 0.02)))
		for s in [-1.0, 1.0]:
			_boite(or_, Vector3(l * 0.07, l * 0.4, 0.03), t * Transform3D(Basis(Vector3.BACK, s * 0.7), Vector3(s * l * 0.16, -h * 0.55 - l * 0.44, z + 0.02)))
		return
	for k in [-1.0, 0.0, 1.0]:
		var tige: Transform3D = t * Transform3D(Basis(Vector3.BACK, -k * 0.35), Vector3(k * l * 0.1, -h * 0.55, z + 0.02))
		_boite(or_, Vector3(l * 0.04, l * 0.7, 0.03), tige)
		for g in 3:
			for s in [-1.0, 1.0]:
				_boite(or_, Vector3(l * 0.05, l * 0.15, 0.03), tige * Transform3D(Basis(Vector3.BACK, -s * 0.6), Vector3(s * l * 0.05, l * (0.18 + 0.11 * g), 0)))


func _porte(p: Vector3, angle: float, l: float, h: float) -> void:
	var t := _ici(p, Vector3(0, angle, 0))
	var bois := _charpente(Color(0.42, 0.29, 0.19))
	var fer := _unie(Color(0.15, 0.15, 0.16), 0.5, 0.7)
	var n := maxi(4, int(l / 0.4))
	for i in n:
		var x := (float(i) + 0.5) / n * 2.0 - 1.0
		var hh := h - l * 0.5 + sqrt(maxf(0.0, 1.0 - x * x)) * l * 0.5
		_boite(bois, Vector3(l / n - 0.03, hh, 0.18), t * _ici(Vector3(x * l * 0.5, hh * 0.5, 0.0)))
	for y in [0.2, 0.62]:
		_boite(fer, Vector3(l * 0.94, 0.12, 0.24), t * _ici(Vector3(0, y * h, 0)))
	_tube(fer, t * Vector3(l * 0.16, h * 0.42, 0.1), t * Vector3(l * 0.16, h * 0.42, 0.24), 0.12, 0.12, 8)
	for k in 9:
		var a := PI * (k + 0.5) / 9.0
		_boite(_pierre_claire(), Vector3(0.45, 0.5, 0.5), t * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * (l * 0.5 + 0.2), h - l * 0.5 + sin(a) * (l * 0.5 + 0.2), 0)))
	for s in [-1.0, 1.0]:
		_boite(_pierre_claire(), Vector3(0.45, h - l * 0.5, 0.5), t * _ici(Vector3(s * (l * 0.5 + 0.2), (h - l * 0.5) * 0.5, 0)))


func _oriflamme(p: Vector3, h: float, taille := 2.4) -> void:
	var bois := _charpente(Color(0.45, 0.33, 0.22))
	_tube(bois, p, p + Vector3.UP * h, 0.09, 0.05, 6)
	var f := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.orientation = PlaneMesh.FACE_Z
	plan.size = Vector2(taille, taille * 0.5)
	plan.subdivide_width = 10
	plan.center_offset = Vector3(taille * 0.5, 0, 0)
	f.mesh = plan
	f.material_override = _drapeau()
	f.position = p + Vector3.UP * (h - taille * 0.28)
	f.visibility_range_end = 400.0
	racine.add_child(f)


static func _drapeau() -> ShaderMaterial:
	var couleurs: Array = _habit.get("drapeau", [Color(0.19, 0.27, 0.48), Color(0.88, 0.72, 0.35)])
	if not _murs.has(couleurs):
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec3 drap : source_color;
uniform vec3 raie : source_color;
void vertex() {
	float t = TIME * 5.0 - UV.x * 7.0 + NODE_POSITION_WORLD.x;
	VERTEX.z += sin(t) * 0.22 * UV.x;
	VERTEX.y += sin(t * 0.7) * 0.08 * UV.x - UV.x * UV.x * 0.2;
	NORMAL = normalize(vec3(cos(t) * 0.5 * UV.x, 0.0, 1.0));
}
void fragment() {
	float bande = step(0.36, UV.y) * step(UV.y, 0.64);
	ALBEDO = mix(drap, raie, bande);
	ROUGHNESS = 0.9;
	BACKLIGHT = ALBEDO * 0.4;
}"""
		m.set_shader_parameter("drap", couleurs[0])
		m.set_shader_parameter("raie", couleurs[1])
		_murs[couleurs] = m
	return _murs[couleurs]


# --- Bâtisses ---------------------------------------------------------------------------

## Moulin à vent : base de pierre, tour crépie, galerie, calotte de tuiles, quatre ailes qui tournent.
func _moulin(_r: Dictionary) -> void:
	var bois := _charpente(Color(0.62, 0.47, 0.33))
	var sombre := _charpente(Color(0.4, 0.29, 0.2))
	_tour(_pierre(), [Vector2(4.0, -SOUS_SOL), Vector2(3.8, 1.8), Vector2(3.6, 1.9)], Transform3D(), 20)
	_tour(_crepi(), [Vector2(3.55, 1.9), Vector2(2.6, 10.2), Vector2(2.75, 10.4)], Transform3D(), 20)
	for y in [1.95, 10.3]:
		var rr := 3.6 if y < 5.0 else 2.75
		for k in 20:
			var a := TAU * (k + 0.5) / 20.0
			_boite(_pierre_claire(), Vector3(rr * 0.34, 0.3, 0.3), _ici(Vector3(sin(a) * rr, y, cos(a) * rr), Vector3(0, a, 0)))
	# Galerie de bois et ses jambes de force.
	for k in 24:
		var a := TAU * k / 24.0
		var b := TAU * (k + 1) / 24.0
		var c := (a + b) * 0.5
		_boite(bois, Vector3(1.24, 0.1, 1.5), _ici(Vector3(sin(c) * 3.95, 4.6, cos(c) * 3.95), Vector3(0, c, 0)))
		var p1 := Vector3(sin(a) * 4.6, 4.65, cos(a) * 4.6)
		var p2 := Vector3(sin(b) * 4.6, 4.65, cos(b) * 4.6)
		_poutre(sombre, p1 + Vector3.UP * 0.95, p2 + Vector3.UP * 0.95, 0.09, 0.09)
		_poutre(sombre, p1 + Vector3.UP * 0.5, p2 + Vector3.UP * 0.5, 0.05, 0.05)
		if k % 2 == 0:
			_poutre(sombre, p1, p1 + Vector3.UP * 0.98, 0.09, 0.09)
			_poutre(sombre, Vector3(sin(a) * 3.35, 3.1, cos(a) * 3.35), Vector3(sin(a) * 4.45, 4.5, cos(a) * 4.45), 0.14, 0.14)
	_porte(Vector3(0, 0, 3.82), 0.0, 1.5, 2.5)
	for f in [[PI * 0.5, 3.4, 3.42], [-PI * 0.5, 3.4, 3.42], [0.0, 7.0, 3.0], [PI, 7.0, 3.0], [PI, 3.2, 3.44]]:
		_fenetre(Vector3(sin(f[0]) * f[2], f[1], cos(f[0]) * f[2]), f[0], 0.7, 1.1)
	_toit_rond(false, [Vector2(3.15, 10.2), Vector2(2.75, 11.0), Vector2(1.9, 12.4), Vector2(0.8, 13.5), Vector2(0.0, 13.9)], Vector3.ZERO, 20)
	_tube(sombre, Vector3(0, 11.2, 0), Vector3(0, 11.45, 3.9), 0.26, 0.2, 8)
	_solide_rond(3.75, 13.0, Vector3.DOWN)
	# Les ailes : un second maillage qui tourne.
	var b = load("res://scripts/batisses_royaume.gd").new()
	b._ailes()
	var ailes := MeshInstance3D.new()
	ailes.name = "Ailes"
	ailes.mesh = b._fondre()
	b.racine.free()
	b._corps.free()
	ailes.position = Vector3(0, 11.45, 3.95)
	ailes.rotation.x = -0.06
	ailes.set_script(preload("res://scripts/tourne.gd"))
	racine.add_child(ailes)


func _ailes() -> void:
	var bois := _charpente(Color(0.45, 0.33, 0.23))
	var toile := _drap(Color(0.88, 0.82, 0.68))
	_tube(bois, Vector3(0, 0, -0.25), Vector3(0, 0, 0.35), 0.45, 0.32, 10)
	for i in 4:
		var t := Transform3D(Basis(Vector3.BACK, PI * 0.5 * i + 0.4), Vector3.ZERO)
		_poutre(bois, t * Vector3.ZERO, t * Vector3(0, 8.6, 0), 0.2, 0.2)
		for k in 12:
			var y := 1.7 + 0.6 * k
			_poutre(bois, t * Vector3(-0.35, y, 0.02), t * Vector3(1.75, y, -0.16), 0.06, 0.06)
		for x in [0.9, 1.75]:
			_poutre(bois, t * Vector3(x, 1.6, -0.09 * x), t * Vector3(x, 8.4, -0.09 * x), 0.06, 0.06)
		_quad(toile, [t * Vector3(0.12, 2.2, 0.08), t * Vector3(1.7, 2.2, -0.06), t * Vector3(1.7, 8.3, -0.06), t * Vector3(0.12, 8.3, 0.08)], Vector3.BACK)


## Ruche de paille sur son banc de bois, avec ses abeilles.
func _ruche(r: Dictionary) -> void:
	var paille := _unie(Color(0.8, 0.6, 0.28), 0.95, 0.0)
	var ombre := _unie(Color(0.55, 0.38, 0.16), 0.95, 0.0)
	var bois := _charpente(Color(0.6, 0.46, 0.34))
	var n: int = r.get("nombre", 3)
	var l := n * 1.05
	_boite(bois, Vector3(l + 0.2, 0.1, 0.9), _ici(Vector3(0, 0.62, 0)))
	for x in [-l * 0.5 + 0.1, l * 0.5 - 0.1]:
		for z in [-0.35, 0.35]:
			_poutre(bois, Vector3(x, -0.6, z), Vector3(x, 0.6, z), 0.11, 0.11)
	_solide(Vector3(l + 0.2, 1.6, 0.9), _ici(Vector3(0, 0.8, 0)))
	for i in n:
		var c := Vector3((i - (n - 1) * 0.5) * 1.05, 0.67, 0)
		var profil := []
		for k in 9:
			var u := k / 8.0
			var rr := 0.44 * sqrt(maxf(0.0, 1.0 - pow(u, 2.6))) + 0.02
			profil.append(Vector2(rr, u * 0.86))
			if k < 8:
				profil.append(Vector2(rr + 0.035, u * 0.86 + 0.055))
		_tour(paille, profil, _ici(c), 14)
		_boite(ombre, Vector3(0.2, 0.1, 0.1), _ici(c + Vector3(0, 0.08, 0.44)))
		_tour(paille, [Vector2(0.05, 0.84), Vector2(0.08, 0.92), Vector2(0.0, 0.98)], _ici(c), 8)
	var abeilles := CPUParticles3D.new()
	abeilles.amount = 10 * n
	abeilles.lifetime = 3.0
	abeilles.preprocess = 3.0
	var grain := SphereMesh.new()
	grain.radius = 0.022
	grain.height = 0.04
	grain.radial_segments = 5
	grain.rings = 3
	grain.material = _unie(Color(0.75, 0.48, 0.06), 0.6, 0.0)
	abeilles.mesh = grain
	abeilles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	abeilles.emission_box_extents = Vector3(l * 0.5, 0.5, 0.6)
	abeilles.gravity = Vector3.ZERO
	abeilles.spread = 180.0
	abeilles.initial_velocity_min = 0.4
	abeilles.initial_velocity_max = 1.1
	abeilles.tangential_accel_min = -3.0
	abeilles.tangential_accel_max = 3.0
	abeilles.radial_accel_min = -1.5
	abeilles.radial_accel_max = -0.5
	abeilles.position = Vector3(0, 1.4, 0.7)
	abeilles.visibility_range_end = 40.0
	racine.add_child(abeilles)


## Courtine crénelée de a vers b (points au sol) : `haut` = hauteur du chemin de ronde au-dessus du repère.
func _courtine(r: Dictionary) -> void:
	var a: Vector3 = r["a"]
	var b: Vector3 = r["b"]
	var h: float = r.get("haut", 7.0)
	var ep := 1.9
	var d := b - a
	d.y = 0.0
	var tourne := atan2(d.x, d.z)
	var bas := minf(a.y, b.y) - SOUS_SOL
	var milieu := (a + b) * 0.5
	var taille := Vector3(ep, h - bas, d.length())
	var t := _ici(Vector3(milieu.x, (h + bas) * 0.5, milieu.z), Vector3(0, tourne, 0))
	_boite(_pierre(), taille, t)
	_solide(taille + Vector3(0, 1.0, 0), t)
	var cote := Vector3(cos(tourne), 0, -sin(tourne))
	var au := Vector3(0, h, 0)
	var p1 := Vector3(a.x, 0, a.z) + au
	var p2 := Vector3(b.x, 0, b.z) + au
	_poutre(_pierre_claire(), p1 - Vector3.UP * 0.5, p2 - Vector3.UP * 0.5, ep + 0.5, 0.3)
	_creneaux(p1 + cote * (ep * 0.5 - 0.1), p2 + cote * (ep * 0.5 - 0.1), 0.45)
	# Contreforts tous les 7 m.
	var n := int(d.length() / 7.0)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		for s in [-1.0, 1.0]:
			_boite(_pierre(), Vector3(0.9, h - bas - 1.4, 1.3), _ici(Vector3(p.x, (h - 1.4 + bas) * 0.5, p.z) + cote * s * (ep * 0.5 + 0.3), Vector3(0, tourne, 0)))


## Tour ronde : rayon, hauteur, toit d'ardoise ou créneaux.
func _tour_ronde(r: Dictionary) -> void:
	_fut(Vector3.ZERO, r.get("rayon", 3.4), r.get("haut", 13.0), r.get("toit", true), r.get("bas", SOUS_SOL))


func _fut(p: Vector3, r: float, h: float, toit: bool, bas := SOUS_SOL) -> void:
	_tour(_pierre(), [Vector2(r * 1.14, -bas), Vector2(r * 1.08, 0.8), Vector2(r, 1.6), Vector2(r * 0.97, h - 2.2), Vector2(r * 1.2, h - 1.3), Vector2(r * 1.2, h)], _ici(p), 20)
	_solide_rond(r * 1.05, h + bas, p + Vector3.DOWN * bas)
	for y in [h - 2.3, h * 0.5]:
		for k in 20:
			var a := TAU * (k + 0.5) / 20.0
			_boite(_pierre_claire(), Vector3(r * 0.34, 0.28, 0.3), _ici(p + Vector3(sin(a) * r, y, cos(a) * r), Vector3(0, a, 0)))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var y := h * (0.36 if k % 2 == 0 else 0.7)
		_fenetre(p + Vector3(sin(a) * r * 0.99, y, cos(a) * r * 0.99), a, 0.5, 1.3)
	if toit:
		_toit_rond(true, [Vector2(r * 1.42, h - 0.3), Vector2(r * 1.02, h + r * 0.75), Vector2(r * 0.5, h + r * 1.9), Vector2(0.0, h + r * 3.1)], p, 20)
		_tour(_precieux(0.35, 0.8), [Vector2(0.05, 0), Vector2(0.22, 0.25), Vector2(0.05, 0.5), Vector2(0.03, 1.3), Vector2(0, 1.4)], _ici(p + Vector3.UP * (h + r * 3.05)), 8)
	else:
		for k in 12:
			var a := TAU * k / 12.0
			_boite(_pierre(), Vector3(r * 0.36, 1.1, 0.45), _ici(p + Vector3(sin(a) * r * 1.12, h + 0.55, cos(a) * r * 1.12), Vector3(0, a, 0)))


## Porte fortifiée : deux tours et un passage voûté de 5 m.
func _chatelet(r: Dictionary) -> void:
	var h: float = r.get("haut", 9.0)
	for s in [-1.0, 1.0]:
		_fut(Vector3(s * 5.4, 0, 0), 2.6, h + 3.5, true)
	_pan_arche(_pierre(), Transform3D(), 8.0, h, 3.4, 5.0, -SOUS_SOL, 3.0)
	_creneaux(Vector3(-3.0, h, 1.5), Vector3(3.0, h, 1.5), 0.45)
	_banniere(Vector3(-3.35, h - 0.8, 1.65), 0.0, 0.9, 3.0)
	_banniere(Vector3(3.35, h - 0.8, 1.65), 0.0, 0.9, 3.0)
	# Herse relevée.
	var fer := _unie(Color(0.14, 0.14, 0.15), 0.5, 0.7)
	for i in 9:
		var x := -2.2 + 0.55 * i
		var y := 3.0 + sqrt(maxf(0.0, 6.25 - x * x))
		_poutre(fer, Vector3(x, 4.3, 0.2), Vector3(x, y, 0.2), 0.09, 0.09)
	_poutre(fer, Vector3(-2.2, 4.6, 0.2), Vector3(2.2, 4.6, 0.2), 0.08, 0.08)


## Le donjon : grand logis à toit d'ardoise, tourelles d'angle, grande tour derrière.
func _donjon(_r: Dictionary) -> void:
	var L := 22.0
	var P := 14.0
	var H := 13.0
	_bloc(_pierre(), Vector3(L, H + SOUS_SOL, P), Vector3(0, -SOUS_SOL, 0))
	_boite(_pierre_claire(), Vector3(L + 0.6, 0.45, P + 0.6), _ici(Vector3(0, 6.6, 0)))
	_boite(_pierre_claire(), Vector3(L + 0.9, 0.6, P + 0.9), _ici(Vector3(0, H, 0)))
	_toit(true, P + 1.8, L + 1.8, 8.5, _ici(Vector3(0, H + 0.2, 0), Vector3(0, PI * 0.5, 0)), 5.0)
	for s in [-1.0, 1.0]:
		_fut(Vector3(s * L * 0.5, 0, P * 0.5), 2.3, H + 4.0, true)
		_fut(Vector3(s * L * 0.5, 0, -P * 0.5), 2.3, H + 2.0, true)
	_fut(Vector3(-4.0, 0, -P * 0.5 - 1.5), 4.0, 27.0, true)
	for i in 6:
		var x := -7.5 + 3.0 * i
		if absf(x) > 3.5:
			_fenetre(Vector3(x, 4.0, P * 0.5), 0.0, 1.1, 2.4)
		_fenetre(Vector3(x, 9.6, P * 0.5), 0.0, 1.1, 2.8)
		_fenetre(Vector3(x, 9.6, -P * 0.5), PI, 1.1, 2.8)
	for z in [-3.5, 0.0, 3.5]:
		_fenetre(Vector3(L * 0.5, 9.6, z), PI * 0.5, 1.1, 2.8)
		_fenetre(Vector3(-L * 0.5, 9.6, z), -PI * 0.5, 1.1, 2.8)
	# Perron, grande porte et bannières.
	for k in 5:
		_bloc(_pierre_claire(), Vector3(8.0 - k * 0.6, 0.22, 3.4 - k * 0.55), Vector3(0, 0.22 * k, P * 0.5 + 1.7 - k * 0.27), 0.0, k == 4)
	var pente := Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 0.42, P * 0.5 + 2.4))
	_solide(Vector3(6.5, 0.3, 3.2), pente)
	_porte(Vector3(0, 1.1, P * 0.5 + 0.05), 0.0, 3.2, 4.6)
	_banniere(Vector3(-3.0, 11.6, P * 0.5), 0.0, 1.5, 6.0)
	_banniere(Vector3(3.0, 11.6, P * 0.5), 0.0, 1.5, 6.0)
	for x in [-5.0, 2.0, 7.0]:
		# Lucarnes.
		_boite(_crepi(), Vector3(1.6, 1.9, 2.4), _ici(Vector3(x, H + 1.9, P * 0.5 - 1.2)))
		_fenetre(Vector3(x, H + 1.9, P * 0.5 + 0.02), 0.0, 0.8, 1.1)
		_toit(true, 2.3, 3.4, 1.4, _ici(Vector3(x, H + 2.85, P * 0.5 - 1.3)))
	_oriflamme(Vector3(-4.0, 39.0, -P * 0.5 - 1.5), 5.0, 4.0)


## Halle du marché : poteaux, charpente et grand toit de tuiles.
func _halle(_r: Dictionary) -> void:
	var bois := _charpente(Color(0.55, 0.4, 0.28))
	for x in [-3.4, 3.4]:
		for z in [-5.4, -1.8, 1.8, 5.4]:
			_bloc(_pierre_claire(), Vector3(0.7, 1.6, 0.7), Vector3(x, -1.0, z))
			_bloc(bois, Vector3(0.36, 3.4, 0.36), Vector3(x, 0.6, z))
			_poutre(bois, Vector3(x, 2.9, z), Vector3(x * 0.72, 3.95, z), 0.18, 0.18)
			for s in [-1.0, 1.0]:
				_poutre(bois, Vector3(x, 2.9, z), Vector3(x, 3.95, z + s * 0.9), 0.18, 0.18)
	for x in [-3.4, 3.4]:
		_poutre(bois, Vector3(x, 4.05, -6.2), Vector3(x, 4.05, 6.2), 0.3, 0.34)
	for z in [-5.4, -1.8, 1.8, 5.4]:
		_poutre(bois, Vector3(-4.2, 4.1, z), Vector3(4.2, 4.1, z), 0.28, 0.3)
		_poutre(bois, Vector3(0, 4.1, z), Vector3(0, 7.6, z), 0.24, 0.24)
		for s in [-1.0, 1.0]:
			_poutre(bois, Vector3(s * 4.3, 4.1, z), Vector3(0, 7.7, z), 0.2, 0.2)
	_toit(false, 10.0, 14.0, 3.9, _ici(Vector3(0, 4.0, 0)), 2.6)


## Abbaye en ruine : murs percés d'arches, écroulés par endroits, piliers et gravats.
func _abbaye(_r: Dictionary) -> void:
	var h := RandomNumberGenerator.new()
	h.seed = 77
	var m := _mur("UnevenBrick", 3.4, Color(0.95, 1.0, 0.88))
	var hauteurs := [[9.5, 8.6, 6.0, 3.0, 5.2, 9.0], [9.5, 5.0, 2.2, 4.4, 8.0, 9.4]]
	for cote in 2:
		var s := -1.0 if cote == 0 else 1.0
		for i in 5:
			var t := _ici(Vector3(s * 7.0, 0, -10.0 + 5.0 * i), Vector3(0, PI * 0.5, 0))
			_pan_arche(m, t, 5.0, hauteurs[cote][i], 1.0, 2.2, 1.0, 4.6, hauteurs[cote][i + 1])
			var hh: float = maxf(2.0, hauteurs[cote][i] - 1.2)
			_bloc(m, Vector3(1.5, hh + 3.0, 1.1), Vector3(s * 7.7, -3.0, -12.5 + 5.0 * i))
	# Façade et chevet.
	_pan_arche(m, _ici(Vector3(0, 0, 12.5)), 14.0, 11.5, 1.2, 3.6, -SOUS_SOL, 3.4, 8.0)
	_pan_arche(m, _ici(Vector3(0, 0, -12.5)), 14.0, 9.5, 1.2, 5.0, 1.6, 5.0, 9.8)
	# Rosace.
	for k in 14:
		var a := TAU * k / 14.0
		_boite(_pierre_claire(), Vector3(0.5, 0.36, 1.4), Transform3D(Basis(Vector3.BACK, a), Vector3(0, 7.6, 12.5) + Vector3(-sin(a), cos(a), 0) * 1.4))
	_tour(_unie(Color(0.09, 0.11, 0.17), 0.4, 0.2), [Vector2(0, -0.66), Vector2(1.3, -0.66), Vector2(1.3, 0.66), Vector2(0, 0.66)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 7.6, 12.5)), 16)
	for k in 4:
		_boite(_pierre_claire(), Vector3(0.14, 2.6, 1.4), Transform3D(Basis(Vector3.BACK, PI * k / 4.0), Vector3(0, 7.6, 12.5)))
	# Contreforts à deux étages, bandeau, soubassement et voussures du portail.
	for x in [-6.5, -3.5, 3.5, 6.5]:
		var gros := absf(x) > 5.0
		for etage in 2:
			var haut_c: float = (3.6 if etage == 0 else 7.0) + (0.6 if gros else 0.0)
			var fond := 1.5 if etage == 0 else 0.8
			_bloc(m, Vector3(1.15, haut_c + 1.5, fond), Vector3(x, -1.5, 13.05 + fond * 0.5))
			_boite(_pierre_claire(), Vector3(1.35, 0.22, fond * 1.25), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x, haut_c + 0.1, 13.05 + fond * 0.5)))
	_boite(_pierre_claire(), Vector3(14.6, 0.3, 1.7), _ici(Vector3(0, 5.45, 12.5)))
	for s in [-1.0, 1.0]:
		_boite(_pierre_claire(), Vector3(4.6, 1.9, 1.6), _ici(Vector3(s * 4.9, -0.25, 12.5)))
		for k in 3:  # colonnettes du portail
			_tube(_pierre_claire(), Vector3(s * (1.98 + 0.3 * k), 0, 13.12 + 0.08 * k), Vector3(s * (1.98 + 0.3 * k), 2.55, 13.12 + 0.08 * k), 0.13, 0.11, 8)
		for y in [6.5, 6.9]:  # petites baies aveugles de chaque côté de la rosace
			_boite(_unie(Color(0.09, 0.11, 0.17), 0.4, 0.2), Vector3(0.62, 1.5 if y < 6.6 else 1.1, 1.3), _ici(Vector3(s * 2.55, y + 0.4, 12.5)))
	# Mousse et lierre sur les arêtes brisées.
	var lierre := _unie(Color(0.16, 0.27, 0.09), 1.0, 0.0)
	for i in 90:
		var s := -1.0 if i % 2 == 0 else 1.0
		var y := h.randf_range(0.2, 6.5)
		var c := h.randf_range(0.22, 0.5) * (1.15 - y / 9.0)
		_boite(lierre, Vector3(c, c * 1.1, 0.07), _ici(Vector3(s * h.randf_range(4.2, 5.9) + (y - 3.0) * 0.12, y, 13.16 + h.randf() * 0.08), Vector3(h.randf_range(-0.4, 0.4), h.randf_range(-0.5, 0.5), h.randf() * TAU)))
	# Piliers de la nef, plus ou moins entiers.
	for i in 5:
		for s in [-1.0, 1.0]:
			var haut: float = [6.5, 2.0, 5.0, 1.2, 6.0, 3.4, 0.9, 6.2, 2.6, 4.4][i * 2 + (0 if s < 0 else 1)]
			var p := Vector3(s * 3.6, 0, -9.0 + 4.2 * i)
			_tour(_pierre_claire(), [Vector2(0.75, -1.0), Vector2(0.75, 0.3), Vector2(0.5, 0.45), Vector2(0.46, haut), Vector2(0.3, haut + 0.25), Vector2(0, haut + 0.1)], _ici(p), 10)
			_solide_rond(0.55, haut + 1.0, p + Vector3.DOWN)
	# Dalles, autel, gravats.
	for i in 46:
		var p := Vector3(h.randf_range(-6, 6), 0.02, h.randf_range(-11.5, 11.5))
		_boite(_pierre_claire(), Vector3(h.randf_range(0.9, 1.7), 0.12, h.randf_range(0.8, 1.4)), _ici(p, Vector3(h.randf_range(-0.05, 0.05), h.randf() * 0.4, h.randf_range(-0.05, 0.05))))
	_bloc(_pierre_claire(), Vector3(3.0, 1.1, 1.2), Vector3(0, 0, -10.0))
	_bloc(_pierre_claire(), Vector3(3.6, 0.2, 1.7), Vector3(0, 1.1, -10.0), 0.0, false)
	for i in 34:
		var a := h.randf() * TAU
		var p := Vector3(sin(a) * h.randf_range(6.0, 11.0), 0.15, cos(a) * h.randf_range(8.0, 16.0))
		var c := h.randf_range(0.4, 1.3)
		_boite(m, Vector3(c * 1.3, c, c), _ici(p, Vector3(h.randf(), h.randf() * TAU, h.randf())))


## Le fanal du Mont Veilleur. Le feu (« Flamme ») est caché tant qu'il n'est pas allumé.
func _fanal(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(7.0, -SOUS_SOL), Vector2(6.6, 0.5), Vector2(5.4, 0.5), Vector2(5.2, 1.0), Vector2(4.4, 1.0), Vector2(3.6, 7.0), Vector2(3.1, 15.0), Vector2(4.4, 16.4), Vector2(4.4, 17.0), Vector2(0, 17.0)], Transform3D(), 20)
	_solide_rond(6.6, 5.5, Vector3.DOWN * SOUS_SOL)
	_solide_rond(4.4, 18.0, Vector3.DOWN)
	for y in [1.2, 7.0, 15.2]:
		var rr := 4.4 if y < 3.0 else (3.62 if y < 10.0 else 3.2)
		for k in 20:
			var a := TAU * (k + 0.5) / 20.0
			_boite(_pierre_claire(), Vector3(rr * 0.34, 0.36, 0.36), _ici(Vector3(sin(a) * rr, y, cos(a) * rr), Vector3(0, a, 0)))
	_porte(Vector3(0, 1.0, 4.3), 0.0, 1.7, 2.9)
	for k in 4:
		var a := 0.8 + k * 1.6
		_fenetre(Vector3(sin(a) * (3.75 - 0.1 * k), 5.0 + 2.6 * k, cos(a) * (3.75 - 0.1 * k)), a, 0.6, 1.4)
	for k in 8:
		var a := TAU * k / 8.0
		var p := Vector3(sin(a) * 3.8, 17.0, cos(a) * 3.8)
		_boite(_pierre_claire(), Vector3(0.7, 3.4, 0.6), _ici(p + Vector3.UP * 1.7, Vector3(0, a, 0)))
	_tour(_pierre_claire(), [Vector2(3.4, 20.4), Vector2(4.4, 20.4), Vector2(4.5, 21.0), Vector2(3.4, 21.0), Vector2(3.4, 20.4)], Transform3D(), 20)
	_tour(_unie(Color(0.24, 0.2, 0.17), 0.5, 0.7), [Vector2(0.5, 17.0), Vector2(0.7, 18.2), Vector2(2.4, 19.4), Vector2(2.5, 19.8), Vector2(2.2, 19.7), Vector2(0, 18.9)], Transform3D(), 16)
	for k in 7:
		var a := TAU * k / 7.0
		_tube(_charpente(Color(0.25, 0.17, 0.12)), Vector3(sin(a) * 1.7, 19.2, cos(a) * 1.7), Vector3(-sin(a) * 0.3, 20.6, -cos(a) * 0.3), 0.18, 0.12, 6)
	_oriflamme(Vector3(0, 1.0, -5.9), 9.0, 3.0)


## Clôture de rondins taillés en pointe, en cercle, ouverte face aux angles `ouvertures` (0 = +Z).
func _palissade(r: Dictionary) -> void:
	var bois := _charpente(Color(0.4, 0.37, 0.32))
	var rayon: float = r["rayon"]
	var n := int(TAU * rayon / 0.42)
	var h := RandomNumberGenerator.new()
	h.seed = 12
	for i in n:
		var a := TAU * i / n
		if r["ouvertures"].any(func(o): return absf(angle_difference(a, o)) < 0.17):
			continue
		var y: float = r["sol"].call(sin(a) * rayon, cos(a) * rayon)
		var p := Vector3(sin(a) * rayon, y, cos(a) * rayon)
		var haut := h.randf_range(2.5, 3.1)
		var penche := Vector3(h.randf_range(-0.12, 0.12), 0, h.randf_range(-0.12, 0.12))
		_tube(bois, p + Vector3.DOWN * 0.8, p + Vector3.UP * haut + penche, 0.2, 0.18, 6)
		_tube(bois, p + Vector3.UP * haut + penche, p + Vector3.UP * (haut + 0.5) + penche, 0.18, 0.0, 6)
		if i % 4 == 0:
			_solide(Vector3(1.8, 6.0, 0.5), _ici(p, Vector3(0, a, 0)))


## Ronces géantes : tiges arquées hérissées d'épines, tout autour d'un cercle.
func _ronces(r: Dictionary) -> void:
	var tiges := [_charpente(Color(0.4, 0.33, 0.3)), _charpente(Color(0.36, 0.35, 0.28)), _charpente(Color(0.44, 0.31, 0.27))]
	var epine := _unie(Color(0.42, 0.2, 0.13), 0.55, 0.0)
	var feuilles: Material = load("res://scripts/arbre_feuillu.gd")._feuillage(Color(1.1, 0.95, 0.75))
	var h := RandomNumberGenerator.new()
	h.seed = r.get("graine", 5)
	for i in r.get("nombre", 14):
		var a: float = TAU * i / float(r.get("nombre", 14)) + h.randf_range(-0.15, 0.15)
		if absf(angle_difference(a, r.get("angle", 0.0))) < 0.32:
			continue
		var rayon: float = r["rayon"] + h.randf_range(-1.0, 1.0)
		var depart := Vector3(sin(a) * rayon, 0, cos(a) * rayon)
		var vers := Vector3(cos(a), 0, -sin(a)) * (1.0 if h.randf() < 0.5 else -1.0)
		# Chaque pied donne une grosse tige et deux ou trois plus fines qui s'enroulent autour.
		for brin in h.randi_range(3, 4):
			var gros := 0.17 if brin == 0 else h.randf_range(0.05, 0.09)
			var portee := h.randf_range(3.5, 7.5)
			var haut := h.randf_range(1.8, 3.8) if brin == 0 else h.randf_range(0.8, 3.2)
			var cap := vers.rotated(Vector3.UP, 0.0 if brin == 0 else h.randf_range(-0.9, 0.9))
			var phase := h.randf() * TAU
			var tige: Material = tiges[h.randi() % 3]
			var avant := depart + Vector3(h.randf_range(-0.3, 0.3), -0.6, h.randf_range(-0.3, 0.3))
			for k in 15:
				var u := (k + 1) / 15.0
				var p: Vector3 = depart + cap * portee * u + Vector3(sin(u * 9.0 + phase) * 0.35, sin(PI * minf(u * 1.05, 1.0)) * haut + sin(u * 17.0 + phase) * 0.09 - 0.3 * u, cos(u * 8.0 + phase) * 0.35)
				var g := lerpf(gros, gros * 0.25, u)
				_tube(tige, avant, p, g * 1.06, g, 8 if brin == 0 else 6)
				var axe := (p - avant).normalized()
				for e in 2:
					var q := avant.lerp(p, h.randf())
					var d := axe.cross(Vector3(h.randf_range(-1, 1), h.randf_range(-1, 1), h.randf_range(-1, 1))).normalized()
					var long := 0.07 + g * 1.1
					var coude := q + d * (g + long * 0.55)
					# Épine crochue : large à la base, recourbée vers le pied.
					_tube(epine, q + d * g * 0.8, coude, 0.022 + g * 0.16, 0.012 + g * 0.08, 5)
					_tube(epine, coude, coude + (d * 0.4 - axe * 0.8) * long, 0.012 + g * 0.08, 0.0, 5)
				if k > 2 and h.randf() < 0.62:
					var sens := (Vector3(h.randf_range(-1, 1), h.randf_range(-0.1, 0.9), h.randf_range(-1, 1))).normalized()
					var cote := sens.cross(Vector3.UP).normalized() * h.randf_range(0.28, 0.45)
					var coin := Vector2(h.randi() % 2, h.randi() % 2) * 0.5
					var bout := p + sens * cote.length() * 2.0
					_quad(feuilles, [p - cote, p + cote, bout + cote, bout - cote], Vector3.UP, [coin + Vector2(0.01, 0.49), coin + Vector2(0.49, 0.49), coin + Vector2(0.49, 0.01), coin + Vector2(0.01, 0.01)])
				avant = p


## Ponton du port : planches sur pilotis, de z = 0 vers +Z, tablier à y = 0.
func _ponton(r: Dictionary) -> void:
	var L: float = r["longueur"]
	var l: float = r.get("largeur", 4.0)
	var bois := _charpente(Color(0.66, 0.54, 0.42))
	var pieu := _charpente(Color(0.36, 0.29, 0.23))
	var h := RandomNumberGenerator.new()
	h.seed = 3
	for i in int(L / 0.32):
		_boite(bois, Vector3(l + h.randf_range(-0.12, 0.12), 0.09, 0.29), _ici(Vector3(0, -0.05 + h.randf_range(-0.012, 0.012), 0.16 + 0.32 * i), Vector3(0, h.randf_range(-0.012, 0.012), 0)))
	_solide(Vector3(l, 0.4, L), _ici(Vector3(0, -0.2, L * 0.5)))
	for x in [-l * 0.42, 0.0, l * 0.42]:
		_poutre(pieu, Vector3(x, -0.25, 0), Vector3(x, -0.25, L), 0.2, 0.26)
	var n := int(L / 4.0)
	for i in n + 1:
		for s in [-1.0, 1.0]:
			var p := Vector3(s * l * 0.5, 0, minf(L - 0.2, i * 4.0 + 0.2))
			var haut := 0.95 if i % 2 == 0 else 0.0
			_tube(pieu, p + Vector3.DOWN * r.get("fond", 7.5), p + Vector3.UP * haut, 0.2, 0.17, 8)
			if i % 2 == 0:
				_tour(_unie(Color(0.17, 0.12, 0.08), 0.95, 0.0), [Vector2(0.21, 0.5), Vector2(0.24, 0.56), Vector2(0.21, 0.62), Vector2(0.24, 0.68), Vector2(0.2, 0.74)], _ici(p), 8)
				if i + 2 <= n:
					_cordage(p + Vector3.UP * 0.65, Vector3(p.x, 0.65, minf(L - 0.2, (i + 2) * 4.0 + 0.2)), 0.03, 0.4)
	_lover(Vector3(l * 0.3, 0, L * 0.6), 0.4)


## Quai de pierre : muret droit de la longueur donnée (selon X), dessus à y = 0.
func _quai(r: Dictionary) -> void:
	var L: float = r["longueur"]
	var P: float = r.get("profondeur", 3.0)
	_bloc(_pierre(), Vector3(L, 7.0, P), Vector3(0, -7.0, 0))
	for i in int(L / 1.6):
		_boite(_pierre_claire(), Vector3(1.55, 0.3, 0.8), _ici(Vector3(-L * 0.5 + 0.8 + 1.6 * i, 0.02, P * 0.5 - 0.2)))
	var fer := _unie(Color(0.13, 0.13, 0.14), 0.5, 0.6)
	for i in int(L / 6.0):
		_tour(fer, [Vector2(0.2, 0.1), Vector2(0.16, 0.5), Vector2(0.27, 0.62), Vector2(0.2, 0.74), Vector2(0, 0.76)], _ici(Vector3(-L * 0.5 + 3.0 + 6.0 * i, 0.05, P * 0.5 - 0.6)), 10)


## Grue de port en bois, avec sa caisse suspendue.
func _grue(_r: Dictionary) -> void:
	var bois := _charpente(Color(0.5, 0.38, 0.27))
	_bloc(bois, Vector3(1.6, 0.4, 1.6), Vector3.ZERO)
	_tube(bois, Vector3.ZERO, Vector3(0, 6.0, 0), 0.28, 0.2, 8)
	_solide_rond(0.4, 6.0, Vector3.ZERO)
	_poutre(bois, Vector3(0, 3.4, 0), Vector3(0, 7.4, 4.6), 0.26, 0.3)
	_poutre(bois, Vector3(0, 5.9, 0), Vector3(0, 6.0, 2.9), 0.16, 0.16)
	_poutre(bois, Vector3(0, 1.2, 0), Vector3(0, 3.6, -1.6), 0.18, 0.18)
	_cordage(Vector3(0, 5.9, 0), Vector3(0, 7.4, 4.6), 0.03)
	_cordage(Vector3(0, 7.4, 4.6), Vector3(0, 2.9, 4.6), 0.03)
	for x in [-0.45, 0.45]:
		for z in [-0.45, 0.45]:
			_cordage(Vector3(0, 2.9, 4.6), Vector3(x, 2.1, 4.6 + z), 0.02)
	_boite(_charpente(Color(0.72, 0.56, 0.38)), Vector3(1.0, 0.9, 1.0), _ici(Vector3(0, 1.65, 4.6), Vector3(0, 0.3, 0)))
	for y in [1.25, 2.05]:
		_boite(bois, Vector3(1.08, 0.12, 1.08), _ici(Vector3(0, y, 4.6), Vector3(0, 0.3, 0)))


## Bottes de paille empilées.
func _bottes(r: Dictionary) -> void:
	var paille := _unie(Color(0.83, 0.66, 0.3), 0.98, 0.0)
	var lien := _unie(Color(0.4, 0.26, 0.12), 0.95, 0.0)
	var n: int = r.get("nombre", 3)
	for e in n:
		for i in n - e:
			var p := Vector3((i - (n - e - 1) * 0.5) * 1.35, 0.6 + e * 1.08, 0)
			_tube(paille, p + Vector3(0, 0, -0.75), p + Vector3(0, 0, 0.75), 0.64, 0.64, 14)
			for z in [-0.76, 0.76]:
				_tour(paille, [Vector2(0.64, 0), Vector2(0.3, 0.03), Vector2(0, 0.02)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * signf(z)), p + Vector3(0, 0, z * 0.98)), 14)
			for z in [-0.4, 0.4]:
				_tube(lien, p + Vector3(0, 0, z - 0.03), p + Vector3(0, 0, z + 0.03), 0.66, 0.66, 14)
	_solide(Vector3(n * 1.35, n * 1.05, 1.5), _ici(Vector3(0, n * 0.52, 0)))


## Clôture de bois suivant des points au sol.
func _cloture(r: Dictionary) -> void:
	var bois := _charpente(Color(0.6, 0.5, 0.4))
	var points: Array = r["points"]
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		_poutre(bois, a + Vector3.DOWN * 0.4, a + Vector3.UP * 1.15, 0.14, 0.14)
		for y in [0.45, 0.95]:
			_poutre(bois, a + Vector3.UP * y, b + Vector3.UP * y, 0.07, 0.13)
		var d := b - a
		_solide(Vector3(0.15, 1.2, d.length()), Transform3D(Basis.looking_at(d), (a + b) * 0.5 + Vector3.UP * 0.55))
	_poutre(bois, points[-1] + Vector3.DOWN * 0.4, points[-1] + Vector3.UP * 1.15, 0.14, 0.14)


## Puits de village : margelle, toit de tuiles, treuil et seau.
func _puits(_r: Dictionary) -> void:
	var bois := _charpente(Color(0.5, 0.38, 0.27))
	_tour(_pierre(), [Vector2(1.05, -1.0), Vector2(1.05, 0.85), Vector2(1.15, 0.9), Vector2(1.15, 1.02), Vector2(0.78, 1.02), Vector2(0.78, 0.2)], Transform3D(), 18)
	_tour(_unie(Color(0.03, 0.07, 0.09), 0.05, 0.0), [Vector2(0.79, 0.35), Vector2(0, 0.35)], Transform3D(), 18)
	_solide_rond(1.12, 2.0, Vector3.DOWN)
	for s in [-1.0, 1.0]:
		_poutre(bois, Vector3(s * 0.98, 0.2, 0), Vector3(s * 0.98, 2.4, 0), 0.16, 0.16)
	_tube(bois, Vector3(-1.15, 1.85, 0), Vector3(1.15, 1.85, 0), 0.09, 0.09, 8)
	_cordage(Vector3(0.1, 1.85, 0), Vector3(0.1, 1.25, 0), 0.025)
	_tour(bois, [Vector2(0.13, 0.95), Vector2(0.17, 1.25), Vector2(0.14, 1.25), Vector2(0.12, 1.0), Vector2(0, 1.0)], _ici(Vector3(0.1, 0, 0)), 10)
	_toit(false, 2.1, 2.7, 0.95, _ici(Vector3(0, 2.35, 0), Vector3(0, PI * 0.5, 0)))


## Bois de charpente : la photo du bois est sombre, on l'éclaircit pour qu'il ne sorte pas noir au soleil.
static func _charpente(teinte: Color) -> StandardMaterial3D:
	return _boiserie(Color(teinte.r * 1.9, teinte.g * 1.9, teinte.b * 1.9))
