extends "res://scripts/camp_code.gd"
## Ouvrages du Marais des Lanternes, dessinés en code dans le repère de l'île : passerelles sur pieux (planches usées, garde-corps de corde),
## lanternes sur poteau et pendues aux branches de l'Ancien, camp des ossements (squelette d'une bête marine, ponton effondré, poteau aux crânes).

const Arbre := preload("res://scripts/arbre_marais.gd")
const EAU := 0.72
## x, z, sens du bras.
const LANTERNES := [Vector3(25.0, -2.6, 1.0), Vector3(13.6, 17.2, -1.0), Vector3(-26.6, 10.6, 1.0), Vector3(-25.0, -1.5, 1.0), Vector3(1.5, -26.0, 1.0),
	Vector3(23.4, -13.0, -1.0), Vector3(8.4, 33.5, 1.0), Vector3(-15.5, -23.6, 1.0), Vector3(-33.0, 15.2, 1.0)]

## Donnés par ile_thematique.gd.
var passerelles := []
var ancien := Vector3.ZERO
var hauteur_ancien := 23.0
var camp := Vector3.ZERO
var relief: Node3D
var _pendues := []


func _ready() -> void:
	_hasard.seed = 77
	for l: Vector3 in LANTERNES:
		_accrocher([l], relief.altitude(l.x, l.y))
	for p: Array in passerelles:
		_solidifier(p[0], p[1])
	# Les lanternes de l'Ancien, au bout de longues cordes.
	var haut: Array = Arbre.crochets[0]
	for i in 9:
		var h: Vector3 = ancien + (haut[(i * 5) % haut.size()] as Vector3) * hauteur_ancien
		var bas := Vector3(h.x, maxf(relief.altitude(h.x, h.z), EAU) + 3.2 + 0.75 * (i * 4 % 7), h.z)
		if bas.y > h.y - 0.6:
			continue
		_pendues.append([h, bas])
		if i % 2 == 0:
			var n := Node3D.new()
			n.name = "Lanterne"
			n.position = bas
			add_child(n, true)
	var ici := _repere_camp()
	_ou = ici
	for i in 5:
		_bloc(Vector3(0.2 * sin(i * 1.0), 0.3, -2.4 + 1.15 * i), Vector3(0.6, 0.7, 0.9), "Os")
	_bloc(Vector3(0.1, 0.55, -4.2), Vector3(1.3, 1.2, 1.7), "Os")
	_ou = Transform3D.IDENTITY
	for c in get_children():
		if c is StaticBody3D and not c.name.begins_with("Pont"):
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	for p: Array in passerelles:
		_dessiner(_passerelle.bind(p[0], p[1]), 130.0)
	_dessiner(_poteaux, 90.0)
	_dessiner(_suspendre, 110.0)
	_dessiner(_ossements, 110.0, ici)
	_dessiner(_ponton_casse, 90.0, ici)
	_dessiner(_poteau_cranes, 80.0, ici)


func _repere_camp() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-camp.x, -camp.z) + 0.5), camp)


## Le tablier monte un peu au milieu ; `t` de 0 à 1.
func _tablier(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.UP * (0.5 * pow(sin(PI * t), 0.7) + 0.02)


func _solidifier(a: Vector3, b: Vector3) -> void:
	var n := 10
	for i in n:
		var p := _tablier(a, b, float(i) / n)
		var q := _tablier(a, b, float(i + 1) / n)
		var corps := StaticBody3D.new()
		corps.name = "Pont"
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		f.shape.size = Vector3(1.75, 0.16, p.distance_to(q) + 0.12)
		corps.add_child(f)
		corps.transform = Transform3D(Basis.looking_at(q - p), (p + q) / 2.0 - Vector3.UP * 0.08)
		add_child(corps, true)


func _passerelle(a: Vector3, b: Vector3) -> void:
	var long := a.distance_to(b)
	var d := (b - a).normalized()
	var c := d.cross(Vector3.UP).normalized()
	var bois := [_bois(0.62), _bois(0.74), _bois(0.5), _bois(0.68), _bois(0.82)]
	var vert := _pierre("rocher_moussu", Color(0.6, 0.66, 0.45), 0.6)
	var x := 0.0
	# Planches inégales, quelques-unes cassées.
	while x < long:
		var l := _hasard.randf_range(0.17, 0.27)
		var p := _tablier(a, b, minf((x + l / 2.0) / long, 1.0))
		var q := _tablier(a, b, minf((x + l) / long + 0.005, 1.0))
		var pente := asin(clampf((q - p).normalized().y, -0.5, 0.5))
		var tr := Transform3D(Basis(c, Vector3.UP, -d) * Basis.from_euler(Vector3(pente, _hasard.randfn(0, 0.02), _hasard.randfn(0, 0.012))), p - Vector3.UP * 0.03)
		var large := 1.72 + _hasard.randf_range(-0.09, 0.12)
		if _hasard.randf() < 0.07:
			large *= 0.7
			tr.origin += c * 0.26 * (1.0 if _hasard.randf() < 0.5 else -1.0)
		_a._boite(bois[_hasard.randi() % 5], Vector3(large, 0.05, l), tr)
		x += l + _hasard.randf_range(0.012, 0.035)
	# Longerons, pieux moussus, corde molle.
	var n := maxi(int(long / 2.1), 2)
	var sommets := {-1: [], 1: []}
	for i in n + 1:
		var t := clampf(float(i) / n, 0.02, 0.98)
		var p := _tablier(a, b, t)
		for s: int in [-1, 1]:
			if i < n:
				var q := _tablier(a, b, clampf(float(i + 1) / n, 0.02, 0.98))
				_a._poutre(bois[2], p + c * s * 0.66 - Vector3.UP * 0.13, q + c * s * 0.66 - Vector3.UP * 0.13, 0.11, 0.15)
			var o := p + c * s * (0.92 + _hasard.randf_range(0.0, 0.05))
			var fond := minf(relief.altitude(o.x, o.z), o.y - 0.2) - 0.5
			var haut := o.y + _hasard.randf_range(0.85, 1.12)
			var penche := Vector3(_hasard.randfn(0, 0.05), 0, _hasard.randfn(0, 0.05))
			var pied := Vector3(o.x, fond, o.z)
			var tete := Vector3(o.x, haut, o.z) + penche
			_a._tube(bois[i % 5], pied, tete, 0.095, 0.078, 9)
			_a._tube(bois[4], tete, tete + Vector3.UP * 0.012, 0.078, 0.0, 9)
			_a._tour(vert, [Vector2(0.115, -0.4), Vector2(0.135, 0.0), Vector2(0.12, 0.16), Vector2(0.09, 0.3)], Transform3D(Basis.IDENTITY, Vector3(o.x, EAU - 0.02, o.z)), 9)
			_enrouler(tete - Vector3.UP * 0.13, 0.082, 3)
			(sommets[s] as Array).append(tete - Vector3.UP * 0.12)
		_a._poutre(bois[(i + 1) % 5], p - c * 1.02 - Vector3.UP * 0.27, p + c * 1.02 - Vector3.UP * 0.27, 0.13, 0.13)
	for s: int in sommets:
		for i in n:
			# Un pan de corde manque par endroits.
			if (i * 7 + s + n) % 5 != 0:
				_a._cordage(sommets[s][i], sommets[s][i + 1], 0.02, 0.18)
	# Une lanterne au milieu.
	var m: Vector3 = sommets[1][n / 2]
	_a._tube(bois[0], m - Vector3.UP * 0.2, m + Vector3.UP * 1.5, 0.06, 0.05, 8)
	_a._tube(bois[0], m + Vector3.UP * 1.42, m + Vector3.UP * 1.55 - c * 0.55, 0.035, 0.03, 7)
	_lanterne(m + Vector3.UP * 1.45 - c * 0.5, 1.2)


## Lanterne pendue par son anneau en `p`, et sa flamme.
func _lanterne(p: Vector3, k: float) -> void:
	_poser("wooden_lantern_01", 0, p - Vector3.UP * 0.55 * k, _hasard.randf() * 360.0, k)
	_a._tour(Atelier._unie(Color(1.0, 0.62, 0.22), 1.0, 0.0, 2.6), [Vector2(0, 0), Vector2(0.022, 0.024), Vector2(0.016, 0.06), Vector2(0, 0.11)], Transform3D(Basis.IDENTITY, p - Vector3.UP * 0.45 * k), 7)


func _poteaux() -> void:
	for l: Vector3 in LANTERNES:
		_poteau(l, relief.altitude(l.x, l.y))


func _suspendre() -> void:
	for p: Array in _pendues:
		_a._tube(_a._corde, p[0], p[1], 0.014, 0.014, 5)
		_lanterne(p[1], 1.7)


## Matière d'os : crème sale, verdie en bas.
func _os() -> ShaderMaterial:
	return _pierre("enduit", Color(1.0, 0.92, 0.74), 0.8, 0.0, 0.2)


func _courbe(m: Material, pts: Array, ra: float, rb: float, cotes := 8) -> void:
	var n := pts.size() - 1
	for i in n:
		_a._tube(m, pts[i], pts[i + 1], lerpf(ra, rb, float(i) / n), lerpf(ra, rb, float(i + 1) / n), cotes)


## Squelette d'une grande bête marine échouée : vertèbres, côtes dressées, crâne à long museau.
func _ossements() -> void:
	var os := _os()
	for i in 14:
		var z := -3.0 + 0.44 * i
		var k := 1.0 - 0.05 * i
		var x := 0.2 * sin((z + 2.4) * 0.87)
		var p := Vector3(x, 0.32 * k + 0.02, z)
		_a._tour(os, [Vector2(0, -0.17), Vector2(0.17, -0.16), Vector2(0.12, 0.0), Vector2(0.17, 0.16), Vector2(0, 0.17)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + _hasard.randfn(0, 0.06)).scaled(Vector3.ONE * k), p), 11)
		_courbe(os, [p, p + Vector3(_hasard.randfn(0, 0.03), 0.3 * k, 0.06), p + Vector3(0, 0.5 * k, 0.16)], 0.06 * k, 0.02, 6)
		if i < 9:
			for s: float in [-1.0, 1.0]:
				var h := 1.75 * sin(PI * (0.2 + 0.075 * i)) * _hasard.randf_range(0.9, 1.05)
				# Une côte sur cinq s'est brisée.
				var fin := 4 if (i * 2 + int(s)) % 5 == 0 else 9
				var pts := []
				for j in fin:
					var t := j / 8.0
					pts.append(p + Vector3(s * (1.15 * sin(t * 2.3) * h * 0.62 + 0.08), h * (0.05 + 1.1 * sin(t * 1.75) - 0.12 * t), 0.12 * t * i * 0.3 - 0.1 * t))
				_courbe(os, pts, 0.062, 0.03 if fin == 9 else 0.05, 7)
	# Crâne : boîte, orbites, museau et dents.
	var c := Transform3D(Basis.from_euler(Vector3(0.1, 0.12, 0.08)), Vector3(0.1, 0.55, -3.75))
	var nu := 22
	var nv := 16
	var f := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var large := lerpf(0.0, 1.0, sqrt(sin(PI * minf(v * 1.6, 0.5)))) * lerpf(1.0, 0.24, smoothstep(0.3, 0.95, v)) * (1.0 if v < 0.98 else 0.4)
		var q := Vector3(cos(a) * 0.5 * large, sin(a) * 0.42 * large * (1.0 if sin(a) > 0.0 else 0.55), 0.25 - 1.75 * v)
		# Orbites creusées.
		for s: float in [-1.0, 1.0]:
			var e := q.distance_to(Vector3(s * 0.4, 0.2, -0.32))
			q -= Vector3(s * 0.22, 0.12, 0.0) * smoothstep(0.26, 0.06, e)
		return q
	for i in nu:
		for j in nv:
			var p := []
			for q: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				p.append(c * (f.call(fmod(q.x, nu) / nu, q.y / nv) as Vector3))
			_a._quad(os, p, (p[0] + p[2]) / 2.0 - c * Vector3(0, 0, -0.6), [], [], true)
	var noir := Atelier._unie(Color(0.02, 0.018, 0.014), 1.0, 0.0)
	for s: float in [-1.0, 1.0]:
		_a._tour(noir, [Vector2(0.14, 0), Vector2(0, 0.03)], c * Transform3D(Basis(Vector3.BACK, -s * 1.1), Vector3(s * 0.34, 0.2, -0.32)), 12)
		var machoire := []
		for j in 7:
			machoire.append(c * Vector3(s * lerpf(0.42, 0.08, j / 6.0), -0.36 - 0.06 * sin(j * 0.5), 0.1 - 1.55 * j / 6.0))
		_courbe(os, machoire, 0.075, 0.045, 7)
		for j in 9:
			var x := s * lerpf(0.27, 0.1, j / 8.0)
			_a._tube(os, c * Vector3(x, -0.12, -0.75 - 0.085 * j), c * Vector3(x * 1.05, -0.3, -0.78 - 0.085 * j), 0.026, 0.003, 6)
	# Os épars.
	for i in 9:
		var a := _hasard.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * _hasard.randf_range(2.6, 4.6) + Vector3(0, 0.05, 0)
		var d := Vector3(_hasard.randfn(0, 1), 0.05, _hasard.randfn(0, 1)).normalized() * _hasard.randf_range(0.2, 0.42)
		_courbe(os, [p - d * 1.1, p - d, p - d * 0.8, p + d * 0.8, p + d, p + d * 1.1], 0.06, 0.055, 7)


## Reste d'un ponton : pieux de travers, tablier effondré.
func _ponton_casse() -> void:
	var bois := [_bois(0.5), _bois(0.62), _bois(0.42)]
	for i in 5:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(-4.2 + s * 0.8, -0.6, -4.6 + 1.5 * i)
			var h := _hasard.randf_range(0.8, 2.1)
			_a._tube(bois[i % 3], p, p + Vector3(_hasard.randfn(0, 0.12), h, _hasard.randfn(0, 0.12)), 0.11, 0.09, 9)
	for i in 17:
		var t := Transform3D(Basis.from_euler(Vector3(_hasard.randfn(0, 0.07), _hasard.randfn(0, 0.16), 0.16 + _hasard.randfn(0, 0.1))), Vector3(-4.2 + _hasard.randfn(0, 0.12), 0.32 + 0.22 * sin(i * 0.5), -4.6 + 0.37 * i))
		if i % 6 != 4:
			_a._boite(bois[i % 3], Vector3(_hasard.randf_range(1.1, 1.8), 0.05, 0.22), t)


## Avertissement des contrebandiers : poteau, traverse, crânes et chiffons.
func _poteau_cranes() -> void:
	var os := _os()
	var p := Vector3(3.4, 0, 2.6)
	_a._tube(_bois(0.55), p - Vector3.UP * 0.4, p + Vector3(0.12, 2.7, 0.05), 0.085, 0.06, 9)
	_a._tube(_bois(0.6), p + Vector3(-0.75, 2.05, 0.05), p + Vector3(0.85, 2.2, 0.07), 0.045, 0.04, 8)
	_enrouler(p + Vector3(0.09, 2.13, 0.05), 0.08, 4)
	var noir := Atelier._unie(Color(0.02, 0.018, 0.014), 1.0, 0.0)
	for k in 4:
		var o: Vector3 = [p + Vector3(0.12, 2.72, 0.05), p + Vector3(-0.68, 1.6, 0.05), p + Vector3(0.74, 1.62, 0.07), p + Vector3(0.5, 0.1, 0.4)][k]
		if k in [1, 2]:
			_a._cordage(o + Vector3.UP * 0.5, o + Vector3.UP * 0.1, 0.008)
		var t := Transform3D(Basis(Vector3.UP, 0.4 - 0.3 * k), o)
		_a._tour(os, [Vector2(0.03, -0.12), Vector2(0.066, -0.1), Vector2(0.075, -0.02), Vector2(0.1, 0.04), Vector2(0.105, 0.1), Vector2(0.075, 0.165), Vector2(0, 0.19)], t, 14)
		for s: float in [-1.0, 1.0]:
			_a._tour(noir, [Vector2(0.026, 0), Vector2(0, 0.008)], t * Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.1), Vector3(s * 0.038, 0.035, 0.09)), 9)
		_a._tour(noir, [Vector2(0.012, 0), Vector2(0, 0.006)], t * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.012, 0.087)), 5)
