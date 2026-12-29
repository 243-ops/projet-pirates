extends "res://scripts/decor_code.gd"
## La Harpe des Vents, au sommet du plus haut piton : deux grandes cornes de bois courbé, seize cordes que le vent fait sonner.
## Le joueur qui les effleure devient « ami du vent » : il saute un peu plus haut (player.gd).

const NOTES := [1, 3, 5, 6, 4]
@export var distance_interaction := 3.2
var _joue := false


func _ready() -> void:
	add_to_group("interactif")
	_hasard.seed = 61
	_bloc(Vector3(0, 0.2, 0), Vector3(3.6, 0.4, 1.0), "Pierre")
	for s: float in [-1.0, 1.0]:
		_bloc(Vector3(s * 1.7, 1.6, 0), Vector3(0.4, 3.2, 0.4), "Bois")
	_dessiner(_harpe, 320.0)


func _corne(s: float, t: float) -> Vector3:
	return Vector3(s * (1.55 + 0.75 * sin(t * 2.3) - 1.25 * t * t), 0.2 + 5.2 * t, 0.35 * sin(t * 3.0) * s)


func _harpe() -> void:
	var pierre := _pierre("falaise", Color(0.9, 0.86, 0.76), 0.6)
	for i in 9:
		var a := TAU * i / 9.0
		_dalle(pierre, Vector3(0.95, 0.42, 0.7), Transform3D(Basis(Vector3.UP, -a + _hasard.randfn(0, 0.08)), Vector3(cos(a) * 1.7, 0.1, sin(a) * 0.55)))
	var bois := _bois(0.78)
	var n := 22
	for s: float in [-1.0, 1.0]:
		for i in n:
			_a._tube(bois, _corne(s, float(i) / n), _corne(s, float(i + 1) / n), lerpf(0.2, 0.05, float(i) / n), lerpf(0.2, 0.05, float(i + 1) / n), 12)
		for t: float in [0.12, 0.5, 0.8]:
			_enrouler(_corne(s, t), lerpf(0.21, 0.06, t), 5)
	_a._tube(bois, _corne(-1, 0.93), _corne(1, 0.93), 0.07, 0.07, 9)
	_a._tube(bois, _corne(-1, 0.1), _corne(1, 0.1), 0.12, 0.12, 10)
	var fil := Atelier._unie(Color(0.75, 0.6, 0.32), 0.3, 0.8)
	for i in 16:
		var u := (i + 0.5) / 16.0
		var bas := _corne(-1, 0.1).lerp(_corne(1, 0.1), lerpf(0.08, 0.92, u))
		var haut := _corne(-1, 0.93).lerp(_corne(1, 0.93), lerpf(0.06, 0.94, u))
		_a._tube(fil, bas, haut, 0.009, 0.006, 5)
		_a._tour(fil, [Vector2(0, -0.03), Vector2(0.022, 0), Vector2(0, 0.03)], _a._ici(bas + Vector3.UP * 0.13), 7)
	# Plumes et rubans d'offrande.
	var tons := [Color(0.5, 0.07, 0.045), Color(0.74, 0.68, 0.55), Color(0.07, 0.22, 0.3)]
	for i in 10:
		var s := 1.0 if i % 2 else -1.0
		var p := _corne(s, 0.3 + 0.06 * i) + Vector3(s * 0.14, 0, 0.1)
		_a._boite(_toile(tons[i % 3]), Vector3(0.05, 0.5, 0.008), _a._ici(p - Vector3.UP * 0.2, Vector3(0.15, _hasard.randf(), s * 0.2)))


func texte_invite() -> String:
	return "" if _joue else "E : effleurer les cordes"


func interagir(_joueur: Node) -> void:
	if _joue:
		return
	_joue = true
	if not GameState.drapeaux.get("ami_du_vent", false):
		GameState.drapeaux["ami_du_vent"] = true
		GameState.afficher_message("Le vent te reconnaît. Tu sautes un peu plus haut, pour toujours.")
		GameState.gagner_xp(80)
		GameState.sauvegarder()
	for n: int in NOTES:
		Sons.jouer("cloche_%d" % n, global_position + Vector3.UP * 2.0)
		await get_tree().create_timer(0.55).timeout
	await get_tree().create_timer(3.0).timeout
	_joue = false
