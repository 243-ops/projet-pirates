extends "res://scripts/decor_mycelia.gd"
## Nature de Braisebec : blocs de lave au pied des pentes, arbres calcinés, éclats d'obsidienne, champs de scories, et le peu de vert
## qui repousse sur la cendre, posés d'après le plan du sol (assets/textures/braisebec_sol.png, outils/masque_braisebec.py).

const PLAN_BRAISEBEC := preload("res://assets/textures/braisebec_sol.png")
const Atelier := preload("res://scripts/atelier.gd")
const PLAN_COTE := 104.0
const LIMITE := 45.0
const BLOCS_LAVE := [["namaqualand_boulder_02", 1.5], ["rock_moss_set_01", 1.2], ["namaqualand_boulder_04", 1.5], ["rock_moss_set_02", 1.7], ["namaqualand_boulder_05", 1.6], ["rock_moss_set_01", 1.5]]

var _scories := {}


func _ready() -> void:
	add_to_group("herbe")
	_ile = get_parent().global_position
	_plage = get_parent().get_node("Plage")
	top_level = true
	global_transform = Transform3D.IDENTITY
	_plan = PLAN_BRAISEBEC.get_image()
	_zones = Lieux.zones("braisebec")
	_hasard.seed = 588
	_teintes = [Color(0.27, 0.3, 0.35), Color(0.36, 0.35, 0.36)]
	_disposer_pierres()
	_disposer_arbres()
	_disposer_obsidienne()
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	_semer_cendres()
	for cle: Array in _semis:
		var maille: Mesh = Nature.variantes(cle[0], cle[1])[cle[2]]
		Nature.semer(self, _noircir(maille) if cle[0] == "rock_moss_set_02" else maille, _semis[cle], cle[3], cle[4])
	_semis.clear()
	regler_densite(_part)


func _lave_proche(x: float, z: float, marge: float) -> bool:
	for i in 6:
		if _plage.lave(x + cos(i * TAU / 6.0) * marge, z + sin(i * TAU / 6.0) * marge) > 0.1:
			return true
	return _plage.lave(x, z) > 0.1


func _disposer_pierres() -> void:
	var liste := []
	for essai in 2200:
		if liste.size() >= 52:
			break
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 43.0
		var x := cos(a) * r
		var z := sin(a) * r
		var y := _haut(x, z)
		if plan(_plan, x, z, PLAN_COTE).r > 0.05 or _pris(x, z, 1.8) or y < 0.05 or y > 9.0 or _plage.normale(x, z).y < 0.82 or _lave_proche(x, z, 1.8):
			continue
		# Les blocs ont roulé au pied des pentes ; quelques-uns s'éparpillent sur la grève.
		var pied := _pente(x, z, 3.0) < 0.82
		if not pied and (liste.size() % 3 > 0 or y > 1.6):
			continue
		if liste.any(func(b: Array) -> bool: return Vector2(b[2] - x, b[3] - z).length() < 2.6):
			continue
		var p: Array = BLOCS_LAVE[liste.size() % BLOCS_LAVE.size()]
		var n := Nature.variantes(p[0]).size()
		liste.append([p[0], _hasard.randi() % n, x, z, 0.22, _hasard.randf() * 360.0, p[1] * _hasard.randf_range(0.5, 1.25) * (1.0 if pied else 0.7)])
	_poser_rochers(liste)


## Troncs calcinés, encore debout ou couchés par le souffle.
func _disposer_arbres() -> void:
	var modeles := []
	for k in 4:
		modeles.append(_calcine(k))
	var poses: Array[Vector2] = []
	var echecs := 0
	for essai in 2500:
		echecs += 1
		if poses.size() >= 20:
			break
		var a := _hasard.randf() * TAU
		var r := _hasard.randf_range(27.0, 41.0)
		var p := Vector2(cos(a), sin(a)) * r
		if plan(_plan, p.x, p.y, PLAN_COTE).r > 0.05 or _pris(p.x, p.y, 1.2) or _haut(p.x, p.y) < 0.85 or _plage.normale(p.x, p.y).y < 0.8 or _lave_proche(p.x, p.y, 1.2):
			continue
		# Par bosquets : les restes d'un petit bois.
		if poses.any(func(q: Vector2) -> bool: return p.distance_to(q) < 1.9) or (poses.size() % 4 and echecs < 120 and not poses.any(func(q: Vector2) -> bool: return p.distance_to(q) < 5.0)):
			continue
		echecs = 0
		poses.append(p)
		var k := poses.size() % 4
		var couche := poses.size() % 6 == 5
		var corps := StaticBody3D.new()
		corps.name = "ArbreCalcine"
		corps.add_to_group("modele_solide")
		var vue := MeshInstance3D.new()
		vue.mesh = modeles[k][0]
		vue.visibility_range_end = 140.0
		corps.add_child(vue)
		var forme := CollisionShape3D.new()
		var cylindre := CylinderShape3D.new()
		cylindre.radius = 0.2
		cylindre.height = modeles[k][1] * 0.8
		forme.shape = cylindre
		forme.position.y = cylindre.height / 2.0
		corps.add_child(forme)
		var base := Basis(Vector3.UP, _hasard.randf() * TAU) * Basis(Vector3.RIGHT, deg_to_rad(84.0) if couche else _hasard.randfn(0, 0.07))
		corps.transform = Transform3D(base.scaled(Vector3.ONE * _hasard.randf_range(0.75, 1.2)), _ile + Vector3(p.x, _haut(p.x, p.y) + (0.12 if couche else -0.12), p.y))
		add_child(corps, true)


## Un arbre brûlé : tronc noueux, moignons de branches, écorce de charbon, bout clair là où il a cassé.
func _calcine(k: int) -> Array:
	var h := RandomNumberGenerator.new()
	h.seed = 70 + k
	var a := Atelier.new()
	var outil: Node3D = load("res://scripts/decor_code.gd").new()
	var charbon: ShaderMaterial = outil._pierre("ecorce", Color(0.2, 0.18, 0.17), 1.1, 0.0, 0.85)
	outil.free()
	var cendre := Atelier._unie(Color(0.24, 0.2, 0.17), 0.95, 0.0)
	var haut: float = [4.6, 3.1, 5.6, 2.2][k]
	var gros: float = [0.22, 0.26, 0.24, 0.3][k]
	_membre(a, h, charbon, cendre, Vector3(0, -0.3, 0), Vector3(h.randfn(0, 0.08), 1, h.randfn(0, 0.08)), haut, gros, 3 if k != 3 else 1)
	# Racines.
	for i in 5:
		var b := TAU * i / 5.0 + h.randf()
		var d := Vector3(cos(b), 0, sin(b))
		a._tube(charbon, Vector3(0, 0.45, 0) + d * gros * 0.4, d * gros * 2.3 - Vector3.UP * 0.02, gros * 0.55, gros * 0.32, 7)
		a._tube(charbon, d * gros * 2.3 - Vector3.UP * 0.02, d * gros * 4.0 - Vector3.UP * 0.3, gros * 0.32, 0.03, 6)
	return [a._fondre(), haut]


func _membre(a: Atelier, h: RandomNumberGenerator, m: Material, coupe: Material, p: Vector3, d: Vector3, long: float, r: float, reste: int) -> void:
	var n := 6
	var part := long / n
	for i in n:
		var suite := (d + Vector3(h.randfn(0, 0.13), 0.05, h.randfn(0, 0.13))).normalized()
		var r2 := r * (0.9 if reste == 3 else 0.8)
		var q := p + suite * part
		a._tube(m, p, q, r, r2, 9 if reste == 3 else 6)
		if reste > 0 and i >= 1 and h.randf() < 0.62:
			var b := h.randf() * TAU
			var c := (Vector3(cos(b), h.randf_range(0.3, 1.1), sin(b)) + suite * 0.3).normalized()
			_membre(a, h, m, coupe, q - suite * 0.05, c, long * h.randf_range(0.16, 0.46), r2 * h.randf_range(0.35, 0.55), reste - 2)
		p = q
		d = suite
		r = r2
	# Bout éclaté.
	for i in 4 if r > 0.05 else 0:
		var b := TAU * i / 4.0
		a._tube(coupe if i % 2 else m, p + Vector3(cos(b), 0, sin(b)) * r * 0.5, p + d * h.randf_range(0.1, 0.35) + Vector3(cos(b), 0, sin(b)) * r * 0.6, r * 0.45, 0.006, 5)


## Verre volcanique : éclats aux faces nettes, plantés en gerbe basse dans la cendre.
func _disposer_obsidienne() -> void:
	var verre := StandardMaterial3D.new()
	verre.albedo_color = Color(0.016, 0.014, 0.02)
	verre.roughness = 0.16
	verre.metallic_specular = 0.75
	verre.normal_enabled = true
	verre.normal_texture = load("res://assets/polyhaven/textures/roche_normale.jpg")
	verre.normal_scale = 0.18
	verre.uv1_triplanar = true
	var posees: Array[Vector2] = []
	for essai in 900:
		if posees.size() >= 9:
			break
		var a := _hasard.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * _hasard.randf_range(29.0, 41.0)
		if plan(_plan, p.x, p.y, PLAN_COTE).r > 0.05 or _pris(p.x, p.y, 1.6) or _haut(p.x, p.y) < 0.7 or _plage.normale(p.x, p.y).y < 0.85 or posees.any(func(q: Vector2) -> bool: return p.distance_to(q) < 9.0):
			continue
		posees.append(p)
		var maille := _eclats(verre)
		var r := Nature.rocher(maille)
		r.name = "Obsidienne"
		r.add_to_group("modele_solide")
		r.transform = Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU), _ile + Vector3(p.x, _haut(p.x, p.y), p.y))
		add_child(r, true)


func _eclats(verre: Material) -> ArrayMesh:
	var a := Atelier.new()
	for i in 26:
		var grand := i < 6
		var b := _hasard.randf() * TAU
		var d := Vector3(cos(b), 0, sin(b)) * (_hasard.randf_range(0.0, 0.5) if grand else _hasard.randf_range(0.4, 1.5))
		var h := _hasard.randf_range(0.5, 1.35) if grand else _hasard.randf_range(0.05, 0.22)
		var l := h * _hasard.randf_range(0.3, 0.5)
		var axe := (Vector3.UP + d * 0.7 + Vector3(_hasard.randfn(0, 0.15), 0, _hasard.randfn(0, 0.15))).normalized()
		var t := Transform3D(Basis(Quaternion(Vector3.UP, axe)) * Basis(Vector3.UP, _hasard.randf() * TAU), d)
		# Cinq pans inégaux, tranchés en biais.
		var bas := []
		var milieu := []
		for k in 5:
			var c := TAU * k / 5.0 + _hasard.randf_range(-0.3, 0.3)
			var u := Vector3(cos(c), 0, sin(c) * 0.6) * l
			bas.append(t * (u + Vector3.DOWN * 0.2 * h))
			milieu.append(t * (u * _hasard.randf_range(0.6, 0.95) + Vector3.UP * h * _hasard.randf_range(0.4, 0.75)))
		var pointe := t * Vector3(_hasard.randf_range(-0.3, 0.3) * l, h, _hasard.randf_range(-0.2, 0.2) * l)
		for k in 5:
			var j := (k + 1) % 5
			var dehors: Vector3 = (bas[k] + bas[j]) / 2.0 - t * (Vector3.DOWN * 0.2 * h)
			a._quad(verre, [bas[k], bas[j], milieu[j], milieu[k]], dehors)
			a._quad(verre, [milieu[k], milieu[j], pointe, pointe], dehors + axe * 0.2)
	return a._fondre()


## Les mêmes cailloux, passés au feu.
func _noircir(maille: Mesh) -> Mesh:
	if not _scories.has(maille):
		var copie := maille.duplicate() as ArrayMesh
		for k in copie.get_surface_count():
			var m := copie.surface_get_material(k)
			if m is BaseMaterial3D:
				m = m.duplicate()
				m.albedo_color = Color(0.3, 0.26, 0.25)
				copie.surface_set_material(k, m)
		_scories[maille] = copie
	return _scories[maille]


func _semer_cendres() -> void:
	var pas := 0.8
	var n := int(LIMITE / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + _hasard.randf_range(-0.5, 0.5)) * pas
			var z := (j + _hasard.randf_range(-0.5, 0.5)) * pas
			var de := _hasard.randf()
			var taille := _hasard.randf_range(0.7, 1.3)
			var y := _haut(x, z)
			if y < 0.25 or y > 14.0 or x * x + z * z > LIMITE * LIMITE or _plage.normale(x, z).y < 0.74 or not _libre(x, z, -3.0) or _lave_proche(x, z, 0.7):
				continue
			var c := plan(_plan, x, z, PLAN_COTE)
			var gx := x + _ile.x
			var gz := z + _ile.z
			if c.r > 0.3:
				if de > 0.96:
					_planter("rock_moss_set_02", gx, gz, taille * 0.09, 30.0)
			elif c.g > 0.35:
				# Le vert revient par touffes : herbe d'abord, puis bruyère et fougères.
				if de < 0.34:
					_planter("grass_medium_01", gx, gz, taille * 1.7, 42.0, false, "tall")
				elif de < 0.42:
					_planter("wild_rooibos_bush", gx, gz, taille * 0.7, 55.0, true)
				elif de < 0.5:
					_planter("fern_02", gx, gz, taille * 0.95, 46.0, true)
				elif de < 0.56:
					_planter("weed_plant_02", gx, gz, taille * 1.2, 36.0)
				elif de > 0.96:
					_planter("rock_moss_set_02", gx, gz, taille * 0.24, 50.0, true)
			elif c.b > 0.35:
				if de < 0.1:
					_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.1, 0.4), 60.0, true)
				elif de > 0.99:
					_planter("dry_branches_medium_01", gx, gz, taille * 0.6, 40.0)
			elif de < 0.022:
				_planter("rock_moss_set_02", gx, gz, taille * _hasard.randf_range(0.08, 0.26), 50.0)
			elif de > 0.985:
				_planter("grass_medium_01", gx, gz, taille * 1.3, 38.0, false, "tall")
