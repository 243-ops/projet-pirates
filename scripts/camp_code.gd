extends "res://scripts/decor_code.gd"
## Base des campements (camp_recif.gd, camp_ilot.gd) : feu de camp, vieilles toiles tendues, pose sur le sable.

static var _feu: ShaderMaterial
var _lampe: OmniLight3D
var _temps := 0.0
## Force de la lumière du feu.
var _ardeur := 3.0


func _process(delta: float) -> void:
	_temps += delta
	if _lampe:
		_lampe.light_energy = _ardeur * (1.0 + sin(_temps * 11.0) * 0.08 + sin(_temps * 17.3 + 1.0) * 0.1 + sin(_temps * 5.1) * 0.07)


func _sol(x: float, z: float) -> float:
	var g := to_global(Vector3(x, 0, z))
	var t := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * 12.0, g + Vector3.DOWN * 5.0, 1))
	return to_local(t.position).y if not t.is_empty() else 0.0


## Le foyer : pierres en rond, cendres, bûches en étoile et braises. À dessiner avec le camp (`k` = largeur du rond de pierres).
func _braises(foyer: Vector3, k: float) -> void:
	var charbon := Atelier._unie(Color(0.025, 0.022, 0.02), 0.95, 0.0)
	var cendre := Atelier._unie(Color(0.26, 0.25, 0.235), 1.0, 0.0)
	var braise := Atelier._unie(Color(1.0, 0.22, 0.03), 1.0, 0.0, 3.0)
	var bois := _bois(1.1)
	for i in 13:
		var a := TAU * i / 13.0 + _hasard.randf_range(-0.1, 0.1)
		Nature.poser(self, "rock_moss_set_02", foyer + Vector3(cos(a) * 0.78 * k, -0.03, sin(a) * 0.78 * k), _hasard.randf() * 360.0, _hasard.randf_range(0.13, 0.2), i)
	_a._tour(cendre, [Vector2(0.74, -0.02), Vector2(0.55, 0.035), Vector2(0.25, 0.08), Vector2(0, 0.09)], Transform3D(Basis.IDENTITY, foyer), 16)
	for i in 6:
		var a := TAU * i / 6.0 + _hasard.randf_range(-0.2, 0.2)
		var pied := foyer + Vector3(cos(a) * 0.56, 0.06, sin(a) * 0.56)
		var tete := foyer + Vector3(cos(a + 2.7) * 0.1, 0.42 + 0.03 * i, sin(a + 2.7) * 0.1)
		_a._tube(bois, pied, pied.lerp(tete, 0.42), 0.055, 0.052, 8)
		_a._tube(charbon, pied.lerp(tete, 0.4), tete, 0.054, 0.034, 8)
	for i in 34:
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 0.42
		var t := _hasard.randf_range(0.03, 0.065)
		_a._boite(braise if i % 3 == 0 else charbon, Vector3(t, t * 0.7, t * 1.3), _a._ici(foyer + Vector3(cos(a) * r, 0.1, sin(a) * r), Vector3(_hasard.randf(), a, 0)))


## Flammes, lumière et étincelles d'un feu de camp (`k` = 1 : grand feu).
func _flammes(foyer: Vector3, k := 1.0) -> void:
	if _feu == null:
		_feu = ShaderMaterial.new()
		_feu.shader = load("res://scenes/world/feu.gdshader")
		_feu.set_shader_parameter("bruit", Atelier._nuages())
	for i in 4:
		var vue := MeshInstance3D.new()
		var plan := QuadMesh.new()
		plan.size = Vector2(0.85, 1.0 - 0.08 * i) * k
		vue.mesh = plan
		vue.material_override = _feu
		vue.position = foyer + Vector3(cos(i * 2.4) * 0.07, 0.56 * k, sin(i * 2.4) * 0.07)
		vue.rotation.y = PI * i / 4.0
		vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vue.visibility_range_end = 120.0
		add_child(vue)
	_lampe = OmniLight3D.new()
	_lampe.light_color = Color(1.0, 0.5, 0.2)
	_lampe.omni_range = 11.0
	_lampe.omni_attenuation = 1.3
	_lampe.shadow_enabled = true
	_lampe.distance_fade_enabled = true
	_lampe.distance_fade_begin = 60.0
	_lampe.distance_fade_shadow = 25.0
	_lampe.position = foyer + Vector3(0, 0.95, 0.0)
	add_child(_lampe)
	# Étincelles.
	var e := GPUParticles3D.new()
	e.amount = 14
	e.lifetime = 1.7
	e.position = foyer + Vector3.UP * 0.4
	e.visibility_range_end = 45.0
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3(0.2, 1, 0.1)
	p.spread = 14.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0.25, 0.25, 0.1)
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.6
	e.process_material = p
	var grain := BoxMesh.new()
	grain.size = Vector3.ONE * 0.013
	grain.material = Atelier._unie(Color(1.0, 0.45, 0.1), 1.0, 0.0, 4.0)
	e.draw_pass_1 = grain
	add_child(e)


func _voile(teinte: Color, pieces := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/toile_usee.gdshader")
	m.set_shader_parameter("trame", Atelier.TISSU)
	m.set_shader_parameter("bruit", Atelier._nuages())
	m.set_shader_parameter("teinte", Vector3(teinte.r, teinte.g, teinte.b))
	m.set_shader_parameter("pieces", pieces)
	return m


## Une toile : `forme(u, v)` → position, `bord(u, v)` → Vector2(distance au bord libre, liberté au vent).
func _tendre(large: float, long: float, nu: int, nv: int, forme: Callable, bord: Callable, matiere: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			st.set_uv(Vector2(u * large, v * long))
			st.set_uv2(bord.call(u, v))
			st.add_vertex(forme.call(u, v))
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			for s in [0, 1, nu + 2, 0, nu + 2, nu + 1]:
				st.add_index(k + s)
	st.generate_normals()
	st.generate_tangents()
	var vue := MeshInstance3D.new()
	vue.mesh = st.commit()
	vue.material_override = matiere
	vue.visibility_range_end = 140.0
	add_child(vue)
	return vue
