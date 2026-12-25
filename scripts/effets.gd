extends RefCounted
## Effets visuels réutilisables (éclats, explosions, fumée, gerbes d'eau, poussière, coup d'épée).
## Tout est construit en code et se supprime tout seul.

const Sensations = preload("res://scripts/sensations.gd")
static var _rond: Texture2D


## Une tache ronde et douce, pour toutes les particules.
static func rond_doux() -> Texture2D:
	if _rond == null:
		_rond = preload("res://scripts/cycle_jour.gd")._rond_doux()
	return _rond


static func matiere_particule(lumineuse: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = rond_doux()
	m.vertex_color_use_as_albedo = true
	if lumineuse:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	# De près, la bouffée s'efface au lieu de boucher la vue.
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.8
	m.distance_fade_max_distance = 2.8
	return m


## Nuage de particules prêt à l'emploi (une seule fois), qui s'efface en « duree » secondes.
static func bouffee(parent: Node, lieu: Vector3, couleur: Color, nombre: int, taille: float, duree: float,
		vitesse: float, gravite: Vector3, lumineuse := false, direction := Vector3.UP, ouverture := 180.0) -> CPUParticles3D:
	var g := CPUParticles3D.new()
	g.one_shot = true
	g.explosiveness = 0.92
	g.amount = nombre
	g.lifetime = duree
	g.lifetime_randomness = 0.4
	var maille := QuadMesh.new()
	maille.size = Vector2.ONE * taille
	maille.material = matiere_particule(lumineuse)
	g.mesh = maille
	g.direction = direction
	g.spread = ouverture
	g.initial_velocity_min = vitesse * 0.35
	g.initial_velocity_max = vitesse
	g.damping_min = vitesse * 0.6
	g.damping_max = vitesse * 1.0
	g.gravity = gravite
	g.scale_amount_min = 0.6
	g.scale_amount_max = 1.3
	var courbe := Curve.new()
	courbe.max_value = 2.0
	if lumineuse:
		courbe.add_point(Vector2(0, 1.0))
		courbe.add_point(Vector2(1, 0.05))
	else:
		courbe.add_point(Vector2(0, 0.5))
		courbe.add_point(Vector2(1, 1.8))
	g.scale_amount_curve = courbe
	var degrade := Gradient.new()
	degrade.set_color(0, couleur)
	degrade.set_color(1, Color(couleur, 0.0))
	g.color_ramp = degrade
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(g)
	g.global_position = lieu
	g.emitting = true
	g.get_tree().create_timer(duree * 1.5 + 0.3).timeout.connect(g.queue_free)
	return g


## Une gerbe d'étincelles (impact d'un projectile).
static func eclat(parent: Node, position: Vector3, couleur: Color, quantite := 14, vitesse := 5.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	bouffee(parent, position, couleur.lightened(0.25) * 1.6, quantite, 0.24, 0.55, vitesse * 1.5, Vector3(0, -9, 0), true)
	bouffee(parent, position, Color(1, 1, 1, 0.9), 1, 1.0 + vitesse * 0.08, 0.14, 0.01, Vector3.ZERO, true)


## Explosion : éclair, boule de feu de la couleur du pouvoir, onde de choc, fumée, étincelles.
static func explosion(parent: Node, position: Vector3, couleur: Color, rayon: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	eclair(parent, position, couleur, 6.0, rayon * 4.0, 0.35)
	bouffee(parent, position, Color(1.0, 0.97, 0.88, 0.95), 1, rayon * 2.2, 0.16, 0.01, Vector3.ZERO, true)
	bouffee(parent, position, Color(couleur * 1.5, 0.9), 18, rayon * 0.75, 0.45, rayon * 3.2, Vector3.ZERO, true)
	bouffee(parent, position, couleur.lightened(0.4) * 1.7, 34, 0.22, 0.9, rayon * 5.0, Vector3(0, -10, 0), true)
	bouffee(parent, position, Color(0.22, 0.21, 0.22, 0.55), 12, rayon * 0.6, 1.5, rayon * 1.3, Vector3(0, 1.4, 0))
	onde(parent, position, couleur, rayon * 1.25)
	Sensations.secouer_depuis(parent, position, 0.75)


## Un éclair de lumière qui s'éteint vite.
static func eclair(parent: Node, lieu: Vector3, couleur: Color, energie: float, portee: float, duree: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = couleur.lightened(0.3)
	l.light_energy = energie
	l.omni_range = portee
	parent.add_child(l)
	l.global_position = lieu + Vector3.UP * 0.4
	var a := l.create_tween()
	a.tween_property(l, "light_energy", 0.0, duree)
	a.tween_callback(l.queue_free)


## Anneau qui s'élargit à plat.
static func onde(parent: Node, lieu: Vector3, couleur: Color, rayon: float, duree := 0.4) -> void:
	var anneau := MeshInstance3D.new()
	var tore := TorusMesh.new()
	tore.inner_radius = 0.86
	tore.outer_radius = 1.0
	tore.rings = 40
	tore.ring_segments = 6
	anneau.mesh = tore
	anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(couleur.lightened(0.3), 0.8)
	anneau.material_override = m
	parent.add_child(anneau)
	anneau.global_position = lieu
	anneau.scale = Vector3(0.2, 0.3, 0.2)
	var a := anneau.create_tween().set_parallel()
	a.tween_property(anneau, "scale", Vector3(rayon, 0.3, rayon), duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	a.tween_property(m, "albedo_color:a", 0.0, duree)
	a.chain().tween_callback(anneau.queue_free)


## Départ de canon : flamme, lumière et gros nuage de fumée vers l'avant.
static func canon(parent: Node, lieu: Vector3, direction: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	direction = direction.normalized()
	eclair(parent, lieu, Color(1.0, 0.7, 0.35), 5.0, 14.0, 0.2)
	bouffee(parent, lieu + direction * 0.4, Color(1.0, 0.72, 0.3), 14, 0.7, 0.16, 11.0, Vector3.ZERO, true, direction, 16.0)
	bouffee(parent, lieu + direction * 0.6, Color(0.86, 0.85, 0.83, 0.65), 18, 1.0, 1.9, 7.0, Vector3(0.3, 0.7, 0), false, direction, 24.0)
	Sensations.secouer_depuis(parent, lieu, 0.4, 45.0)


## Une gerbe d'eau (boulet qui tombe dans la mer) : une colonne puis un rond d'écume.
static func gerbe_eau(parent: Node, position: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := Vector3(position.x, 0.2, position.z)
	bouffee(parent, p, Color(0.93, 0.98, 1.0, 0.85), 34, 0.55, 1.1, 11.0, Vector3(0, -13, 0), false, Vector3.UP, 14.0)
	bouffee(parent, p, Color(0.93, 0.98, 1.0, 0.7), 18, 0.7, 0.8, 5.0, Vector3(0, -8, 0), false, Vector3.UP, 65.0)
	onde(parent, p, Color(0.6, 0.75, 0.8), 3.2, 0.8)


## Petite poussière sous les pieds (saut, roulade, course).
static func poussiere(parent: Node, lieu: Vector3, nombre := 5, taille := 0.35) -> void:
	if parent and parent.is_inside_tree():
		bouffee(parent, lieu + Vector3.UP * 0.1, Color(0.85, 0.76, 0.6, 0.4), nombre, taille, 0.6, 1.8, Vector3(0, 0.5, 0), false, Vector3.UP, 80.0)


## Traînée d'un coup de lame : un croissant lumineux devant le personnage.
## cote : 1 = de droite à gauche, -1 = l'inverse ; tour = coup circulaire.
static func taillade(porteur: Node3D, couleur: Color, cote := 1.0, rayon := 1.7, tour := false, inclinaison := 0.25) -> void:
	var arc := MeshInstance3D.new()
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ouverture := TAU * 0.95 if tour else deg_to_rad(165.0)
	var n := 40 if tour else 24
	for i in n:
		for k in [[i, 0], [i + 1, 0], [i, 1], [i + 1, 0], [i + 1, 1], [i, 1]]:
			var u: float = float(k[0]) / n
			var a := (u - 0.5) * ouverture
			var r: float = rayon * (1.0 if k[1] == 1 else 0.45)
			outil.set_uv(Vector2(u, k[1]))
			outil.set_normal(Vector3.UP)
			outil.add_vertex(Vector3(sin(a) * r, 0.0, -cos(a) * r))
	arc.mesh = outil.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/taillade.gdshader")
	m.set_shader_parameter("couleur", couleur)
	m.set_shader_parameter("sens", cote)
	arc.material_override = m
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	porteur.add_child(arc)
	arc.position = Vector3(0, 1.05, 0)
	arc.rotation.z = inclinaison * cote
	var anim := arc.create_tween()
	anim.tween_method(func(v: float): m.set_shader_parameter("avance", v), 0.0, 1.6, 0.26)
	anim.tween_callback(arc.queue_free)
