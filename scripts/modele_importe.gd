@tool
extends Node3D
## Affiche un modèle importé (.glb de Poly Haven, Kenney, Quaternius…) à la bonne taille.
## Le modèle est mis à l'échelle pour que sa plus grande longueur au sol vaille `longueur`,
## son bas est posé à y = `fond`, et les nœuds de `remplace` (formes CSG provisoires) sont cachés.

@export var scene: PackedScene:
	set(v):
		scene = v
		_construire()
@export var longueur := 4.0:
	set(v):
		longueur = v
		_construire()
@export var fond := 0.0:
	set(v):
		fond = v
		_construire()
## Rotation supplémentaire autour de Y (en degrés), pour tourner la proue du bon côté.
@export var rotation_degres := 0.0:
	set(v):
		rotation_degres = v
		_construire()
## Collision simple (boîte) autour du modèle, pour les décors sur lesquels on bute.
@export var collision := false
## Avec `collision` : suit la vraie forme du modèle (épaves, portes, maisons où l'on passe).
@export var collision_exacte := false
## Teinte qui vieillit les couleurs vives des packs (blanc = couleurs d'origine).
@export var patine := Color.WHITE
## Avec `patine` : part de couleur perdue (0 = garder, 1 = gris) et algues au ras de l'eau.
@export var gris := 0.45
@export var algues := 0.0
## Si vrai, `longueur` est la hauteur du modèle (arbres) au lieu de sa longueur au sol.
@export var par_hauteur := false
## Modèles possibles : l'un d'eux est choisi selon la position (variété sans hasard).
@export var variantes: Array[PackedScene] = []
## Nœuds à cacher (et sans collision) une fois le modèle affiché.
@export var remplace: Array[NodePath] = []

var _modele: Node3D


func _ready() -> void:
	if not variantes.is_empty() and not Engine.is_editor_hint():
		var p := global_position
		scene = variantes[absi(int(p.x * 7.0 + p.z * 13.0)) % variantes.size()]
		rotation.y += float(absi(int(p.x * 3.0 - p.z * 5.0)) % 360) * PI / 180.0
	_construire()
	if Engine.is_editor_hint():
		return
	for chemin in remplace:
		var noeud := get_node_or_null(chemin)
		if noeud is Node3D:
			noeud.visible = false
		if noeud is CSGShape3D:
			noeud.use_collision = false
	if collision and _modele:
		_ajouter_collision()


func _construire() -> void:
	if not is_inside_tree():
		return
	if _modele:
		_modele.queue_free()
		_modele = null
	if scene == null:
		return
	_modele = scene.instantiate()
	add_child(_modele)
	if patine != Color.WHITE:
		_vieillir()
	preload("res://scripts/matieres.gd").decor(_modele, scene.resource_path)
	_modele.rotation.y = deg_to_rad(rotation_degres)
	var boite := _boite(_modele, Transform3D(Basis(Vector3.UP, _modele.rotation.y), Vector3.ZERO))
	var cote: float = boite.size.y if par_hauteur else max(boite.size.x, boite.size.z)
	if cote <= 0.0:
		return
	var k := longueur / cote
	_modele.scale = Vector3.ONE * k
	var centre := boite.get_center() * k
	_modele.position = Vector3(-centre.x, fond - boite.position.y * k, -centre.z)


## Boîte englobante de tous les maillages, dans le repère du modèle.
func _boite(noeud: Node, repere: Transform3D) -> AABB:
	var resultat := AABB()
	var premier := true
	var piles: Array = [[noeud, repere]]
	while not piles.is_empty():
		var p: Array = piles.pop_back()
		var n: Node = p[0]
		var t: Transform3D = p[1]
		if n is MeshInstance3D and n.mesh:
			var b: AABB = t * n.mesh.get_aabb()
			resultat = b if premier else resultat.merge(b)
			premier = false
		for enfant in n.get_children():
			var te: Transform3D = t * enfant.transform if enfant is Node3D else t
			piles.append([enfant, te])
	return resultat


## Couleurs un peu grisées puis multipliées par la patine.
func _vieillir() -> void:
	for m in _modele.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var matiere := m.mesh.surface_get_material(i) as StandardMaterial3D
			if matiere == null:
				continue
			if matiere.albedo_texture == null:
				var copie: StandardMaterial3D = matiere.duplicate()
				var c := copie.albedo_color
				copie.albedo_color = c.lerp(Color(c.v, c.v, c.v), gris) * patine
				copie.roughness = maxf(copie.roughness, 0.8)
				m.set_surface_override_material(i, copie)
				continue
			if matiere.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or scene.resource_path.contains("megakit"):
				continue
			var use := ShaderMaterial.new()
			use.shader = preload("res://scenes/world/usure.gdshader")
			use.set_shader_parameter("motif", matiere.albedo_texture)
			use.set_shader_parameter("couleur", matiere.albedo_color)
			use.set_shader_parameter("veines", preload("res://assets/polyhaven/textures/bois_couleur.jpg"))
			use.set_shader_parameter("veines_relief", preload("res://assets/polyhaven/textures/bois_normale.jpg"))
			use.set_shader_parameter("teinte", patine)
			use.set_shader_parameter("gris", gris)
			use.set_shader_parameter("algues", algues)
			m.set_surface_override_material(i, use)


func _ajouter_collision() -> void:
	if collision_exacte:
		for m in _modele.find_children("*", "MeshInstance3D", true, false):
			var solide := StaticBody3D.new()
			solide.add_to_group("modele_solide")
			var f := CollisionShape3D.new()
			f.shape = m.mesh.create_trimesh_shape()
			solide.add_child(f)
			m.add_child(solide)
		return
	var boite := _boite(self, Transform3D.IDENTITY)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = boite.size
	forme.shape = b
	forme.position = boite.get_center()
	corps.add_child(forme)
	add_child(corps)
