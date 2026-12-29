extends Node3D
## La lumière du dehors qui entre dans une pièce : claire le jour, bleue et faible la nuit.
## Règle les projecteurs des fenêtres, les rais de lumière et la clarté générale de la pièce.

const Batisseur := preload("res://scripts/batisseur.gd")

var sonde: ReflectionProbe
var clarte := 1.0
var projecteurs: Array[SpotLight3D] = []
static var _rai: ShaderMaterial
static var _ciel: StandardMaterial3D
var _attente := 0.0
var _nuit := -1.0


static func rai() -> ShaderMaterial:
	if _rai == null:
		_rai = ShaderMaterial.new()
		_rai.shader = load("res://scenes/world/rayon.gdshader")
		_rai.set_shader_parameter("bruit", preload("res://scripts/atelier.gd")._nuages())
	return _rai


## Ce qu'on voit derrière les vitres, depuis la pièce.
static func ciel() -> StandardMaterial3D:
	if _ciel == null:
		_ciel = StandardMaterial3D.new()
		_ciel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ciel.disable_receive_shadows = true
	return _ciel


func _ready() -> void:
	_regler()


func _process(delta: float) -> void:
	_attente -= delta
	if _attente <= 0.0:
		_attente = 0.5
		_regler()
		_veiller()


## La sonde ne travaille que pour les pièces proches (mémoire et temps de calcul).
func _veiller() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera and sonde:
		var loin := camera.global_position.distance_to(global_position)
		if loin < 24.0:
			sonde.visible = true
		elif loin > 32.0:
			sonde.visible = false


func _regler() -> void:
	var nuit: float = Batisseur.nuit
	if absf(nuit - _nuit) < 0.02:
		return
	_nuit = nuit
	var teinte := Color(0.86, 0.92, 1.0).lerp(Color(0.32, 0.48, 1.0), nuit)
	rai().set_shader_parameter("teinte", teinte)
	rai().set_shader_parameter("force", lerpf(0.13, 0.045, nuit))
	ciel().albedo_color = Color(0.66, 0.8, 1.0).lerp(Color(0.03, 0.055, 0.12), nuit)
	for p in projecteurs:
		p.light_color = teinte
		p.light_energy = float(p.get_meta("force", 4.0)) * lerpf(0.55, 0.14, nuit)
	if sonde:
		sonde.ambient_color_energy = clarte * lerpf(1.0, 0.6, nuit)
