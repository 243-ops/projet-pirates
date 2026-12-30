extends SubViewportContainer
## Le pirate en grand, avec sa tenue du moment et son pouvoir au creux de la main (menu pause). `rafraichir()` à chaque ouverture ;
## on le fait tourner à la souris ou au stick droit.

const Apparence = preload("res://scripts/apparence.gd")
const Objets = preload("res://scripts/objets.gd")
const Manette = preload("res://scripts/manette.gd")

var vue := SubViewport.new()
var pirate: Node3D
var _plateau := Node3D.new()
var _orbe := MeshInstance3D.new()
var _lueur := OmniLight3D.new()
var _halos: Array[Sprite3D] = []
var _temps := 0.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	vue.own_world_3d = true
	vue.transparent_bg = true
	vue.msaa_3d = Viewport.MSAA_4X
	vue.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vue)
	var monde := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0, 0, 0, 0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.55, 0.62, 0.78)
	air.ambient_light_energy = 0.55
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.tonemap_exposure = 1.25
	monde.environment = air
	vue.add_child(monde)
	# Une chaude lumière de lanterne devant, un liseré froid derrière.
	for l: Array in [[Vector3(-1.6, 2.6, 2.2), Color(1.0, 0.86, 0.68), 2.1], [Vector3(2.0, 2.4, -2.0), Color(0.55, 0.75, 1.0), 2.6]]:
		var lampe := DirectionalLight3D.new()
		lampe.light_color = l[1]
		lampe.light_energy = l[2]
		lampe.shadow_enabled = l[2] < 2.5
		vue.add_child(lampe)
		lampe.look_at_from_position(l[0], Vector3(0, 0.9, 0))
	vue.add_child(_plateau)
	var oeil := Camera3D.new()
	oeil.fov = 27.0
	vue.add_child(oeil)
	oeil.look_at_from_position(Vector3(0.35, 1.25, 4.6), Vector3(0, 0.96, 0))
	var boule := SphereMesh.new()
	boule.radius = 0.042
	boule.height = 0.084
	var matiere := StandardMaterial3D.new()
	matiere.emission_enabled = true
	matiere.emission_energy_multiplier = 1.2
	boule.material = matiere
	_orbe.mesh = boule
	_lueur.omni_range = 1.3
	_lueur.light_energy = 1.2
	_orbe.add_child(_lueur)
	# Deux halos doux, le petit presque blanc.
	for k: Array in [[0.42, 0.75], [0.2, 0.9]]:
		var fondu := Gradient.new()
		fondu.set_color(0, Color(1, 1, 1, k[1]))
		fondu.set_color(1, Color(1, 1, 1, 0))
		fondu.add_point(0.35, Color(1, 1, 1, 0.3 * k[1]))
		var rond := GradientTexture2D.new()
		rond.gradient = fondu
		rond.fill = GradientTexture2D.FILL_RADIAL
		rond.fill_from = Vector2(0.5, 0.5)
		rond.fill_to = Vector2(0.5, 0.0)
		rond.width = 128
		rond.height = 128
		var halo := Sprite3D.new()
		halo.texture = rond
		halo.pixel_size = k[0] / 128.0
		halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		halo.shaded = false
		_halos.append(halo)
		_orbe.add_child(halo)
	vue.add_child(_orbe)


func rafraichir() -> void:
	if pirate == null:
		pirate = preload("res://scripts/personnage_modele.gd").new()
		_plateau.add_child(pirate)
		pirate.charger(load("res://assets/corps/hommes/Adventurer.glb"))
		pirate.rotation.y = PI
	_plateau.rotation.y = -0.35
	Apparence.appliquer(pirate, GameState.apparence, GameState.equipes, Objets)
	pirate.jouer("Idle")
	var joueur := get_tree().get_first_node_in_group("joueur")
	_orbe.visible = GameState.has_fruit and joueur != null and joueur.pouvoir != null
	if _orbe.visible:
		var c: Color = joueur.pouvoir.couleur
		_orbe.mesh.material.albedo_color = c
		_orbe.mesh.material.emission = c
		_lueur.light_color = c
		_halos[0].modulate = c
		_halos[1].modulate = c.lightened(0.6)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_temps += delta
	_plateau.rotation.y += Manette.axe(JOY_AXIS_RIGHT_X) * 2.5 * delta
	# Le pouvoir flotte au-dessus de la main libre.
	_orbe.position = _plateau.basis * Vector3(0.44, 1.0 + 0.025 * sin(_temps * 2.0), 0.12)
	_orbe.scale = Vector3.ONE * (1.0 + 0.07 * sin(_temps * 5.0))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_plateau.rotation.y += event.relative.x * 0.01
