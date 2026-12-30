extends Node3D
## Un autel du vent : on le touche, son vent prête un palier de vol (scripts/powers/vol.gd), et il faut passer dans tous les
## anneaux avant la fin du temps. Réussi, on garde le palier pour toujours : 1 planer, 2 s'élever, 3 voler librement.

const Effets = preload("res://scripts/effets.gd")
const Sensations = preload("res://scripts/sensations.gd")
const Nature := preload("res://scripts/nature.gd")

## île → palier, temps, autel (x, z, hauteur d'où chercher le sol), anneaux (x, y, z) dans le repère de l'île.
const AUTELS := {
	"depart": {"palier": 1, "temps": 30.0, "autel": Vector3(19.5, 20, -7),
		"anneaux": [Vector3(30, 8.6, -9), Vector3(35.5, 7.6, -11), Vector3(41, 6.6, -14), Vector3(46, 5.5, -18), Vector3(50, 4.4, -23)]},
	"recif": {"palier": 2, "temps": 60.0, "autel": Vector3(10, 30, 14),
		"anneaux": [Vector3(10, 5, 9), Vector3(6, 8.5, 5), Vector3(0, 12, 4), Vector3(-7, 15.5, 2), Vector3(-10, 19.5, -4), Vector3(-12, 24.5, -9)]},
	"perchoir": {"palier": 3, "temps": 75.0, "autel": Vector3(-3, 40, -26),
		"anneaux": [Vector3(-22, 27, -23), Vector3(-42, 27, -18), Vector3(-34, 23, 2), Vector3(-12, 22.5, 24), Vector3(-2, 24, 28), Vector3(10, 21, 30),
			Vector3(20, 20, 30), Vector3(24, 13, 14), Vector3(16, 9, 2), Vector3(14, 16, -14), Vector3(-3, 27.5, -26)]},
}
const LECONS := {
	1: "Saute, saute encore en l'air et reste appuyé : le vent te porte.",
	2: "En planant, lâche et appuie de nouveau : chaque appui te donne un élan vers le haut.",
	3: "Reste appuyé et regarde où tu veux aller : tu voles. Maj pour filer.",
}
const NOMS := {1: "planer", 2: "t'élever", 3: "voler librement"}
const CIEL := Color(0.55, 0.9, 1.0)
const RAYON_ANNEAU := 1.9

var id := "depart"
var distance_interaction := 3.4
var nom := "Autel du vent"
var restant := 0.0
## Prochain anneau à passer.
var suivant := 0
var anneaux: Array = []
var _palier := 1
var _lueur := StandardMaterial3D.new()
var _spirale: Node3D
var _temps := 0.0
var _seconde := 0


func _ready() -> void:
	add_to_group("interactif")
	add_to_group("autel_vent")
	_palier = AUTELS[id]["palier"]
	for i in 4:
		await get_tree().physics_frame
	var haut: Vector3 = AUTELS[id]["autel"]
	var requete := PhysicsRayQueryParameters3D.create(to_global(haut), to_global(Vector3(haut.x, -2.0, haut.z)))
	var touche := get_world_3d().direct_space_state.intersect_ray(requete)
	var sol: Vector3 = touche["position"] if not touche.is_empty() else to_global(Vector3(haut.x, 1.0, haut.z))
	# Les anneaux se placent d'abord, tant que ce nœud est encore au centre de l'île.
	var lieux: Array = AUTELS[id]["anneaux"].map(func(p): return to_global(p))
	global_position = sol
	_construire()
	for i in lieux.size():
		var avant: Vector3 = lieux[i - 1] if i > 0 else sol + Vector3.UP * 2.0
		var apres: Vector3 = lieux[i + 1] if i + 1 < lieux.size() else lieux[i] * 2.0 - avant
		anneaux.append(_anneau(lieux[i], (apres - avant).normalized()))
	_actualiser()
	GameState.partie_chargee.connect(_actualiser)


## Trois lames de pierre courbées autour d'une vasque, et une spirale de lumière qui tourne au milieu.
func _construire() -> void:
	var pierre: Material = load("res://assets/materiaux/roche.tres")
	var vasque := CylinderMesh.new()
	vasque.top_radius = 1.25
	vasque.bottom_radius = 1.5
	vasque.height = 0.6
	vasque.radial_segments = 24
	vasque.material = pierre
	_poser(self, vasque, Vector3(0, 0.1, 0))
	for i in 3:
		var bras := Node3D.new()
		bras.rotation.y = TAU * i / 3.0
		add_child(bras)
		# Une lame faite de blocs qui se penchent peu à peu vers le centre.
		var ou := Vector3(0, -0.1, 1.75)
		var angle := 0.12
		for k in 6:
			var bloc := BoxMesh.new()
			var fin := 1.0 - 0.12 * k
			bloc.size = Vector3(0.62 * fin, 0.74, 0.34 * fin)
			bloc.material = pierre
			var centre := ou + Vector3(0, cos(angle), -sin(angle)) * 0.33
			_poser(bras, bloc, centre, Vector3(-angle, 0.05 * (k % 2), 0))
			ou += Vector3(0, cos(angle), -sin(angle)) * 0.62
			angle += 0.16
		for k in 3:
			var trait_ := BoxMesh.new()
			trait_.size = Vector3(0.3 - 0.06 * k, 0.05, 0.03)
			trait_.material = _lueur
			_poser(bras, trait_, Vector3(0, 0.75 + 0.32 * k, 1.86 - 0.045 * k), Vector3(-0.15, 0, 0.25))
	_lueur.emission_enabled = true
	_spirale = Node3D.new()
	add_child(_spirale)
	for i in 22:
		var grain := SphereMesh.new()
		grain.radius = 0.05 + 0.03 * sin(PI * i / 21.0)
		grain.height = grain.radius * 2.0
		grain.radial_segments = 8
		grain.rings = 4
		grain.material = _lueur
		var a := i * 0.55
		var r := 0.75 - 0.028 * i
		_poser(_spirale, grain, Vector3(cos(a) * r, 0.55 + 0.105 * i, sin(a) * r))
	var lampe := OmniLight3D.new()
	lampe.light_color = CIEL
	lampe.light_energy = 1.1
	lampe.omni_range = 7.0
	lampe.position.y = 1.6
	add_child(lampe)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var tambour := CylinderShape3D.new()
	tambour.radius = 1.5
	tambour.height = 0.9
	forme.shape = tambour
	corps.add_child(forme)
	add_child(corps)


func _poser(parent: Node3D, forme: Mesh, ou: Vector3, tourne := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.position = ou
	m.rotation = tourne
	parent.add_child(m)
	return m


func _anneau(lieu: Vector3, vers: Vector3) -> MeshInstance3D:
	var tore := TorusMesh.new()
	tore.inner_radius = RAYON_ANNEAU - 0.13
	tore.outer_radius = RAYON_ANNEAU + 0.13
	tore.rings = 48
	tore.ring_segments = 10
	var matiere := StandardMaterial3D.new()
	matiere.emission_enabled = true
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tore.material = matiere
	var m := MeshInstance3D.new()
	m.mesh = tore
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	add_child(m)
	m.global_position = lieu
	# Le trou d'un tore regarde vers le haut : on le couche face à la route.
	m.quaternion = Quaternion(Vector3.UP, vers)
	m.hide()
	return m


func gagne() -> bool:
	return int(GameState.drapeaux.get("vol", 0)) >= _palier


func _actualiser() -> void:
	var c := Color(1.0, 0.85, 0.45) if gagne() else CIEL
	_lueur.albedo_color = c
	_lueur.emission = c
	_lueur.emission_energy_multiplier = 1.8


func texte_invite() -> String:
	if restant > 0.0:
		return "Passe dans les anneaux !"
	return "E : refaire la course du vent" if gagne() else "E : toucher l'autel du vent"


func interagir(joueur: Node3D) -> void:
	if restant > 0.0:
		return
	if not GameState.has_fruit:
		GameState.afficher_message("Le vent tourne autour de toi sans te soulever… Il lui faudrait un fruit à porter.")
		return
	if int(GameState.drapeaux.get("vol", 0)) < _palier - 1:
		GameState.afficher_message("Ce vent est trop fort pour toi. Apprends d'abord à %s, à l'autel %s." % [NOMS[_palier - 1],
			"de l'Île du Départ" if _palier == 2 else "du Récif des Mouettes"])
		return
	restant = AUTELS[id]["temps"]
	suivant = 0
	joueur.vol.prete = _palier
	joueur.essence.energie = joueur.essence.maximum()
	GameState.afficher_message(LECONS[_palier])
	Effets.onde(get_parent(), global_position + Vector3.UP * 0.4, CIEL, 8.0, 0.7)
	Sons.jouer("vent", global_position)
	_montrer()


func _montrer() -> void:
	for i in anneaux.size():
		var m: MeshInstance3D = anneaux[i]
		m.visible = restant > 0.0 and i >= suivant
		var matiere: StandardMaterial3D = m.mesh.material
		matiere.albedo_color = Color(1.0, 0.86, 0.45, 0.95) if i == suivant else Color(CIEL, 0.4)


func _physics_process(delta: float) -> void:
	_temps += delta
	if _spirale:
		_spirale.rotation.y = _temps * (3.5 if restant > 0.0 else 0.8)
	if restant <= 0.0:
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	restant -= delta
	if int(restant) != _seconde and restant < 10.0 and restant > 0.0:
		_seconde = int(restant)
		Sensations.chiffre(get_parent(), joueur.global_position + Vector3.UP * 2.4, str(_seconde + 1), Color(1.0, 0.6, 0.4), true)
	if restant <= 0.0 or joueur.mort or joueur.en_bateau:
		_finir(joueur, false)
		return
	var but: MeshInstance3D = anneaux[suivant]
	but.scale = Vector3.ONE * (1.0 + 0.05 * sin(_temps * 6.0))
	if but.global_position.distance_to(joueur.global_position + Vector3.UP * 0.9) < RAYON_ANNEAU + 0.35:
		suivant += 1
		joueur.essence.rendre(35.0)
		Sons.jouer("cloche_%d" % mini(suivant, 7), joueur.global_position, -10.0)
		Effets.eclat(get_parent(), but.global_position, Color(1.0, 0.86, 0.45), 18, 5.0)
		if suivant >= anneaux.size():
			_finir(joueur, true)
		else:
			_montrer()


func _finir(joueur: Node3D, reussi: bool) -> void:
	restant = 0.0
	joueur.vol.prete = 0
	_montrer()
	if not reussi:
		GameState.afficher_message("Le vent retombe… Touche l'autel pour recommencer, autant de fois que tu veux.")
		return
	if gagne():
		GameState.afficher_message("Belle course !")
		return
	GameState.drapeaux["vol"] = _palier
	GameState.afficher_message("Le vent t'a reconnu ! Tu sais maintenant %s, partout dans le monde." % NOMS[_palier])
	GameState.gagner_xp(60 * _palier)
	Effets.onde(get_parent(), joueur.global_position, Color(1.0, 0.86, 0.45), 10.0, 0.9)
	Sensations.secouer(0.4)
	_actualiser()
	GameState.sauvegarder(true)
