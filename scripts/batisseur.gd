extends RefCounted
## Construit un bâtiment avec les morceaux de 2 m du Medieval Village MegaKit (Quaternius) :
## murs (porte au milieu de la façade +Z), coins, toit en tuiles, pignons, cheminée.
## On construit sur la grille, puis on étire légèrement l'ensemble à la taille demandée.

const KIT := "res://assets/quaternius/village-megakit/"
## Profondeurs de toit disponibles pour chaque largeur.
const TOITS := {4: [4, 6, 8], 6: [4, 6, 8, 10, 12, 14], 8: [8, 10, 12, 14]}

## Part de nuit (0 le jour, 1 la nuit), tenue par cycle_jour.gd.
static var nuit := 0.0
static var _vitre: StandardMaterial3D


static func construire(parent: Node3D, largeur: float, profondeur: float, hauteur: float, brique: bool, teinte := Color.WHITE, fond_plein := false, close := false) -> Node3D:
	# Largeur impaire en morceaux (4 ou 6 m → 2 ou 3 morceaux) : 6 m dès que possible pour centrer la porte.
	var l := 6 if largeur >= 5.0 else 4
	var p: int = TOITS[l][0]
	for v in TOITS[l]:
		if absf(v - profondeur) < absf(p - profondeur):
			p = v
	# Une maison haute a de vrais étages, pas des murs étirés.
	var etages := maxi(1, roundi(hauteur / 3.2))
	var faite := 3.0 * etages
	var groupe := Node3D.new()
	groupe.set_meta("genere", true)
	parent.add_child(groupe)
	groupe.scale = Vector3(largeur / l, hauteur / (3.0 * etages), profondeur / p)
	var mur := "Wall_UnevenBrick_" if brique else "Wall_Plaster_"
	var segments := l / 2
	var porte := (segments - 1) / 2
	for e in etages:
		var y := 3.0 * e
		var pan := mur if e == 0 else "Wall_Plaster_"
		for i in segments:
			var x := -l / 2.0 + 1.0 + 2.0 * i
			var devant := "Door_Round" if i == porte and e == 0 else "Window_Wide_Round"
			_morceau(groupe, pan + devant, Vector3(x, y, p / 2.0), 0.0)
			if devant == "Window_Wide_Round":
				_morceau(groupe, "Window_Wide_Round1", Vector3(x, y, p / 2.0), 0.0)
				_morceau(groupe, "WindowShutters_Wide_Round_Open", Vector3(x, y, p / 2.0), 0.0)
			elif close:
				_morceau(groupe, "DoorFrame_Round_WoodDark", Vector3(x, y, p / 2.0), 0.0)
				_morceau(groupe, "Door_%d_Round" % [1, 2, 4, 8][absi(hash(String(parent.name))) % 4], Vector3(x - 0.51, y, p / 2.0 - 0.02), 0.0)
			_morceau(groupe, pan + ("Window_Wide_Round" if i == porte and not fond_plein else "Straight"), Vector3(x, y, -p / 2.0), PI)
			if i == porte and not fond_plein:
				_morceau(groupe, "Window_Wide_Round1", Vector3(x, y, -p / 2.0), PI)
		for j in p / 2:
			var z := -p / 2.0 + 1.0 + 2.0 * j
			var cote := pan + ("Window_Thin_Round" if j % 2 == 0 else "Straight")
			for sens in [1.0, -1.0]:
				_morceau(groupe, cote, Vector3(sens * l / 2.0, y, z), sens * PI / 2.0)
				if j % 2 == 0:
					_morceau(groupe, "Window_Thin_Round1", Vector3(sens * l / 2.0, y, z), sens * PI / 2.0)
		for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_morceau(groupe, "Corner_Exterior_Wood", Vector3(c.x * l / 2.0, y, c.y * p / 2.0), 0.0)
	# Le toit 6 × 4 du pack est le seul à ne pas être centré.
	_morceau(groupe, "Roof_RoundTiles_%dx%d" % [l, p], Vector3(0, faite, -2.36 if l == 6 and p == 4 else 0.0), 0.0)
	_morceau(groupe, "Roof_Front_Brick%d" % l, Vector3(0, faite, p / 2.0), 0.0)
	_morceau(groupe, "Roof_Front_Brick%d" % l, Vector3(0, faite, -p / 2.0), PI)
	if teinte != Color.WHITE:
		_peindre(groupe, teinte)
	_morceau(groupe, "Prop_Chimney", Vector3(l / 4.0, faite, -p / 4.0), 0.0)
	_fondre(groupe)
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
			for face in [[Vector3(d, y, 2.0), 0.0], [Vector3(-d, y, -2.0), PI], [Vector3(2.0, y, -d), PI / 2.0], [Vector3(-2.0, y, d), -PI / 2.0]]:
				_morceau(groupe, fenetre, face[0], face[1])
				if (e + i) % 2 == 1:
					_morceau(groupe, "Window_Thin_Round1", face[0], face[1])
		for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_morceau(groupe, "Corner_Exterior_Brick", Vector3(c.x * 2.0, y, c.y * 2.0), 0.0)
	_morceau(groupe, "Roof_Tower_RoundTiles", Vector3(0, 3.0 * etages, 0), 0.0)
	_fondre(groupe)
	noircir(groupe, Vector3(3.3, 3.0 * etages, 3.3))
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


## Derrière les vitres : une pièce sombre, pas le ciel de l'autre côté.
static func noircir(parent: Node3D, taille: Vector3) -> void:
	var piece := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = taille
	var nuit := StandardMaterial3D.new()
	nuit.albedo_color = Color(0.13, 0.085, 0.055)
	nuit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cube.material = nuit
	piece.mesh = cube
	piece.position.y = taille.y / 2.0
	piece.set_meta("genere", true)
	parent.add_child(piece)


static func _morceau(parent: Node3D, nom: String, position_locale: Vector3, angle: float) -> void:
	var scene := load(KIT + nom + ".gltf") as PackedScene
	if scene == null:
		return
	var m: Node3D = scene.instantiate()
	m.position = position_locale
	m.rotation.y = angle
	parent.add_child(m)


## Passe les murs de plâtre à la couleur voulue.
static func _peindre(groupe: Node3D, teinte: Color) -> void:
	var peints := {}
	for m: MeshInstance3D in groupe.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var vue := m.mesh.surface_get_material(i) as BaseMaterial3D
			if vue == null or not vue.resource_name.contains("Plaster"):
				continue
			if not peints.has(vue):
				peints[vue] = vue.duplicate()
				peints[vue].albedo_color = teinte
			m.set_surface_override_material(i, peints[vue])


## Matière du kit → [genre de batisse.gdshader, texture scannée, carreaux par mètre].
const VRAIES := {"MI_Plaster": [0, "enduit", 0.4], "MI_UnevenBrick": [1, "pierre", 0.42], "MI_Brick": [1, "pierre", 0.42], "MI_RoundTiles": [2, "enduit", 1.0],
	"MI_WoodTrim": [3, "poutre", 1.0], "MI_WoodTrim_Wear": [3, "poutre", 1.0], "MI_RockTrim": [4, "pierre", 0.45]}
static var _scannees := {}


## Remplace une matière dessinée du kit par une matière scannée (partagée entre toutes les maisons).
static func _vraie_matiere(m: BaseMaterial3D) -> Material:
	if not VRAIES.has(m.resource_name):
		return m
	var cle: String = m.resource_name + str(m.albedo_color)
	if not _scannees.has(cle):
		var v: Array = VRAIES[m.resource_name]
		var s := ShaderMaterial.new()
		s.shader = preload("res://scenes/world/batisse.gdshader")
		s.resource_name = m.resource_name
		s.set_shader_parameter("genre", v[0])
		s.set_shader_parameter("teinte", m.albedo_color)
		s.set_shader_parameter("echelle", v[2])
		s.set_shader_parameter("origine", m.albedo_texture)
		s.set_shader_parameter("relief_origine", m.normal_texture)
		s.set_shader_parameter("couleur", load("res://assets/polyhaven/textures/%s_couleur.jpg" % v[1]))
		s.set_shader_parameter("relief", load("res://assets/polyhaven/textures/%s_normale.jpg" % v[1]))
		s.set_shader_parameter("taches", preload("res://assets/polyhaven/textures/enduit_couleur.jpg"))
		_scannees[cle] = s
	return _scannees[cle]


## Le verre de toutes les fenêtres : sombre le jour, éclairé de l'intérieur la nuit (cycle_jour.gd).
static func vitre() -> StandardMaterial3D:
	if _vitre == null:
		_vitre = StandardMaterial3D.new()
		_vitre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vitre.metallic = 0.3
		_vitre.roughness = 0.12
		_vitre.emission_enabled = true
		_vitre.emission = Color(1.0, 0.66, 0.3)
		eclairer_vitres(0.0)
	return _vitre


static func eclairer_vitres(n: float) -> void:
	nuit = n
	if _vitre:
		_vitre.albedo_color = Color(0.1, 0.13, 0.17, 0.5).lerp(Color(0.9, 0.6, 0.3, 0.85), n)
		_vitre.emission_energy_multiplier = 1.5 * n


## Réunit les morceaux en un seul maillage, une surface par matière : cent fois moins d'objets à dessiner.
static func _fondre(groupe: Node3D) -> void:
	var outils := {}
	var pareilles := {}  # chaque morceau du kit a sa copie de la même matière : on n'en garde qu'une
	for enfant in groupe.get_children():
		for m: MeshInstance3D in enfant.find_children("*", "MeshInstance3D", true, false) + ([enfant] if enfant is MeshInstance3D else []):
			var place := m.transform
			var n := m.get_parent()
			while n != groupe:
				place = (n as Node3D).transform * place
				n = n.get_parent()
			for i in m.mesh.get_surface_count():
				var matiere := m.get_active_material(i)
				if matiere is BaseMaterial3D and matiere.resource_name != "":
					var cle: String = matiere.resource_name + str(matiere.albedo_color)
					if matiere.resource_name == "MI_WindowGlass":
						matiere = vitre()
					elif pareilles.has(cle):
						matiere = pareilles[cle]
					else:
						pareilles[cle] = _vraie_matiere(matiere)
						matiere = pareilles[cle]
				if not outils.has(matiere):
					outils[matiere] = SurfaceTool.new()
				outils[matiere].append_from(m.mesh, i, place)
		enfant.free()
	var tout := ArrayMesh.new()
	for matiere: Material in outils:
		outils[matiere].set_material(matiere)
		outils[matiere].commit(tout)
	var vue := MeshInstance3D.new()
	vue.mesh = tout
	groupe.add_child(vue)
