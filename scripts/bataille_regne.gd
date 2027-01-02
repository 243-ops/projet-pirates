extends Node
## La bataille que le souverain mène en personne dans la cour du château (regne.gd `etat()["bataille"]` = nombre d'ennemis).
## Un nœud par royaume, créé par main.gd ; il n'entre dans le groupe « bataille_regne » que pendant le combat.
## Il emprunte à couronne.gd la façon de lever une troupe et de trouver le sol libre.

const ENTREE := Vector2(0.0, 22.0)
const CRIS := ["Les hommes gris franchissent la grille : « Au nom de l'Amirauté, ce royaume est un oubli ! »", "Une deuxième ligne arrive, tampons au poing !"]

var regne: Node
var couronne: Node3D
var _troupe := []
var _reste := 0
var _vague := 0
var _repos := 0.0


func _ready() -> void:
	GameState.joueur_reapparu.connect(_perdue)
	GameState.partie_chargee.connect(_ranger)


func _process(delta: float) -> void:
	_repos -= delta
	if _repos > 0.0 or not regne.actif() or int(regne.etat()["bataille"]) <= 0:
		return
	_repos = 0.5
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or couronne.royaume == null or not couronne.royaume.pret or GameState.en_dialogue or get_tree().get_first_node_in_group("sous_terre"):
		return
	var loin := Vector2(joueur.global_position.x, joueur.global_position.z).distance_to(_plat(couronne.dans_la_cour(ENTREE)))
	if is_in_group("bataille_regne"):
		if loin > 110.0:
			_perdue()
	elif loin < 40.0:
		add_to_group("bataille_regne")
		_reste = int(regne.etat()["bataille"])
		_vague = 0
		_envoyer()


static func _plat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _envoyer() -> void:
	var n := mini(_reste, 5) if _reste != 6 else 3
	_reste -= n
	_troupe = couronne._lever_troupe(couronne.dans_la_cour(ENTREE), n, CRIS[mini(_vague, 1)], _un_de_moins)
	_vague += 1


func _un_de_moins() -> void:
	if not is_in_group("bataille_regne") or _troupe.any(func(b: Variant) -> bool: return is_instance_valid(b) and not b.mort):
		return
	if _reste > 0:
		_envoyer()
		return
	_ranger()
	regne.fin_de_bataille(true)


func _perdue() -> void:
	if is_in_group("bataille_regne"):
		_ranger()
		regne.fin_de_bataille(false)


func _ranger() -> void:
	if is_in_group("bataille_regne"):
		remove_from_group("bataille_regne")
	for b: Variant in _troupe:
		if is_instance_valid(b) and not b.mort:
			b.queue_free()
	_troupe = []
