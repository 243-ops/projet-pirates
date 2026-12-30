extends Node3D
## Le pouvoir en miniature, sous sa vraie forme : dans la main du pirate quand il le façonne,
## et autour d'elle pour ses versions rangées. `montrer(pouvoir)` le redessine.

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
## Taille des pièces par rapport au vrai tir.
const ECHELLE := 0.26

var _coeur: StandardMaterial3D
var _halo: ShaderMaterial
var _pieces := Node3D.new()
var _temps := 0.0
var _allure := 20.0
var _lourd := 1.0
## Écrasement passager après un geste (revient à 1).
var _souplesse := Vector3.ONE


func _init() -> void:
	_coeur = StandardMaterial3D.new()
	_coeur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo = ShaderMaterial.new()
	_halo.shader = preload("res://scripts/aura.gdshader")
	_halo.set_shader_parameter("force", 1.5)
	_halo.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	add_child(_pieces)


func montrer(p: Pouvoir, avec_trajet := true) -> void:
	for n in _pieces.get_children():
		n.queue_free()
	_coeur.albedo_color = p.couleur.lightened(0.55)
	_halo.set_shader_parameter("couleur", p.couleur)
	_allure = p.vitesse
	_lourd = p.taille
	var t := p.taille * ECHELLE
	var angles := [-0.45, 0.0, 0.45] if p.eventail else [0.0]
	match p.forme:
		Pouvoir.Forme.COURONNE:
			var nombre := 12 if p.eventail else 8
			for i in nombre:
				_poser(_boule(0.14 * t + 0.012), Vector3.FORWARD.rotated(Vector3.UP, TAU * i / nombre) * (0.55 * t + 0.1))
		Pouvoir.Forme.PLUIE:
			for i in (9 if p.eventail else 5):
				var d := Vector2.from_angle(i * 2.4) * (0.1 * sqrt(float(i))) * (0.5 + p.taille * 0.5)
				_poser(_capsule(0.1 * t + 0.01, 0.6 * t + 0.05), Vector3(d.x, 0.1 * sin(i * 2.0), d.y))
		_:
			for a: float in angles:
				var ou := Vector3(sin(a) * 0.34, 0.0, -absf(cos(a)) * 0.05) if p.eventail else Vector3.ZERO
				var maille: Mesh = _boule(0.4 * t)
				var tour := Vector3.ZERO
				if p.forme == Pouvoir.Forme.LANCE:
					maille = _capsule(0.13 * t + 0.008, 1.9 * t + 0.1)
					tour = Vector3(-PI / 2.0 + 0.35, -a, 0.0)
				elif p.forme == Pouvoir.Forme.VAGUE:
					maille = _croissant(1.25 * t + 0.05, 0.42 * t + 0.02)
					tour = Vector3(0.0, -a, 0.0)
				_poser(maille, ou, tour, 0.62 if p.eventail else 1.0)
	if avec_trajet:
		_tracer_trajet(p)
		_ajouter_grains(p)


## Un geste vient de le changer : il s'étire ou s'aplatit, puis reprend sa forme.
func bousculer(forme: Vector3) -> void:
	_souplesse = forme


func animer(delta: float) -> void:
	_temps += delta
	_souplesse = _souplesse.lerp(Vector3.ONE, 1.0 - exp(-7.0 * delta))
	# Lourd : il gronde et tremble lentement. Rapide : il frémit et tourne vite.
	var frisson := 0.03 * _lourd * sin(_temps * 9.0 / _lourd) + 0.02 * sin(_temps * _allure * 1.4)
	_pieces.scale = _souplesse * (1.0 + frisson)
	_pieces.rotation.z = 0.05 * sin(_temps * _allure * 0.25)


func _poser(maille: Mesh, ou: Vector3, tour := Vector3.ZERO, echelle := 1.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = maille
	m.material_override = _coeur
	m.position = ou
	m.rotation = tour
	m.scale = Vector3.ONE * echelle
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var h := MeshInstance3D.new()
	h.mesh = maille
	h.material_override = _halo
	h.scale = Vector3.ONE * 1.6
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(h)
	_pieces.add_child(m)


## Le chemin que prendra le tir, en petits points : tout droit, en S, qui revient, ou en cercle.
func _tracer_trajet(p: Pouvoir) -> void:
	for i in 9:
		var f := (i + 1) / 9.0
		var ou := Vector3(0, 0, -0.25 - 0.75 * f)
		match p.trajectoire:
			Pouvoir.Trajectoire.CHERCHEUSE:
				ou.x = 0.16 * sin(f * TAU)
			Pouvoir.Trajectoire.RETOUR:
				ou = Vector3(0.22 * sin(f * TAU * 0.95), 0.0, -0.2 - 0.4 * (1.0 - cos(f * TAU * 0.95)))
			Pouvoir.Trajectoire.ORBITE:
				ou = Vector3(sin(f * TAU), 0.0, -cos(f * TAU)) * 0.42
		var m := MeshInstance3D.new()
		m.mesh = _boule(0.016 * (1.3 - 0.7 * f))
		m.material_override = _coeur
		m.position = ou
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pieces.add_child(m)


## Explosion : des étincelles s'échappent. Trace : des gouttes tombent.
func _ajouter_grains(p: Pouvoir) -> void:
	if not p.explose and p.trace == Pouvoir.Trace.AUCUNE:
		return
	var g := CPUParticles3D.new()
	g.mesh = _boule(0.011)
	g.material_override = _coeur
	g.amount = 14
	g.lifetime = 0.5
	g.speed_scale = 3.0
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	g.emission_sphere_radius = 0.08
	g.direction = Vector3.UP if p.explose else Vector3.DOWN
	g.spread = 180.0 if p.explose else 20.0
	g.initial_velocity_min = 0.3
	g.initial_velocity_max = 0.8
	g.gravity = Vector3.ZERO if p.explose else Vector3.DOWN
	_pieces.add_child(g)


static func _boule(rayon: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = rayon
	m.height = rayon * 2.0
	m.radial_segments = 20
	m.rings = 10
	return m


static func _capsule(rayon: float, longueur: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = rayon
	m.height = maxf(longueur, rayon * 2.0)
	m.radial_segments = 14
	return m


## Une lame d'énergie courbe, plus fine aux deux bouts.
static func _croissant(largeur: float, hauteur: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nombre := 14
	for i in nombre + 1:
		var a := lerpf(-1.05, 1.05, float(i) / nombre)
		var fin := maxf(cos(a * 1.45), 0.03)
		var centre := Vector3(sin(a) * largeur, 0.0, -cos(a) * largeur * 0.8 + largeur * 0.6)
		for k in 4:
			var o: Vector2 = [Vector2(0, 0.5), Vector2(-0.3, 0), Vector2(0, -0.5), Vector2(0.3, 0)][k]
			var dehors := Vector3(sin(a) * o.x, o.y, -cos(a) * o.x)
			st.set_normal(dehors.normalized())
			st.set_uv(Vector2(float(i) / nombre, k / 4.0))
			st.add_vertex(centre + dehors * hauteur * fin)
	for i in nombre:
		for k in 4:
			var a := i * 4 + k
			var b := i * 4 + (k + 1) % 4
			for s: int in [a, b, a + 4, b, b + 4, a + 4]:
				st.add_index(s)
	return st.commit()
