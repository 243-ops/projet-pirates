extends RefCounted
## Le « ressenti » du jeu : caméra qui tremble, bref arrêt sur un coup qui touche,
## ralenti d'une esquive parfaite, dégâts qui s'envolent, avertissement avant un coup ennemi.

static var secousse := 0.0
static var _jeton := 0


## force : 0.2 = petit choc, 0.5 = gros coup, 1 = explosion toute proche.
static func secouer(force: float) -> void:
	preload("res://scripts/reglages.gd").vibrer(clampf(force, 0.0, 1.0))
	if not preload("res://scripts/reglages.gd").valeur("secousses"):
		return
	secousse = clampf(maxf(secousse, force), 0.0, 1.0)


## Secousse affaiblie avec la distance à la caméra.
static func secouer_depuis(noeud: Node, lieu: Vector3, force: float, portee := 30.0) -> void:
	var camera := noeud.get_viewport().get_camera_3d() if noeud.is_inside_tree() else null
	if camera:
		secouer(force * clampf(1.0 - camera.global_position.distance_to(lieu) / portee, 0.0, 1.0))


## À appeler à chaque image par ce qui possède la caméra.
static func appliquer(camera: Camera3D, delta: float) -> void:
	secousse = move_toward(secousse, 0.0, 1.9 * delta)
	var f := secousse * secousse * 0.07
	var t := Time.get_ticks_msec() * 0.001
	camera.rotation = Vector3(sin(t * 47.0) + sin(t * 31.0), sin(t * 41.0 + 1.0) + sin(t * 29.0), sin(t * 37.0 + 2.0)) * f


## Le temps se fige (ou ralentit) un court instant. duree en secondes réelles.
static func arret(noeud: Node, duree := 0.06, echelle := 0.05) -> void:
	if not noeud.is_inside_tree():
		return
	_jeton += 1
	var jeton := _jeton
	Engine.time_scale = echelle
	await noeud.get_tree().create_timer(duree, true, false, true).timeout
	if jeton == _jeton:
		Engine.time_scale = 1.0


## Un nombre (ou un mot) qui jaillit et s'efface.
static func chiffre(parent: Node, lieu: Vector3, texte: String, couleur := Color.WHITE, gros := false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var e := Label3D.new()
	e.text = texte
	e.font = preload("res://assets/polices/titre.ttf")
	e.font_size = 72 if gros else 48
	e.outline_size = 18 if gros else 13
	e.outline_modulate = Color(0.08, 0.03, 0.02)
	e.modulate = couleur
	e.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	e.no_depth_test = true
	e.render_priority = 5
	e.outline_render_priority = 4
	parent.add_child(e)
	e.global_position = lieu + Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.35, 0.35))
	e.scale = Vector3.ONE * 0.4
	var a := e.create_tween()
	a.tween_property(e, "scale", Vector3.ONE * 1.25, 0.09)
	a.tween_property(e, "scale", Vector3.ONE, 0.10)
	a.parallel().tween_property(e, "position:y", e.position.y + 0.9, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	a.tween_property(e, "modulate:a", 0.0, 0.25)
	a.parallel().tween_property(e, "outline_modulate:a", 0.0, 0.25)
	a.tween_callback(e.queue_free)


## Zone rouge au sol qui se remplit : le coup part quand elle est pleine.
## « longueur » > 0 : un couloir vers l'avant (charge) au lieu d'un cercle.
static func zone(parent: Node, lieu: Vector3, rayon: float, duree: float, angle := 0.0, longueur := 0.0) -> Node3D:
	var z := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2(rayon * 2.0, longueur if longueur > 0.0 else rayon * 2.0)
	z.mesh = plan
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/zone_danger.gdshader")
	m.set_shader_parameter("couloir", longueur > 0.0)
	z.material_override = m
	z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(z)
	z.rotation.y = angle
	z.global_position = lieu + Vector3.UP * 0.12
	if longueur > 0.0:
		z.global_position += -z.global_basis.z * longueur * 0.5
	var a := z.create_tween()
	a.tween_method(func(v: float): m.set_shader_parameter("remplissage", v), 0.0, 1.0, duree)
	a.tween_method(func(v: float): m.set_shader_parameter("opacite", v), 1.0, 0.0, 0.15)
	a.tween_callback(z.queue_free)
	return z
