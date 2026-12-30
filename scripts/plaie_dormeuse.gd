extends "res://scripts/decor_code.gd"
## La carrière de Maître Rabot, taillée dans le flanc de la Vieille Dormeuse : échafaudage contre la paroi vive, plaques d'écaille sciées et
## empilées, scies de long, potence, établi à peignes. Repère de la tortue (carapace.gd). Le milieu reste libre : c'est l'arène.

const Ecailles := preload("res://scripts/ecailles.gd")
const Carapace := preload("res://scripts/carapace.gd")
## Travées de l'échafaudage : angle autour de la plaie (degrés, 90 = vers le milieu de l'île).
const TRAVEES := [62.0, 84.0, 106.0, 128.0]
const RECUL := 8.7
## Piles de plaques : x, z, nombre, tour.
const PILES := [[-14.6, -36.6, 9, 20.0], [-13.0, -39.2, 6, -35.0], [4.6, -37.6, 8, 60.0], [3.3, -40.0, 5, 10.0]]
const LANTERNES := [Vector3(-14.4, -31.0, 1.0), Vector3(4.2, -31.6, -1.0)]
const ETABLI := Vector3(5.0, 0, -34.2)
const POTENCE := Vector3(-13.6, 0, -27.0)


func _ready() -> void:
	_hasard.seed = 666
	for i in 2:
		await get_tree().process_frame
		await get_tree().physics_frame
	for l: Vector3 in LANTERNES:
		_accrocher([l], _haut(l.x, l.y))
	for a: float in TRAVEES:
		var p := _travee(a)
		_bloc(p + Vector3.UP * 1.3, Vector3(3.2, 2.7, 1.1), "Bois", -(a - 90.0))
	for p: Array in PILES:
		_bloc(_ici(p[0], p[1]) + Vector3.UP * 0.07 * p[2], Vector3(1.5, 0.15 * p[2], 1.5), "Pierre", p[3])
	_bloc(_ici(ETABLI.x, ETABLI.z) + Vector3.UP * 0.45, Vector3(1.0, 0.9, 2.2), "Bois", 15.0)
	_bloc(_ici(POTENCE.x, POTENCE.z) + Vector3.UP * 1.6, Vector3(0.4, 3.2, 0.4), "Bois")
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	_dessiner(_echafaudage, 170.0)
	_dessiner(_piles, 170.0)
	_dessiner(_atelier_peignes, 80.0, Transform3D(Basis(Vector3.UP, deg_to_rad(15.0)), _ici(ETABLI.x, ETABLI.z)))
	_dessiner(_potence, 170.0, Transform3D(Basis(Vector3.UP, deg_to_rad(-25.0)), _ici(POTENCE.x, POTENCE.z)))
	for l: Vector3 in LANTERNES:
		_dessiner(_poteau.bind(l, _haut(l.x, l.y)), 90.0)


func _haut(x: float, z: float) -> float:
	var p := Carapace.ici(Vector2(x, z))
	return get_parent().get_node("Plage").altitude(p.x, p.y)


func _ici(x: float, z: float) -> Vector3:
	return Vector3(x, _haut(x, z), z)


func _travee(a: float) -> Vector3:
	var d := deg_to_rad(a)
	return _ici(Carapace.PLAIE.x + cos(d) * RECUL, Carapace.PLAIE.y + sin(d) * RECUL)


func _plaque(t: Transform3D) -> void:
	_a._st(Ecailles.matiere(true)).append_from(Ecailles.forme(_hasard.randi()), 0, t)


func _echafaudage() -> void:
	var bois := _bois(0.72)
	var planche := _bois(0.9)
	var fer := Atelier._unie(Color(0.3, 0.29, 0.28), 0.35, 0.85)
	for k in TRAVEES.size():
		var a := deg_to_rad(TRAVEES[k])
		var dehors := Vector3(cos(a), 0, sin(a))
		var cote := Vector3(-dehors.z, 0, dehors.x)
		var p := _travee(TRAVEES[k])
		for s: float in [-1.0, 1.0]:
			for f: float in [-0.5, 0.5]:
				var pied := p + cote * s * 1.55 + dehors * f - Vector3.UP * 0.4
				_a._tube(bois, pied, pied + Vector3.UP * (5.3 + _hasard.randf() * 0.5), 0.075, 0.055, 8)
			for y: float in [2.5, 4.5]:
				_a._tube(bois, p + cote * s * 1.55 - dehors * 0.75 + Vector3.UP * y, p + cote * s * 1.55 + dehors * 1.2 + Vector3.UP * y, 0.055, 0.05, 7)
				_enrouler(p + cote * s * 1.55 - dehors * 0.5 + Vector3.UP * (y - 0.08), 0.08, 4)
		_a._tube(bois, p - cote * 1.55 - dehors * 0.55 + Vector3.UP * 0.3, p + cote * 1.55 - dehors * 0.55 + Vector3.UP * 2.4, 0.045, 0.04, 7)
		for y: float in [2.58, 4.58]:
			for i in 4:
				var q := p + dehors * (-0.5 + 0.33 * i) + Vector3.UP * (y + 0.02 * (i % 2))
				_a._boite(planche, Vector3(3.5 + _hasard.randf() * 0.4, 0.05, 0.27), Transform3D(Basis(Vector3.UP, -a + PI / 2.0 + _hasard.randfn(0, 0.02)), q + cote * _hasard.randfn(0, 0.1)))
		# Coins de fer et plaque à demi détachée de la paroi.
		var t := p + dehors * 0.62 + Vector3.UP * (3.4 if k % 2 else 5.4)
		_plaque(Ecailles.accrochee(t, Vector3.DOWN - dehors * 0.28, -dehors, 1.7, 1.45))
		for i in 3:
			_a._tube(fer, t + cote * (i - 1) * 0.4 - dehors * 0.25, t + cote * (i - 1) * 0.4 + dehors * 0.1 + Vector3.DOWN * 0.1, 0.035, 0.012, 6)
	# Échelle, à gauche.
	var bas := _travee(52.0) + Vector3(cos(deg_to_rad(52.0)), 0, sin(deg_to_rad(52.0))) * -0.9
	var haut := _travee(60.0) + Vector3.UP * 2.8
	var travers := (haut - bas).cross(Vector3.UP).normalized() * 0.24
	for s: float in [-1.0, 1.0]:
		_a._tube(bois, bas + travers * s, haut + travers * s, 0.035, 0.03, 7)
	for i in 8:
		var m := bas.lerp(haut, (i + 0.6) / 8.6)
		_a._tube(bois, m - travers, m + travers, 0.022, 0.022, 6)


func _piles() -> void:
	var tasseau := _bois(0.6)
	for p: Array in PILES:
		var o := _ici(p[0], p[1])
		var tour := Basis(Vector3.UP, deg_to_rad(p[3]))
		for s: float in [-1.0, 1.0]:
			_a._boite(tasseau, Vector3(0.14, 0.14, 1.7), Transform3D(tour, o + tour * Vector3(s * 0.45, 0.05, 0)))
		for i in int(p[2]):
			var b := tour * Basis(Vector3.UP, _hasard.randfn(0, 0.12) + (PI if i % 2 else 0.0)) * Basis(Vector3.RIGHT, -PI / 2.0)
			var taille := _hasard.randf_range(1.35, 1.6)
			var q := o + Vector3.UP * (0.14 + 0.14 * i)
			_plaque(Transform3D(b.scaled_local(Vector3(taille, taille, 0.7)), q - b.y * taille * 0.5))
	# Quelques plaques dressées contre les piles, éclats au sol.
	for i in 26:
		var a := deg_to_rad(_hasard.randf_range(-40.0, 220.0))
		var r := _hasard.randf_range(6.6, 8.6)
		var o := _ici(Carapace.PLAIE.x + cos(a) * r, Carapace.PLAIE.y + sin(a) * r)
		var t := _hasard.randf_range(0.12, 0.42)
		_plaque(Transform3D((Basis(Vector3.UP, _hasard.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0 + _hasard.randfn(0, 0.12))).scaled_local(Vector3(t, t, t * 0.6)), o + Vector3.UP * 0.03))


## L'établi : peignes, scie, et la caisse prête à partir.
func _atelier_peignes() -> void:
	var bois := _bois(0.66)
	var fer := Atelier._unie(Color(0.42, 0.41, 0.4), 0.3, 0.9)
	_a._boite(bois, Vector3(0.95, 0.09, 2.2), _a._ici(Vector3(0, 0.86, 0)))
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.9, 0.9]:
			_a._boite(bois, Vector3(0.12, 0.95, 0.12), _a._ici(Vector3(x, 0.38, z)))
	for i in 5:
		var o := Vector3(-0.2 + 0.1 * (i % 3), 0.915, -0.75 + 0.3 * i)
		var tour := Basis(Vector3.UP, _hasard.randf() * TAU)
		_a._boite(Ecailles.matiere(true), Vector3(0.2, 0.012, 0.045), Transform3D(tour, o))
		for d in 11:
			_a._boite(Ecailles.matiere(true), Vector3(0.008, 0.01, 0.075), Transform3D(tour, o + tour * Vector3(-0.09 + 0.018 * d, 0, 0.055)))
	# Grande scie de long, posée en travers.
	var s := Transform3D(Basis(Vector3.UP, 1.35) * Basis(Vector3.RIGHT, 0.06), Vector3(0.2, 0.95, 0.35))
	_a._boite(fer, Vector3(1.5, 0.006, 0.16), s)
	for i in 36:
		var x := -0.74 + i * 0.042
		_a._quad(fer, [s * Vector3(x, 0, 0.08), s * Vector3(x + 0.021, 0, 0.115), s * Vector3(x + 0.042, 0, 0.08), s * Vector3(x + 0.021, 0, 0.079)], Vector3.UP)
	for c: float in [-1.0, 1.0]:
		_a._tube(bois, s * Vector3(c * 0.78, 0, -0.16), s * Vector3(c * 0.78, 0, 0.16), 0.024, 0.024, 7)
	_poser("wooden_crate_02", 0, Vector3(-1.1, 0, 0.6), 30.0, 0.8)


## La potence : elle descend les plaques de la paroi vers la grève.
func _potence() -> void:
	var bois := _bois(0.7)
	var fer := Atelier._unie(Color(0.2, 0.18, 0.17), 0.5, 0.7)
	_a._poutre(bois, Vector3(0, -0.4, 0), Vector3(0, 4.6, 0), 0.24, 0.24)
	_a._poutre(bois, Vector3(0, 4.4, -0.5), Vector3(0, 4.7, 2.9), 0.2, 0.22)
	_a._poutre(bois, Vector3(0, 3.0, 0), Vector3(0, 4.5, 1.5), 0.13, 0.14)
	for a in 3:
		var d := Vector3(cos(a * 2.1 + 0.4), 0, sin(a * 2.1 + 0.4))
		_a._poutre(bois, d * 0.95 - Vector3.UP * 0.1, Vector3(0, 1.4, 0), 0.12, 0.12)
	_a._tour(fer, [Vector2(0, -0.05), Vector2(0.14, -0.05), Vector2(0.11, 0), Vector2(0.14, 0.05), Vector2(0, 0.05)], _a._ici(Vector3(0, 4.5, 2.75), Vector3(0, 0, PI / 2.0)), 14)
	_a._cordage(Vector3(0, 4.4, 2.86), Vector3(0, 2.85, 2.86), 0.02)
	_a._cordage(Vector3(0, 4.55, 2.6), Vector3(0, 1.0, 0.16), 0.02, 0.1)
	_enrouler(Vector3(0, 0.95, 0), 0.15, 7)
	var t := Ecailles.accrochee(Vector3(0, 2.7, 2.86), Vector3(0.06, -1, 0.05), Vector3(0.5, 0, 1), 1.8, 1.5)
	_plaque(t)
	for s: float in [-0.55, 0.55]:
		_a._cordage(Vector3(0, 2.86, 2.86), t * Vector3(s * 0.75, 0.12, 0.08), 0.014)
