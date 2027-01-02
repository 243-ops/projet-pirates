extends RefCounted
## Embellit les matières des modèles importés, une seule fois par matière (elles sont partagées) :
## - personnages : peau chaude, tissu tissé, métal, liseré de lumière ;
## - végétation : feuilles qui bougent au vent et laissent passer la lumière ;
## - rochers unis : vraie texture de roche.

const Qualite = preload("res://scripts/qualite.gd")
const TISSU := preload("res://assets/textures/tissu_normale.png")
const T := "res://assets/textures/tissus/"
## Tissus des tenues : taille d'un motif (mètres), relief, rugosité.
const ETOFFES := {
	"lin": {"clair": preload(T + "lin_clair.png"), "normale": preload(T + "lin_normale.png"), "motif": 0.27, "relief": 0.9, "rugosite": 0.92, "plis": true},
	"laine": {"clair": preload(T + "laine_clair.png"), "normale": preload(T + "laine_normale.png"), "motif": 0.2, "relief": 0.7, "rugosite": 0.96, "plis": true},
	"cuir": {"clair": preload(T + "cuir_clair.png"), "normale": preload(T + "cuir_normale.png"), "motif": 0.3, "relief": 1.0, "rugosite": 0.52, "plis": false},
	"cheveux": {"clair": preload(T + "cheveux_clair.png"), "normale": preload(T + "cheveux_normale.png"), "motif": 0.16, "relief": 0.8, "rugosite": 0.48, "plis": false},
}
const PLIS_CLAIR := preload(T + "plis_clair.png")
const PLIS_NORMALE := preload(T + "plis_normale.png")
const FEUILLAGE := preload("res://scenes/world/feuillage.gdshader")
const VERT := ["Leaves", "Grass", "Flowers", "Plant", "leaf", "grass"]

static var _vues := {}
static var _feuilles := {}


static func personnage(racine: Node) -> void:
	if racine.scene_file_path.begins_with(CORPS):
		_corps(racine, racine.scene_file_path.trim_prefix(CORPS).get_slice("/", 0))
		return
	for m in racine.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var matiere := m.mesh.surface_get_material(i) as StandardMaterial3D
			if matiere == null:
				continue
			# Les modèles passés par import_lisse.gd ont des UV en mètres et des creux assombris.
			var lisse: bool = m.mesh is ArrayMesh and m.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0
			var etoffe := _etoffe(matiere.resource_name.to_lower(), String(m.name)) if lisse else ""
			if _vues.has(matiere):
				# La même matière sert à la chaussure et au pantalon : une copie pour chaque tissu.
				if _vues[matiere] == etoffe:
					continue
				var copie: StandardMaterial3D = _vues.get([matiere, etoffe], null)
				if copie == null:
					copie = matiere.duplicate()
					if copie.albedo_texture in [ETOFFES["lin"]["clair"], ETOFFES["laine"]["clair"], ETOFFES["cuir"]["clair"]]:
						_tisser(copie, etoffe)
					_vues[[matiere, etoffe]] = copie
					_vues[copie] = etoffe
				m.mesh.surface_set_material(i, copie)
				continue
			_vues[matiere] = etoffe
			_habiller(matiere, String(m.name) if lisse else "", etoffe)


# --- Personnages réalistes (assets/corps, fabriqués par outils/personnages) ---------

const CORPS := "res://assets/corps/"
## Début du nom de la matière → étoffe, relief, rugosité ; la couleur vient du modèle.
const SORTES := {
	"Lin": ["lin", 0.75, 0.93], "Toile": ["lin", 1.0, 0.9], "Laine": ["laine", 0.7, 0.96], "Velours": ["laine", 0.4, 0.82],
	"Paille": ["lin", 1.4, 0.85], "Cuir": ["cuir", 0.9, 0.55], "Corde": ["laine", 1.2, 0.95],
}
static var _neuves := {}


## Donne aux maillages d'un personnage les matières partagées du jeu.
static func _corps(racine: Node, sexe: String) -> void:
	for m: MeshInstance3D in racine.find_children("*", "MeshInstance3D", true, false):
		var zone := "tete" if String(m.name).ends_with("Head") else "corps"
		for i in m.mesh.get_surface_count():
			var origine := m.mesh.surface_get_material(i) as StandardMaterial3D
			if origine == null or origine.has_meta("corps"):
				continue
			var nom := origine.resource_name
			var cle := "%s/%s/%s" % [sexe, zone, nom] if nom == "Skin" else nom
			if not _neuves.has(cle):
				_neuves[cle] = _matiere_du_corps(nom, origine.albedo_color, sexe, zone)
			m.mesh.surface_set_material(i, _neuves[cle])


static func _image(nom: String) -> Texture2D:
	return load(CORPS + "textures/" + nom)


static func _matiere_du_corps(nom: String, couleur: Color, sexe: String, zone: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nom
	m.set_meta("corps", true)
	m.albedo_color = couleur
	m.vertex_color_use_as_albedo = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match nom:
		"Skin":
			m.albedo_texture = _image("%s_%s_teinte.webp" % [zone, sexe])
			m.normal_enabled = true
			m.normal_texture = _image("%s_%s_relief.webp" % [zone, sexe])
			m.normal_scale = 1.5
			var orm := _image("%s_%s_orm.webp" % [zone, sexe])
			m.ao_enabled = true
			m.ao_texture = orm
			m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.ao_light_affect = 0.35
			m.roughness_texture = orm
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			m.roughness = 1.0
			m.metallic_specular = 0.42
			# Pores : un relief très fin répété, mélangé au relief de la peau par la transparence de « demi_grain ».
			m.detail_enabled = true
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.detail_albedo = _image("demi_grain.png")
			m.detail_normal = _image("pores_relief.webp")
			m.uv2_scale = Vector3.ONE * (9.0 if zone == "tete" else 14.0)
			# La lumière qui traverse la peau oblige la carte graphique à préparer deux fois tous les objets du monde :
			# seulement si le jeu est lancé avec les graphismes élevés.
			Qualite.lire()
			m.subsurf_scatter_enabled = Qualite.niveau >= 2
			m.subsurf_scatter_strength = 0.22
			m.subsurf_scatter_skin_mode = true
		"Eye", "Iris":
			m.albedo_texture = _image("oeil_blanc.webp" if nom == "Eye" else "oeil_iris.webp")
			m.vertex_color_use_as_albedo = false
			m.roughness = 0.12
			m.metallic_specular = 0.6
			m.clearcoat_enabled = true
			m.clearcoat_roughness = 0.03
		"Hair", "Hair_Dessous", "Sourcils":
			m.albedo_texture = _image("meches.png")
			m.normal_enabled = true
			m.normal_texture = _image("meches_relief.png")
			m.normal_scale = 0.8
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.55 if nom != "Sourcils" else 0.9
			m.anisotropy_enabled = nom != "Sourcils"
			m.anisotropy = 0.5
			m.metallic_specular = 0.22 if nom != "Sourcils" else 0.05
		"Cils":
			m.roughness = 0.6
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"Gold", "Gold_Chapeau", "Metal", "Metal_Dark":
			m.metallic = 0.9
			m.roughness = 0.34
		_:
			var sorte: Array = SORTES.get(nom.get_slice("_", 0), SORTES["Lin"])
			_tisser(m, sorte[0])
			m.normal_scale = sorte[1]
			m.roughness = sorte[2]
			m.detail_enabled = false
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if nom.begins_with("Velours"):
				m.rim_enabled = true
				m.rim = 0.7
				m.rim_tint = 0.9
	return m


## Tissu d'une pièce d'après le nom de sa matière et la partie du corps.
static func _etoffe(nom: String, partie: String) -> String:
	if partie.contains("Head"):
		# Têtes sans chapeau : ces couleurs sont des cheveux.
		if not partie.begins_with("Farmer") and nom in ["white", "pink", "red", "red_dark"]:
			return "cheveux"
		if nom == "brown":
			return "oeil"
		if nom == "darkbrown":
			return "cheveux" if partie.begins_with("Worker") else "laine"
	if partie.contains("Feet") or (nom.contains("brown") and not nom.contains("light") and not partie.contains("Legs")):
		return "cuir"
	for mot in ["black", "suit", "tie", "purple", "grey", "darkblue", "red_dark"]:
		if nom.contains(mot):
			return "laine"
	return "lin"


## Pose un tissu en photo ; les UV du maillage sont en mètres.
static func _tisser(m: StandardMaterial3D, sorte: String) -> void:
	var e: Dictionary = ETOFFES[sorte]
	m.albedo_texture = e["clair"]
	m.normal_enabled = true
	m.normal_texture = e["normale"]
	m.normal_scale = e["relief"]
	m.uv1_scale = Vector3.ONE / float(e["motif"])
	m.roughness = e["rugosite"]
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.detail_enabled = e["plis"]
	if e["plis"]:
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_albedo = PLIS_CLAIR
		m.detail_normal = PLIS_NORMALE


## partie : nom du maillage s'il a été lissé à l'import, sinon "".
static func _habiller(m: StandardMaterial3D, partie: String, etoffe: String) -> void:
	var nom := m.resource_name.to_lower()
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.6
	m.vertex_color_use_as_albedo = partie != ""
	if nom.contains("skin"):
		# Peau hâlée : plus de rouge, un peu de lumière au travers.
		m.albedo_color = Color(m.albedo_color.r * 1.04, m.albedo_color.g * 0.86, m.albedo_color.b * 0.8)
		m.roughness = 0.58
		m.rim = 0.12
		m.backlight_enabled = true
		m.backlight = Color(0.08, 0.03, 0.02)
	elif nom.contains("metal") or nom.contains("gold") or nom.contains("earring"):
		m.metallic = 0.85
		m.roughness = 0.32
	elif etoffe == "oeil" or (nom.contains("eye") and not nom.contains("brow")):
		m.roughness = 0.08
	elif nom.contains("hair") or nom.contains("eyebrow") or nom.contains("moustache") or etoffe == "cheveux":
		m.roughness = 0.45
		m.rim = 0.6
		if partie != "" and not nom.contains("eyebrow"):
			_tisser(m, "cheveux")
	elif partie != "":
		m.rim = 0.2
		_tisser(m, etoffe)
	else:
		m.roughness = 0.88
		m.normal_enabled = true
		m.normal_texture = TISSU
		m.normal_scale = 0.35
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 9.0


## Tissu pour une pièce faite en code (chapeau, gant…), sans UV en mètres : projection par les trois côtés.
static func tissu(m: StandardMaterial3D, sorte: String) -> void:
	_tisser(m, sorte)
	m.detail_enabled = false
	m.uv1_triplanar = true


static func vegetation(racine: Node) -> void:
	for m in racine.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var matiere := m.mesh.surface_get_material(i) as StandardMaterial3D
			if matiere == null or not VERT.any(func(mot): return matiere.resource_name.contains(mot)):
				continue
			if not _feuilles.has(matiere):
				var f := ShaderMaterial.new()
				f.shader = FEUILLAGE
				f.set_shader_parameter("couleur", matiere.albedo_color)
				f.set_shader_parameter("motif", matiere.albedo_texture)
				f.set_shader_parameter("decoupe", matiere.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
				_feuilles[matiere] = f
			m.set_surface_override_material(i, _feuilles[matiere])


static func rocher(racine: Node) -> void:
	for m in racine.find_children("*", "MeshInstance3D", true, false):
		m.material_override = preload("res://assets/materiaux/roche.tres")


## Planches du Pirate Kit : leur couleur unie reçoit le grain d'un vrai bois (fil dans la longueur, axe Z du monde).
static func planches(racine: Node) -> void:
	var meshes := racine.find_children("*", "MeshInstance3D", true, false)
	if racine is MeshInstance3D:
		meshes.append(racine)
	for m: MeshInstance3D in meshes:
		for i in m.mesh.get_surface_count():
			var vue := m.mesh.surface_get_material(i) as StandardMaterial3D
			if vue == null or vue.albedo_texture == null:
				continue
			if not _vues.has(vue):
				var bois: StandardMaterial3D = vue.duplicate()
				bois.albedo_color = Color(2.3, 2.2, 2.05)
				bois.detail_enabled = true
				bois.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
				bois.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
				bois.detail_albedo = preload("res://assets/polyhaven/textures/poutre_couleur.jpg")
				bois.detail_normal = preload("res://assets/polyhaven/textures/poutre_normale.jpg")
				bois.uv2_triplanar = true
				bois.uv2_world_triplanar = true
				bois.uv2_scale = Vector3(0.9, 0.9, 0.45)
				bois.normal_enabled = true
				bois.roughness = 0.9
				_vues[vue] = bois
			m.set_surface_override_material(i, _vues[vue])


## Choisit le bon traitement d'après le fichier du modèle.
static func decor(racine: Node, chemin: String) -> void:
	if chemin.contains("nature-megakit"):
		vegetation(racine)
	elif chemin.contains("Environment_Dock") or chemin.contains("Environment_House") or chemin.contains("Environment_Sawmill"):
		planches(racine)
	elif chemin.contains("Environment_Rock"):
		rocher(racine)
