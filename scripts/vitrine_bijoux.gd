extends "res://scripts/interieur.gd"
## Comptoir de velours couvert de bijoux.

static func construire() -> Node3D:
	return load("res://scripts/vitrine_bijoux.gd").new()._construire_vitrine()


func _construire_vitrine() -> Node3D:
	_preparer("meubles")
	racine.name = "VitrineBijoux"
	_boite(_boise, Vector3(1.7, 0.86, 0.6), _ici(Vector3(0, 0.43, 0)))
	_boite(_clair, Vector3(1.8, 0.06, 0.7), _ici(Vector3(0, 0.88, 0)))
	_boite(_unie(Color(0.2, 0.03, 0.06), 0.95, 0.0), Vector3(1.5, 0.03, 0.5), _ici(Vector3(0, 0.92, 0)))
	var or_ := _unie(Color(1.0, 0.72, 0.28), 0.22, 0.95)
	var pierres := [Color(0.6, 0.03, 0.06), Color(0.03, 0.35, 0.2), Color(0.05, 0.14, 0.55), Color(0.85, 0.83, 0.75)]
	for i in 10:
		var p := Vector3(-0.62 + 0.31 * (i % 5), 0.94, -0.13 + 0.26 * (i / 5))
		if i % 3 == 0:  # Buste et collier.
			_tour(_noir, [Vector2(0.07, 0), Vector2(0.08, 0.08), Vector2(0.035, 0.16), Vector2(0.03, 0.22), Vector2(0, 0.23)], _ici(p), 14)
			for k in 12:
				var a := TAU * k / 12.0
				_tour(or_, [Vector2(0, -0.012), Vector2(0.012, 0), Vector2(0, 0.012)], _ici(p + Vector3(cos(a) * 0.066, 0.115 - sin(a) * 0.03, sin(a) * 0.066)), 7)
		else:  # Bague et sa pierre.
			for k in 14:
				var a := TAU * k / 14.0
				var b := TAU * (k + 1) / 14.0
				_tube(or_, p + Vector3(cos(a) * 0.035, 0.04 + sin(a) * 0.035, 0), p + Vector3(cos(b) * 0.035, 0.04 + sin(b) * 0.035, 0), 0.007, 0.007, 6)
			_tour(_unie(pierres[i % 4], 0.08, 0.1), [Vector2(0, -0.02), Vector2(0.022, 0), Vector2(0.012, 0.014), Vector2(0, 0.014)], _ici(p + Vector3(0, 0.09, 0)), 6)
	_solide(Vector3(1.8, 0.95, 0.7), Vector3(0, 0.47, 0))
	_achever(30.0)
	return racine
