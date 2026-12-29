extends "res://scripts/decor_depart.gd"
## Nature du Récif des Mouettes : l'aiguille et son arche (outils/aiguille.py), rochers et falaise scannés, lande sèche
## battue par le vent, posés d'après le plan du sol (assets/textures/recif_sol.png, outils/masque_recif.py).
## Toutes les positions sont dans le repère de l'île ; le nœud, lui, reste au centre du monde.

const PLAN_RECIF := preload("res://assets/textures/recif_sol.png")
const AIGUILLE := preload("res://assets/fabrique/aiguille.glb")
const LARGEUR := 80.0
const BORD := 33.0
## Modèle, morceau, x, z, enfoncement, tour (degrés), taille.
const ROCHERS := [
	# Falaise basse de la côte nord.
	["coastal_cliff_01", 0, 7.0, -31.5, 0.6, 180.0, 0.33],
	# Éboulis au pied de l'aiguille.
	["namaqualand_boulder_04", 0, -18.6, -7.0, 0.4, 20.0, 1.25], ["rock_moss_set_02", 6, -9.0, -8.6, 0.2, 60.0, 0.9], ["namaqualand_boulder_02", 0, -19.8, -15.6, 0.2, 100.0, 1.4],
	["rock_moss_set_02", 3, -11.6, -6.4, 0.1, 10.0, 1.1], ["namaqualand_boulder_05", 0, -8.6, -5.8, 0.05, 150.0, 1.0], ["boulder_01", 0, -3.2, -20.4, 0.2, 40.0, 1.0],
	["rock_moss_set_02", 0, -15.8, -18.2, 0.2, 200.0, 1.3], ["namaqualand_boulder_04", 0, -23.6, -4.0, 0.5, 250.0, 1.35], ["namaqualand_boulder_02", 0, -25.4, -1.8, 0.2, 40.0, 1.3],
	# Affleurements de la crête.
	["rock_moss_set_01", 3, 10.0, -12.5, 0.5, 30.0, 1.1], ["rock_moss_set_01", 0, 4.6, -10.6, 0.5, 120.0, 1.0], ["rock_moss_set_02", 5, 7.2, -14.6, 0.1, 0.0, 1.2],
	# Côte est et sud.
	["namaqualand_boulder_04", 0, 26.2, 0.5, 0.5, 80.0, 1.2], ["boulder_01", 0, 27.4, -2.4, 0.2, 10.0, 1.1], ["namaqualand_boulder_02", 0, 24.4, 3.4, 0.2, 160.0, 1.2],
	["namaqualand_boulder_04", 0, -12.4, 21.2, 0.5, 300.0, 1.0], ["namaqualand_boulder_05", 0, -10.4, 22.4, 0.05, 70.0, 1.2], ["rock_moss_set_02", 4, 19.2, -20.6, 0.3, 45.0, 1.4],
	["namaqualand_boulder_04", 0, 22.0, -17.6, 0.6, 190.0, 1.3],
]
## Les derniers arbres, couchés par le vent : modèle, x, z, hauteur, tour, penchant (degrés).
const PENCHES := [["island_tree_03", -1.5, -9.5, 4.4, 40.0, 19.0], ["island_tree_03", 14.5, -15.5, 3.6, 200.0, 23.0], ["tree_small_02", -20.5, 6.5, 5.0, 110.0, 16.0],
	["island_tree_03", 25.0, 6.5, 3.4, 300.0, 20.0], ["island_tree_03", -9.5, 13.5, 4.0, 10.0, 21.0]]

var _ile := Vector3.ZERO
var _plage: Node3D
var _gris := {}
## Teinte des pierres rousses, puis des autres.
var _teintes := [Color(0.58, 0.74, 0.9), Color(0.85, 0.85, 0.85)]


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_RECIF.get_image()
	_zones = Lieux.zones("recif")
	_zones[-1].z = 4.0
	_hasard.seed = 404
	# Les pierres tout de suite : la récolte et les ennemis cherchent leur place juste après.
	_dresser_aiguille()
	_poser_rochers(ROCHERS)
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_poser_penches()
	_semer_lande()
	for cle: Array in _semis:
		var v := Nature.variantes(cle[0], cle[1])
		Nature.semer(self, v[cle[2]], _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


## Hauteur du sol, calculée (même profil que plage.gd, plus la colline).
func _haut(x: float, z: float) -> float:
	var r: float = Vector2(x, z).length() + _plage._crique(atan2(z, x))
	var y := 1.0
	var profil := [Vector2(30, 1), Vector2(31.5, 0.88), Vector2(33.25, 0.45), Vector2(35, 0), Vector2(38, -0.55), Vector2(43, -1.7)]
	for i in profil.size() - 1:
		if r > profil[i].x:
			y = lerpf(profil[i].y, profil[i + 1].y, minf((r - profil[i].x) / (profil[i + 1].x - profil[i].x), 1.0))
	var reste := 900.0 - (x - 8.0) * (x - 8.0) - (z + 8.0) * (z + 8.0)
	return maxf(y, sqrt(reste) - 26.0) if reste > 0.0 else y


func _dresser_aiguille() -> void:
	var modele := AIGUILLE.instantiate()
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/aiguille.gdshader")
	m.set_shader_parameter("couleur", load("res://assets/polyhaven/textures/falaise_couleur.jpg"))
	m.set_shader_parameter("relief", load("res://assets/polyhaven/textures/falaise_normale.jpg"))
	var corps := StaticBody3D.new()
	corps.name = "Aiguille"
	corps.add_to_group("modele_solide")
	var vue := MeshInstance3D.new()
	vue.mesh = modele.find_child("Roche").mesh
	vue.material_override = m
	corps.add_child(vue)
	var forme := CollisionShape3D.new()
	forme.shape = modele.find_child("Solide").mesh.create_trimesh_shape()
	corps.add_child(forme)
	corps.position = _ile
	add_child(corps)
	modele.free()


func _poser_rochers(liste: Array) -> void:
	for b in liste:
		var maille := Nature.variantes(b[0])[b[1]]
		var r := Nature.rocher(maille)
		r.add_to_group("modele_solide")
		r.get_child(0).set_meta("roux", b[0].begins_with("namaqualand") or b[0] == "boulder_01")
		_griser(r.get_child(0))
		r.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(b[5])).scaled(Vector3.ONE * b[6]),
			_ile + Vector3(b[2], _haut(b[2], b[3]) - b[4] - maille.get_aabb().position.y * b[6], b[3]))
		add_child(r, true)


## Les scans viennent de partout : ici, toutes les pierres tirent vers le gris de l'aiguille.
func _griser(vue: MeshInstance3D) -> void:
	for k in vue.mesh.get_surface_count():
		var m := vue.mesh.surface_get_material(k) as BaseMaterial3D
		if m:
			if not _gris.has(m):
				_gris[m] = m.duplicate()
				_gris[m].albedo_color = m.albedo_color * (_teintes[0] if vue.get_meta("roux") else _teintes[1])
			vue.set_surface_override_material(k, _gris[m])


func _poser_penches() -> void:
	for a in PENCHES:
		var arbre := Nature.arbre(a[0], a[3])
		# Le vent souffle toujours du même côté (voir plante.gdshader).
		arbre.transform = Transform3D(Basis(Vector3(0.49, 0, -0.87).normalized(), deg_to_rad(a[5])) * Basis(Vector3.UP, deg_to_rad(a[4])), _ile + Vector3(a[1], _haut(a[1], a[2]) - 0.12, a[2]))
		add_child(arbre)
		var corps := StaticBody3D.new()
		var forme := CollisionShape3D.new()
		var tronc := CylinderShape3D.new()
		tronc.radius = 0.2
		tronc.height = 2.4
		forme.shape = tronc
		forme.position.y = 1.2
		corps.add_child(forme)
		arbre.add_child(corps)


func _semer_lande() -> void:
	var pas := 0.7
	var n := int(BORD / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var c := plan(_plan, x, z, LARGEUR)
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.75, 1.35)
			if c.r + c.g + c.b < 0.04 or not _libre(x, z):
				continue
			var tache := sin(x * 0.41 + 2.0 * sin(z * 0.23)) * sin(z * 0.37 + 1.7 * sin(x * 0.19))
			var gx := x + _ile.x
			var gz := z + _ile.z
			if c.r > 0.25:
				if c.r < 0.6 and de < 0.25:
					_planter("grass_medium_01", gx, gz, taille, 28.0, false, "small")
				elif de > 0.985:
					_planter("rock_moss_set_02", gx, gz, taille * 0.12, 30.0)
			elif c.b > 0.35:
				# Lande : cailloux, coussins de broussaille, touffes rases.
				if de < 0.05:
					_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.1, 0.36), 60.0, true)
				elif de < 0.13:
					_planter("wild_rooibos_bush", gx, gz, taille * 1.5, 50.0)
				elif de < 0.3:
					_planter("grass_medium_01", gx, gz, taille * 1.5, 40.0, false, "tall")
				elif tache > 0.35 and de < 0.55:
					_planter("flower_gazania", gx, gz, taille * 2.6, 36.0)
			elif c.g > 0.4:
				if de < 0.26:
					_planter("grass_medium_01", gx, gz, taille * 2.1, 44.0, false, "tall")
				elif de < 0.42:
					_planter("grass_medium_02", gx, gz, taille * 3.0, 34.0)
				elif tache > 0.3 and de < 0.8:
					_planter("flower_gazania", gx, gz, taille * 3.0, 38.0)
				elif tache < -0.35 and de < 0.62:
					_planter("wild_rooibos_bush", gx, gz, taille * 2.1, 55.0, true)
				elif de > 0.99:
					_planter("shrub_02", gx, gz, taille * 0.6, 55.0, true)
			elif de < 0.16:
				_planter("grass_medium_01", gx, gz, taille * 1.7, 42.0, false, "tall")
			elif de < 0.2:
				_planter("wild_rooibos_bush", gx, gz, taille * 1.5, 45.0)
