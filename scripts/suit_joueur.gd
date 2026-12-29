extends GPUParticles3D
## Des particules qui accompagnent le joueur (poussière des grottes).

func _process(_delta: float) -> void:
	var j := get_tree().get_first_node_in_group("joueur") as Node3D
	if j:
		global_position = j.global_position + Vector3.UP * 1.5
