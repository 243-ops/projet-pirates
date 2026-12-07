extends RefCounted
## Construit un bâtiment avec les morceaux de 2 m du Medieval Village MegaKit (Quaternius) :
## murs (porte au milieu de la façade +Z), coins, toit en tuiles, pignons, cheminée.
## On construit sur la grille, puis on étire légèrement l'ensemble à la taille demandée.

const KIT := "res://assets/quaternius/village-megakit/"
## Profondeurs de toit disponibles pour chaque largeur.
const TOITS := {4: [4, 6, 8], 6: [4, 6, 8, 10, 12, 14], 8: [8, 10, 12, 14]}


static func construire(parent: Node3D, largeur: float, profondeur: float, hauteur: float, brique: bool) -> Node3D:
	# Largeur impaire en morceaux (4 ou 6 m → 2 ou 3 morceaux) : 6 m dès que possible pour centrer la porte.
	var l := 6 if largeur >= 5.0 else 4
	var p: int = TOITS[l][0]
	for v in TOITS[l]:
		if absf(v - profondeur) < absf(p - profondeur):
			p = v
	var groupe := Node3D.new()
	groupe.set_meta("genere", true)
	parent.add_child(groupe)
	groupe.scale = Vector3(largeur / l, hauteur / 3.0, profondeur / p)
	var mur := "Wall_UnevenBrick_" if brique else "Wall_Plaster_"
	var segments := l / 2
	var porte := (segments - 1) / 2
	for i in segments:
		var x := -l / 2.0 + 1.0 + 2.0 * i
		_morceau(groupe, mur + ("Door_Round" if i == porte else "Window_Wide_Round"), Vector3(x, 0, p / 2.0), 0.0)
		_morceau(groupe, mur + ("Window_Wide_Round" if i == porte else "Straight"), Vector3(x, 0, -p / 2.0), PI)
	for j in p / 2:
		var z := -p / 2.0 + 1.0 + 2.0 * j
		var cote := mur + ("Window_Thin_Round" if j % 2 == 0 else "Straight")
		_morceau(groupe, cote, Vector3(l / 2.0, 0, z), PI / 2.0)
		_morceau(groupe, cote, Vector3(-l / 2.0, 0, z), -PI / 2.0)
	for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		_morceau(groupe, "Corner_Exterior_Wood", Vector3(c.x * l / 2.0, 0, c.y * p / 2.0), 0.0)
	_morceau(groupe, "Roof_RoundTiles_%dx%d" % [l, p], Vector3(0, 3.0, 0), 0.0)
	_morceau(groupe, "Roof_Front_Brick%d" % l, Vector3(0, 3.0, p / 2.0), 0.0)
	_morceau(groupe, "Roof_Front_Brick%d" % l, Vector3(0, 3.0, -p / 2.0), PI)
	_morceau(groupe, "Prop_Chimney", Vector3(l / 4.0, 3.0, -p / 4.0), 0.0)
	return groupe


## Tour carrée de 4 m de côté (2 morceaux par face), `etages` × 3 m, toit pointu en tuiles.
static func tour(parent: Node3D, centre: Vector3, etages: int, brique: bool) -> Node3D:
	var groupe := Node3D.new()
	groupe.set_meta("genere", true)
	groupe.position = centre
	parent.add_child(groupe)
	var mur := "Wall_UnevenBrick_" if brique else "Wall_Plaster_"
	for e in etages:
		var y := 3.0 * e
		for i in 2:
			var d := -1.0 + 2.0 * i
			var fenetre := mur + ("Window_Thin_Round" if (e + i) % 2 == 1 else "Straight")
			_morceau(groupe, fenetre, Vector3(d, y, 2.0), 0.0)
			_morceau(groupe, fenetre, Vector3(-d, y, -2.0), PI)
			_morceau(groupe, fenetre, Vector3(2.0, y, -d), PI / 2.0)
			_morceau(groupe, fenetre, Vector3(-2.0, y, d), -PI / 2.0)
		for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_morceau(groupe, "Corner_Exterior_Brick", Vector3(c.x * 2.0, y, c.y * 2.0), 0.0)
	_morceau(groupe, "Roof_Tower_RoundTiles", Vector3(0, 3.0 * etages, 0), 0.0)
	# Collision simple : un bloc plein.
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(4.2, 3.0 * etages, 4.2)
	forme.shape = boite
	forme.position.y = 1.5 * etages
	corps.add_child(forme)
	groupe.add_child(corps)
	return groupe


static func _morceau(parent: Node3D, nom: String, position_locale: Vector3, angle: float) -> void:
	var scene := load(KIT + nom + ".gltf") as PackedScene
	if scene == null:
		return
	var m: Node3D = scene.instantiate()
	m.position = position_locale
	m.rotation.y = angle
	parent.add_child(m)
