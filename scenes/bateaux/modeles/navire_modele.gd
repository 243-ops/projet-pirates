@tool
extends Node3D
## Un modèle de navire construit en code (coque, bande, mâts, voiles, canons),
## avec le nœud « Pont » (place du joueur) et les nœuds « Place1… » (équipage).
## La proue est vers -Z. Sert au brick et à la frégate.

@export var longueur := 12.0
@export var largeur := 4.2
@export var hauteur := 1.6
@export var mats := 2
@export var canons_par_cote := 2
@export var places := 5
@export var couleur_coque := Color(0.45, 0.28, 0.15)
@export var couleur_bande := Color(0.6, 0.15, 0.12)
@export var couleur_voiles := Color(0.97, 0.94, 0.85)


func _ready() -> void:
	var fond := 0.25
	var coque := CSGCombiner3D.new()
	coque.material_override = _matiere(couleur_coque)
	add_child(coque)
	_boite(coque, Vector3(largeur, hauteur, longueur), Vector3(0, 0.4, 0.5))
	var c := largeur / sqrt(2.0)
	var proue := _boite(coque, Vector3(c, hauteur, c), Vector3(0, 0.4, 0.5 - longueur / 2.0))
	proue.rotation.y = PI / 4.0
	var creux := _boite(coque, Vector3(largeur - 0.4, hauteur, longueur - 0.4), Vector3(0, fond + hauteur / 2.0, 0.5))
	creux.operation = CSGShape3D.OPERATION_SUBTRACTION
	var bande := _boite(self, Vector3(largeur + 0.06, 0.22, longueur + 0.04), Vector3(0, 0.4 + hauteur / 2.0 - 0.15, 0.5))
	bande.material = _matiere(couleur_bande)
	var vide := _boite(bande, Vector3(largeur - 0.2, 0.5, longueur - 0.2), Vector3.ZERO)
	vide.operation = CSGShape3D.OPERATION_SUBTRACTION
	# Mâts et voiles, répartis sur la longueur.
	var bois := _matiere(couleur_coque.darkened(0.3))
	for i in mats:
		var z := 0.5 - longueur * 0.3 + longueur * 0.6 * (i + 0.5) / mats
		var h := 7.5 + 1.5 * (1 - absf(i - (mats - 1) / 2.0))
		var mat := CSGCylinder3D.new()
		mat.radius = 0.16
		mat.height = h
		mat.position = Vector3(0, h / 2.0 + 0.3, z)
		mat.material = bois
		add_child(mat)
		for etage in 2:
			var voile := CSGBox3D.new()
			voile.size = Vector3(largeur * (0.95 - 0.25 * etage), 2.6 - 0.8 * etage, 0.05)
			voile.position = Vector3(0, h * (0.55 + 0.3 * etage) + 0.3, z + 0.25)
			voile.material = _matiere(couleur_voiles)
			add_child(voile)
	# Canons sur les deux flancs.
	var fer := _matiere(Color(0.12, 0.12, 0.13))
	for i in canons_par_cote:
		var z := 0.5 - longueur * 0.25 + longueur * 0.5 * (i + 0.5) / canons_par_cote
		for cote in [-1.0, 1.0]:
			var canon := CSGCylinder3D.new()
			canon.radius = 0.2
			canon.height = 1.0
			canon.rotation.z = PI / 2.0
			canon.position = Vector3(cote * (largeur / 2.0 + 0.1), 0.4 + hauteur / 2.0 + 0.1, z)
			canon.material = fer
			add_child(canon)
	# Place du joueur (à l'arrière) et de l'équipage (deux rangées).
	_marqueur("Pont", Vector3(0, fond, 0.5 + longueur / 2.0 - 1.5))
	for i in places:
		var rang := i / 2
		var cote := -1.0 if i % 2 == 0 else 1.0
		_marqueur("Place%d" % (i + 1), Vector3(cote * largeur * 0.25, fond, 0.5 - longueur / 2.0 + 2.5 + rang * 1.6))


func _boite(parent: Node, taille: Vector3, position_locale: Vector3) -> CSGBox3D:
	var boite := CSGBox3D.new()
	boite.size = taille
	boite.position = position_locale
	parent.add_child(boite)
	return boite


func _marqueur(nom_noeud: String, position_locale: Vector3) -> void:
	var marqueur := Node3D.new()
	marqueur.name = nom_noeud
	marqueur.position = position_locale
	add_child(marqueur)


func _matiere(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.roughness = 0.9
	return matiere
