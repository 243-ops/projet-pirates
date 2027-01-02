extends Node3D
## Le sol d'un royaume : une carte de 1024 m de côté (1 pixel = 1 m, repère -512..511 autour du nœud).
## Collision et altitudes viennent toujours de l'image. L'affichage est confié à l'extension Terrain3D ;
## si elle manque ou si elle a fait planter le jeu la fois d'avant, des grilles simples la remplacent.

const TAILLE := 1024
const TEMOIN := "user://terrain3d_en_cours"
const SHADER_TERRAIN3D := "res://scenes/world/royaume_terrain3d.gdshader"
const SHADER_SIMPLE := preload("res://scenes/world/royaume_simple.gdshader")
const TEXTURES := "res://assets/polyhaven/textures/%s.jpg"
const PAVES := "res://assets/quaternius/village-megakit/T_UnevenBrick_%s.png"
const MORCEAU := 128
## Niveaux de détail des grilles simples : pas (m), début et fin de visibilité (m).
const NIVEAUX := [[2, 0.0, 200.0], [4, 200.0, 460.0], [16, 460.0, 0.0]]

## Mettre à true pour ne jamais utiliser Terrain3D (tests, rendu logiciel).
static var force_simple := false

var carte := "orvelane"
## Réglages du sol propres au royaume (uniforms de royaume.gdshaderinc), fournis par ses données.
var reglages := {}
var hauteurs: PackedFloat32Array
var cote: PackedFloat32Array
var masques: Image
## "terrain3d" ou "simple" une fois affiché.
var rendu := ""

var _image: Image
var _bruit: ImageTexture


func _ready() -> void:
	charger()
	_poser_collision()


func charger() -> void:
	if not hauteurs.is_empty():
		return
	_image = load("res://assets/royaume/%s_hauteurs.res" % carte)
	hauteurs = _image.get_data().to_float32_array()
	cote = _image.get_meta("cote")
	masques = load("res://assets/royaume/%s_masques.res" % carte)


## Altitude du sol en coordonnées locales (mêmes triangles que la collision, à quelques centimètres près).
func altitude(x: float, z: float) -> float:
	var u := clampf(x + 512.0, 0.0, TAILLE - 1.001)
	var v := clampf(z + 512.0, 0.0, TAILLE - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * TAILLE + i
	return lerpf(lerpf(hauteurs[k], hauteurs[k + 1], u - i), lerpf(hauteurs[k + TAILLE], hauteurs[k + TAILLE + 1], u - i), v - j)


func normale(x: float, z: float) -> Vector3:
	return Vector3(altitude(x - 1.0, z) - altitude(x + 1.0, z), 2.0, altitude(x, z - 1.0) - altitude(x, z + 1.0)).normalized()


## Masques au point donné : r route, g champ, b forêt, a relief.
func masque(x: float, z: float) -> Color:
	return masques.get_pixel(clampi(roundi(x) + 512, 0, TAILLE - 1), clampi(roundi(z) + 512, 0, TAILLE - 1))


## Rayon de la côte dans la direction (x, z).
func rayon_cote(x: float, z: float) -> float:
	var a := fposmod(rad_to_deg(atan2(z, x)), 360.0)
	var i := int(a) % 360
	return lerpf(cote[i], cote[(i + 1) % 360], a - int(a))


func _poser_collision() -> void:
	var forme := HeightMapShape3D.new()
	forme.map_width = TAILLE
	forme.map_depth = TAILLE
	forme.map_data = hauteurs
	var c := CollisionShape3D.new()
	c.shape = forme
	# La forme est centrée entre les pixels 511 et 512.
	c.position = Vector3(-0.5, 0, -0.5)
	var corps := StaticBody3D.new()
	corps.name = "Sol"
	corps.add_child(c)
	add_child(corps)


## Affiche le sol. À appeler quand le joueur approche (c'est lourd).
func afficher() -> void:
	if rendu != "":
		return
	if _terrain3d_possible():
		rendu = "terrain3d"
		_afficher_terrain3d()
	else:
		rendu = "simple"
		_afficher_simple()


func _terrain3d_possible() -> bool:
	if force_simple or not ClassDB.class_exists("Terrain3D"):
		return false
	# Carte graphique émulée : Terrain3D y plante.
	if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_CPU:
		return false
	return not FileAccess.file_exists(TEMOIN)


func _afficher_terrain3d() -> void:
	# Témoin : s'il est encore là au prochain lancement, c'est que le jeu a planté ici.
	var f := FileAccess.open(TEMOIN, FileAccess.WRITE)
	if f:
		f.store_string("Terrain3D en cours de démarrage")
		f.close()
	var t: Node3D = ClassDB.instantiate("Terrain3D")
	t.name = "Terrain3D"
	var m: Object = ClassDB.instantiate("Terrain3DMaterial")
	m.set("show_checkered", false)
	m.set("world_background", 0)
	t.set("material", m)
	t.set("assets", ClassDB.instantiate("Terrain3DAssets"))
	# Notre propre collision suffit.
	t.set("collision_mode", 0)
	add_child(t)
	t.top_level = true
	t.global_transform = Transform3D.IDENTITY
	var camera := get_viewport().get_camera_3d()
	if camera:
		t.call("set_camera", camera)
	var coin := global_position + Vector3(-512, 0, -512)
	t.get("data").call("import_images", [_image, null, null] as Array[Image], coin, global_position.y, 1.0)
	# Sans texture à lui, Terrain3D rallume son damier de contrôle, qui casse notre shader.
	m.set("show_checkered", false)
	m.set("shader_override", load(SHADER_TERRAIN3D))
	m.set("shader_override_enabled", true)
	var tous := _reglages()
	for nom in tous:
		m.call("set_shader_param", nom, tous[nom])
	var images := 0
	while images < 120:
		await get_tree().process_frame
		images += 1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMOIN))


## Jeu fermé normalement : rien n'a planté, on retire le témoin.
func _exit_tree() -> void:
	if rendu == "terrain3d" and FileAccess.file_exists(TEMOIN):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMOIN))


func _process(_delta: float) -> void:
	# La caméra change (à pied, en bateau) : Terrain3D doit suivre la bonne.
	if rendu == "terrain3d" and Engine.get_process_frames() % 30 == 0 and has_node("Terrain3D"):
		var camera := get_viewport().get_camera_3d()
		if camera and $Terrain3D.call("get_camera") != camera:
			$Terrain3D.call("set_camera", camera)


func bruit() -> ImageTexture:
	if _bruit == null:
		_bruit = _nuages()
	return _bruit


## Bruit doux et répétable, pour casser l'uniformité du sol.
static func _nuages() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.02
	n.fractal_octaves = 4
	var image := n.get_seamless_image(256, 256)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _reglages() -> Dictionary:
	var r := {
		"hauteurs": ImageTexture.create_from_image(_image),
		"centre": Vector2(global_position.x, global_position.z),
		"paves": load(PAVES % "BaseColor"), "paves_relief": load(PAVES % "Normal"),
		"bruit": bruit(),
	}
	var m: Image = masques.duplicate()
	m.generate_mipmaps()
	r["masques"] = ImageTexture.create_from_image(m)
	for nom in ["sable", "herbe", "terre", "roche"]:
		r[nom] = load(TEXTURES % (nom + "_couleur"))
		r[nom + "_relief"] = load(TEXTURES % (nom + "_normale"))
	r["sousbois"] = load(TEXTURES % "sousbois_couleur")
	r.merge(reglages, true)
	return r


# --- Grilles simples ---------------------------------------------------------------

func _afficher_simple() -> void:
	var m := ShaderMaterial.new()
	m.shader = SHADER_SIMPLE
	var tous := _reglages()
	for nom in tous:
		m.set_shader_parameter(nom, tous[nom])
	var grilles := []
	for n in NIVEAUX:
		grilles.append(_grille(n[0]))
	for j in range(-4, 4):
		for i in range(-4, 4):
			var bornes := _bornes(i * MORCEAU, j * MORCEAU)
			if bornes.y < -7.0:
				continue
			for k in NIVEAUX.size():
				var g := MeshInstance3D.new()
				g.mesh = grilles[k]
				g.material_override = m
				g.position = Vector3((i + 0.5) * MORCEAU, 0, (j + 0.5) * MORCEAU)
				g.custom_aabb = AABB(Vector3(-MORCEAU / 2.0, bornes.x - 4.0, -MORCEAU / 2.0), Vector3(MORCEAU, bornes.y - bornes.x + 5.0, MORCEAU))
				g.visibility_range_begin = NIVEAUX[k][1]
				g.visibility_range_end = NIVEAUX[k][2]
				if k > 0:
					g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(g)


func _bornes(x0: int, z0: int) -> Vector2:
	var bas := 1000.0
	var haut := -1000.0
	for j in range(0, MORCEAU + 1, 4):
		for i in range(0, MORCEAU + 1, 4):
			var h := altitude(x0 + i, z0 + j)
			bas = minf(bas, h)
			haut = maxf(haut, h)
	return Vector2(bas, haut)


## Grille plate de 128 m avec une jupe (COLOR.r = 1) qui descend sous les bords.
func _grille(pas: int) -> ArrayMesh:
	var n := MORCEAU / pas
	var points := PackedVector3Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			points.append(Vector3(i * pas - MORCEAU / 2.0, 0, j * pas - MORCEAU / 2.0))
			couleurs.append(Color.BLACK)
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			var b := a + n + 1
			indices.append_array([a, a + 1, b, a + 1, b + 1, b])
	var tour: Array[int] = []
	for i in n:
		tour.append(i)
	for j in n:
		tour.append(j * (n + 1) + n)
	for i in n:
		tour.append(n * (n + 1) + n - i)
	for j in n:
		tour.append((n - j) * (n + 1))
	var debut := points.size()
	for k in tour:
		points.append(points[k])
		couleurs.append(Color.RED)
	for k in tour.size():
		var s := (k + 1) % tour.size()
		indices.append_array([tour[k], debut + k, tour[s], tour[s], debut + k, debut + s])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = points
	t[Mesh.ARRAY_COLOR] = couleurs
	t[Mesh.ARRAY_INDEX] = indices
	var forme := ArrayMesh.new()
	forme.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return forme
