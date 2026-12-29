extends "res://scripts/atelier.gd"
## Décor intérieur des boutiques et du palais, dessiné en code : plancher, lambris, poutres, lustres, cheminée,
## étagères garnies, tapis, tentures… Posé par scenes/world/boutique.gd selon son `ambiance`.
## Repère local de la boutique : porte vers +Z, sol à y = 0,06.

const Ouvrages := preload("res://scripts/ouvrages.gd")
const Effets := preload("res://scripts/effets.gd")
const Usees := preload("res://scripts/vieilles_matieres.gd")
const Clarte := preload("res://scripts/clarte.gd")
const Nature := preload("res://scripts/nature.gd")
const PAVES := preload("res://assets/materiaux/paves.tres")
const SOL := 0.06

## Teintes du lambris, des poutres et du sol, couleur et force de la lampe principale.
const STYLES := {
	"taverne": {"lambris": Color(0.72, 0.5, 0.34), "poutre": Color(0.6, 0.4, 0.27), "lumiere": Color(1.0, 0.66, 0.34), "force": 1.0, "sol": Color(0.88, 0.7, 0.52)},
	"forge": {"lambris": Color(0.62, 0.52, 0.44), "poutre": Color(0.42, 0.32, 0.26), "lumiere": Color(1.0, 0.74, 0.48), "force": 1.0},
	"herboristerie": {"lambris": Color(0.4, 0.5, 0.33), "poutre": Color(0.75, 0.58, 0.4), "lumiere": Color(1.0, 0.76, 0.46), "force": 1.3, "sol": Color(0.92, 0.78, 0.6)},
	"barbier": {"lambris": Color(0.24, 0.4, 0.47), "poutre": Color(0.7, 0.5, 0.35), "lumiere": Color(1.0, 0.75, 0.46), "force": 1.2, "sol": Color(0.88, 0.72, 0.55)},
	"maison": {"lambris": Color(0.56, 0.52, 0.42), "poutre": Color(0.66, 0.46, 0.3), "lumiere": Color(1.0, 0.76, 0.5), "force": 1.1, "sol": Color(0.9, 0.72, 0.54)},
	"agence": {"lambris": Color(0.34, 0.42, 0.36), "poutre": Color(0.62, 0.42, 0.28), "lumiere": Color(1.0, 0.78, 0.52), "force": 1.1, "sol": Color(0.86, 0.68, 0.5)},
	"meubles": {"lambris": Color(0.66, 0.42, 0.3), "poutre": Color(0.7, 0.48, 0.32), "lumiere": Color(1.0, 0.76, 0.48), "force": 1.0, "sol": Color(0.92, 0.76, 0.58)},
	"palais": {"lambris": Color(0.7, 0.66, 0.58), "poutre": Color(0.62, 0.42, 0.28), "lumiere": Color(1.0, 0.76, 0.46), "force": 1.5},
}

var style: Dictionary
var racine: Node3D
var corps: StaticBody3D
## Demi-dimensions de la pièce, entre les faces intérieures des murs ; hauteur du plafond.
var X: float
var Z: float
var H: float
var porte: float
var larg: float
var prof: float
var _g := RandomNumberGenerator.new()
## Objets scannés à poser : maillage → places.
var _objets := {}
var _clarte: Node3D
var _boise: Material
var _clair: Material
var _lambris: ShaderMaterial
var _laiton: StandardMaterial3D
var _fer: StandardMaterial3D
var _cire: StandardMaterial3D
var _feu: StandardMaterial3D
var _noir: StandardMaterial3D


static func amenager(ambiance: String, largeur: float, profondeur: float, hauteur: float, boutique: Node3D) -> Node3D:
	var d = load("res://scripts/interieur.gd").new()
	return d._amenager(ambiance, largeur, profondeur, hauteur, boutique)


func _amenager(ambiance: String, largeur: float, profondeur: float, hauteur: float, boutique: Node3D) -> Node3D:
	_preparer(ambiance)
	larg = largeur
	prof = profondeur
	X = largeur * 0.4477
	var kit := 10.0 if profondeur > 9.0 else (8.0 if profondeur > 7.5 else 6.0)
	Z = profondeur * (0.5 - 0.314 / kit)
	H = hauteur - 0.1
	porte = largeur / 6.0 * 0.74 + 0.12
	match ambiance:
		"taverne": _taverne()
		"forge": _forge()
		"herboristerie": _herboristerie()
		"barbier": _barbier()
		"palais": _palais(boutique)
		"maison": _maison()
		"agence": _agence()
		"meubles": _magasin_meubles()
	_eclairer_piece(boutique, kit)
	if ambiance == "forge":
		_carreau(Vector3(0, 1.75, -prof / 2.0), Vector3.BACK, 1.6, false)
	if ambiance in ["taverne", "forge"]:
		_lucarne(-2.0 if ambiance == "taverne" else 1.5, 0.35, 1.5, 1.3)
	_achever(70.0)
	return racine


## Matières et racine communes aux pièces et aux meubles.
func _preparer(ambiance: String) -> void:
	style = STYLES[ambiance]
	racine = Node3D.new()
	racine.name = "Interieur"
	corps = StaticBody3D.new()
	racine.add_child(corps)
	_g.seed = hash(ambiance)
	_boise = Usees.usee("poutre", Color(0.72, 0.47, 0.29), 0.3)
	_clair = Usees.usee("poutre", Color(1.0, 0.67, 0.42), 0.4)
	_laiton = Usees.laiton()
	_fer = Usees.fer()
	_cire = _unie(Color(0.9, 0.8, 0.6), 0.6, 0.0, 0.25)
	_feu = _unie(Color(1.0, 0.62, 0.22), 0.5, 0.0, 6.0)
	_noir = _unie(Color(0.03, 0.026, 0.024), 0.95, 0.0)
	_lambris = _bordes(style["lambris"])


## Formes simples : le fil du bois suit la plus grande longueur (UV en mètres).
func _boite(m: Material, taille: Vector3, tr: Transform3D) -> void:
	var d := taille / 2.0
	var decale := Vector2(tr.origin.x * 1.7 + tr.origin.z * 0.6 + 30.0, tr.origin.y * 1.3 + tr.origin.z * 2.1 + 30.0)
	for axe in 3:
		var i := (axe + 1) % 3
		var j := (axe + 2) % 3
		var u := Vector3.ZERO
		u[i] = d[i]
		var v := Vector3.ZERO
		v[j] = d[j]
		var uv := [Vector2(-d[i], -d[j]), Vector2(d[i], -d[j]), Vector2(d[i], d[j]), Vector2(-d[i], d[j])]
		uv = uv.map(func(q: Vector2) -> Vector2: return (q if d[j] >= d[i] else Vector2(q.y, q.x)) + decale)
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axe] = s
			var c := n * d
			_quad(m, [tr * (c - u - v), tr * (c + u - v), tr * (c + u + v), tr * (c - u + v)], tr.basis * n, uv)


## Objet scanné (Nature, dossier objets), pied à `p`, tourné de `angle` degrés ; `incline` : rotation en plus.
func _objet(nom: String, p: Vector3, angle := 0.0, echelle := 1.0, k := 0, incline := Vector3.ZERO) -> void:
	var liste := Nature.variantes(nom)
	var maille: Mesh = liste[k % liste.size()]
	if not _objets.has(maille):
		_objets[maille] = []
	_objets[maille].append(Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(angle), 0)) * Basis.from_euler(incline * PI / 180.0) * Basis().scaled(Vector3.ONE * echelle), p))


func _achever(portee: float) -> void:
	for maille: Mesh in _objets:
		var places: Array = _objets[maille]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = maille
		mm.instance_count = places.size()
		for i in places.size():
			mm.set_instance_transform(i, places[i])
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.visibility_range_end = minf(portee, 32.0 if maille.get_aabb().size.length() > 0.7 else 18.0)
		racine.add_child(m)
	var vue := MeshInstance3D.new()
	vue.name = "Decor"
	vue.mesh = _fondre()
	vue.visibility_range_end = portee
	if X > 0.0:
		vue.set_instance_shader_parameter("piece", Vector3(X, H, Z))
	racine.add_child(vue)


# --- Lumière du jour ---------------------------------------------------------------------------------

## Clarté propre à la pièce (sinon le ciel l'éclaire à travers les murs) et fenêtres lumineuses.
func _eclairer_piece(boutique: Node3D, kit: float) -> void:
	for n in boutique.find_children("*", "MeshInstance3D", true, false):
		if n.owner == null:
			n.set_instance_shader_parameter("piece", Vector3(X, H, Z))
	_clarte = Clarte.new()
	racine.add_child(_clarte)
	var sonde := ReflectionProbe.new()
	sonde.interior = true
	sonde.visible = false  # Clarte la montre quand on approche
	sonde.box_projection = true
	sonde.size = Vector3(X * 2.0 + 1.0, H + 0.9, Z * 2.0 + 0.5)  # déborde dans les murs : sinon le ciel s'y reflète
	sonde.blend_distance = 0.12
	sonde.position.y = H / 2.0 - 0.15
	sonde.origin_offset = Vector3(0, 0.1, 0.6)
	sonde.max_distance = 14.0
	sonde.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	sonde.ambient_color = Color(0.72, 0.63, 0.56)
	_clarte.sonde = sonde
	_clarte.clarte = style.get("clarte", 0.55)
	_clarte.add_child(sonde)
	# Fenêtres du batisseur : étroites sur les côtés, larges de part et d'autre de la porte.
	var pas := prof / kit
	for j in int(kit / 2.0):
		if j % 2 == 0:
			var z := (-kit / 2.0 + 1.0 + 2.0 * j) * pas
			for c in [-1.0, 1.0]:
				_carreau(Vector3(c * larg / 2.0, 1.75, z), Vector3(-c, 0, 0), 1.0, c < 0.0)
	for c in [-1.0, 1.0]:
		_carreau(Vector3(c * larg / 3.0, 1.75, prof / 2.0), Vector3(0, 0, -1), 1.6, false)


## Le ciel derrière les vitres ; `rai` : la lumière tombe dans la pièce de ce côté.
func _carreau(p: Vector3, n: Vector3, large: float, rai: bool) -> void:
	var t := Vector3.UP.cross(n) * large / 2.0
	var q := p + n * 0.02
	_quad(Clarte.ciel(), [q - t - Vector3.UP * 0.95, q + t - Vector3.UP * 0.95, q + t + Vector3.UP * 0.95, q - t + Vector3.UP * 0.95], n)
	if rai:
		_rai(p + n * 0.35 + Vector3.UP * 0.15, n * 2.3 + Vector3.DOWN * 1.75, Vector3.UP.cross(n) * 0.3, Vector3.UP * 0.55)


## Rai de lumière partant de `p` : nappes croisées et projecteur.
func _rai(p: Vector3, d: Vector3, u: Vector3, v: Vector3, force := 5.0) -> void:
	var m := Clarte.rai()
	var ici := Vector2(p.x + p.z * 2.3, p.y)
	for i in 4:
		for paire in [[u, v], [v, u]]:
			var o: Vector3 = paire[1] * (i / 1.5 - 1.0)
			var a: Vector3 = paire[0]
			_quad(m, [p + o - a, p + o + a, p + o * 1.5 + a * 1.6 + d, p + o * 1.5 - a * 1.6 + d], a.cross(d), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)],
				[ici, ici + Vector2(1.3, 0), ici + Vector2(1.3, 3), ici + Vector2(0, 3)])
	var l := SpotLight3D.new()
	l.position = p - d.normalized() * 0.2
	l.basis = Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
	l.spot_range = 6.0
	l.spot_angle = 34.0
	l.spot_attenuation = 0.8
	l.light_specular = 1.2
	l.distance_fade_enabled = true
	l.distance_fade_begin = 22.0
	l.distance_fade_length = 8.0
	l.set_meta("force", force)
	_clarte.projecteurs.append(l)
	_clarte.add_child(l)


## Grille d'aération au plafond, d'où tombe la lumière du toit.
func _lucarne(x: float, z: float, large: float, long: float) -> void:
	var y := H - 0.04
	_quad(Clarte.ciel(), [Vector3(x - large / 2, y, z - long / 2), Vector3(x + large / 2, y, z - long / 2), Vector3(x + large / 2, y, z + long / 2), Vector3(x - large / 2, y, z + long / 2)], Vector3.DOWN)
	for c in [-1.0, 1.0]:
		_poutre(_boise, Vector3(x + c * large / 2, y - 0.06, z - long / 2), Vector3(x + c * large / 2, y - 0.06, z + long / 2), 0.12, 0.16)
		_poutre(_boise, Vector3(x - large / 2, y - 0.06, z + c * long / 2), Vector3(x + large / 2, y - 0.06, z + c * long / 2), 0.12, 0.16)
	for i in 5:
		var q := x + large * ((i + 1) / 6.0 - 0.5)
		_poutre(_fer, Vector3(q, y - 0.05, z - long / 2), Vector3(q, y - 0.05, z + long / 2), 0.025, 0.025)
	for i in 3:
		var q := z + long * ((i + 1) / 4.0 - 0.5)
		_poutre(_fer, Vector3(x - large / 2, y - 0.075, q), Vector3(x + large / 2, y - 0.075, q), 0.025, 0.025)
	_rai(Vector3(x, y - 0.12, z), Vector3(0.35, -H + 0.2, 0.25), Vector3(large * 0.45, 0, 0), Vector3(0, 0, long * 0.45), 7.0)


func _lampe(p: Vector3, force: float, portee: float, ombre := false, couleur := Color(0, 0, 0)) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = style["lumiere"] if couleur == Color(0, 0, 0) else couleur
	l.light_energy = force
	l.omni_range = portee
	l.omni_attenuation = 1.2
	l.shadow_enabled = ombre
	l.shadow_blur = 1.6
	l.light_specular = 0.4
	l.distance_fade_enabled = true
	l.distance_fade_begin = 28.0
	l.distance_fade_length = 10.0
	l.distance_fade_shadow = 16.0
	racine.add_child(l)


func _solide(taille: Vector3, p: Vector3) -> void:
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = taille
	c.position = p
	corps.add_child(c)


## Planches d'après les coordonnées de la surface (x le long de la planche, y en travers).
func _bordes(teinte: Color, _planche := 0.16) -> ShaderMaterial:
	var vive := teinte / maxf(teinte.r, maxf(teinte.g, teinte.b))
	return Usees.usee("lambris", Color(1.05, 0.78, 0.55).lerp(vive, 0.4), 0.35, true)


func _vieux_plancher() -> ShaderMaterial:
	return Usees.usee("plancher", Color(0.92, 0.66, 0.42), 0.8, true)


# --- Gros œuvre -----------------------------------------------------------------------------

func _plancher(m: Material) -> void:
	var p := [Vector3(-larg / 2, SOL, -prof / 2), Vector3(larg / 2, SOL, -prof / 2), Vector3(larg / 2, SOL, prof / 2), Vector3(-larg / 2, SOL, prof / 2)]
	_quad(m, p, Vector3.UP, p.map(func(q: Vector3) -> Vector2: return Vector2(q.z + 20.0, q.x + 20.0)))


## Pan de mur lambrissé de a à b (au sol), planches verticales, plinthe et cimaise.
func _pan(a: Vector2, b: Vector2, haut: float, dedans: Vector2, cimaise: Material) -> void:
	var d := Vector3(dedans.x, 0, dedans.y)
	var pa := Vector3(a.x, 0, a.y) + d * 0.03
	var pb := Vector3(b.x, 0, b.y) + d * 0.03
	var l := a.distance_to(b)
	_quad(_lambris, [pa, pb, pb + Vector3.UP * haut, pa + Vector3.UP * haut], d, [Vector2(20, 20), Vector2(20, 20 + l), Vector2(20 + haut, 20 + l), Vector2(20 + haut, 20)])
	_poutre(cimaise, pa + Vector3.UP * haut + d * 0.02, pb + Vector3.UP * haut + d * 0.02, 0.09, 0.07)
	_poutre(cimaise, pa + Vector3.UP * (SOL + 0.08) + d * 0.01, pb + Vector3.UP * (SOL + 0.08) + d * 0.01, 0.05, 0.17)
	var n := maxi(1, roundi(l / 1.05))
	for i in n + 1:
		var p := pa.lerp(pb, float(i) / n)
		_poutre(cimaise, p + Vector3.UP * 0.1, p + Vector3.UP * haut, 0.05 if absf(dedans.x) > 0.5 else 0.1, 0.1 if absf(dedans.x) > 0.5 else 0.05)


func _lambrisser(haut: float, cimaise: Material) -> void:
	for c in [-1.0, 1.0]:
		_pan(Vector2(c * X, -Z), Vector2(c * X, Z), haut, Vector2(-c, 0), cimaise)
		_pan(Vector2(c * porte, Z), Vector2(c * X, Z), haut, Vector2(0, -1), cimaise)
	_pan(Vector2(-X, -Z), Vector2(X, -Z), haut, Vector2(0, 1), cimaise)


## Plafond : plancher de l'étage, solives, maîtresses poutres sur poteaux et liens obliques.
func _charpente(zs: Array, poteaux := true) -> void:
	_quad(_bordes((style["poutre"] as Color) * 0.8, 0.24), [Vector3(-larg / 2, H - 0.02, -prof / 2), Vector3(larg / 2, H - 0.02, -prof / 2), Vector3(larg / 2, H - 0.02, prof / 2), Vector3(-larg / 2, H - 0.02, prof / 2)],
		Vector3.DOWN, [Vector2(0, 0), Vector2(larg, 0), Vector2(larg, prof), Vector2(0, prof)])
	var n := int(X * 2.0 / 0.72)
	for i in n:
		var x := lerpf(-X, X, (i + 0.5) / n)
		_poutre(_boise, Vector3(x, H - 0.08, -Z), Vector3(x, H - 0.08, Z), 0.1, 0.13)
	for z: float in zs:
		_poutre(_boise, Vector3(-X, H - 0.25, z), Vector3(X, H - 0.25, z), 0.24, 0.26)
		if not poteaux:
			continue
		for c in [-1.0, 1.0]:
			_poutre(_boise, Vector3(c * (X - 0.08), 0, z), Vector3(c * (X - 0.08), H - 0.1, z), 0.2, 0.2)
			_poutre(_boise, Vector3(c * (X - 0.12), H - 1.05, z), Vector3(c * (X - 0.8), H - 0.32, z), 0.13, 0.14)
			_boite(_boise, Vector3(0.26, 0.2, 0.28), _ici(Vector3(c * (X - 0.1), SOL + 0.1, z)))


# --- Éclairage -------------------------------------------------------------------------------

func _flamme(p: Vector3, k := 1.0) -> void:
	_tour(_feu, [Vector2(0, 0), Vector2(0.014 * k, 0.022 * k), Vector2(0.008 * k, 0.05 * k), Vector2(0, 0.075 * k)], _ici(p), 6)


func _bougie(p: Vector3, h := 0.13) -> void:
	_tour(_cire, [Vector2(0.026, 0), Vector2(0.024, h), Vector2(0, h - 0.008)], _ici(p), 8)
	_flamme(p + Vector3(0, h, 0))


## Roue de charrette suspendue, avec ses bougies.
func _lustre(p: Vector3, r: float, bougies: int, m: Material, metal: Material) -> void:
	for k in 24:
		var a := TAU * k / 24.0
		var b := TAU * (k + 1) / 24.0
		_poutre(m, p + Vector3(cos(a), 0, sin(a)) * r, p + Vector3(cos(b), 0, sin(b)) * r, 0.07, 0.08)
	for k in 4:
		var a := PI * k / 4.0
		var o := Vector3(cos(a), 0, sin(a)) * r
		_poutre(m, p - o, p + o, 0.045, 0.05)
	_tour(metal, [Vector2(0, -0.1), Vector2(0.06, -0.07), Vector2(0.09, 0), Vector2(0.06, 0.07), Vector2(0.02, 0.12)], _ici(p), 10)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_tube(metal, p + Vector3(cos(a) * r, 0.03, sin(a) * r), p + Vector3(0, r * 0.75, 0), 0.012, 0.012, 5)
	_tube(metal, p + Vector3(0, r * 0.72, 0), Vector3(p.x, H - 0.1, p.z), 0.016, 0.016, 5)
	for k in bougies:
		var a := TAU * k / bougies
		var q := p + Vector3(cos(a), 0, sin(a)) * r + Vector3(0, 0.04, 0)
		_tour(metal, [Vector2(0.02, 0), Vector2(0.06, 0.015), Vector2(0.065, 0.03), Vector2(0, 0.02)], _ici(q), 8)
		_bougie(q + Vector3(0, 0.02, 0), 0.11)


## Lanterne au mur ; n = vers l'intérieur.
func _applique(p: Vector3, n: Vector3, force := 0.9) -> void:
	_boite(_laiton, Vector3(0.12, 0.24, 0.12), _ici(p))
	var q := p + n * 0.24
	_tube(_laiton, p, q + Vector3(0, 0.02, 0), 0.016, 0.016, 6)
	_tour(_laiton, [Vector2(0.02, -0.04), Vector2(0.09, 0), Vector2(0.09, 0.025), Vector2(0, 0.025)], _ici(q), 8)
	_bougie(q + Vector3(0, 0.02, 0), 0.1)
	_tour(_laiton, [Vector2(0.1, 0.27), Vector2(0.085, 0.3), Vector2(0.02, 0.36), Vector2(0, 0.4)], _ici(q), 8)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		_tube(_laiton, q + Vector3(cos(a) * 0.08, 0.02, sin(a) * 0.08), q + Vector3(cos(a) * 0.09, 0.28, sin(a) * 0.09), 0.006, 0.006, 4)
	if force > 0.0:
		_lampe(q + n * 0.12 + Vector3(0, 0.18, 0), force, 3.6)


## Feu vivant : particules et lumière.
func _brasier(p: Vector3, taille: float, force: float, ombre := false) -> void:
	_lampe(p + Vector3(0, 0.45, 0), force, 6.5, ombre, Color(1.0, 0.5, 0.2))
	var f := CPUParticles3D.new()
	f.amount = 16
	f.lifetime = 0.7
	f.preprocess = 0.7
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.5 * taille
	quad.material = Effets.matiere_particule(true)
	f.mesh = quad
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.2 * taille
	f.direction = Vector3.UP
	f.spread = 8.0
	f.gravity = Vector3(0, 1.4 * taille, 0)
	f.initial_velocity_min = 0.35 * taille
	f.initial_velocity_max = 0.9 * taille
	var vie := Curve.new()
	vie.add_point(Vector2(0, 1))
	vie.add_point(Vector2(1, 0))
	f.scale_amount_curve = vie
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.72, 0.28, 0.85))
	g.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	f.color_ramp = g
	f.position = p
	f.visibility_range_end = 40.0
	racine.add_child(f)


## Âtre maçonné adossé à un mur : n = vers la pièce, w largeur, d profondeur.
func _cheminee(p: Vector3, n: Vector3, w: float, d: float) -> void:
	var b := Basis(Vector3.UP.cross(n), Vector3.UP, n)
	var o := Transform3D(b, p)
	var pierre := _pierre()
	for c in [-1.0, 1.0]:
		_boite(pierre, Vector3(0.32, 1.35, d), o * _ici(Vector3(c * (w / 2.0 - 0.16), 0.67, d / 2.0)))
		_boite(pierre, Vector3(0.42, 0.16, d + 0.08), o * _ici(Vector3(c * (w / 2.0 - 0.16), SOL + 0.08, d / 2.0)))
		_boite(pierre, Vector3(0.4, 0.14, d + 0.1), o * _ici(Vector3(c * (w / 2.0 - 0.16), 1.3, d / 2.0)))
	_boite(pierre, Vector3(w + 0.3, 0.1, d + 0.45), o * _ici(Vector3(0, SOL + 0.03, d / 2.0 + 0.2)))
	_boite(_noir, Vector3(w - 0.6, 1.3, 0.05), o * _ici(Vector3(0, 0.7, 0.04)))
	_boite(_boise, Vector3(w + 0.36, 0.2, d + 0.2), o * _ici(Vector3(0, 1.47, d / 2.0)))
	# Hotte qui se resserre jusqu'au plafond.
	var bas := [Vector3(-w / 2.0, 1.57, 0), Vector3(-w / 2.0, 1.57, d), Vector3(w / 2.0, 1.57, d), Vector3(w / 2.0, 1.57, 0)]
	var ht := H - 0.05
	var haut := [Vector3(-w * 0.3, ht, 0), Vector3(-w * 0.3, ht, d * 0.62), Vector3(w * 0.3, ht, d * 0.62), Vector3(w * 0.3, ht, 0)]
	for i in 3:
		var m: Vector3 = (bas[i] + bas[i + 1]) / 2.0 - Vector3(0, 1.57, d * 0.3)
		_quad(pierre, [o * bas[i], o * bas[i + 1], o * haut[i + 1], o * haut[i]], b * m)
	# Bûches, chenets, braises.
	for i in 5:
		var x := (i - 2) * 0.13
		_tube(_boiserie(Color(0.35, 0.24, 0.18)), o * Vector3(x - 0.3 + 0.12 * i, 0.2 + 0.09 * (i % 2), d * 0.4 + 0.1 * (i % 3)), o * Vector3(x + 0.32 - 0.1 * i, 0.24 + 0.1 * (i % 3), d * 0.45 + 0.06 * (i % 2)), 0.065, 0.055, 8)
	_boite(_unie(Color(1.0, 0.3, 0.06), 0.9, 0.0, 2.0), Vector3(w * 0.42, 0.05, d * 0.4), o * _ici(Vector3(0, 0.15, d * 0.45)))
	_brasier(o * Vector3(0, 0.36, d * 0.5), 1.0, 2.6)
	_solide((b * Vector3(w, 2.0, d)).abs(), o * Vector3(0, 1.0, d / 2.0))


func _pierre() -> StandardMaterial3D:
	if not _matieres.has("pierre"):
		var m: StandardMaterial3D = PAVES.duplicate()
		m.uv1_triplanar = true
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE * 0.7
		m.albedo_color = Color(0.82, 0.76, 0.7)
		_matieres["pierre"] = m
	return _matieres["pierre"]


# --- Tissus -------------------------------------------------------------------------------------

func _etoffe(genre: int, fond: Color, motif: Color, second: Color, taille: Vector2) -> ShaderMaterial:
	var cle := [genre, fond, motif, second, taille]
	if not _matieres.has(cle):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scenes/world/etoffe.gdshader")
		m.set_shader_parameter("genre", genre)
		m.set_shader_parameter("fond", fond)
		m.set_shader_parameter("motif", motif)
		m.set_shader_parameter("second", second)
		m.set_shader_parameter("taille", taille)
		m.set_shader_parameter("tissu", TISSU)
		m.set_shader_parameter("bruit", _nuages())
		_matieres[cle] = m
	return _matieres[cle]


func _tapis(centre: Vector3, taille: Vector2, fond: Color, motif: Color, second: Color) -> void:
	var m := _etoffe(1, fond, motif, second, taille)
	var y := centre.y + 0.016
	var d := taille / 2.0
	_quad(m, [Vector3(centre.x - d.x, y, centre.z - d.y), Vector3(centre.x + d.x, y, centre.z - d.y), Vector3(centre.x + d.x, y, centre.z + d.y), Vector3(centre.x - d.x, y, centre.z + d.y)], Vector3.UP,
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], [Vector2.ZERO, Vector2(taille.x, 0), taille, Vector2(0, taille.y)])
	# Franges aux deux bouts.
	var frange := _unie(Color(0.4, 0.31, 0.19), 0.95, 0.0)
	for c in [-1.0, 1.0]:
		var n := int(taille.x / 0.07)
		for i in n:
			var x := centre.x - d.x + (i + 0.5) * taille.x / n
			_boite(frange, Vector3(0.018, 0.008, 0.11), _ici(Vector3(x, y - 0.004, centre.z + c * (d.y + 0.05)), Vector3(0, _g.randf_range(-0.25, 0.25), 0)))


## Étoffe pendue, à plis : du haut (a→b) vers le bas (c→d).
func _drap(m: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, plis: float, creux: float, taille: Vector2) -> void:
	var nx := maxi(6, int(plis * 6.0))
	var ny := 8
	var pt := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx
		var v := float(j) / ny
		return a.lerp(b, u).lerp(c.lerp(d, u), v) + n * creux * (sin(u * plis * TAU) * (0.45 + 0.55 * v))
	for i in nx:
		for j in ny:
			var uv := []
			var uv2 := []
			var p := []
			for k in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				p.append(pt.call(k[0], k[1]))
				uv.append(Vector2(float(k[0]) / nx, float(k[1]) / ny))
				uv2.append(uv[-1] * taille)
			_quad(m, p, n, uv, uv2, true)


func _banniere(p: Vector3, n: Vector3, w: float, h: float, fond: Color, motif: Color, second: Color) -> void:
	var t := Vector3.UP.cross(n) * w / 2.0
	var q := p + n * 0.09
	_tube(_laiton, q - t * 1.18, q + t * 1.18, 0.022, 0.022, 8)
	for c in [-1.0, 1.0]:
		_tour(_laiton, [Vector2(0, -0.05), Vector2(0.045, 0), Vector2(0, 0.05)], _ici(q + t * 1.2 * c), 8)
	_drap(_etoffe(2, fond, motif, second, Vector2(w, h)), q - t, q + t, q - t - Vector3(0, h, 0), q + t - Vector3(0, h, 0), n, 1.5, 0.02, Vector2(w, h))


## Paire de rideaux retenus par une embrasse, de part et d'autre d'une fenêtre.
func _rideaux(p: Vector3, n: Vector3, w: float, h: float, couleur: Color, galon: Color) -> void:
	var t := Vector3.UP.cross(n)
	var q := p + n * 0.13
	_tube(_laiton, q - t * w * 0.62, q + t * w * 0.62, 0.02, 0.02, 8)
	var m := _etoffe(0, couleur, galon, couleur, Vector2(1, 1))
	for c in [-1.0, 1.0]:
		_tour(_laiton, [Vector2(0, -0.05), Vector2(0.04, 0), Vector2(0, 0.05)], _ici(q + t * w * 0.64 * c), 8)
		var de: Vector3 = q + t * c * w * 0.58
		var vers: Vector3 = q + t * c * w * 0.22
		var noeud: Vector3 = de - t * c * 0.02 - Vector3(0, h * 0.62, 0)
		_drap(m, de, vers, noeud, noeud - t * c * 0.13, n, 3.0, 0.035, Vector2(0.6, h * 0.62))
		_drap(m, noeud, noeud - t * c * 0.13, de - Vector3(0, h, 0), de - t * c * 0.26 - Vector3(0, h, 0), n, 3.0, 0.03, Vector2(0.4, h * 0.38))
		_boite(_laiton, Vector3(0.17, 0.045, 0.17), Transform3D(Basis(t, Vector3.UP, n), noeud - t * c * 0.065))


# --- Petits objets --------------------------------------------------------------------------------

func _verre(k: int) -> StandardMaterial3D:
	return _unie([Color(0.02, 0.045, 0.02), Color(0.07, 0.03, 0.01), Color(0.025, 0.04, 0.05), Color(0.05, 0.012, 0.012), Color(0.12, 0.1, 0.06)][k % 5], 0.18, 0.0)


func _bouteille(p: Vector3, h: float, r: float, k: int) -> void:
	_tour(_verre(k), [Vector2(r, 0), Vector2(r, h * 0.55), Vector2(r * 0.8, h * 0.68), Vector2(r * 0.32, h * 0.78), Vector2(r * 0.3, h)], _ici(p), 9)
	_tour(_clair, [Vector2(r * 0.26, h), Vector2(r * 0.28, h * 1.07), Vector2(0, h * 1.07)], _ici(p), 6)
	if k % 2 == 0:
		_tour(_unie(Color(0.4, 0.31, 0.19), 0.95, 0.0), [Vector2(r * 1.02, h * 0.16), Vector2(r * 1.02, h * 0.42)], _ici(p), 9)


func _bocal(p: Vector3, h: float, r: float, c: Color) -> void:
	_tour(_unie(c, 0.25, 0.0), [Vector2(r, 0), Vector2(r * 1.05, h * 0.1), Vector2(r * 1.05, h * 0.75), Vector2(r * 0.8, h * 0.88)], _ici(p), 10)
	_tour(_clair, [Vector2(r * 0.86, h * 0.86), Vector2(r * 0.86, h), Vector2(0, h)], _ici(p), 10)
	_tour(_unie(Color(0.4, 0.31, 0.19), 0.95, 0.0), [Vector2(r * 1.07, h * 0.28), Vector2(r * 1.07, h * 0.6)], _ici(p), 10)


func _chope(p: Vector3, a := 0.0) -> void:
	_tour(_clair, [Vector2(0.052, 0), Vector2(0.056, 0.02), Vector2(0.05, 0.13), Vector2(0.042, 0.13), Vector2(0.04, 0.03), Vector2(0, 0.03)], _ici(p), 9)
	for y in [0.02, 0.1]:
		_tour(_fer, [Vector2(0.056, y), Vector2(0.056, y + 0.016)], _ici(p), 9)
	var o := Vector3(cos(a), 0, sin(a))
	_poutre(_clair, p + o * 0.05 + Vector3(0, 0.1, 0), p + o * 0.09 + Vector3(0, 0.09, 0), 0.016, 0.016)
	_poutre(_clair, p + o * 0.09 + Vector3(0, 0.095, 0), p + o * 0.085 + Vector3(0, 0.035, 0), 0.016, 0.016)
	_poutre(_clair, p + o * 0.085 + Vector3(0, 0.035, 0), p + o * 0.05 + Vector3(0, 0.025, 0), 0.016, 0.016)


func _livres(p: Vector3, t: Vector3, n: int) -> void:
	var x := 0.0
	for i in n:
		var e := _g.randf_range(0.03, 0.06)
		var h := _g.randf_range(0.2, 0.28)
		var cuir := _unie([Color(0.3, 0.07, 0.05), Color(0.1, 0.18, 0.13), Color(0.12, 0.13, 0.24), Color(0.36, 0.22, 0.1), Color(0.18, 0.12, 0.08)][_g.randi() % 5], 0.65, 0.0)
		var b := Basis(t, Vector3.UP, t.cross(Vector3.UP)) * Basis(Vector3.BACK, 0.18 if i == n - 1 else 0.0)
		_boite(cuir, Vector3(e, h, 0.18), Transform3D(b, p + t * (x + e / 2.0) + Vector3(0, h / 2.0, 0)))
		_boite(_laiton, Vector3(e + 0.003, 0.012, 0.184), Transform3D(b, p + t * (x + e / 2.0) + Vector3(0, h * 0.78, 0)))
		x += e + 0.004


## Vieux livres scannés debout le long d'une planche (`angle` : dos tournés vers cette direction). Renvoie la longueur.
func _rayonnage(p: Vector3, angle: float, long: float) -> float:
	var livres := Nature.variantes("book_encyclopedia_set_01")
	var t := Basis(Vector3.UP, deg_to_rad(angle)) * Vector3.RIGHT
	var x := 0.0
	while x < long:
		var k := _g.randi() % livres.size()
		var e: float = livres[k].get_aabb().size.x + 0.003
		_objet("book_encyclopedia_set_01", p + t * (x + e / 2.0) + Basis(Vector3.UP, deg_to_rad(angle)) * Vector3(0, 0, 0.09), angle, _g.randf_range(0.88, 1.05), k)
		x += e
	return x


## Chandelier de bois scanné, bougie allumée.
func _chandelle(p: Vector3) -> void:
	_objet("wooden_candlestick", p, _g.randf() * 360.0)
	_flamme(p + Vector3(0, 0.215, 0), 1.2)


## Garnit une planche d'étagère entre x0 et x1.
func _garnir(x0: float, x1: float, y: float, z: float, sorte: String) -> void:
	var x := x0
	while x < x1 - 0.1:
		match sorte:
			"bouteilles":
				var r := _g.randf_range(0.04, 0.06)
				if _g.randf() < 0.65:
					_objet("wine_bottles_01", Vector3(x + r, y, z + _g.randf_range(-0.05, 0.06)), _g.randf() * 360.0, _g.randf_range(0.85, 1.1), _g.randi() % 4)
				else:
					_bouteille(Vector3(x + r, y, z + _g.randf_range(-0.05, 0.06)), _g.randf_range(0.24, 0.38), r, _g.randi())
				x += r * 2.0 + _g.randf_range(0.02, 0.09)
			"chopes":
				_chope(Vector3(x + 0.06, y, z), _g.randf_range(0.6, 2.4))
				x += 0.17
			"bocaux":
				var r := _g.randf_range(0.06, 0.1)
				_bocal(Vector3(x + r, y, z), _g.randf_range(0.2, 0.34), r, [Color(0.13, 0.15, 0.06), Color(0.22, 0.08, 0.035), Color(0.27, 0.19, 0.07), Color(0.12, 0.07, 0.11), Color(0.07, 0.12, 0.1), Color(0.33, 0.28, 0.2)][_g.randi() % 6])
				x += r * 2.0 + _g.randf_range(0.03, 0.08)
			"livres":
				x += _rayonnage(Vector3(x, y, z), 0.0, _g.randf_range(0.2, 0.42)) + 0.05


## Botte de plantes séchées ou tresse d'ail pendue par un cordon.
func _botte(p: Vector3, l: float, k: int) -> void:
	var tige := _unie(Color(0.2, 0.2, 0.1), 0.95, 0.0)
	var fleur := _unie([Color(0.24, 0.17, 0.27), Color(0.38, 0.27, 0.1), Color(0.15, 0.19, 0.08), Color(0.32, 0.13, 0.1), Color(0.4, 0.35, 0.25)][k % 5], 0.95, 0.0)
	_tube(_corde, Vector3(p.x, p.y + 0.28, p.z), p, 0.008, 0.008, 4)
	_tour(_corde, [Vector2(0.022, -0.06), Vector2(0.026, -0.02)], _ici(p), 6)
	for i in 26:
		var a := i * 2.4 + k
		var e := 0.018 * sqrt(i) + 0.01
		var bout := p + Vector3(cos(a) * e, -l * _g.randf_range(0.75, 1.1), sin(a) * e)
		_tube(tige, p + Vector3(cos(a), 0, sin(a)) * 0.012, bout, 0.004, 0.002, 3)
		for f in 4:
			var q := p.lerp(bout, 1.0 - 0.13 * f) + Vector3(_g.randf_range(-0.012, 0.012), 0, _g.randf_range(-0.012, 0.012))
			_tour(fleur if f < 3 else tige, [Vector2(0, -0.02), Vector2(0.009, 0), Vector2(0, 0.022)], _ici(q, Vector3(a, 0, i)), 4)


func _jambon(p: Vector3) -> void:
	var viande := _unie(Color(0.2, 0.075, 0.045), 0.6, 0.0)
	_tube(_corde, p + Vector3(0, 0.25, 0), p, 0.008, 0.008, 4)
	_tour(_unie(Color(0.85, 0.78, 0.64), 0.6, 0.0), [Vector2(0.02, -0.14), Vector2(0.02, -0.02), Vector2(0.032, 0.01), Vector2(0, 0.02)], _ici(p), 7)
	_tour(viande, [Vector2(0, -0.6), Vector2(0.08, -0.57), Vector2(0.13, -0.45), Vector2(0.11, -0.3), Vector2(0.045, -0.14), Vector2(0.03, -0.1)], _ici(p), 12)


func _marmite(p: Vector3, r: float, m: Material) -> void:
	_tour(m, [Vector2(0, -r * 0.8), Vector2(r * 0.6, -r * 0.72), Vector2(r, -r * 0.2), Vector2(r * 0.95, r * 0.35), Vector2(r * 1.06, r * 0.42), Vector2(r * 0.9, r * 0.42), Vector2(r * 0.85, r * 0.2), Vector2(0, r * 0.2)], _ici(p), 16)


## Tableau encadré : marine (ciel, mer, voile) ou carte.
func _tableau(p: Vector3, n: Vector3, w: float, h: float, carte := false) -> void:
	var b := Basis(Vector3.UP.cross(n), Vector3.UP, n)
	var o := Transform3D(b, p + n * 0.05)
	_boite(_laiton if not carte else _boise, Vector3(w + 0.12, h + 0.12, 0.05), o)
	var c := func(col: Color, x: float, y: float, tw: float, th: float, z: float) -> void:
		_boite(_unie(col, 0.85, 0.0), Vector3(tw * w, th * h, 0.01), o * _ici(Vector3(x * w, y * h, 0.028 + z)))
	if carte:
		c.call(Color(0.66, 0.54, 0.34), 0, 0, 1, 1, 0.0)
		for i in 7:
			var a := i * 2.4
			_tour(_unie(Color(0.42, 0.34, 0.18) if i % 2 else Color(0.32, 0.36, 0.2), 0.9, 0.0), [Vector2(0.04 + 0.012 * (i % 3), 0), Vector2(0.03, 0.006), Vector2(0, 0.006)], o * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(cos(a) * w * 0.06 * i, sin(a) * h * 0.055 * i, 0.032)), 7)
		for i in 5:
			c.call(Color(0.45, 0.32, 0.2), -0.4 + 0.2 * i, 0, 0.006, 1, 0.002)
			c.call(Color(0.45, 0.32, 0.2), 0, -0.4 + 0.2 * i, 1, 0.008, 0.002)
	else:
		c.call(Color(0.5, 0.5, 0.46), 0, 0.2, 1, 0.6, 0.0)
		c.call(Color(0.72, 0.5, 0.3), 0, -0.05, 1, 0.14, 0.001)
		c.call(Color(0.1, 0.2, 0.25), 0, -0.3, 1, 0.4, 0.002)
		c.call(Color(0.16, 0.1, 0.06), 0.05, -0.1, 0.32, 0.07, 0.004)
		c.call(Color(0.8, 0.72, 0.56), 0.0, 0.1, 0.12, 0.26, 0.004)
		c.call(Color(0.74, 0.65, 0.5), 0.13, 0.07, 0.1, 0.2, 0.004)


## Tonneau couché sur son chantier, avec sa cannelle.
func _fut_couche(p: Vector3, r: float, l: float) -> void:
	var o := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p)
	_tour(_clair, [Vector2(0, -l / 2 + 0.03), Vector2(r * 0.8, -l / 2 + 0.03), Vector2(r * 0.82, -l / 2), Vector2(r, -l * 0.12), Vector2(r, l * 0.12), Vector2(r * 0.82, l / 2), Vector2(r * 0.76, l / 2), Vector2(r * 0.76, l / 2 - 0.04), Vector2(0, l / 2 - 0.04)], o, 18)
	for y in [-0.4, -0.18, 0.18, 0.4]:
		var rr := r * (1.012 - 0.75 * (absf(y) - 0.1) * (absf(y) - 0.1) * 2.0)
		_tour(_fer, [Vector2(rr, l * y - 0.025), Vector2(rr, l * y + 0.025)], o, 18)
	_tube(_laiton, p + Vector3(0, -r * 0.5, l / 2 - 0.04), p + Vector3(0, -r * 0.5, l / 2 + 0.14), 0.02, 0.02, 6)
	_tube(_laiton, p + Vector3(0, -r * 0.5 - 0.05, l / 2 + 0.1), p + Vector3(0, -r * 0.5 + 0.07, l / 2 + 0.1), 0.012, 0.016, 6)
	for z in [-0.28, 0.28]:
		_boite(_boise, Vector3(r * 1.8, 0.16, 0.12), _ici(p + Vector3(0, -r * 0.93, l * z)))


## Étagère accrochée au mur sur consoles.
func _tablette(p: Vector3, l: float, d := 0.28) -> void:
	_boite(_boise, Vector3(l, 0.05, d), _ici(p + Vector3(0, -0.025, d / 2)))
	for c in [-0.4, 0.4]:
		_poutre(_boise, p + Vector3(c * l, -0.24, 0.02), p + Vector3(c * l, -0.05, d * 0.8), 0.05, 0.05)


## Objets scannés d'une pièce : [nom, x, y, z, angle, échelle, variante].
func _disposer(liste: Array) -> void:
	for o: Array in liste:
		_objet(o[0], Vector3(o[1], o[2], o[3]), o[4], o[5] if o.size() > 5 else 1.0, o[6] if o.size() > 6 else 0)


# --- La taverne ----------------------------------------------------------------------------------------

func _taverne() -> void:
	_plancher(_vieux_plancher())
	_lambrisser(1.02, _boise)
	_charpente([-2.0, 2.0])
	_cheminee(Vector3(X, 0, -1.0), Vector3.LEFT, 1.7, 0.62)
	# Marmite sur sa crémaillère, jambons, trophées au manteau.
	_tube(_fer, Vector3(X - 0.38, 0.85, -1.0), Vector3(X - 0.38, 1.4, -1.0), 0.012, 0.012, 5)
	_marmite(Vector3(X - 0.38, 0.72, -1.0), 0.17, _fer)
	for k in 5:
		var z := -1.62 + 0.31 * k
		if k % 2:
			_bougie(Vector3(X - 0.35, 1.57, z), 0.16)
		else:
			_chope(Vector3(X - 0.35, 1.57, z), 2.0)
	_lustre(Vector3(0, 2.62, 0.9), 0.72, 8, _boise, _fer)
	_lampe(Vector3(0, 2.55, 0.9), style["force"], 7.5, true)
	_applique(Vector3(-X + 0.06, 2.0, -1.0), Vector3.RIGHT)
	_applique(Vector3(-2.65, 2.35, -Z + 0.05), Vector3.BACK, 1.1)
	_applique(Vector3(2.65, 2.35, -Z + 0.05), Vector3.BACK, 1.1)
	# Étagère du bar, bien garnie (planches à 0,59, 1,34 et 2,2).
	for part in [[-2.4, -0.9, "bouteilles"], [-0.78, 0.78, "bouteilles"], [0.9, 2.4, "chopes"]]:
		_garnir(part[0], part[1], 2.17, -3.6, part[2])
	for part in [[-2.4, -1.95], [-1.62, -0.9], [-0.42, 0.42], [0.9, 1.6], [2.0, 2.4]]:
		_garnir(part[0], part[1], 1.35, -3.62, "bouteilles")
	_garnir(-2.4, -0.9, 0.62, -3.6, "chopes")
	_garnir(0.9, 2.4, 0.62, -3.6, "bocaux")
	# Le hareng joyeux, sculpté au-dessus du bar.
	_hareng(Vector3(0, 2.86, -Z + 0.12), 0.95)
	# Sur le comptoir : tonnelet, chopes, plateau, bougies.
	_fut_couche(Vector3(-1.95, 1.4, -2.5), 0.19, 0.42)
	for x in [-1.2, -0.95, 1.1]:
		_chope(Vector3(x, 1.17, -2.35), x * 5.0)
	_bougie(Vector3(1.9, 1.17, -2.45), 0.18)
	_tour(_laiton, [Vector2(0.09, 0), Vector2(0.1, 0.015), Vector2(0, 0.01)], _ici(Vector3(1.9, 1.165, -2.45)), 10)
	# Chopes pendues à la poutre, jambons et ail.
	_tube(_fer, Vector3(-2.2, H - 0.52, -2.0), Vector3(2.2, H - 0.52, -2.0), 0.014, 0.014, 5)
	for i in 5:
		_tube(_fer, Vector3(-2.2 + 1.1 * i, H - 0.52, -2.0), Vector3(-2.2 + 1.1 * i, H - 0.36, -2.0), 0.01, 0.01, 4)
	for i in 3:
		_jambon(Vector3(2.75 + 0.42 * i, H - 0.6, -2.02))
		_botte(Vector3(-2.75 - 0.42 * i, H - 0.62, -2.02), 0.4, i * 2)
	_chandelle(Vector3(0.75, 1.17, -2.5))
	_chandelle(Vector3(-0.35, 1.17, -2.6))
	_disposer([
		["jug_01", 1.45, 1.17, -2.5, 30], ["brass_goblets", 1.2, 1.17, -2.2, 0, 0.75, 0], ["brass_goblets", 1.55, 1.17, -2.2, 0, 0.75, 1],
		["wine_bottles_01", -1.45, 1.17, -2.5, 20, 1.0, 1], ["wine_bottles_01", -1.36, 1.17, -2.6, 80, 1.0, 2], ["wooden_bowl_01", 0.2, 1.17, -2.3, 0, 0.8],
		["wooden_stool_01", -1.4, SOL, -1.55, 20, 1.35], ["wooden_stool_01", 0.1, SOL, -1.5, 110, 1.35], ["wooden_stool_01", 1.45, SOL, -1.6, 200, 1.35],
		["treasure_chest", -4.35, SOL, 3.1, 90], ["wooden_crate_01", -4.4, SOL, -1.95, 8], ["wicker_basket_01", -4.35, SOL, 2.35, 40, 0.9],
		["wooden_barrels_01", 4.3, SOL, 3.05, -30, 0.9], ["metal_jug", X - 0.35, 1.57, -0.35, 0, 0.8], ["brass_pot_01", 4.25, SOL + 0.02, -0.05, 60],
		["wooden_bucket_01", 3.75, SOL, -2.55, 0], ["wine_bottles_01", -4.1, 1.05, -2.9, 0, 1.0, 0], ["lantern_chandelier_01", -3.0, H - 0.4, 1.2, 0, 0.8], ["lantern_chandelier_01", 3.0, H - 0.4, 1.4, 45, 0.8],
	])
	for x in [-3.0, 3.0]:
		_lampe(Vector3(x, H - 1.25, 1.3), 1.0, 4.2)
	_objet("wooden_broom", Vector3(-X + 0.16, SOL + 0.12, 0.55), 90.0, 1.0, 0, Vector3(-7, 0, 0))
	_objet("dartboard", Vector3(-X + 0.05, 1.85, 2.15), 90.0)
	# Deux gros fûts couchés, au fond à gauche.
	_fut_couche(Vector3(-4.35, 0.62, -3.05), 0.42, 0.95)
	_solide(Vector3(0.85, 1.1, 1.0), Vector3(-4.35, 0.55, -3.05))
	# Murs : filet et bouées, rames croisées, carte, marines.
	_filet(Vector3(-X + 0.05, 2.75, -1.0))
	_tableau(Vector3(X - 0.02, 2.0, 3.0), Vector3.LEFT, 1.0, 0.72, true)
	_tableau(Vector3(-X + 0.02, 1.95, 3.0), Vector3.RIGHT, 0.95, 0.66)
	_tapis(Vector3(0, SOL, 1.3), Vector2(2.1, 2.8), Color(0.3, 0.07, 0.05), Color(0.62, 0.42, 0.2), Color(0.09, 0.13, 0.16))


func _hareng(p: Vector3, k: float) -> void:
	var b := Basis().scaled(Vector3(k, k, k * 0.4))
	var o := Transform3D(b, p) * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)
	var ecaille := _unie(Color(0.42, 0.42, 0.36), 0.35, 0.75)
	_tour(ecaille, [Vector2(0, -0.62), Vector2(0.08, -0.58), Vector2(0.17, -0.4), Vector2(0.2, -0.15), Vector2(0.16, 0.15), Vector2(0.08, 0.42), Vector2(0.045, 0.55), Vector2(0, 0.56)], o, 14)
	for c in [-1.0, 1.0]:
		_quad(ecaille, [p + Vector3(-0.5, 0, 0.0) * k, p + Vector3(-0.78, 0.2 * c, 0.02) * k, p + Vector3(-0.68, 0.03 * c, 0.02) * k, p + Vector3(-0.6, 0, 0.02) * k], Vector3.BACK)
	_quad(ecaille, [p + Vector3(0.2, 0.17, 0) * k, p + Vector3(0.05, 0.33, 0) * k, p + Vector3(-0.2, 0.27, 0) * k, p + Vector3(-0.18, 0.14, 0) * k], Vector3.BACK)
	_tour(_cire, [Vector2(0.035, 0), Vector2(0.025, 0.014), Vector2(0, 0.018)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(0.46, 0.045, 0.045) * k), 10)
	_tour(_noir, [Vector2(0.015, 0), Vector2(0, 0.01)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(0.465, 0.045, 0.066) * k), 8)
	# Le sourire.
	var q := Vector3.ZERO
	for i in 6:
		var a := lerpf(-2.5, -0.9, i / 5.0)
		var s := p + Vector3(0.5 + cos(a) * 0.09, 0.02 + sin(a) * 0.08, 0.055) * k
		if i > 0:
			_tube(_noir, q, s, 0.008, 0.008, 4)
		q = s


func _filet(p: Vector3) -> void:
	for i in 9:
		var z := -0.9 + 0.225 * i
		var creux := 0.35 * cos(z / 0.9 * PI / 2.0)
		for s in [-1.0, 1.0]:
			_tube(_corde, p + Vector3(0.02, -0.05 * absf(z), z), p + Vector3(0.03, -0.45 - creux, clampf(z + 0.3 * s, -0.95, 0.95)), 0.007, 0.007, 3)
	for i in 4:
		var c := _unie([Color(0.55, 0.12, 0.08), Color(0.75, 0.68, 0.5), Color(0.12, 0.28, 0.32)][i % 3], 0.7, 0.0)
		_tour(c, [Vector2(0, -0.09), Vector2(0.07, -0.05), Vector2(0.09, 0), Vector2(0.07, 0.05), Vector2(0, 0.09)], _ici(p + Vector3(0.08, -0.42 - 0.12 * (i % 2), -0.55 + 0.36 * i)), 12)


# --- La forge -----------------------------------------------------------------------------------------------

func _forge() -> void:
	_plancher(Usees.usee("dalles", Color(0.62, 0.6, 0.58), 0.6))
	_lambrisser(1.02, _boise)
	_charpente([-1.17, 1.17])
	_corniche()
	_brasier(Vector3(-2.6, 1.1, -2.4), 1.3, 2.4, true)
	_solide(Vector3(2.3, 1.5, 1.3), Vector3(-2.6, 2.75, -2.4))
	var charbon := _unie(Color(0.05, 0.045, 0.045), 0.7, 0.0)
	for i in 46:
		var a := _g.randf() * TAU
		var r := sqrt(_g.randf())
		_boite(charbon if i % 3 else _unie(Color(1.0, 0.32, 0.06), 0.9, 0.0, 3.0), Vector3.ONE * _g.randf_range(0.07, 0.14), _ici(Vector3(-2.6 + cos(a) * r * 0.8, 1.14 + 0.08 * (1.0 - r), -2.4 + sin(a) * r * 0.5), Vector3(a, r * 5.0, a * 2.0)))
	# Bac à charbon et son tas.
	for c in [-1.0, 1.0]:
		_boite(_boise, Vector3(1.0, 0.45, 0.07), _ici(Vector3(-3.4, 0.28, -0.9 + 0.38 * c)))
		_boite(_boise, Vector3(0.07, 0.45, 0.76), _ici(Vector3(-3.4 + 0.47 * c, 0.28, -0.9)))
	for i in 40:
		_boite(charbon, Vector3.ONE * _g.randf_range(0.1, 0.2), _ici(Vector3(-3.4 + _g.randf_range(-0.38, 0.38), 0.42 + _g.randf_range(-0.04, 0.12), -0.9 + _g.randf_range(-0.28, 0.28)), Vector3(i, i * 1.7, i * 0.6)))
	_solide(Vector3(1.0, 0.6, 0.8), Vector3(-3.4, 0.3, -0.9))
	_soufflet(Vector3(-1.0, 0.75, -2.65))
	# Établi : enclumette, lingots, tenailles ; panneau d'outils au-dessus des lames.
	for i in 6:
		_boite(_unie(Color(0.45, 0.43, 0.42), 0.35, 0.85) if i % 3 else _laiton, Vector3(0.26, 0.07, 0.1), _ici(Vector3(3.35 + 0.02 * (i % 2), 0.99 + 0.075 * (i / 2), -2.72 + 0.13 * (i % 2)), Vector3(0, 0.1 * i, 0)))
	_boite(_clair, Vector3(2.9, 1.35, 0.05), _ici(Vector3(2.4, 1.78, -Z + 0.01)))
	for x in [0.93, 3.87]:
		_boite(_boise, Vector3(0.09, 1.5, 0.09), _ici(Vector3(x, 1.78, -Z + 0.08)))
	# Mur de droite : boucliers et râtelier.
	for i in 2:
		_objet("kite_shield", Vector3(X - 0.1, 2.0 + 0.05 * i, -0.5 + 0.8 * i), -90.0, 0.85)
	_objet("bull_head", Vector3(X - 0.12, 2.25, 1.75), -90.0, 1.1)
	_objet("antique_estoc", Vector3(X - 0.09, 1.5, 0.98), -90.0, 0.9, 0, Vector3(0, 0, 180))
	_disposer([
		["bench_vice_01", 1.35, 1.05, -2.5, 180], ["cross_pein_hammer", 1.35, 0.82, 0.18, 70, 1.0], ["wooden_crate_02", -0.1, SOL, -2.75, 12, 0.9], ["wooden_bucket_01", 1.75, SOL, 0.95, 40],
		["wooden_barrels_01", -3.3, SOL, 2.75, 20, 0.85], ["wooden_lantern_01", 2.6, 0.98, -2.55, 20, 0.9], ["brass_pan_01", 2.05, 0.98, -2.6, 60], ["wooden_crate_01", 3.5, SOL, 1.25, -8, 0.8], ["wooden_stool_01", 1.9, SOL, -1.75, 0],
	])
	_objet("sledgehammer_01", Vector3(-1.75, 0.8, -1.65), 20.0, 1.0, 0, Vector3(-9, 0, 0))
	# Mur de gauche : outils pendus.
	_boite(_boise, Vector3(0.06, 0.12, 1.9), _ici(Vector3(-X + 0.06, 2.35, 0.1)))
	for i in 7:
		_outil(Vector3(-X + 0.12, 2.3, -0.7 + 0.27 * i), i)
	# Bac de trempe cerclé, meule, tonneau d'épées, caisse.
	_tour(_boise, [Vector2(0.36, 0), Vector2(0.42, 0.5), Vector2(0.42, 0.56), Vector2(0.36, 0.56), Vector2(0.35, 0.42), Vector2(0, 0.42)], _ici(Vector3(2.35, SOL, 0.35)), 16)
	_tour(_unie(Color(0.05, 0.1, 0.12), 0.06, 0.0), [Vector2(0.37, 0.46), Vector2(0, 0.46)], _ici(Vector3(2.35, SOL, 0.35)), 16)
	for y in [0.1, 0.4]:
		_tour(_fer, [Vector2(0.37 + 0.12 * y, y), Vector2(0.38 + 0.12 * y, y + 0.06)], _ici(Vector3(2.35, SOL, 0.35)), 16)
	_solide(Vector3(0.75, 0.6, 0.75), Vector3(2.35, 0.3, 0.35))
	_meule(Vector3(-3.1, SOL, 1.7))
	_tonneau_lames(Vector3(3.45, SOL, 2.45))
	# Chaînes et crochets pendus aux poutres ; lanternes.
	for x in [-1.3, 2.2, 2.9]:
		for i in 7:
			var y := H - 0.42 - 0.085 * i
			_tour(_fer, [Vector2(0.02, -0.05), Vector2(0.034, -0.03), Vector2(0.034, 0.03), Vector2(0.02, 0.05)], _ici(Vector3(x, y, -1.17), Vector3(0, PI / 2.0 * (i % 2), 0)), 4)
	_applique(Vector3(X - 0.05, 2.0, -1.0), Vector3.LEFT, 0.8)
	_applique(Vector3(-X + 0.05, 2.0, 1.45), Vector3.RIGHT, 0.8)
	_applique(Vector3(0.45, 2.3, -Z + 0.04), Vector3.BACK, 1.0)
	_lampe(Vector3(0.6, 2.7, 0.9), style["force"], 6.5)


func _soufflet(p: Vector3) -> void:
	var cuir := _unie(Color(0.24, 0.12, 0.07), 0.6, 0.0)
	for i in 5:
		var h := 0.1 + 0.05 * i
		_boite(cuir if i % 2 else _boise, Vector3(0.13, h * 1.5, 0.28 + 0.06 * i), _ici(p + Vector3(-0.3 + 0.14 * i, 0, 0)))
	_tube(_fer, p + Vector3(-0.35, 0, 0), p + Vector3(-0.62, 0.02, 0.05), 0.05, 0.03, 8)
	for c in [-1.0, 1.0]:
		_poutre(_boise, p + Vector3(-0.2, -0.7, 0.2 * c), p + Vector3(-0.2, 0.1, 0.2 * c), 0.07, 0.07)
		_poutre(_boise, p + Vector3(0.3, -0.7, 0.24 * c), p + Vector3(0.3, 0.1, 0.24 * c), 0.07, 0.07)
	_poutre(_clair, p + Vector3(0.3, 0.2, 0), p + Vector3(0.72, 0.42, 0), 0.04, 0.05)


func _outil(p: Vector3, k: int) -> void:
	_tube(_fer, p - Vector3(0.05, 0, 0), p + Vector3(0.03, 0.02, 0), 0.01, 0.01, 5)
	if k % 3 == 0:  # marteau
		_objet("cross_pein_hammer", p + Vector3(0, -0.2, 0), 90.0, 1.3)
	elif k % 3 == 1:  # tenailles
		for c in [-1.0, 1.0]:
			_tube(_fer, p + Vector3(0, 0.02, 0.03 * c), p + Vector3(0, -0.16, -0.02 * c), 0.012, 0.012, 5)
			_tube(_fer, p + Vector3(0, -0.16, -0.02 * c), p + Vector3(0, -0.62, 0.05 * c), 0.012, 0.01, 5)
	else:  # fer à cheval
		for i in 9:
			var a := lerpf(-0.6, PI + 0.6, i / 9.0)
			var b := lerpf(-0.6, PI + 0.6, (i + 1) / 9.0)
			_poutre(_fer, p + Vector3(0, -0.12 + sin(a) * 0.1, cos(a) * 0.08), p + Vector3(0, -0.12 + sin(b) * 0.1, cos(b) * 0.08), 0.02, 0.035)


func _bouclier(p: Vector3, n: Vector3, r: float, k: int) -> void:
	var b := Basis(Vector3.UP.cross(n), n, Vector3.UP.cross(n).cross(n))
	var o := Transform3D(b, p)
	_tour(_unie([Color(0.3, 0.07, 0.05), Color(0.08, 0.2, 0.27)][k % 2], 0.6, 0.0), [Vector2(r, 0), Vector2(r * 0.6, 0.05), Vector2(0, 0.08)], o, 20)
	_tour(_fer, [Vector2(r * 1.04, 0), Vector2(r * 1.04, 0.03), Vector2(r * 0.93, 0.045), Vector2(r * 0.9, 0.02)], o, 20)
	_tour(_laiton, [Vector2(r * 0.28, 0.06), Vector2(r * 0.2, 0.12), Vector2(0, 0.16)], o, 14)
	for i in 8:
		var a := TAU * i / 8.0
		_tour(_laiton, [Vector2(0.022, 0), Vector2(0, 0.02)], o * _ici(Vector3(cos(a) * r * 0.97, 0.04, sin(a) * r * 0.97)), 6)


func _meule(p: Vector3) -> void:
	for c in [-1.0, 1.0]:
		_poutre(_boise, p + Vector3(-0.28, 0, 0.2 * c), p + Vector3(0, 0.62, 0.2 * c), 0.08, 0.08)
		_poutre(_boise, p + Vector3(0.28, 0, 0.2 * c), p + Vector3(0, 0.62, 0.2 * c), 0.08, 0.08)
	var o := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(0, 0.62, 0))
	_tour(_unie(Color(0.42, 0.39, 0.35), 0.9, 0.0), [Vector2(0, -0.07), Vector2(0.36, -0.07), Vector2(0.38, 0), Vector2(0.36, 0.07), Vector2(0, 0.07)], o, 22)
	_tube(_fer, p + Vector3(0, 0.62, -0.3), p + Vector3(0, 0.62, 0.34), 0.022, 0.022, 7)
	_tube(_fer, p + Vector3(0, 0.62, 0.34), p + Vector3(0.12, 0.78, 0.34), 0.016, 0.016, 6)
	_tube(_clair, p + Vector3(0.12, 0.78, 0.32), p + Vector3(0.12, 0.78, 0.48), 0.022, 0.022, 7)
	_solide(Vector3(0.75, 1.0, 0.5), p + Vector3(0, 0.5, 0))


func _tonneau_lames(p: Vector3) -> void:
	_tour(_clair, [Vector2(0.2, 0), Vector2(0.25, 0.3), Vector2(0.22, 0.62), Vector2(0.19, 0.62), Vector2(0.19, 0.5), Vector2(0, 0.5)], _ici(p), 14)
	for y in [0.1, 0.46]:
		_tour(_fer, [Vector2(0.232, y), Vector2(0.24, y + 0.05)], _ici(p), 14)
	var acier := _unie(Color(0.55, 0.55, 0.56), 0.25, 0.9)
	for i in 5:
		var a := TAU * i / 5.0
		var b := _ici(p + Vector3(cos(a) * 0.09, 0.35, sin(a) * 0.09), Vector3(sin(a) * 0.16, a, -cos(a) * 0.16))
		_boite(acier, Vector3(0.05, 0.7, 0.012), b * _ici(Vector3(0, 0.3, 0)))
		_boite(_laiton, Vector3(0.2, 0.03, 0.04), b * _ici(Vector3(0, 0.66, 0)))
		_boite(_unie(Color(0.24, 0.12, 0.07), 0.6, 0.0), Vector3(0.032, 0.17, 0.03), b * _ici(Vector3(0, 0.76, 0)))
	_solide(Vector3(0.45, 1.0, 0.45), p + Vector3(0, 0.5, 0))


# --- L'herboristerie --------------------------------------------------------------------------------------------

func _herboristerie() -> void:
	_plancher(_vieux_plancher())
	_lambrisser(1.02, _boise)
	_charpente([-1.17, 1.17])
	# Séchoir : des rangs de bottes pendues aux poutres.
	for z in [-1.17, 0.0, 1.17]:
		if z == 0.0:
			_tube(_clair, Vector3(-X, H - 0.42, z), Vector3(X, H - 0.42, z), 0.022, 0.022, 6)
		for i in 9:
			var x := -3.0 + 0.75 * i + _g.randf_range(-0.12, 0.12)
			if z == 0.0 and absf(x) < 0.95:
				continue
			_botte(Vector3(x, H - 0.68, z + 0.02), _g.randf_range(0.28, 0.45), _g.randi())
	# Étagère du fond (planches à 0,05, 0,65, 1,44, 2,33) : bocaux entre les pots.
	for part in [[-2.9, -2.15], [-1.25, -0.75], [-0.1, 1.2], [1.8, 2.9]]:
		_garnir(part[0], part[1], 0.68, -3.02, "bocaux")
	for part in [[-2.9, -1.8], [-1.2, 0.1], [0.8, 2.15]]:
		_garnir(part[0], part[1], 1.47, -3.02, "bocaux")
	_garnir(-2.9, -1.1, 2.36, -3.02, "livres")
	_garnir(-0.9, 2.9, 2.36, -3.02, "bouteilles")
	# Le comptoir : balance de laiton, mortier, grimoire ouvert.
	_balance(Vector3(1.65, 1.07, -1.95))
	_tour(_unie(Color(0.6, 0.57, 0.5), 0.5, 0.0), [Vector2(0.06, 0), Vector2(0.08, 0.02), Vector2(0.05, 0.05), Vector2(0.11, 0.17), Vector2(0.095, 0.17), Vector2(0, 0.08)], _ici(Vector3(-1.6, 1.07, -1.85)), 14)
	_tube(_clair, Vector3(-1.6, 1.17, -1.85), Vector3(-1.5, 1.36, -1.8), 0.028, 0.018, 7)
	_chandelle(Vector3(-0.55, 1.07, -2.1))
	_chandelle(Vector3(X - 0.6, SOL + 0.89, 0.72))
	_lampe(Vector3(0.3, 1.75, -2.35), 0.9, 3.4)
	_disposer([
		["wooden_bowl_01", 0.75, 1.07, -1.85, 0, 0.8], ["wooden_bowl_01", 1.1, 1.07, -2.1, 90, 0.65], ["ceramic_pot", 3.0, SOL, 2.6, 30], ["wicker_basket_01", -2.95, SOL, 2.65, 20], ["wicker_basket_02", -2.95, SOL, 1.85, 70],
		["wooden_crate_02", 3.05, SOL, 1.65, 6, 0.8], ["brass_pot_01", -2.95, SOL, -1.55, 0], ["metal_jug", 2.95, SOL, -1.45, 0], ["wooden_stool_01", 2.25, SOL, 0.2, 30], ["wooden_bowl_01", 2.85, SOL + 0.89, -0.05, 0, 0.6],
	])
	_objet("wooden_broom", Vector3(-X + 0.17, SOL + 0.12, 1.3), 90.0, 1.0, 0, Vector3(-7, 0, 0))
	var papier := _unie(Color(0.8, 0.72, 0.55), 0.95, 0.0)
	for c in [-1.0, 1.0]:
		_boite(papier, Vector3(0.2, 0.035, 0.28), _ici(Vector3(0.1 * c, 1.095, -1.75), Vector3(0, 0, -0.12 * c)))
		for i in 6:
			_boite(_noir, Vector3(0.14, 0.002, 0.006), _ici(Vector3(0.1 * c, 1.115, -1.85 + 0.035 * i), Vector3(0, 0, -0.12 * c)))
	# Meuble d'apothicaire à tiroirs, mur de gauche.
	var o := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-X + 0.26, SOL, 0.05))
	_boite(_boise, Vector3(1.75, 1.6, 0.42), o * _ici(Vector3(0, 0.8, 0)))
	_boite(_clair, Vector3(1.88, 0.06, 0.5), o * _ici(Vector3(0, 1.63, 0.02)))
	for i in 6:
		for j in 6:
			var q := Vector3(-0.71 + 0.284 * i, 0.2 + 0.25 * j, 0.22)
			_boite(_clair, Vector3(0.25, 0.215, 0.03), o * _ici(q))
			_tour(_laiton, [Vector2(0.012, 0), Vector2(0.012, 0.015), Vector2(0.022, 0.025), Vector2(0, 0.036)], o * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), q + Vector3(0, -0.02, 0.012)), 8)
			_boite(papier, Vector3(0.1, 0.045, 0.004), o * _ici(q + Vector3(0, 0.055, 0.017)))
	_solide(Vector3(0.5, 1.7, 1.8), Vector3(-X + 0.26, 0.85, 0.05))
	for z in [-0.6, -0.3, 0.35, 0.62]:
		_bocal(Vector3(-X + 0.28, SOL + 1.66, z), 0.3, 0.09, Color(0.3, 0.38, 0.16) if z < 0 else Color(0.5, 0.3, 0.12))
	# Table de travail et alambic de cuivre, mur de droite.
	var cuivre := _unie(Color(0.55, 0.25, 0.12), 0.28, 0.85)
	var t := Vector3(X - 0.42, SOL, 0.0)
	_boite(_clair, Vector3(0.75, 0.07, 1.75), _ici(t + Vector3(0, 0.85, 0)))
	for cx in [-0.3, 0.3]:
		for cz in [-0.78, 0.78]:
			_boite(_boise, Vector3(0.08, 0.84, 0.08), _ici(t + Vector3(cx, 0.42, cz)))
	_boite(_boise, Vector3(0.62, 0.05, 1.6), _ici(t + Vector3(0, 0.22, 0)))
	_solide(Vector3(0.75, 1.0, 1.75), t + Vector3(0, 0.5, 0))
	_tour(cuivre, [Vector2(0.12, 0), Vector2(0.21, 0.06), Vector2(0.23, 0.18), Vector2(0.17, 0.3), Vector2(0.07, 0.36), Vector2(0.07, 0.42), Vector2(0.12, 0.5), Vector2(0.09, 0.6), Vector2(0.03, 0.64)], _ici(t + Vector3(0.05, 0.9, -0.4)), 18)
	var tuyau := [Vector3(0.05, 1.52, -0.4), Vector3(0.05, 1.6, -0.3), Vector3(0.05, 1.55, -0.12), Vector3(0.05, 1.3, 0.1), Vector3(0.05, 1.18, 0.18)]
	for i in 4:
		_tube(cuivre, t + tuyau[i], t + tuyau[i + 1], 0.03 - 0.004 * i, 0.026 - 0.004 * i, 8)
	_bocal(t + Vector3(0.05, 0.89, 0.2), 0.26, 0.09, Color(0.12, 0.4, 0.3))
	for i in 3:
		_bouteille(t + Vector3(-0.12 + 0.12 * (i % 2), 0.89, 0.45 + 0.13 * i), 0.24, 0.045, i)
	_garnir_panier(t + Vector3(0, 0.25, 0.35))
	_garnir_panier(t + Vector3(0, 0.25, -0.35))
	_tableau(Vector3(X - 0.02, 2.05, 0.15), Vector3.LEFT, 0.8, 0.6, true)
	_lustre(Vector3(0, 2.55, 0.25), 0.5, 6, _clair, _laiton)
	_lampe(Vector3(0, 2.5, 0.25), style["force"], 6.5, true)
	_applique(Vector3(-X + 0.05, 2.15, 1.6), Vector3.RIGHT, 0.8)
	_applique(Vector3(X - 0.05, 2.15, 1.6), Vector3.LEFT, 0.8)
	_tapis(Vector3(0, SOL, 0.55), Vector2(2.4, 1.9), Color(0.15, 0.22, 0.12), Color(0.62, 0.5, 0.25), Color(0.32, 0.12, 0.08))


func _garnir_panier(p: Vector3) -> void:
	var osier := _unie(Color(0.45, 0.3, 0.15), 0.9, 0.0)
	for i in 6:
		_tour(osier, [Vector2(0.17 + 0.012 * i, 0.035 * i), Vector2(0.185 + 0.012 * i, 0.017 + 0.035 * i), Vector2(0.17 + 0.012 * i, 0.034 + 0.035 * i)], _ici(p), 14)
	for i in 14:
		var a := i * 2.4
		_tour(_unie([Color(0.3, 0.4, 0.14), Color(0.42, 0.45, 0.2), Color(0.5, 0.2, 0.3)][i % 3], 0.9, 0.0), [Vector2(0, -0.05), Vector2(0.05, 0), Vector2(0, 0.06)], _ici(p + Vector3(cos(a) * 0.012 * i, 0.2, sin(a) * 0.012 * i), Vector3(a, 0, a)), 6)


func _balance(p: Vector3) -> void:
	_tour(_laiton, [Vector2(0.11, 0), Vector2(0.11, 0.02), Vector2(0.03, 0.045), Vector2(0.014, 0.08), Vector2(0.012, 0.42), Vector2(0.025, 0.44), Vector2(0, 0.47)], _ici(p), 12)
	_tube(_laiton, p + Vector3(-0.23, 0.4, 0), p + Vector3(0.23, 0.42, 0), 0.01, 0.01, 6)
	for c in [-1.0, 1.0]:
		var h := p + Vector3(0.23 * c, 0.41 + 0.01 * c, 0)
		var bas := h - Vector3(0, 0.24, 0)
		for k in 3:
			var a := TAU * k / 3.0
			_tube(_laiton, h, bas + Vector3(cos(a), 0, sin(a)) * 0.09, 0.003, 0.003, 3)
		_tour(_laiton, [Vector2(0, -0.03), Vector2(0.07, -0.018), Vector2(0.1, 0), Vector2(0.07, -0.008), Vector2(0, -0.018)], _ici(bas), 14)


# --- Le barbier ----------------------------------------------------------------------------------------------------

func _barbier() -> void:
	_plancher(_vieux_plancher())
	_lambrisser(1.02, _boise)
	_charpente([-1.17, 1.17])
	_tapis(Vector3(0, SOL + 0.005, -0.5), Vector2(2.6, 2.2), Color(0.09, 0.16, 0.22), Color(0.66, 0.48, 0.22), Color(0.3, 0.07, 0.06))
	# Miroir : cadre mouluré et fronton par-dessus la glace, deux lampes à globe.
	var f := -2.93
	for x in [-2.08, -0.32]:
		_tour(_laiton, [Vector2(0.06, 0), Vector2(0.06, 0.06), Vector2(0.035, 0.12), Vector2(0.045, 0.65), Vector2(0.035, 1.2), Vector2(0.06, 1.28), Vector2(0.06, 1.36), Vector2(0, 1.42)], _ici(Vector3(x, 1.27, f)), 10)
	for i in 10:
		var a := PI * i / 10.0
		var b := PI * (i + 1) / 10.0
		_poutre(_laiton, Vector3(-1.2 + cos(a) * 0.88, 2.6 + sin(a) * 0.24, f), Vector3(-1.2 + cos(b) * 0.88, 2.6 + sin(b) * 0.24, f), 0.07, 0.07)
	for x in [-2.35, -0.05]:
		var g := Vector3(x, 2.15, f + 0.12)
		_tube(_laiton, Vector3(x, 2.05, -Z), g, 0.016, 0.016, 6)
		_tour(_laiton, [Vector2(0.03, -0.03), Vector2(0.06, 0), Vector2(0.05, 0.02)], _ici(g), 10)
		_tour(_unie(Color(1.0, 0.8, 0.52), 0.4, 0.0, 2.2), [Vector2(0.045, 0.02), Vector2(0.1, 0.1), Vector2(0.095, 0.17), Vector2(0.05, 0.24), Vector2(0.03, 0.26)], _ici(g), 12)
		_lampe(g + Vector3(0, 0.12, 0.25), 1.1, 3.6)
	# Banc d'attente matelassé, portraits, patère.
	var cuir := _unie(Color(0.27, 0.06, 0.045), 0.42, 0.0)
	var bx := -X + 0.36
	_boite(_boise, Vector3(0.5, 0.12, 1.5), _ici(Vector3(bx, 0.36, 1.0)))
	for i in 3:
		_boite(cuir, Vector3(0.48, 0.12, 0.47), _ici(Vector3(bx, 0.47, 0.5 + 0.5 * i)))
	_boite(cuir, Vector3(0.09, 0.5, 1.46), _ici(Vector3(-X + 0.12, 0.8, 1.0)))
	for z in [0.32, 1.68]:
		_boite(_boise, Vector3(0.5, 0.34, 0.07), _ici(Vector3(bx, 0.2, z)))
	_solide(Vector3(0.55, 0.6, 1.5), Vector3(bx, 0.3, 1.0))
	_tableau(Vector3(-X + 0.02, 2.0, 0.0), Vector3.RIGHT, 0.75, 0.55)
	for i in 3:
		_portrait(Vector3(X - 0.02, 2.05 + 0.06 * (i % 2), -0.62 + 0.62 * i), i)
	_boite(_boise, Vector3(0.05, 0.12, 1.4), _ici(Vector3(X - 0.05, 1.5, 0.1)))
	for i in 4:
		_tube(_laiton, Vector3(X - 0.06, 1.5, -0.45 + 0.36 * i), Vector3(X - 0.18, 1.56, -0.45 + 0.36 * i), 0.014, 0.018, 6)
	_drap(_etoffe(0, Color(0.55, 0.52, 0.45), Color(0.15, 0.25, 0.32), Color.WHITE, Vector2(0.4, 0.7)), Vector3(X - 0.16, 1.55, -0.55), Vector3(X - 0.16, 1.55, -0.35), Vector3(X - 0.13, 0.85, -0.66), Vector3(X - 0.13, 0.85, -0.24), Vector3.LEFT, 2.0, 0.03, Vector2(0.4, 0.7))
	for c in [-1.0, 1.0]:
		_rideaux(Vector3(c * X, 2.95, -2.33), Vector3(-c, 0, 0), 1.15, 1.9, Color(0.26, 0.07, 0.06), Color(0.62, 0.44, 0.2))
		_rideaux(Vector3(c * X, 2.95, 2.33), Vector3(-c, 0, 0), 1.15, 1.9, Color(0.26, 0.07, 0.06), Color(0.62, 0.44, 0.2))
	_disposer([["GothicCommode_01", X - 0.35, SOL, 1.55, -90, 0.8], ["mantel_clock_01", X - 0.33, SOL + 0.97, 1.55, -90], ["brass_candleholders", X - 0.35, SOL + 0.97, 1.95, 90, 0.8, 1], ["metal_jug", -2.35, 0.86, -0.25, 0, 0.8], ["brass_vase_01", -X + 0.4, SOL, 2.6, 0]])
	_lustre(Vector3(0, 2.72, 0.3), 0.42, 6, _laiton, _laiton)
	_lampe(Vector3(0, 2.62, 0.3), style["force"], 6.0, true)


func _portrait(p: Vector3, k: int) -> void:
	var o := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), p)
	var t := func(m: Material, r: float, x: float, y: float, z: float, ry := 1.0) -> void:
		_tour(m, [Vector2(r, 0), Vector2(r * 0.9, 0.012), Vector2(0, 0.014)], o * Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3(1, ry, 1)), Vector3(x, y, z)), 18)
	t.call(_laiton, 0.24, 0.0, 0.0, 0.0, 1.25)
	t.call(_unie(Color(0.2, 0.24, 0.2), 0.9, 0.0), 0.2, 0.0, 0.0, 0.016, 1.25)
	t.call(_unie([Color(0.3, 0.1, 0.08), Color(0.1, 0.15, 0.25), Color(0.25, 0.2, 0.1)][k], 0.9, 0.0), 0.11, 0.0, -0.13, 0.03, 0.7)
	t.call(_unie([Color(0.62, 0.42, 0.3), Color(0.35, 0.2, 0.13), Color(0.7, 0.52, 0.4)][k], 0.8, 0.0), 0.065, 0.0, 0.02, 0.042, 1.2)
	t.call(_unie([Color(0.14, 0.08, 0.05), Color(0.05, 0.04, 0.04), Color(0.5, 0.26, 0.1)][k], 0.8, 0.0), 0.075, 0.0, 0.08, 0.05, 0.6)


# --- Le palais -------------------------------------------------------------------------------------------------------------

func _palais(boutique: Node3D) -> void:
	# Les formes provisoires de la scène gardent leurs collisions, on ne les voit plus.
	for n in boutique.get_children():
		if n is CSGShape3D and (n.name.begins_with("Colonne") or n.name in ["Tapis", "Estrade", "Trone"]):
			n.hide()
	var nuit := Color(0.05, 0.1, 0.19)
	var pourpre := Color(0.33, 0.035, 0.06)
	var or_ := Color(0.72, 0.5, 0.2)
	var dore := Usees.metal(Color(1.0, 0.68, 0.3), 0.5)
	var sol := _marbre(true, Color(0.36, 0.28, 0.2), Color(0.055, 0.035, 0.028))
	var marbre := _marbre(false, Color(0.5, 0.45, 0.37), Color(0.07, 0.06, 0.05))
	var sombre := _marbre(false, Color(0.07, 0.075, 0.085), nuit)
	_plancher(sol)
	# Soubassement de marbre sombre, cimaise dorée.
	for c in [-1.0, 1.0]:
		_boite(sombre, Vector3(0.08, 0.78, Z * 2.0), _ici(Vector3(c * (X - 0.03), 0.39, 0)))
		_boite(dore, Vector3(0.13, 0.06, Z * 2.0), _ici(Vector3(c * (X - 0.05), 0.8, 0)))
		_boite(marbre, Vector3(0.14, 0.16, Z * 2.0), _ici(Vector3(c * (X - 0.05), 0.14, 0)))
		var w := X - porte
		_boite(sombre, Vector3(w, 0.78, 0.08), _ici(Vector3(c * (porte + w / 2.0), 0.39, Z - 0.03)))
		_boite(dore, Vector3(w, 0.06, 0.13), _ici(Vector3(c * (porte + w / 2.0), 0.8, Z - 0.05)))
	_boite(sombre, Vector3(X * 2.0, 0.78, 0.08), _ici(Vector3(0, 0.39, -Z + 0.03)))
	_boite(dore, Vector3(X * 2.0, 0.06, 0.13), _ici(Vector3(0, 0.8, -Z + 0.05)))
	# Plafond à caissons bleu nuit et or.
	var bleu := _unie(Color(0.045, 0.085, 0.15), 0.7, 0.0)
	_boite(bleu, Vector3(X * 2.1, 0.04, Z * 2.1), _ici(Vector3(0, H, 0)))
	for i in 9:
		var x := lerpf(-X, X, i / 8.0)
		_poutre(_boise, Vector3(x, H - 0.1, -Z), Vector3(x, H - 0.1, Z), 0.16, 0.2)
		_poutre(dore, Vector3(x, H - 0.21, -Z), Vector3(x, H - 0.21, Z), 0.05, 0.03)
	for j in 7:
		var z := lerpf(-Z, Z, j / 6.0)
		_poutre(_boise, Vector3(-X, H - 0.1, z), Vector3(X, H - 0.1, z), 0.16, 0.2)
		_poutre(dore, Vector3(-X, H - 0.21, z), Vector3(X, H - 0.21, z), 0.05, 0.03)
	for i in 8:
		for j in 6:
			_tour(dore, [Vector2(0.0, -0.07), Vector2(0.06, -0.05), Vector2(0.14, -0.015), Vector2(0.17, 0)], _ici(Vector3(lerpf(-X, X, (i + 0.5) / 8.0), H - 0.02, lerpf(-Z, Z, (j + 0.5) / 6.0))), 8)
	# Colonnes cannelées, chapiteaux dorés, arcades.
	for cx in [-4.5, 4.5]:
		for cz in [-2.0, 2.0]:
			_colonne(Vector3(cx, SOL, cz), 3.05, marbre, dore)
		_arcade(cx, marbre, dore)
	# Estrade à deux marches.
	_boite(marbre, Vector3(5.0, 0.36, 2.4), _ici(Vector3(0, 0.22, -4.0)))
	_boite(marbre, Vector3(5.7, 0.2, 2.9), _ici(Vector3(0, 0.15, -3.85)))
	_solide(Vector3(5.7, 0.25, 2.9), Vector3(0, 0.125, -3.85))
	_boite(dore, Vector3(5.02, 0.035, 0.03), _ici(Vector3(0, 0.36, -2.8)))
	_boite(dore, Vector3(5.72, 0.035, 0.03), _ici(Vector3(0, 0.22, -2.4)))
	# Le grand tapis descend les marches.
	_tapis(Vector3(0, SOL, 1.25), Vector2(2.0, 7.2), pourpre, or_, nuit)
	_tapis(Vector3(0, 0.4, -3.55), Vector2(2.0, 1.35), pourpre, or_, nuit)
	_trone(Vector3(0, 0.4, -4.55), dore, pourpre)
	# Dais : couronne, drapés et grande tenture à la coquille.
	_banniere(Vector3(0, 4.35, -Z), Vector3.BACK, 2.0, 3.3, nuit, or_, pourpre)
	var c0 := Vector3(0, 4.45, -Z + 0.35)
	for k in 20:
		var a := PI * k / 20.0
		var b := PI * (k + 1) / 20.0
		_poutre(dore, c0 + Vector3(cos(a) * 0.95, 0, sin(a) * 0.6 - 0.25), c0 + Vector3(cos(b) * 0.95, 0, sin(b) * 0.6 - 0.25), 0.07, 0.16)
	for k in 7:
		var a := PI * (k + 0.5) / 7.0
		_tour(dore, [Vector2(0.05, 0), Vector2(0.07, 0.06), Vector2(0.03, 0.14), Vector2(0.04, 0.17), Vector2(0, 0.24)], _ici(c0 + Vector3(cos(a) * 0.95, 0.06, sin(a) * 0.6 - 0.25)), 8)
	var velours := _etoffe(0, pourpre, or_, pourpre, Vector2(1.0, 3.0))
	for c in [-1.0, 1.0]:
		var ha := c0 + Vector3(c * 0.95, -0.05, -0.2)
		var hb := c0 + Vector3(c * 0.35, -0.05, 0.32)
		var na := Vector3(c * 1.75, 2.2, -Z + 0.15)
		var nb := Vector3(c * 1.55, 2.15, -Z + 0.45)
		_drap(velours, ha, hb, na, nb, Vector3(c * 0.4, 0, 0.9), 3.0, 0.05, Vector2(1.0, 2.2))
		_drap(velours, na, nb, Vector3(c * 1.95, 0.42, -Z + 0.12), Vector3(c * 1.5, 0.42, -Z + 0.55), Vector3(c * 0.4, 0, 0.9), 3.0, 0.06, Vector2(0.8, 1.7))
		_tour(dore, [Vector2(0.2, -0.03), Vector2(0.21, 0.0), Vector2(0.2, 0.03)], _ici(Vector3(c * 1.65, 2.2, -Z + 0.3)), 12)
		# Vasques de feu au pied de l'estrade.
		_vasque(Vector3(c * 3.3, SOL, -2.75), dore, sombre)
		# Bannières et lanternes des murs.
		for z in [-2.2, 2.2]:
			_banniere(Vector3(c * X, 4.1, z), Vector3(-c, 0, 0), 1.15, 2.7, nuit if z < 0 else pourpre, or_, pourpre if z < 0 else nuit)
		for z in [-3.3, -1.1, 1.1, 3.3]:
			_applique(Vector3(c * (X - 0.03), 1.75, z), Vector3(-c, 0, 0), 0.8 if absf(z) < 2.0 else 0.0)
		_rideaux(Vector3(c * 4.67, 2.35, Z), Vector3.FORWARD, 2.0, 2.2, pourpre, or_)
		_objet("GothicCabinet_01", Vector3(c * (X - 0.62), SOL, -0.05), -90.0 * c)
		_objet("marble_bust_01", Vector3(c * (X - 0.5), SOL + 1.05, 3.3), -90.0 * c, 1.1)
		_boite(marbre, Vector3(0.46, 1.05, 0.46), _ici(Vector3(c * (X - 0.5), SOL + 0.52, 3.3)))
		_objet("GothicCommode_01", Vector3(c * (X - 0.36), SOL, -4.0), -90.0 * c, 0.9)
		_objet("brass_candleholders", Vector3(c * (X - 0.4), SOL + 1.09, -4.0), 90.0, 0.85, 2)
		_objet("Armchair_01" if ResourceLoader.exists("res://assets/polyhaven/objets/Armchair_01.glb") else "ArmChair_01", Vector3(c * (X - 0.55), SOL, 1.35), -90.0 * c)
		_tableau(Vector3(c * 3.35, 2.15, -Z + 0.02), Vector3.BACK, 1.15, 0.85, c > 0.0)
		_objet("lion_head", Vector3(c * 4.67, 3.15, -Z + 0.12), 0.0, 1.2)
		_urne(Vector3(c * 5.5, SOL, 4.45), marbre, dore)
	_grand_lustre(Vector3(0, 3.55, 0.6), dore)
	_lampe(Vector3(0, 3.3, 0.6), style["force"], 10.0, true)
	_lampe(Vector3(0, 3.6, -3.2), 1.6, 4.5)


func _marbre(damier: bool, clair: Color, fonce: Color) -> ShaderMaterial:
	var cle := ["marbre", damier, clair]
	if not _matieres.has(cle):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scenes/world/marbre.gdshader")
		m.set_shader_parameter("damier", damier)
		m.set_shader_parameter("clair", clair)
		m.set_shader_parameter("fonce", fonce)
		m.set_shader_parameter("bruit", _nuages())
		_matieres[cle] = m
	return _matieres[cle]


func _colonne(p: Vector3, h: float, m: Material, dore: Material) -> void:
	_boite(m, Vector3(0.92, 0.16, 0.92), _ici(p + Vector3(0, 0.08, 0)))
	_tour(m, [Vector2(0.45, 0.16), Vector2(0.46, 0.22), Vector2(0.43, 0.28), Vector2(0.37, 0.31), Vector2(0.4, 0.37), Vector2(0.36, 0.42)], _ici(p), 24)
	_tour(dore, [Vector2(0.375, 0.42), Vector2(0.38, 0.45), Vector2(0.35, 0.47)], _ici(p), 24)
	# Fût cannelé : une étoile de 20 arêtes douces.
	var n := 40
	var y0 := p.y + 0.46
	var y1 := p.y + h - 0.42
	for k in n:
		var ra := 0.345 if k % 2 else 0.305
		var rb := 0.305 if k % 2 else 0.345
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var o1 := Vector3(cos(a) * ra, 0, sin(a) * ra)
		var o2 := Vector3(cos(b) * rb, 0, sin(b) * rb)
		var c := Vector3(p.x, 0, p.z)
		_quad(m, [c + o1 + Vector3.UP * y0, c + o2 + Vector3.UP * y0, c + o2 * 0.9 + Vector3.UP * y1, c + o1 * 0.9 + Vector3.UP * y1], o1 + o2)
	# Chapiteau : corbeille de feuilles dorées.
	var q := p + Vector3(0, h - 0.42, 0)
	_tour(dore, [Vector2(0.33, 0), Vector2(0.35, 0.03), Vector2(0.31, 0.06), Vector2(0.33, 0.2), Vector2(0.42, 0.32)], _ici(q), 20)
	for k in 12:
		var a := TAU * k / 12.0
		var o := Vector3(cos(a), 0, sin(a))
		_tube(dore, q + o * 0.32 + Vector3(0, 0.06, 0), q + o * 0.4 + Vector3(0, 0.25, 0), 0.05, 0.03, 5)
		_tour(dore, [Vector2(0, -0.045), Vector2(0.045, 0), Vector2(0, 0.045)], _ici(q + o * 0.44 + Vector3(0, 0.25, 0)), 6)
	_boite(m, Vector3(0.98, 0.1, 0.98), _ici(q + Vector3(0, 0.37, 0)))


## Trois arcs en plein cintre portés par les colonnes, jusqu'au plafond.
func _arcade(x: float, m: Material, dore: Material) -> void:
	var y0 := SOL + 3.05
	var ht := H - 0.2
	for tr in [[-Z, -2.42], [-1.58, 1.58], [2.42, Z]]:
		var za: float = tr[0]
		var zb: float = tr[1]
		var rx := (zb - za) / 2.0
		var c := (za + zb) / 2.0
		var ry := minf(rx, ht - y0 - 0.25)
		for i in 16:
			var a := PI * i / 16.0
			var b := PI * (i + 1) / 16.0
			var p1 := Vector3(x, y0 + sin(a) * ry, c + cos(a) * rx)
			var p2 := Vector3(x, y0 + sin(b) * ry, c + cos(b) * rx)
			for s in [-0.24, 0.24]:
				var d := Vector3(s, 0, 0)
				_quad(m, [p1 + d, p2 + d, Vector3(x + s, ht, p2.z), Vector3(x + s, ht, p1.z)], Vector3(s, 0, 0))
				_poutre(dore, p1 + d * 1.04, p2 + d * 1.04, 0.05, 0.07)
			_quad(m, [p1 - Vector3(0.24, 0, 0), p1 + Vector3(0.24, 0, 0), p2 + Vector3(0.24, 0, 0), p2 - Vector3(0.24, 0, 0)], Vector3(0, -sin(a) - 0.1, -cos(a)))
	for z in [-2.0, 2.0]:
		for s in [-0.24, 0.24]:
			_quad(m, [Vector3(x + s, y0, z - 0.42), Vector3(x + s, y0, z + 0.42), Vector3(x + s, ht, z + 0.42), Vector3(x + s, ht, z - 0.42)], Vector3(s, 0, 0))
			_tour(dore, [Vector2(0.17, 0), Vector2(0.14, 0.03), Vector2(0.05, 0.05), Vector2(0, 0.08)], Transform3D(Basis(Vector3.BACK, -signf(s) * PI / 2.0), Vector3(x + s, y0 + 0.75, z)), 14)


## Trône : siège de velours, accoudoirs en volute et dossier en coquille dorée.
func _trone(p: Vector3, dore: Material, pourpre: Color) -> void:
	var velours := _unie(pourpre * 1.2, 0.85, 0.0)
	_boite(dore, Vector3(1.05, 0.12, 0.85), _ici(p + Vector3(0, 0.36, 0)))
	_boite(velours, Vector3(0.86, 0.14, 0.76), _ici(p + Vector3(0, 0.47, 0.02)))
	for cx in [-0.46, 0.46]:
		for cz in [-0.36, 0.36]:
			_tour(dore, [Vector2(0.07, 0), Vector2(0.09, 0.05), Vector2(0.045, 0.12), Vector2(0.07, 0.26), Vector2(0.06, 0.32)], _ici(p + Vector3(cx, 0, cz)), 10)
		_tour(dore, [Vector2(0.045, 0.4), Vector2(0.03, 0.5), Vector2(0.05, 0.62), Vector2(0.035, 0.74)], _ici(p + Vector3(cx, 0, 0.34)), 10)
		_boite(dore, Vector3(0.13, 0.07, 0.8), _ici(p + Vector3(cx, 0.78, 0)))
		_boite(velours, Vector3(0.1, 0.04, 0.5), _ici(p + Vector3(cx, 0.83, 0)))
		_tour(dore, [Vector2(0.03, -0.09), Vector2(0.09, -0.07), Vector2(0.09, 0.07), Vector2(0.03, 0.09)], Transform3D(Basis(Vector3.BACK, PI / 2.0), p + Vector3(cx, 0.78, 0.42)), 14)
		_tour(dore, [Vector2(0.06, 0.4), Vector2(0.05, 1.0), Vector2(0.06, 1.45), Vector2(0.09, 1.5), Vector2(0.05, 1.58), Vector2(0.07, 1.66), Vector2(0, 1.76)], _ici(p + Vector3(cx, 0, -0.38)), 10)
	_boite(dore, Vector3(0.92, 1.1, 0.07), _ici(p + Vector3(0, 0.95, -0.4)))
	_boite(velours, Vector3(0.74, 0.92, 0.07), _ici(p + Vector3(0, 0.98, -0.355)))
	for i in 3:
		for j in 4:
			_tour(dore, [Vector2(0.02, 0), Vector2(0, 0.014)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(-0.22 + 0.22 * i, 0.68 + 0.2 * j, -0.32)), 6)
	# L'éventail de la coquille.
	var c := p + Vector3(0, 1.45, -0.4)
	for k in 9:
		var a := lerpf(0.12, PI - 0.12, k / 8.0)
		var d := Vector3(cos(a), sin(a), 0)
		var l := 0.62 + 0.14 * sin(a)
		_tube(dore, c + d * 0.08, c + d * l, 0.035, 0.085, 8)
		_tour(dore, [Vector2(0, -0.085), Vector2(0.075, -0.04), Vector2(0.085, 0), Vector2(0.075, 0.04), Vector2(0, 0.085)], _ici(c + d * l), 8)
	_tour(_unie(Color(0.8, 0.78, 0.74), 0.12, 0.1), [Vector2(0, -0.1), Vector2(0.07, -0.07), Vector2(0.1, 0), Vector2(0.07, 0.07), Vector2(0, 0.1)], _ici(c + Vector3(0, 0.08, 0.1)), 14)


func _vasque(p: Vector3, dore: Material, pied: Material) -> void:
	_tour(pied, [Vector2(0.26, 0), Vector2(0.26, 0.08), Vector2(0.12, 0.16), Vector2(0.09, 0.7), Vector2(0.14, 0.8)], _ici(p), 14)
	_tour(dore, [Vector2(0.1, 0.78), Vector2(0.27, 0.86), Vector2(0.36, 1.0), Vector2(0.38, 1.04), Vector2(0.33, 1.04), Vector2(0.2, 0.94), Vector2(0, 0.92)], _ici(p), 18)
	for i in 9:
		_boite(_unie(Color(1.0, 0.32, 0.06), 0.9, 0.0, 3.0), Vector3.ONE * 0.1, _ici(p + Vector3(cos(i * 2.4) * 0.05 * sqrt(i) * 1.6, 0.97, sin(i * 2.4) * 0.05 * sqrt(i) * 1.6), Vector3(i, i, 0)))
	_brasier(p + Vector3(0, 1.08, 0), 0.8, 1.8)
	_solide(Vector3(0.6, 1.2, 0.6), p + Vector3(0, 0.6, 0))


func _urne(p: Vector3, m: Material, dore: Material) -> void:
	_boite(m, Vector3(0.6, 0.5, 0.6), _ici(p + Vector3(0, 0.25, 0)))
	_boite(dore, Vector3(0.64, 0.05, 0.64), _ici(p + Vector3(0, 0.5, 0)))
	_tour(m, [Vector2(0.14, 0.52), Vector2(0.08, 0.6), Vector2(0.24, 0.8), Vector2(0.27, 1.0), Vector2(0.18, 1.1), Vector2(0.24, 1.16), Vector2(0.18, 1.16), Vector2(0, 1.08)], _ici(p), 18)
	var vert := _unie(Color(0.1, 0.24, 0.09), 0.7, 0.0)
	for k in 16:
		var a := TAU * k / 16.0 * 2.0
		var h := 0.95 if k < 8 else 0.6
		var o := Vector3(cos(a + k * 0.2), 0, sin(a + k * 0.2))
		var q := p + Vector3(0, 1.08, 0)
		var r := q + o * 0.2 + Vector3(0, h * 0.75, 0)
		var s := q + o * 0.55 + Vector3(0, h * 0.7, 0)
		var t := o.cross(Vector3.UP) * 0.06
		for sens in [-1.0, 1.0]:
			_quad(vert, [q - t * 0.4, q + t * 0.4, r + t, r - t], o * sens + Vector3(0, -0.2 * sens, 0))
			_quad(vert, [r - t, r + t, s + t * 0.1, s - t * 0.1], Vector3.UP * sens)
	_solide(Vector3(0.6, 1.2, 0.6), p + Vector3(0, 0.6, 0))


func _grand_lustre(p: Vector3, dore: Material) -> void:
	_tube(dore, p, Vector3(p.x, H - 0.1, p.z), 0.022, 0.022, 6)
	_tour(dore, [Vector2(0, -0.45), Vector2(0.05, -0.38), Vector2(0.03, -0.3), Vector2(0.14, -0.15), Vector2(0.08, 0.0), Vector2(0.04, 0.15), Vector2(0.1, 0.3), Vector2(0.03, 0.42), Vector2(0.02, 0.5)], _ici(p), 14)
	var cristal := _unie(Color(0.9, 0.86, 0.78), 0.05, 0.1, 0.35)
	for etage in [[1.0, 10, -0.1], [0.55, 6, 0.28]]:
		var r: float = etage[0]
		var n: int = etage[1]
		for k in n:
			var a := TAU * k / n
			var o := Vector3(cos(a), 0, sin(a))
			var y: float = etage[2]
			var pts := [o * 0.06 + Vector3(0, y, 0), o * r * 0.4 + Vector3(0, y - 0.18, 0), o * r * 0.8 + Vector3(0, y - 0.14, 0), o * r + Vector3(0, y + 0.03, 0)]
			for i in 3:
				_tube(dore, p + pts[i], p + pts[i + 1], 0.02, 0.018, 6)
			var q: Vector3 = p + pts[3]
			_tour(dore, [Vector2(0.02, 0), Vector2(0.065, 0.03), Vector2(0.07, 0.045), Vector2(0, 0.035)], _ici(q), 8)
			_bougie(q + Vector3(0, 0.035, 0), 0.13)
			for i in 3:
				_tour(cristal, [Vector2(0, -0.05), Vector2(0.018, 0), Vector2(0, 0.025)], _ici(p + pts[1].lerp(pts[3], i / 2.0) - Vector3(0, 0.09 + 0.02 * i, 0)), 5)


# --- Maison du joueur, agence et magasin de meubles -----------------------------------------------

## Planches de rive en haut des longs murs : elles cachent le bas des tuiles.
func _corniche() -> void:
	for c in [-1.0, 1.0]:
		_boite(_boise, Vector3(0.18, 0.62, Z * 2.0), _ici(Vector3(c * (X - 0.07), H - 0.36, 0)))


## Pièce vide mais chaleureuse : les meubles achetés s'y ajoutent (scenes/world/logis.gd).
func _maison() -> void:
	_plancher(_vieux_plancher())
	_lambrisser(1.02, _boise)
	_charpente([-Z * 0.4, Z * 0.4], false)
	_corniche()
	_cheminee(Vector3(X, 0, 0.0), Vector3.LEFT, 1.5, 0.55)
	for c in [-1.0, 1.0]:
		_applique(Vector3(c * (porte + 0.45), 1.95, Z), Vector3.FORWARD, 0.6)
	_lampe(Vector3(0, H - 0.55, 0), style["force"], 6.5, true)


## Table de plans, cartes au mur, clés sur leur tableau.
func _agence() -> void:
	_plancher(_vieux_plancher())
	_lambrisser(1.02, _boise)
	_charpente([-Z * 0.4, Z * 0.4], false)
	_corniche()
	_tapis(Vector3(0, SOL + 0.005, 0.3), Vector2(2.4, 1.7), Color(0.12, 0.2, 0.15), Color(0.66, 0.5, 0.24), Color(0.34, 0.1, 0.07))
	_tableau(Vector3(-1.5, 2.05, -Z + 0.02), Vector3.BACK, 1.1, 0.75, true)
	_tableau(Vector3(0.0, 2.1, -Z + 0.02), Vector3.BACK, 0.8, 0.6)
	_boite(_boise, Vector3(1.1, 0.8, 0.05), _ici(Vector3(1.5, 2.0, -Z + 0.05)))
	for i in 8:
		var p := Vector3(1.1 + 0.27 * (i % 4), 2.22 - 0.36 * (i / 4), -Z + 0.1)
		_tube(_fer, p, p + Vector3(0, 0, 0.05), 0.008, 0.008, 5)
		_tour(_laiton, [Vector2(0.035, -0.008), Vector2(0.045, 0), Vector2(0.035, 0.008), Vector2(0.022, 0), Vector2(0.035, -0.008)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(0, -0.05, 0.04)), 10)
		_boite(_laiton, Vector3(0.012, 0.13, 0.012), _ici(p + Vector3(0, -0.15, 0.04)))
		_boite(_laiton, Vector3(0.04, 0.014, 0.01), _ici(p + Vector3(0.02, -0.2, 0.04)))
	# Le bureau, avec un plan déroulé, un encrier et une maquette de maison.
	var b := Vector3(0, 0, -Z + 1.75)
	_boite(_boise, Vector3(2.1, 0.07, 0.85), _ici(b + Vector3(0, 0.84, 0)))
	_boite(_lambris, Vector3(1.9, 0.72, 0.05), _ici(b + Vector3(0, 0.44, 0.33)))
	for c in [-1.0, 1.0]:
		_boite(_boise, Vector3(0.08, 0.8, 0.7), _ici(b + Vector3(c * 0.96, 0.42, 0)))
	_solide(Vector3(2.1, 0.9, 0.85), b + Vector3(0, 0.45, 0))
	var papier := _unie(Color(0.8, 0.7, 0.5), 0.9, 0.0)
	_boite(papier, Vector3(0.75, 0.006, 0.5), _ici(b + Vector3(-0.35, 0.88, 0.05), Vector3(0, 0.12, 0)))
	_tube(papier, b + Vector3(-0.74, 0.905, -0.2), b + Vector3(-0.67, 0.905, 0.32), 0.025, 0.025)
	_boite(_unie(Color(0.85, 0.8, 0.7), 0.9, 0.0), Vector3(0.26, 0.18, 0.2), _ici(b + Vector3(0.6, 0.97, 0.05)))
	for c in [-1.0, 1.0]:
		_boite(_unie(Color(0.27, 0.11, 0.055), 0.9, 0.0), Vector3(0.19, 0.02, 0.26), _ici(b + Vector3(0.6 + c * 0.07, 1.12, 0.05), Vector3(0, 0, -c * 0.75)))
	_chandelle(b + Vector3(0.25, 0.875, -0.25))
	_disposer([["wooden_bookshelf_worn", -X + 0.32, SOL, -0.9, 90, 0.95], ["seadogs_compass", -0.05, 0.875, b.z + 0.2, 160], ["ArmChair_01", X - 0.6, SOL, 1.2, -110], ["treasure_chest", X - 0.4, SOL, -1.0, -90, 0.8], ["mantel_clock_01", -0.85, 0.875, b.z - 0.15, 0, 0.8], ["ceramic_pot", -X + 0.45, SOL, 1.9, 0, 0.8]])
	for i in 4:
		_rayonnage(Vector3(-X + 0.2, SOL + [0.5, 0.95, 1.4, 1.93][i], -0.4), 90.0, 0.85 - 0.16 * i)
	for c in [-1.0, 1.0]:
		_applique(Vector3(c * (X - 0.02), 1.9, 0.6), Vector3(-c, 0, 0), 0.7)
	_lustre(Vector3(0, H - 0.75, 0.2), 0.42, 6, _laiton, _laiton)
	_lampe(Vector3(0, H - 0.8, 0.2), style["force"], 6.5, true)


## Le magasin : la moitié du fond est une exposition (posée par quartier.gd avec scripts/meubles.gd).
func _magasin_meubles() -> void:
	_plancher(_vieux_plancher())
	_lambrisser(1.02, _boise)
	_charpente([-Z * 0.4, Z * 0.4], false)
	_corniche()
	for c in [-1.0, 1.0]:
		_applique(Vector3(c * (X - 0.02), 1.95, 0.0), Vector3(-c, 0, 0), 0.8)
	_disposer([["GothicCabinet_01", -X + 0.6, SOL, 1.35, 90, 0.95], ["wooden_crate_02", X - 0.45, SOL, 2.3, 10, 0.9], ["wooden_table_02", X - 0.6, SOL, -0.8, 90], ["brass_candleholders", X - 0.6, SOL + 0.8, -0.8, 0, 0.9, 1], ["jug_01", X - 0.55, SOL + 0.8, -0.35, 0]])
	_lustre(Vector3(0, H - 0.8, 0.3), 0.5, 8, _boise, _fer)
	_lampe(Vector3(0, H - 0.85, 0.3), style["force"], 7.5, true)
