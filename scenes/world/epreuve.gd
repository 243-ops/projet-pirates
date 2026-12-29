extends Node3D
## Une stèle ancienne et son épreuve : des cristaux ne s'allument que si on les touche avec
## le pouvoir réglé d'une certaine façon (« Lance + Fine »…). Tous allumés avant la fin du
## temps, la stèle apprend au joueur une nouvelle règle (Pouvoir.DECOUVERTES).

const Pouvoir = preload("res://scripts/powers/pouvoir.gd")
const Effets = preload("res://scripts/effets.gd")
const Sensations = preload("res://scripts/sensations.gd")
const Cristal = preload("res://scenes/world/cristal_epreuve.gd")
const Nature := preload("res://scripts/nature.gd")

## Pour chaque règle : les conditions des cristaux, et le temps pour tous les allumer.
const EPREUVES := {
	"charge": {"temps": 60.0, "cristaux": [{"forme": 0}, {"forme": 1}, {"forme": 2}]},
	"couronne": {"temps": 60.0, "cristaux": [{"vitesse": 10.0}, {"taille": 2.0}, {"forme": 2, "taille": 0.5}]},
	"chercheuse": {"temps": 60.0, "cristaux": [{"forme": 1, "vitesse": 30.0}, {"forme": 2, "vitesse": 10.0}, {"forme": 0, "taille": 2.0}]},
	"nappe": {"temps": 55.0, "cristaux": [{"forme": 0, "vitesse": 10.0}, {"forme": 2, "taille": 2.0}, {"forme": 1, "taille": 0.5}]},
	"retour": {"temps": 50.0, "cristaux": [{"forme": 1, "vitesse": 40.0}, {"taille": 1.5}, {"forme": 0, "taille": 0.5}]},
	"piege": {"temps": 50.0, "cristaux": [{"forme": 2, "vitesse": 40.0}, {"forme": 0, "taille": 2.0}, {"forme": 1, "vitesse": 10.0}, {"rebondit": true}]},
	"pluie": {"temps": 50.0, "cristaux": [{"explose": true}, {"forme": 1, "taille": 2.0}, {"forme": 2, "vitesse": 30.0}, {"forme": 0, "vitesse": 40.0}]},
	"eclats": {"temps": 45.0, "cristaux": [{"rebondit": true, "forme": 1}, {"forme": 2, "taille": 0.5}, {"explose": true}, {"forme": 0, "vitesse": 10.0}]},
	"orbite": {"temps": 45.0, "cristaux": [{"eventail": true}, {"rebondit": true, "forme": 0}, {"explose": true, "forme": 2}, {"forme": 1, "taille": 0.5, "vitesse": 40.0}]},
}

@export var id_regle := "charge"
@export var distance_interaction := 3.2
## Distance des cristaux à la stèle (plus courte sur un petit îlot).
@export var rayon_cristaux := 7.5

var nom := "Stèle ancienne"
var cristaux: Array = []
## Temps restant de l'épreuve (0 = pas commencée).
var restant := 0.0
var reussie := false
var _lueur := StandardMaterial3D.new()
var _lampe := OmniLight3D.new()
var _glyphe: Node3D
var _temps := 0.0
var _seconde := 0


func _ready() -> void:
	add_to_group("interactif")
	add_to_group("epreuve")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	global_position = _au_sol(global_position)
	_construire()
	_actualiser()
	GameState.partie_chargee.connect(_actualiser)


## Le point du sol sous (ou sur) cet endroit.
func _au_sol(p: Vector3) -> Vector3:
	var requete := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 14.0, p + Vector3.DOWN * 20.0)
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	return touche["position"] if not touche.is_empty() else p


func _construire() -> void:
	var pierre: Material = load("res://assets/materiaux/roche.tres")
	var socle := CylinderMesh.new()
	socle.top_radius = 2.0
	socle.bottom_radius = 2.5
	socle.height = 0.7
	socle.radial_segments = 8
	socle.material = pierre
	_maille(socle, Vector3(0, 0.05, 0))
	var dalle := BoxMesh.new()
	dalle.size = Vector3(1.5, 3.2, 0.5)
	dalle.material = pierre
	_maille(dalle, Vector3(0, 1.8, 0), Vector3(0.04, 0, 0.03))
	var chapiteau := PrismMesh.new()
	chapiteau.size = Vector3(1.7, 0.6, 0.6)
	chapiteau.material = pierre
	_maille(chapiteau, Vector3(-0.05, 3.65, 0.06), Vector3(0.04, 0, 0.03))
	# Le glyphe : un cercle et ses rayons, des deux côtés de la dalle.
	_lueur.emission_enabled = true
	_glyphe = Node3D.new()
	_glyphe.position = Vector3(0, 2.2, 0)
	add_child(_glyphe)
	for cote in [-1.0, 1.0]:
		var anneau := TorusMesh.new()
		anneau.inner_radius = 0.34
		anneau.outer_radius = 0.42
		anneau.material = _lueur
		var a := MeshInstance3D.new()
		a.mesh = anneau
		a.rotation.x = PI / 2.0
		a.position.z = 0.29 * cote
		_glyphe.add_child(a)
		var rayons: int = 3 + Pouvoir.DECOUVERTES.keys().find(id_regle) % 5
		for i in rayons:
			var trait_ := BoxMesh.new()
			trait_.size = Vector3(0.06, 0.3, 0.05)
			trait_.material = _lueur
			var t := MeshInstance3D.new()
			var angle := TAU * i / rayons
			t.mesh = trait_
			t.position = Vector3(sin(angle) * 0.57, cos(angle) * 0.57, 0.27 * cote)
			t.rotation.z = -angle
			_glyphe.add_child(t)
	_lampe.position = Vector3(0, 2.2, 1.2)
	_lampe.omni_range = 9.0
	add_child(_lampe)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(1.6, 4.0, 0.8)
	forme.shape = boite
	forme.position.y = 2.0
	corps.add_child(forme)
	add_child(corps)
	# Cercle de pierres levées, et un cristal par condition.
	var conditions: Array = EPREUVES[id_regle]["cristaux"]
	for i in conditions.size():
		var angle := PI * 0.5 + (i - (conditions.size() - 1) * 0.5) * 0.75
		var c := Cristal.new()
		c.condition = conditions[i]
		c.epreuve = self
		add_child(c)
		c.global_position = _au_sol(to_global(Vector3(cos(angle) * rayon_cristaux, 0, sin(angle) * rayon_cristaux)))
		cristaux.append(c)
	for i in 5:
		var angle := PI * 1.15 + PI * 0.7 * i / 4.0
		var rocher: Node3D = Nature.poser(self, "rock_moss_set_01", Vector3.ZERO, 0.0, 1.0, [3, 0, 4, 3, 5][i])
		rocher.global_position = _au_sol(to_global(Vector3(cos(angle) * 4.6, 0, sin(angle) * 4.6))) + Vector3.DOWN * 0.2
		rocher.rotation.y = angle * 3.0
		# Pierres couchées redressées : hautes et étroites, comme des bornes.
		rocher.scale = Vector3(0.52, 1.05 + 0.25 * (i % 2), 0.42)
		var bas: float = rocher.mesh.get_aabb().position.y * rocher.scale.y
		rocher.global_position.y -= bas


func _maille(forme: Mesh, position_locale: Vector3, rotation_locale := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.position = position_locale
	m.rotation = rotation_locale
	add_child(m)


func _actualiser() -> void:
	reussie = GameState.drapeaux.get("regle_" + id_regle, false)
	var c := Color(1.0, 0.8, 0.35) if reussie else Color(0.35, 0.8, 1.0)
	_lueur.albedo_color = c
	_lueur.emission = c
	_lueur.emission_energy_multiplier = 2.5
	_lampe.light_color = c
	_lampe.light_energy = 1.2
	for cristal in cristaux:
		cristal.regler(reussie, reussie)


func texte_invite() -> String:
	if reussie:
		return "E : relire la stèle"
	return "E : toucher la stèle" if restant <= 0.0 else "Allume les cristaux !"


func interagir(_joueur: Node3D) -> void:
	var regle: Dictionary = Pouvoir.DECOUVERTES[id_regle]
	if reussie:
		GameState.afficher_message("%s. %s" % [regle["nom"], regle["effet"]])
	elif not GameState.has_fruit:
		GameState.afficher_message("Des signes brillent sous la mousse… Il faudrait le pouvoir d'un fruit pour les réveiller.")
	elif restant <= 0.0:
		restant = EPREUVES[id_regle]["temps"]
		for c in cristaux:
			c.regler(true, false)
		GameState.afficher_message("Les cristaux s'éveillent ! Chacun ne réagit qu'à un certain réglage : change tes règles (1 à 9) et tire dessus.")
		Effets.onde(get_parent(), global_position + Vector3.UP * 0.4, Color(0.35, 0.8, 1.0), 8.0, 0.6)
		Sons.jouer("coffre", global_position)


func _process(delta: float) -> void:
	_temps += delta
	if _glyphe:
		_lueur.emission_energy_multiplier = 2.0 + sin(_temps * 2.0) * 0.8
	if restant <= 0.0:
		return
	restant -= delta
	if restant <= 10.0 and int(restant) != _seconde and restant > 0.0:
		_seconde = int(restant)
		Sensations.chiffre(get_parent(), global_position + Vector3.UP * 4.6, str(_seconde + 1), Color(1.0, 0.5, 0.35), true)
	if restant <= 0.0:
		restant = 0.0
		GameState.afficher_message("Les cristaux s'éteignent… Touche la stèle pour recommencer.")
		for c in cristaux:
			c.regler(false, false)


## Un cristal vient de s'allumer.
func cristal_allume() -> void:
	var allumes := cristaux.filter(func(c): return c.allume).size()
	if allumes < cristaux.size():
		GameState.afficher_message("Cristal allumé : %d sur %d." % [allumes, cristaux.size()])
		return
	restant = 0.0
	GameState.drapeaux["regle_" + id_regle] = true
	var regle: Dictionary = Pouvoir.DECOUVERTES[id_regle]
	var touche: int = Pouvoir.REGLES.keys().find(_regle_de(id_regle)) + 1
	GameState.afficher_message("Règle ancienne apprise ! %s (touche %d). %s" % [regle["nom"], touche, regle["effet"]])
	GameState.gagner_xp(60)
	Effets.onde(get_parent(), global_position + Vector3.UP * 0.5, Color(1.0, 0.8, 0.35), 12.0, 0.9)
	Effets.explosion(get_parent(), global_position + Vector3.UP * 2.5, Color(1.0, 0.8, 0.35), 3.0)
	Sensations.secouer(0.6)
	_actualiser()
	GameState.sauvegarder(true)


static func _regle_de(decouverte: String) -> String:
	for id in Pouvoir.REGLES:
		for v in Pouvoir.REGLES[id]["valeurs"]:
			if v[2] == decouverte:
				return id
	return ""
