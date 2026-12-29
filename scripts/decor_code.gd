extends Node3D
## Base des décors dessinés en code sur l'Île du Départ (port_depart.gd, village_depart.gd) : pierres taillées et cailloux,
## bois, cordages, sacs, lanternes sur poteau, objets scannés de Poly Haven et leurs collisions.

const Atelier := preload("res://scripts/atelier.gd")
const Nature := preload("res://scripts/nature.gd")
const TEXTURES := "res://assets/polyhaven/textures/"

var _a: Atelier
var _hasard := RandomNumberGenerator.new()
## Repère du morceau en cours de dessin (voir _dessiner).
var _ou := Transform3D.IDENTITY


func _bloc(p: Vector3, taille: Vector3, nom := "Bois", tour := 0.0) -> void:
	var corps := StaticBody3D.new()
	corps.name = nom
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	forme.shape.size = taille
	corps.add_child(forme)
	corps.transform = _ou * Transform3D(Basis(Vector3.UP, deg_to_rad(tour)), p)
	add_child(corps, true)


## Chaque partie du port est un seul maillage, caché au-delà de `portee` (0 = toujours visible).
## `ou` = où le poser, si la partie est dessinée ailleurs que chez elle.
func _dessiner(partie: Callable, portee: float, ou := Transform3D.IDENTITY) -> void:
	_a = Atelier.new()
	_ou = ou
	partie.call()
	var vue := MeshInstance3D.new()
	vue.name = String(partie.get_method()).trim_prefix("_").capitalize()
	vue.mesh = _a._fondre()
	vue.visibility_range_end = portee
	vue.transform = ou
	add_child(vue, true)
	_ou = Transform3D.IDENTITY


var _pierres_faites := {}


func _pierre(texture: String, teinte: Color, echelle: float, flaques := 0.0, gris := 0.0) -> ShaderMaterial:
	# Une même pierre n'est fabriquée qu'une fois : tout ce qui la porte est fondu en une seule surface.
	var cle := [texture, teinte, echelle, flaques, gris]
	if _pierres_faites.has(cle):
		return _pierres_faites[cle]
	var m := ShaderMaterial.new()
	_pierres_faites[cle] = m
	m.shader = load("res://scenes/world/quai.gdshader")
	m.set_shader_parameter("couleur", load(TEXTURES + texture + "_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + texture + "_normale.jpg"))
	m.set_shader_parameter("teinte", teinte)
	m.set_shader_parameter("echelle", echelle)
	m.set_shader_parameter("flaques", flaques)
	m.set_shader_parameter("gris", gris)
	return m


func _bois(clair: float) -> Material:
	return Atelier._boiserie(Color(1.5, 1.42, 1.3) * clair)


## Pierre taillée : une boîte aux arêtes du dessus rabattues.
func _dalle(m: Material, taille: Vector3, t: Transform3D) -> void:
	var d := taille / 2.0
	var r := 0.035
	var haut := [Vector3(-d.x + r, d.y, -d.z + r), Vector3(d.x - r, d.y, -d.z + r), Vector3(d.x - r, d.y, d.z - r), Vector3(-d.x + r, d.y, d.z - r)]
	var milieu := [Vector3(-d.x, d.y - r, -d.z), Vector3(d.x, d.y - r, -d.z), Vector3(d.x, d.y - r, d.z), Vector3(-d.x, d.y - r, d.z)]
	_a._quad(m, [t * haut[0], t * haut[1], t * haut[2], t * haut[3]], t.basis.y)
	for i in 4:
		var j := (i + 1) % 4
		var dehors: Vector3 = t.basis * ((milieu[i] + milieu[j]) * Vector3(1, 0, 1)).normalized()
		_a._quad(m, [t * milieu[i], t * milieu[j], t * haut[j], t * haut[i]], dehors + t.basis.y)
		var chute := Vector3.DOWN * (taille.y - r)
		_a._quad(m, [t * (milieu[i] + chute), t * (milieu[j] + chute), t * milieu[j], t * milieu[i]], dehors)


func _anneau(m: Material, c: Vector3, r: float, gros: float) -> void:
	for k in 12:
		var a := TAU * k / 12.0
		var b := TAU * (k + 1) / 12.0
		_a._tube(m, c + Vector3(cos(a), sin(a) - 1.0, 0) * r, c + Vector3(cos(b), sin(b) - 1.0, 0) * r, gros, gros, 5)


## Tours de cordage autour d'un poteau.
func _enrouler(p: Vector3, r: float, tours: int) -> void:
	var chanvre := Atelier._unie(Color(0.55, 0.42, 0.25), 0.95, 0.0)
	for k in tours:
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			var y := p + Vector3.UP * 0.045 * k
			_a._tube(chanvre, y + Vector3(cos(a), 0, sin(a)) * (r + 0.012), y + Vector3(cos(b), 0, sin(b)) * (r + 0.012), 0.024, 0.024, 5)


## Un sac couché, ventru, avec son col noué.
func _sac(m: Material, t: Transform3D) -> void:
	var nu := 14
	var nv := 10
	var point := func(i: int, j: int) -> Vector3:
		var a := TAU * i / nu
		var x := lerpf(-1.0, 1.0, float(j) / nv)
		var r := pow(1.0 - pow(absf(x), 3.4), 0.42) * (1.0 + 0.05 * sin(a * 3.0 + x * 5.0))
		var haut := sin(a) * r * 0.155
		return Vector3(x * 0.4, maxf(haut, -0.12) + 0.012 * sin(x * 9.0 + a * 2.0), cos(a) * r * 0.27)
	for i in nu:
		for j in nv:
			var p := [t * point.call(i, j), t * point.call(i + 1, j), t * point.call(i + 1, j + 1), t * point.call(i, j + 1)]
			var a := TAU * (i + 0.5) / nu
			_a._quad(m, p, t.basis * Vector3((j + 0.5 - nv / 2.0) * 0.12, sin(a), cos(a)), [], [], true)
	_a._tube(m, t * Vector3(0.38, 0, 0), t * Vector3(0.5, 0.03, 0.02), 0.045, 0.075, 8)


func _poser(nom: String, variante: int, p: Vector3, tour: float, taille: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "Marchandise"
	m.mesh = Nature.variantes(nom)[variante]
	m.transform = _ou * Transform3D(Basis(Vector3.UP, deg_to_rad(tour)).scaled(Vector3.ONE * taille), p)
	m.visibility_range_end = 75.0
	add_child(m, true)
	return m


## Trois teintes de pierre taillée.
func _dalles() -> Array[ShaderMaterial]:
	var liste: Array[ShaderMaterial] = []
	for c in [0.86, 0.74, 0.96]:
		liste.append(_pierre("roche", Color(1.5, 1.42, 1.28) * c, 0.55, 0.0, 0.85))
	return liste


## Trois toiles à sac.
func _toiles() -> Array[StandardMaterial3D]:
	var liste: Array[StandardMaterial3D] = []
	for c in [Color(0.56, 0.45, 0.3), Color(0.48, 0.38, 0.25), Color(0.62, 0.52, 0.37)]:
		liste.append(_toile(c))
	return liste


func _toile(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.97
	m.normal_enabled = true
	m.normal_texture = Atelier.TISSU
	m.normal_scale = 1.5
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 5.0
	return m


## Lanternes sur poteau : x, z, sens du bras. À appeler dans _ready (cycle_jour.gd cherche les « Lanterne » au départ).
func _accrocher(lanternes: Array, sol: float) -> void:
	for l: Vector3 in lanternes:
		_bloc(Vector3(l.x, sol + 1.0, l.y), Vector3(0.2, 2.0, 0.2))
		var lanterne := Node3D.new()
		lanterne.name = "Lanterne"
		lanterne.position = Vector3(l.x + l.z * 0.62, sol + 2.35, l.y)
		add_child(lanterne, true)


func _poteau(l: Vector3, sol := 0.9) -> void:
	var bois := _bois(0.62)
	var fer := Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6)
	var flamme := Atelier._unie(Color(1.0, 0.62, 0.22), 1.0, 0.0, 2.6)
	var p := Vector3(l.x, sol, l.y)
	_a._poutre(bois, p, p + Vector3.UP * 2.75, 0.15, 0.15)
	_a._boite(bois, Vector3(0.21, 0.06, 0.21), Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.8))
	var bout := p + Vector3(l.z * 0.62, 2.62, 0)
	_a._tube(fer, p + Vector3(0, 2.62, 0), bout + Vector3(l.z * 0.06, 0, 0), 0.02, 0.016, 6)
	_a._tube(fer, p + Vector3(0, 2.25, 0), p + Vector3(l.z * 0.36, 2.62, 0), 0.014, 0.014, 6)
	_poser("wooden_lantern_01", 0, bout + Vector3(0, -0.72, 0), 45.0, 1.35)
	_a._tour(flamme, [Vector2(0, 0), Vector2(0.028, 0.03), Vector2(0.02, 0.08), Vector2(0, 0.14)], Transform3D(Basis.IDENTITY, bout + Vector3(0, -0.6, 0)), 7)


## Marchandises : [modèle, variante, x, z, hauteur au-dessus de `sol`, tour en degrés, taille], solides si elles dépassent 30 cm.
func _garnir(liste: Array, sol: float) -> void:
	for f in liste:
		var p := Vector3(f[2], sol + f[4], f[3])
		var m := _poser(f[0], f[1], p, f[5], f[6])
		var boite: AABB = m.mesh.get_aabb()
		if boite.size.y * float(f[6]) > 0.3:
			_bloc(p + Vector3.UP * boite.size.y * f[6] / 2.0, boite.size * float(f[6]), "Bois", f[5])


func _enrouler_x(p: Vector3, r: float) -> void:
	var chanvre := Atelier._unie(Color(0.55, 0.42, 0.25), 0.95, 0.0)
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		_a._tube(chanvre, p + Vector3(0, cos(a), sin(a)) * (r + 0.01), p + Vector3(0, cos(b), sin(b)) * (r + 0.01), 0.024, 0.024, 5)
