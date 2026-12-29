extends RefCounted
## Plantes, arbres et rochers scannés de Poly Haven (CC0), allégés par outils/nature.py.
## `variantes(nom)` donne les maillages prêts à poser (matières partagées) ; `semer()` en pose beaucoup d'un coup.

const DOSSIER := "res://assets/polyhaven/nature/"
const OBJETS := "res://assets/polyhaven/objets/"
## Chargé au premier besoin, pas en preload : le moteur se bloque s'il compile cet effet pendant qu'il
## active les effets de lumière avancés (première image du jeu).
const PLANTE := "res://scenes/world/plante.gdshader"
## Textures découpées (feuilles, herbes) : teinte. Les autres sont de l'écorce ou de la roche.
const FEUILLES := {
	"island_tree_01_leaves": Color(1.35, 1.5, 0.95), "island_tree_02_leaves": Color(1.35, 1.5, 0.95), "island_tree_03_leaves": Color(1.35, 1.5, 0.95),
	"tree_small_02_leaves": Color(1.5, 1.7, 1.1), "searsia_lucida": Color.WHITE, "shrub_02": Color(1.5, 1.7, 1.3), "wild_rooibos_bush": Color(1.35, 1.6, 1.25),
	"fern_02": Color.WHITE, "grass_medium_01": Color.WHITE, "grass_medium_02": Color.WHITE, "celandine_01": Color.WHITE,
	"flower_empodium": Color.WHITE, "flower_gazania": Color.WHITE, "weed_plant_02": Color.WHITE, "periwinkle_plant": Color.WHITE,
	"moss_01": Color(1.3, 1.45, 0.9), "shrub_sorrel_01": Color(1.7, 1.95, 1.3), "nettle_plant": Color(1.0, 1.1, 0.9),
	"sapin_branches": Color(1.25, 1.35, 1.2), "sapin_neige": Color(1.1, 1.1, 1.1),
}
## Matières dont le nom diffère de celui de la texture.
const ALIAS := {"boulder_02": "namaqualand_boulder_02", "boulder_04": "namaqualand_boulder_04"}
## Objets assombris ou réchauffés (teinte multipliée à la texture).
const TEINTES := {
	"wine_bottles_01": Color(0.1, 0.13, 0.06), "wooden_table_02": Color(0.5, 0.42, 0.36), "painted_wooden_bench": Color(0.6, 0.52, 0.45),
	"wooden_stool_01": Color(0.55, 0.46, 0.38), "round_wooden_table_01": Color(0.75, 0.68, 0.6), "jug_01": Color(0.62, 0.54, 0.42),
	"metal_jug": Color(0.6, 0.55, 0.5), "Armchair_01": Color(0.62, 0.5, 0.42), "wicker_basket_02_base": Color(0.7, 0.6, 0.5),
	"marble_bust_01": Color(0.8, 0.76, 0.7),
}
## Matières sans texture : couleur, lumière.
const UNIES := {
	"wine_clear": [Color(0.02, 0.025, 0.01), 0.0], "wine_red": [Color(0.03, 0.008, 0.006), 0.0], "label": [Color(0.42, 0.34, 0.22), 0.0],
	"wine_light": [Color(0.03, 0.02, 0.01), 0.0], "_glass": [Color(0.5, 0.3, 0.12), 0.5], "_lamp": [Color(1.0, 0.6, 0.22), 7.0],
}
const CARRE := 14.0

static var _maillages := {}
static var _matieres := {}


static func matiere(nom: String) -> Material:
	nom = ALIAS.get(nom, nom)
	if _matieres.has(nom):
		return _matieres[nom]
	for morceau: String in UNIES:
		if nom.contains(morceau) and (morceau == "label" or not ResourceLoader.exists(OBJETS + nom + "_couleur.webp")):
			var u := StandardMaterial3D.new()
			u.resource_name = nom
			u.albedo_color = UNIES[morceau][0]
			u.roughness = 0.35 if morceau != "label" else 0.95
			if UNIES[morceau][1] > 0.0:
				u.emission_enabled = true
				u.emission = UNIES[morceau][0]
				u.emission_energy_multiplier = UNIES[morceau][1]
			_matieres[nom] = u
			return u
	var dossier := OBJETS if ResourceLoader.exists(OBJETS + nom + "_couleur.webp") else DOSSIER
	var couleur: Texture2D = load(dossier + nom + "_couleur.webp")
	var relief: Texture2D = load(dossier + nom + "_normale.webp") if ResourceLoader.exists(dossier + nom + "_normale.webp") else null
	var m: Material
	if FEUILLES.has(nom) or nom == "sapin_tronc" or nom.contains("tree_") and not (nom.contains("stump") or nom.contains("dead_")):
		m = ShaderMaterial.new()
		m.shader = load(PLANTE)
		m.set_shader_parameter("couleur", couleur)
		m.set_shader_parameter("relief", relief)
		m.set_shader_parameter("feuille", FEUILLES.has(nom))
		m.set_shader_parameter("teinte", FEUILLES.get(nom, Color.WHITE))
		if nom.begins_with("sapin"):
			m.set_shader_parameter("regonfle", 0.3)
			m.set_shader_parameter("souple", 0.006)
	else:
		m = StandardMaterial3D.new()
		m.albedo_texture = couleur
		m.albedo_color = TEINTES.get(nom, Color.WHITE)
		m.normal_enabled = relief != null
		m.normal_texture = relief
		m.roughness = 0.88
		m.metallic_specular = 0.3
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if ResourceLoader.exists(dossier + nom + "_orm.webp"):  # métal, bois ferré
			var orm: Texture2D = load(dossier + nom + "_orm.webp")
			m.roughness = 1.0
			m.roughness_texture = orm
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.metallic = 0.85
			m.metallic_specular = 0.5
			m.metallic_texture = orm
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		if nom.ends_with("_flame"):  # flamme d'une bougie
			m.emission_enabled = true
			m.emission = Color(1.0, 0.62, 0.22)
			m.emission_energy_multiplier = 6.0
		if nom.ends_with("_glass"):  # verre d'une lanterne : la flamme l'éclaire
			m.emission_enabled = true
			m.emission = Color(1.0, 0.58, 0.2)
			m.emission_energy_multiplier = 1.1
			m.roughness = 0.2
	_matieres[nom] = m
	return m


## Les variantes d'un modèle, pied à l'origine, taille réelle en mètres. `filtre` : morceau de nom à garder.
static func variantes(nom: String, filtre := "") -> Array[Mesh]:
	var cle := nom + "|" + filtre
	if _maillages.has(cle):
		return _maillages[cle]
	var liste: Array[Mesh] = []
	var scene: Node = load((OBJETS if ResourceLoader.exists(OBJETS + nom + ".glb") else DOSSIER) + nom + ".glb").instantiate()
	for n: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if filtre != "" and not String(n.name).contains(filtre):
			continue
		for i in n.mesh.get_surface_count():
			var origine := n.mesh.surface_get_material(i)
			if origine and origine.resource_name.begins_with("T_"):
				n.mesh.surface_set_material(i, matiere(origine.resource_name.trim_prefix("T_").get_slice(".", 0)))
		liste.append(n.mesh)
	scene.free()
	_maillages[cle] = liste
	return liste


## Un objet scanné seul, pied à `p`, tourné de `angle` degrés.
static func poser(parent: Node3D, nom: String, p: Vector3, angle := 0.0, echelle := 1.0, k := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var liste := variantes(nom)
	m.mesh = liste[k % liste.size()]
	m.position = p
	m.rotation.y = deg_to_rad(angle)
	m.scale = Vector3.ONE * echelle
	m.visibility_range_end = 45.0 if m.mesh.get_aabb().size.length() > 0.7 else 22.0
	parent.add_child(m)
	return m


## Pose des exemplaires (repère du parent) regroupés par carrés de 14 m, cachés au-delà de `portee`.
static func semer(parent: Node3D, maille: Mesh, places: Array, portee: float, ombre := false) -> void:
	var carres := {}
	for t: Transform3D in places:
		var cle := Vector2i(floori(t.origin.x / CARRE), floori(t.origin.z / CARRE))
		if not carres.has(cle):
			carres[cle] = []
		carres[cle].append(t)
	for cle in carres:
		var liste: Array = carres[cle]
		var milieu: Vector3 = liste[0].origin
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = maille
		mm.instance_count = liste.size()
		for k in liste.size():
			var t: Transform3D = liste[k]
			t.origin -= milieu
			mm.set_instance_transform(k, t)
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.position = milieu
		m.visibility_range_end = portee
		m.set_meta("portee", portee)
		m.visibility_range_end_margin = portee * 0.12
		m.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)


## Un arbre : modèle détaillé de près, léger de loin ; les ombres viennent toujours du modèle léger.
static func arbre(nom: String, hauteur: float) -> Node3D:
	var pres := variantes(nom)[0]
	var loin := variantes(nom + "_loin")[0]
	var racine := Node3D.new()
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = pres if i == 0 else loin
		m.scale = Vector3.ONE * hauteur / pres.get_aabb().end.y
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		match i:
			0: m.visibility_range_end = 23.0
			1: m.visibility_range_begin = 23.0
			2:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				m.name = "Ombre"
				m.visibility_range_end = 48.0
		racine.add_child(m)
	return racine


## Un rocher (ou une falaise) avec sa collision exacte.
static func rocher(maille: Mesh) -> StaticBody3D:
	var corps := StaticBody3D.new()
	corps.name = "Rocher"
	var m := MeshInstance3D.new()
	m.mesh = maille
	corps.add_child(m)
	var forme := CollisionShape3D.new()
	forme.shape = maille.create_trimesh_shape()
	corps.add_child(forme)
	return corps
