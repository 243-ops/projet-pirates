extends Node3D
## Évent de vapeur bouché par un rocher (mission « events_valcendre ») : on fait sauter le bouchon, la vapeur jaillit et porte le joueur.

const Batisses := preload("res://scripts/batisses_valcendre.gd")
const Donnees := preload("res://scripts/valcendre.gd")
const Effets := preload("res://scripts/effets.gd")
const Souffle := "res://scripts/souffle.gd"

@export var distance_interaction := 3.4

var numero := 0
var ouvert := false

var _bouchon: Node3D
var _attente := 0.0


func _ready() -> void:
	add_to_group("interactif")
	var tour: Node3D = Batisses.creer("event", {"palette": Donnees.PALETTE})
	add_child(tour)
	_bouchon = Batisses.creer("bouchon", {"palette": Donnees.PALETTE})
	_bouchon.position.y = 0.55
	add_child(_bouchon)
	GameState.partie_chargee.connect(_relire)
	_relire()


func _relire() -> void:
	if GameState.drapeaux.get("event_valcendre_%d" % numero, false) and not ouvert:
		_ouvrir()


func _peut_ouvrir() -> bool:
	return not ouvert and GameState.etat_mission("events_valcendre") == GameState.MISSION_EN_COURS


func texte_invite() -> String:
	if ouvert:
		return ""
	return "E : faire sauter le bouchon" if _peut_ouvrir() else "E : toucher la roche"


func interagir(joueur: Node3D) -> void:
	if ouvert:
		return
	if not _peut_ouvrir():
		GameState.afficher_message("La roche est brûlante, et elle tremble. Quelque chose pousse, dessous.")
		return
	GameState.drapeaux["event_valcendre_%d" % numero] = true
	Sons.jouer("explosion", global_position)
	Effets.explosion(get_parent(), global_position + Vector3.UP * 1.2, Color(0.95, 0.9, 0.85), 2.4)
	_ouvrir()
	if joueur.has_method("subir_degats") and joueur.global_position.distance_to(global_position) < 1.2:
		joueur.subir_degats(4, global_position)
	GameState.ajouter_compteur("events_valcendre")
	GameState.sauvegarder(true)


func _ouvrir() -> void:
	ouvert = true
	remove_from_group("interactif")
	_bouchon.queue_free()
	var v := Batisses.fumee(1.5, 13.0, Color(0.95, 0.95, 0.95, 0.34), 26, 0.1)
	v.initial_velocity_min = 7.0
	v.initial_velocity_max = 9.0
	v.lifetime = 1.8
	v.position.y = 0.9
	add_child(v)
	var s: Node3D = load(Souffle).new()
	s.set("haut", global_position.y + 13.0)
	add_child(s)


## Tant qu'il est bouché, l'évent tremble et siffle quand on approche.
func _process(delta: float) -> void:
	if ouvert:
		set_process(false)
		return
	_attente -= delta
	if _attente > 0.0:
		return
	var j: Node3D = get_tree().get_first_node_in_group("player")
	if j == null or j.global_position.distance_to(global_position) > 26.0:
		_attente = 1.0
		return
	_attente = randf_range(0.5, 1.6)
	Effets.bouffee(self, global_position + Vector3(0, 0.9, 0), Color(0.95, 0.95, 0.95, 0.5), 7, 0.5, 1.1, 2.2, Vector3.UP * 0.4)
	var t := create_tween()
	for k in 4:
		t.tween_property(_bouchon, "rotation", Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)), 0.05)
