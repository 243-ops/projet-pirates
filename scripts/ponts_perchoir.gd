extends "res://scripts/decor_code.gd"
## Ponts de corde du Haut-Perchoir (table `PONTS` de pitons.gd) : planches inégales, quatre câbles, suspentes, mâts d'attache, manches à air.

const Pitons := preload("res://scripts/pitons.gd")
const CREUX := 0.75
const LARGE := 0.72


func _ready() -> void:
	_hasard.seed = 912
	var bouts := []
	for p: Array in Pitons.PONTS:
		var a: Array = Pitons.PITONS[p[0]]
		var b: Array = Pitons.PITONS[p[1]]
		var cap := Vector2(b[0] - a[0], b[1] - a[1]).angle()
		bouts.append([Pitons.lisiere(p[0], cap, 0.9), Pitons.lisiere(p[1], cap + PI, 0.9)])
	for b: Array in bouts:
		_solidifier(b[0], b[1])
	await get_tree().process_frame
	for b: Array in bouts:
		_dessiner(_pont.bind(b[0], b[1]), 190.0)


func _tablier(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.UP * (0.07 - CREUX * 4.0 * t * (1.0 - t))


func _solidifier(a: Vector3, b: Vector3) -> void:
	var n := 12
	for i in n:
		var p := _tablier(a, b, float(i) / n)
		var q := _tablier(a, b, float(i + 1) / n)
		var corps := StaticBody3D.new()
		corps.name = "Pont"
		for k in 3:
			var f := CollisionShape3D.new()
			f.shape = BoxShape3D.new()
			f.shape.size = Vector3(1.6, 0.14, p.distance_to(q) + 0.1) if k == 0 else Vector3(0.08, 0.95, p.distance_to(q) + 0.05)
			f.position = Vector3(0, -0.07, 0) if k == 0 else Vector3((k * 2 - 3) * 0.8, 0.45, 0)
			corps.add_child(f)
		corps.transform = Transform3D(Basis.looking_at(q - p), (p + q) / 2.0)
		add_child(corps, true)


func _pont(a: Vector3, b: Vector3) -> void:
	var long := a.distance_to(b)
	var c := (b - a).cross(Vector3.UP).normalized()
	var bois := [_bois(0.6), _bois(0.75), _bois(0.5), _bois(0.88), _bois(0.68)]
	var x := 0.05
	while x < long - 0.1:
		var l := _hasard.randf_range(0.15, 0.24)
		var p := _tablier(a, b, (x + l / 2.0) / long)
		var q := _tablier(a, b, (x + l) / long + 0.004)
		var tr := Transform3D(Basis.looking_at(q - p) * Basis.from_euler(Vector3(_hasard.randfn(0, 0.02), _hasard.randfn(0, 0.03), _hasard.randfn(0, 0.02))), p - Vector3.UP * 0.025)
		_a._boite(bois[_hasard.randi() % 5], Vector3(1.42 + _hasard.randf_range(-0.1, 0.12), 0.045, l), tr)
		x += l + _hasard.randf_range(0.02, 0.06)
	var n := maxi(int(long / 1.05), 6)
	for s: float in [-1.0, 1.0]:
		var bas := []
		var haut := []
		for i in n + 1:
			var t := float(i) / n
			var p := _tablier(a, b, t) + c * s * LARGE
			bas.append(p - Vector3.UP * 0.06)
			haut.append(p + c * s * 0.1 + Vector3.UP * (0.98 + 0.25 * pow(absf(2.0 * t - 1.0), 3.0)))
		for i in n:
			_a._tube(_a._corde, bas[i], bas[i + 1], 0.03, 0.03, 6)
			_a._tube(_a._corde, haut[i], haut[i + 1], 0.024, 0.024, 6)
			_a._tube(_a._corde, bas[i], (bas[i] as Vector3).lerp(haut[i], 0.5).lerp((bas[i + 1] as Vector3).lerp(haut[i + 1], 0.5), 0.5), 0.009, 0.009, 4)
			_a._tube(_a._corde, (bas[i] as Vector3).lerp(haut[i], 0.5).lerp((bas[i + 1] as Vector3).lerp(haut[i + 1], 0.5), 0.5), haut[i + 1], 0.009, 0.009, 4)
			if i > 0:
				_a._tube(_a._corde, bas[i], haut[i], 0.012, 0.012, 5)
		# Mâts d'attache, haubans et piquets.
		for bout in 2:
			var p: Vector3 = [bas[0], bas[n]][bout]
			var dehors := (a - b if bout == 0 else b - a)
			dehors.y = 0.0
			dehors = dehors.normalized()
			var pied := p + dehors * 0.12 + c * s * 0.12
			var tete := pied + Vector3.UP * 1.75 + dehors * 0.14
			_a._tube(bois[2], pied - Vector3.UP * 0.6, tete, 0.1, 0.075, 9)
			_a._tube(bois[3], tete, tete + Vector3.UP * 0.015, 0.075, 0.0, 9)
			_enrouler([haut[0], haut[n]][bout] + dehors * 0.14, 0.092, 5)
			_enrouler(pied + Vector3.UP * 0.12, 0.105, 4)
			var piquet := p + dehors * 1.55 + c * s * 0.45
			_a._cordage(tete - Vector3.UP * 0.2, piquet + Vector3.UP * 0.1, 0.02, 0.02)
			_a._tube(bois[0], piquet - Vector3.UP * 0.35 - dehors * 0.05, piquet + Vector3.UP * 0.24 + dehors * 0.08, 0.045, 0.035, 7)
