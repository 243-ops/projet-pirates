extends Node3D
## Le forgeron de cuivre du jacquemart : toutes les demi-minutes il lève son marteau et frappe la cloche.

const Atelier := preload("res://scripts/atelier.gd")
const ATTENTE := 32.0

var _bras: MeshInstance3D
var _attente := 6.0
var _coups := 0


func _ready() -> void:
	var a := Atelier.new()
	var cuivre := Atelier._unie(Color(0.5, 0.27, 0.15), 0.42, 0.75)
	var bronze := Atelier._unie(Color(0.42, 0.33, 0.16), 0.38, 0.8)
	var fer := Atelier._unie(Color(0.12, 0.12, 0.13), 0.5, 0.7)
	# Cloche.
	a._tour(bronze, [Vector2(0.0, 2.5), Vector2(0.42, 2.45), Vector2(0.55, 2.0), Vector2(0.66, 1.4), Vector2(0.95, 1.0), Vector2(0.9, 0.95), Vector2(0.5, 1.5)], a._ici(Vector3(0.7, 0, 0)), 20)
	a._poutre(fer, Vector3(-2.2, 2.6, 0), Vector3(2.2, 2.6, 0), 0.16, 0.2)
	# Le bonhomme : jambes, tablier, torse, tête.
	for s in [-1.0, 1.0]:
		a._tube(cuivre, Vector3(-1.1, 0.0, s * 0.2), Vector3(-1.1, 0.85, s * 0.16), 0.13, 0.17, 8)
	a._tour(cuivre, [Vector2(0.4, 0.55), Vector2(0.33, 0.95), Vector2(0.44, 1.5), Vector2(0.36, 1.72), Vector2(0.12, 1.8)], a._ici(Vector3(-1.1, 0, 0)), 12)
	a._tour(cuivre, [Vector2(0.0, 1.76), Vector2(0.17, 1.84), Vector2(0.21, 2.0), Vector2(0.15, 2.18), Vector2(0, 2.24)], a._ici(Vector3(-1.1, 0, 0)), 12)
	_forme(a)
	var b := Atelier.new()
	b._tube(cuivre, Vector3.ZERO, Vector3(0.62, 0.0, 0), 0.13, 0.1, 8)
	b._tube(fer, Vector3(0.6, -0.1, 0), Vector3(0.78, 0.75, 0), 0.045, 0.045, 6)
	b._boite(fer, Vector3(0.5, 0.24, 0.24), b._ici(Vector3(0.82, 0.8, 0)))
	_bras = _forme(b)
	_bras.position = Vector3(-1.05, 1.55, 0.0)
	_bras.rotation.z = 0.9


func _forme(a: RefCounted) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = a._fondre()
	m.visibility_range_end = 160.0
	add_child(m)
	return m


func _process(delta: float) -> void:
	_attente -= delta
	if _attente > 0.0:
		return
	var vue := get_viewport().get_camera_3d()
	if vue == null or vue.global_position.distance_to(global_position) > 130.0:
		_attente = 4.0
		return
	_coups += 1
	_attente = ATTENTE if _coups % 3 == 0 else 1.9
	var t := create_tween()
	t.tween_property(_bras, "rotation:z", 1.25, 0.55).set_trans(Tween.TRANS_SINE)
	t.tween_property(_bras, "rotation:z", -0.32, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(Sons.jouer.bind("cloche_2", global_position, -7.0))
	t.tween_property(_bras, "rotation:z", 0.9, 0.7).set_trans(Tween.TRANS_SINE)
