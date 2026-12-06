extends Node3D
## Petite barre de vie qui flotte au-dessus d'un personnage ou d'un navire.
## Toujours tournée vers la caméra, et visible même derrière le décor.
## Utilisation : var barre = BarreDeVie3D.new() ; add_child(barre) ; barre.regler(vie, vie_max)

@export var largeur := 1.0
@export var couleur := Color(0.9, 0.15, 0.1)

var _maillage: QuadMesh


func _ready() -> void:
	var fond := MeshInstance3D.new()
	var maillage_fond := QuadMesh.new()
	maillage_fond.size = Vector2(largeur, largeur * 0.14)
	fond.mesh = maillage_fond
	fond.material_override = _matiere(Color(0.1, 0.05, 0.05), 0)
	add_child(fond)
	var barre := MeshInstance3D.new()
	_maillage = QuadMesh.new()
	barre.mesh = _maillage
	barre.material_override = _matiere(couleur, 1)
	add_child(barre)
	regler(1, 1)


func regler(vie: int, vie_max: int) -> void:
	if _maillage == null:
		return
	var interieur := largeur * 0.94
	var part := clampf(float(vie) / float(vie_max), 0.0, 1.0)
	_maillage.size = Vector2(interieur * part, largeur * 0.08)
	_maillage.center_offset.x = -interieur * (1.0 - part) / 2.0


func _matiere(c: Color, priorite: int) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = c
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	matiere.billboard_keep_scale = true
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.no_depth_test = true
	matiere.render_priority = priorite
	return matiere
