extends Node
## Le jour et la nuit, et l'ambiance de chaque mer (brume, cendres, neige…).
## Règle le soleil (ou la lune), le ciel, la brume et les lampes. L'heure est sauvegardée.

const Iles = preload("res://scripts/iles.gd")
const Batisseur = preload("res://scripts/batisseur.gd")
const Champignon = preload("res://scripts/champignon.gd")
const Glaces := preload("res://scripts/glaces.gd")

## Durée d'une journée complète, en minutes réelles (la nuit passe deux fois plus vite).
@export var minutes_par_jour := 24.0
@export_range(0.0, 24.0) var heure := 9.0

## Couleurs selon la hauteur du soleil : nuit, aube/crépuscule, plein jour.
const CIEL := {
	"zenith": [Color(0.018, 0.038, 0.11), Color(0.13, 0.22, 0.50), Color(0.055, 0.25, 0.68)],
	"horizon": [Color(0.07, 0.125, 0.24), Color(0.92, 0.58, 0.42), Color(0.55, 0.78, 0.94)],
	"halo": [Color(0.2, 0.3, 0.5), Color(1.0, 0.5, 0.2), Color(1.0, 0.9, 0.7)],
	"nuage_clair": [Color(0.10, 0.13, 0.21), Color(1.0, 0.68, 0.52), Color(1.0, 1.0, 1.0)],
	"nuage_sombre": [Color(0.03, 0.045, 0.09), Color(0.42, 0.28, 0.42), Color(0.52, 0.63, 0.78)],
}
const LUMIERE := [Color(0.55, 0.7, 1.0), Color(1.0, 0.6, 0.35), Color(1.0, 0.95, 0.85)]

## Climat de chaque mer : couleur mêlée au ciel, force, portée de la vue (m), nuages, particules.
const CLIMATS := {
	"Mer des Alizés": {"teinte": Color(0.6, 0.85, 1.0), "force": 0.0, "vue": 900.0, "nuages": 0.50, "flocons": ""},
	"Mer des Brumes": {"teinte": Color(0.55, 0.64, 0.6), "force": 0.6, "vue": 210.0, "nuages": 0.36, "flocons": "brume"},
	# Quand le Caillou-du-Phare est rallumé (scripts/phare_caillou.gd), la brume recule.
	"Brumes éclairées": {"teinte": Color(0.58, 0.72, 0.74), "force": 0.38, "vue": 480.0, "nuages": 0.42, "flocons": "brume"},
	"Mer de Cendre": {"teinte": Color(0.62, 0.33, 0.24), "force": 0.5, "vue": 420.0, "nuages": 0.38, "flocons": "cendre"},
	"Mer de Givre": {"teinte": Color(0.8, 0.9, 1.0), "force": 0.45, "vue": 340.0, "nuages": 0.38, "flocons": "neige"},
	"Mer des Naufrages": {"teinte": Color(0.4, 0.44, 0.56), "force": 0.5, "vue": 380.0, "nuages": 0.34, "flocons": "pluie"},
	"Mer des Forges": {"teinte": Color(1.0, 0.72, 0.54), "force": 0.2, "vue": 1500.0, "nuages": 0.46, "flocons": "cendre"},
	"Mer d'Orvelane": {"teinte": Color(0.62, 0.84, 0.98), "force": 0.0, "vue": 1500.0, "nuages": 0.52, "flocons": ""},
	"Mer d'Ocre": {"teinte": Color(1.0, 0.74, 0.45), "force": 0.34, "vue": 620.0, "nuages": 0.14, "flocons": "sable"},
	"Mer des Vents Hauts": {"teinte": Color(0.7, 0.82, 0.9), "force": 0.36, "vue": 460.0, "nuages": 0.6, "flocons": "duvet"},
	"Mer du Long Sommeil": {"teinte": Color(1.0, 0.82, 0.76), "force": 0.3, "vue": 520.0, "nuages": 0.3, "flocons": ""},
}

@onready var soleil: DirectionalLight3D = get_node("../Soleil")
@onready var environnement: Environment = (get_node("../WorldEnvironment") as WorldEnvironment).environment

var ciel: ShaderMaterial
var vent := Vector2.ZERO
var teinte := Color(0.6, 0.85, 1.0)
var force := 0.0
var vue := 900.0
var couverture := 0.5
var aurore := 0.0  # voiles de lumière, la nuit, sur la Mer de Givre
var flocons_actuels := ""
var flocons: CPUParticles3D
var lampes: Array[OmniLight3D] = []


func _ready() -> void:
	add_to_group("sauvegarde")
	add_to_group("cycle_jour")
	ciel = environnement.sky.sky_material
	_climat(1.0)
	_allumer_les_lampadaires.call_deferred()
	_appliquer()


func donnees_sauvegarde() -> Dictionary:
	return {"heure": heure}


func charger_sauvegarde(d: Dictionary) -> void:
	heure = clampf(float(d.get("heure", heure)), 0.0, 24.0)


func est_nuit() -> bool:
	return heure < 6.0 or heure > 19.0


func _process(delta: float) -> void:
	heure = fposmod(heure + delta * 24.0 / (minutes_par_jour * 60.0) * (2.0 if est_nuit() else 0.8), 24.0)
	vent += Vector2(0.0011, 0.0006) * delta
	_climat(delta * 0.35)
	_appliquer()
	_sous_terre()


## Dans une grotte (scripts/grotte.gd) : ni soleil, ni ciel, ni pluie ; sa propre brume et sa propre pénombre.
func _sous_terre() -> void:
	var grotte := get_tree().get_first_node_in_group("sous_terre")
	var dessous := grotte != null
	soleil.visible = not dessous
	if flocons:
		flocons.visible = not dessous
	environnement.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if dessous else Environment.REFLECTION_SOURCE_SKY
	environnement.background_mode = Environment.BG_COLOR if dessous else Environment.BG_SKY
	if not dessous:
		return
	environnement.fog_light_color = grotte.brume
	environnement.fog_depth_begin = 4.0
	environnement.fog_depth_end = grotte.vue
	environnement.ambient_light_color = grotte.ambiance
	environnement.ambient_light_sky_contribution = 0.0
	environnement.ambient_light_energy = 0.55 * float(grotte.fiche.get("clarte", 1.0))
	environnement.adjustment_saturation = 1.0
	environnement.adjustment_contrast = 1.02
	environnement.background_color = grotte.brume
	if grotte.fiche.get("lampes", "") == "champignon":
		Champignon.regler_nuit(1.0)


## L'ambiance glisse doucement vers celle de la mer la plus proche.
func _climat(poids: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var p := Vector2.ZERO if camera == null else Vector2(camera.global_position.x, camera.global_position.z)
	var nom := "Mer des Alizés"
	var d_min := INF
	for mer in Iles.MERS:
		var d: float = p.distance_to(mer["centre"])
		if d < d_min:
			d_min = d
			nom = mer["nom"]
	var c: Dictionary = CLIMATS[nom]
	if nom == "Mer des Brumes" and GameState.drapeaux.get("phare_caillou", false):
		c = CLIMATS["Brumes éclairées"]
	poids = clampf(poids, 0.0, 1.0)
	teinte = teinte.lerp(c["teinte"], poids)
	force = lerpf(force, c["force"], poids)
	vue = lerpf(vue, c["vue"], poids)
	couverture = lerpf(couverture, c["nuages"], poids)
	aurore = lerpf(aurore, 1.0 if nom == "Mer de Givre" else 0.0, poids)
	if c["flocons"] != flocons_actuels:
		flocons_actuels = c["flocons"]
		_changer_flocons()
	if flocons and camera:
		flocons.global_position = camera.global_position + Vector3.UP * 7.0


func _melange(couleurs: Array, h: float) -> Color:
	if h < 0.0:
		return (couleurs[1] as Color).lerp(couleurs[0], clampf(-h / 0.22, 0.0, 1.0))
	return (couleurs[1] as Color).lerp(couleurs[2], smoothstep(0.02, 0.34, h))


func _appliquer() -> void:
	# Le soleil se lève à l'est (+X), passe au sud (+Z) et se couche à l'ouest.
	var angle := (heure - 6.0) / 12.0 * PI
	var direction := Vector3(cos(angle), sin(angle) * 0.86, 0.5).normalized()
	var h := direction.y
	var nuit := smoothstep(-0.03, -0.24, h)
	for nom in CIEL:
		var couleur := _melange(CIEL[nom], h)
		var gris := teinte * couleur.get_luminance() * 1.25
		couleur = couleur.lerp(gris, force * (1.0 if nom != "halo" else 0.5))
		ciel.set_shader_parameter(nom, couleur)
	ciel.set_shader_parameter("soleil", direction)
	ciel.set_shader_parameter("nuit", nuit)
	Batisseur.eclairer_vitres(nuit)
	Champignon.regler_nuit(nuit)
	Glaces.regler_nuit(nuit)
	get_tree().call_group("cite_nuit", "regler_nuit", nuit)
	# L'aurore monte après la tombée de la nuit, respire lentement, et le ciel se dégage pour elle.
	var feu := aurore * smoothstep(0.55, 1.0, nuit) * (0.8 + 0.2 * sin(heure * 7.0))
	ciel.set_shader_parameter("aurore", feu)
	ciel.set_shader_parameter("couverture", lerpf(couverture, 0.66, minf(feu * 1.2, 1.0)))
	ciel.set_shader_parameter("vent", vent)
	# Une seule lampe : le soleil le jour, la lune la nuit (à l'opposé).
	var vers := direction if h > -0.04 else -direction
	vers.y = maxf(vers.y, 0.16)
	soleil.global_basis = Basis.looking_at(-vers.normalized(), Vector3.UP if absf(vers.normalized().y) < 0.99 else Vector3.FORWARD)
	soleil.light_color = _melange(LUMIERE, h)
	var jour := smoothstep(-0.05, 0.12, h) * 1.85
	var lune := smoothstep(-0.04, -0.25, h) * 0.75
	soleil.light_energy = (jour + lune) * (1.0 - force * 0.35)
	var horizon := _melange(CIEL["horizon"], h)
	horizon = horizon.lerp(teinte * horizon.get_luminance() * 1.25, force)
	environnement.fog_light_color = horizon
	environnement.fog_depth_end = vue
	environnement.fog_depth_begin = vue * 0.12
	environnement.ambient_light_color = Color(0.32, 0.42, 0.68).lerp(Color(0.75, 0.82, 0.95), 1.0 - nuit)
	environnement.ambient_light_color = environnement.ambient_light_color.lerp(Color(0.3, 0.72, 0.62), 0.5 * feu)
	environnement.ambient_light_sky_contribution = lerpf(0.75, 0.15, nuit)
	environnement.ambient_light_energy = lerpf(0.82, 1.15, nuit) + 0.8 * exp(-pow((h - 0.0) * 5.0, 2.0))
	# Étalonnage : plus de contraste au couchant, des couleurs plus sourdes la nuit et sous les climats gris.
	var couchant := exp(-pow((h - 0.06) * 6.0, 2.0))
	environnement.adjustment_saturation = 1.2 - 0.08 * couchant - 0.12 * nuit - 0.1 * force
	environnement.adjustment_contrast = 1.03 + 0.03 * couchant
	for lampe in lampes:
		if is_instance_valid(lampe):
			lampe.light_energy = 4.0 * smoothstep(0.18, -0.02, h)
			lampe.visible = lampe.light_energy > 0.01


## Les lanternes de la rue éclairent vraiment, dès que le jour baisse.
func _allumer_les_lampadaires() -> void:
	for lanterne in get_parent().find_children("Lanterne*", "Node3D", true, false):
		var lampe := OmniLight3D.new()
		lampe.light_color = Color(1.0, 0.76, 0.46)
		lampe.omni_range = 13.0
		lampe.omni_attenuation = 1.3
		lampe.position.y = -0.25
		lampe.distance_fade_enabled = true
		lampe.distance_fade_begin = 70.0
		lanterne.add_child(lampe)
		lampes.append(lampe)


func _changer_flocons() -> void:
	if flocons:
		flocons.emitting = false
		get_tree().create_timer(4.0).timeout.connect(flocons.queue_free)
		flocons = null
	if flocons_actuels == "":
		return
	flocons = CPUParticles3D.new()
	flocons.amount = 260
	flocons.lifetime = 4.0
	flocons.preprocess = 3.0
	flocons.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flocons.emission_box_extents = Vector3(18, 3, 18)
	flocons.gravity = Vector3.ZERO
	flocons.direction = Vector3(0.3, -1, 0.1)
	flocons.spread = 18.0
	var maille := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = _rond_doux()
	match flocons_actuels:
		"neige":
			maille.size = Vector2.ONE * 0.09
			m.albedo_color = Color(1, 1, 1, 0.9)
			flocons.initial_velocity_min = 1.6
			flocons.initial_velocity_max = 2.8
		"cendre":
			maille.size = Vector2.ONE * 0.07
			m.albedo_color = Color(1.0, 0.45, 0.18, 0.9)
			flocons.initial_velocity_min = 0.7
			flocons.initial_velocity_max = 1.8
			flocons.lifetime = 6.0
		"duvet":
			flocons.amount = 60
			flocons.lifetime = 5.0
			flocons.direction = Vector3(0.8, 0.12, -0.5)
			flocons.spread = 16.0
			maille.size = Vector2(0.045, 0.02)
			m.albedo_color = Color(0.95, 0.96, 0.92, 0.7)
			flocons.initial_velocity_min = 2.5
			flocons.initial_velocity_max = 5.0
		"sable":
			flocons.amount = 170
			flocons.lifetime = 2.6
			flocons.direction = Vector3(0.86, 0.03, 0.5)
			flocons.spread = 7.0
			maille.size = Vector2(0.05, 0.05)
			m.albedo_color = Color(0.95, 0.7, 0.42, 0.55)
			flocons.initial_velocity_min = 5.0
			flocons.initial_velocity_max = 9.0
		"pluie":
			flocons.amount = 500
			flocons.lifetime = 0.9
			maille.size = Vector2(0.018, 0.55)
			m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			m.albedo_color = Color(0.75, 0.85, 1.0, 0.4)
			flocons.spread = 2.0
			flocons.initial_velocity_min = 13.0
			flocons.initial_velocity_max = 16.0
		"brume":
			flocons.amount = 26
			flocons.lifetime = 9.0
			flocons.emission_box_extents = Vector3(26, 1, 26)
			maille.size = Vector2.ONE * 9.0
			m.albedo_color = Color(0.75, 0.82, 0.78, 0.07)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
			m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
			m.distance_fade_min_distance = 2.0
			m.distance_fade_max_distance = 12.0
			m.proximity_fade_enabled = true
			m.proximity_fade_distance = 3.0
			flocons.initial_velocity_min = 0.5
			flocons.initial_velocity_max = 1.0
	maille.material = m
	flocons.mesh = maille
	add_child(flocons)


static func _rond_doux() -> GradientTexture2D:
	var degrade := Gradient.new()
	degrade.set_color(0, Color.WHITE)
	degrade.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = degrade
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t
