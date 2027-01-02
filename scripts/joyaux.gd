extends RefCounted
## Les couronnes des royaumes, dessinées en code. Origine au centre du cercle, +Z vers le visage, taille réelle (en mètres).
## dessiner(sorte) → [[maillage, matière], …] : portées sur la tête (habillage.gd) ou posées sur un coussin (salle_trone.gd).
## Sortes : « valcendre » et « valcendre_moitie » (le cercle de flammes refondu à chaque règne), « orvelane » (entière), « partagee » (le demi-cercle de gauche, l'autre est sur la tête de Maëlle).

const P := preload("res://scripts/parures.gd")
const RAYON := 0.112


static func dessiner(sorte: String) -> Array:
	if sorte.begins_with("valcendre"):
		return _valcendre(not sorte.ends_with("moitie"))
	var or_ := P.matiere(Color(0.95, 0.62, 0.22), 0.95, 0.28, 0.0, 0.35, 14.0)
	var nuit := P.matiere(Color(0.035, 0.07, 0.19), 0.0, 0.9, 0.0, 1.2, 30.0)
	var ambre := P.matiere(Color(0.95, 0.42, 0.04), 0.1, 0.08, 0.35, 0.0)
	var saphir := P.matiere(Color(0.03, 0.1, 0.5), 0.15, 0.06, 0.2, 0.0)
	var entiere := sorte != "partagee"
	var depart := 0.0 if entiere else PI
	var arc := TAU if entiere else PI
	var cercle := P._debut()
	# Le bandeau : deux joncs et une lame bombée.
	for anneau: Array in [[-0.018, 0.0042], [0.018, 0.0034]]:
		var pts := []
		for i in 49:
			pts.append(_sur(depart + arc * i / 48.0, anneau[0], 0.001))
		P.tige(cercle, pts, anneau[1], anneau[1], 8)
	var n := 64
	for i in n:
		var a := depart + arc * i / n
		var b := depart + arc * (i + 1) / n
		for face in [1.0, -1.0]:
			var q := [_sur(a, -0.018, 0.0012 * face), _sur(b, -0.018, 0.0012 * face), _sur(b, 0.018, 0.0012 * face), _sur(a, 0.018, 0.0012 * face)]
			_face(cercle, q, face < 0.0, Vector2(float(i) / n * 6.0, 0))
	# Huit fleurons : une aile d'abeille de chaque côté d'une pointe.
	var gemmes := [P._debut(), P._debut()]
	var fleurons := 8 if entiere else 4
	for k in fleurons:
		var a := depart + arc * (k + (0.0 if entiere else 0.5)) / fleurons
		var grand := k % 2 == 0
		var h := 0.062 if grand else 0.04
		var pied := _sur(a, 0.018, 0.0)
		var dehors := Vector3(sin(a), 0, cos(a))
		var cote := Vector3(cos(a), 0, -sin(a))
		P.tige(cercle, [pied, pied + Vector3.UP * h * 0.5 + dehors * 0.003, pied + Vector3.UP * h + dehors * 0.009], 0.0042, 0.0012, 8)
		for s in [-1.0, 1.0]:
			P.tige(cercle, [pied, pied + Vector3.UP * h * 0.3 + cote * s * 0.016, pied + Vector3.UP * h * 0.62 + cote * s * 0.02 + dehors * 0.004, pied + Vector3.UP * h * 0.55 + cote * s * 0.007 + dehors * 0.004], 0.003, 0.0014, 6)
		_perle(cercle, pied + Vector3.UP * (h + 0.004) + dehors * 0.01, 0.0052 if grand else 0.0038, Vector3.ONE)
		_perle(gemmes[k % 2], _sur(a, 0.0, 0.003), 0.0105 if grand else 0.0075, Vector3(1, 1.15, 1))
		if entiere or k < fleurons - 1:
			_perle(gemmes[1 - k % 2], _sur(a + arc / fleurons * 0.5, 0.0, 0.002), 0.005, Vector3.ONE)
	var pieces := [[P._fin(cercle), or_], [P._fin(gemmes[0]), ambre], [P._fin(gemmes[1]), saphir]]
	if entiere:
		# Le bonnet de velours bleu nuit, froncé vers le haut.
		var fronce := func(a: float, u: float) -> Array: return [0.0035 * sin(a * 16.0) * u * (1.0 - u) * 4.0, 0.003 * sin(a * 8.0) * u]
		var bonnet: ArrayMesh = P.tour(P.lisse([[RAYON - 0.004, -0.012], [RAYON + 0.002, 0.014], [RAYON - 0.008, 0.038], [0.07, 0.056], [0.03, 0.062], [0.001, 0.06]]), 64, fronce)
		pieces.append([bonnet, nuit])
	return pieces


## Valcendre : un cercle d'or martelé doublé d'acier noirci, dix flammes torses qui montent vers le front, des braises serties.
static func _valcendre(entiere: bool) -> Array:
	var or_ := P.matiere(Color(0.93, 0.5, 0.2), 0.95, 0.34, 0.0, 1.1, 26.0)
	var acier := P.matiere(Color(0.06, 0.055, 0.06), 0.85, 0.45, 0.0, 1.2, 20.0)
	var braise := P.matiere(Color(1.0, 0.24, 0.03), 0.0, 0.12, 1.6, 0.0)
	var depart := 0.0 if entiere else PI
	var arc := TAU if entiere else PI
	var cercle := P._debut()
	var fer := P._debut()
	var feux := P._debut()
	# Le bandeau martelé : chaque coup laisse une facette.
	var n := 72
	for i in n:
		var a := depart + arc * i / n
		var b := depart + arc * (i + 1) / n
		for j in 4:
			var y0 := -0.02 + 0.01 * j
			var creux := func(u: int, v: int) -> float: return 0.0012 + 0.0014 * absf(sin(u * 2.3 + v * 4.1))
			for face in [1.0, -1.0]:
				var q := [_sur(a, y0, creux.call(i % n, j) * face), _sur(b, y0, creux.call((i + 1) % n, j) * face), _sur(b, y0 + 0.01, creux.call((i + 1) % n, j + 1) * face), _sur(a, y0 + 0.01, creux.call(i % n, j + 1) * face)]
				_face(cercle, q, face < 0.0, Vector2(float(i) / n * 8.0, j * 0.25))
	for y in [-0.021, 0.021]:
		var pts := []
		for i in 49:
			pts.append(_sur(depart + arc * i / 48.0, y, 0.002))
		P.tige(fer, pts, 0.0042, 0.0042, 8)
	# Les flammes : hautes devant, basses derrière, toutes penchées du même côté, comme sous un soufflet.
	var flammes := 12 if entiere else 6
	for k in flammes:
		var a := depart + arc * (k + (0.0 if entiere else 0.5)) / flammes
		var devant := 0.5 + 0.5 * cos(a)
		var h := lerpf(0.034, 0.088, devant) * (1.0 if k % 2 == 0 else 0.7)
		var dehors := Vector3(sin(a), 0, cos(a))
		var cote := Vector3(cos(a), 0, -sin(a))
		var pied := _sur(a, 0.02, 0.0)
		for s: Array in [[-1.0, 0.016, 1.0], [1.0, 0.014, 0.72], [0.0, 0.0, 0.5]]:
			var d: float = s[0] * s[1]
			var z: float = s[2] * h
			P.tige(cercle, [pied + cote * d, pied + cote * (d * 1.25) + Vector3.UP * z * 0.35 + dehors * 0.003, pied + cote * (d * 0.35 + 0.006) + Vector3.UP * z * 0.72 + dehors * 0.007, pied + cote * 0.011 + Vector3.UP * z + dehors * 0.006], 0.0052, 0.0009, 8)
		_perle(feux, pied + Vector3.UP * h * 0.3 + dehors * 0.006, 0.0062 if k % 2 == 0 else 0.0045, Vector3(0.9, 1.5, 0.8))
		if k % 2 == 0:
			_perle(feux, _sur(a, 0.0, 0.004), 0.0078, Vector3(1.25, 0.9, 0.8))
	return [[P._fin(cercle), or_], [P._fin(fer), acier], [P._fin(feux), braise]]


## Un point du cercle (un peu plus long que large, comme un crâne).
static func _sur(a: float, y: float, dehors: float) -> Vector3:
	return Vector3(sin(a) * (RAYON + dehors), y, cos(a) * (RAYON + dehors) * 1.08)


static func _perle(st: SurfaceTool, p: Vector3, r: float, forme: Vector3) -> void:
	for i in 6:
		for j in 10:
			var q := []
			for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var u: float = PI * c[0] / 6.0
				var v: float = TAU * c[1] / 10.0
				q.append(p + Vector3(sin(u) * sin(v), cos(u), sin(u) * cos(v)) * forme * r)
			_face(st, q, false, Vector2(j, i))


## Quatre coins, avec leurs indices (comme parures.gd `tige` : les deux se mêlent dans le même maillage).
static func _face(st: SurfaceTool, q: Array, endroit: bool, uv: Vector2) -> void:
	var debut: int = st.get_meta("n", 0)
	for k in 4:
		st.set_uv(uv + Vector2(k % 2, k / 2) * 0.1)
		st.add_vertex(q[k])
	for k: int in ([0, 1, 2, 0, 2, 3] if endroit else [0, 2, 1, 0, 3, 2]):
		st.add_index(debut + k)
	st.set_meta("n", debut + 4)


## Un objet prêt à poser dans le décor.
static func objet(sorte: String) -> Node3D:
	var o := Node3D.new()
	for piece in dessiner(sorte):
		var m := MeshInstance3D.new()
		m.mesh = piece[0]
		m.material_override = piece[1]
		o.add_child(m)
	return o
