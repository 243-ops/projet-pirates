extends Node3D
## La maquette d'un royaume posée sur la table du trône : relief, mer de résine, forêts, maisons, et chaque ouvrage bâti pendant le règne.
## Elle se voit dans la salle du trône et de près dans l'écran du règne (scenes/ui/table_royaume.gd).
## Relief et pays peint : fabriqués par outils/maquette_royaume.gd. Un mètre du pays = `echelle` mètre de table.

const DOSSIER := "res://assets/fabrique/maquettes/"
const DEMI := 460.0
const COTE := 1.9
## Le relief et les bâtiments sont grossis, sinon on ne verrait rien.
const RELIEF := 1.25
const GROS := 2.6
const Chantier := preload("res://scripts/chantier_regne.gd")
const Batisses := preload("res://scripts/batisses_royaume.gd")
const Royaumes := preload("res://scripts/royaumes.gd")

var id := "orvelane"
var regne: Node
var echelle := COTE / (DEMI * 2.0)
var _hauteurs: PackedFloat32Array
var _n := 0
var _poses := {}


static func creer(pays: String, suivi: Node) -> Node3D:
	var m: Node3D = load("res://scripts/maquette_royaume.gd").new()
	m.name = "Maquette"
	m.id = pays
	m.regne = suivi
	return m


func _ready() -> void:
	var relief: ArrayMesh = load(DOSSIER + id + ".res")
	_hauteurs = relief.get_meta("hauteurs")
	_n = relief.get_meta("cote")
	var terre := MeshInstance3D.new()
	terre.mesh = relief
	terre.scale = Vector3(echelle, echelle * RELIEF, echelle)
	var peinture := ShaderMaterial.new()
	peinture.shader = load("res://scenes/world/maquette.gdshader")
	peinture.set_shader_parameter("peinture", load(DOSSIER + id + ".webp"))
	var sol_du_pays: Dictionary = Royaumes.option(Royaumes.DONNEES[id], "TERRAIN", {})
	var roche: Color = sol_du_pays.get("roche_teinte", Color.WHITE)
	peinture.set_shader_parameter("roche_teinte", Vector3(roche.r, roche.g, roche.b))
	terre.material_override = peinture
	add_child(terre)
	var mer := MeshInstance3D.new()
	var nappe := PlaneMesh.new()
	nappe.size = Vector2(COTE, COTE)
	mer.mesh = nappe
	var resine := ShaderMaterial.new()
	resine.shader = load("res://scenes/world/maquette_mer.gdshader")
	mer.material_override = resine
	mer.position.y = 0.0006
	mer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mer)
	_semer_la_foret(relief.get_meta("arbres"))
	_semer_les_maisons(relief.get_meta("maisons"))
	var habit: Dictionary = Royaumes.option(Royaumes.DONNEES[id], "PALETTE", {})
	for l: Array in regne.R.MAQUETTE:
		_miniature(Batisses.creer(l[0], l[4].merged({"palette": habit})), Vector2(l[1], l[2]), l[3], l[5])
	suivre()
	regne.change.connect(suivre)


## Hauteur de la table en un point du pays.
func _altitude(x: float, z: float) -> float:
	var i := clampi(roundi((x + DEMI) / (DEMI * 2.0) * (_n - 1)), 0, _n - 1)
	var j := clampi(roundi((z + DEMI) / (DEMI * 2.0) * (_n - 1)), 0, _n - 1)
	return _hauteurs[j * _n + i]


## Un point du pays (x, z), dans le repère de la maquette.
func ici(p: Vector2) -> Vector3:
	return Vector3(p.x * echelle, maxf(_altitude(p.x, p.y), 0.0) * echelle * RELIEF, p.y * echelle)


func _semer_la_foret(arbres: PackedVector3Array) -> void:
	var houppe := SphereMesh.new()
	houppe.radius = 0.5
	houppe.height = 1.15
	houppe.radial_segments = 7
	houppe.rings = 4
	var feuille := StandardMaterial3D.new()
	feuille.vertex_color_use_as_albedo = true
	feuille.roughness = 1.0
	houppe.material = feuille
	_semer(houppe, arbres, func(k: int, a: Vector3) -> Transform3D:
		var t := a.z * 11.0 * echelle
		return Transform3D(Basis.from_euler(Vector3(0, k * 1.7, 0)).scaled(Vector3(t, t * (1.1 + 0.3 * sin(k * 2.3)), t)), ici(Vector2(a.x, a.y)) + Vector3(0, t * 0.4, 0)),
		func(k: int) -> Color: return Color(0.1, 0.17, 0.05).lerp(Color(0.2, 0.25, 0.08), 0.5 + 0.5 * sin(k * 4.1)))


func _semer_les_maisons(maisons: PackedVector3Array) -> void:
	var murs := BoxMesh.new()
	murs.size = Vector3(1, 0.7, 0.75)
	var toit := PrismMesh.new()
	toit.size = Vector3(0.9, 0.55, 1.12)
	for f: Array in [[murs, Color(0.74, 0.68, 0.56), 0.3, 0.0], [toit, Color(0.42, 0.15, 0.08), 0.92, PI / 2.0]]:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.8
		f[0].material = m
		_semer(f[0], maisons, func(k: int, a: Vector3) -> Transform3D:
			var t := minf(a.z, 7.0) * 2.1 * echelle
			return Transform3D(Basis(Vector3.UP, k * 2.4 + f[3]).scaled(Vector3.ONE * t), ici(Vector2(a.x, a.y)) + Vector3(0, t * f[2], 0)),
			func(k: int) -> Color: return f[1] * (0.85 + 0.15 * sin(k * 3.3)))


func _semer(forme: Mesh, liste: PackedVector3Array, ou: Callable, teinte: Callable) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = forme
	mm.instance_count = liste.size()
	for k in liste.size():
		mm.set_instance_transform(k, ou.call(k, liste[k]))
		mm.set_instance_color(k, teinte.call(k))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	add_child(n)


## Un vrai bâtiment du jeu, réduit : sans collisions, sans lumières.
func _miniature(batiment: Node3D, ou: Vector2, degres: float, taille := 1.0) -> Node3D:
	for genre: String in ["CollisionObject3D", "Light3D", "Label3D", "CPUParticles3D", "GPUParticles3D", "AudioStreamPlayer3D"]:
		for c in batiment.find_children("*", genre, true, false):
			c.free()
	for c: GeometryInstance3D in batiment.find_children("*", "GeometryInstance3D", true, false):
		c.visibility_range_end = 0.0
		c.visibility_range_begin = 0.0
	batiment.scale = Vector3.ONE * echelle * GROS * taille
	batiment.rotation.y = deg_to_rad(degres)
	batiment.position = ici(ou)
	add_child(batiment)
	return batiment


## Pose les ouvrages du règne qui manquent, un par image pour ne jamais figer l'écran.
func suivre() -> void:
	var roy := get_tree().current_scene.get_node_or_null("Ile_" + id)
	if roy == null:
		return
	for o: String in regne.etat()["bati"]:
		if _poses.has(o) or not roy.ouvrages.has(o):
			continue
		_poses[o] = true
		var f: Dictionary = roy.ouvrages[o]
		var p: Vector3 = f["place"]
		var n := _miniature(Chantier.assembler(f["fiche"]["pose"], null, id), Vector2(p.x, p.z), rad_to_deg(f["angle"]))
		var fini := n.scale
		n.scale = fini * 0.01
		create_tween().tween_property(n, "scale", fini, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().process_frame
		if not is_inside_tree():
			return
