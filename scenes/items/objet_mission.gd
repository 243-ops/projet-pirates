extends Node3D
## Un objet à ramasser pour une mission annexe (plante, caisse, coquillage…).
## Il n'est ramassable que si une mission en cours utilise son « compteur » ;
## sinon, on peut seulement l'examiner. Une fois ramassé, il ne revient plus.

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

var temps := 0.0
var visuel: Node3D


func _ready() -> void:
	add_to_group("interactif")
	add_to_group("objet_mission")
	visuel = Node3D.new()
	add_child(visuel)
	match apparence:
		Apparence.PLANTE: _construire_plante()
		Apparence.CAISSE: _construire_caisse()
		Apparence.COQUILLAGE: _construire_coquillage()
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
	temps += delta
	# Il brille doucement quand la mission est en cours.
	var actif := _mission_active()
	visuel.scale = Vector3.ONE * (1.0 + (sin(temps * 4.0) * 0.08 if actif else 0.0))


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

func _matiere(couleur: Color, lumineuse := false) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.roughness = 0.8
	if lumineuse:
		matiere.emission_enabled = true
		matiere.emission = couleur
		matiere.emission_energy_multiplier = 0.8
	return matiere


func _maille(forme: Mesh, position_locale: Vector3, rotation_locale := Vector3.ZERO) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = forme
	instance.position = position_locale
	instance.rotation = rotation_locale
	visuel.add_child(instance)


func _construire_plante() -> void:
	var tige := CylinderMesh.new()
	tige.top_radius = 0.03
	tige.bottom_radius = 0.04
	tige.height = 0.6
	tige.material = _matiere(Color(0.25, 0.55, 0.3))
	for i in 5:
		var angle := TAU * i / 5.0
		var penche := Vector3(cos(angle), 0, sin(angle)) * 0.12
		_maille(tige, Vector3(0, 0.3, 0) + penche, Vector3(sin(angle) * 0.3, 0, -cos(angle) * 0.3))
	var fleur := SphereMesh.new()
	fleur.radius = 0.12
	fleur.height = 0.2
	fleur.material = _matiere(Color(0.75, 0.85, 1.0), true)
	for i in 3:
		var angle := TAU * i / 3.0
		_maille(fleur, Vector3(cos(angle) * 0.15, 0.62, sin(angle) * 0.15))


func _construire_caisse() -> void:
	var boite := BoxMesh.new()
	boite.size = Vector3(0.8, 0.6, 0.6)
	boite.material = _matiere(Color(0.55, 0.38, 0.2))
	_maille(boite, Vector3(0, 0.3, 0), Vector3(0, 0.4, 0.08))
	var cercle := BoxMesh.new()
	cercle.size = Vector3(0.84, 0.08, 0.64)
	cercle.material = _matiere(Color(0.3, 0.3, 0.32))
	_maille(cercle, Vector3(0, 0.45, 0), Vector3(0, 0.4, 0.08))


func _construire_coquillage() -> void:
	var coquille := SphereMesh.new()
	coquille.radius = 0.22
	coquille.height = 0.2
	coquille.is_hemisphere = true
	coquille.material = _matiere(Color(1.0, 0.7, 0.75), true)
	_maille(coquille, Vector3(0, 0.05, 0))
