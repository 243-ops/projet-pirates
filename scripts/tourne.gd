extends Node3D
## Fait tourner un nœud sur lui-même (ailes de moulin), un peu plus vite par à-coups de vent.

var vitesse := 0.45
var _temps := randf() * 20.0


func _process(delta: float) -> void:
	_temps += delta
	rotate_object_local(Vector3.BACK, -vitesse * (1.0 + 0.3 * sin(_temps * 0.4)) * delta)
