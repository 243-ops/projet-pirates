extends Node3D
## Végétation et rochers scannés de l'Île du Départ, posés d'après le plan du sol
## (assets/textures/depart_sol.png, dessiné par outils/masque_depart.py) : arbres et fougères dans les
## bosquets, hautes herbes et fleurs dans les prés, mauvaises herbes au pied des murs et au bord des sentiers.
## Tirage fixe : le décor est le même à chaque partie.

const Nature = preload("res://scripts/nature.gd")
const Lieux = preload("res://scripts/lieux.gd")
const PLAN := preload("res://assets/textures/depart_sol.png")
const COTE := 128.0
const PORTEE := 53.0
## Endroits à garder libres : (x, z, rayon). S'y ajoutent les lieux de scripts/lieux.gd.
const LIBRES: Array[Vector3] = [
	Vector3(10, -8, 3.0), Vector3(47, -27, 2.5), Vector3(-52, -24, 2.5), Vector3(20, -54, 2.5), Vector3(30, 24, 12.5),
	Vector3(-28, -38, 11.0), Vector3(-28, -26, 4.0), Vector3(-29.2, 8, 3.0),
	Vector3(-43.6, -17.8, 2.0), Vector3(-41.8, -17.8, 2.0)]
const ARBRES := ["island_tree_01", "tree_small_02", "island_tree_02", "island_tree_03", "tree_small_02"]
const HAUTEURS := {"island_tree_01": Vector2(6.0, 8.0), "island_tree_02": Vector2(4.5, 6.0), "island_tree_03": Vector2(4.0, 5.5), "tree_small_02": Vector2(6.5, 9.0)}
## Falaises et gros blocs : modèle, morceau, x, z, enfoncement, tour (degrés), taille.
const BLOCS := [
	["namaqualand_cliff_02", 0, 25.0, -21.0, 2.4, 131.0, 0.9], ["namaqualand_cliff_02", 0, -7.5, -18.0, 2.2, -120.0, 0.75],
	["namaqualand_cliff_02", 0, 25.5, 4.0, 2.0, 52.0, 0.6], ["namaqualand_cliff_02", 0, -7.0, 2.0, 1.8, -58.0, 0.5],
	["namaqualand_boulder_04", 0, 1.5, 7.2, 0.4, 200.0, 1.5], ["rock_moss_set_01", 0, 12.6, 6.8, 0.3, 40.0, 1.3], ["rock_moss_set_01", 3, 16.5, 9.8, 0.3, 90.0, 1.1],
	["namaqualand_boulder_04", 0, 18.0, 5.5, 0.4, 20.0, 1.1], ["namaqualand_boulder_02", 0, 15.8, 7.6, 0.2, 130.0, 1.2],
	["rock_moss_set_01", 0, 14.0, -14.0, 0.3, 0.0, 1.0], ["rock_moss_set_01", 3, 5.0, -13.5, 0.4, 70.0, 0.9], ["rock_moss_set_01", 1, 0.5, 2.5, 0.4, 200.0, 1.0],
	["rock_moss_set_01", 4, -12.0, -28.0, 0.3, 30.0, 1.1], ["rock_moss_set_01", 2, -43.0, -27.0, 0.3, 80.0, 1.2], ["rock_moss_set_01", 5, 41.0, -13.0, 0.3, 10.0, 1.2],
	["namaqualand_boulder_04", 0, 50.5, 13.0, 0.5, 60.0, 1.4], ["boulder_01", 0, 48.6, 15.4, 0.2, 0.0, 1.2], ["namaqualand_boulder_02", 0, 52.0, 10.6, 0.3, 40.0, 1.3],
	["namaqualand_boulder_04", 0, 27.0, -47.0, 0.5, 150.0, 1.5], ["boulder_01", 0, 24.4, -48.5, 0.2, 70.0, 1.3],
	["namaqualand_boulder_04", 0, -39.0, -38.0, 0.6, 220.0, 1.6], ["namaqualand_boulder_02", 0, -41.5, -35.8, 0.3, 10.0, 1.4],
	["boulder_01", 0, -17.0, 49.5, 0.25, 30.0, 1.2], ["namaqualand_boulder_04", 0, -20.0, 48.5, 0.5, 100.0, 1.2],
	["boulder_01", 0, 4.6, 19.6, 0.2, 200.0, 0.8], ["namaqualand_boulder_05", 0, 1.6, 15.8, 0.1, 30.0, 1.0], ["namaqualand_boulder_05", 0, 6.4, 8.4, 0.1, 110.0, 1.1],
]

var _plan: Image
var _zones: Array[Vector3] = []
var _murs: Array = []
var _hasard := RandomNumberGenerator.new()
var _semis := {}
var _part := 1.0


## Emprise au sol des maisons et boutiques : [repère inverse, demi-largeur, demi-profondeur, nœud].
static func batiments(racine: Node) -> Array:
	var liste := []
	for n: Node3D in racine.find_children("*", "Node3D", true, false):
		if n.get("profondeur") != null and n.get("largeur") != null:
			liste.append([n.global_transform.affine_inverse(), float(n.get("largeur")) / 2.0, float(n.get("profondeur")) / 2.0, n])
	return liste


static func dans_un_batiment(liste: Array, x: float, z: float, marge: float) -> bool:
	for b in liste:
		var p: Vector3 = b[0] * Vector3(x, 1.0, z)
		if absf(p.x) < b[1] + marge and absf(p.z) < b[2] + marge:
			return true
	return false


static var _image: Image


static func image() -> Image:
	if _image == null:
		_image = PLAN.get_image()
	return _image


static func plan(image: Image, x: float, z: float, largeur := COTE) -> Color:
	var cote := image.get_width()
	return image.get_pixel(clampi(int((x / largeur + 0.5) * cote), 0, cote - 1), clampi(int((z / largeur + 0.5) * cote), 0, cote - 1))


func _ready() -> void:
	add_to_group("herbe")
	_plan = image()
	_zones = LIBRES.duplicate()
	_zones.append_array(Lieux.zones("depart"))
	_hasard.seed = 2026
	# Les sols et la première image du jeu d'abord.
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_murs = batiments(get_parent().get_parent())
	_poser_blocs()
	await get_tree().physics_frame
	_poser_arbres()
	_semer_pres()
	_semer_murs()
	for cle: Array in _semis:
		var v := Nature.variantes(cle[0], cle[1])
		Nature.semer(self, v[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


## Réglage des graphismes : portée des petites plantes, et ombre des arbres.
func regler_densite(part: float) -> void:
	_part = part
	for n in get_children():
		if n is MultiMeshInstance3D:
			n.visibility_range_end = float(n.get_meta("portee")) * lerpf(0.45, 1.0, part)
		elif n is Node3D and n.has_node("Ombre"):
			n.get_node("Ombre").visible = part > 0.45


func _process(_delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur:
		for nom in Nature.FEUILLES:
			if Nature._matieres.has(nom):
				Nature._matieres[nom].set_shader_parameter("joueur", joueur.global_position)


func _libre(x: float, z: float, marge := 0.0) -> bool:
	for zone in _zones:
		if (x - zone.x) * (x - zone.x) + (z - zone.y) * (z - zone.y) < (zone.z + marge) * (zone.z + marge):
			return false
	return true


## Le sol naturel sous (x, z), ou rien (toit, pavé, ponton, eau).
func _sol(x: float, z: float) -> Dictionary:
	var requete := PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, 0.3, z))
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	if touche.is_empty() or not String(touche.collider.name).get_slice("@", 0) in ["Plage", "Colline"]:
		return {}
	return touche


## Note une plante à semer ; `portee` = distance où elle disparaît.
func _planter(nom: String, x: float, z: float, taille: float, portee: float, ombre := false, filtre := "", penche := 0.5) -> void:
	var sol := _sol(x, z)
	if sol.is_empty():
		return
	var v := _hasard.randi() % Nature.variantes(nom, filtre).size()
	var cle := [nom, filtre, v, portee, ombre]
	if not _semis.has(cle):
		_semis[cle] = []
	var haut := Vector3.UP.lerp(sol.normal, penche).normalized()
	var base := Basis(Quaternion(Vector3.UP, haut)) * Basis(Vector3.UP, _hasard.randf() * TAU)
	_semis[cle].append(Transform3D(base.scaled(Vector3.ONE * taille), sol.position - Vector3(0, 0.02 * taille, 0)))


func _poser_blocs() -> void:
	for b in BLOCS:
		var sol := _sol(b[2], b[3])
		if sol.is_empty():
			continue
		var maille := Nature.variantes(b[0])[b[1]]
		var r := Nature.rocher(maille)
		add_child(r)
		r.scale = Vector3.ONE * b[6]
		r.rotation.y = deg_to_rad(b[5])
		r.global_position = sol.position - Vector3(0, b[4] + maille.get_aabb().position.y * b[6], 0)


func _poser_arbres() -> void:
	var pas := 3.9
	var n := int(PORTEE / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.42, 0.42)) * pas
			var z := (j + _hasard.randf_range(-0.42, 0.42)) * pas
			var choix: String = ARBRES[_hasard.randi() % ARBRES.size()]
			var h: float = _hasard.randf_range(HAUTEURS[choix].x, HAUTEURS[choix].y)
			var tour := _hasard.randf() * TAU
			if plan(_plan, x, z).b < 0.55 or not _libre(x, z, 1.5) or dans_un_batiment(_murs, x, z, 2.4):
				continue
			var sol := _sol(x, z)
			if sol.is_empty():
				continue
			var a := Nature.arbre(choix, h)
			add_child(a)
			a.global_position = sol.position - Vector3(0, 0.08, 0)
			a.rotation.y = tour
			var corps := StaticBody3D.new()
			var forme := CollisionShape3D.new()
			var tronc := CylinderShape3D.new()
			tronc.radius = 0.24
			tronc.height = 3.0
			forme.shape = tronc
			forme.position.y = 1.5
			corps.add_child(forme)
			a.add_child(corps)
			if _hasard.randf() < 0.12:
				_planter("tree_stump_01", x + 1.7, z + 0.6, 0.55, 60.0, true)


func _semer_pres() -> void:
	var pas := 0.82
	var n := int(PORTEE / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var c := plan(_plan, x, z)
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.8, 1.35)
			if c.r + c.g + c.b < 0.04 or not _libre(x, z) or dans_un_batiment(_murs, x, z, 0.35):
				continue
			# Taches de fleurs et de fourrés : elles poussent en groupe.
			var tache := sin(x * 0.37 + 2.0 * sin(z * 0.21)) * sin(z * 0.33 + 1.7 * sin(x * 0.17))
			if c.r > 0.3:
				if c.r < 0.6 and de < 0.3:
					_planter("grass_medium_01", x, z, taille, 28.0, false, "small")
				elif c.r < 0.45 and de < 0.42:
					_planter("weed_plant_02", x, z, taille * 2.4, 26.0)
			elif c.b > 0.35:
				if de < 0.16:
					_planter("fern_02", x, z, taille * 1.7, 48.0)
				elif de < 0.2:
					_planter("searsia_lucida", x, z, taille * 0.8, 55.0, true)
				elif de < 0.33:
					_planter("celandine_01", x, z, taille * 1.9, 28.0)
				elif de < 0.42:
					_planter("periwinkle_plant", x, z, taille * 1.4, 28.0)
			elif c.g > 0.45:
				if de < 0.24:
					_planter("grass_medium_02", x, z, taille * 3.2, 30.0)
				elif de < 0.44:
					_planter("grass_medium_01", x, z, taille * 1.9, 36.0, false, "tall")
				elif tache > 0.2 and de < 0.9:
					_planter("flower_empodium", x, z, taille * 2.3, 38.0)
				elif tache < -0.3 and de < 0.85:
					_planter("flower_gazania", x, z, taille * 3.2, 38.0)
				elif de > 0.991:
					_planter("searsia_lucida", x, z, taille, 55.0, true)
				elif de > 0.98:
					_planter("shrub_02", x, z, taille * 0.8, 50.0)
			elif c.g > 0.03 or c.b > 0.05:
				# Lisière du sable : touffes sèches et petits buissons.
				if de < 0.2:
					_planter("grass_medium_01", x, z, taille * 1.5, 42.0, false, "tall")
				elif de < 0.26:
					_planter("wild_rooibos_bush", x, z, taille * 1.7, 45.0)
				elif de < 0.3:
					_planter("flower_gazania", x, z, taille * 3.0, 34.0)


## Au pied des murs : herbes folles, fougères aux angles, rien devant la porte.
func _semer_murs() -> void:
	for b in _murs:
		var repere: Transform3D = b[3].global_transform
		for cote in 4:
			var long: float = b[1] if cote < 2 else b[2]
			var t := -long
			while t < long:
				t += _hasard.randf_range(0.22, 0.6)
				var ecart := _hasard.randf_range(0.14, 0.42)
				var p := Vector3(t, 0, b[2] + ecart)
				match cote:
					1: p = Vector3(t, 0, -b[2] - ecart)
					2: p = Vector3(b[1] + ecart, 0, t)
					3: p = Vector3(-b[1] - ecart, 0, t)
				if cote == 0 and absf(t) < 1.5:
					continue
				var m := repere * p
				var angle := long - absf(t) < 0.7
				var de := _hasard.randf()
				var taille := _hasard.randf_range(0.8, 1.3)
				if angle and de < 0.35:
					_planter("shrub_02" if de < 0.08 else "fern_02", m.x, m.z, taille * (0.7 if de < 0.08 else 1.5), 48.0)
				elif de < 0.45:
					_planter("grass_medium_01", m.x, m.z, taille * 1.35, 36.0, false, "tall")
				elif de < 0.6:
					_planter("grass_medium_02", m.x, m.z, taille * 2.6, 36.0)
				elif de < 0.72:
					_planter("weed_plant_02", m.x, m.z, taille * 2.4, 28.0)
				elif de < 0.8:
					_planter("periwinkle_plant", m.x, m.z, taille * 1.5, 30.0)
