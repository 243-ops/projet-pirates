extends "res://scripts/navire.gd"
## Une épave échouée, dessinée sur la vraie forme d'une coque (navire.gd) : membrures, bordés planche par planche, arrachés par endroits,
## barrots, pont crevé, tableau arrière aux fenêtres brisées, mâts abattus, voiles en lambeaux, algues qui pendent.
## `echouer("galion")` rend un corps solide, proue vers -Z, ligne de flottaison à y = 0. Matière : scenes/world/epave.gdshader.

## `ruine` : part des bordés arrachés ; `pont` : part du pont encore en place ; `casse` : la proue s'est détachée à cette fraction de la
## longueur et a glissé (`avant` : déplacement, puis lacet, tangage, roulis en degrés) ; `breches` : [bord, s début, s fin, hauteur] ;
## `mats` : [s, hauteur, penché en long, en travers, voile] ; `couches` : mâts tombés [de, à, rayon, vergue].
const TYPES_EPAVES := {
	"galion": {"L": 28.0, "B": 4.3, "H": 3.5, "T": 2.3, "dunette": 2.3, "gaillard": 1.0, "ruine": 0.4, "pont": 0.55, "casse": 0.27, "avant": [Vector3(0.9, -0.5, -1.5), 13.0, -7.0, -11.0],
		"breches": [[-1.0, 0.43, 0.58, 1.9], [1.0, 0.33, 0.42, 1.2]], "mats": [[0.52, 8.5, 0.07, 0.1, 0.0], [0.82, 8.0, -0.1, 0.05, 2.6]],
		"couches": [[Vector3(-0.6, 3.1, -3.4), Vector3(-10.5, -0.75, -8.6), 0.24, 3.0]], "peinture": Color(0.2, 0.27, 0.25)},
	"brick": {"L": 16.0, "B": 2.5, "H": 2.2, "T": 1.4, "dunette": 1.1, "gaillard": 0.0, "ruine": 0.5, "pont": 0.4, "casse": 0.0,
		"breches": [], "mats": [[0.56, 6.5, 0.12, -0.05, 2.0]], "couches": [[Vector3(0.4, 1.9, -3.6), Vector3(7.2, -0.5, -5.5), 0.17, 2.0]], "peinture": Color(0.3, 0.14, 0.1)},
	"cotre": {"L": 12.0, "B": 1.95, "H": 1.75, "T": 1.1, "dunette": 0.0, "gaillard": 0.0, "ruine": 0.58, "pont": 0.25, "casse": 0.0,
		"breches": [], "mats": [[0.42, 5.2, -0.1, 0.12, 0.0]], "couches": [], "peinture": Color(0.16, 0.24, 0.3)},
	"squelette": {"L": 14.0, "B": 2.3, "H": 2.0, "T": 1.3, "dunette": 0.0, "gaillard": 0.0, "ruine": 0.86, "pont": 0.1, "casse": 0.0,
		"breches": [], "mats": [], "couches": [], "peinture": Color(0.2, 0.2, 0.18)},
	"retournee": {"L": 13.0, "B": 2.1, "H": 1.7, "T": 1.2, "dunette": 0.0, "gaillard": 0.0, "ruine": 0.3, "pont": 0.0, "casse": 0.0,
		"breches": [], "mats": [], "couches": [], "peinture": Color(0.26, 0.12, 0.09)},
	"chaloupe": {"L": 8.4, "B": 1.75, "H": 1.05, "T": 0.75, "dunette": 0.0, "gaillard": 0.0, "ruine": 0.12, "pont": 0.0, "casse": 0.0,
		"breches": [], "mats": [], "couches": [], "peinture": Color(0.16, 0.3, 0.3)},
}

static var _faites := {}
static var _bois_mort := {}

var _trouee := FastNoiseLite.new()
var _de := RandomNumberGenerator.new()
var _avant := Transform3D.IDENTITY
var _casse := 0.0
var _vieux: ShaderMaterial
var _murs := PackedVector3Array()


static func echouer(type: String, graine := 1) -> StaticBody3D:
	var cle := "%s%d" % [type, graine]
	if not _faites.has(cle):
		_faites[cle] = load("res://scripts/epave.gd").new()._ruiner(TYPES_EPAVES[type], graine)
	var corps := StaticBody3D.new()
	corps.name = "Epave"
	corps.add_to_group("modele_solide")
	var vue := MeshInstance3D.new()
	vue.name = "Coque"
	vue.mesh = _faites[cle][0]
	corps.add_child(vue)
	var forme := CollisionShape3D.new()
	forme.shape = _faites[cle][1]
	corps.add_child(forme)
	return corps


## Vieux bois gris de mer ; `peinture` : ce qu'il reste de la couleur d'origine.
static func matiere(peinture := Color(0.3, 0.3, 0.28), reste := 0.0) -> ShaderMaterial:
	var cle := [peinture, reste]
	if not _bois_mort.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/world/epave.gdshader")
		m.set_shader_parameter("bois", load("res://assets/polyhaven/textures/poutre_couleur.jpg"))
		m.set_shader_parameter("relief", load("res://assets/polyhaven/textures/poutre_normale.jpg"))
		m.set_shader_parameter("bruit", _nuages())
		m.set_shader_parameter("peinture", peinture)
		m.set_shader_parameter("reste", reste)
		_bois_mort[cle] = m
	return _bois_mort[cle]


func _ruiner(infos: Dictionary, graine: int) -> Array:
	t = infos.duplicate()
	t.merge({"voile": Color(0.46, 0.45, 0.4), "encre": Color(0.1, 0.1, 0.1), "bande": Color(0.4, 0.4, 0.36), "dechirure": 0.92})
	L = t["L"]
	B = t["B"]
	_de.seed = graine * 71 + int(L * 10.0)
	_trouee.seed = _de.randi() % 1000
	_trouee.frequency = 1.0
	_trouee.fractal_octaves = 2
	_vieux = matiere()
	_coque = matiere(t["peinture"], 0.75)
	_fer = _unie(Color(0.2, 0.09, 0.05), 0.9, 0.25)
	_corde = _unie(Color(0.13, 0.12, 0.09), 0.97, 0.0)
	_dore = _unie(Color(0.24, 0.27, 0.17), 0.6, 0.4)
	_casse = t["casse"]
	if _casse > 0.0:
		var a: Array = t["avant"]
		var pivot := Vector3(0, -float(t["T"]), _z(_casse))
		var b := Basis.from_euler(Vector3(deg_to_rad(a[2]), deg_to_rad(a[1]), deg_to_rad(a[3])))
		_avant = Transform3D(b, pivot + a[0]) * Transform3D(Basis.IDENTITY, -pivot)
	_charpente_longue()
	_membrures()
	_bordes()
	_ponts()
	_tableau()
	for m: Array in t["mats"]:
		_mat_brise(m)
	for m: Array in t["couches"]:
		_mat_couche(m)
	_algues()
	var solide := ConcavePolygonShape3D.new()
	solide.backface_collision = true
	solide.set_faces(_murs)
	return [_fondre(), solide]


# --- Pièces --------------------------------------------------------------------

## Point de la muraille, `dedans` = retrait vers l'intérieur ; suit la proue si elle s'est détachée.
func _pt(s: float, y: float, cote: float, dedans := 0.0) -> Vector3:
	var p := _bord(s, y, cote)
	p.x -= cote * minf(dedans, absf(p.x))
	return _avant * p if s < _casse else p


func _mur(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_murs.append_array([a, b, c, a, c, d])


## Pièce de bois qui suit une ligne de points ; `axe` : direction de sa largeur ; `fin` : amincissement au bout.
func _membre(m: Material, pts: Array, large: float, epais: float, axe: Vector3, fin := 1.0, dur := true) -> void:
	var id := _de.randf()
	var long := 0.0
	var avant := []
	for i in pts.size():
		var ici: Vector3 = pts[i]
		var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var r := dir.cross(axe).normalized()
		var k := lerpf(1.0, fin, float(i) / maxi(pts.size() - 1, 1))
		var u := axe * large * 0.5 * k
		var v := r * epais * 0.5 * k
		var anneau := [ici - u - v, ici + u - v, ici + u + v, ici - u + v]
		if i:
			var l := long + ici.distance_to(pts[i - 1])
			for f in 4:
				var g := (f + 1) % 4
				var w0 := f * 0.3
				_quad(m, [avant[f], avant[g], anneau[g], anneau[f]], anneau[f] + anneau[g] - ici * 2.0,
					[Vector2(long, w0), Vector2(long, w0 + 0.22), Vector2(l, w0 + 0.22), Vector2(l, w0)], [Vector2(id, 1), Vector2(id, 1), Vector2(id, 1), Vector2(id, 1)])
			if dur:
				_mur(avant[0], avant[1], anneau[1], anneau[0])
				_mur(avant[1], avant[2], anneau[2], anneau[1])
			long = l
		if i == 0 or i == pts.size() - 1:
			_quad(m, anneau, dir * (-1.0 if i == 0 else 1.0), [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.2), Vector2(0, 0.2)], [Vector2(id, 0), Vector2(id, 0), Vector2(id, 0), Vector2(id, 0)])
		avant = anneau


## Planche entre deux bouts, bouts éclatés.
func _planche(m: Material, a: Vector3, b: Vector3, large: Vector3, epais: Vector3, dur := true) -> void:
	var id := _de.randf()
	var d := (b - a).normalized()
	var l := a.distance_to(b)
	var j := [_de.randf_range(0, 0.12), _de.randf_range(0, 0.12), _de.randf_range(0, 0.12), _de.randf_range(0, 0.12)]
	var h := [a - large / 2.0 + d * j[0], a + large / 2.0 + d * j[1], b + large / 2.0 - d * j[2], b - large / 2.0 - d * j[3]]
	var uv := [Vector2(0, id * 5.0), Vector2(0, id * 5.0 + large.length()), Vector2(l, id * 5.0 + large.length()), Vector2(l, id * 5.0)]
	var uv2 := [Vector2(id, 0.4), Vector2(id, 0.4), Vector2(id, 0.4), Vector2(id, 0.4)]
	_quad(m, h, epais, uv, uv2)
	_quad(m, h.map(func(p: Vector3) -> Vector3: return p - epais), -epais, uv, uv2)
	for k in 4:
		var n := (k + 1) % 4
		_quad(m, [h[k], h[n], h[n] - epais, h[k] - epais], h[k] + h[n] - a - b, [uv[k], uv[n], uv[n] + Vector2(0, 0.05), uv[k] + Vector2(0, 0.05)], uv2)
	if dur:
		_mur(h[0], h[1], h[2], h[3])


func _rond(m: Material, a: Vector3, b: Vector3, ra: float, rb: float, cotes := 10) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var l := a.distance_to(b)
	var id := _de.randf()
	for k in cotes:
		var o1 := u * cos(TAU * k / cotes) + v * sin(TAU * k / cotes)
		var o2 := u * cos(TAU * (k + 1) / cotes) + v * sin(TAU * (k + 1) / cotes)
		var w := TAU * ra / cotes
		_quad(m, [a + o1 * ra, a + o2 * ra, b + o2 * rb, b + o1 * rb], o1 + o2, [Vector2(0, w * k), Vector2(0, w * (k + 1)), Vector2(l, w * (k + 1)), Vector2(l, w * k)],
			[Vector2(id, 1), Vector2(id, 1), Vector2(id, 1), Vector2(id, 1)], true)
		if k % 2 == 0:
			_mur(a + o1 * ra, a + (u * cos(TAU * (k + 2) / cotes) + v * sin(TAU * (k + 2) / cotes)) * ra, b + (u * cos(TAU * (k + 2) / cotes) + v * sin(TAU * (k + 2) / cotes)) * rb, b + o1 * rb)


## Bois éclaté au bout d'un mât.
func _echarde(p: Vector3, d: Vector3, r: float) -> void:
	for i in 9:
		var o := Vector3(_de.randfn(0, 1), _de.randfn(0, 1), _de.randfn(0, 1))
		o = (o - d * o.dot(d)).normalized() * r * _de.randf_range(0.1, 0.8)
		_rond(_vieux, p + o - d * 0.15, p + o * 1.15 + d * _de.randf_range(0.2, 0.95) * (r * 4.0), r * 0.32, 0.006, 5)


# --- Coque ------------------------------------------------------------------------

func _sommet(s: float) -> float:
	return _lisse(s) + (float(t["dunette"]) if s >= 0.72 else (float(t["gaillard"]) if s <= 0.16 else 0.0))


## Hauteur du bord d'une virure : v de 0 (quille) à 1 (lisse), au-delà = dunette et gaillard.
func _niveau(s: float, v: float) -> float:
	if v <= 1.0:
		return lerpf(_quille(s), _lisse(s), pow(v, 1.25))
	return _lisse(s) + (v - 1.0) * (float(t["H"]) + float(t["T"]))


func _breche(s: float, y: float, cote: float) -> bool:
	for b: Array in t["breches"]:
		var flou := _trouee.get_noise_2d(y * 1.3, s * 40.0) * 0.05
		if b[0] == cote and s > float(b[1]) + flou and s < float(b[2]) + flou and y < float(b[3]) + flou * 12.0:
			return true
	return false


func _manque(s: float, y: float, cote: float) -> bool:
	var u := (y + float(t["T"])) / (float(t["H"]) + float(t["T"]))
	var n := _trouee.get_noise_3d(s * L * 0.16, y * 0.3, cote * 7.0) * 0.95 + 0.5 + _de.randf_range(-0.09, 0.09)
	# Tout s'est défait près de la cassure et le long de la lisse.
	var tort := float(t["ruine"]) * lerpf(0.6, 1.25, clampf(u, 0.0, 1.3))
	if _casse > 0.0:
		tort += 0.6 * clampf(1.0 - absf(s - _casse) * L / 2.6, 0.0, 1.0)
	return n < tort or _breche(s, y, cote)


func _bordes() -> void:
	var nv := roundi((B * 0.6 + float(t["H"]) + float(t["T"])) / 0.29)
	var plus := ceili(maxf(t["dunette"], t["gaillard"]) / (float(t["H"]) + float(t["T"])) * nv)
	for cote in [-1.0, 1.0]:
		for j in nv + plus:
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			var s := -_de.randf() * 2.0 / L
			while s < 1.0:
				var bout := s + _de.randf_range(1.7, 3.6) / L
				var a := maxf(s, 0.0)
				var b := minf(bout, 1.0)
				s = bout
				if _casse > a and _casse < b:
					_virure(a, _casse - 0.001, v0, v1, cote)
					a = _casse + 0.001
				_virure(a, b, v0, v1, cote)


func _virure(a: float, b: float, v0: float, v1: float, cote: float) -> void:
	if (b - a) * L < 0.25:
		return
	var c := (a + b) / 2.0
	var y := _niveau(c, (v0 + v1) / 2.0)
	if y > _sommet(c) or v0 >= 1.0 and (_sommet(a + 0.002) < y or _sommet(b - 0.002) < y):
		return
	if _manque(c, y, cote):
		if _breche(c, y, cote) or _de.randf() > 0.3:
			return
		# Il n'en reste qu'un moignon, cloué à sa membrure.
		var reste := _de.randf_range(0.35, 0.8) / L
		if _de.randf() < 0.5:
			b = minf(a + reste, b)
		else:
			a = maxf(b - reste, a)
	var id := _de.randf()
	var n := 3 if (b - a) * L > 1.2 else 1
	var saute := _de.randf_range(0.06, 0.34) if _de.randf() < 0.13 and n > 1 else 0.0
	var arriere := _de.randf() < 0.5
	var biais := [_de.randf_range(-0.1, 0.1) / L, _de.randf_range(-0.1, 0.1) / L]
	var ep := 0.055 + 0.002 * L * 0.5
	var bande := 0.012
	var avant := []
	for i in n + 1:
		var k := float(i) / n
		var s := lerpf(a, b, k)
		var ecart := saute * pow(k if arriere else 1.0 - k, 2.0)
		var decal: float = biais[0] if i == 0 else (biais[1] if i == n else 0.0)
		var yb := _niveau(s, v0) + bande - ecart * 0.5
		var yh := _niveau(s, v1) - ecart * 0.5
		var sh := clampf(s + decal, 0.0, 1.0)
		if s < _casse and sh >= _casse or s >= _casse and sh < _casse:
			sh = s
		var p := [_pt(s, yb, cote), _pt(sh, yh, cote), _pt(sh, yh, cote, ep), _pt(s, yb, cote, ep)]
		for q in 4:
			p[q].x += cote * ecart
		var bord := 0.0 if i == 0 or i == n else 1.0
		if i:
			var u0 := lerpf(a, b, float(i - 1) / n) * L
			var u1 := s * L
			var bord0 := 0.0 if i == 1 else 1.0
			var dehors: Vector3 = p[0] + p[1] - p[2] - p[3]
			var large := absf(yh - yb) + 0.02
			for f in 4:
				var g := (f + 1) % 4
				var sens: Vector3 = dehors if f == 0 else (-dehors if f == 2 else (p[1] - p[0]) * (1.0 if f == 1 else -1.0))
				var w := large if f % 2 == 0 else ep
				_quad(_coque if f == 0 else _vieux, [avant[f], avant[g], p[g], p[f]], sens, [Vector2(u0, yb), Vector2(u0, yb + w), Vector2(u1, yb + w), Vector2(u1, yb)],
					[Vector2(id, bord0), Vector2(id, bord0), Vector2(id, bord), Vector2(id, bord)])
			_mur(avant[0], avant[1], p[1], p[0])
		if i == 0 or i == n:
			_quad(_vieux, p, _pt(s, yb, cote) - _pt(c, yb, cote), [Vector2(0, 0), Vector2(0.1, 0.1), Vector2(0.1, 0.05), Vector2(0, 0.05)], [Vector2(id, 0), Vector2(id, 0), Vector2(id, 0), Vector2(id, 0)])
		avant = p


func _membrures() -> void:
	var pas := 0.62 + 0.004 * L
	var nb := int(L * 0.97 / pas)
	var gros := 0.1 + 0.0042 * L
	for i in range(1, nb):
		var s := (i * pas + 0.3) / L
		if absf(s - _casse) * L < 0.2 and _casse > 0.0:
			continue
		for cote in [-1.0, 1.0]:
			var haut := _sommet(s)
			var u := _trouee.get_noise_2d(s * L * 0.3, cote * 13.0) + 0.5
			if u < float(t["ruine"]) + 0.12:
				haut = lerpf(float(t["H"]) * 0.2, haut, clampf(u / (float(t["ruine"]) + 0.12), 0.15, 1.0))
			elif _de.randf() < 0.4:
				haut += _de.randf_range(0.0, 0.35)
			for b: Array in t["breches"]:
				if b[0] == cote and s > float(b[1]) and s < float(b[2]):
					haut = -float(t["T"]) * 0.72
			var pts := []
			var q := _quille(s)
			for k in 10:
				var y := lerpf(q + 0.05, haut, pow(k / 9.0, 1.5))
				pts.append(_pt(s, y, cote, 0.08 + gros * 0.6))
			_membre(_vieux, pts, gros, gros * 1.15, (_avant.basis if s < _casse else Basis.IDENTITY) * Vector3.BACK, 0.8)


func _charpente_longue() -> void:
	var gros := 0.18 + 0.006 * L
	# Quille en deux morceaux si la proue s'est détachée, étrave, étambot, gouvernail de travers.
	for bout: Array in ([[0.02, _casse - 0.004], [_casse + 0.004, 1.0]] if _casse > 0.0 else [[0.02, 1.0]]):
		var pts := []
		for i in 13:
			var s := lerpf(bout[0], bout[1], i / 12.0)
			var p := _pt(s, _quille(s), 1.0)
			p.x = 0.0 if s >= _casse else (_avant * Vector3(0, _quille(s), _bord(s, _quille(s), 1.0).z)).x
			pts.append(p)
		_membre(_vieux, pts, gros, gros * 1.2, Vector3.RIGHT)
	var etrave := []
	for i in 9:
		var y := lerpf(_quille(0.0) - 0.1, _sommet(0.0) + 0.6, i / 8.0)
		var p := Vector3(0, y, _bord(0.0, y, 1.0).z - gros * 0.3)
		etrave.append(_avant * p if _casse > 0.0 else p)
	_membre(_vieux, etrave, gros, gros * 1.5, _avant.basis.x if _casse > 0.0 else Vector3.RIGHT)
	var etambot := []
	for i in 6:
		var y := lerpf(_quille(1.0) - 0.1, _lisse(1.0) - 0.3, i / 5.0)
		etambot.append(Vector3(0, y, _bord(1.0, y, 1.0).z + gros * 0.2))
	_membre(_vieux, etambot, gros, gros, Vector3.RIGHT)
	var bas: Vector3 = etambot[0]
	var haut: Vector3 = etambot[4]
	for k in 3:
		var d := Vector3(0.1 * (k + 1), 0, gros * 0.7 + 0.24 * k + 0.12)
		_planche(_vieux, bas + d, haut + d - Vector3(0, 0.25 * k + 0.3, 0), Vector3(0.08, 0, 0.23), Vector3(0.09, 0, 0))
	if _casse > 0.0 or float(t["dunette"]) > 0.0:
		# Beaupré brisé.
		var o := Vector3(0, _lisse(0.1) + float(t["gaillard"]) - 0.1, _z(0.1))
		var d := Vector3(0, 0.36, -1.0).normalized() * L * 0.21
		var a := _avant * o if _casse > 0.0 else o
		var b := _avant * (o + d) if _casse > 0.0 else o + d
		_rond(_vieux, a, b, 0.012 * L * 0.7, 0.008 * L * 0.7)
		_echarde(b, (b - a).normalized(), 0.008 * L * 0.7)
	# Préceintes et lisse, par morceaux.
	for rang: Array in [[func(s: float) -> float: return _lisse(s) * 0.36 + 0.05, 0.2, 0.15], [func(s: float) -> float: return _lisse(s) - 0.42, 0.13, 0.11], [func(s: float) -> float: return _sommet(s) + 0.02, 0.1, 0.24]]:
		for cote in [-1.0, 1.0]:
			var pas := 1.0 / roundf(L / 1.8)
			var s := 0.02
			while s < 0.99:
				var f := minf(s + pas, 1.0)
				var c := (s + f) / 2.0
				if not (s < _casse and f > _casse) and absf(_sommet(s) - _sommet(f)) < 0.4 and not _manque(c, rang[0].call(c), cote) and not (rang[2] > 0.2 and _de.randf() < 0.35):
					var pts := []
					for i in 4:
						var q := lerpf(s, f, i / 3.0)
						pts.append(_pt(q, rang[0].call(q), cote, 0.02 if rang[2] < 0.2 else 0.1))
					_membre(_vieux, pts, rang[1], rang[2], Vector3.UP)
				s = f


# --- Ponts, tableau arrière ---------------------------------------------------------

func _ponts() -> void:
	if float(t["pont"]) <= 0.0:
		# Une barque retournée garde ses bancs.
		for s in [0.28, 0.46, 0.64]:
			_planche(_vieux, _pt(s, float(t["H"]) * 0.45, -1.0, 0.1), _pt(s, float(t["H"]) * 0.45, 1.0, 0.1), Vector3(0, 0, 0.28), Vector3(0, 0.05, 0))
		return
	var principal := float(t["H"]) - 0.85
	_un_pont(0.05, 0.99, principal, float(t["pont"]))
	if float(t["dunette"]) > 0.0:
		_un_pont(0.72, 0.99, _lisse(0.72) + float(t["dunette"]) - 0.5, float(t["pont"]) + 0.2)


func _un_pont(s0: float, s1: float, y: float, part: float) -> void:
	var gros := 0.09 + 0.0038 * L
	var nb := roundi((s1 - s0) * L / 1.25)
	for i in nb + 1:
		var s := lerpf(s0, s1, float(i) / nb)
		if absf(s - _casse) * L < 0.5 and _casse > 0.0:
			continue
		var a := _pt(s, y, -1.0, 0.2)
		var b := _pt(s, y, 1.0, 0.2)
		var de := _de.randf()
		if de < 0.16 * (1.6 - part):
			continue
		if de < 0.42 * (1.5 - part):
			# Barrot rompu : il pend d'un seul bord.
			if _de.randf() < 0.5:
				var c := a
				a = b
				b = c
			var fin := a.lerp(b, _de.randf_range(0.3, 0.7)) - Vector3(0, _de.randf_range(0.2, 1.1), 0)
			_membre(_vieux, [a, a.lerp(fin, 0.5) + Vector3(0, 0.06, 0), fin], gros, gros * 1.2, Vector3.BACK, 0.7)
			continue
		var pts := []
		for k in 5:
			pts.append(a.lerp(b, k / 4.0) + Vector3(0, sin(PI * k / 4.0) * B * 0.03, 0))
		_membre(_vieux, pts, gros, gros * 1.2, Vector3.BACK)
	# Bordages du pont, là où ils tiennent encore.
	var x := -B
	while x < B:
		x += 0.235
		var s := s0
		while s < s1:
			var f := minf(s + _de.randf_range(1.8, 3.6) / L, s1)
			var c := (s + f) / 2.0
			var place := minf(_demi(s), _demi(f)) - 0.3
			var n := _trouee.get_noise_3d(c * L * 0.17, x * 0.35, y * 3.0 + 40.0) + 0.5 + _de.randf_range(-0.06, 0.06)
			if absf(x) < place and n > 1.0 - part and not (_casse > s - 0.02 and _casse < f + 0.02):
				var h := y + gros * 0.65 + 0.05 + cos(x / B * PI / 2.0) * B * 0.03
				var a := Vector3(x, h, _z(s))
				var b := Vector3(x, h - (_de.randf_range(0.1, 0.5) if _de.randf() < 0.08 else 0.0), _z(f) - 0.03)
				if s < _casse:
					a = _avant * a
					b = _avant * b
				_planche(_vieux, a, b, Vector3(0.22, 0, 0), Vector3(0, 0.055, 0))
			s = f


func _tableau() -> void:
	var haut := _sommet(1.0)
	var y := _quille(1.0) + 0.3
	var grand := float(t["dunette"]) > 1.5
	var f0 := _lisse(1.0) + 0.05
	var f1 := f0 + 1.15
	var gauche := func(h: float) -> float: return absf(_bord(1.0, h, 1.0).x)
	while y < haut:
		var h := 0.25
		var c := y + h / 2.0
		var w: float = gauche.call(c)
		var z := _bord(1.0, c, 1.0).z
		var x := -w
		while x < w - 0.05:
			var l := minf(_de.randf_range(0.7, 1.7), w - x)
			var a := x
			var b := x + l
			x = b
			var m := (a + b) / 2.0
			if _trouee.get_noise_3d(m * 0.4, c * 0.4, 77.0) + 0.5 + _de.randf_range(-0.08, 0.08) < float(t["ruine"]) * 0.85:
				continue
			if grand and c > f0 and c < f1:
				continue
			_planche(_coque, Vector3(a, c, z), Vector3(b, c, z), Vector3(0, h - 0.012, 0), Vector3(0, 0, 0.07))
		y += h
	if not grand:
		return
	# Les fenêtres de la grande cabine : montants, petits bois brisés, quelques carreaux.
	var w: float = gauche.call(f0) - 0.1
	var n := 6
	var zb := _bord(1.0, f0, 1.0).z
	var zh := _bord(1.0, f1, 1.0).z
	for h: Array in [[f0 - 0.05, zb], [f1 + 0.05, zh]]:
		_membre(_vieux, [Vector3(-w, h[0], h[1] + 0.03), Vector3(w, h[0], h[1] + 0.03)], 0.2, 0.17, Vector3.BACK)
		_tube(_dore, Vector3(-w, h[0] + 0.1, h[1] + 0.13), Vector3(w * _de.randf_range(0.3, 1.0), h[0] + 0.1, h[1] + 0.13), 0.03, 0.03, 6)
	for i in n + 1:
		var x := lerpf(-w, w, float(i) / n)
		_membre(_vieux, [Vector3(x, f0, zb + 0.03), Vector3(x * 0.97, f1, zh + 0.03)], 0.16, 0.13, Vector3.RIGHT)
	var verre := _unie(Color(0.09, 0.13, 0.11), 0.15, 0.1)
	for i in n:
		for k in 3:
			for q in 4:
				var x := lerpf(-w, w, (i + 0.14 + 0.24 * (k + 0.5) * 1.0) / n)
				var h := lerpf(f0 + 0.05, f1 - 0.05, (q + 0.5) / 4.0)
				var z := lerpf(zb, zh, (q + 0.5) / 4.0) + 0.03
				var lx := w * 2.0 / n * 0.24
				if _de.randf() < 0.62:
					_boite(_vieux, Vector3(0.025, 0.27, 0.03), _ici(Vector3(x + lx / 2.0, h, z)))
				if _de.randf() < 0.62:
					_boite(_vieux, Vector3(lx, 0.022, 0.03), _ici(Vector3(x, h + 0.13, z)))
				if _de.randf() < 0.3:
					_boite(verre, Vector3(lx - 0.02, 0.24, 0.008), _ici(Vector3(x, h, z)))
	# Fanal de poupe : le feu vert des disparus.
	var p := Vector3(0.4, haut, _bord(1.0, haut, 1.0).z)
	_tube(_fer, p - Vector3(0, 0.4, 0), p + Vector3(0.2, 0.75, 0.35), 0.035, 0.03, 6)
	var o := _ici(p + Vector3(0.2, 0.75, 0.35), Vector3(0.12, 0, -0.25))
	_tour(_fer, [Vector2(0.05, 0), Vector2(0.2, 0.05), Vector2(0.2, 0.09)], o, 8)
	_tour(_fer, [Vector2(0.25, 0.56), Vector2(0.12, 0.72), Vector2(0.03, 0.78), Vector2(0.03, 0.88), Vector2(0, 0.9)], o, 8)
	for k in 8:
		_tube(_fer, o * Vector3(cos(TAU * k / 8.0) * 0.19, 0.08, sin(TAU * k / 8.0) * 0.19), o * Vector3(cos(TAU * k / 8.0) * 0.23, 0.57, sin(TAU * k / 8.0) * 0.23), 0.012, 0.012, 4)
	_tour(_unie(Color(0.32, 1.0, 0.62), 0.5, 0.0, 2.4), [Vector2(0.0, 0.1), Vector2(0.07, 0.17), Vector2(0.08, 0.27), Vector2(0.03, 0.42), Vector2(0, 0.5)], o, 8)


# --- Mâture, algues -----------------------------------------------------------------

func _mat_brise(m: Array) -> void:
	var s: float = m[0]
	var h: float = m[1]
	var pied := Vector3(0, _quille(s) + 0.2, _z(s))
	var d := Vector3(m[3], 1, m[2]).normalized()
	var pont := float(t["H"]) - 0.85 - pied.y
	var tete := pied + d * (pont + h)
	var r := 0.0105 * L * 0.75 + 0.06
	var milieu := pied.lerp(tete, 0.5)
	_rond(_vieux, pied, milieu, r, r * 0.92, 12)
	_rond(_vieux, milieu, tete, r * 0.92, r * 0.78, 12)
	_echarde(tete, d, r * 0.78)
	for k in 4:
		var c := pied + d * (pont + h * (0.12 + 0.2 * k))
		_tube(_fer, c, c + d * 0.09, r * 1.06, r * 1.05, 12)
	if float(m[4]) > 0.0:
		# Vergue de travers et voile en lambeaux.
		var w: float = m[4]
		var o := pied + d * (pont + h * 0.84) + Vector3(0, 0, -r - 0.1)
		var v := Vector3(cos(0.24), sin(0.24), -0.1).normalized()
		_rond(_vieux, o - v * w * 1.1, o, r * 0.3, r * 0.45, 8)
		_rond(_vieux, o, o + v * w * 1.1, r * 0.45, r * 0.3, 8)
		var bas := h * 0.5
		_voile(o - v * w, o + v * w, o - v * w * 0.92 - Vector3(0, bas, 0.1), o + v * w * 1.02 - Vector3(0, bas * 1.1, 0.15), Vector3(0, 0, -0.2 * w))
		for k in 5:
			var a := o + v * w * _de.randf_range(-1.0, 1.0)
			_cordage(a, a - Vector3(_de.randf_range(-0.3, 0.3), _de.randf_range(1.0, 3.5), _de.randf_range(-0.2, 0.2)), 0.014)
	for cote in [-1.0, 1.0]:
		for k in 3:
			if _de.randf() < 0.65:
				var q := clampf(s + 0.03 + 0.025 * k, 0.0, 1.0)
				var a := pied + d * (pont + h * 0.86)
				if _de.randf() < 0.5:
					_cordage(a, _pt(q, _sommet(q), cote), 0.018, 0.5)
				else:
					_cordage(a, a.lerp(_pt(q, _sommet(q), cote), 0.35) - Vector3(0, h * 0.35, 0), 0.018, -0.2)


## Mât tombé en travers : `m` = de, à, rayon, demi-vergue.
func _mat_couche(m: Array) -> void:
	var a: Vector3 = m[0]
	var b: Vector3 = m[1]
	var r: float = m[2]
	var d := (b - a).normalized()
	_rond(_vieux, a, b, r, r * 0.55, 12)
	_echarde(a, -d, r)
	for k in 4:
		var c := a.lerp(b, 0.15 + 0.2 * k)
		_tube(_fer, c, c + d * 0.08, r * 1.0, r * 0.98, 12)
	var c := a.lerp(b, 0.72)
	var v := (d.cross(Vector3.UP).normalized() + Vector3(0, 0.12, 0)).normalized()
	_rond(_vieux, c - v * m[3], c + v * m[3], r * 0.32, r * 0.32, 8)
	# La voile traîne sous sa vergue jusqu'au sable.
	var sol := Vector3(b.x, b.y, b.z) + d * 0.6
	_voile(c - v * float(m[3]) * 0.9, c + v * float(m[3]) * 0.9, sol - v * float(m[3]) * 1.1 - Vector3(0, 0.25, 0), sol + v * float(m[3]) * 0.8 - Vector3(0, 0.25, 0), Vector3(0, 0.25, 0))
	for k in 6:
		var o := a.lerp(b, _de.randf_range(0.2, 0.95))
		_cordage(o, Vector3(o.x + _de.randf_range(-1.6, 1.6), b.y - 0.1, o.z + _de.randf_range(-1.6, 1.6)), 0.016, 0.25)


## Goémon accroché aux membrures et aux bordés.
func _algues() -> void:
	var m: StandardMaterial3D = _unie(Color(0.07, 0.085, 0.03), 0.55, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in int(L * 5.0):
		var s := _de.randf_range(0.04, 0.98)
		var cote := -1.0 if _de.randf() < 0.5 else 1.0
		var y := lerpf(_quille(s) + 0.6, _sommet(s) * 0.85, _de.randf())
		if _manque(s, y, cote):
			continue
		var p := _pt(s, y, cote, -0.05 if _de.randf() < 0.6 else 0.3)
		var l := _de.randf_range(0.25, 0.95)
		for k in _de.randi_range(2, 4):
			var o := p + Vector3(_de.randf_range(-0.03, 0.03), _de.randf_range(-0.05, 0.05), _de.randf_range(-0.14, 0.14))
			var large := _de.randf_range(0.02, 0.05)
			var courbe := _de.randf_range(-0.12, 0.12)
			var fin := o - Vector3(-cote * 0.03, l * _de.randf_range(0.6, 1.0), courbe)
			var mi := o.lerp(fin, 0.5) + Vector3(cote * 0.02, 0, courbe)
			var u := Vector3(0.006, 0, large)
			_quad(m, [o - u * 0.5, o + u * 0.5, mi + u, mi - u], Vector3(cote, 0.2, 0), [], [], true)
			_quad(m, [mi - u, mi + u, fin + u * 0.15, fin - u * 0.15], Vector3(cote, 0.2, 0), [], [], true)


## Un espar brisé, dressé selon +Y (base à l'origine) : mât ou vergue, collier de fer, bout éclaté, reste de cordage.
static func espar(haut: float, graine := 1) -> StaticBody3D:
	var e = load("res://scripts/epave.gd").new()
	return e._espar(haut, graine)


func _espar(haut: float, graine: int) -> StaticBody3D:
	_de.seed = graine
	_vieux = matiere()
	_fer = _unie(Color(0.2, 0.09, 0.05), 0.9, 0.25)
	var ra := 0.09 + haut * 0.014
	var bout := Vector3(_de.randf_range(-0.12, 0.12), haut, _de.randf_range(-0.12, 0.12))
	_rond(_vieux, Vector3.ZERO, bout, ra, ra * 0.78, 12)
	for i in 5:
		_echarde(bout + Vector3(_de.randf_range(-0.5, 0.5), -0.3, _de.randf_range(-0.5, 0.5)) * ra * 1.2, Vector3(_de.randf_range(-0.15, 0.15), 1, _de.randf_range(-0.15, 0.15)), ra * 0.4)
	for u in [0.35, 0.8]:
		_tube(_fer, bout * u, bout * (u + 0.09 / haut), ra * 1.02, ra * 1.0, 12)
	if haut > 4.5:
		# Moignon de vergue encore ligoté au mât.
		var y: Vector3 = bout * 0.66
		_rond(_vieux, y + Vector3(-_de.randf_range(0.5, 1.6), -0.2, ra), y + Vector3(_de.randf_range(0.9, 2.0), 0.25, ra), ra * 0.55, ra * 0.4, 9)
		for i in 4:
			_tour(_unie(Color(0.13, 0.12, 0.09), 0.97, 0.0), [Vector2(ra * 1.28, -0.03), Vector2(ra * 1.42, 0.0), Vector2(ra * 1.28, 0.03)], Transform3D(Basis.IDENTITY, y + Vector3(0, i * 0.055 - 0.1, ra * 0.25)), 12)
	var corps := StaticBody3D.new()
	corps.name = "Espar"
	corps.add_to_group("modele_solide")
	var vue := MeshInstance3D.new()
	vue.mesh = _fondre()
	corps.add_child(vue)
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = ra
	cylindre.height = haut
	forme.shape = cylindre
	forme.position.y = haut / 2.0
	corps.add_child(forme)
	return corps
