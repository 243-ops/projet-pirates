extends Node3D
## Gerbes d'eau à la proue d'un bateau : plus il va vite, plus ça éclabousse.

var gauche: CPUParticles3D
var droite: CPUParticles3D


func _ready() -> void:
	gauche = _gerbe(-1.0)
	droite = _gerbe(1.0)


func regler(puissance: float, longueur: float) -> void:
	puissance = clampf(puissance, 0.0, 1.2)
	for g in [gauche, droite]:
		g.emitting = puissance > 0.25
		g.initial_velocity_max = 1.5 + 3.2 * puissance
		g.position.z = -longueur * 0.40
		g.position.x = signf(g.position.x) * longueur * 0.07


func _gerbe(cote: float) -> CPUParticles3D:
	var g := CPUParticles3D.new()
	g.amount = 36
	g.lifetime = 0.8
	g.local_coords = false
	g.emitting = false
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	g.emission_box_extents = Vector3(0.1, 0.05, 0.9)
	g.direction = Vector3(cote * 1.2, 1.0, 0.1)
	g.spread = 22.0
	g.initial_velocity_min = 1.2
	g.initial_velocity_max = 3.5
	g.gravity = Vector3(0, -7.5, 0)
	g.scale_amount_min = 0.4
	g.scale_amount_max = 1.3
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.5))
	courbe.add_point(Vector2(0.4, 1.0))
	courbe.add_point(Vector2(1, 0.2))
	g.scale_amount_curve = courbe
	var maille := QuadMesh.new()
	maille.size = Vector2.ONE * 0.5
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://scripts/cycle_jour.gd")._rond_doux()
	m.albedo_color = Color(0.95, 0.98, 1.0, 0.6)
	maille.material = m
	g.mesh = maille
	g.position = Vector3(cote * 0.6, 0.15, -2.5)
	add_child(g)
	return g
