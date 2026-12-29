extends Node3D
## Un objet à ramasser pour une mission annexe (plante, caisse, coquillage…).
## Il n'est ramassable que si une mission en cours utilise son « compteur » ;
## sinon, on peut seulement l'examiner. Une fois ramassé, il ne revient plus.

const Modeles = preload("res://scripts/ressources_modeles.gd")
const Nature = preload("res://scripts/nature.gd")

enum Apparence { PLANTE, CAISSE, COQUILLAGE, MODELE }

@export var compteur := "herbes_de_lune"
@export var apparence: Apparence = Apparence.PLANTE
## Pour l'apparence MODELE : le modèle importé et sa hauteur.
@export var modele: PackedScene
@export var hauteur_modele := 0.6
@export var nom_objet := "herbe de lune"
## Ce qu'on lit quand on l'examine sans mission.
@export var description := "Une herbe aux reflets argentés… Quelqu'un saurait peut-être à quoi elle sert."
@export var distance_interaction := 2.6
## Au lancement, l'objet se pose tout seul sur le sol (colline, plage…).
@export var coller_au_sol := true

## Objet dessiné par ressources_modeles.gd (remplace l'apparence).
var dessin := ""
var temps := 0.0
var visuel: Node3D
var _eclat: MeshInstance3D


func _ready() -> void:
	add_to_group("interactif")
	add_to_group("objet_mission")
	visuel = Node3D.new()
	add_child(visuel)
	match apparence if dessin == "" else -1:
		-1: _dessiner(dessin, 1.0)
		Apparence.PLANTE: _dessiner("herbe_lune", 1.15)
		Apparence.CAISSE: _construire_caisse()
		Apparence.COQUILLAGE: _dessiner("coquillage", 1.4)
		Apparence.MODELE:
			var m := Node3D.new()
			m.set_script(preload("res://scripts/modele_importe.gd"))
			m.par_hauteur = true
			m.longueur = hauteur_modele
			visuel.add_child(m)
			m.scene = modele
			var lueur := OmniLight3D.new()
			lueur.light_color = Color(1.0, 0.85, 0.5)
			lueur.light_energy = 0.8
			lueur.omni_range = 3.0
			lueur.position.y = 0.8
			visuel.add_child(lueur)
	_eclat = Modeles.eclat(0.75)
	_eclat.visible = false
	add_child(_eclat)
	_appliquer_sauvegarde()
	GameState.partie_chargee.connect(_appliquer_sauvegarde)


func _drapeau() -> String:
	return "ramasse:" + String(get_tree().current_scene.get_path_to(self))


func _appliquer_sauvegarde() -> void:
	if GameState.drapeaux.get(_drapeau(), false):
		queue_free()


func _physics_process(_delta: float) -> void:
	set_physics_process(false)
	if not coller_au_sol or Engine.is_editor_hint():
		return
	var espace := get_world_3d().direct_space_state
	var rayon := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 30.0,
		global_position + Vector3.DOWN * 10.0)
	var touche := espace.intersect_ray(rayon)
	# On traverse les toits, les épaves et les arbres jusqu'au vrai sol.
	for essai in 6:
		if touche.is_empty() or not (touche["collider"].is_in_group("modele_solide") or touche["position"].y > global_position.y + 9.0):
			break
		rayon.exclude = rayon.exclude + [touche["rid"]]
		touche = espace.intersect_ray(rayon)
	if touche:
		global_position = touche["position"]


func _process(delta: float) -> void:
	temps -= delta
	if temps < 0.0:  # l'éclat le signale tant que la mission est en cours
		temps = 0.5
		_eclat.visible = _mission_active()


func _mission_active() -> bool:
	for id in GameState.missions:
		var mission: Dictionary = GameState.missions[id]
		if mission["compteur"] == compteur and int(mission["etat"]) == GameState.MISSION_EN_COURS \
				and not GameState.mission_reussie(id):
			return true
	return false


func texte_invite() -> String:
	if _mission_active():
		return "E : ramasser : %s" % nom_objet
	return "E : examiner"


func interagir(_joueur: Node3D) -> void:
	if not _mission_active():
		GameState.afficher_message(description)
		return
	GameState.drapeaux[_drapeau()] = true
	remove_from_group("interactif")
	Sons.jouer("pieces", global_position, -8.0)
	GameState.ajouter_compteur(compteur)
	var disparition := create_tween()
	disparition.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)
	disparition.tween_callback(queue_free)


# --- Apparences --------------------------------------------------------------

func _dessiner(nom: String, echelle := 1.0) -> void:
	var tirage := hash(position.snappedf(0.1))
	var m := MeshInstance3D.new()
	m.mesh = Modeles.modele(nom, tirage)
	m.scale = Vector3.ONE * echelle
	m.rotation.y = tirage % 628 / 100.0
	visuel.add_child(m)


## Une caisse échouée, un peu penchée, à moitié prise dans le sol.
func _construire_caisse() -> void:
	var caisse := Nature.poser(visuel, "wooden_crate_01", Vector3(0, -0.05, 0), 25.0)
	caisse.rotation.z = 0.09
	caisse.scale = Vector3.ONE * 0.75 / maxf(caisse.mesh.get_aabb().size.x, 0.1)
	caisse.visibility_range_end = 90.0
