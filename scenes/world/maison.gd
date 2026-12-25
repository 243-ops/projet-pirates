@tool
extends Node3D
## Une maison construite en code. Par défaut habillée avec les morceaux du Medieval Village MegaKit
## (Quaternius, voir scripts/batisseur.gd) ; sinon en formes CSG simples.
## Les murs CSG restent (invisibles) pour les collisions.
## Les couleurs et la taille se règlent dans l'inspecteur ; la porte est du côté +Z.

@export var largeur := 6.0:
	set(valeur):
		largeur = valeur
		_reconstruire()
@export var profondeur := 5.0:
	set(valeur):
		profondeur = valeur
		_reconstruire()
@export var hauteur_murs := 3.2:
	set(valeur):
		hauteur_murs = valeur
		_reconstruire()
@export var couleur_murs := Color(0.93, 0.87, 0.72):
	set(valeur):
		couleur_murs = valeur
		_reconstruire()
@export var couleur_toit := Color(0.75, 0.3, 0.22):
	set(valeur):
		couleur_toit = valeur
		_reconstruire()


## Utiliser les modèles du Medieval Village MegaKit (sinon formes CSG colorées).
@export var modulaire := true:
	set(valeur):
		modulaire = valeur
		_reconstruire()

const Batisseur := preload("res://scripts/batisseur.gd")


## Vrai : les murs de plâtre prennent couleur_murs.
@export var peinte := false


func _ready() -> void:
	_reconstruire()


func _reconstruire() -> void:
	if not is_inside_tree():
		return
	for enfant in get_children():
		if enfant.has_meta("genere"):
			enfant.free()

	var murs := _boite(Vector3(largeur, hauteur_murs, profondeur), Vector3(0, hauteur_murs / 2.0, 0), couleur_murs)
	murs.use_collision = true

	# Toit : un prisme triangulaire qui dépasse un peu des murs.
	var toit := CSGPolygon3D.new()
	var demi := largeur / 2.0 + 0.4
	toit.polygon = PackedVector2Array([Vector2(-demi, 0), Vector2(demi, 0), Vector2(0, largeur * 0.45)])
	toit.depth = profondeur + 0.8
	toit.position = Vector3(0, hauteur_murs, toit.depth / 2.0)
	toit.material = _matiere(couleur_toit)
	toit.use_collision = true
	_ajouter(toit)

	var bois := Color(0.4, 0.26, 0.15)
	_boite(Vector3(1.2, 2.1, 0.12), Vector3(0, 1.05, profondeur / 2.0 + 0.03), bois)
	var vitre := Color(0.55, 0.75, 0.9)
	for cote in [-1.0, 1.0]:
		_boite(Vector3(0.9, 0.8, 0.1), Vector3(cote * largeur * 0.3, 1.9, profondeur / 2.0 + 0.03), vitre)
		_boite(Vector3(0.1, 0.8, 0.9), Vector3(cote * (largeur / 2.0 + 0.03), 1.9, 0), vitre)
	if modulaire:
		for enfant in get_children():
			if enfant.has_meta("genere") and enfant is CSGShape3D:
				enfant.visible = false
		Batisseur.construire(self, largeur, profondeur, hauteur_murs, not peinte and couleur_murs.get_luminance() < 0.82, couleur_murs if peinte else Color.WHITE)
		# Derrière les vitres : une pièce sombre, pas le ciel de l'autre côté.
		var piece := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(largeur - 0.9, hauteur_murs, profondeur - 0.9)
		var nuit := StandardMaterial3D.new()
		nuit.albedo_color = Color(0.13, 0.085, 0.055)
		nuit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cube.material = nuit
		piece.mesh = cube
		piece.position.y = hauteur_murs / 2.0
		piece.set_meta("genere", true)
		add_child(piece)


func _boite(taille: Vector3, position_locale: Vector3, couleur: Color) -> CSGBox3D:
	var boite := CSGBox3D.new()
	boite.size = taille
	boite.position = position_locale
	boite.material = _matiere(couleur)
	_ajouter(boite)
	return boite


func _matiere(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.roughness = 0.9
	return matiere


func _ajouter(noeud: Node3D) -> void:
	noeud.set_meta("genere", true)
	add_child(noeud)
