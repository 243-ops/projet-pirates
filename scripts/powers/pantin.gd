extends StaticBody3D
## Le pantin d'ombre : il sort du sol quand le pirate façonne son pouvoir, reçoit les tirs d'essai
## et montre ce qu'ils valent. Il ne rapporte rien et disparaît quand on ouvre la main.

const Sensations = preload("res://scripts/sensations.gd")

var couleur := Color.WHITE
var recus := 0
var _matiere := ShaderMaterial.new()
var _corps := Node3D.new()
var _presence := 0.0
var _coup := 0.0
var _penche := 0.0
var _part := false


func _ready() -> void:
	add_to_group("pantin")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_matiere.shader = load("res://scripts/powers/pantin.gdshader")
	_matiere.set_shader_parameter("couleur", couleur)
	_matiere.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	_matiere.set_shader_parameter("presence", 0.0)
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	forme.shape = capsule
	forme.position.y = 0.9
	add_child(forme)
	add_child(_corps)
	# [rayon, longueur, position, rotation]
	for d: Array in [[0.15, 0.3, Vector3(0, 1.62, 0), Vector3.ZERO], [0.21, 0.72, Vector3(0, 1.12, 0), Vector3.ZERO],
			[0.075, 0.72, Vector3(-0.33, 1.12, 0), Vector3(0, 0, -0.35)], [0.075, 0.72, Vector3(0.33, 1.12, 0), Vector3(0, 0, 0.35)],
			[0.1, 0.85, Vector3(-0.13, 0.42, 0), Vector3(0, 0, -0.06)], [0.1, 0.85, Vector3(0.13, 0.42, 0), Vector3(0, 0, 0.06)]]:
		var m := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = d[0]
		c.height = maxf(d[1], d[0] * 2.0)
		c.radial_segments = 16
		m.mesh = c
		m.material_override = _matiere
		m.position = d[2]
		m.rotation = d[3]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_corps.add_child(m)


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.01)
	_presence = move_toward(_presence, 0.0 if _part else 1.0, delta * 4.0)
	_coup = move_toward(_coup, 0.0, delta * 3.0)
	_penche = lerpf(_penche, 0.0, 1.0 - exp(-4.0 * delta))
	_corps.rotation.x = _penche
	_corps.scale = Vector3(1.0, maxf(_presence, 0.02), 1.0)
	_matiere.set_shader_parameter("presence", _presence)
	_matiere.set_shader_parameter("coup", _coup)
	if _part and _presence <= 0.0:
		queue_free()


func subir_attaque(attaque: Dictionary) -> void:
	subir_degats(int(attaque["degats"]), attaque["origine"])


func subir_degats(degats: int, origine: Vector3) -> void:
	if _part:
		return
	recus += degats
	_coup = 1.0
	_penche = 0.35 * signf((origine - global_position).dot(global_basis.z) + 0.001) * -1.0
	Sensations.chiffre(get_parent(), global_position + Vector3.UP * 2.0, str(degats), couleur.lightened(0.4), degats >= 45)


func partir() -> void:
	_part = true
	collision_layer = 0
