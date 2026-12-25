extends Node3D
## Décor du terrain d'entraînement : barrière côté mer, mannequins de paille, râtelier d'armes,
## fanions, tonneaux et caisses. Rien ne gêne le centre ni l'arrivée des bandits.

const BOIS := preload("res://assets/materiaux/bois.tres")
const ARMES := "res://assets/quaternius/pirate-kit/"
const VILLAGE := "res://assets/quaternius/village-megakit/"
const Importe := preload("res://scripts/modele_importe.gd")

var _paille := StandardMaterial3D.new()
var _corde := StandardMaterial3D.new()


func _ready() -> void:
	_paille.albedo_color = Color(0.72, 0.55, 0.27)
	_paille.normal_enabled = true
	_paille.normal_texture = preload("res://assets/textures/tissu_normale.png")
	_paille.normal_scale = 1.6
	_paille.uv1_scale = Vector3(4, 2, 1)
	_paille.roughness = 1.0
	_corde.albedo_color = Color(0.42, 0.3, 0.17)
	_corde.roughness = 1.0
	# Barrière en arc : poteaux et deux lisses, ouverte à l'ouest (village) et à l'est (bandits).
	for arc in [[0.62, 2.35], [3.95, 5.55]]:
		var avant := Vector3.INF
		var pas := 8
		for i in pas + 1:
			var a := lerpf(arc[0], arc[1], float(i) / pas)
			var p := Vector3(cos(a), 0, sin(a)) * 10.6
			_poutre(p, p + Vector3.UP * (1.25 + 0.12 * sin(i * 2.3)), 0.085)
			if avant != Vector3.INF:
				for h in [0.5, 0.98]:
					_poutre(avant + Vector3.UP * (h + 0.03 * sin(i * 3.0)), p + Vector3.UP * (h - 0.03 * sin(i * 5.0)), 0.05)
				_mur((avant + p) / 2.0, p - avant)
			avant = p
	for i in 3:
		_mannequin(Vector3(cos(1.15 + i * 0.35), 0, sin(1.15 + i * 0.35)) * 9.0)
	_ratelier(Vector3(-5.2, 0, -7.2), 0.9)
	_fanions(Vector3(cos(3.95), 0, sin(3.95)) * 10.6, Vector3(cos(5.55), 0, sin(5.55)) * 10.6)
	for d in [["Prop_Crate", Vector3(-7.4, 0, -5.6), 0.95, 20.0], ["Prop_Crate", Vector3(-7.9, 0, -4.4), 0.8, 50.0]]:
		if ResourceLoader.exists(VILLAGE + d[0] + ".gltf"):
			_modele(VILLAGE + d[0] + ".gltf", d[1], d[2], d[3])
	_modele("res://assets/fabrique/fut.scn", Vector3(-4.0, 0, 8.6), 0.75, 0.0)


func _modele(chemin: String, p: Vector3, longueur: float, tourne: float) -> void:
	var m := Importe.new()
	m.longueur = longueur
	m.scene = load(chemin)
	m.position = p
	m.rotation.y = deg_to_rad(tourne)
	add_child(m)


func _poutre(a: Vector3, b: Vector3, r: float, matiere: Material = BOIS) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r * 0.88
	c.bottom_radius = r
	c.height = a.distance_to(b) + r
	c.radial_segments = 9
	c.rings = 1
	m.mesh = c
	m.material_override = matiere
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	add_child(m)
	return m


func _mur(centre: Vector3, sens: Vector3) -> void:
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(sens.length(), 1.1, 0.16)
	forme.shape = boite
	corps.add_child(forme)
	corps.position = centre + Vector3.UP * 0.55
	corps.rotation.y = -atan2(sens.z, sens.x)
	add_child(corps)


## Mannequin d'escrime : poteau, bras en croix, sac de paille ficelé et seau sur la tête.
func _mannequin(p: Vector3) -> void:
	var cote := Vector3(-p.z, 0, p.x).normalized()
	_poutre(p, p + Vector3.UP * 1.95, 0.06)
	_poutre(p - cote * 0.62 + Vector3.UP * 1.42, p + cote * 0.62 + Vector3.UP * 1.42, 0.045)
	for s in [[0.98, 0.27, 0.8], [1.78, 0.17, 0.38]]:
		var m := MeshInstance3D.new()
		var boule := CapsuleMesh.new()
		boule.radius = s[1]
		boule.height = s[2]
		m.mesh = boule
		m.material_override = _paille
		m.position = p + Vector3.UP * (s[0] + 0.06)
		add_child(m)
	for h in [0.86, 1.2, 1.63]:
		var t := MeshInstance3D.new()
		var tore := TorusMesh.new()
		tore.inner_radius = 0.225 if h < 1.5 else 0.10
		tore.outer_radius = tore.inner_radius + 0.055
		t.mesh = tore
		t.material_override = _corde
		t.position = p + Vector3.UP * h
		add_child(t)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = 0.28
	cylindre.height = 2.0
	forme.shape = cylindre
	corps.add_child(forme)
	corps.position = p + Vector3.UP
	add_child(corps)


func _ratelier(p: Vector3, angle: float) -> void:
	var x := Vector3(cos(angle), 0, -sin(angle))
	var z := Vector3(sin(angle), 0, cos(angle))
	for s in [-1.0, 1.0]:
		_poutre(p + x * s, p + x * s + Vector3.UP * 1.5, 0.06)
		_poutre(p + x * s + z * 0.5, p + x * s + Vector3.UP * 1.0, 0.045)
	for h in [0.55, 1.3]:
		_poutre(p - x * 1.1 + Vector3.UP * h, p + x * 1.1 + Vector3.UP * h, 0.045)
	var armes := ["Weapon_Cutlass", "Weapon_Axe", "Weapon_Sword_1", "Weapon_DoubleAxe"]
	for i in armes.size():
		var a: Node3D = load(ARMES + armes[i] + ".gltf").instantiate()
		add_child(a)
		a.position = p + x * (-0.75 + 0.5 * i) + z * 0.1 + Vector3.UP * 0.62
		a.rotation = Vector3(-0.12, angle, 0)
		a.scale = Vector3.ONE * 0.85
	_mur(p, x * 2.2)


## Guirlande de fanions entre deux mâts.
func _fanions(a: Vector3, b: Vector3) -> void:
	for p in [a, b]:
		_poutre(p, p + Vector3.UP * 3.6, 0.09)
	var couleurs := [Color(0.62, 0.13, 0.11), Color(0.9, 0.83, 0.68), Color(0.13, 0.27, 0.42)]
	var avant := a + Vector3.UP * 3.5
	var n := 22
	for i in range(1, n + 1):
		var s := float(i) / n
		var p := a.lerp(b, s) + Vector3.UP * (3.5 - 3.2 * s * (1.0 - s))
		_poutre(avant, p, 0.012, _corde)
		var f := MeshInstance3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [avant.lerp(p, 0.15), avant.lerp(p, 0.85), avant.lerp(p, 0.5) + Vector3.DOWN * 0.42 + Vector3(0, 0, 0.05)]:
			st.add_vertex(v)
		st.generate_normals()
		f.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.albedo_color = couleurs[i % 3]
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.95
		m.backlight_enabled = true
		m.backlight = couleurs[i % 3] * 0.5
		f.material_override = m
		add_child(f)
		avant = p
