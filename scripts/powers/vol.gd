extends Node
## Voler grâce à son fruit : sauter, resauter en l'air et rester appuyé. Nœud « Vol » du joueur, appelé à chaque pas de physique.
## Trois paliers (GameState.drapeaux["vol"]), gagnés aux autels du vent (scenes/world/autel_vent.gd) :
## 1 planer (on descend tout doucement), 2 s'élever (chaque nouvel appui donne un élan vers le haut), 3 voler (on va où l'on regarde).
## Chaque famille a sa manière (`VOLS`). Tout se paie sur l'énergie du fruit ; à vide, on redescend en douceur.

const Effets = preload("res://scripts/effets.gd")

## maniere : continu, elans (par à-coups), glisse (sur un chemin qui se fige), bonds (paraboles), fondu (à moitié invisible).
## vitesse / montee / cout : multiplicateurs.
const VOLS := {
	"eau": {"nom": "portée par une vague", "maniere": "glisse", "vitesse": 1.0, "montee": 0.9, "cout": 0.95},
	"feu": {"nom": "propulsion par à-coups", "maniere": "elans", "vitesse": 1.15, "montee": 1.2, "cout": 1.1},
	"foudre": {"nom": "éclairs d'un point à l'autre", "maniere": "elans", "vitesse": 1.35, "montee": 1.1, "cout": 1.25},
	"ronce": {"nom": "bonds de liane en liane", "maniere": "bonds", "vitesse": 1.0, "montee": 1.1, "cout": 0.9},
	"glace": {"nom": "glisse sur un chemin de givre", "maniere": "glisse", "vitesse": 1.2, "montee": 0.85, "cout": 1.0},
	"venin": {"nom": "nuage qui soulève", "maniere": "continu", "vitesse": 0.85, "montee": 0.9, "cout": 0.85},
	"vent": {"nom": "vol du grand large", "maniere": "continu", "vitesse": 1.2, "montee": 1.15, "cout": 0.7},
	"roche": {"nom": "bonds de géant", "maniere": "bonds", "vitesse": 0.9, "montee": 1.45, "cout": 0.9},
	"ombre": {"nom": "ombre qui file", "maniere": "fondu", "vitesse": 1.2, "montee": 0.9, "cout": 1.1},
	"lumiere": {"nom": "sillage de lumière", "maniere": "continu", "vitesse": 1.3, "montee": 1.0, "cout": 1.1},
	"corail": {"nom": "marches de corail", "maniere": "bonds", "vitesse": 0.95, "montee": 1.2, "cout": 0.85},
	"sable": {"nom": "vague de sable", "maniere": "glisse", "vitesse": 1.1, "montee": 0.95, "cout": 0.95},
	"metal": {"nom": "bonds aimantés", "maniere": "bonds", "vitesse": 1.05, "montee": 1.25, "cout": 1.0},
	"echo": {"nom": "ondes sous les pieds", "maniere": "elans", "vitesse": 1.05, "montee": 1.15, "cout": 0.95},
	"gravite": {"nom": "chute vers le haut", "maniere": "continu", "vitesse": 0.95, "montee": 1.3, "cout": 0.85},
	"brume": {"nom": "corps de brume", "maniere": "fondu", "vitesse": 0.95, "montee": 0.95, "cout": 0.8},
	"lave": {"nom": "éruptions sous les pieds", "maniere": "elans", "vitesse": 1.0, "montee": 1.35, "cout": 1.1},
	"cristal": {"nom": "facettes suspendues", "maniere": "glisse", "vitesse": 1.05, "montee": 1.0, "cout": 0.95},
	"spore": {"nom": "ombrelle de spores", "maniere": "continu", "vitesse": 0.8, "montee": 0.85, "cout": 0.65},
	"astre": {"nom": "orbite", "maniere": "continu", "vitesse": 1.15, "montee": 1.15, "cout": 1.0},
}
## Palier : vitesse à plat, énergie par seconde.
const ALLURES := {1: [9.0, 4.0], 2: [10.0, 6.0], 3: [15.0, 8.0]}
const DESCENTE := 1.5
const DESCENTE_A_VIDE := 5.0
const COUT_ELAN := 12.0
const DUREE_ELAN := 0.9
## Appui tenu en l'air avant que le vol commence.
const APPUI := 0.1

var joueur: CharacterBody3D
var actif := false
var maniere := "continu"
## Palier prêté le temps d'une épreuve.
var prete := 0
var _appui := -1.0
var _elan := 0.0
var _temps := 0.0
var _trace := 0.0
var _note := 0.0
var _trainee: CPUParticles3D
## À vide : il faut se poser (ou retrouver un peu d'énergie) avant de remonter.
var _vide := false


func _ready() -> void:
	joueur = get_parent()


func palier() -> int:
	return maxi(prete, int(GameState.drapeaux.get("vol", 0))) if GameState.has_fruit else 0


func fiche() -> Dictionary:
	return VOLS[joueur.essence.famille()]


## À moitié fondus dans l'air, l'ombre et la brume échappent aux regards.
func fondu() -> bool:
	return actif and maniere == "fondu"


## Renvoie vrai si le vol s'occupe de la vitesse du joueur pendant ce pas.
func voler(delta: float) -> bool:
	var peut: bool = palier() > 0 and not joueur.mort and not joueur.en_garde and joueur.esquive <= 0.0 \
		and not GameState.en_dialogue and not joueur.is_on_floor()
	if not peut or not Input.is_action_pressed(&"sauter"):
		_appui = -1.0
		if actif:
			_cesser()
		return false
	if Input.is_action_just_pressed(&"sauter") and joueur.temps_sol <= 0.0:
		_appui = 0.0
	if _appui < 0.0:
		return false  # le premier saut est encore tenu : il en faut un second
	_appui += delta
	if not actif:
		if _appui < APPUI:
			return false
		_commencer()
	_temps += delta
	var f := fiche()
	var p := palier()
	if joueur.essence.energie < 1.0:
		_vide = true
	elif joueur.essence.energie > 18.0:
		_vide = false
	var a_vide := _vide
	var direction := _direction(p >= 3 and not a_vide)
	var allure: float = ALLURES[p][0] * f["vitesse"]
	if Input.is_action_pressed(&"courir") or joueur.course_manette:
		allure *= 1.35
	var cout: float = ALLURES[p][1] * f["cout"] * (1.6 if allure > ALLURES[p][0] * f["vitesse"] else 1.0)
	if not a_vide and not joueur.essence.depenser(cout * delta):
		a_vide = true
	var but := direction * allure
	if a_vide:
		but.x *= 0.6
		but.z *= 0.6
		but.y = -DESCENTE_A_VIDE
		joueur.essence.refus = maxf(joueur.essence.refus, 0.4)
		_elan = 0.0
	elif p < 3:
		but.y = -DESCENTE
	elif direction == Vector3.ZERO:
		but.y = 0.35 * sin(_temps * 2.2)
	_elan = maxf(_elan - delta, 0.0)
	if _elan > 0.0:
		but.y = maxf(but.y, 6.5 * f["montee"] * (_elan / DUREE_ELAN * 0.7 + 0.45))
	if not a_vide:
		but = _maniere(but, direction, p)
	joueur.velocity = joueur.velocity.lerp(but, 1.0 - exp(-(6.0 if p >= 3 else 4.5) * delta))
	for s in joueur.get_tree().get_nodes_in_group("souffle"):
		joueur.velocity.y = maxf(joueur.velocity.y, s.porter(joueur.global_position, joueur.velocity.y, delta))
	_pencher(direction, delta)
	_laisser(delta, a_vide)
	_note += delta
	if _note >= 1.0:
		_note -= 1.0
		joueur.essence.noter("voler", 1.0)
		if int(_temps) % 4 == 0:
			joueur.essence.gagner(1)
	return true


## Où l'on veut aller : à plat, ou vers ce qu'on regarde au dernier palier.
func _direction(libre: bool) -> Vector3:
	var saisie := Input.get_vector(&"gauche", &"droite", &"avancer", &"reculer")
	var d: Vector3 = joueur.pivot.global_basis * Vector3(saisie.x, 0.0, saisie.y)
	if not libre:
		d.y = 0.0
	return d.limit_length(1.0) if saisie.length() < 0.95 else d.normalized()


## La manière propre à la famille change le rythme, pas la destination.
func _maniere(but: Vector3, direction: Vector3, p: int) -> Vector3:
	match maniere:
		"elans":
			var phase := fposmod(_temps, 0.62)
			var k := 1.55 - 1.5 * phase
			if phase < get_physics_process_delta_time():
				Effets.bouffee(joueur.get_parent(), joueur.global_position + Vector3.UP * 0.2, Color(joueur.pouvoir.couleur, 0.85), 9, 0.5, 0.35, 3.5, Vector3.ZERO, true)
				Sons.jouer("tir", joueur.global_position, -17.0, 0.2)
			return Vector3(but.x * k, but.y + (0.7 if p > 1 else 0.0) * (k - 1.0) * 4.0, but.z * k)
		"bonds":
			var t := fposmod(_temps, 1.3) / 1.3
			if direction != Vector3.ZERO:
				but.y += cos(t * PI) * (5.0 if p > 1 else 2.2)
			if t < get_physics_process_delta_time() / 1.3:
				Effets.onde(joueur.get_parent(), joueur.global_position, joueur.pouvoir.couleur, 1.8, 0.3)
		"fondu":
			return but * Vector3(1.0 + 0.25 * sin(_temps * 3.0), 1.0, 1.0 + 0.25 * sin(_temps * 3.0))
	return but


func _commencer() -> void:
	actif = true
	_temps = 0.0
	maniere = fiche()["maniere"]
	joueur.charge = -1.0
	if palier() >= 2 and joueur.essence.depenser(COUT_ELAN * fiche()["cout"]):
		_elan = DUREE_ELAN
	elif joueur.velocity.y < 0.0:
		joueur.velocity.y *= 0.4
	Sons.jouer("vent", joueur.global_position, -6.0)
	Effets.onde(joueur.get_parent(), joueur.global_position + Vector3.UP * 0.2, joueur.pouvoir.couleur, 2.6, 0.35)
	joueur._montrer_arme(false)
	if _trainee == null:
		_trainee = _creer_trainee()
	_trainee.color = Color(joueur.pouvoir.couleur, 0.7)
	_trainee.emitting = true
	if maniere == "fondu":
		joueur.modele.teindre(Color(0.35, 0.35, 0.45))
	if not GameState.drapeaux.get("a_vole", false):
		GameState.drapeaux["a_vole"] = true
		GameState.afficher_message("Ton fruit te porte : %s." % fiche()["nom"])


func _cesser() -> void:
	actif = false
	_elan = 0.0
	if _trainee:
		_trainee.emitting = false
	joueur._montrer_arme(true)
	if maniere == "fondu":
		joueur.modele.teindre(joueur.couleur_du_torse())


## À appeler quand le vol est interrompu de l'extérieur (bateau, nage, K.O.).
func poser() -> void:
	if actif:
		_cesser()
	_appui = -1.0
	joueur.corps.rotation.x = 0.0


## Le corps se couche dans le sens du vol et s'incline dans les virages.
func _pencher(direction: Vector3, delta: float) -> void:
	var corps: Node3D = joueur.corps
	var a_plat := Vector2(joueur.velocity.x, joueur.velocity.z).length()
	if Vector2(direction.x, direction.z).length() > 0.1:
		corps.rotation.y = lerp_angle(corps.rotation.y, atan2(-direction.x, -direction.z), 6.0 * delta)
	var couche := clampf(a_plat / 14.0, 0.0, 1.0) * (0.95 if palier() >= 3 else 0.5)
	corps.rotation.x = lerpf(corps.rotation.x, -couche + clampf(joueur.velocity.y * 0.04, -0.3, 0.3), 5.0 * delta)
	if joueur.temps_action <= 0.0:
		joueur.modele.jouer("Vol_File" if a_plat > 11.5 else ("Vol_Plane" if a_plat > 2.5 else "Vol_Surplace"), 1.0, 0.25)


## Une fois au sol ou lâché, le corps se redresse.
func redresser(delta: float) -> void:
	if not actif and not joueur.nage and joueur.corps.rotation.x != 0.0:
		joueur.corps.rotation.x = move_toward(joueur.corps.rotation.x, 0.0, 5.0 * delta)


func _laisser(delta: float, a_vide: bool) -> void:
	_trainee.emitting = not a_vide
	_trace -= delta
	if maniere == "glisse" and _trace <= 0.0 and not a_vide:
		_trace = 0.09
		_dalle()


## Un morceau du chemin (givre, eau, sable, facette) qui apparaît sous les pieds puis s'efface.
func _dalle() -> void:
	var m := MeshInstance3D.new()
	var plaque := CylinderMesh.new()
	plaque.top_radius = randf_range(0.45, 0.7)
	plaque.bottom_radius = plaque.top_radius * 0.55
	plaque.height = 0.09
	plaque.radial_segments = 7
	plaque.rings = 0
	var c: Color = joueur.pouvoir.couleur
	var matiere := StandardMaterial3D.new()
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.albedo_color = Color(c.lightened(0.45), 0.7)
	matiere.roughness = 0.12
	matiere.emission_enabled = true
	matiere.emission = c
	matiere.emission_energy_multiplier = 0.5
	plaque.material = matiere
	m.mesh = plaque
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	joueur.get_parent().add_child(m)
	m.global_position = joueur.global_position + Vector3(randf_range(-0.2, 0.2), -0.12, randf_range(-0.2, 0.2))
	m.rotation = Vector3(randf_range(-0.12, 0.12), randf() * TAU, randf_range(-0.12, 0.12))
	var a := m.create_tween()
	a.tween_property(m, "scale", Vector3.ONE, 0.12).from(Vector3.ONE * 0.2)
	a.tween_interval(0.5)
	a.tween_property(matiere, "albedo_color:a", 0.0, 0.6)
	a.tween_callback(m.queue_free)


func _creer_trainee() -> CPUParticles3D:
	var t := CPUParticles3D.new()
	t.amount = 36
	t.lifetime = 0.8
	t.local_coords = false
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * 0.5
	carre.material = Effets.matiere_particule(true)
	t.mesh = carre
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	t.emission_sphere_radius = 0.3
	t.gravity = Vector3.DOWN * 0.6
	t.spread = 180.0
	t.initial_velocity_min = 0.2
	t.initial_velocity_max = 0.7
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 1))
	courbe.add_point(Vector2(1, 0))
	t.scale_amount_curve = courbe
	t.position.y = 0.25
	joueur.corps.add_child(t)
	return t
