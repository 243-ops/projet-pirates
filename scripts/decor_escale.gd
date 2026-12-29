extends "res://scripts/village_depart.gd"
## Décor de l'Escale des Mille Quais, dessiné en code sur le plancher posé par ile_thematique.gd (`_pilotis`) : pieux et garde-corps,
## ponts, fût du phare, port (grue, bornes, passerelles), canal (barques, échelles), marché, chantier naval, terrasse, maisons
## garnies, marchandises. Repère : centre de l'île, dessus du plancher à y = 0 (l'eau est à y = -1,45).

const Armes := preload("res://scripts/armes.gd")
const EAU := -1.45
## Lanternes sur poteau : x, z, sens du bras (repère de l'île).
const FANAUX := [Vector3(-3.6, -18.6, 1), Vector3(18.8, 0.6, -1), Vector3(3.4, 18.7, -1), Vector3(-18.7, -0.7, 1), Vector3(-6.6, -34.2, 1), Vector3(1.2, 32.6, 1),
	Vector3(-28.6, 13.6, 1), Vector3(-26.2, -5.6, -1), Vector3(7.6, 5.4, -1), Vector3(-6.9, -6.2, 1)]
## Barques du canal : angle (degrés), rayon, modèle, sens.
const BARQUES := [[15.0, 13.75, "canot", 1], [60.0, 16.2, "barque", -1], [105.0, 13.75, "canot", -1], [150.0, 16.25, "canot", 1], [195.0, 13.8, "barque", 1], [240.0, 16.2, "canot", -1], [285.0, 13.75, "barque", 1], [330.0, 16.25, "canot", 1]]
const MATS_FETE := [17.0, 60.0, 107.0, 150.0, 197.0, 240.0, 287.0, 330.0]
const PAVILLONS := [Color(0.36, 0.07, 0.05), Color(0.06, 0.17, 0.24), Color(0.5, 0.34, 0.08), Color(0.09, 0.2, 0.12)]

## Port, vu du fond du bassin (x en travers, -z vers la mer).
const AU_PORT := [
	["wooden_crate_02", 0, 5.2, 1.7, 0.0, 6.0, 1.25], ["wooden_crate_02", 0, 6.1, 1.6, 0.0, -4.0, 1.25], ["wooden_crate_02", 0, 5.6, 1.7, 0.575, 80.0, 1.2],
	["wooden_crate_01", 0, 5.5, 2.9, 0.0, 14.0, 1.35], ["wine_barrel_01", 0, 7.0, 2.4, 0.0, 30.0, 1.1], ["wine_barrel_01", 0, 7.2, 3.3, 0.0, 95.0, 1.1],
	["wooden_barrels_01", 0, -7.2, 2.6, 0.0, 40.0, 1.1], ["wooden_barrels_01", 1, -6.4, 3.0, 0.0, 140.0, 1.1], ["wicker_basket_01", 0, 3.0, 1.3, 0.0, 30.0, 1.8],
	["wooden_bucket_01", 0, -2.6, 0.8, 0.0, 0.0, 0.9], ["wooden_crate_01", 0, -9.2, -4.6, 0.0, 95.0, 1.35], ["wooden_crate_01", 0, -9.2, -4.65, 0.455, 80.0, 1.2],
	["wooden_barrels_01", 2, 9.1, -4.2, 0.0, 10.0, 1.05], ["wicker_basket_02", 0, 9.0, -5.4, 0.0, 60.0, 1.5],
]
## Marché et chantier : x, z dans le repère du lieu (voir lieux.gd).
const AU_MARCHE := [
	["wicker_basket_02", 0, -5.5, 1.1, 0.0, 20.0, 1.5], ["wooden_crate_01", 0, -5.7, -0.6, 0.0, 70.0, 1.2], ["wooden_barrels_01", 0, 5.9, 0.3, 0.0, 15.0, 1.05], ["bench_vice_01", 0, 2.75, 0.45, 0.93, 160.0, 1.0],
	["wooden_crate_02", 0, 5.6, -1.9, 0.0, 50.0, 1.1], ["ceramic_pot", 0, 1.6, -5.2, 0.0, 0.0, 1.2], ["ceramic_pot", 0, -1.6, -5.2, 0.0, 90.0, 1.1], ["treasure_chest", 0, -1.3, -4.6, 0.0, 200.0, 0.5],
]
const AU_CHANTIER := [
	["wooden_barrels_01", 1, 3.0, -1.0, 0.0, 70.0, 1.05], ["wooden_bucket_01", 0, 2.5, -0.1, 0.0, 10.0, 0.9], ["sledgehammer_01", 0, 0.4, 0.6, 0.02, 30.0, 1.0], ["wooden_crate_01", 0, -4.6, -3.4, 0.0, 25.0, 1.2],
]

## Donnés par ile_thematique.gd, en repère de l'île.
var bords := []      # [a, b, garde-corps]
var ponts := []      # [début, fin, flèche]
var descentes := []  # [haut, bas]
var maisons := []    # [transform, largeur, étage]
var tas := []        # Vector2
var port: Transform3D
var marche: Transform3D
var chantier: Transform3D


func _ready() -> void:
	_hasard.seed = 270
	_a = Atelier.new()
	_accrocher(FANAUX, 0.0)
	_garnir_a(port, AU_PORT)
	_garnir_a(marche, AU_MARCHE)
	_garnir_a(chantier, AU_CHANTIER)
	_collisions()
	for k in tas.size():
		_garnir_a(Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU), Vector3(tas[k].x, 0, tas[k].y)), _lot(k))
	for m: Array in maisons:
		_garnir_a(m[0], _devant(m))
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	_dessiner(_pieux, 0.0)
	_dessiner(_les_ponts, 0.0)
	_dessiner(_phare, 0.0)
	_dessiner(_fanaux, 0.0)
	_dessiner(_quai_du_port, 110.0)
	_dessiner(_grue, 0.0, port * Transform3D(Basis.IDENTITY, Vector3(-4.9, 0, 1.3)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO).translated_local(-GRUE))
	_dessiner(_sechoir, 90.0, port * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(9.3, 0, -8.6)).translated_local(Vector3(10.2, -0.9, -52.3)))
	_dessiner(_canal, 110.0)
	_dessiner(_marche, 80.0)
	_dessiner(_chantier, 90.0, chantier * Transform3D(Basis(Vector3.UP, -0.75), Vector3(-1.2, 0, -2.6)).translated_local(-CALE))
	_dessiner(_autour_du_chantier, 80.0)
	_dessiner(_place_du_phare, 80.0)
	_dessiner(_facades, 80.0)
	_dessiner(_ballots, 70.0)
	_flotter()
	_pavoiser()
	for maille: Mesh in _semis:
		Nature.semer(self, maille, _semis[maille], 60.0, false)
	_semis.clear()


func _garnir_a(repere: Transform3D, liste: Array) -> void:
	_ou = repere
	_garnir(liste, 0.0)
	_ou = Transform3D.IDENTITY


func _bloc_a(repere: Transform3D, p: Vector3, taille: Vector3, nom := "Bois", tour := 0.0) -> void:
	_ou = repere
	_bloc(p, taille, nom, tour)
	_ou = Transform3D.IDENTITY


## Point du plancher : angle en degrés (repère de l'île), rayon ; +Z regarde le phare.
func _cercle(angle: float, r: float) -> Transform3D:
	var a := deg_to_rad(angle)
	return Transform3D(Basis(Vector3.UP, atan2(-cos(a), -sin(a))), Vector3(cos(a), 0, sin(a)) * r)


func _collisions() -> void:
	_bloc_a(port, Vector3(-4.9, 1.5, 1.3), Vector3(0.9, 3.0, 0.9))
	_bloc_a(port, Vector3(9.3, 0.9, -8.6), Vector3(0.4, 1.8, 3.8))
	for p: Vector3 in _bornes():
		_bloc_a(port, p + Vector3.UP * 0.3, Vector3(0.4, 0.6, 0.4))
	_bloc_a(port, Vector3(6.55, 0.1, -7.2), Vector3(2.6, 0.1, 0.8), "Passerelle")
	_bloc_a(port, Vector3(-6.5, 0.1, -8.4), Vector3(2.6, 0.1, 0.8), "Passerelle")
	for s in [-1.0, 1.0]:
		_bloc_a(marche, Vector3(s * 3.6, 0.45, 0), Vector3(2.7, 0.9, 1.0), "Etal", -s * 20.0)
	_bloc_a(marche, Vector3(0, 0.45, -3.1), Vector3(1.9, 0.9, 0.7), "Etal")
	_bloc_a(marche, Vector3(5.5, 0.4, 1.7), Vector3(0.9, 0.8, 0.7), "Meule")
	_bloc_a(chantier, Vector3(-1.2, 0.9, -2.6), Vector3(2.3, 1.8, 6.0), "Bois", CALE_TOUR - rad_to_deg(0.75))
	_bloc_a(chantier, Vector3(4.6, 0.7, -2.0), Vector3(1.3, 1.4, 0.7), "Ancre")
	for b: Array in BARQUES:
		var t := _barque(b)
		_bloc_a(t, Vector3(0, 0.2, 0), Vector3(1.6, 0.8, 4.0 if b[2] == "canot" else 5.2), "Barque")
	for a in [20.0, 197.0, 325.0]:
		_bloc_a(_cercle(a, 6.1), Vector3(0, 0.25, 0), Vector3(1.7, 0.5, 0.45), "Banc")
	for q: Vector2 in TABLES:
		_bloc_a(_cercle(q.x, q.y), Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 1.0), "Table")
	_bloc_a(_cercle(30.0, 9.6), Vector3(0, 0.5, 0), Vector3(2.5, 1.0, 0.95), "Etal")
	_bloc_a(_cercle(212.0, 9.4), Vector3(0, 0.55, 0), Vector3(1.3, 1.1, 2.1), "Charrette")
	_bloc_a(_cercle(306.0, 9.3), Vector3(0, 0.42, 0), Vector3(1.5, 0.85, 0.8), "Table")


# --- Plancher : pieux, bordures, ponts --------------------------------------------------------------

func _pieux() -> void:
	var tete := [_bois(0.82), _bois(0.66), _bois(0.95)]
	var mouille := _bois(0.3)
	var lisse := _bois(1.05)
	var limon := _bois(0.55)
	var faits := {}
	for b: Array in bords:
		var p := Vector3(b[0].x, 0, b[0].y)
		var q := Vector3(b[1].x, 0, b[1].y)
		_a._poutre(limon, p + Vector3.UP * 0.03, q + Vector3.UP * 0.03, 0.34, 0.2)
		_a._poutre(limon, p + Vector3.DOWN * 0.75, q + Vector3.DOWN * 0.75, 0.3, 0.16)
		if b[2]:
			_a._poutre(lisse, p + Vector3.UP * 1.0, q + Vector3.UP * 1.0, 0.17, 0.08)
			_a._tube(tete[1], p + Vector3.UP * 0.55, q + Vector3.UP * 0.55, 0.045, 0.04, 6)
		for c: Vector3 in [p, q]:
			var cle := Vector2i((Vector2(c.x, c.z) * 4.0).round())
			if faits.has(cle):
				faits[cle] = faits[cle] or b[2]
				continue
			faits[cle] = b[2]
	for cle: Vector2i in faits:
		var c := Vector3(cle.x / 4.0, 0, cle.y / 4.0)
		var bois: Material = tete[_hasard.randi() % 3]
		var haut: float = 1.12 if faits[cle] else _hasard.randf_range(0.28, 0.5)
		var r := _hasard.randf_range(0.17, 0.2)
		_a._tube(mouille, c + Vector3.DOWN * 3.6, c + Vector3.DOWN * 0.85, r * 1.1, r * 1.04, 9)
		_a._tube(bois, c + Vector3.DOWN * 0.85, c + Vector3.UP * haut, r * 1.04, r * 0.92, 9)
		_a._tube(bois, c + Vector3.UP * haut, c + Vector3.UP * (haut + 0.06), r * 0.92, r * 0.5, 9)
		_a._tube(bois, c + Vector3.UP * (haut + 0.06), c + Vector3.UP * (haut + 0.062), r * 0.5, 0.0, 9)
		if not faits[cle] and _hasard.randf() < 0.3:
			_enrouler(c + Vector3.UP * 0.12, r, 3)


func _les_ponts() -> void:
	var teintes := [_bois(0.9), _bois(0.74), _bois(1.08), _bois(0.62)]
	var fonce := _bois(0.5)
	for b: Array in ponts:
		var a: Vector3 = b[0]
		var z: Vector3 = b[1]
		var cote := (z - a).cross(Vector3.UP).normalized() * 1.7
		var arc := func(t: float) -> Vector3: return a.lerp(z, t) + Vector3.UP * sin(t * PI) * float(b[2])
		var n := 26
		for i in n:
			var p: Vector3 = arc.call((i + 0.5) / n)
			var pente: Vector3 = arc.call((i + 1.0) / n) - arc.call(float(i) / n)
			var t := Transform3D(Basis.looking_at(pente), p + Vector3.UP * 0.02) * _a._ici(Vector3(_hasard.randf_range(-0.05, 0.05), 0, 0), Vector3(0, _hasard.randf_range(-0.015, 0.015), 0))
			_a._boite(teintes[_hasard.randi() % 4], Vector3(_hasard.randf_range(3.4, 3.6), 0.075, pente.length() - 0.02), t)
		for s in [-1.0, 1.0]:
			var c: Vector3 = cote * s
			for i in 12:
				var p1: Vector3 = arc.call(i / 12.0) + c * 0.9
				var p2: Vector3 = arc.call((i + 1) / 12.0) + c * 0.9
				_a._poutre(fonce, p1 + Vector3.DOWN * 0.2, p2 + Vector3.DOWN * 0.2, 0.22, 0.34)
			for i in 6:
				var p1: Vector3 = arc.call(i / 6.0) + c
				var p2: Vector3 = arc.call((i + 1) / 6.0) + c
				_a._poutre(teintes[2], p1 + Vector3.UP * 0.98, p2 + Vector3.UP * 0.98, 0.17, 0.09)
				_a._tube(teintes[1], p1 + Vector3.UP * 0.52, p2 + Vector3.UP * 0.52, 0.04, 0.04, 6)
				if i > 0:
					_a._poutre(teintes[3], p1 + Vector3.DOWN * 0.3, p1 + Vector3.UP * 0.94, 0.13, 0.13)
			# Jambes de force, du pied de la rive au tablier.
			_a._poutre(fonce, a + c * 0.9 + Vector3.DOWN * 1.7, arc.call(0.3) + c * 0.9 + Vector3.DOWN * 0.3, 0.2, 0.22)
			_a._poutre(fonce, z + c * 0.9 + Vector3.DOWN * 1.7, arc.call(0.7) + c * 0.9 + Vector3.DOWN * 0.3, 0.2, 0.22)
			for bout: Vector3 in [a, z]:
				_a._poutre(teintes[3], bout + c + Vector3.DOWN * 0.3, bout + c + Vector3.UP * 1.22, 0.2, 0.2)
				_a._boite(teintes[1], Vector3(0.27, 0.07, 0.27), _a._ici(bout + c + Vector3.UP * 1.25))
	for d: Array in descentes:
		var a: Vector3 = d[0]
		var z: Vector3 = d[1]
		var cote := (z - a).cross(Vector3.UP).normalized()
		var n := 15
		for i in n:
			var p := a.lerp(z, (i + 0.5) / n)
			var bois: Material = fonce if p.y < -1.0 else teintes[_hasard.randi() % 4]
			_a._boite(bois, Vector3(2.0 + _hasard.randf_range(-0.05, 0.08), 0.07, a.distance_to(z) / n - 0.02), Transform3D(Basis.looking_at(z - a), p + Vector3.UP * 0.02))
			if i % 2 == 0:
				_a._poutre(teintes[3], p - cote * 0.95 + Vector3.UP * 0.07, p + cote * 0.95 + Vector3.UP * 0.07, 0.05, 0.04)
		for s in [-1.0, 1.0]:
			_a._poutre(fonce, a + cote * s + Vector3.DOWN * 0.14, z + cote * s + Vector3.DOWN * 0.14, 0.14, 0.24)


func _fanaux() -> void:
	for l: Vector3 in FANAUX:
		_poteau(l, 0.0)


# --- Phare ---------------------------------------------------------------------------------------------

## Fût de pierre chaulée, soubassement en pierres taillées, cordons, corbeaux de la galerie, porte et fenêtres.
func _phare() -> void:
	var k := 27.0 / 24.0
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/phare.gdshader")
	m.set_shader_parameter("couleur", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + "roche_normale.jpg"))
	m.set_shader_parameter("bruit", load("res://assets/textures/ecume.png"))
	var profil: Array[Vector2] = [Vector2(4.1, 0.0), Vector2(3.95, 0.9), Vector2(3.72, 3.1)]
	for i in 11:
		var y := 3.1 + 14.5 * i / 10.0
		profil.append(Vector2(_rayon_phare(y), y))
	const COTES := 40
	for i in profil.size() - 1:
		for j in COTES:
			var u := TAU * j / COTES
			var v := TAU * (j + 1) / COTES
			var p1 := profil[i] * k
			var p2 := profil[i + 1] * k
			var o1 := Vector3(cos(u), 0, sin(u))
			var o2 := Vector3(cos(v), 0, sin(v))
			_a._quad(m, [o1 * p1.x + Vector3.UP * p1.y, o2 * p1.x + Vector3.UP * p1.y, o2 * p2.x + Vector3.UP * p2.y, o1 * p2.x + Vector3.UP * p2.y], o1 + o2,
				[Vector2(u * 3.8, p1.y), Vector2(v * 3.8, p1.y), Vector2(v * 3.8, p2.y), Vector2(u * 3.8, p2.y)], [], true)
	var dalles := _dalles()
	_couronne(dalles, Vector3(0, 0.34, 0), 4.55, 0.75, 0.36, 30)
	_couronne(dalles, Vector3(0, 0.6, 0), 4.3, 0.6, 0.3, 26)
	_couronne(dalles, Vector3(0, 3.62, 0), 4.12, 0.34, 0.24, 26)
	_couronne(dalles, Vector3(0, 17.3, 0), 2.62, 0.32, 0.22, 18)
	for i in 18:
		var a := TAU * i / 18.0
		var t := Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO)
		_dalle(dalles[i % 3], Vector3(0.75, 0.26, 0.26), t * _a._ici(Vector3(2.75, 20.0, 0)))
		_dalle(dalles[(i + 1) % 3], Vector3(0.5, 0.24, 0.24), t * _a._ici(Vector3(2.62, 19.75, 0)))
	# Porte cintrée, perron, lanterne au-dessus.
	var devant := Transform3D(Basis.IDENTITY, Vector3(0, 0, 4.5))
	_dalle(dalles[0], Vector3(2.4, 0.2, 0.9), devant * _a._ici(Vector3(0, 0.1, 0.45)))
	_dalle(dalles[2], Vector3(1.9, 0.2, 0.6), devant * _a._ici(Vector3(0, 0.3, 0.2)))
	_dalle(dalles[1], Vector3(2.3, 2.9, 0.5), devant * _a._ici(Vector3(0, 1.45, -0.22)))
	for s in [-1.0, 1.0]:
		for e in 4:
			_dalle(dalles[(e + int(s)) % 3], Vector3(0.36 + 0.08 * (e % 2), 0.46, 0.34), devant * _a._ici(Vector3(s * (0.78 + 0.03 * (e % 2)), 0.63 + 0.47 * e, 0.06)))
	for e in 7:
		var a := PI * (e + 0.5) / 7.0
		_dalle(dalles[e % 3], Vector3(0.36 if e != 3 else 0.46, 0.36, 0.36), devant * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * 0.78, 2.3 + sin(a) * 0.78, 0.07)))
	var chene := _bois(0.5)
	var fer := Atelier._unie(Color(0.09, 0.08, 0.075), 0.6, 0.6)
	for e in 6:
		var x := -0.52 + 0.208 * e
		var haut := 1.92 + sqrt(maxf(0.0, 0.62 * 0.62 - x * x))
		_a._boite(chene, Vector3(0.196, haut, 0.06), devant * _a._ici(Vector3(x, 0.38 + haut / 2.0, 0.06)))
	for y in [0.95, 1.95]:
		_a._boite(fer, Vector3(1.1, 0.07, 0.02), devant * _a._ici(Vector3(0, y, 0.1)))
	_anneau(fer, devant * Vector3(0.36, 1.52, 0.12), 0.08, 0.013)
	_poser("wooden_lantern_01", 0, devant * Vector3(1.35, 1.95, 0.32), 20.0, 1.2)
	_a._tube(fer, devant * Vector3(1.35, 2.62, -0.2), devant * Vector3(1.35, 2.62, 0.36), 0.018, 0.018, 6)
	# Fenêtres étroites, encadrées de pierre.
	var verre := Atelier._unie(Color(0.42, 0.27, 0.12), 0.25, 0.0, 0.5)
	for i in 6:
		var y := 5.0 + i * 2.35
		var a := i * 1.75 + 0.4
		var r := _rayon_phare(y) * k
		var t := Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * r, y * k, cos(a) * r))
		_a._boite(verre, Vector3(0.6, 1.1, 0.1), t)
		for s in [-1.0, 1.0]:
			_dalle(dalles[i % 3], Vector3(0.2, 1.25, 0.34), t * _a._ici(Vector3(s * 0.38, 0, 0.02)))
			_a._boite(chene, Vector3(0.3, 1.08, 0.04), t * _a._ici(Vector3(s * 0.62, 0, 0.12), Vector3(0, s * 0.35, 0)))
		_dalle(dalles[(i + 1) % 3], Vector3(1.15, 0.24, 0.38), t * _a._ici(Vector3(0, 0.68, 0.03)))
		_dalle(dalles[(i + 2) % 3], Vector3(1.2, 0.16, 0.5), t * _a._ici(Vector3(0, -0.66, 0.08)))
		_a._boite(chene, Vector3(0.05, 1.1, 0.06), t * _a._ici(Vector3(0, 0, 0.06)))
		for h in [-0.2, 0.2]:
			_a._boite(chene, Vector3(0.6, 0.04, 0.06), t * _a._ici(Vector3(0, h, 0.06)))


func _rayon_phare(y: float) -> float:
	return lerpf(3.55, 2.12, pow(clampf((y - 3.0) / 14.6, 0.0, 1.0), 0.8))


# --- Port ----------------------------------------------------------------------------------------------

func _bornes() -> Array:
	return [Vector3(-5.6, 0, 0.75), Vector3(0, 0, 0.75), Vector3(5.6, 0, 0.75), Vector3(-8.2, 0, -2.6), Vector3(-8.2, 0, -10.2), Vector3(8.2, 0, -2.6), Vector3(8.2, 0, -10.2)]


func _quai_du_port() -> void:
	var t := port
	var rang := 0
	for p: Vector3 in _bornes():
		_borne(t * p, rang % 2 == 0)
		rang += 1
	# Amarres des deux navires.
	for l: Array in [[Vector3(-5.6, 0.4, 0.75), Vector3(-4.6, 0.55, -3.6)], [Vector3(0, 0.4, 0.75), Vector3(-2.6, 0.55, -3.6)], [Vector3(0, 0.4, 0.75), Vector3(2.4, 0.7, -2.2)], [Vector3(5.6, 0.4, 0.75), Vector3(4.6, 0.7, -2.2)],
			[Vector3(-8.2, 0.4, -10.2), Vector3(-4.6, 0.5, -12.0)], [Vector3(8.2, 0.4, -10.2), Vector3(4.8, 0.7, -12.2)]]:
		_a._cordage(t * l[0], t * l[1], 0.035, 0.45)
	# Passerelles.
	var planche := [_bois(1.05), _bois(0.85)]
	for l: Array in [[Vector3(7.9, 0.06, -7.2), Vector3(5.2, 0.22, -7.2)], [Vector3(-7.9, 0.06, -8.4), Vector3(-5.1, 0.2, -8.4)]]:
		for e in 3:
			var d := Vector3(0, 0, (e - 1) * 0.25)
			_a._poutre(planche[e % 2], t * (l[0] + d), t * (l[1] + d), 0.235, 0.05)
		for e in 6:
			var c: Vector3 = l[0].lerp(l[1], (e + 0.5) / 6.0) + Vector3.UP * 0.045
			_a._poutre(planche[1], t * (c + Vector3(0, 0, -0.36)), t * (c + Vector3(0, 0, 0.36)), 0.045, 0.035)
	_ancre(t * Vector3(2.3, 0, 1.5))
	_a._lover(t * Vector3(1.1, 0, 1.9), 0.4)
	_a._lover(t * Vector3(-8.7, 0, -6.6), 0.36)
	# Sacs empilés prêts à embarquer.
	_pile_de_sacs(t * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-8.0, 0, 1.6)))
	_pile_de_sacs(t * Transform3D(Basis(Vector3.UP, 1.5), Vector3(8.9, 0, -0.2)))
	# Planche des arrivées : ardoises et papiers.
	var p := t * Transform3D(Basis(Vector3.UP, 0.0), Vector3(3.6, 0, 5.4))
	for s in [-1.0, 1.0]:
		_a._poutre(_bois(0.6), p * Vector3(s * 0.85, 0, 0), p * Vector3(s * 0.85, 2.3, 0), 0.12, 0.12)
	for e in 5:
		_a._boite(_bois(0.75 + 0.08 * (e % 3)), Vector3(1.75, 0.235, 0.04), p * _a._ici(Vector3(0, 0.95 + 0.245 * e, 0)))
	_a._boite(_bois(0.55), Vector3(2.2, 0.05, 0.5), p * _a._ici(Vector3(0, 2.35, 0.05), Vector3(0.35, 0, 0)))
	var papier := Atelier._unie(Color(0.62, 0.54, 0.38), 0.95, 0.0)
	var encre := Atelier._unie(Color(0.08, 0.06, 0.05), 0.95, 0.0)
	for e in 7:
		var q := p * _a._ici(Vector3(-0.62 + 0.4 * (e % 4) + 0.1 * (e / 4), 1.1 + 0.52 * (e / 4) + _hasard.randf_range(-0.06, 0.06), 0.028), Vector3(0, 0, _hasard.randf_range(-0.12, 0.12)))
		_a._boite(papier, Vector3(0.27, 0.37, 0.006), q)
		for l in 5:
			_a._boite(encre, Vector3(0.19 - 0.03 * (l % 3), 0.012, 0.002), q * _a._ici(Vector3(0, 0.12 - 0.055 * l, 0.004)))
	_solide(p.translated_local(Vector3(0, 1.0, 0)), Vector3(1.9, 2.0, 0.2))


func _pile_de_sacs(t: Transform3D) -> void:
	var toiles := _toiles()
	for s in [Vector3(0, 0, 0), Vector3(0.05, 0, 0.52), Vector3(0.02, 0, -0.5), Vector3(0.02, 0.25, 0.25), Vector3(-0.02, 0.25, -0.27), Vector3(0, 0.49, 0.02)]:
		_sac(toiles[_hasard.randi() % 3], t * _a._ici(s + Vector3.UP * 0.14, Vector3(0, _hasard.randf_range(-0.25, 0.25), _hasard.randf_range(-0.07, 0.07))))
	_solide(t.translated_local(Vector3(0, 0.35, 0)), Vector3(0.9, 0.7, 1.5))


# --- Canal ---------------------------------------------------------------------------------------------

func _barque(b: Array) -> Transform3D:
	var t := _cercle(b[0], b[1])
	return Transform3D(t.basis * Basis(Vector3.UP, PI / 2.0 * b[3]), t.origin + Vector3(0, EAU, 0))


## Les barques du canal et leur léger balancement.
func _flotter() -> void:
	for b: Array in BARQUES:
		var n := Navire.construire(b[2])
		n.transform = _barque(b)
		add_child(n)
		var repos := n.rotation
		var duree := _hasard.randf_range(2.6, 3.8)
		var va := n.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		va.tween_property(n, "rotation:z", repos.z + 0.035, duree)
		va.tween_property(n, "rotation:z", repos.z - 0.035, duree)


func _canal() -> void:
	for b: Array in BARQUES:
		# Amarrée à la rive la plus proche, par l'avant et par l'arrière.
		var dedans: bool = b[1] < 15.0
		var rive := 12.5 if dedans else 17.5
		for s in [-1.0, 1.0]:
			var de := _cercle(b[0] + s * (7.0 if dedans else 5.5), b[1]).origin + Vector3(0, EAU + 0.62, 0)
			var a := _cercle(b[0] + s * (13.0 if dedans else 9.5), rive).origin + Vector3.UP * 0.05
			_a._cordage(a, de, 0.022, 0.28)
	# Échelles pour remonter sur le quai.
	var bois := _bois(0.62)
	for a in [38.0, 128.0, 218.0, 308.0]:
		var t := _cercle(a, 12.62)
		t.basis = t.basis * Basis(Vector3.UP, PI)
		for s in [-1.0, 1.0]:
			_a._tube(bois, t * Vector3(s * 0.26, -2.3, 0.12), t * Vector3(s * 0.26, 0.75, 0.12), 0.045, 0.04, 7)
		for e in 9:
			_a._tube(bois, t * Vector3(-0.28, -2.0 + 0.3 * e, 0.12), t * Vector3(0.28, -2.0 + 0.3 * e, 0.12), 0.028, 0.028, 6)
	# Filets et bouées de liège jetés sur le garde-corps.
	var fil := _mailles()
	var liege := Atelier._unie(Color(0.62, 0.4, 0.22), 0.95, 0.0)
	for a in [63.0, 200.0, 335.0]:
		var t := _cercle(a, 17.5)
		var forme := func(i: int, j: int) -> Vector3:
			var u := i / 16.0
			var v := j / 10.0 * 2.0 - 1.0
			return Vector3((u - 0.5) * 2.1, 1.06 - absf(v) * (0.85 if v > 0.0 else 0.6) * (1.0 + 0.16 * sin(u * 8.0)), signf(v) * (0.1 + 0.08 * absf(v)) + sin(u * 27.0 + v) * 0.05 * absf(v))
		for i in 16:
			for j in 10:
				_a._quad(fil, [t * forme.call(i, j), t * forme.call(i + 1, j), t * forme.call(i + 1, j + 1), t * forme.call(i, j + 1)], t.basis.z,
					[Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)], [], true)
		for i in range(0, 17, 2):
			_a._tour(liege, [Vector2(0, -0.05), Vector2(0.045, -0.04), Vector2(0.05, 0.0), Vector2(0.045, 0.04), Vector2(0, 0.05)], t * Transform3D(Basis(Vector3.BACK, PI / 2.0), forme.call(i, 10)), 8)


# --- Marché --------------------------------------------------------------------------------------------

func _marche() -> void:
	_tissus(marche * _a._ici(Vector3(-3.6, 0, 0), Vector3(0, deg_to_rad(20.0), 0)), Color(0.3, 0.07, 0.16), Color(0.76, 0.68, 0.5))
	_etal_lames(marche * _a._ici(Vector3(3.6, 0, 0), Vector3(0, deg_to_rad(-20.0), 0)))
	_etal_bijoux(marche * _a._ici(Vector3(0, 0, -3.1)))
	_meule(marche * _a._ici(Vector3(5.5, 0, 1.7), Vector3(0, -0.6, 0)))


## Quatre montants et leur toile rayée ; `l` = demi-largeur.
func _tente(t: Transform3D, l: float, couleur_1: Color, couleur_2: Color) -> void:
	for s in [-1.0, 1.0]:
		_a._tube(_bois(0.72), t * Vector3(s * l, 0, 0.62), t * Vector3(s * l, 2.4, 0.62), 0.05, 0.045, 8)
		_a._tube(_bois(0.72), t * Vector3(s * l, 0, -0.62), t * Vector3(s * l, 2.75, -0.62), 0.05, 0.045, 8)
		_a._tube(_bois(0.8), t * Vector3(s * l, 2.72, -0.7), t * Vector3(s * l, 2.36, 0.72), 0.035, 0.035, 6)
		_enrouler(t * Vector3(s * l, 2.26, 0.62), 0.045, 3)
	for z in [[2.36, 0.62], [2.6, -0.62]]:
		_a._tube(_bois(0.8), t * Vector3(-l - 0.1, z[0], z[1]), t * Vector3(l + 0.1, z[0], z[1]), 0.03, 0.03, 6)
	var toile := MeshInstance3D.new()
	toile.set_script(Auvent)
	toile.set("taille", Vector2(l * 2.0 + 0.3, 1.75))
	toile.set("couleur_1", couleur_1)
	toile.set("couleur_2", couleur_2)
	toile.transform = t * _a._ici(Vector3(0, 2.62, 0.05), Vector3(0.25, 0, 0))
	add_child(toile)


func _etal_lames(t: Transform3D) -> void:
	_comptoir(t * _a._ici(Vector3.ZERO, Vector3(0, PI, 0)), Vector3(2.6, 0.9, 1.0))
	_tente(t, 1.4, Color(0.1, 0.12, 0.15), Color(0.62, 0.55, 0.42))
	_a._boite(_toile(Color(0.16, 0.05, 0.045)), Vector3(1.75, 0.012, 0.72), t * _a._ici(Vector3(0.28, 0.915, 0.05), Vector3(0, 0.02, 0)))
	var noms := ["Weapon_Dagger", "Weapon_Cutlass", "Weapon_Sword_1", "Weapon_Dagger", "Weapon_Axe"]
	for k in noms.size():
		_lame(noms[k], t * Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.08, 0.08), 0)) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.UP, PI / 2.0), Vector3(-0.42 + 0.33 * k, 0.94, 0.3)))
	# Lames pendues au fond.
	for k in 4:
		var p := Vector3(-0.95 + 0.62 * k, 2.32, -0.6)
		_a._cordage(t * (p + Vector3.UP * 0.28), t * p, 0.008)
		_lame(["Weapon_Cutlass", "Weapon_Sword_2", "Weapon_DoubleAxe", "Weapon_Cutlass"][k], t * Transform3D(Basis(Vector3.BACK, PI), p + Vector3.DOWN * 0.1))


func _lame(nom: String, t: Transform3D) -> void:
	var o := Armes.forger(nom)
	if o == null:
		return
	o.transform = t
	add_child(o)


func _meule(t: Transform3D) -> void:
	var bois := _bois(0.72)
	var gres := _pierre("roche", Color(1.5, 1.35, 1.1), 1.4, 0.0, 0.6)
	for s in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_a._poutre(bois, t * Vector3(s * 0.2, 0, z * 0.42), t * Vector3(s * 0.14, 0.66, z * 0.3), 0.07, 0.07)
		_a._poutre(bois, t * Vector3(s * 0.14, 0.66, -0.52), t * Vector3(s * 0.14, 0.66, 0.52), 0.08, 0.09)
	var axe := t * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.72, 0))
	_a._tour(gres, [Vector2(0, -0.055), Vector2(0.33, -0.055), Vector2(0.345, -0.04), Vector2(0.345, 0.04), Vector2(0.33, 0.055), Vector2(0, 0.055)], axe, 26)
	var fer := Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6)
	_a._tube(fer, t * Vector3(-0.32, 0.72, 0), t * Vector3(0.3, 0.72, 0), 0.02, 0.02, 7)
	_a._tube(fer, t * Vector3(0.3, 0.72, 0), t * Vector3(0.3, 0.52, 0.1), 0.018, 0.018, 6)
	_a._tube(bois, t * Vector3(0.3, 0.52, 0.1), t * Vector3(0.45, 0.52, 0.1), 0.026, 0.026, 7)


func _etal_bijoux(t: Transform3D) -> void:
	_comptoir(t * _a._ici(Vector3.ZERO, Vector3(0, PI, 0)), Vector3(1.8, 0.9, 0.7))
	var velours := _toile(Color(0.05, 0.045, 0.13))
	_a._boite(velours, Vector3(1.6, 0.014, 0.62), t * _a._ici(Vector3(0, 0.915, 0.02)))
	_etoffe(velours, t * _a._ici(Vector3(0, 0.92, 0.42)), 1.5, 0.42)
	var perle := Atelier._unie(Color(0.8, 0.76, 0.7), 0.18, 0.1)
	var or_ := Atelier._unie(Color(0.75, 0.5, 0.16), 0.28, 0.9)
	var rouge := Atelier._unie(Color(0.4, 0.02, 0.04), 0.12, 0.2)
	var boule := [Vector2(0, -1), Vector2(0.7, -0.7), Vector2(1, 0), Vector2(0.7, 0.7), Vector2(0, 1)]
	for k in 3:  # bustes à collier
		var b := t * _a._ici(Vector3(-0.55 + 0.42 * k, 0.92, -0.08))
		_a._tour(velours, [Vector2(0.075, 0), Vector2(0.07, 0.02), Vector2(0.03, 0.05), Vector2(0.03, 0.09), Vector2(0.09, 0.17), Vector2(0.085, 0.24), Vector2(0.035, 0.29), Vector2(0.03, 0.36), Vector2(0, 0.37)], b, 12)
		for e in 15:
			var a := PI * e / 14.0
			var r := 0.016 if k != 1 else 0.011
			_a._tour(perle if k != 1 else or_, boule.map(func(v: Vector2) -> Vector2: return v * r), b * _a._ici(Vector3(cos(a) * 0.06, 0.29 - sin(a) * 0.11, 0.045 + 0.05 * sin(a))), 7)
	for k in 14:  # bagues et pierres sur le velours
		var p := t * Vector3(-0.68 + 0.105 * k, 0.935, 0.2 + 0.045 * (k % 3))
		_a._tour(or_, [Vector2(0.018, -0.006), Vector2(0.024, 0), Vector2(0.018, 0.006)], _a._ici(p), 10)
		_a._tour([rouge, perle][k % 2], boule.map(func(v: Vector2) -> Vector2: return v * 0.011), _a._ici(p + Vector3(0.02, 0.008, 0)), 6)
	_poser("brass_vase_01", 0, t * Vector3(0.68, 0.92, -0.1), 0.0, 0.8)
	_tente(t, 1.05, Color(0.07, 0.16, 0.3), Color(0.76, 0.66, 0.42))


# --- Chantier ------------------------------------------------------------------------------------------

func _autour_du_chantier() -> void:
	var t := chantier
	_ancre(t * Vector3(4.6, 0, -1.8))
	_a._lover(t * Vector3(3.7, 0, -2.4), 0.38)
	# Marmite de goudron sur son trépied.
	var fonte := Atelier._unie(Color(0.05, 0.045, 0.045), 0.7, 0.4)
	var c := t * Vector3(3.2, 0, 1.0)
	_a._tour(_pierre("roche", Color(1.2, 1.1, 1.0), 0.6, 0.0, 0.8), [Vector2(0.55, 0), Vector2(0.55, 0.07), Vector2(0, 0.08)], _a._ici(c), 14)
	_a._tour(fonte, [Vector2(0, 0.22), Vector2(0.2, 0.25), Vector2(0.3, 0.4), Vector2(0.29, 0.58), Vector2(0.33, 0.62), Vector2(0.28, 0.62), Vector2(0.26, 0.55), Vector2(0, 0.54)], _a._ici(c), 16)
	for k in 3:
		var a := TAU * k / 3.0
		_a._tube(fonte, c + Vector3(cos(a) * 0.42, 0.08, sin(a) * 0.42), c + Vector3(cos(a) * 0.27, 0.45, sin(a) * 0.27), 0.022, 0.022, 6)
	var braise := Atelier._unie(Color(1.0, 0.22, 0.03), 1.0, 0.0, 2.0)
	for k in 7:
		var a := TAU * k / 7.0
		_a._tube(_bois(0.18), c + Vector3(cos(a) * 0.34, 0.1, sin(a) * 0.34), c + Vector3(cos(a + 0.5) * 0.06, 0.16, sin(a + 0.5) * 0.06), 0.035, 0.03, 6)
		_a._boite(braise, Vector3(0.05, 0.03, 0.05), _a._ici(c + Vector3(cos(a + 0.4) * 0.16, 0.1, sin(a + 0.4) * 0.16), Vector3(0, a, 0)))
	_solide(_a._ici(c + Vector3.UP * 0.35), Vector3(0.8, 0.7, 0.8))
	# Avirons et espars contre un chevalet, copeaux.
	for s in [-1.0, 1.0]:
		var b := t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-5.0, 0, 0.6))
		_a._poutre(_bois(0.65), b * Vector3(s * 0.9, 0, -0.35), b * Vector3(s * 0.9, 1.25, 0), 0.08, 0.08)
		_a._poutre(_bois(0.65), b * Vector3(s * 0.9, 0, 0.35), b * Vector3(s * 0.9, 1.25, 0), 0.08, 0.08)
		if s > 0.0:
			_a._poutre(_bois(0.8), b * Vector3(-1.1, 1.24, 0), b * Vector3(1.1, 1.24, 0), 0.09, 0.09)
			for k in 4:
				var pied := Vector3(-0.8 + 0.42 * k, 0.03, 0.72)
				var haut := Vector3(-0.72 + 0.42 * k, 2.3, -0.42)
				_a._tube(_bois(1.05), b * pied, b * haut, 0.028, 0.025, 7)
				_a._boite(_bois(1.05), Vector3(0.15, 0.6, 0.025), Transform3D(b.basis * Basis(Vector3.RIGHT, -0.46), b * pied.lerp(haut, 0.86)))
			_solide(b.translated_local(Vector3(0, 0.6, 0)), Vector3(2.0, 1.2, 0.8))
	for k in 40:
		var p := t * Vector3(_hasard.randf_range(-4.2, 2.2), 0.012, _hasard.randf_range(-1.6, 1.4))
		_a._boite(_bois(1.25), Vector3(_hasard.randf_range(0.03, 0.16), 0.012, 0.035), _a._ici(p, Vector3(0, _hasard.randf() * TAU, 0)))


# --- Place du phare --------------------------------------------------------------------------------------

## Tables de la taverne : angle, rayon.
const TABLES := [Vector2(122.0, 8.2), Vector2(136.0, 9.7)]


func _place_du_phare() -> void:
	for q: Vector2 in TABLES:
		var t := _cercle(q.x, q.y)
		var m := _poser("round_wooden_table_01", 0, t.origin, 25.0 * q.y, 1.0)
		var haut := m.mesh.get_aabb().size.y
		_poser("wine_bottles_01", 0, t * Vector3(0.12, haut, 0.05), 30.0, 1.0)
		_poser("jug_01", 0, t * Vector3(-0.2, haut, -0.12), 70.0, 0.9)
		for k in 3:
			var a := TAU * k / 3.0 + q.x
			_poser("wooden_stool_01", 0, t.origin + Vector3(cos(a), 0, sin(a)) * 1.0, rad_to_deg(a) * 1.7, 1.0)
	# Bancs contre le phare, entre deux bacs fleuris.
	for a in [20.0, 197.0, 325.0]:
		var t := _cercle(a, 6.1)
		var retourne := t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		for e in 3:
			_a._boite(_bois(0.85 + 0.1 * e), Vector3(1.7, 0.05, 0.13), retourne * _a._ici(Vector3(0, 0.46, -0.15 + 0.15 * e)))
		for s in [-1.0, 1.0]:
			_a._boite(_bois(0.6), Vector3(0.08, 0.44, 0.38), retourne * _a._ici(Vector3(s * 0.62, 0.22, 0)))
			_jardiniere(retourne * _a._ici(Vector3(s * 1.55, 0, 0)), 0.8)
	# L'étal de fruits.
	var f := _cercle(30.0, 9.6) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_comptoir(f * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Vector3(2.4, 0.95, 0.95))
	_tente(f, 1.3, Color(0.42, 0.24, 0.05), Color(0.78, 0.7, 0.52))
	var couleurs := [[Color(0.85, 0.42, 0.06), Color(0.9, 0.5, 0.1)], [Color(0.62, 0.1, 0.06), Color(0.7, 0.22, 0.08), Color(0.55, 0.5, 0.12)], [Color(0.3, 0.4, 0.08), Color(0.42, 0.5, 0.12)], [Color(0.8, 0.66, 0.12)]]
	for k in 4:
		_cageot(f, -0.84 + 0.56 * k, 0.24, 0.95, couleurs[k], 0.044 + 0.004 * (k % 2))
		_cageot(f, -0.84 + 0.56 * k, -0.2, 0.95, couleurs[(k + 2) % 4], 0.046)
	# Charrette à bras chargée de sacs.
	var c := _cercle(212.0, 9.4)
	var bois := _bois(0.78)
	var fer := Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6)
	var plat := c * _a._ici(Vector3(0, 0.62, 0), Vector3(0.16, 0, 0))
	for e in 5:
		_a._boite(_bois(0.7 + 0.1 * (e % 3)), Vector3(0.2, 0.04, 1.9), plat * _a._ici(Vector3(-0.42 + 0.21 * e, 0, 0)))
	for s in [-1.0, 1.0]:
		_a._boite(bois, Vector3(0.04, 0.24, 1.9), plat * _a._ici(Vector3(s * 0.55, 0.13, 0)))
		_a._poutre(bois, plat * Vector3(s * 0.4, -0.04, -0.9), plat * Vector3(s * 0.4, -0.02, 2.0), 0.07, 0.08)
		var roue := c * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * 0.68, 0.46, -0.1))
		_a._tour(bois, [Vector2(0.38, -0.035), Vector2(0.45, -0.035), Vector2(0.45, 0.035), Vector2(0.38, 0.035), Vector2(0.38, -0.035)], roue, 22)
		_a._tour(fer, [Vector2(0.452, -0.036), Vector2(0.462, -0.036), Vector2(0.462, 0.036), Vector2(0.452, 0.036)], roue, 22)
		_a._tour(bois, [Vector2(0.0, -0.09), Vector2(0.075, -0.09), Vector2(0.09, 0), Vector2(0.075, 0.09), Vector2(0, 0.09)], roue, 10)
		for k in 8:
			var a := TAU * k / 8.0
			_a._tube(bois, roue * Vector3(cos(a) * 0.06, 0, sin(a) * 0.06), roue * Vector3(cos(a) * 0.4, 0, sin(a) * 0.4), 0.024, 0.02, 6)
	_a._tube(fer, c * Vector3(-0.68, 0.46, -0.1), c * Vector3(0.68, 0.46, -0.1), 0.03, 0.03, 7)
	var toiles := _toiles()
	for k in 5:
		_sac(toiles[k % 3], plat * _a._ici(Vector3(0.02 - 0.04 * (k % 2), 0.16 + 0.24 * (k / 3), [-0.6, -0.08, 0.44, -0.34, 0.2][k]), Vector3(0, _hasard.randf_range(-0.15, 0.15), 0)))
	# Table de la cartographe : cartes déroulées, encrier, compas.
	var n := _cercle(306.0, 9.3)
	_comptoir(n, Vector3(1.5, 0.82, 0.8))
	var papier := Atelier._unie(Color(0.62, 0.53, 0.36), 0.95, 0.0)
	var encre := Atelier._unie(Color(0.16, 0.1, 0.06), 0.95, 0.0)
	for k in 3:
		var p := n * _a._ici(Vector3(-0.42 + 0.42 * k, 0.835 + 0.004 * k, 0.03 * (k - 1)), Vector3(0, 0.3 * (k - 1), 0))
		_a._boite(papier, Vector3(0.52, 0.004, 0.4), p)
		_a._tube(papier, p * Vector3(-0.26, 0.018, -0.2), p * Vector3(-0.26, 0.018, 0.2), 0.02, 0.02, 8)
		for e in 9:  # rivages et routes à l'encre
			var a := TAU * e / 9.0
			var b := TAU * (e + 1) / 9.0
			var r1 := 0.1 + 0.03 * sin(e * 2.3 + k)
			var r2 := 0.1 + 0.03 * sin((e + 1) % 9 * 2.3 + k)
			_a._poutre(encre, p * Vector3(cos(a) * r1 + 0.03, 0.003, sin(a) * r1), p * Vector3(cos(b) * r2 + 0.03, 0.003, sin(b) * r2), 0.006, 0.003)
	for k in 4:
		_a._tube(papier, n * Vector3(0.62, 0.86 + 0.045 * (k / 2), -0.28 + 0.06 * (k % 2)), n * Vector3(0.1, 0.86 + 0.045 * (k / 2), -0.3 + 0.06 * (k % 2)), 0.025, 0.025, 8)
	_poser("brass_candleholders", 0, n * Vector3(-0.6, 0.83, -0.22), 0.0, 0.8)


## Mâts de fête autour de la place, avec leurs flammes de toile.
func _pavoiser() -> void:
	_dessiner(func() -> void:
		for a: float in MATS_FETE:
			var p := _cercle(a, 11.7).origin
			_a._tube(_bois(0.85), p, p + Vector3.UP * 6.4, 0.075, 0.045, 9)
			_a._tour(Atelier._unie(Color(0.6, 0.4, 0.13), 0.4, 0.7), [Vector2(0, 0), Vector2(0.07, 0.05), Vector2(0.075, 0.1), Vector2(0, 0.18)], _a._ici(p + Vector3.UP * 6.38), 10)
			_a._tour(_bois(0.6), [Vector2(0.17, 0), Vector2(0.17, 0.22), Vector2(0.1, 0.3)], _a._ici(p), 9)
			_a._cordage(p + Vector3(0.1, 0.9, 0), p + Vector3(0.06, 6.2, 0), 0.01), 130.0)
	for k in MATS_FETE.size():
		var m := _voile(PAVILLONS[k % 4] * 1.5, 0.3)
		var pied := _cercle(MATS_FETE[k], 11.7).origin
		_bloc(pied + Vector3.UP, Vector3(0.2, 2.0, 0.2))
		var forme := func(u: float, v: float) -> Vector3:
			var h := lerpf(v, 0.5, u * 0.75)
			return pied + Vector3(0.06 + u * 2.1, 6.15 - h * 0.85 - u * u * 0.5, 0.16 * sin(u * 6.0 + k) * u)
		_tendre(2.1, 0.85, 20, 6, forme, func(u: float, v: float) -> Vector2: return Vector2(minf((1.0 - u) * 2.1, minf(v, 1.0 - v) * 0.85 + 0.04), u * 1.2), m)


# --- Maisons et marchandises -------------------------------------------------------------------------------

## Ce qui traîne devant une maison, à côté de la porte.
func _devant(m: Array) -> Array:
	var x: float = m[1] / 2.0 - 0.5
	var s := -1.0 if _hasard.randf() < 0.5 else 1.0
	var choix := [
		[["wooden_barrels_01", 0, s * x, 3.0, 0.0, 30.0, 1.05], ["wooden_bucket_01", 0, s * (x - 0.75), 2.95, 0.0, 0.0, 0.9]],
		[["wooden_crate_01", 0, s * x, 3.0, 0.0, 12.0, 1.25], ["wicker_basket_01", 0, s * x, 3.0, 0.42, 40.0, 1.2]],
		[["wine_barrel_01", 0, s * x, 3.05, 0.0, 50.0, 1.0], ["wooden_broom", 0, -s * (x - 0.3), 2.72, 0.0, 0.0, 1.0]],
		[["ceramic_pot", 0, s * x, 2.95, 0.0, 0.0, 1.3], ["wooden_stool_01", 0, s * (x - 0.8), 3.0, 0.0, 20.0, 1.0]],
		[["wicker_basket_02", 0, s * x, 3.0, 0.0, 70.0, 1.5]],
	]
	return choix[_hasard.randi() % choix.size()]


func _lot(k: int) -> Array:
	return [
		[["wooden_crate_02", 0, -0.5, 0.0, 0.0, 5.0, 1.25], ["wooden_crate_02", 0, 0.45, 0.1, 0.0, -8.0, 1.25], ["wooden_crate_01", 0, -0.1, 0.05, 0.6, 30.0, 1.3], ["wooden_barrels_01", 0, 0.2, -0.95, 0.0, 60.0, 1.1]],
		[["wine_barrel_01", 0, -0.45, -0.3, 0.0, 0.0, 1.1], ["wine_barrel_01", 0, 0.45, -0.25, 0.0, 70.0, 1.1], ["wooden_barrels_01", 1, 0.0, 0.5, 0.0, 20.0, 1.1], ["wooden_bucket_01", 0, 0.8, 0.55, 0.0, 0.0, 0.9]],
		[["wicker_basket_01", 0, 0.75, 0.35, 0.0, 15.0, 1.8], ["wooden_crate_01", 0, 0.7, -0.5, 0.0, 80.0, 1.3]],
		[["wooden_crate_02", 0, 0.0, -0.4, 0.0, 12.0, 1.25], ["wicker_basket_02", 0, 0.8, 0.4, 0.0, 100.0, 1.5], ["wicker_basket_01", 0, -0.7, 0.5, 0.0, 50.0, 1.7], ["ceramic_pot", 0, 0.05, 0.55, 0.0, 0.0, 1.2]],
	][k % 4]


func _ballots() -> void:
	var toiles := _toiles()
	for k in tas.size():
		var t := Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(tas[k].x, 0, tas[k].y))
		if k % 4 == 2:
			for s in [Vector3(-0.25, 0.14, 0), Vector3(-0.2, 0.14, 0.52), Vector3(-0.22, 0.39, 0.25)]:
				_sac(toiles[_hasard.randi() % 3], t * _a._ici(s, Vector3(0, _hasard.randf_range(-0.2, 0.2), 0)))
			_solide(t.translated_local(Vector3(-0.22, 0.3, 0.25)), Vector3(0.9, 0.6, 1.0))
		else:
			_a._lover(t * Vector3(1.25, 0, 0.9), 0.32)


## Portes : marche, jardinières, enseigne ; linge entre deux maisons voisines.
func _facades() -> void:
	var rang := 0
	for m: Array in maisons:
		var t: Transform3D = m[0]
		for e in 3:
			_a._boite(_bois(0.7 + 0.12 * e), Vector3(1.5, 0.07, 0.17), t * _a._ici(Vector3(0, 0.035, 2.78 + 0.18 * e), Vector3(0, _hasard.randf_range(-0.01, 0.01), 0)))
		if is_equal_approx(m[1], 6.0):
			for x in [-2.0, 2.0]:
				_jardiniere(t * _a._ici(Vector3(x, 0.83, 2.82)), 1.25)
				for c in [-0.45, 0.45]:
					_a._poutre(_bois(0.6), t * Vector3(x + c, 0.55, 2.62), t * Vector3(x + c, 0.82, 2.86), 0.05, 0.05)
		if rang % 2 == 0:
			_enseigne(t * _a._ici(Vector3(1.0, 2.72, 2.55)), rang / 2)
		rang += 1
	for i in maisons.size() - 1:
		var a: Transform3D = maisons[i][0]
		var b: Transform3D = maisons[i + 1][0]
		if i % 3 == 1 and a.origin.distance_to(b.origin) < 13.5:
			var de := a * Vector3(maisons[i][1] / 2.0, 2.9, 1.2)
			var vers := b * Vector3(-maisons[i + 1][1] / 2.0, 2.9, 1.2)
			if de.distance_to(vers) > a.origin.distance_to(b.origin):
				de = a * Vector3(-maisons[i][1] / 2.0, 2.9, 1.2)
				vers = b * Vector3(maisons[i + 1][1] / 2.0, 2.9, 1.2)
			if de.distance_to(vers) > 2.5:
				_etendre(de, vers)


## Enseigne de bois pendue à sa potence, `t` contre le mur ; genre : poisson, chope, pièce d'or, ancre.
func _enseigne(t: Transform3D, genre: int) -> void:
	var fer := Atelier._unie(Color(0.09, 0.08, 0.075), 0.6, 0.6)
	_a._tube(fer, t * Vector3.ZERO, t * Vector3(0, 0, 0.95), 0.018, 0.016, 6)
	_a._tube(fer, t * Vector3(0, -0.35, 0), t * Vector3(0, 0, 0.5), 0.013, 0.013, 6)
	for z in [0.32, 0.8]:
		_a._tube(fer, t * Vector3(0, 0, z), t * Vector3(0, -0.12, z), 0.008, 0.008, 5)
	var p := t * _a._ici(Vector3(0, -0.36, 0.56), Vector3(0, PI / 2.0, 0))
	_a._boite(_bois(0.55), Vector3(0.72, 0.5, 0.04), p)
	_a._boite(Atelier._boiserie([Color(0.12, 0.3, 0.36), Color(0.42, 0.1, 0.07), Color(0.1, 0.24, 0.15), Color(0.5, 0.42, 0.28)][genre % 4] * 1.6), Vector3(0.64, 0.42, 0.055), p)
	var dore := Atelier._unie(Color(0.7, 0.55, 0.28), 0.6, 0.2)
	for s in [-1.0, 1.0]:
		var f := p * Transform3D(Basis(Vector3.RIGHT, PI / 2.0 * s), Vector3(0, 0, 0.03 * s))
		match genre % 4:
			0:
				_a._tour(dore, [Vector2(0.13, 0), Vector2(0.1, 0.012), Vector2(0, 0.014)], f.scaled_local(Vector3(1.3, 1, 0.62)), 14)
				_a._boite(dore, Vector3(0.12, 0.012, 0.12), f * _a._ici(Vector3(0.2, 0.004, 0), Vector3(0, PI / 4.0, 0)))
			1:
				_a._boite(dore, Vector3(0.17, 0.012, 0.22), f * _a._ici(Vector3(-0.03, 0.004, 0)))
				_a._tour(dore, [Vector2(0.05, 0), Vector2(0.075, 0.01), Vector2(0.075, 0)], f * _a._ici(Vector3(0.09, 0, 0)), 12)
			2:
				_a._tour(dore, [Vector2(0.14, 0), Vector2(0.13, 0.014), Vector2(0.1, 0.014), Vector2(0.095, 0.006), Vector2(0, 0.006)], f, 18)
			3:
				_a._boite(dore, Vector3(0.03, 0.012, 0.3), f * _a._ici(Vector3(0, 0.004, 0)))
				_a._boite(dore, Vector3(0.17, 0.012, 0.03), f * _a._ici(Vector3(0, 0.004, -0.09 * s)))
				for c in [-1.0, 1.0]:
					_a._boite(dore, Vector3(0.15, 0.012, 0.035), f * _a._ici(Vector3(c * 0.07, 0.004, 0.11 * s), Vector3(0, c * s * 0.6, 0)))
