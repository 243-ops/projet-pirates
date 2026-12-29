extends RefCounted
## Matières patinées des intérieurs (effet scenes/world/usure.gdshader) : vieux bois, dalles, fer forgé, laiton terni.

const TEXTURES := "res://assets/polyhaven/textures/"
const Atelier := preload("res://scripts/atelier.gd")
## Texture → [fil du bois selon u, tuiles par mètre, relief].
const SORTES := {
	"plancher": [true, 0.42, 1.4], "lambris": [true, 0.6, 1.3], "poutre": [false, 0.7, 1.2], "dalles": [true, 0.4, 1.6],
}

static var _faites := {}


## `couche` : les UV donnent la longueur en premier ; `plaque` : formes simples sans UV en mètres.
static func usee(sorte: String, teinte: Color, poli := 0.4, couche := false, plaque := false) -> ShaderMaterial:
	var cle := [sorte, teinte, poli, couche, plaque]
	if not _faites.has(cle):
		var s: Array = SORTES[sorte]
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/usure.gdshader")
		m.set_shader_parameter("couleur", load(TEXTURES + sorte + "_couleur.jpg"))
		m.set_shader_parameter("relief", load(TEXTURES + sorte + "_normale.jpg"))
		var r := TEXTURES + sorte + "_rugosite.jpg"
		m.set_shader_parameter("rugosite", load(r if ResourceLoader.exists(r) else TEXTURES + "lambris_rugosite.jpg"))
		m.set_shader_parameter("bruit", Atelier._nuages())
		m.set_shader_parameter("teinte", Vector3(teinte.r, teinte.g, teinte.b))
		m.set_shader_parameter("fil_u", s[0])
		m.set_shader_parameter("echelle", s[1])
		m.set_shader_parameter("profondeur", s[2])
		m.set_shader_parameter("poli", poli)
		m.set_shader_parameter("couche", couche)
		m.set_shader_parameter("plaque", plaque)
		_faites[cle] = m
	return _faites[cle]


## Bois sombre pour les meubles faits de formes simples (mobilier.gd, barbier).
static func bois() -> ShaderMaterial:
	return usee("poutre", Color(0.62, 0.5, 0.42), 0.5, false, true)


## Métal martelé et taché.
static func metal(couleur: Color, rugosite: float) -> StandardMaterial3D:
	var cle := [couleur, rugosite]
	if not _faites.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = couleur
		m.metallic = 0.85
		m.roughness = rugosite
		m.roughness_texture = Atelier._nuages()
		m.albedo_texture = Atelier._nuages()
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 2.3
		_faites[cle] = m
	return _faites[cle]


static func fer() -> StandardMaterial3D:
	return metal(Color(0.34, 0.32, 0.31), 0.75)


static func laiton() -> StandardMaterial3D:
	return metal(Color(0.95, 0.66, 0.3), 0.6)
