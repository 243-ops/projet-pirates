extends Node3D
## Une flaque de cire (Maître Cachet, chef.gd) : elle s'étale, elle englue les bottes quelques instants, puis elle se fige et s'efface.

const P := preload("res://scripts/parures.gd")
const DUREE := 5.0
var rayon := 2.0
var _age := 0.0
var _matiere: StandardMaterial3D


func _ready() -> void:
	_matiere = StandardMaterial3D.new()
	_matiere.albedo_color = Color(0.5, 0.48, 0.55)
	_matiere.roughness = 0.12
	_matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var bords := randf() * TAU
	var onde := func(a: float, _u: float) -> Array: return [0.07 * sin(a * 5.0 + bords) + 0.05 * sin(a * 3.0), 0.0]
	var m := MeshInstance3D.new()
	m.mesh = P.tour([[0.001, 0.035], [0.55, 0.04], [0.8, 0.055], [0.92, 0.04], [1.0, 0.0]], 40, onde)
	m.material_override = _matiere
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	scale = Vector3(0.3, 1.0, 0.3) * Vector3(rayon, 1.0, rayon)
	create_tween().tween_property(self, "scale", Vector3(rayon, 1.0, rayon), 0.35).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > DUREE:
		queue_free()
		return
	_matiere.albedo_color.a = clampf((DUREE - _age) / 0.8, 0.0, 1.0)
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or _age > DUREE - 0.8 or joueur.esquive > 0.0:
		return
	var ecart := joueur.global_position - global_position
	if Vector2(ecart.x, ecart.z).length() < rayon * 0.9 and absf(ecart.y) < 0.5:
		joueur.englue = 0.15
