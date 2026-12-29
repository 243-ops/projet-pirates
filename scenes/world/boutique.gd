@tool
extends Node3D
## Un commerce dans lequel on peut entrer : sol, murs avec une porte ouverte
## (côté +Z), fenêtres, toit, enseigne et lumière intérieure, construits en code.
## On met dedans ce qu'on veut (comptoir, PNJ…) comme enfants dans la scène.

@export var enseigne := "Boutique":
	set(valeur):
		enseigne = valeur
		_reconstruire()
@export var largeur := 9.0:
	set(valeur):
		largeur = valeur
		_reconstruire()
@export var profondeur := 7.0:
	set(valeur):
		profondeur = valeur
		_reconstruire()
@export var hauteur_murs := 3.6:
	set(valeur):
		hauteur_murs = valeur
		_reconstruire()
@export var couleur_murs := Color(0.9, 0.82, 0.66):
	set(valeur):
		couleur_murs = valeur
		_reconstruire()
@export var couleur_toit := Color(0.55, 0.25, 0.2):
	set(valeur):
		couleur_toit = valeur
		_reconstruire()
@export var couleur_lumiere := Color(1.0, 0.8, 0.55):
	set(valeur):
		couleur_lumiere = valeur
		_reconstruire()

const EPAISSEUR := 0.3
const BOIS := Color(0.42, 0.28, 0.16)


## Habiller le bâtiment avec le Medieval Village MegaKit (sinon formes CSG colorées).
@export var modulaire := true:
	set(valeur):
		modulaire = valeur
		_reconstruire()

## Quatre tours aux coins (palais).
@export var tours := false:
	set(valeur):
		tours = valeur
		_reconstruire()

## Décor intérieur (scripts/interieur.gd) : taverne, forge, herboristerie, barbier, palais, maison, agence, meubles, ou vide.
@export var ambiance := "":
	set(valeur):
		ambiance = valeur
		_reconstruire()

const Interieur := preload("res://scripts/interieur.gd")
const Batisseur := preload("res://scripts/batisseur.gd")


func _ready() -> void:
	_reconstruire()


func _reconstruire() -> void:
	if not is_inside_tree():
		return
	for enfant in get_children():
		if enfant.has_meta("genere"):
			enfant.free()

	# Plancher.
	var plancher := _boite(Vector3(largeur, 0.06, profondeur), Vector3(0, 0.03, 0), BOIS.lightened(0.2))
	plancher.use_collision = true

	# Murs : une boîte pleine, creusée à l'intérieur, avec une porte et des fenêtres.
	var murs := CSGCombiner3D.new()
	murs.use_collision = true
	_ajouter(murs)
	var plein := CSGBox3D.new()
	plein.size = Vector3(largeur, hauteur_murs, profondeur)
	plein.position.y = hauteur_murs / 2.0
	plein.material = _matiere(couleur_murs)
	murs.add_child(plein)
	var interieur := Vector3(largeur - 2.0 * EPAISSEUR, hauteur_murs + 1.0, profondeur - 2.0 * EPAISSEUR)
	_creux(murs, interieur, Vector3(0, hauteur_murs / 2.0 + 0.2, 0))
	_creux(murs, Vector3(2.0, 2.7, 1.0), Vector3(0, 1.35, profondeur / 2.0))
	for cote in [-1.0, 1.0]:
		_creux(murs, Vector3(1.3, 1.0, 1.0), Vector3(cote * largeur * 0.3, 2.0, profondeur / 2.0))
		_creux(murs, Vector3(1.0, 1.0, 1.4), Vector3(cote * largeur / 2.0, 2.0, 0))

	# Encadrement de la porte.
	for cote in [-1.0, 1.0]:
		_boite(Vector3(0.2, 2.8, 0.4), Vector3(cote * 1.1, 1.4, profondeur / 2.0), BOIS)
	_boite(Vector3(2.4, 0.25, 0.4), Vector3(0, 2.8, profondeur / 2.0), BOIS)

	# Toit en prisme : il dépasse un peu et protège l'entrée.
	var toit := CSGPolygon3D.new()
	var demi := largeur / 2.0 + 0.5
	toit.polygon = PackedVector2Array([
		Vector2(-demi, 0), Vector2(demi, 0), Vector2(0.4, largeur * 0.4), Vector2(-0.4, largeur * 0.4)])
	toit.depth = profondeur + 1.2
	toit.position = Vector3(0, hauteur_murs, toit.depth / 2.0)
	toit.material = _matiere(couleur_toit)
	toit.use_collision = true
	_ajouter(toit)
	# Plafond en bois vu de l'intérieur.
	_boite(Vector3(largeur - 0.1, 0.1, profondeur - 0.1), Vector3(0, hauteur_murs - 0.05, 0), BOIS).use_collision = true

	# Enseigne au-dessus de la porte.
	_boite(Vector3(3.6, 0.7, 0.1), Vector3(0, hauteur_murs + 0.45, profondeur / 2.0 + 0.95), BOIS.darkened(0.2))
	var texte := Label3D.new()
	texte.text = enseigne
	texte.font_size = 64
	texte.pixel_size = 0.0045
	texte.outline_size = 8
	texte.modulate = Color(1.0, 0.85, 0.45)
	texte.position = Vector3(0, hauteur_murs + 0.45, profondeur / 2.0 + 1.01)
	_ajouter(texte)

	# Lumière chaude à l'intérieur.
	var lumiere := OmniLight3D.new()
	lumiere.light_color = couleur_lumiere
	lumiere.light_energy = 1.6
	lumiere.visible = not modulaire or ambiance == ""  # sinon Interieur pose ses lampes
	lumiere.omni_range = maxf(largeur, profondeur) * 0.9
	lumiere.position = Vector3(0, hauteur_murs - 0.6, 0)
	_ajouter(lumiere)

	# Habillage en morceaux du Medieval Village MegaKit ; les formes CSG gardent les collisions.
	if modulaire:
		murs.visible = false
		toit.visible = false
		Batisseur.construire(self, largeur, profondeur, hauteur_murs, couleur_murs.get_luminance() < 0.8, Color.WHITE, ambiance != "" and ambiance != "forge")
		if tours:
			for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				Batisseur.tour(self, Vector3(c.x * (largeur / 2.0 + 1.9), 0, c.y * (profondeur / 2.0 + 1.9)), 3, true)
	if modulaire and ambiance != "":
		plancher.hide()
		_ajouter(Interieur.amenager(ambiance, largeur, profondeur, hauteur_murs, self))


func _creux(parent: Node, taille: Vector3, position_locale: Vector3) -> void:
	var creux := CSGBox3D.new()
	creux.operation = CSGShape3D.OPERATION_SUBTRACTION
	creux.size = taille
	creux.position = position_locale
	parent.add_child(creux)


func _boite(taille: Vector3, position_locale: Vector3, couleur: Color) -> CSGBox3D:
	var boite := CSGBox3D.new()
	boite.size = taille
	boite.position = position_locale
	boite.material = _matiere(couleur)
	_ajouter(boite)
	return boite


func _matiere(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	if couleur.r > couleur.b * 1.6 and couleur.get_luminance() < 0.5:
		# Couleurs de bois : vraies planches, teintées.
		matiere = preload("res://assets/materiaux/bois.tres").duplicate()
		matiere.albedo_color = Color(couleur.r * 4.0, couleur.g * 4.5, couleur.b * 4.6)
		return matiere
	matiere.albedo_color = couleur
	matiere.roughness = 0.9
	return matiere


func _ajouter(noeud: Node3D) -> void:
	noeud.set_meta("genere", true)
	add_child(noeud)
