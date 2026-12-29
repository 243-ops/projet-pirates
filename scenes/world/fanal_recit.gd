extends "res://scripts/decor_code.gd"
## Un vieux fanal de veilleur, à allumer (E) : pilier de pierre, potence de bois, lanterne pendue.
## Utilisé par les étapes « suite » du récit (scripts/recit.gd).

signal allume_par_joueur(fanal: Node3D)

@export var nom := "le fanal"
@export var distance_interaction := 2.8
var allume := false
var _lumiere: OmniLight3D
var _flamme: MeshInstance3D


func _ready() -> void:
	add_to_group("interactif")
	_hasard.seed = nom.hash()
	_dessiner(_pilier, 90.0)
	_flamme = MeshInstance3D.new()
	var boule := SphereMesh.new()
	boule.radius = 0.07
	boule.height = 0.24
	var feu := StandardMaterial3D.new()
	feu.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	feu.albedo_color = Color(1.0, 0.72, 0.3) * 2.2
	boule.material = feu
	_flamme.mesh = boule
	_flamme.position = Vector3(0.42, 1.62, 0)
	add_child(_flamme)
	_lumiere = OmniLight3D.new()
	_lumiere.light_color = Color(1.0, 0.7, 0.36)
	_lumiere.omni_range = 9.0
	_lumiere.position = _flamme.position
	add_child(_lumiere)
	eteindre()


func texte_invite() -> String:
	return "E : allumer %s" % nom if not allume else ""


func interagir(_joueur: Node3D) -> void:
	if allume:
		return
	allume = true
	_flamme.visible = true
	_lumiere.light_energy = 2.4
	Sons.jouer("impact", global_position)
	allume_par_joueur.emit(self)


func eteindre() -> void:
	allume = false
	_flamme.visible = false
	_lumiere.light_energy = 0.0


func _pilier() -> void:
	var pierre := _pierre("pierre", Color(0.7, 0.72, 0.66), 0.7)
	var bois := _bois(0.7)
	var fer := Atelier._unie(Color(0.13, 0.12, 0.11), 0.6, 0.6)
	_a._tour(pierre, [Vector2(0.34, -0.4), Vector2(0.33, 0.16), Vector2(0.27, 0.22), Vector2(0.24, 0.62), Vector2(0.28, 0.68), Vector2(0.27, 0.76), Vector2(0.0, 0.78)], Transform3D.IDENTITY, 12)
	_a._poutre(bois, Vector3(0, 0.6, 0), Vector3(0, 2.25, 0), 0.12, 0.12)
	_a._poutre(bois, Vector3(-0.12, 2.12, 0), Vector3(0.56, 2.12, 0), 0.09, 0.1)
	_a._poutre(bois, Vector3(0, 1.75, 0), Vector3(0.34, 2.1, 0), 0.07, 0.07)
	_a._tube(fer, Vector3(0.42, 2.1, 0), Vector3(0.42, 1.9, 0), 0.012, 0.012, 6)
	_a._tour(fer, [Vector2(0.0, 1.92), Vector2(0.05, 1.9), Vector2(0.17, 1.8), Vector2(0.17, 1.78), Vector2(0.0, 1.79)], _a._ici(Vector3(0.42, 0, 0)), 8)
	_a._tour(fer, [Vector2(0.0, 1.44), Vector2(0.13, 1.44), Vector2(0.14, 1.48), Vector2(0.0, 1.49)], _a._ici(Vector3(0.42, 0, 0)), 8)
	for i in 4:
		var o := Vector3(cos(TAU * i / 4.0 + 0.4), 0, sin(TAU * i / 4.0 + 0.4)) * 0.125
		_a._tube(fer, Vector3(0.42, 1.47, 0) + o, Vector3(0.42, 1.79, 0) + o, 0.01, 0.01, 5)
	_bloc(Vector3(0, 1.0, 0), Vector3(0.5, 2.4, 0.5), "Pierre")
