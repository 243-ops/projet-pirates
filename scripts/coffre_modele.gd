extends "res://scripts/atelier.gd"
## Le coffre au trésor (scenes/items/coffre.tscn), dessiné en code : planches, couvercle bombé, ferrures cloutées, pièces d'or.
## `habiller(coffre)` pose la caisse et l'or sur le coffre, et le couvercle sur son nœud « Couvercle » (charnière). Façade vers -Z.

const L := 1.1
const P := 0.66
const H := 0.5
const RAYON := 0.35
const SANGLES := [-0.36, 0.0, 0.36]

static var _faits: Array[Mesh] = []


static func habiller(coffre: Node3D) -> void:
	if _faits.is_empty():
		for partie in ["_caisse", "_tresor", "_couvercle"]:
			var a = load("res://scripts/coffre_modele.gd").new()
			a.call(partie)
			_faits.append(a._fondre())
	for i in 3:
		var vue := MeshInstance3D.new()
		vue.mesh = _faits[i]
		vue.visibility_range_end = 80.0
		(coffre.get_node("Couvercle") if i == 2 else coffre).add_child(vue)


func _fer() -> Material:
	return _unie(Color(0.13, 0.115, 0.1), 0.55, 0.75)


func _clou(p: Vector3, axe: Vector3) -> void:
	_tube(_fer(), p, p + axe * 0.012, 0.014, 0.008, 6)


func _caisse() -> void:
	var clair := _boiserie(Color(1.15, 0.92, 0.68))
	var sombre := _boiserie(Color(0.9, 0.7, 0.5))
	var h := RandomNumberGenerator.new()
	h.seed = 3
	for i in 3:
		var y := 0.05 + (i + 0.5) * (H - 0.05) / 3.0
		var haut := (H - 0.05) / 3.0 - 0.006
		for c in [-1.0, 1.0]:
			_boite(clair if (i + int(c)) % 2 else sombre, Vector3(L, haut, 0.035), _ici(Vector3(0, y, c * (P * 0.5 - 0.018 + h.randf_range(0, 0.004)))))
			_boite(sombre if i % 2 else clair, Vector3(0.035, haut, P - 0.07), _ici(Vector3(c * (L * 0.5 - 0.02), y, 0)))
	_boite(sombre, Vector3(L - 0.04, 0.03, P - 0.04), _ici(Vector3(0, 0.06, 0)))
	for z in [-0.24, 0.24]:
		_boite(sombre, Vector3(L + 0.02, 0.05, 0.08), _ici(Vector3(0, 0.025, z)))
	for x in SANGLES:
		for c in [-1.0, 1.0]:
			_boite(_fer(), Vector3(0.07, H - 0.04, 0.012), _ici(Vector3(x, H * 0.5 + 0.02, c * (P * 0.5 + 0.008))))
			for k in 4:
				_clou(Vector3(x, 0.09 + k * 0.12, c * (P * 0.5 + 0.013)), Vector3(0, 0, c))
	# Cornières et poignées en corde.
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_boite(_fer(), Vector3(0.075, H - 0.03, 0.01), _ici(Vector3(cx * (L * 0.5 - 0.03), H * 0.5 + 0.02, cz * (P * 0.5 + 0.007))))
			_boite(_fer(), Vector3(0.01, H - 0.03, 0.075), _ici(Vector3(cx * (L * 0.5 + 0.004), H * 0.5 + 0.02, cz * (P * 0.5 - 0.03))))
		_cordage(Vector3(cx * (L * 0.5 + 0.02), 0.36, -0.13), Vector3(cx * (L * 0.5 + 0.02), 0.36, 0.13), 0.017, 0.09)
		for z in [-0.13, 0.13]:
			_tour(_fer(), [Vector2(0.03, 0), Vector2(0.026, 0.016), Vector2(0, 0.024)], Transform3D(Basis(Vector3.BACK, -cx * PI / 2.0), Vector3(cx * (L * 0.5), 0.36, z)), 9)
	# Serrure.
	_boite(_unie(Color(0.42, 0.3, 0.12), 0.45, 0.8), Vector3(0.15, 0.17, 0.014), _ici(Vector3(0, H - 0.12, -P * 0.5 - 0.02)))
	_boite(_unie(Color(0.01, 0.01, 0.01), 1.0, 0.0), Vector3(0.018, 0.05, 0.004), _ici(Vector3(0, H - 0.14, -P * 0.5 - 0.028)))


func _tresor() -> void:
	var h := RandomNumberGenerator.new()
	h.seed = 12
	var ors := [_unie(Color(0.83, 0.56, 0.17), 0.32, 0.9), _unie(Color(0.7, 0.44, 0.13), 0.42, 0.9), _unie(Color(0.62, 0.61, 0.58), 0.35, 0.9)]
	_boite(_unie(Color(0.25, 0.15, 0.05), 0.7, 0.5), Vector3(L - 0.09, 0.3, P - 0.09), _ici(Vector3(0, 0.22, 0)))
	for i in 230:
		var x := h.randf_range(-0.49, 0.49)
		var z := h.randf_range(-0.27, 0.27)
		var y := 0.375 + 0.09 * cos(x * 3.0) * cos(z * 5.0) + h.randf_range(-0.012, 0.012)
		_tour(ors[2 if i % 9 == 0 else i % 2], [Vector2(0, 0.004), Vector2(0.021, 0.003), Vector2(0.023, 0), Vector2(0.021, -0.003), Vector2(0, -0.004)].map(func(v: Vector2) -> Vector2: return Vector2(v.x, -v.y)),
			Transform3D(Basis.from_euler(Vector3(h.randf_range(-0.6, 0.6), h.randf() * TAU, h.randf_range(-0.6, 0.6))), Vector3(x, y, z)), 10)


## Repère : la charnière, en haut de la face arrière.
func _couvercle() -> void:
	var clair := _boiserie(Color(1.1, 0.88, 0.65))
	var sombre := _boiserie(Color(0.86, 0.67, 0.48))
	const N := 7
	var point := func(k: float, r: float) -> Vector3:
		var a := lerpf(0.0, PI, k)
		return Vector3(0, sin(a) * r * 0.72, -P * 0.5 + cos(a) * r)
	for i in N:
		var a: Vector3 = point.call(float(i) / N, RAYON - 0.02)
		var b: Vector3 = point.call(float(i + 1) / N, RAYON - 0.02)
		var milieu := (a + b) * 0.5
		var pente := atan2(b.y - a.y, -(b.z - a.z))
		_boite(clair if i % 2 else sombre, Vector3(L, 0.032, a.distance_to(b) - 0.004), _ici(milieu, Vector3(pente, 0, 0)))
		for x in SANGLES + [-L * 0.5 + 0.035, L * 0.5 - 0.035]:
			var dehors := Vector3(0, cos(pente), sin(pente))
			_boite(_fer(), Vector3(0.07, 0.01, a.distance_to(b) + 0.012), _ici(milieu + dehors * 0.021 + Vector3(x, 0, 0), Vector3(pente, 0, 0)))
			_clou(milieu + dehors * 0.026 + Vector3(x, 0, 0), dehors)
		for c in [-1.0, 1.0]:
			# Joues pleines du couvercle.
			_quad(sombre, [Vector3(c * (L * 0.5 - 0.02), 0, -P * 0.5), Vector3(c * (L * 0.5 - 0.02), a.y, a.z), Vector3(c * (L * 0.5 - 0.02), b.y, b.z), Vector3(c * (L * 0.5 - 0.02), 0, -P * 0.5)], Vector3(c, 0, 0))
	_boite(_unie(Color(0.42, 0.3, 0.12), 0.45, 0.8), Vector3(0.07, 0.13, 0.014), _ici(Vector3(0, -0.02, -P - 0.032)))
	_boite(sombre, Vector3(L - 0.05, 0.012, P - 0.06), _ici(Vector3(0, 0.012, -P * 0.5)))
