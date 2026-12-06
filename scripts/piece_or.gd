extends Node3D
## Une pièce d'or posée au sol : elle tourne, et file vers le joueur quand il approche.
## Pour en faire tomber : PieceOr.semer(parent, position, montant_total).

const DISTANCE_AIMANT := 5.0
const DISTANCE_RAMASSAGE := 1.3
const VITESSE_AIMANT := 9.0

var valeur := 5
var temps := 0.0
var hauteur_sol := 0.0
var _matiere: StandardMaterial3D


static func semer(parent: Node, origine: Vector3, total: int, valeur_piece := 5) -> void:
	var nombre := maxi(1, ceili(float(total) / valeur_piece))
	for i in nombre:
		var piece: Node3D = load("res://scripts/piece_or.gd").new()
		piece.valeur = mini(valeur_piece, total - i * valeur_piece)
		parent.add_child(piece)
		var angle := TAU * i / nombre + randf() * 0.5
		piece.global_position = origine + Vector3(cos(angle), 0, sin(angle)) * randf_range(0.6, 1.6)
		piece.hauteur_sol = origine.y + 0.5
		# Petit saut à l'apparition.
		piece.global_position.y = origine.y + 1.5


func _ready() -> void:
	if _matiere == null:
		_matiere = StandardMaterial3D.new()
		_matiere.albedo_color = Color(1.0, 0.8, 0.2)
		_matiere.metallic = 0.8
		_matiere.roughness = 0.3
		_matiere.emission_enabled = true
		_matiere.emission = Color(0.6, 0.4, 0.0)
	var disque := MeshInstance3D.new()
	var forme := CylinderMesh.new()
	forme.top_radius = 0.22
	forme.bottom_radius = 0.22
	forme.height = 0.06
	forme.material = _matiere
	disque.mesh = forme
	disque.rotation.x = PI / 2.0
	add_child(disque)


func _process(delta: float) -> void:
	temps += delta
	rotation.y += delta * 3.0
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur:
		var cible := joueur.global_position + Vector3.UP * 0.8
		var distance := global_position.distance_to(cible)
		if distance < DISTANCE_RAMASSAGE:
			GameState.ajouter_or(valeur)
			queue_free()
			return
		if distance < DISTANCE_AIMANT:
			global_position = global_position.move_toward(cible, VITESSE_AIMANT * delta)
			return
	# Retombe doucement au sol, puis flotte un peu.
	var sol := hauteur_sol + sin(temps * 3.0) * 0.1
	global_position.y = move_toward(global_position.y, sol, 4.0 * delta)
	# Les pièces oubliées disparaissent au bout d'un moment.
	if temps > 90.0:
		queue_free()
