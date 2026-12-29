extends "res://scripts/decor_code.gd"
## Une cloche du récit principal (scripts/recit.gd) : bronze gravé pendu à un portique de vieux bois, sur un socle rond.
## `rang` = sa note (assets/sons/cloche_<rang>.ogg, 0 = la Mère-Cloche). `cadre` : « portique », « couchee » (tombée dans le sol) ou « nue ».
## `habit` : ce que son île a déposé dessus ("" , « mousse », « glace », « sel », « suie »).

signal sonnee

const Tourneur := preload("res://scripts/tourneur.gd")
const HABITS := {
	"": [0.55, Color(0.24, 0.42, 0.35)], "mousse": [0.72, Color(0.16, 0.27, 0.09)], "glace": [0.62, Color(0.62, 0.78, 0.88)],
	"sel": [0.55, Color(0.6, 0.62, 0.58)], "suie": [0.7, Color(0.075, 0.062, 0.058)],
}
## Robe de la cloche, dehors puis dedans, de bas en haut (0 = anneau).
const ROBE := [Vector2(0.47, -1.08), Vector2(0.52, -1.07), Vector2(0.525, -1.02), Vector2(0.47, -0.93), Vector2(0.455, -0.9), Vector2(0.45, -0.87),
	Vector2(0.4, -0.72), Vector2(0.405, -0.7), Vector2(0.37, -0.56), Vector2(0.375, -0.54), Vector2(0.325, -0.36), Vector2(0.31, -0.27),
	Vector2(0.315, -0.25), Vector2(0.29, -0.2), Vector2(0.22, -0.145), Vector2(0.1, -0.12), Vector2(0.07, -0.09), Vector2(0.0, -0.085)]
const DEDANS := [Vector2(0.0, -0.2), Vector2(0.2, -0.22), Vector2(0.27, -0.32), Vector2(0.34, -0.7), Vector2(0.4, -0.92), Vector2(0.47, -1.08)]

@export var nom := "La cloche"
@export var rang := 1
@export var cadre := "portique"
@export var habit := ""
@export var taille := 1.0
@export var distance_interaction := 3.4
## Vide = on peut la sonner ; sinon la raison affichée.
var verrou := ""

var _pivot: Node3D
var _battant: Node3D
var _repos := Vector3.ZERO
var _elan: Tween


func _ready() -> void:
	add_to_group("interactif")
	_hasard.seed = rang * 71 + 5
	scale = Vector3.ONE * taille
	_dessiner(_socle, 180.0)
	if cadre == "portique":
		_dessiner(_portique, 180.0)
	_pendre()


func texte_invite() -> String:
	return "E : sonner %s" % nom if verrou == "" else "E : examiner %s" % nom


func interagir(_joueur: Node3D) -> void:
	if verrou != "":
		GameState.afficher_message(verrou)
		return
	sonner()


## Elle se balance, la note part au loin et l'air tremble autour.
func sonner() -> void:
	Sons.jouer("cloche_mere" if rang == 0 else "cloche_%d" % rang, global_position + Vector3.UP * 2.0, 4.0, 0.0)
	var axe := "rotation:x" if cadre != "couchee" else "rotation:y"
	var base := _repos.x if cadre != "couchee" else _repos.y
	if _elan:
		_elan.kill()
	_elan = create_tween()
	for i in 9:
		var force := (0.3 if cadre != "couchee" else 0.03) * pow(0.72, i) * (1.0 if i % 2 == 0 else -1.0)
		_elan.tween_property(_pivot, axe, base + force, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_elan.parallel().tween_property(_battant, "rotation:x", -force * 1.4, 0.42).set_trans(Tween.TRANS_SINE)
	_elan.tween_property(_pivot, axe, base, 0.4)
	var effets = load("res://scripts/effets.gd")
	for i in 3:
		get_tree().create_timer(0.35 * i).timeout.connect(func() -> void:
			if is_inside_tree():
				effets.onde(get_tree().current_scene, global_position + Vector3.UP * 0.15, Color(1.0, 0.86, 0.5), (4.0 + 3.0 * i) * taille, 0.9))
	sonnee.emit()


func _bronze() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/bronze_cloche.gdshader")
	m.set_shader_parameter("bruit", Atelier._nuages())
	m.set_shader_parameter("patine", HABITS[habit][0])
	m.set_shader_parameter("depot", HABITS[habit][1])
	return m


func _pendre() -> void:
	var bronze := _bronze()
	_pivot = Node3D.new()
	add_child(_pivot)
	var robe := Tourneur.objet(_pivot, ROBE, bronze, Vector3.ZERO, 40)
	robe.name = "Robe"
	Tourneur.objet(_pivot, DEDANS, bronze, Vector3.ZERO, 32)
	# Anneau : six anses de bronze sous la poutre.
	var a := Atelier.new()
	for i in 6:
		var o := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		a._tube(bronze, o * 0.13 + Vector3.DOWN * 0.13, o * 0.11 + Vector3.UP * 0.02, 0.026, 0.024, 7)
		a._tube(bronze, o * 0.11 + Vector3.UP * 0.02, Vector3.UP * 0.07, 0.024, 0.028, 7)
	var anses := MeshInstance3D.new()
	anses.mesh = a._fondre()
	_pivot.add_child(anses)
	_battant = Node3D.new()
	_battant.position.y = -0.22
	_pivot.add_child(_battant)
	var fer := Atelier._unie(Color(0.12, 0.11, 0.105), 0.6, 0.7)
	var b := Atelier.new()
	b._tube(fer, Vector3.ZERO, Vector3.DOWN * 0.72, 0.022, 0.03, 8)
	b._tour(fer, [Vector2(0.03, -0.72), Vector2(0.07, -0.77), Vector2(0.085, -0.84), Vector2(0.06, -0.91), Vector2(0.03, -0.96), Vector2(0.0, -1.0)], Transform3D.IDENTITY, 12)
	var tige := MeshInstance3D.new()
	tige.mesh = b._fondre()
	_battant.add_child(tige)
	if cadre == "couchee":
		_pivot.position = Vector3(0.1, 0.92, -0.55)
		_pivot.rotation = Vector3(-1.15, 0.5, 0.25)
		_bloc(Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.3), "Pierre")
	else:
		_pivot.position.y = 2.42 if cadre == "portique" else 0.0
	_repos = _pivot.rotation


func _socle() -> void:
	var pierre := _pierre("pierre", Color(0.78, 0.76, 0.7), 0.7)
	if cadre == "nue":
		return
	var r := 1.5
	_a._tour(pierre, [Vector2(r + 0.16, -0.7), Vector2(r + 0.14, 0.05), Vector2(r + 0.06, 0.1), Vector2(r - 0.02, 0.11), Vector2(r - 0.04, 0.2), Vector2(r - 0.12, 0.24),
		Vector2(0.0, 0.25)], Transform3D.IDENTITY, 28)
	_bloc(Vector3(0, -0.13, 0), Vector3(r * 1.75, 0.74, r * 1.75), "Pierre")
	for i in 5:
		var angle := _hasard.randf() * TAU
		_poser("rock_moss_set_02", i % 3, Vector3(cos(angle), 0, sin(angle)) * (r + 0.25), _hasard.randf() * 360.0, _hasard.randf_range(0.2, 0.42))


func _portique() -> void:
	var bois := _bois(0.75)
	var fonce := _bois(0.5)
	var fer := Atelier._unie(Color(0.13, 0.115, 0.1), 0.65, 0.6)
	for s in [-1.0, 1.0]:
		var x: float = 1.0 * s
		_a._poutre(bois, Vector3(x, 0.05, 0), Vector3(x * 0.97, 2.62, 0), 0.2, 0.22)
		for d in [-1.0, 1.0]:
			_a._poutre(fonce, Vector3(x, 0.24, 0.72 * d), Vector3(x, 1.25, 0.05 * d), 0.12, 0.13)
		_a._poutre(fonce, Vector3(x, 0.3, -0.85), Vector3(x, 0.3, 0.85), 0.16, 0.14)
		_a._poutre(fonce, Vector3(x, 1.85, 0), Vector3(x * 0.42, 2.5, 0), 0.11, 0.12)
		_a._boite(fer, Vector3(0.24, 0.07, 0.26), _a._ici(Vector3(x * 0.98, 2.2, 0)))
		_bloc(Vector3(x, 1.3, 0), Vector3(0.24, 2.6, 0.26))
	_a._poutre(bois, Vector3(-1.35, 2.62, 0), Vector3(1.35, 2.62, 0), 0.24, 0.24)
	# Petit toit de bardeaux, pour que la pluie ne la fasse pas chanter.
	for cote in [-1.0, 1.0]:
		for rangee in 4:
			var u: float = rangee / 4.0
			for i in 11:
				var x := -1.4 + 0.28 * i + (0.14 if rangee % 2 else 0.0)
				var tr := Transform3D(Basis(Vector3.RIGHT, cote * (0.72 + _hasard.randf_range(-0.03, 0.03))), Vector3(x, 3.24 - u * 0.52, cote * (0.1 + u * 0.62)))
				_a._boite(fonce if _hasard.randf() < 0.6 else bois, Vector3(0.265, 0.025, 0.3), tr)
	_a._poutre(bois, Vector3(-1.5, 3.32, 0), Vector3(1.6, 3.32, 0), 0.09, 0.09)
	for x in [-1.25, 1.25]:
		_a._poutre(bois, Vector3(x, 2.7, 0), Vector3(x, 3.3, 0), 0.12, 0.12)
	# Corde pour tirer.
	_a._cordage(Vector3(0.0, 2.55, 0.13), Vector3(0.42, 1.1, 0.62), 0.016, 0.0)
	_a._cordage(Vector3(0.42, 1.1, 0.62), Vector3(0.42, 0.75, 0.64), 0.03, 0.0)
