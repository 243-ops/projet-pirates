extends Node3D
## L'intérieur du barbier : fauteuil, grand miroir, étagère de flacons, bassine, serviettes
## et enseigne tournante à l'entrée. Le nœud « Fauteuil » regarde vers la porte (+Z).

const BOIS := preload("res://assets/materiaux/bois.tres")
const Tourneur := preload("res://scripts/tourneur.gd")

var _enseigne: Node3D


func _ready() -> void:
	var cuir := _matiere(Color(0.42, 0.09, 0.07), 0.45)
	var laiton := _matiere(Color(0.86, 0.62, 0.26), 0.3, 0.9)
	var tissu := _matiere(Color(0.9, 0.87, 0.8), 0.95)
	# --- Fauteuil ---
	var f := Node3D.new()
	f.name = "Fauteuil"
	f.position = Vector3(0, 0.06, -0.7)
	add_child(f)
	Tourneur.objet(f, [Vector2(0.34, 0), Vector2(0.34, 0.04), Vector2(0.12, 0.1), Vector2(0.07, 0.16), Vector2(0.07, 0.34), Vector2(0.2, 0.38)], laiton, Vector3.ZERO, 20)
	_boite(f, Vector3(0.6, 0.1, 0.56), Vector3(0, 0.42, 0.0), cuir)
	_boite(f, Vector3(0.56, 0.68, 0.1), Vector3(0, 0.8, -0.33), cuir, Vector3(-9, 0, 0))
	_boite(f, Vector3(0.62, 0.06, 0.13), Vector3(0, 1.15, -0.385), BOIS, Vector3(-9, 0, 0))
	for s in [-1.0, 1.0]:
		_boite(f, Vector3(0.09, 0.06, 0.5), Vector3(s * 0.34, 0.69, -0.03), cuir)
		_boite(f, Vector3(0.05, 0.27, 0.05), Vector3(s * 0.34, 0.54, 0.17), laiton)
		_boite(f, Vector3(0.05, 0.27, 0.05), Vector3(s * 0.34, 0.54, -0.22), laiton)
	_boite(f, Vector3(0.5, 0.04, 0.2), Vector3(0, 0.1, 0.5), BOIS, Vector3(14, 0, 0))
	# --- Mur du fond : miroir, tablette et flacons ---
	var fond := -2.98
	var miroir := _matiere(Color(0.78, 0.86, 0.9), 0.04, 1.0)
	_boite(self, Vector3(1.7, 1.3, 0.05), Vector3(-1.2, 1.95, fond), laiton)
	_boite(self, Vector3(1.54, 1.14, 0.03), Vector3(-1.2, 1.95, fond + 0.03), miroir)
	_boite(self, Vector3(2.0, 0.07, 0.42), Vector3(-1.2, 1.05, fond + 0.2), BOIS)
	_boite(self, Vector3(1.6, 0.06, 0.32), Vector3(1.3, 1.45, fond + 0.15), BOIS)
	_boite(self, Vector3(1.6, 0.06, 0.32), Vector3(1.3, 2.05, fond + 0.15), BOIS)
	var g := RandomNumberGenerator.new()
	g.seed = 7
	var teintes := [Color(0.75, 0.15, 0.2), Color(0.15, 0.4, 0.75), Color(0.2, 0.6, 0.35), Color(0.9, 0.65, 0.15), Color(0.55, 0.25, 0.65), Color(0.85, 0.85, 0.8)]
	for rang in [[1.3, 1.48], [1.3, 2.08], [-1.2, 1.085]]:
		for k in 6:
			if rang[0] < 0.0 and k in [2, 3]:
				continue
			var h := g.randf_range(0.16, 0.3)
			var r := g.randf_range(0.04, 0.065)
			var p := Vector3(rang[0] - 0.65 + 0.26 * k, rang[1], fond + 0.16)
			var verre := _matiere(teintes[(k + int(rang[1] * 10)) % 6], 0.12)
			Tourneur.objet(self, [Vector2(0, 0), Vector2(r, 0), Vector2(r, h * 0.6), Vector2(r * 0.35, h * 0.78), Vector2(r * 0.35, h), Vector2(0, h)], verre, p, 12)
			Tourneur.objet(self, [Vector2(0, 0), Vector2(r * 0.42, 0), Vector2(r * 0.42, 0.03), Vector2(0, 0.03)], BOIS, p + Vector3.UP * h, 8)
	# --- Bassine et broc, serviettes, tapis, mèches coupées ---
	_boite(self, Vector3(0.7, 0.8, 0.5), Vector3(-2.35, 0.46, -0.6), BOIS)
	Tourneur.objet(self, [Vector2(0.1, 0), Vector2(0.24, 0.1), Vector2(0.27, 0.13), Vector2(0.25, 0.13), Vector2(0.2, 0.06), Vector2(0, 0.04)], _matiere(Color(0.93, 0.93, 0.95), 0.2), Vector3(-2.35, 0.86, -0.6), 20)
	for k in 4:
		_boite(self, Vector3(0.42, 0.055, 0.3), Vector3(2.4, 0.68 + 0.058 * k, -1.2), tissu if k % 2 else _matiere(Color(0.35, 0.5, 0.62), 0.95), Vector3(0, 4.0 * k - 6.0, 0))
	_boite(self, Vector3(0.6, 0.6, 0.45), Vector3(2.4, 0.36, -1.2), BOIS)
	var tapis := Tourneur.objet(self, [Vector2(0, 0.012), Vector2(1.18, 0.012), Vector2(1.22, 0.0)], _matiere(Color(0.24, 0.3, 0.42), 1.0), Vector3(0, 0.062, -0.6), 32)
	tapis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 14:
		var meche := _boite(self, Vector3(0.1, 0.008, 0.02), Vector3(g.randf_range(-0.9, 0.9), 0.08, g.randf_range(-1.4, 0.2)), _matiere([Color(0.3, 0.17, 0.09), Color(0.75, 0.55, 0.25), Color(0.12, 0.1, 0.1)][k % 3], 0.6))
		meche.rotation.y = g.randf() * TAU
	# --- Enseigne : poteau torsadé blanc et bleu nuit, près de la porte ---
	_enseigne = Node3D.new()
	_enseigne.position = Vector3(1.75, 1.1, 3.75)
	add_child(_enseigne)
	for k in 22:
		var spire := _boite(_enseigne, Vector3(0.2, 0.045, 0.2), Vector3(0, 0.045 * k, 0), _matiere(Color(0.93, 0.9, 0.82) if (k / 3) % 2 else Color(0.12, 0.25, 0.4), 0.5))
		spire.rotation.y = 0.16 * k
	for y in [-0.08, 1.02]:
		Tourneur.objet(_enseigne, [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.05), Vector2(0.06, 0.13), Vector2(0, 0.14)], laiton, Vector3(0, y, 0), 16)
	_boite(self, Vector3(0.09, 1.05, 0.09), Vector3(1.75, 0.52, 3.75), BOIS)
	# On bute dans le fauteuil et les meubles.
	var corps := StaticBody3D.new()
	add_child(corps)
	for m in [[Vector3(0.7, 1.1, 0.7), Vector3(0, 0.6, -0.8)], [Vector3(0.7, 0.9, 0.5), Vector3(-2.35, 0.46, -0.6)], [Vector3(0.6, 0.9, 0.45), Vector3(2.4, 0.45, -1.2)], [Vector3(0.3, 2.2, 0.3), Vector3(1.75, 1.1, 3.75)]]:
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = m[0]
		c.position = m[1]
		corps.add_child(c)


func _process(delta: float) -> void:
	_enseigne.rotation.y += delta * 0.8


func _matiere(c: Color, rugosite: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugosite
	m.metallic = metal
	return m


func _boite(parent: Node, taille: Vector3, ou: Vector3, matiere: Material, tourne := Vector3.ZERO) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	b.mesh = BoxMesh.new()
	b.mesh.size = taille
	b.material_override = matiere
	b.position = ou
	b.rotation_degrees = tourne
	parent.add_child(b)
	return b
