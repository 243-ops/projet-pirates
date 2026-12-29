@tool
extends "res://scenes/world/boutique.gd"
## Une maison à vendre : fermée par une porte et un écriteau jusqu'à l'achat chez l'agent immobilier,
## puis ouverte, avec les meubles choisis (scripts/meubles.gd) et un lit où dormir.

const Meubles := preload("res://scripts/meubles.gd")

## Clé dans scripts/logements.gd.
@export var id_logement := ""

var _ferme: Node3D
var _ameublement: Node3D


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	add_to_group("logis")
	GameState.partie_chargee.connect(actualiser)
	actualiser()


func est_achetee() -> bool:
	return GameState.drapeaux.get("logis_" + id_logement, false)


## Ouvre ou ferme la porte, et repose les meubles.
func actualiser() -> void:
	if _ferme:
		_ferme.free()
		_ferme = null
	if _ameublement:
		_ameublement.free()
		_ameublement = null
	if not est_achetee():
		_ferme = _porte_close()
		add_child(_ferme)
		return
	_ameublement = Node3D.new()
	_ameublement.name = "Ameublement"
	add_child(_ameublement)
	var kit := 10.0 if profondeur > 9.0 else (8.0 if profondeur > 7.5 else 6.0)
	var x := largeur * 0.4477 - 0.04
	var z := profondeur * (0.5 - 0.314 / kit) - 0.04
	for place in Meubles.PLACES:
		var id := Meubles.choisi(place)
		if id == "":
			continue
		var meuble := Meubles.construire(id, hauteur_murs - 0.1 - Interieur.SOL)
		var ou: Vector2 = Meubles.PLACES[place][1]
		meuble.position = Vector3(ou.x * x, Interieur.SOL, ou.y * z)
		meuble.rotation_degrees.y = Meubles.PLACES[place][2]
		if place == "lit":  # Tête contre le mur de gauche, le long du mur du fond.
			meuble.position.z += 1.0
			var lit := preload("res://scenes/world/lit.gd").new()
			lit.name = "Lit"
			lit.repos = Meubles.MEUBLES[id]["repos"]
			lit.position = Vector3(0, 0.5, 1.0)
			meuble.add_child(lit)
		_ameublement.add_child(meuble)


## Porte pleine et écriteau « À vendre ».
func _porte_close() -> Node3D:
	var n := Node3D.new()
	n.name = "PorteClose"
	var z := profondeur / 2.0 - 0.12
	var bois := preload("res://assets/materiaux/bois.tres")
	var fer := StandardMaterial3D.new()
	fer.albedo_color = Color(0.14, 0.14, 0.15)
	fer.metallic = 0.7
	fer.roughness = 0.45
	var pieces := [[Vector3(1.9, 2.75, 0.1), Vector3(0, 1.4, z), bois], [Vector3(0.05, 0.3, 0.06), Vector3(0.7, 1.25, z + 0.08), fer]]
	for y in [0.55, 2.2]:
		pieces.append([Vector3(1.8, 0.09, 0.03), Vector3(0, y, z + 0.06), fer])
	pieces.append([Vector3(0.1, 1.6, 0.1), Vector3(1.9, 0.8, profondeur / 2.0 + 0.9), bois])
	pieces.append([Vector3(1.15, 0.6, 0.06), Vector3(1.9, 1.35, profondeur / 2.0 + 0.97), bois])
	for p in pieces:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.mesh.size = p[0]
		mi.mesh.material = p[2]
		mi.position = p[1]
		n.add_child(mi)
	var texte := Label3D.new()
	texte.text = "À VENDRE\nvoir Sidonie Clédor"
	texte.font_size = 48
	texte.pixel_size = 0.0022
	texte.modulate = Color(1.0, 0.9, 0.62)
	texte.outline_size = 10
	texte.position = Vector3(1.9, 1.35, profondeur / 2.0 + 1.01)
	n.add_child(texte)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	forme.shape.size = Vector3(2.0, 2.8, 0.2)
	forme.position = Vector3(0, 1.4, z)
	corps.add_child(forme)
	n.add_child(corps)
	return n
