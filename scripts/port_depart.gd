extends Node3D
## Le port de l'Île du Départ : quai de pierre, ponton de planches sur pilotis, grue de chargement, cordages, filets
## qui sèchent, marchandises (scans Poly Haven) et barque en réparation chez Maître Calfat. Origine = centre de l'île.
## Les collisions et les lanternes sont posées tout de suite ; ce qui se voit est dessiné juste après la première image.

const Atelier := preload("res://scripts/atelier.gd")
const Nature := preload("res://scripts/nature.gd")
const Navire := preload("res://scripts/navire.gd")
const TEXTURES := "res://assets/polyhaven/textures/"

## Quai : demi-largeur, bord côté sable, bord côté mer, dessus (à peine plus haut que la plage).
const DEMI := 13.0
const Z_TERRE := 50.0
const Z_MER := 61.0
const HAUT := 1.02
## Bout du ponton, qui prolonge le quai.
const Z_BOUT := 71.0
## Bornes d'amarrage au bord du quai (x), et lanternes sur poteau : x, z, sens du bras.
const BORNES := [-10.5, -6.4, -2.6, 2.6, 6.4, 10.5]
const LANTERNES := [Vector3(-2.5, 58.6, -1), Vector3(-12.3, 51.2, 1), Vector3(12.3, 51.2, -1), Vector3(1.62, 70.4, -1), Vector3(12.2, 59.6, -1)]
const GRUE := Vector3(-8.6, HAUT, 58.4)
const CALE := Vector3(18.2, 1.0, 49.6)
const CALE_TOUR := 74.0
## Marchandises : modèle, variante, x, z, hauteur du dessous, tour en degrés, taille.
const MARCHANDISES := [
	# Au pied de la grue
	["wooden_crate_02", 0, -11.4, 56.2, 0.0, 4.0, 1.25], ["wooden_crate_02", 0, -10.7, 56.3, 0.0, -3.0, 1.25], ["wooden_crate_02", 0, -11.1, 56.1, 0.575, 82.0, 1.2],
	["wooden_crate_01", 0, -11.5, 54.7, 0.0, 12.0, 1.35], ["wooden_crate_01", 0, -11.45, 54.7, 0.455, -8.0, 1.25],
	["wooden_barrels_01", 0, -10.1, 54.7, 0.0, 40.0, 1.1], ["wooden_barrels_01", 1, -9.3, 55.2, 0.0, 160.0, 1.1], ["wine_barrel_01", 0, -9.5, 54.2, 0.0, 10.0, 1.1],
	# Près d'Anselme
	["wicker_basket_01", 0, -5.9, 53.5, 0.0, 20.0, 1.9], ["wicker_basket_01", 0, -6.6, 52.9, 0.0, 75.0, 1.8], ["wooden_bucket_01", 0, -4.1, 54.0, 0.0, 0.0, 0.85],
	# De l'autre côté : tonneaux à embarquer
	["wine_barrel_01", 0, 11.6, 55.0, 0.0, 30.0, 1.15], ["wine_barrel_01", 0, 10.7, 55.3, 0.0, 130.0, 1.15], ["wooden_barrels_01", 0, 11.5, 56.0, 0.0, 200.0, 1.1],
	["wooden_crate_01", 0, 9.4, 55.4, 0.0, -14.0, 1.4], ["wooden_bucket_01", 0, 8.6, 54.9, 0.0, 60.0, 0.85],
	["wooden_crate_02", 0, 10.9, 53.0, 0.0, 86.0, 1.25], ["wooden_crate_02", 0, 10.8, 53.75, 0.0, 93.0, 1.25], ["wooden_crate_01", 0, 10.6, 53.3, 0.575, 15.0, 1.3],
	["wooden_crate_02", 0, 4.7, 52.3, 0.0, 30.0, 1.2], ["wicker_basket_01", 0, 4.75, 52.35, 0.55, 48.0, 1.7],
	# Sur le ponton
	["wooden_crate_01", 0, -0.95, 69.6, -0.02, 88.0, 1.1], ["wooden_bucket_01", 0, -1.05, 66.0, -0.02, 30.0, 0.8],
	# Chantier de Maître Calfat
	["wooden_barrels_01", 1, 13.9, 49.4, -0.02, 70.0, 1.05], ["wooden_bucket_01", 0, 14.6, 49.0, -0.02, 10.0, 0.85], ["wooden_barrels_01", 2, 21.8, 47.4, -0.02, 25.0, 1.0],
]

var _a: Atelier
var _hasard := RandomNumberGenerator.new()


func _ready() -> void:
	_hasard.seed = 61
	_bloc(Vector3(0, HAUT - 1.5, (Z_TERRE + Z_MER) / 2.0), Vector3(DEMI * 2.0, 3.0, Z_MER - Z_TERRE), "Quai")
	_bloc(GRUE + Vector3(0, 1.5, 0), Vector3(0.9, 3.0, 0.9))
	_bloc(CALE + Vector3(0, 0.9, 0), Vector3(2.3, 1.8, 6.0), "Bois", CALE_TOUR)
	_bloc(Vector3(-10.2, 1.9, 52.3), Vector3(3.8, 1.8, 0.4))
	for l in LANTERNES:
		_bloc(Vector3(l.x, 2.0, l.y), Vector3(0.2, 2.0, 0.2))
		var lanterne := Node3D.new()
		lanterne.name = "Lanterne"
		lanterne.position = Vector3(l.x + l.z * 0.62, HAUT + 2.35, l.y)
		add_child(lanterne, true)
	for x: float in BORNES:
		_bloc(Vector3(x, HAUT + 0.3, Z_MER - 0.75), Vector3(0.4, 0.6, 0.4))
	# Les sols et la première image du jeu d'abord (voir nature.gd).
	for i in 2:
		await get_tree().process_frame
	_dessiner(_quai, 0.0)
	_dessiner(_ponton, 0.0)
	_dessiner(_amarres, 70.0)
	_dessiner(_grue, 0.0)
	_dessiner(_sechoir, 90.0)
	_dessiner(_chantier, 90.0)
	_dessiner(_poteaux, 0.0)
	_dessiner(_sacs, 75.0)
	_poser_marchandises()


func _bloc(p: Vector3, taille: Vector3, nom := "Bois", tour := 0.0) -> void:
	var corps := StaticBody3D.new()
	corps.name = nom
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	forme.shape.size = taille
	corps.add_child(forme)
	corps.position = p
	corps.rotation_degrees.y = tour
	add_child(corps, true)


## Chaque partie du port est un seul maillage, caché au-delà de `portee` (0 = toujours visible).
func _dessiner(partie: Callable, portee: float) -> void:
	_a = Atelier.new()
	partie.call()
	var vue := MeshInstance3D.new()
	vue.name = String(partie.get_method()).trim_prefix("_").capitalize()
	vue.mesh = _a._fondre()
	vue.visibility_range_end = portee
	add_child(vue, true)


func _pierre(texture: String, teinte: Color, echelle: float, flaques := 0.0, gris := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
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


func _quai() -> void:
	var paves := _pierre("paves", Color(0.72, 0.68, 0.62), 0.42, 1.0)
	var mur := _pierre("pierre", Color(0.66, 0.63, 0.58), 0.4)
	var dalles: Array[ShaderMaterial] = []
	for c in [0.86, 0.74, 0.96]:
		dalles.append(_pierre("roche", Color(1.5, 1.42, 1.28) * c, 0.55, 0.0, 0.85))
	var bas := -2.2
	_a._quad(paves, [Vector3(-DEMI, HAUT, Z_TERRE), Vector3(DEMI, HAUT, Z_TERRE), Vector3(DEMI, HAUT, Z_MER), Vector3(-DEMI, HAUT, Z_MER)], Vector3.UP)
	_a._quad(mur, [Vector3(-DEMI, bas, Z_MER), Vector3(DEMI, bas, Z_MER), Vector3(DEMI, HAUT, Z_MER), Vector3(-DEMI, HAUT, Z_MER)], Vector3.BACK)
	for cote in [-1.0, 1.0]:
		_a._quad(mur, [Vector3(cote * DEMI, bas, Z_TERRE), Vector3(cote * DEMI, bas, Z_MER), Vector3(cote * DEMI, HAUT, Z_MER), Vector3(cote * DEMI, HAUT, Z_TERRE)], Vector3(cote, 0, 0))
	# Grosses dalles de bordure, usées et jamais tout à fait alignées.
	for bord in [[Vector3(-DEMI, 0, Z_MER), Vector3(DEMI, 0, Z_MER), 0.62, 0.34], [Vector3(-DEMI, 0, Z_TERRE), Vector3(-DEMI, 0, Z_MER - 0.5), 0.5, 0.3],
			[Vector3(DEMI, 0, Z_TERRE), Vector3(DEMI, 0, Z_MER - 0.5), 0.5, 0.3], [Vector3(-DEMI, 0, Z_TERRE), Vector3(DEMI, 0, Z_TERRE), 0.42, 0.2]]:
		var de: Vector3 = bord[0]
		var vers: Vector3 = bord[1]
		var sens := (vers - de).normalized()
		var s := 0.0
		while s < de.distance_to(vers) - 0.2:
			var l: float = minf(_hasard.randf_range(0.8, 1.45), de.distance_to(vers) - s)
			var p: Vector3 = de + sens * (s + l / 2.0) + Vector3.UP * (HAUT + 0.025 - bord[3] / 2.0 + _hasard.randf_range(-0.012, 0.012))
			p += sens.cross(Vector3.UP) * _hasard.randf_range(-0.03, 0.03)
			var t := Transform3D(Basis.looking_at(sens) * Basis.from_euler(Vector3(_hasard.randf_range(-0.006, 0.006), _hasard.randf_range(-0.012, 0.012), 0)), p)
			_dalle(dalles[_hasard.randi() % 3], Vector3(bord[2], bord[3], l - 0.025), t)
			s += l
	# Contreforts et échelle de fer, côté mer.
	for x in [-12.6, -8.4, -4.2, 4.2, 8.4, 12.6]:
		_dalle(dalles[1], Vector3(0.7, 2.6, 0.36), Transform3D(Basis.IDENTITY, Vector3(x, -0.62, Z_MER + 0.1)))
	var fer := Atelier._unie(Color(0.16, 0.12, 0.1), 0.75, 0.5)
	for x in [5.45, 5.95]:
		_a._tube(fer, Vector3(x, -1.4, Z_MER + 0.14), Vector3(x, HAUT + 0.1, Z_MER + 0.14), 0.025, 0.025, 6)
	for i in 8:
		_a._tube(fer, Vector3(5.45, -1.2 + 0.29 * i, Z_MER + 0.14), Vector3(5.95, -1.2 + 0.29 * i, Z_MER + 0.14), 0.018, 0.018, 6)
	# Anneaux d'amarrage scellés dans le mur.
	for x in [-10.4, -6.3, 2.9, 7.4, 10.6]:
		_anneau(fer, Vector3(x, 0.52, Z_MER + 0.07), 0.12, 0.018)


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


func _ponton() -> void:
	var teintes := [_bois(1.0), _bois(0.84), _bois(1.16), _bois(0.7)]
	var z := Z_MER + 0.16
	while z < Z_BOUT:
		var l := _hasard.randf_range(0.21, 0.29)
		var t := Transform3D(Basis.from_euler(Vector3(_hasard.randf_range(-0.012, 0.012), _hasard.randf_range(-0.02, 0.02), _hasard.randf_range(-0.006, 0.006))),
			Vector3(_hasard.randf_range(-0.05, 0.05), 0.965, z + l / 2.0))
		_a._boite(teintes[_hasard.randi() % 4], Vector3(_hasard.randf_range(3.05, 3.25), 0.07, l - 0.02), t)
		z += l
	for x in [-1.25, 0.0, 1.25]:
		_a._poutre(teintes[3], Vector3(x, 0.83, Z_MER), Vector3(x, 0.83, Z_BOUT), 0.16, 0.2)
	var mouille := _bois(0.42)
	for i in 5:
		var pz := Z_MER + 1.0 + 2.25 * i
		_a._poutre(teintes[3], Vector3(-1.8, 0.62, pz), Vector3(1.8, 0.62, pz), 0.18, 0.2)
		_a._poutre(mouille, Vector3(-1.6, -1.2, pz + 0.1), Vector3(1.6, 0.5, pz + 0.1), 0.1, 0.12)
		for cote in [-1.0, 1.0]:
			var haut := 1.85 if i % 2 == 0 else 1.25
			var pied := Vector3(cote * 1.78, 0, pz)
			var penche := Vector3(_hasard.randf_range(-0.05, 0.05), 0, _hasard.randf_range(-0.05, 0.05))
			_a._tube(mouille, pied + Vector3.DOWN * 4.0, pied + Vector3.UP * 0.45, 0.17, 0.155, 10)
			_a._tube(teintes[1], pied + Vector3.UP * 0.45, pied + penche + Vector3.UP * haut, 0.155, 0.14, 10)
			_a._tube(teintes[2], pied + penche + Vector3.UP * haut, pied + penche + Vector3.UP * (haut + 0.05), 0.14, 0.07, 10)
			_a._tube(teintes[2], pied + penche + Vector3.UP * (haut + 0.05), pied + penche + Vector3.UP * (haut + 0.052), 0.07, 0.0, 10)
			if i % 2 == 0:
				_enrouler(pied + penche * 0.8 + Vector3.UP * 1.35, 0.15, 4)
	# Cordes d'une tête de pilotis à l'autre.
	for cote in [-1.78, 1.78]:
		for i in 2:
			var c := Z_MER + 1.0 + 4.5 * i
			if cote > 0.0 and i == 0:
				continue  # place libre pour monter à bord
			_a._cordage(Vector3(cote, 1.42, c), Vector3(cote, 1.42, c + 4.5), 0.024, 0.3)


## Tours de cordage autour d'un poteau.
func _enrouler(p: Vector3, r: float, tours: int) -> void:
	var chanvre := Atelier._unie(Color(0.55, 0.42, 0.25), 0.95, 0.0)
	for k in tours:
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			var y := p + Vector3.UP * 0.045 * k
			_a._tube(chanvre, y + Vector3(cos(a), 0, sin(a)) * (r + 0.012), y + Vector3(cos(b), 0, sin(b)) * (r + 0.012), 0.024, 0.024, 5)


func _amarres() -> void:
	var fonte := Atelier._unie(Color(0.09, 0.085, 0.085), 0.55, 0.6)
	var chanvre := Atelier._unie(Color(0.55, 0.42, 0.25), 0.95, 0.0)
	for i in BORNES.size():
		var p := Vector3(BORNES[i], HAUT, Z_MER - 0.75)
		_a._tour(fonte, [Vector2(0.24, 0), Vector2(0.24, 0.05), Vector2(0.15, 0.1), Vector2(0.125, 0.38), Vector2(0.2, 0.46), Vector2(0.205, 0.54), Vector2(0.13, 0.6), Vector2(0, 0.61)], Atelier.new()._ici(p), 14)
		if i % 2 == 0:
			_enrouler(p + Vector3.UP * 0.18, 0.135, 4)
			_a._lover(p + Vector3(0.75, 0.0, -0.45), 0.34)
			_a._tube(chanvre, p + Vector3(0.14, 0.2, 0), p + Vector3(0.5, 0.03, -0.25), 0.024, 0.024, 5)
	# Ancre appuyée au bord du quai.
	var o := Vector3(4.6, HAUT, 57.2)
	var fut := o + Vector3(0.3, 1.45, -0.5)
	_a._tube(fonte, o + Vector3(0, 0.08, 0), fut, 0.06, 0.045, 8)
	_a._poutre(_bois(0.6), fut + Vector3(-0.62, -0.12, -0.32), fut + Vector3(0.62, -0.12, 0.32), 0.12, 0.13)
	_anneau(fonte, fut + Vector3(0.02, 0.24, -0.04), 0.11, 0.02)
	for cote in [-1.0, 1.0]:
		var avant := o + Vector3(0, 0.08, 0)
		for k in range(1, 7):
			var a := k / 6.0 * 1.15
			var ici := o + Vector3(sin(a) * 0.72 * cote, 0.08 + (1.0 - cos(a)) * 0.72, sin(a) * -0.1)
			_a._tube(fonte, avant, ici, 0.06 - 0.005 * k, 0.055 - 0.005 * k, 7)
			avant = ici
		_a._boite(fonte, Vector3(0.05, 0.26, 0.24), Transform3D(Basis.from_euler(Vector3(0, 0, -0.5 * cote)), avant + Vector3(-0.04 * cote, -0.05, 0)))
	_a._lover(Vector3(3.7, HAUT, 57.0), 0.36)
	# Boulets en pile à côté du canon.
	for b in [Vector3(0, 0, 0), Vector3(0.21, 0, 0), Vector3(0.105, 0, 0.18), Vector3(0.105, 0.17, 0.06)]:
		var profil := []
		for k in 7:
			profil.append(Vector2(sin(PI * k / 6.0), -cos(PI * k / 6.0)) * 0.1)
		_a._tour(fonte, profil, Transform3D(Basis.IDENTITY, Vector3(9.0, HAUT + 0.1, 58.2) + b), 10)


func _grue() -> void:
	var clair := _bois(0.95)
	var fonce := _bois(0.68)
	var fer := Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6)
	var g := GRUE
	_dalle(_pierre("roche", Color(1.3, 1.22, 1.1), 0.55, 0.0, 0.85), Vector3(1.5, 0.3, 1.5), Transform3D(Basis.IDENTITY, g + Vector3(0, 0.13, 0)))
	_a._poutre(clair, g + Vector3(0, 0.25, 0), g + Vector3(0, 5.0, 0), 0.34, 0.34)
	for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		_a._poutre(fonce, g + d * 0.68 + Vector3.UP * 0.3, g + d * 0.12 + Vector3.UP * 1.5, 0.15, 0.17)
	# Flèche au-dessus de l'eau, jambe de force et tirant.
	var tete := g + Vector3(0.5, 5.7, 4.2)
	_a._poutre(clair, g + Vector3(-0.12, 4.45, -1.0), tete, 0.22, 0.28)
	_a._poutre(fonce, g + Vector3(0.05, 2.4, 0.15), g + Vector3(0.26, 5.05, 2.1), 0.17, 0.19)
	_a._cordage(g + Vector3(0, 5.0, 0), tete, 0.03)
	for y in [0.62, 2.3, 4.2, 4.85]:
		_a._boite(fer, Vector3(0.38, 0.09, 0.38), Transform3D(Basis.IDENTITY, g + Vector3(0, y, 0)))
	# Treuil à manivelles.
	var axe := g + Vector3(0, 1.15, -0.55)
	_a._tube(fonce, axe + Vector3(-0.5, 0, 0), axe + Vector3(0.5, 0, 0), 0.13, 0.13, 12)
	for cote in [-1.0, 1.0]:
		_a._poutre(clair, axe + Vector3(cote * 0.42, -0.85, 0.05), axe + Vector3(cote * 0.42, 0.25, 0.05), 0.1, 0.2)
		_a._tube(fer, axe + Vector3(cote * 0.5, 0, 0), axe + Vector3(cote * 0.72, 0, 0), 0.025, 0.025, 6)
		_a._tube(fer, axe + Vector3(cote * 0.72, 0, 0), axe + Vector3(cote * 0.72, 0.3 * cote, 0.1), 0.022, 0.022, 6)
		_a._tube(clair, axe + Vector3(cote * 0.72, 0.3 * cote, 0.1), axe + Vector3(cote * 0.98, 0.3 * cote, 0.1), 0.03, 0.03, 6)
	for k in 8:
		_enrouler_x(axe + Vector3(-0.2 + 0.05 * k, 0, 0), 0.135)
	# Poulies, câble et charge dans son filet.
	var poulie := tete + Vector3(0, -0.2, -0.1)
	_a._tube(fonce, poulie + Vector3(-0.07, 0, 0), poulie + Vector3(0.07, 0, 0), 0.16, 0.16, 12)
	_a._cordage(axe + Vector3(0, 0.13, 0), g + Vector3(-0.1, 4.35, -0.6), 0.022)
	_a._cordage(g + Vector3(-0.1, 4.35, -0.6), poulie + Vector3(0, 0.16, 0), 0.022)
	var croc := Vector3(poulie.x, 3.55, poulie.z + 0.15)
	_a._cordage(poulie + Vector3(0, 0, 0.15), croc, 0.022)
	_a._tube(fonce, croc + Vector3(-0.06, 0, 0), croc + Vector3(0.06, 0, 0), 0.12, 0.12, 10)
	_anneau(fer, croc + Vector3(0, -0.1, 0), 0.09, 0.02)
	var charge := croc + Vector3(0, -1.55, 0)
	_poser("wooden_crate_02", 0, charge + Vector3(0, 0.03, 0), 35.0, 1.15)
	_poser("wooden_crate_01", 0, charge + Vector3(0.02, 0.56, 0), 10.0, 1.1)
	for k in 4:
		var a := deg_to_rad(35.0) + TAU * k / 4.0 + PI / 4.0
		var coin := charge + Vector3(cos(a) * 0.5, 0.0, sin(a) * 0.5)
		_a._cordage(croc + Vector3(0, -0.24, 0), coin + Vector3(0, 0.56, 0), 0.016)
		_a._cordage(coin + Vector3(0, 0.56, 0), charge, 0.016)


func _enrouler_x(p: Vector3, r: float) -> void:
	var chanvre := Atelier._unie(Color(0.55, 0.42, 0.25), 0.95, 0.0)
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		_a._tube(chanvre, p + Vector3(0, cos(a), sin(a)) * (r + 0.01), p + Vector3(0, cos(b), sin(b)) * (r + 0.01), 0.024, 0.024, 5)


## Mailles d'un filet de pêche, dessinées une fois (losanges, transparent entre les fils).
static func _mailles() -> StandardMaterial3D:
	var cote := 64
	var image := Image.create(cote, cote, false, Image.FORMAT_RGBA8)
	for y in cote:
		for x in cote:
			var u := float(posmod(x + y, cote)) / cote
			var v := float(posmod(x - y, cote)) / cote
			var d := minf(absf(u - 0.5), absf(v - 0.5)) * cote
			image.set_pixel(x, y, Color(1, 1, 1, clampf(6.5 - d, 0.0, 1.0)))
	image.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(image)
	m.albedo_color = Color(0.33, 0.27, 0.18)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	return m


## Filets et poissons mis à sécher derrière Anselme.
func _sechoir() -> void:
	var clair := _bois(0.9)
	var fil := _mailles()
	var liege := Atelier._unie(Color(0.62, 0.4, 0.22), 0.95, 0.0)
	var x0 := -12.0
	var x1 := -8.4
	var z := 52.3
	for x in [x0, (x0 + x1) / 2.0, x1]:
		_a._tube(clair, Vector3(x - 0.05, 0.9, z - 0.35), Vector3(x + 0.03, 3.05, z + 0.06), 0.055, 0.045, 7)
		_a._tube(clair, Vector3(x + 0.05, 0.9, z + 0.35), Vector3(x - 0.03, 3.05, z - 0.06), 0.055, 0.045, 7)
		_enrouler(Vector3(x, 2.78, z), 0.05, 3)
	_a._tube(clair, Vector3(x0 - 0.3, 2.86, z), Vector3(x1 + 0.3, 2.9, z), 0.05, 0.045, 7)
	# Le filet passe par-dessus la perche et fait des plis.
	var nx := 26
	var ny := 14
	var forme := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx
		var v := float(j) / ny * 2.0 - 1.0
		var tombe := absf(v) * (1.75 if v > 0.0 else 1.1) * (1.0 + 0.12 * sin(u * 9.0))
		var pli := (sin(u * 31.0 + v) * 0.09 + sin(u * 13.0) * 0.07) * absf(v)
		return Vector3(lerpf(x0 + 0.1, x1 - 0.5, u), 2.93 - tombe, z + signf(v) * (0.06 + absf(v) * 0.17) + pli)
	for i in nx:
		for j in ny:
			var p := [forme.call(i, j), forme.call(i + 1, j), forme.call(i + 1, j + 1), forme.call(i, j + 1)]
			var uv := []
			for c in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				uv.append(Vector2(c.x / nx * 24.0, c.y / ny * 19.0))
			_a._quad(fil, p, Vector3(0, 0.2, 1), uv, [], true)
	for i in range(0, nx + 1, 2):
		var p: Vector3 = forme.call(i, ny)
		_a._tour(liege, [Vector2(0, -0.05), Vector2(0.045, -0.04), Vector2(0.05, 0.0), Vector2(0.045, 0.04), Vector2(0, 0.05)], Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2.0)), p), 8)
	# Filet en tas et flotteurs.
	var tas := Vector3(-7.4, HAUT, 51.6)
	for i in 14:
		for j in 6:
			var q := []
			var uv := []
			for c in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var a: float = TAU * c.x / 14.0
				var r: float = 0.62 * (1.0 - c.y / 6.0) * (1.0 + 0.16 * sin(a * 3.0))
				q.append(tas + Vector3(cos(a) * r, 0.02 + 0.3 * sin(c.y / 6.0 * PI / 2.0) * (1.0 + 0.2 * sin(a * 4.0 + c.y)), sin(a) * r))
				uv.append(Vector2(c.x * 2.0, c.y * 1.4))
			_a._quad(fil, q, q[0] - tas + Vector3.UP * 0.3, uv, [], true)
	for k in 5:
		var a := 1.3 * k
		_a._tour(liege, [Vector2(0, -0.07), Vector2(0.06, -0.05), Vector2(0.075, 0.0), Vector2(0.06, 0.05), Vector2(0, 0.07)], Transform3D(Basis.from_euler(Vector3(a, a, 0)), tas + Vector3(cos(a) * 0.5, 0.12, sin(a) * 0.5)), 8)
	# Poissons pendus à une corde.
	_a._cordage(Vector3(x1, 2.35, z), Vector3(-5.9, 2.3, 51.5), 0.012, 0.12)
	_a._tube(clair, Vector3(-5.9, 0.9, 51.5), Vector3(-5.9, 2.5, 51.5), 0.05, 0.045, 7)
	var ecaille := Atelier._unie(Color(0.34, 0.36, 0.36), 0.4, 0.1)
	for k in 8:
		var u := (k + 0.8) / 8.6
		var p := Vector3(x1, 2.35, z).lerp(Vector3(-5.9, 2.3, 51.5), u) + Vector3.DOWN * 0.12 * sin(PI * u)
		var t := Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.6, 0.6), _hasard.randf_range(-0.1, 0.1))).scaled_local(Vector3(0.35, 1, 1) * _hasard.randf_range(0.8, 1.15)), p)
		_a._tour(ecaille, [Vector2(0, -0.36), Vector2(0.045, -0.3), Vector2(0.065, -0.21), Vector2(0.05, -0.1), Vector2(0.018, -0.04), Vector2(0.07, 0.0), Vector2(0, 0.0)], t, 8)


## Barque sur cale, planches et tréteaux de Maître Calfat.
func _chantier() -> void:
	var clair := _bois(1.15)
	var fonce := _bois(0.7)
	var repere := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(CALE_TOUR), 0)), CALE)
	var coque := Navire.construire("barque")
	coque.transform = repere * Transform3D(Basis.from_euler(Vector3(0, 0, 0.05)), Vector3(0, 0.78, 0))
	add_child(coque)
	for z in [-1.6, 0.0, 1.6]:
		_a._poutre(fonce, repere * Vector3(-1.1, 0.12, z), repere * Vector3(1.1, 0.12, z), 0.24, 0.26)
		_a._poutre(fonce, repere * Vector3(-0.25, 0.32, z), repere * Vector3(0.25, 0.32, z), 0.2, 0.2)
		for cote in [-1.0, 1.0]:
			_a._poutre(clair, repere * Vector3(cote * 1.35, 0.0, z + 0.2), repere * Vector3(cote * 0.86, 1.02, z), 0.09, 0.09)
	# Planches neuves en pile sur deux tréteaux.
	var pile := Transform3D(Basis.from_euler(Vector3(0, 0.35, 0)), Vector3(17.0, 1.0, 46.6))
	for x in [-1.0, 1.0]:
		_a._poutre(fonce, pile * Vector3(x, 0.62, -0.4), pile * Vector3(x, 0.62, 0.4), 0.1, 0.1)
		for cz in [-1.0, 1.0]:
			_a._poutre(fonce, pile * Vector3(x - 0.2, 0.0, cz * 0.42), pile * Vector3(x, 0.6, cz * 0.3), 0.07, 0.07)
			_a._poutre(fonce, pile * Vector3(x + 0.2, 0.0, cz * 0.42), pile * Vector3(x, 0.6, cz * 0.3), 0.07, 0.07)
	for e in 3:
		for k in 3 - e:
			var c := Vector3(_hasard.randf_range(-0.12, 0.12), 0.69 + 0.055 * e, -0.26 + 0.26 * k + 0.1 * e)
			_a._boite(clair, Vector3(_hasard.randf_range(2.9, 3.5), 0.05, 0.22), pile * Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.03, 0.03), 0)), c))
	# Copeaux et chutes au sol.
	for k in 26:
		var p := Vector3(16.2 + _hasard.randf_range(-1.6, 1.6), 1.012, 47.0 + _hasard.randf_range(-1.0, 1.0))
		_a._boite(clair, Vector3(_hasard.randf_range(0.04, 0.2), 0.012, 0.04), Transform3D(Basis.from_euler(Vector3(0, _hasard.randf() * TAU, 0)), p))


func _poteaux() -> void:
	var bois := _bois(0.62)
	var fer := Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6)
	var flamme := Atelier._unie(Color(1.0, 0.62, 0.22), 1.0, 0.0, 2.6)
	for l in LANTERNES:
		var p := Vector3(l.x, 0.9, l.y)
		_a._poutre(bois, p, p + Vector3.UP * 2.75, 0.15, 0.15)
		_a._boite(bois, Vector3(0.21, 0.06, 0.21), Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.8))
		var bout := p + Vector3(l.z * 0.62, 2.62, 0)
		_a._tube(fer, p + Vector3(0, 2.62, 0), bout + Vector3(l.z * 0.06, 0, 0), 0.02, 0.016, 6)
		_a._tube(fer, p + Vector3(0, 2.25, 0), p + Vector3(l.z * 0.36, 2.62, 0), 0.014, 0.014, 6)
		_poser("wooden_lantern_01", 0, bout + Vector3(0, -0.72, 0), 45.0, 1.35)
		_a._tour(flamme, [Vector2(0, 0), Vector2(0.028, 0.03), Vector2(0.02, 0.08), Vector2(0, 0.14)], Transform3D(Basis.IDENTITY, bout + Vector3(0, -0.6, 0)), 7)


## Sacs de grain empilés et tonneaux couchés, calés par des coins de bois.
func _sacs() -> void:
	var toiles: Array[StandardMaterial3D] = []
	for c in [Color(0.56, 0.45, 0.3), Color(0.48, 0.38, 0.25), Color(0.62, 0.52, 0.37)]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.97
		m.normal_enabled = true
		m.normal_texture = Atelier.TISSU
		m.normal_scale = 1.5
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 5.0
		toiles.append(m)
	for g in [Vector3(-12.0, HAUT, 57.9), Vector3(8.4, HAUT, 56.4), Vector3(-1.05, 0.995, 68.4)]:
		for s in [Vector3(0, 0, 0), Vector3(0.05, 0, 0.52), Vector3(0.02, 0, -0.5), Vector3(0.02, 0.25, 0.25), Vector3(-0.02, 0.25, -0.27), Vector3(0, 0.49, 0.02)]:
			if g.z > Z_MER and (s.y > 0.3 or s.z < -0.3):
				continue
			var t := Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.25, 0.25), _hasard.randf_range(-0.07, 0.07))), g + s + Vector3.UP * 0.14)
			_sac(toiles[_hasard.randi() % 3], t)
	_bloc(Vector3(-12.0, HAUT + 0.35, 57.9), Vector3(0.9, 0.7, 1.5))
	_bloc(Vector3(8.4, HAUT + 0.35, 56.4), Vector3(0.9, 0.7, 1.5))
	var cale := _bois(0.7)
	for k in 5:
		var p := Vector3(-5.9 + 0.86 * k, HAUT + 0.42, 57.4) if k < 3 else Vector3(-5.47 + 0.86 * (k - 3), HAUT + 1.16, 57.4)
		var m := _poser("wine_barrel_01", 0, p + Vector3(0, 0, -0.48), 0.0, 1.1)
		m.basis = Basis(Vector3.BACK, 0.7 * k) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.1)
	for z in [57.1, 57.7]:
		_a._poutre(cale, Vector3(-6.5, HAUT + 0.03, z), Vector3(-3.6, HAUT + 0.03, z), 0.12, 0.08)
		for x in [-6.4, -3.68]:
			_a._boite(cale, Vector3(0.18, 0.2, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, HAUT + 0.14, z)))
	_bloc(Vector3(-5.04, HAUT + 0.7, 57.4), Vector3(2.7, 1.4, 1.0))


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
	m.position = p
	m.rotation_degrees.y = tour
	m.scale = Vector3.ONE * taille
	m.visibility_range_end = 75.0
	add_child(m, true)
	return m


func _poser_marchandises() -> void:
	for f in MARCHANDISES:
		var p := Vector3(f[2], HAUT + f[4], f[3])
		var m := _poser(f[0], f[1], p, f[5], f[6])
		var boite: AABB = m.mesh.get_aabb()
		if boite.size.y * float(f[6]) > 0.3:
			_bloc(p + Vector3.UP * boite.size.y * f[6] / 2.0, boite.size * float(f[6]), "Bois", f[5])
