extends Node3D
## Sème des décors (palmiers, herbes, fleurs, rochers… de Kenney) sur le sol d'une île.
## Le nœud doit être un enfant direct de l'île : seuls ses propres sols (CSG) reçoivent des décors,
## donc rien ne pousse sur les maisons, les pontons ou dans l'eau.
## Les points sont toujours les mêmes (graine).

## Liste de { "modele": chemin .glb, "nombre", "hauteur": Vector2(min, max), "collision": rayon (0 = aucune) }.
## Les couleurs Kenney (très turquoise sous notre ciel) sont multipliées par TEINTE pour un rendu plus naturel.
@export var decors: Array[Dictionary] = []
@export var rayon_min := 6.0
@export var rayon_max := 55.0
@export var graine := 1
## Altitude maximale (par rapport à l'île) où l'on pose des décors.
@export var altitude_max := 12.0

const TEINTE := Color(0.95, 1.0, 0.55)


func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var hasard := RandomNumberGenerator.new()
	hasard.seed = graine
	var espace := get_world_3d().direct_space_state
	for d in decors:
		var scene: PackedScene = load(d["modele"])
		if scene == null:
			continue
		var hauteur: Vector2 = d.get("hauteur", Vector2(1, 1))
		var poses := 0
		for essai in int(d["nombre"]) * 4:
			if poses >= int(d["nombre"]):
				break
			var angle := hasard.randf() * TAU
			var r := sqrt(lerpf(rayon_min * rayon_min, rayon_max * rayon_max, hasard.randf()))
			var point := global_position + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
			var requete := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 40.0, point + Vector3.DOWN * 5.0)
			var touche := espace.intersect_ray(requete)
			if touche.is_empty() or touche["normal"].y < 0.75 or touche["position"].y < 0.6 \
					or touche["position"].y > global_position.y + altitude_max:
				continue
			var sol: Object = touche["collider"]
			if not (sol is Node and (sol as Node).get_parent() == get_parent()):
				continue
			var objet := poser_modele(self, scene, hasard.randf_range(hauteur.x, hauteur.y))
			objet.global_position = touche["position"] - Vector3.UP * 0.05
			objet.rotation.y = hasard.randf() * TAU
			var rayon_collision := float(d.get("collision", 0.0))
			if rayon_collision > 0.0:
				_ajouter_collision(objet, rayon_collision)
			poses += 1


## Instancie un modèle mis à l'échelle pour faire `hauteur` mètres, posé sur son bas.
static func poser_modele(parent: Node3D, scene: PackedScene, hauteur: float, teinte := TEINTE) -> Node3D:
	var support := Node3D.new()
	parent.add_child(support)
	var modele: Node3D = scene.instantiate()
	support.add_child(modele)
	if teinte != Color.WHITE:
		_teindre(modele, teinte)
	var boite := _boite(modele, Transform3D.IDENTITY)
	if boite.size.y > 0.001:
		var echelle := hauteur / boite.size.y
		modele.scale = Vector3.ONE * echelle
		modele.position.y = -boite.position.y * echelle
	return support


## Multiplie la couleur des matériaux (copiés et partagés entre décors du même modèle).
static var _materiaux_teints: Dictionary = {}


static func _teindre(noeud: Node, teinte: Color) -> void:
	if noeud is MeshInstance3D and (noeud as MeshInstance3D).mesh != null:
		var mesh := (noeud as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if not m is StandardMaterial3D:
				continue
			if not _materiaux_teints.has(m):
				var copie: StandardMaterial3D = m.duplicate()
				var c := copie.albedo_color
				# Les verts-bleus deviennent plus jaunes ; le reste change à peine.
				var force := clampf(1.0 - absf(c.h - 0.45) * 6.0, 0.0, 1.0) if copie.albedo_texture == null else 1.0
				copie.albedo_color = c.lerp(c * teinte, force)
				_materiaux_teints[m] = copie
			(noeud as MeshInstance3D).set_surface_override_material(i, _materiaux_teints[m])
	for enfant in noeud.get_children():
		_teindre(enfant, teinte)


static func _ajouter_collision(objet: Node3D, rayon: float) -> void:
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = rayon
	cylindre.height = 3.0
	forme.shape = cylindre
	forme.position.y = 1.5
	corps.add_child(forme)
	objet.add_child(corps)


static func _boite(noeud: Node, transformation: Transform3D) -> AABB:
	var boite := AABB()
	var premiere := true
	if noeud is MeshInstance3D and (noeud as MeshInstance3D).mesh != null:
		boite = transformation * (noeud as MeshInstance3D).mesh.get_aabb()
		premiere = false
	for enfant in noeud.get_children():
		if not enfant is Node3D:
			continue
		var b := _boite(enfant, transformation * (enfant as Node3D).transform)
		if b.size == Vector3.ZERO:
			continue
		boite = b if premiere else boite.merge(b)
		premiere = false
	return boite
