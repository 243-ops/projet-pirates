extends Node3D
## Un souffle du Haut-Perchoir : colonne de vent qui porte le joueur jusqu'à `haut` (repère du monde) et l'y laisse flotter, le temps de marcher
## jusqu'au bord du piton. player.gd appelle `porter()`. `tourbillon()` = la trombe de Bise-Noire.

const RAYON := 2.2
@export var haut := 15.0
var _temps := 0.0


func _ready() -> void:
	add_to_group("souffle")
	var long := haut - global_position.y + 1.0
	var vue := tourbillon(RAYON, long, 0.42)
	add_child(vue)
	# Brins, feuilles et duvet aspirés vers le haut.
	var p := GPUParticles3D.new()
	p.amount = 46
	p.lifetime = long / 6.5
	p.preprocess = p.lifetime
	p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, long + 4.0, 8))
	p.visibility_range_end = 90.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 1.9
	m.emission_ring_inner_radius = 0.3
	m.emission_ring_height = 0.5
	m.direction = Vector3.UP
	m.spread = 4.0
	m.initial_velocity_min = 5.0
	m.initial_velocity_max = 7.5
	m.gravity = Vector3.ZERO
	m.orbit_velocity_min = 0.0
	m.angular_velocity_min = -320.0
	m.angular_velocity_max = 320.0
	m.angle_max = 360.0
	m.scale_min = 0.5
	m.scale_max = 1.3
	var couleurs := Gradient.new()
	couleurs.set_color(0, Color(0.36, 0.42, 0.14))
	couleurs.set_color(1, Color(0.85, 0.83, 0.72))
	var rampe := GradientTexture1D.new()
	rampe.gradient = couleurs
	m.color_initial_ramp = rampe
	p.process_material = m
	var brin := QuadMesh.new()
	brin.size = Vector2(0.035, 0.12)
	var matiere := StandardMaterial3D.new()
	matiere.vertex_color_use_as_albedo = true
	matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	matiere.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	brin.material = matiere
	p.draw_pass_1 = brin
	add_child(p)


## Vitesse verticale du joueur dans la colonne (inchangée s'il n'y est pas).
func porter(p: Vector3, vy: float, delta: float) -> float:
	if p.y > haut + 3.0 or p.y < global_position.y - 2.0 or Vector2(p.x - global_position.x, p.z - global_position.z).length() > RAYON:
		return vy
	return move_toward(vy, clampf((haut + 0.25 * sin(_temps * 1.7) - p.y) * 1.6, -3.0, 9.0), 46.0 * delta)


func _process(delta: float) -> void:
	_temps += delta


## Colonne d'air qui tourne : voiles pâles, presque transparents.
static func tourbillon(rayon: float, hauteur: float, force := 1.0) -> Node3D:
	var racine := Node3D.new()
	for i in 2:
		var vue := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.bottom_radius = rayon * (0.62 if i == 0 else 0.4)
		c.top_radius = rayon * (1.05 if i == 0 else 0.66)
		c.height = hauteur
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 36
		c.rings = 6
		vue.mesh = c
		vue.position.y = hauteur * 0.5
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/souffle.gdshader")
		m.set_shader_parameter("bruit", load("res://assets/textures/ecume.png"))
		m.set_shader_parameter("force", force * (1.0 if i == 0 else 0.7))
		m.set_shader_parameter("sens", 1.0 if i == 0 else 1.7)
		m.set_shader_parameter("hauteur", hauteur)
		vue.material_override = m
		vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vue.visibility_range_end = 170.0
		racine.add_child(vue)
	return racine
