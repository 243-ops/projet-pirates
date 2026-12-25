extends RefCounted
## Embellit les matières des modèles importés, une seule fois par matière (elles sont partagées) :
## - personnages : peau chaude, tissu tissé, métal, liseré de lumière ;
## - végétation : feuilles qui bougent au vent et laissent passer la lumière ;
## - rochers unis : vraie texture de roche.

const TISSU := preload("res://assets/textures/tissu_normale.png")
const FEUILLAGE := preload("res://scenes/world/feuillage.gdshader")
const VERT := ["Leaves", "Grass", "Flowers", "Plant", "leaf", "grass"]

static var _vues := {}
static var _feuilles := {}


static func personnage(racine: Node) -> void:
	for m in racine.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var matiere := m.mesh.surface_get_material(i) as StandardMaterial3D
			if matiere == null or _vues.has(matiere):
				continue
			_vues[matiere] = true
			_habiller(matiere)


static func _habiller(m: StandardMaterial3D) -> void:
	var nom := m.resource_name.to_lower()
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.6
	if nom.contains("skin"):
		# Peau hâlée : plus de rouge, un peu de lumière au travers.
		m.albedo_color = Color(m.albedo_color.r * 1.04, m.albedo_color.g * 0.86, m.albedo_color.b * 0.8)
		m.roughness = 0.55
		m.backlight_enabled = true
		m.backlight = Color(0.22, 0.06, 0.03)
	elif nom.contains("metal") or nom.contains("gold") or nom.contains("earring"):
		m.metallic = 0.85
		m.roughness = 0.32
	elif nom.contains("eye") and not nom.contains("brow"):
		m.roughness = 0.08
	elif nom.contains("hair") or nom.contains("brow") or nom.contains("moustache"):
		m.roughness = 0.45
		m.rim = 0.6
	else:
		m.roughness = 0.88
		m.normal_enabled = true
		m.normal_texture = TISSU
		m.normal_scale = 0.35
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 9.0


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


## Choisit le bon traitement d'après le fichier du modèle.
static func decor(racine: Node, chemin: String) -> void:
	if chemin.contains("nature-megakit"):
		vegetation(racine)
	elif chemin.contains("Environment_Rock"):
		rocher(racine)
