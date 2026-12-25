extends Node3D
## Fontaine de la place : bassin de pierre, colonne, vasque, eau et jets.

const PIERRE := preload("res://assets/materiaux/paves.tres")


func _ready() -> void:
	# Profils tournés (rayon, hauteur) : bassin, colonne et vasque.
	_tourner([Vector2(1.62, 0), Vector2(1.62, 0.14), Vector2(1.45, 0.2), Vector2(1.42, 0.56), Vector2(1.58, 0.62), Vector2(1.58, 0.76),
		Vector2(1.52, 0.8), Vector2(1.26, 0.8), Vector2(1.2, 0.76), Vector2(1.2, 0.2), Vector2(0, 0.2)])
	_tourner([Vector2(0.42, 0.2), Vector2(0.42, 0.5), Vector2(0.24, 0.62), Vector2(0.17, 1.0), Vector2(0.2, 1.32), Vector2(0.32, 1.42),
		Vector2(0.78, 1.62), Vector2(0.82, 1.72), Vector2(0.76, 1.74), Vector2(0.3, 1.56), Vector2(0.13, 1.6), Vector2(0.1, 1.95), Vector2(0.17, 2.05), Vector2(0.1, 2.18), Vector2(0, 2.2)])
	var eau := StandardMaterial3D.new()
	eau.albedo_color = Color(0.1, 0.34, 0.38)
	eau.roughness = 0.06
	eau.normal_enabled = true
	eau.normal_texture = preload("res://assets/textures/vagues_normale.png")
	eau.normal_scale = 0.5
	for e in [[1.24, 0.66], [0.75, 1.69]]:
		var d := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = e[0]
		c.bottom_radius = e[0]
		c.height = 0.02
		d.mesh = c
		d.material_override = eau
		d.position.y = e[1]
		add_child(d)
	for i in 6:
		var a := TAU * i / 6.0
		_jet(Vector3(cos(a) * 0.78, 1.72, sin(a) * 0.78), Vector3(cos(a), 0.4, sin(a)), 0.55, 14)
	_jet(Vector3(0, 2.2, 0), Vector3.UP, 1.7, 34)


func _jet(p: Vector3, sens: Vector3, vitesse: float, nombre: int) -> void:
	var j := CPUParticles3D.new()
	var goutte := QuadMesh.new()
	goutte.size = Vector2(0.05, 0.11)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = preload("res://scripts/effets.gd").rond_doux()
	m.albedo_color = Color(0.85, 0.95, 1.0, 0.55)
	goutte.material = m
	j.mesh = goutte
	j.amount = nombre
	j.lifetime = 0.55
	j.direction = sens
	j.spread = 9.0
	j.initial_velocity_min = vitesse * 0.85
	j.initial_velocity_max = vitesse * 1.1
	j.gravity = Vector3.DOWN * 6.5
	j.visibility_range_end = 45.0
	j.position = p
	add_child(j)


func _tourner(profil: Array) -> void:
	var pierre: StandardMaterial3D = PIERRE.duplicate()
	pierre.albedo_color = Color(1.25, 1.18, 1.05)
	pierre.uv1_scale = Vector3.ONE * 0.6
	pierre.cull_mode = BaseMaterial3D.CULL_DISABLED
	preload("res://scripts/tourneur.gd").objet(self, profil, pierre, Vector3.ZERO, 28)
