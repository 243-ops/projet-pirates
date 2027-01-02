extends Node3D
## Végétation d'un royaume, calculée en arrière-plan et affichée seulement là où il faut :
## - arbres et rochers : vrais modèles près de la caméra, photos sur plans croisés au loin ;
## - herbe, blé, fleurs, fougères : dalles de 16 m autour de la caméra ;
## - troncs solides : une réserve de cylindres qui suit le joueur.

const TerrainRoyaume := preload("res://scripts/terrain_royaume.gd")

const Nature = preload("res://scripts/nature.gd")
const Feuillu = preload("res://scripts/arbre_feuillu.gd")
const COLONNES := 4
## Ordre des cases de assets/royaume/arbres_loin.png (outils/photographier_arbres.gd).
## Arbres : formes de scripts/arbre_feuillu.gd, sapins et rocher scannés ; ECHELLES = taille moyenne dans la forêt.
const ESPECES := ["chene", "tilleul", "bouleau", "chene_vieux", "jeune", "sapin_1", "sapin_2", "sapin_3", "sapin_1",
	"mort", "mort_grand", "boulder_01", "erable", "cypres", "olivier"]
const ECHELLES := [0.74, 0.76, 0.85, 0.8, 1.0, 1.05, 1.1, 1.1, 0.85, 0.85, 0.85, 1.3, 0.85, 1.0, 0.9]
const ROCHER := 11
## Sous-bois et prés : [plante scannée ou « buisson », variante, échelle, filtre].
const SOUS_BOIS := [["fern_02", 2, 1.5, ""], ["buisson", 0, 0.8, ""], ["shrub_02", 1, 0.8, ""], ["nettle_plant", 5, 4.0, ""], ["fern_02", 1, 1.3, ""],
	["celandine_01", 0, 2.6, ""], ["flower_empodium", 0, 2.6, ""], ["weed_plant_02", 1, 2.6, ""], ["dry_branches_medium_01", 0, 1.0, ""], ["vigne", 0, 1.0, ""]]
const PAS := 6.0
const SECTEUR := 32.0
const GRAND_SECTEUR := 128.0
## Au-delà (m), l'arbre n'est plus qu'une photo.
const PRES := 80.0
const DALLE := 16.0
const PORTEE_HERBE := 58.0
const TRONCS := 40

var terrain: TerrainRoyaume
## (x, z, rayon) sans végétation haute.
var zones_libres: Array[Vector3] = []
var densite := 6.0
var pret := false

## Par secteur : liste de [espèce, Transform3D].
var _secteurs := {}
var _teintes := {}
## Ce qui pousse : numéros d'ESPECES en bas, sur les hauteurs (au-delà de « seuil » mètres) et isolés dans les prés ; limites d'altitude.
var _pousse := {"bas": [0, 1, 2, 3, 4], "haut": [5, 6, 7, 8], "morts": [9, 10], "seuil": 36.0, "arbres": 105.0, "pierriers": 74.0, "herbe": 82.0, "graine": 4051}
var _proches := {}
var _formes := []
var _petites := []
var _matiere_herbe: ShaderMaterial
var _touffe: ArrayMesh
var _dalles := {}
var _tache := -1
var _abandon := false
var _cle_tache := Vector2i.ZERO
var _resultat := {}
var _corps: StaticBody3D
var _troncs: Array[CollisionShape3D] = []
var _dernier := Vector3.INF
var _part := 1.0


static func cadre(maille: Mesh) -> Vector2:
	var b: AABB = maille.get_aabb()
	var large := maxf(maxf(-b.position.x, b.end.x), maxf(-b.position.z, b.end.z)) * 2.0
	return Vector2(large, b.end.y) * 1.02


func _ready() -> void:
	add_to_group("herbe")
	set_process(false)


## Calcule toute la forêt (dans un fil à part) puis l'affiche.
func semer() -> void:
	_tache = WorkerThreadPool.add_task(_calculer)
	while not WorkerThreadPool.is_task_completed(_tache):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(_tache)
	_tache = -1
	for nom in ESPECES:
		_formes.append(forme(nom))
	for p in SOUS_BOIS:
		var v := Nature.variantes(p[0], p[3]) if not Feuillu.FORMES.has(p[0]) else ([Feuillu.maillage(p[0])] as Array[Mesh])
		_petites.append(v[p[1] % v.size()])
	_poser_lointains()
	_matiere_herbe = ShaderMaterial.new()
	_matiere_herbe.shader = preload("res://scenes/world/herbe_royaume.gdshader")
	_matiere_herbe.set_shader_parameter("bruit", terrain.bruit())
	for nom in _teintes:
		_matiere_herbe.set_shader_parameter(nom, _teintes[nom])
	_touffe = preload("res://scripts/herbe.gd").touffe()
	_corps = StaticBody3D.new()
	_corps.name = "Troncs"
	add_child(_corps)
	for i in TRONCS:
		var c := CollisionShape3D.new()
		c.shape = CylinderShape3D.new()
		c.shape.height = 5.0
		c.disabled = true
		_corps.add_child(c)
		_troncs.append(c)
	pret = true
	set_process(true)


## Réglages propres au royaume (constante FORET de ses données).
func regler(r: Dictionary) -> void:
	_teintes = terrain.reglages
	_pousse.merge(r, true)


func regler_densite(part: float) -> void:
	_part = part
	for cle in _dalles:
		var d: Node3D = _dalles[cle]
		if d and d.has_node("Herbe"):
			var mm: MultiMesh = d.get_node("Herbe").multimesh
			mm.visible_instance_count = int(mm.instance_count * part)


static func forme(nom: String) -> Mesh:
	return Feuillu.maillage(nom) if Feuillu.FORMES.has(nom) else Nature.variantes(nom)[0]


# --- Arbres et rochers -------------------------------------------------------------

func _calculer() -> void:
	var h := RandomNumberGenerator.new()
	h.seed = _pousse["graine"]
	var bas: Array = _pousse["bas"]
	var haut: Array = _pousse["haut"]
	var morts: Array = _pousse["morts"]
	var seuil: float = _pousse["seuil"]
	var pierriers: float = _pousse["pierriers"]
	var limite: float = _pousse["arbres"]
	var n := int(440.0 / PAS)
	for j in range(-n, n):
		if _abandon:
			return
		for i in range(-n, n):
			var x := (i + h.randf()) * PAS
			var z := (j + h.randf()) * PAS
			var des := h.randf()
			var choix := h.randf()
			var y := terrain.altitude(x, z)
			if y < 3.6 or y > limite:
				continue
			var m := terrain.masque(x, z)
			if m.r > 0.12 or m.g > 0.1:
				continue
			var raide := terrain.normale(x, z).y
			var espece := -1
			var taille := h.randf_range(0.8, 1.35)
			if raide < 0.8:
				if raide > 0.5 and des < 0.09:
					espece = ROCHER
					taille = h.randf_range(0.7, 2.0)
			elif y > pierriers:
				if des < 0.03:
					espece = ROCHER
			elif m.b > 0.3 and des < smoothstep(0.25, 0.7, m.b) * 0.66:
				if choix < 0.05:
					espece = morts[int(choix * 1000.0) % morts.size()]
				elif y > seuil or sin(x * 0.021 + 2.0 * sin(z * 0.017)) > 0.55:
					espece = haut[int(choix * 40.0) % haut.size()]
				else:
					espece = bas[int(choix * 50.0) % bas.size()]
			elif y > seuil + 2.0 and des < 0.14:
				espece = haut[int(choix * 40.0) % haut.size()]
				taille *= 0.8
			elif des < 0.022:
				espece = bas[int(choix * 50.0) % bas.size()]
			elif des < 0.03:
				espece = ROCHER
				taille = h.randf_range(0.5, 1.5)
			if espece < 0 or _occupe(x, z):
				continue
			taille *= ECHELLES[espece]
			var base := Basis(Vector3.UP, h.randf() * TAU).scaled(Vector3(taille, taille * h.randf_range(0.92, 1.12), taille))
			var cle := Vector2i(floori(x / SECTEUR), floori(z / SECTEUR))
			if not _secteurs.has(cle):
				_secteurs[cle] = []
			_secteurs[cle].append([espece, Transform3D(base, Vector3(x, y - (0.35 if espece == ROCHER else 0.12) * taille, z))])


func _occupe(x: float, z: float) -> bool:
	for zone in zones_libres:
		if (x - zone.x) * (x - zone.x) + (z - zone.y) * (z - zone.y) < zone.z * zone.z:
			return true
	return false


func _poser_lointains() -> void:
	var croix := _croix()
	var matiere := ShaderMaterial.new()
	matiere.shader = preload("res://scenes/world/arbre_loin.gdshader")
	matiere.set_shader_parameter("planche", load("res://assets/royaume/arbres_loin.png"))
	matiere.set_shader_parameter("pres", PRES - 4.0)
	var groupes := {}
	for cle in _secteurs:
		var g := Vector2i((Vector2(cle) * SECTEUR / GRAND_SECTEUR).floor())
		if not groupes.has(g):
			groupes[g] = []
		groupes[g].append_array(_secteurs[cle])
	for g in groupes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = croix
		mm.instance_count = groupes[g].size()
		var milieu := Vector3((g.x + 0.5) * GRAND_SECTEUR, 0, (g.y + 0.5) * GRAND_SECTEUR)
		for k in groupes[g].size():
			var espece: int = groupes[g][k][0]
			var t: Transform3D = groupes[g][k][1]
			var c := cadre(_formes[espece])
			t.basis = t.basis * Basis.from_scale(Vector3(c.x, c.y, c.x))
			t.origin -= milieu
			mm.set_instance_transform(k, t)
			mm.set_instance_custom_data(k, Color(espece % COLONNES, espece / COLONNES, fposmod(t.origin.x * 7.3, 1.0), 0))
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = matiere
		m.position = milieu
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


## Trois plans croisés de 1 m sur 1 m, posés sur le sol.
func _croix() -> ArrayMesh:
	var o := SurfaceTool.new()
	o.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var d := Vector3(cos(PI * k / 3.0), 0, sin(PI * k / 3.0)) * 0.5
		var coins := [[-d + Vector3.UP, Vector2(0, 0)], [d + Vector3.UP, Vector2(1, 0)], [d, Vector2(1, 1)], [-d, Vector2(0, 1)]]
		for i in [0, 1, 2, 0, 2, 3]:
			o.set_normal(Vector3.UP)
			o.set_uv(coins[i][1])
			o.add_vertex(coins[i][0])
	return o.commit()


func _poser_secteur(cle: Vector2i) -> void:
	var racine := Node3D.new()
	racine.position = Vector3((cle.x + 0.5) * SECTEUR, 0, (cle.y + 0.5) * SECTEUR)
	var par_espece := {}
	for a in _secteurs[cle]:
		if not par_espece.has(a[0]):
			par_espece[a[0]] = []
		par_espece[a[0]].append(a[1])
	for e in par_espece:
		var liste: Array = par_espece[e]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _formes[e]
		mm.instance_count = liste.size()
		for k in liste.size():
			var t: Transform3D = liste[k]
			t.origin -= racine.position
			mm.set_instance_transform(k, t)
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		racine.add_child(m)
	add_child(racine)
	_proches[cle] = racine


# --- Suivi de la caméra et du joueur ------------------------------------------------

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur:
		_matiere_herbe.set_shader_parameter("joueur", joueur.global_position)
	suivre(to_local(camera.global_position), 1)
	if joueur and _dernier.distance_to(to_local(joueur.global_position)) > 5.0:
		_dernier = to_local(joueur.global_position)
		_placer_troncs(_dernier)


## Pose ce qui manque autour du point p (repère du royaume), « combien » secteurs au plus.
func suivre(p: Vector3, combien: int) -> void:
	var centre := Vector2(p.x, p.z)
	for cle in _proches.keys():
		if _ecart(cle, SECTEUR, centre) > PRES + 46.0:
			_proches[cle].queue_free()
			_proches.erase(cle)
	var n := ceili((PRES + SECTEUR) / SECTEUR)
	var ici := Vector2i((centre / SECTEUR).floor())
	for dj in range(-n, n + 1):
		for di in range(-n, n + 1):
			var cle := ici + Vector2i(di, dj)
			if combien > 0 and _secteurs.has(cle) and not _proches.has(cle) and _ecart(cle, SECTEUR, centre) < PRES + 23.0:
				_poser_secteur(cle)
				combien -= 1
	_suivre_herbe(p, centre)


static func _ecart(cle: Vector2i, cote: float, p: Vector2) -> float:
	return ((Vector2(cle) + Vector2(0.5, 0.5)) * cote).distance_to(p)


func _placer_troncs(p: Vector3) -> void:
	var liste := []
	var ici := Vector2i((Vector2(p.x, p.z) / SECTEUR).floor())
	for dj in range(-1, 2):
		for di in range(-1, 2):
			for a in _secteurs.get(ici + Vector2i(di, dj), []):
				var d: float = a[1].origin.distance_squared_to(p)
				if d < 900.0:
					liste.append([d, a])
	liste.sort_custom(func(a, b): return a[0] < b[0])
	for i in TRONCS:
		var c := _troncs[i]
		c.disabled = i >= liste.size()
		if c.disabled:
			continue
		var t: Transform3D = liste[i][1][1]
		var gros: float = t.basis.x.length()
		var rocher: bool = liste[i][1][0] == ROCHER
		c.shape.radius = gros * (1.0 if rocher else 0.32)
		c.shape.height = gros * 1.5 if rocher else 5.0
		c.position = t.origin + Vector3.UP * (gros * 0.5 if rocher else 2.4)


# --- Herbe et petites plantes --------------------------------------------------------

func _suivre_herbe(p: Vector3, centre: Vector2) -> void:
	if _tache >= 0:
		if not WorkerThreadPool.is_task_completed(_tache):
			return
		WorkerThreadPool.wait_for_task_completion(_tache)
		_tache = -1
		_poser_dalle(_cle_tache, _resultat)
	for cle in _dalles.keys():
		if _ecart(cle, DALLE, centre) > PORTEE_HERBE + 24.0:
			if _dalles[cle]:
				_dalles[cle].queue_free()
			_dalles.erase(cle)
	if p.y - terrain.altitude(p.x, p.z) > 45.0:
		return
	var n := ceili(PORTEE_HERBE / DALLE)
	var ici := Vector2i((centre / DALLE).floor())
	var mieux := INF
	for dj in range(-n, n + 1):
		for di in range(-n, n + 1):
			var cle := ici + Vector2i(di, dj)
			var e := _ecart(cle, DALLE, centre)
			if e < PORTEE_HERBE and e < mieux and not _dalles.has(cle):
				mieux = e
				_cle_tache = cle
	if mieux < INF:
		_dalles[_cle_tache] = null
		_tache = WorkerThreadPool.add_task(_calculer_dalle.bind(_cle_tache))


## Tout poser d'un coup autour de p (photos, tests, arrivée dans un lieu).
func finir(p: Vector3) -> void:
	suivre(p, 1000)
	while _tache >= 0:
		WorkerThreadPool.wait_for_task_completion(_tache)
		_tache = -1
		_poser_dalle(_cle_tache, _resultat)
		_suivre_herbe(p, Vector2(p.x, p.z))


func _exit_tree() -> void:
	_abandon = true  # quitter pendant la préparation : le calcul en arrière-plan s'arrête avant que la forêt disparaisse
	if _tache >= 0:
		WorkerThreadPool.wait_for_task_completion(_tache)
		_tache = -1


func _calculer_dalle(cle: Vector2i) -> void:
	var h := RandomNumberGenerator.new()
	h.seed = hash(cle)
	var vignes: bool = _pousse.get("vignes", false)
	var herbe_max: float = _pousse["herbe"]
	var milieu := Vector3((cle.x + 0.5) * DALLE, 0, (cle.y + 0.5) * DALLE)
	milieu.y = terrain.altitude(milieu.x, milieu.z)
	var brins := PackedFloat32Array()
	for i in int(densite * DALLE * DALLE):
		var x := milieu.x + h.randf_range(-0.5, 0.5) * DALLE
		var z := milieu.z + h.randf_range(-0.5, 0.5) * DALLE
		var m := terrain.masque(x, z)
		var y := terrain.altitude(x, z)
		var des := h.randf()
		if y < 3.2 or y > herbe_max or m.r > 0.05 + des * 0.12 or terrain.normale(x, z).y < 0.78:
			continue
		var genre := 0.0
		var haut := h.randf_range(0.65, 1.3)
		var large := 1.15
		if m.g > 0.1 and m.g < 0.3:
			continue
		if m.g > 0.85:
			# Rizière inondée : quelques rangs de pousses.
			if des > 0.22:
				continue
			genre = 2.0
			haut *= 1.1
		elif m.g > 0.4 and m.g < 0.5 and vignes:
			if des > 0.12:
				continue
		elif m.g > 0.3:
			# Blé blond ou jeunes pousses vertes.
			genre = 1.0 if m.g < 0.6 else 2.0
			haut *= 2.5 if genre == 1.0 else 1.5
			large = 1.5
		elif des < smoothstep(0.35, 0.75, m.b) * 0.8:
			continue
		var a := h.randf() * TAU
		var c := cos(a) * large
		var s := sin(a) * large
		brins.append_array([c, 0.0, s, x - milieu.x, 0.0, haut, 0.0, y - milieu.y - 0.03, -s, 0.0, c, z - milieu.z, genre, m.a, y, 0.0])
	var plantes := {}
	for i in 34:
		var x := milieu.x + h.randf_range(-0.5, 0.5) * DALLE
		var z := milieu.z + h.randf_range(-0.5, 0.5) * DALLE
		var m := terrain.masque(x, z)
		var y := terrain.altitude(x, z)
		var des := h.randf()
		if y < 3.8 or y > herbe_max - 10.0 or m.r > 0.1 or m.g > 0.1 or terrain.normale(x, z).y < 0.8 or _occupe(x, z):
			continue
		var e := -1
		if m.b > 0.45:
			if des < 0.8:
				e = [0, 0, 0, 0, 0, 1, 3, 4, 8, 0][int(des * 12.5)]
		elif sin(x * 0.09 + 2.0 * sin(z * 0.07)) > 0.35:
			if des < 0.6:
				e = [5, 5, 6, 6, 7, 2][int(des * 10.0)]
		elif des < 0.07:
			e = [1, 7, 5][int(des * 42.0)]
		if e < 0:
			continue
		if not plantes.has(e):
			plantes[e] = []
		var taille := h.randf_range(0.7, 1.25) * float(SOUS_BOIS[e][2])
		plantes[e].append(Transform3D(Basis(Vector3.UP, h.randf() * TAU).scaled(Vector3.ONE * taille), Vector3(x, y - 0.04, z) - milieu))
	if vignes:
		# Rangs de vigne serrés, tous les 2,2 m, un pied tous les 1,3 m.
		var pieds := []
		for j in 7:
			for i in 12:
				var x := (floorf(cle.x * DALLE / 1.3) + i + 0.5) * 1.3
				var z := (floorf(cle.y * DALLE / 2.2) + j + 0.5) * 2.2
				var m := terrain.masque(x, z)
				if m.g < 0.4 or m.g > 0.5 or terrain.normale(x, z).y < 0.9 or absf(x - milieu.x) > DALLE * 0.5 or absf(z - milieu.z) > DALLE * 0.5:
					continue
				pieds.append(Transform3D(Basis(Vector3.UP, h.randf() * TAU).scaled(Vector3.ONE * h.randf_range(0.8, 1.1)), Vector3(x + h.randf_range(-0.1, 0.1), terrain.altitude(x, z) - 0.03, z) - milieu))
		if not pieds.is_empty():
			plantes[9] = pieds
	_resultat = {"milieu": milieu, "brins": brins, "plantes": plantes}


func _poser_dalle(cle: Vector2i, r: Dictionary) -> void:
	if not _dalles.has(cle):
		return
	var racine := Node3D.new()
	racine.position = r["milieu"]
	var brins: PackedFloat32Array = r["brins"]
	if not brins.is_empty():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _touffe
		mm.instance_count = brins.size() / 16
		mm.buffer = brins
		mm.visible_instance_count = int(mm.instance_count * _part)
		var m := MultiMeshInstance3D.new()
		m.name = "Herbe"
		m.multimesh = mm
		m.material_override = _matiere_herbe
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		racine.add_child(m)
	for e in r["plantes"]:
		var liste: Array = r["plantes"][e]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _petites[e]
		mm.instance_count = liste.size()
		for k in liste.size():
			mm.set_instance_transform(k, liste[k])
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		racine.add_child(m)
	add_child(racine)
	_dalles[cle] = racine
