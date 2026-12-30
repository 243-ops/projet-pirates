extends "res://scripts/atelier.gd"
## Construit un vrai navire en code : coque bordée, ponts, dunette, mâts, voiles gonflées, gréement,
## canons, fanaux. Proue vers -Z, ligne de flottaison à y = 0. Une matière = une surface : peu coûteux à dessiner.
## `construire("brick")` rend un Node3D avec les nœuds « Pont » (la barre) et « Place1… » (l'équipage).

## L longueur, B demi-largeur, H lisse au milieu, T tirant d'eau, dunette et gaillard (hauteur ajoutée à la muraille).
## mats : [z en fraction de la longueur, hauteur, gréement] ; gréement « carre », « aurique », « mixte ».
const TYPES := {
	"barque": {"L": 5.8, "B": 1.05, "H": 0.66, "T": 0.4, "places": 1, "peinture": Color(0.16, 0.36, 0.42), "bande": Color(0.9, 0.84, 0.68), "voile": Color(0.86, 0.72, 0.5)},
	"canot": {"L": 4.4, "B": 0.85, "H": 0.56, "T": 0.34, "places": 1, "nu": true, "peinture": Color(0.4, 0.12, 0.08), "bande": Color(0.8, 0.74, 0.58), "voile": Color(0.86, 0.72, 0.5)},
	"sloop": {"L": 10.0, "B": 1.75, "H": 1.55, "T": 0.9, "dunette": 0.8, "gaillard": 0.0, "canons": 2, "places": 3,
		"mats": [[0.40, 9.4, "aurique"]], "peinture": Color(0.13, 0.32, 0.4), "bande": Color(0.9, 0.78, 0.5),
		"voile": Color(0.93, 0.87, 0.73), "embleme": 1, "encre": Color(0.13, 0.32, 0.4)},
	"brick": {"L": 13.0, "B": 2.15, "H": 1.85, "T": 1.1, "dunette": 1.05, "gaillard": 0.4, "canons": 3, "places": 5,
		"mats": [[0.27, 9.6, "carre"], [0.58, 10.8, "mixte"]], "peinture": Color(0.42, 0.1, 0.08), "bande": Color(0.92, 0.78, 0.45),
		"voile": Color(0.94, 0.88, 0.75), "embleme": 1, "encre": Color(0.42, 0.1, 0.08)},
	"fregate": {"L": 17.0, "B": 2.75, "H": 2.3, "T": 1.4, "dunette": 1.4, "gaillard": 0.7, "canons": 5, "places": 8,
		"mats": [[0.22, 11.4, "carre"], [0.49, 13.0, "carre"], [0.76, 9.6, "mixte"]], "peinture": Color(0.07, 0.15, 0.27), "bande": Color(0.95, 0.76, 0.32),
		"voile": Color(0.95, 0.9, 0.79), "embleme": 1, "encre": Color(0.1, 0.19, 0.33)},
	"marchand": {"L": 12.0, "B": 2.2, "H": 1.9, "T": 1.1, "dunette": 1.0, "gaillard": 0.4, "canons": 0,
		"mats": [[0.27, 9.0, "carre"], [0.58, 9.8, "mixte"]], "peinture": Color(0.12, 0.27, 0.17), "bande": Color(0.88, 0.8, 0.6),
		"voile": Color(0.93, 0.87, 0.74), "rayure": Color(0.16, 0.36, 0.3), "rayures": 3.0},
	"captif": {"L": 12.0, "B": 2.2, "H": 1.9, "T": 1.1, "dunette": 1.0, "gaillard": 0.4, "canons": 0, "usure": 0.55, "dechirure": 0.75,
		"mats": [[0.27, 9.0, "carre"], [0.58, 9.8, "mixte"]], "peinture": Color(0.12, 0.2, 0.2), "bande": Color(0.62, 0.6, 0.52),
		"voile": Color(0.74, 0.73, 0.68), "rayure": Color(0.3, 0.36, 0.36), "rayures": 3.0},
	"pillard": {"L": 11.0, "B": 1.9, "H": 1.7, "T": 1.0, "dunette": 0.8, "gaillard": 0.3, "canons": 2, "usure": 0.52, "dechirure": 0.35,
		"mats": [[0.38, 9.4, "mixte"]], "peinture": Color(0.2, 0.17, 0.15), "bande": Color(0.45, 0.12, 0.08),
		"voile": Color(0.5, 0.17, 0.12), "embleme": 2, "encre": Color(0.07, 0.05, 0.05)},
	"corsaire": {"L": 13.5, "B": 2.2, "H": 1.9, "T": 1.1, "dunette": 1.1, "gaillard": 0.5, "canons": 3, "usure": 0.48, "dechirure": 0.3,
		"mats": [[0.27, 9.4, "carre"], [0.58, 10.4, "mixte"]], "peinture": Color(0.13, 0.12, 0.12), "bande": Color(0.5, 0.13, 0.08),
		"voile": Color(0.75, 0.66, 0.52), "rayure": Color(0.5, 0.12, 0.09), "rayures": 4.0, "embleme": 0, "encre": Color(0.08, 0.06, 0.06)},
	"murene": {"L": 15.5, "B": 2.5, "H": 2.1, "T": 1.2, "dunette": 1.3, "gaillard": 0.6, "canons": 4, "usure": 0.4, "dechirure": 0.2,
		"mats": [[0.24, 9.8, "carre"], [0.51, 11.0, "carre"], [0.77, 8.4, "mixte"]], "peinture": Color(0.055, 0.06, 0.07), "bande": Color(0.55, 0.42, 0.16),
		"voile": Color(0.17, 0.16, 0.18), "embleme": 2, "encre": Color(0.86, 0.78, 0.55)},
	# L'Amirauté d'Airain : bleu nuit, bande d'airain, voiles claires au sceau de l'ancre.
	"garde_cote": {"L": 10.5, "B": 1.8, "H": 1.6, "T": 0.95, "dunette": 0.8, "gaillard": 0.0, "canons": 2, "usure": 0.08,
		"mats": [[0.40, 9.6, "aurique"]], "peinture": Color(0.05, 0.085, 0.17), "bande": Color(0.62, 0.42, 0.18),
		"voile": Color(0.9, 0.88, 0.82), "embleme": 3, "encre": Color(0.05, 0.085, 0.17)},
	"chasseur": {"L": 13.5, "B": 2.05, "H": 1.8, "T": 1.1, "dunette": 1.0, "gaillard": 0.4, "canons": 3, "usure": 0.08,
		"mats": [[0.27, 10.4, "carre"], [0.58, 11.4, "mixte"]], "peinture": Color(0.05, 0.085, 0.17), "bande": Color(0.62, 0.42, 0.18),
		"voile": Color(0.9, 0.88, 0.82), "rayure": Color(0.05, 0.085, 0.17), "rayures": 1.0, "embleme": 3, "encre": Color(0.62, 0.42, 0.18)},
	"vaisseau": {"L": 20.0, "B": 3.2, "H": 2.8, "T": 1.7, "dunette": 1.7, "gaillard": 0.9, "canons": 7, "usure": 0.06,
		"mats": [[0.22, 12.6, "carre"], [0.49, 14.4, "carre"], [0.76, 10.8, "mixte"]], "peinture": Color(0.04, 0.07, 0.145), "bande": Color(0.7, 0.47, 0.2),
		"voile": Color(0.92, 0.9, 0.84), "embleme": 3, "encre": Color(0.05, 0.085, 0.17)},
	"fantome": {"L": 13.5, "B": 2.2, "H": 1.9, "T": 1.1, "dunette": 1.1, "gaillard": 0.5, "canons": 3, "usure": 0.7, "dechirure": 0.8, "algues": 1.0,
		"mats": [[0.27, 9.4, "carre"], [0.58, 10.4, "mixte"]], "peinture": Color(0.2, 0.27, 0.24), "bande": Color(0.3, 0.36, 0.3), "bois": Color(0.42, 0.44, 0.38),
		"voile": Color(0.52, 0.64, 0.56), "fanal": Color(0.35, 1.0, 0.65)},
}

static var _modeles := {}

var t: Dictionary
var L: float
var B: float
var _coque: ShaderMaterial
var _pont: ShaderMaterial
var _bois: StandardMaterial3D
var _sombre: StandardMaterial3D
var _peint: StandardMaterial3D
var _dore: StandardMaterial3D
var _fer: StandardMaterial3D
var _lueur: StandardMaterial3D
var _places: Array[Vector3] = []
var _barre: Vector3


## Le navire complet. Le maillage est fabriqué une seule fois par type, puis partagé.
static func construire(type: String) -> Node3D:
	if not _modeles.has(type):
		var chantier = load("res://scripts/navire.gd").new()
		_modeles[type] = chantier._dessiner(TYPES[type], type)
	var fini: Array = _modeles[type]
	var n := Node3D.new()
	var vue := MeshInstance3D.new()
	vue.name = "Habillage"
	vue.mesh = fini[0]
	vue.position.y = fini[3]
	n.add_child(vue)
	var noms := {"Pont": fini[1]}
	for i in fini[2].size():
		noms["Place%d" % (i + 1)] = fini[2][i]
	for nom in noms:
		var m := Node3D.new()
		m.name = nom
		m.position = noms[nom] + Vector3.UP * fini[3]
		n.add_child(m)
	return n


func _dessiner(infos: Dictionary, type: String) -> Array:
	t = infos
	L = t["L"]
	B = t["B"]
	var bois: Color = t.get("bois", Color(0.62, 0.42, 0.26))
	_coque = _bordage(false, bois)
	_pont = _bordage(true, bois.lerp(Color(0.75, 0.6, 0.42), 0.6))
	_bois = _boiserie(Color(1.5, 1.1, 0.75) if not t.has("bois") else Color(1.1, 1.15, 0.95))
	_sombre = _boiserie(Color(0.62, 0.42, 0.28) if not t.has("bois") else Color(0.6, 0.66, 0.55))
	_peint = _boiserie((t["bande"] as Color) * 1.9)
	_dore = _unie(Color(0.62, 0.40, 0.15) if t.get("usure", 0.25) < 0.5 else Color(0.3, 0.24, 0.16), 0.42, 0.45)
	_fer = _unie(Color(0.1, 0.1, 0.11), 0.42, 0.7)
	_corde = _unie(Color(0.17, 0.12, 0.08), 0.95, 0.0)
	_lueur = _unie(t.get("fanal", Color(1.0, 0.72, 0.36)), 0.4, 0.0, 3.2)
	if type in ["barque", "canot"]:
		_dessiner_barque()
	else:
		_dessiner_navire()
	var forme := _fondre()
	# Un navire chargé s'enfonce un peu : la carène reste sous l'eau dans les creux.
	return [forme, _barre, _places, 0.0 if type in ["barque", "canot"] else -0.22 * float(t["T"])]


# --- Matières -------------------------------------------------------------------

func _bordage(pont: bool, bois: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/bateaux/bordage.gdshader")
	m.set_shader_parameter("bois", BOIS.albedo_texture)
	m.set_shader_parameter("relief", BOIS.normal_texture)
	m.set_shader_parameter("bruit", _nuages())
	m.set_shader_parameter("pont", pont)
	m.set_shader_parameter("planche", 0.17 if pont else 0.22)
	m.set_shader_parameter("teinte_bois", bois)
	m.set_shader_parameter("peinture", t["peinture"])
	m.set_shader_parameter("bande", t["bande"])
	m.set_shader_parameter("usure", t.get("usure", 0.25))
	m.set_shader_parameter("algues", t.get("algues", 0.35))
	return m


func _toile(embleme: bool, flotte := 0.03) -> ShaderMaterial:
	var cle := "toile%s%s" % [embleme, flotte]
	if not t.get(cle):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scenes/bateaux/voile.gdshader")
		m.set_shader_parameter("bruit", _nuages())
		m.set_shader_parameter("tissu", TISSU)
		m.set_shader_parameter("couleur", t["voile"] if flotte < 0.1 else t.get("encre", Color(0.3, 0.4, 0.35)))
		m.set_shader_parameter("rayures", t.get("rayures", 0.0) if flotte < 0.1 else 0.0)
		m.set_shader_parameter("rayure", t.get("rayure", Color.RED))
		m.set_shader_parameter("embleme", t.get("embleme", 0) if embleme else 0)
		m.set_shader_parameter("encre", t.get("encre", Color.BLACK) if flotte < 0.1 else t["voile"])
		m.set_shader_parameter("dechirure", t.get("dechirure", 0.0) * (1.0 if flotte < 0.1 else 0.5))
		m.set_shader_parameter("flottement", flotte)
		t = t.duplicate()
		t[cle] = m
	return t[cle]


## Voile à quatre coins (haut gauche, haut droit, bas gauche, bas droit), gonflée vers « creux ».
func _voile(hg: Vector3, hd: Vector3, bg: Vector3, bd: Vector3, creux: Vector3, embleme := false, flotte := 0.03) -> void:
	var m := _toile(embleme, flotte)
	var nx := 12
	var ny := 10
	var large := maxf(hg.distance_to(hd), bg.distance_to(bd))
	var haut := (hg.distance_to(bg) + hd.distance_to(bd)) / 2.0
	var p := func(i: int, j: int) -> Vector3:
		var a := float(i) / nx
		var v := float(j) / ny
		var q := hg.lerp(hd, a).lerp(bg.lerp(bd, a), v)
		q += creux * pow(sin(PI * a), 0.75) * sin(PI * (0.04 + 0.78 * v))
		# Le bas remonte un peu au milieu.
		q.y += haut * 0.07 * sin(PI * a) * v * v if flotte < 0.1 else 0.0
		return q
	for i in nx:
		for j in ny:
			var coins := [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
			var uv := []
			var uv2 := []
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				uv.append(Vector2(float(c[0]) / nx, float(c[1]) / ny))
				uv2.append(Vector2(large * c[0] / nx, haut * c[1] / ny))
			_quad(m, coins, creux, uv, uv2, true)


# --- Forme de la coque --------------------------------------------------------------

func _demi(s: float) -> float:
	var w := B
	if s < 0.42:
		w *= pow(1.0 - pow(1.0 - s / 0.42, 2.1), 0.8)
	if s > 0.58:
		w *= 1.0 - 0.24 * pow((s - 0.58) / 0.42, 2.0)
	return maxf(w, 0.03)


## Hauteur de la lisse : la tonture remonte aux deux bouts.
func _lisse(s: float) -> float:
	return float(t["H"]) * (1.0 + 0.30 * pow(clampf(1.0 - s / 0.5, 0.0, 1.0), 2.0) + 0.16 * pow(clampf((s - 0.5) / 0.5, 0.0, 1.0), 2.0))


func _quille(s: float) -> float:
	var d := float(t["T"])
	return -d * (1.0 - 0.75 * pow(clampf(1.0 - s / 0.16, 0.0, 1.0), 2.0)) * (1.0 - 0.35 * clampf((s - 0.85) / 0.15, 0.0, 1.0))


## Point de la muraille : s de 0 (proue) à 1 (poupe), y = hauteur.
func _bord(s: float, y: float, cote: float) -> Vector3:
	var haut := _lisse(s)
	var u := (y - _quille(s)) / (haut - _quille(s))
	var galbe := lerpf(1.15, 0.4, clampf(s / 0.36, 0.0, 1.0))
	galbe = lerpf(galbe, 0.75, clampf((s - 0.7) / 0.3, 0.0, 1.0))
	var w := _demi(s) * pow(clampf(u, 0.0, 1.0), galbe)
	# La muraille se resserre vers le haut (frégatage).
	w *= 1.0 - 0.10 * pow(maxf(u - 0.62, 0.0) / 0.38, 1.5) * clampf(s / 0.3, 0.0, 1.0)
	var z := lerpf(-L / 2.0, L / 2.0, s)
	z -= (u - 0.5) * L * 0.085 * pow(clampf(1.0 - s / 0.3, 0.0, 1.0), 1.4)
	z += (u - 0.45) * L * 0.045 * clampf((s - 0.8) / 0.2, 0.0, 1.0)
	return Vector3(cote * w, y, z)


## Muraille extérieure entre deux profils de hauteur (fonctions de s).
func _muraille(s0: float, s1: float, bas: Callable, haut: Callable, ns: int, nu: int) -> void:
	for cote in [-1.0, 1.0]:
		for i in ns:
			var sa := lerpf(s0, s1, float(i) / ns)
			var sb := lerpf(s0, s1, float(i + 1) / ns)
			for j in nu:
				var p := []
				var uv := []
				var uv2 := []
				for c in [[sa, j], [sb, j], [sb, j + 1], [sa, j + 1]]:
					# Plus de tranches près de la quille, là où la coque est ronde.
					var v := pow(float(c[1]) / nu, 1.35)
					var y: float = lerpf(bas.call(c[0]), haut.call(c[0]), v)
					var q := _bord(c[0], y, cote)
					p.append(q)
					uv.append(Vector2(q.z, y - _lisse(c[0]) + absf(q.x) * 0.25 + 20.0))
					uv2.append(Vector2(y, y - _lisse(c[0])))
				_quad(_coque, p, Vector3(cote, -0.15, -0.4 if sa < 0.2 else 0.0), uv, uv2, true)


## Pièce longue (préceinte, lisse, liseré) qui suit la muraille à une hauteur donnée.
func _ceinture(m: Material, s0: float, s1: float, hauteur: Callable, large: float, haut: float, dehors := 0.0, pas := 26) -> void:
	for cote in [-1.0, 1.0]:
		for i in pas:
			var a := lerpf(s0, s1, float(i) / pas)
			var b := lerpf(s0, s1, float(i + 1) / pas)
			var ya: float = hauteur.call(a)
			var yb: float = hauteur.call(b)
			var d := Vector3(cote * dehors, 0, 0)
			_poutre(m, _bord(a, ya, cote) + d, _bord(b, yb, cote) + d, large, haut)


## Plancher à une hauteur fixe, de s0 à s1.
func _plancher(s0: float, s1: float, y: float, retrait := 0.06, pas := 14) -> void:
	for i in pas:
		var p := []
		var uv := []
		for c in [[i, -1.0], [i + 1, -1.0], [i + 1, 1.0], [i, 1.0]]:
			var q := _bord(lerpf(s0, s1, float(c[0]) / pas), y, c[1])
			q.x = signf(q.x) * maxf(absf(q.x) - retrait, 0.0)
			p.append(q)
			uv.append(Vector2(q.z, q.x + 10.0))
		_quad(_pont, p, Vector3.UP, uv)


## Doublage intérieur du pavois, avec ses jambettes.
func _pavois(s0: float, s1: float, bas: float, haut: Callable, pas := 18) -> void:
	for cote in [-1.0, 1.0]:
		var d := Vector3(cote * 0.09, 0, 0)
		for i in pas:
			var a := lerpf(s0, s1, float(i) / pas)
			var b := lerpf(s0, s1, float(i + 1) / pas)
			_quad(_bois, [_bord(a, bas, cote) - d, _bord(b, bas, cote) - d, _bord(b, haut.call(b), cote) - d, _bord(a, haut.call(a), cote) - d], Vector3(-cote, 0, 0))
			if i % 2 == 0 and i > 0:
				_poutre(_sombre, _bord(a, bas, cote) - d * 1.5, _bord(a, haut.call(a), cote) - d * 1.5, 0.09, 0.09)


# --- Navire ponté --------------------------------------------------------------------

func _dessiner_navire() -> void:
	var sa := 0.70
	var sg := 0.17
	var dun: float = t["dunette"]
	var gai: float = t["gaillard"]
	var pont := float(t["H"]) - 0.72
	var yd := _lisse(sa) + dun - 0.42
	var haut := func(s: float) -> float:
		return _lisse(s) + (dun if s >= sa else (gai if s <= sg else 0.0))
	_muraille(0.0, 1.0, _quille, _lisse, 40, 12)
	_muraille(sa, 1.0, _lisse, func(s: float) -> float: return _lisse(s) + dun, 12, 3)
	if gai > 0.0:
		_muraille(0.0, sg, _lisse, func(s: float) -> float: return _lisse(s) + gai, 8, 2)
	# Préceintes, liserés dorés, lisses de couronnement.
	_ceinture(_sombre, 0.0, 1.0, func(s: float) -> float: return _lisse(s) * 0.36 + 0.05, 0.09, 0.16, 0.0, 34)
	_ceinture(_sombre, 0.0, 1.0, func(s: float) -> float: return _lisse(s) - 0.42, 0.08, 0.1, 0.0, 34)
	_ceinture(_dore, 0.0, 1.0, func(s: float) -> float: return _lisse(s) - 0.12, 0.05, 0.045, 0.01, 34)
	_ceinture(_sombre, sg if gai > 0.0 else 0.0, sa, _lisse, 0.24, 0.09, -0.04, 22)
	_ceinture(_sombre, sa, 1.0, func(s: float) -> float: return _lisse(s) + dun, 0.24, 0.09, -0.04, 12)
	_ceinture(_dore, sa, 1.0, func(s: float) -> float: return _lisse(s) + dun - 0.13, 0.05, 0.045, 0.01, 12)
	if gai > 0.0:
		_ceinture(_sombre, 0.0, sg, func(s: float) -> float: return _lisse(s) + gai, 0.22, 0.09, -0.03, 8)
	# Ponts et pavois.
	_plancher(0.03, sa + 0.01, pont)
	_pavois(0.05, sa, pont, haut)
	_plancher(sa, 1.0, yd, 0.05, 8)
	_pavois(sa + 0.001, 0.999, yd, haut, 8)
	if gai > 0.0:
		var yg := _lisse(sg) + gai - 0.35
		_plancher(0.02, sg, yg, 0.05, 6)
		_cloison(sg, pont, yg, 1.0, false)
		_balustrade(sg, yg, 0.0)
	_cloison(sa, pont, yd, -1.0, true)
	_balustrade(sa, yd, 0.72)
	_escalier(Vector3(_demi(sa) * 0.62, pont, _z(sa)), yd - pont)
	_arcasse(dun)
	_proue(gai)
	# Écoutilles à caillebotis, cabestan, tonneaux, caisses, cordages lovés.
	var mats: Array = t["mats"]
	_ecoutille(Vector3(0, pont, _z(_milieu_libre(mats))), B * 0.62)
	_apparaux(pont, sg, sa)
	# Canons.
	var n: int = t["canons"]
	for i in n:
		var s := lerpf(0.30, sa - 0.05, (i + 0.5) / n)
		for cote in [-1.0, 1.0]:
			_canon(s, pont, cote)
	# La barre et l'équipage.
	var zb := _z(0.86)
	_roue(Vector3(0, yd, zb))
	_barre = Vector3(0, yd, zb + 0.75)
	for i in int(t.get("places", 0)):
		var s := lerpf(0.27, sa - 0.06, float(i / 2) / maxf(1.0, (int(t["places"]) - 1) / 2))
		_places.append(Vector3((-1.0 if i % 2 == 0 else 1.0) * _demi(s) * 0.45, pont, _z(s) + 0.25 * (i % 2)))
	# Mâture.
	var tetes := []
	for i in mats.size():
		var base := yd if mats[i][0] > sa else pont
		tetes.append(_mat(_z(mats[i][0]), base, mats[i][1], mats[i][2], i, mats.size()))
	for i in range(1, tetes.size()):
		_cordage(tetes[i] - Vector3(0, 0.8, 0), tetes[i - 1] - Vector3(0, 1.8, 0))
	_beaupre(tetes[0], pont, gai)
	_cordage(tetes[-1], Vector3(0, _lisse(1.0) + dun, _bord(1.0, _lisse(1.0), 1.0).z), 0.02)
	# Pavillon de poupe.
	var hampe := Vector3(0, _lisse(1.0) + dun, _bord(1.0, _lisse(1.0) + dun, 1.0).z - 0.05)
	_tube(_sombre, hampe, hampe + Vector3(0, 1.9, 0.5), 0.035, 0.022, 6)


func _z(s: float) -> float:
	return lerpf(-L / 2.0, L / 2.0, s)


func _milieu_libre(mats: Array) -> float:
	return 0.42 if mats.size() > 1 else 0.56


## Cloison d'une dunette ou d'un gaillard : planches, montants, porte et fenêtres éclairées. sens = côté du pont.
func _cloison(s: float, bas: float, haut: float, sens: float, fenetres: bool) -> void:
	var z := _z(s)
	var w := absf(_bord(s, haut, 1.0).x) - 0.05
	var n := Vector3(0, 0, sens)
	_quad(_coque, [Vector3(-w, bas, z), Vector3(w, bas, z), Vector3(w, haut, z), Vector3(-w, haut, z)], n,
		[Vector2(bas, -w + 20), Vector2(bas, w + 20), Vector2(haut, w + 20), Vector2(haut, -w + 20)], [Vector2(3, -1), Vector2(3, -1), Vector2(3, -1), Vector2(3, -1)])
	_poutre(_sombre, Vector3(-w, haut, z + sens * 0.05), Vector3(w, haut, z + sens * 0.05), 0.16, 0.13)
	_poutre(_dore, Vector3(-w, haut - 0.1, z + sens * 0.07), Vector3(w, haut - 0.1, z + sens * 0.07), 0.05, 0.04)
	var h := haut - bas
	var lp := minf(0.62, w * 0.4)
	var hp := minf(1.55, h - 0.14)
	_boite(_sombre, Vector3(lp + 0.16, hp + 0.08, 0.08), _ici(Vector3(0, bas + hp / 2.0 + 0.04, z + sens * 0.03)))
	_boite(_bois, Vector3(lp, hp, 0.08), _ici(Vector3(0, bas + hp / 2.0, z + sens * 0.05)))
	for y in [0.25, 0.75]:
		_boite(_fer, Vector3(lp * 0.8, 0.05, 0.02), _ici(Vector3(0, bas + hp * y, z + sens * 0.1)))
	_tour(_dore, [Vector2(0, -0.03), Vector2(0.03, 0), Vector2(0, 0.03)], _ici(Vector3(lp * 0.35, bas + hp * 0.5, z + sens * 0.11)), 6)
	if fenetres and h > 0.8:
		for c in [-1.0, 1.0]:
			_fenetre(Vector3(c * w * 0.6 * (1.0 if c < 0.0 else 0.62), bas + h * 0.58, z + sens * 0.03), Vector3(w * 0.26, h * 0.42, 0), _ici(Vector3.ZERO, Vector3(0, 0.0 if sens > 0 else PI, 0)).basis)


## Fenêtre à petits carreaux, cadre doré, lumière chaude derrière. « b » : z local vers l'extérieur.
func _fenetre(c: Vector3, taille: Vector3, b: Basis) -> void:
	_boite(_dore, Vector3(taille.x + 0.1, taille.y + 0.1, 0.05), Transform3D(b, c))
	_boite(_lueur if t.has("fanal") else _vitre(), Vector3(taille.x, taille.y, 0.03), Transform3D(b, c + b.z * 0.025))
	for i in range(1, 3):
		_boite(_dore, Vector3(0.025, taille.y, 0.03), Transform3D(b, c + b.z * 0.035 + b.x * taille.x * (i / 3.0 - 0.5)))
	for i in range(1, 3):
		_boite(_dore, Vector3(taille.x, 0.025, 0.03), Transform3D(b, c + b.z * 0.035 + b.y * taille.y * (i / 3.0 - 0.5)))


func _vitre() -> StandardMaterial3D:
	return _unie(Color(0.42, 0.21, 0.08), 0.12, 0.0, 0.35)


## Garde-corps tourné en travers du pont ; « passage » = largeur laissée libre à droite pour l'escalier.
func _balustrade(s: float, y: float, passage: float) -> void:
	var z := _z(s)
	var w := absf(_bord(s, y + 0.3, 1.0).x) - 0.08
	var fin := w - (passage + 0.14 if passage > 0.0 else 0.0)
	fin = minf(fin, w * 0.62 - 0.36 if passage > 0.0 else fin)
	_poutre(_sombre, Vector3(-w, y + 0.62, z), Vector3(fin, y + 0.62, z), 0.11, 0.07)
	var n := maxi(3, int((fin + w) / 0.26))
	for i in n + 1:
		var x := lerpf(-w + 0.04, fin, float(i) / n)
		_tour(_peint, [Vector2(0.035, 0), Vector2(0.035, 0.08), Vector2(0.018, 0.14), Vector2(0.042, 0.26), Vector2(0.02, 0.44), Vector2(0.032, 0.5), Vector2(0.032, 0.6)], _ici(Vector3(x, y, z)), 6)


func _escalier(p: Vector3, h: float) -> void:
	var n := maxi(3, roundi(h / 0.24))
	var d := h * 0.75
	for c in [-0.32, 0.32]:
		_poutre(_sombre, p + Vector3(c, 0.02, -d - 0.05), p + Vector3(c, h, -0.02), 0.05, 0.2)
	for i in n:
		var u := (i + 0.6) / n
		_boite(_bois, Vector3(0.62, 0.045, 0.24), _ici(p + Vector3(0, h * u, -d * (1.0 - u))))


## Le tableau arrière : fenêtres de la grande cabine, moulures dorées, nom, fanaux.
func _arcasse(dun: float) -> void:
	var haut := _lisse(1.0) + dun
	var bas := _quille(1.0)
	var n := 12
	for j in n:
		var ya := lerpf(bas, haut, float(j) / n)
		var yb := lerpf(bas, haut, float(j + 1) / n)
		var a := _bord(1.0, ya, 1.0)
		var b := _bord(1.0, yb, 1.0)
		var g := func(p: Vector3) -> Vector3: return Vector3(-p.x, p.y, p.z)
		var li := _lisse(1.0)
		_quad(_coque, [g.call(a), a, b, g.call(b)], Vector3.BACK, [Vector2(-a.x, ya + 20), Vector2(a.x, ya + 20), Vector2(b.x, yb + 20), Vector2(-b.x, yb + 20)],
			[Vector2(ya, ya - li), Vector2(ya, ya - li), Vector2(yb, yb - li), Vector2(yb, yb - li)])
		if ya > 0.1:
			_poutre(_dore, a, b, 0.09, 0.09)
			_poutre(_dore, g.call(a), g.call(b), 0.09, 0.09)
	var en := func(x: float, y: float, d := 0.03) -> Vector3: return Vector3(x, y, _bord(1.0, y, 1.0).z + d)
	var pente: float = atan2(_bord(1.0, haut, 1.0).z - _bord(1.0, haut - 0.5, 1.0).z, 0.5)
	var b := Basis(Vector3.RIGHT, pente)
	var y0 := _lisse(1.0) - 0.30
	for y in [y0, haut - 0.1]:
		var w: float = _bord(1.0, y, 1.0).x
		_poutre(_dore, en.call(-w, y), en.call(w, y), 0.12, 0.1)
	# Couronnement cintré.
	var w0: float = _bord(1.0, haut, 1.0).x
	var pr := Vector3.ZERO
	for i in 13:
		var x := lerpf(-w0, w0, i / 12.0)
		var p := Vector3(x, haut + 0.42 * dun * cos(x / w0 * PI / 2.0), en.call(0, haut).z - 0.02)
		if i > 0:
			_poutre(_dore, pr, p, 0.14, 0.11)
			_quad(_coque, [Vector3(pr.x, haut - 0.1, p.z), Vector3(p.x, haut - 0.1, p.z), p, pr], Vector3.BACK,
				[Vector2(pr.x, haut + 20), Vector2(p.x, haut + 20), Vector2(p.x, p.y + 20), Vector2(pr.x, pr.y + 20)], [Vector2(3, -1), Vector2(3, -1), Vector2(3, -1), Vector2(3, -1)])
			_quad(_bois, [Vector3(pr.x, haut - 0.1, p.z - 0.05), Vector3(p.x, haut - 0.1, p.z - 0.05), p - Vector3(0, 0, 0.05), pr - Vector3(0, 0, 0.05)], Vector3.FORWARD)
		pr = p
	# Rangée de fenêtres.
	var nf := 3 if B < 2.0 else (4 if B < 2.6 else 5)
	var h := minf(0.75, haut - y0 - 0.45)
	var ym := (y0 + haut) / 2.0 - 0.02
	var wf: float = _bord(1.0, ym, 1.0).x * 2.0 - 0.3
	for i in nf:
		_fenetre(en.call((-0.5 + (i + 0.5) / nf) * wf, ym), Vector3(wf / nf - 0.17, h, 0), b)
	# Bouteilles : fenêtres sur les flancs de la dunette.
	for cote in [-1.0, 1.0]:
		for s in ([0.80, 0.90] if L > 12.0 else [0.86]):
			var p := _bord(s, _lisse(s) + dun * 0.42, cote)
			var q := _bord(s + 0.03, _lisse(s) + dun * 0.42, cote)
			var tg: Vector3 = (q - p).normalized()
			var dehors: Vector3 = (Vector3.UP.cross(tg) * cote).normalized()
			if dehors.x * cote < 0.0:
				dehors = -dehors
			_fenetre(p + dehors * 0.02, Vector3(0.44, dun * 0.42, 0), Basis(Vector3.UP.cross(dehors), Vector3.UP, dehors))
	# Écusson et safran.
	_tour(_dore, [Vector2(0.0, -0.02), Vector2(0.26, 0.0), Vector2(0.22, 0.06), Vector2(0.1, 0.08), Vector2(0, 0.14)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), en.call(0, y0 - 0.34)), 16)
	_boite(_sombre, Vector3(0.12, _lisse(1.0) + 0.5, 0.6), _ici(Vector3(0, (_lisse(1.0) - 1.3) / 2.0, _bord(1.0, 0.0, 1.0).z + 0.28), Vector3(0.08, 0, 0)))
	# Fanaux.
	var zs := [0.0] if B < 2.0 else [-0.82, 0.0, 0.82]
	for x in zs:
		var y := haut + 0.42 * dun * cos(x * PI / 2.0)
		_fanal(Vector3(x * w0, y, en.call(0, haut).z + 0.12), 1.0 if x == 0.0 else 0.8)


func _fanal(p: Vector3, k: float) -> void:
	_tube(_fer, p - Vector3(0, 0.15, 0.1), p + Vector3(0, 0.22 * k, 0.12), 0.03, 0.025, 6)
	var tr := Transform3D(Basis().scaled(Vector3.ONE * k), p + Vector3(0, 0.22 * k, 0.12))
	_tour(_dore, [Vector2(0.03, 0), Vector2(0.13, 0.05), Vector2(0.15, 0.09)], tr, 8)
	_tour(_lueur, [Vector2(0.11, 0.09), Vector2(0.15, 0.38), Vector2(0.0, 0.4)], tr, 8)
	_tour(_dore, [Vector2(0.19, 0.38), Vector2(0.16, 0.43), Vector2(0.07, 0.55), Vector2(0.03, 0.57), Vector2(0.045, 0.62), Vector2(0, 0.68)], tr, 8)
	for i in 8:
		var a := TAU * i / 8.0
		_tube(_dore, tr * Vector3(cos(a) * 0.13, 0.08, sin(a) * 0.13), tr * Vector3(cos(a) * 0.17, 0.39, sin(a) * 0.17), 0.011, 0.011, 4)


## Étrave, figure de proue en volute de vague, ancres.
func _proue(gai: float) -> void:
	var pr := _bord(0.0, _quille(0.0), 1.0)
	for i in range(1, 11):
		var y := lerpf(_quille(0.0), _lisse(0.0) + gai, i / 10.0)
		var p := _bord(0.0, y, 1.0)
		p.x = 0.0
		pr.x = 0.0
		_poutre(_sombre, pr + Vector3(0, 0, -0.04), p + Vector3(0, 0, -0.04), 0.17, 0.22)
		pr = p
	# La volute : une spirale dorée portée par une guibre.
	var c := _bord(0.0, _lisse(0.0) * 0.86, 1.0) * Vector3(0, 1, 1) + Vector3(0, 0.02, -0.42 * B * 0.55)
	var r0 := 0.2 * B * 0.62
	var q := Vector3.ZERO
	for i in 27:
		var a := -1.9 + i * 0.42
		var r := r0 * (1.0 - i / 29.0)
		var p := c + Vector3(0, sin(a), -cos(a)) * r
		if i > 0:
			_tube(_dore, q, p, 0.085 * (1.0 - i / 34.0), 0.085 * (1.0 - (i + 1) / 34.0), 8)
		else:
			_tube(_dore, _bord(0.0, _lisse(0.0) * 0.36, 1.0) * Vector3(0, 1, 1), p, 0.12, 0.085, 8)
		q = p
	for cote in [-1.0, 1.0]:
		_tube(_dore, _bord(0.09, _lisse(0.09) * 0.62, cote), c + Vector3(cote * 0.06, -r0 * 0.6, 0.1), 0.05, 0.035, 6)
		# Ancre pendue au bossoir.
		var p := _bord(0.13, _lisse(0.13) - 0.1, cote)
		var d := Vector3(cote * 0.28, 0, 0)
		_poutre(_sombre, p - d * 0.6, p + d * 1.15, 0.13, 0.13)
		_cordage(p + d, p + d - Vector3(0, 0.3, 0), 0.02)
		var a := p + d * 0.9 - Vector3(0, 0.3, 0)
		_tube(_fer, a, a - Vector3(0, 0.75, 0), 0.035, 0.05, 6)
		_boite(_sombre, Vector3(0.07, 0.09, 0.62), _ici(a - Vector3(0, 0.1, 0)))
		for k in [-1.0, 1.0]:
			_tube(_fer, a - Vector3(0, 0.75, 0), a + Vector3(0, -0.58, 0.32 * k), 0.05, 0.03, 6)
			_boite(_fer, Vector3(0.03, 0.15, 0.13), _ici(a + Vector3(0, -0.56, 0.32 * k), Vector3(0.6 * k, 0, 0)))


func _ecoutille(p: Vector3, w: float) -> void:
	for c in [-1.0, 1.0]:
		_boite(_sombre, Vector3(w * 2.0 * 0.62, 0.2, 0.1), _ici(p + Vector3(0, 0.1, c * w * 0.55)))
		_boite(_sombre, Vector3(0.1, 0.2, w * 1.2), _ici(p + Vector3(c * w * 0.62, 0.1, 0)))
	_boite(_unie(Color(0.02, 0.018, 0.015), 1.0, 0.0), Vector3(w * 1.2, 0.04, w * 1.1), _ici(p + Vector3(0, 0.1, 0)))
	for i in 7:
		var u := (i + 0.5) / 7.0 - 0.5
		_boite(_bois, Vector3(w * 1.2, 0.05, 0.05), _ici(p + Vector3(0, 0.18, u * w * 1.1)))
		_boite(_bois, Vector3(0.05, 0.05, w * 1.1), _ici(p + Vector3(u * w * 1.2, 0.185, 0)))


## Tonneaux, caisses et cordages lovés, le long des pavois.
func _apparaux(pont: float, sg: float, sa: float) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = int(L * 100.0)
	for k in int(L * 0.55):
		var s := g.randf_range(sg + 0.05, sa - 0.04)
		var cote := -1.0 if k % 2 == 0 else 1.0
		# Pas devant l'escalier ni sur les canons.
		if cote > 0.0 and s > sa - 0.14:
			cote = -1.0
		var n: int = t["canons"]
		var gene := false
		for i in n:
			gene = gene or absf(s - lerpf(0.30, sa - 0.05, (i + 0.5) / n)) * L < 0.62
		if gene:
			continue
		var p := Vector3(cote * (_demi(s) * 0.93 - 0.42), pont, _z(s))
		match k % 3:
			0: _tour(_bois, [Vector2(0.17, 0), Vector2(0.23, 0.2), Vector2(0.24, 0.31), Vector2(0.23, 0.42), Vector2(0.17, 0.62), Vector2(0.15, 0.59), Vector2(0, 0.59)], _ici(p), 14); for y in [0.12, 0.47]: _tour(_fer, [Vector2(0.21, y), Vector2(0.225, y + 0.02), Vector2(0.215, y + 0.06)], _ici(p), 14)
			1:
				var tr := _ici(p + Vector3(0, 0.2, 0), Vector3(0, g.randf_range(-0.3, 0.3), 0))
				_boite(_bois, Vector3(0.42, 0.4, 0.42), tr)
				for x in [-1.0, 1.0]:
					for y in [-1.0, 1.0]:
						_boite(_sombre, Vector3(0.06, 0.44, 0.06), tr * _ici(Vector3(x * 0.2, 0, y * 0.2)))
						_boite(_sombre, Vector3(0.44, 0.06, 0.06), tr * _ici(Vector3(0, x * 0.19, y * 0.2)))
						_boite(_sombre, Vector3(0.06, 0.06, 0.44), tr * _ici(Vector3(x * 0.2, y * 0.19, 0)))
			2: _lover(p, 0.24)


## Canon sur son affût, qui sort par un sabord au mantelet relevé.
func _canon(s: float, pont: float, cote: float) -> void:
	var y := pont + 0.42
	var p := _bord(s, y, cote)
	# Sabord : cadre, trou noir, mantelet rouge ouvert.
	_boite(_dore, Vector3(0.06, 0.56, 0.62), _ici(p))
	_boite(_unie(Color(0.02, 0.018, 0.015), 1.0, 0.0), Vector3(0.08, 0.46, 0.52), _ici(p))
	_boite(_unie(Color(0.24, 0.045, 0.03), 0.75, 0.0), Vector3(0.05, 0.46, 0.52), _ici(p + Vector3(cote * 0.22, 0.38, 0), Vector3(0, 0, cote * 1.05)))
	# Tube : bourrelets et bouche évasée.
	var tr := Transform3D(Basis(Vector3.BACK, -cote * PI / 2.0), p - Vector3(cote * 0.62, 0, 0))
	_tour(_fer, [Vector2(0, -0.22), Vector2(0.05, -0.2), Vector2(0.03, -0.13), Vector2(0.15, -0.1), Vector2(0.16, 0.0), Vector2(0.14, 0.03), Vector2(0.14, 0.4), Vector2(0.155, 0.42), Vector2(0.155, 0.46),
		Vector2(0.12, 0.48), Vector2(0.1, 0.98), Vector2(0.14, 1.06), Vector2(0.14, 1.12), Vector2(0.075, 1.12), Vector2(0.07, 0.9), Vector2(0, 0.9)], tr, 14)
	# Affût.
	var o := p - Vector3(cote * 0.55, 0, 0)
	for k in [-1.0, 1.0]:
		_boite(_sombre, Vector3(0.75, 0.2, 0.07), _ici(Vector3(o.x, pont + 0.27, o.z + 0.15 * k)))
		for x in [-0.27, 0.27]:
			_tube(_sombre, Vector3(o.x + x, pont + 0.1, o.z + 0.13 * k), Vector3(o.x + x, pont + 0.1, o.z + 0.24 * k), 0.1, 0.1, 10)


func _roue(p: Vector3) -> void:
	_tour(_sombre, [Vector2(0.1, 0), Vector2(0.1, 0.1), Vector2(0.06, 0.2), Vector2(0.06, 0.75), Vector2(0.09, 0.82), Vector2(0, 0.86)], _ici(p + Vector3(0, 0, -0.12)), 10)
	var c := p + Vector3(0, 0.86, 0.02)
	for k in 16:
		var a := TAU * k / 16.0
		var b := TAU * (k + 1) / 16.0
		_poutre(_sombre, c + Vector3(cos(a), sin(a), 0) * 0.42, c + Vector3(cos(b), sin(b), 0) * 0.42, 0.06, 0.07)
		if k % 2 == 0:
			_tube(_bois, c, c + Vector3(cos(a), sin(a), 0) * 0.62, 0.022, 0.026, 6)
	_tour(_dore, [Vector2(0.09, -0.06), Vector2(0.09, 0.05), Vector2(0, 0.08)], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), c), 10)


# --- Mâture ------------------------------------------------------------------------------

## Un mât complet ; rend la position de sa tête.
func _mat(z: float, base: float, h: float, genre: String, rang: int, nombre: int) -> Vector3:
	var pied := Vector3(0, base, z)
	var quete := Vector3(0, 0, 0.035 * h)
	var en := func(y: float) -> Vector3: return pied + Vector3(0, y, 0) + quete * (y / h)
	var r := 0.0155 * h
	_tube(_bois, pied - Vector3(0, 0.3, 0), en.call(h * 0.60), r, r * 0.8, 12)
	_tube(_bois, en.call(h * 0.55) + Vector3(0, 0, -r * 1.6), en.call(h), r * 0.62, r * 0.3, 10)
	for y in [0.12, 0.2, 0.28, 0.36, 0.44]:
		_tube(_corde, en.call(h * y), en.call(h * y + 0.09), r * 1.1, r * 1.1, 12)
	_tour(_dore, [Vector2(0.05, 0), Vector2(0.1, 0.05), Vector2(0.05, 0.12), Vector2(0, 0.13)], _ici(en.call(h)), 8)
	# Pied de mât ceinturé de cabillots.
	_tour(_sombre, [Vector2(r * 1.9, 0), Vector2(r * 1.9, 0.07), Vector2(r * 1.1, 0.12)], _ici(pied), 12)
	# Hune (nid-de-pie).
	var hune: Vector3 = en.call(h * 0.585)
	var rh := 0.52 if h > 9.0 else 0.4
	_tour(_sombre, [Vector2(r, -0.35), Vector2(rh * 0.92, 0), Vector2(rh, 0), Vector2(rh, 0.06), Vector2(0, 0.06)], _ici(hune), 12)
	if rang == mini(1, nombre - 1):
		_tour(_bois, [Vector2(rh * 0.96, 0.06), Vector2(rh * 1.08, 0.52), Vector2(rh * 1.0, 0.52), Vector2(rh * 0.9, 0.06)], _ici(hune), 12)
		_tour(_sombre, [Vector2(rh * 1.09, 0.48), Vector2(rh * 1.13, 0.5), Vector2(rh * 1.13, 0.56), Vector2(rh * 0.98, 0.56)], _ici(hune), 12)
	# Haubans et enfléchures.
	for cote in [-1.0, 1.0]:
		var attaches := []
		for k in 4:
			var zz := z + 0.1 + 0.42 * k
			var s := (zz + L / 2.0) / L
			var y: float = _lisse(s) + (float(t["dunette"]) if s > 0.70 else (float(t["gaillard"]) if s < 0.17 else 0.0))
			var p := _bord(s, _lisse(s), cote) * Vector3(1, 0, 1) + Vector3(cote * 0.1, y + 0.02, 0)
			attaches.append(p)
			_cordage(p, hune + Vector3(cote * rh * 0.85, 0.02, -0.12 + 0.09 * k), 0.02)
			_tour(_sombre, [Vector2(0.0, -0.06), Vector2(0.06, 0), Vector2(0.0, 0.06)], _ici(p + Vector3(0, 0.12, 0)), 6)
		_poutre(_sombre, attaches[0] - Vector3(0, 0.08, 0.15), attaches[3] - Vector3(0, 0.08, -0.15), 0.2, 0.06)
		var n := int((hune.y - attaches[0].y) / 0.42)
		for i in range(1, n):
			var u := float(i) / n
			_cordage(attaches[0].lerp(hune + Vector3(cote * rh * 0.85, 0.02, -0.12), u), attaches[3].lerp(hune + Vector3(cote * rh * 0.85, 0.02, 0.15), u), 0.012)
		for k in 2:
			_cordage(hune + Vector3(cote * rh, 0.05, -0.1 + 0.25 * k), en.call(h * 0.93), 0.014)
	# Voiles carrées : de haut en bas, de plus en plus larges.
	var large := B * 1.62 * (0.82 if rang == 2 else 1.0)
	var etages := [[0.50, 0.17, 1.0, 1.06, true], [0.77, 0.545, 0.78, 0.98, false], [0.935, 0.795, 0.56, 0.74, false]]
	if genre == "mixte":
		etages = [[0.77, 0.545, 0.8, 0.98, nombre == 1], [0.935, 0.795, 0.56, 0.74, false]]
	elif genre == "aurique":
		etages = [[0.92, 0.66, 0.62, 0.92, true]]
	for e in etages:
		var d := Vector3(0, 0, -r - 0.12)
		var hv: Vector3 = en.call(h * e[0]) + d
		var w: float = large * e[2]
		_vergue(hv, w * 1.08, r * 0.62)
		var bv: Vector3 = en.call(h * e[1]) + d
		var wb: float = large * e[3]
		bv.y = maxf(bv.y, base + 2.05)
		_voile(hv + Vector3(-w, -0.07, 0), hv + Vector3(w, -0.07, 0), bv + Vector3(-wb, 0, -0.1), bv + Vector3(wb, 0, -0.1), Vector3(0, 0, -0.30 * w), e[4])
		for cote in [-1.0, 1.0]:
			_cordage(hv + Vector3(cote * w * 1.02, 0, 0), en.call(minf(h * e[0] + w * 0.42, h * 0.99)), 0.013)
			# Bras et écoutes vers l'arrière.
			var s := clampf((z + L * 0.2 + L / 2.0) / L, 0.0, 0.97)
			if e[4] or genre == "mixte" and e == etages[0]:
				_cordage(bv + Vector3(cote * wb, 0, -0.1), _bord(s, _lisse(s), cote), 0.013, 0.1)
	# Brigantine : voile aurique vers l'arrière.
	if genre != "carre":
		var a: Vector3 = en.call(h * 0.53) + Vector3(0, 0, r)
		var bome: Vector3 = Vector3(0, maxf(base + 2.15, h * 0.17 + base), 0)
		var bz: Vector3 = Vector3(0, bome.y, z + r + 0.05)
		if genre == "aurique":
			bz.y = _lisse(0.7) + float(t["dunette"]) + 1.75
			a = en.call(h * 0.6) + Vector3(0, 0, r)
		var loin := minf(L * 0.5 + 0.4 - z, h * 0.5)
		var bout := bz + Vector3(0.1, 0.12, loin)
		var pic := a + Vector3(0.1, h * 0.15, loin * 0.78)
		_tube(_bois, bz - Vector3(0, 0.08, 0), bout + Vector3(0, -0.05, 0.25), 0.07, 0.045, 8)
		_tube(_bois, a + Vector3(0, 0.05, 0), pic + Vector3(0, 0.08, 0.2), 0.06, 0.035, 8)
		_voile(a, pic, bz, bout, Vector3(0.5, 0, 0), genre == "aurique" and false)
		_cordage(pic, en.call(h * 0.9), 0.014)
		_cordage(bout, Vector3(0, _lisse(1.0) + float(t["dunette"]), L * 0.5), 0.016)
	# Pavillon ou flamme en tête de mât.
	var tete: Vector3 = en.call(h)
	if rang == mini(1, nombre - 1):
		_voile(tete + Vector3(0, -0.05, -0.04), tete + Vector3(0.25, -0.12, -1.55), tete + Vector3(0, -0.95, -0.04), tete + Vector3(0.25, -0.98, -1.5), Vector3(0.12, 0, 0), true, 0.12)
	else:
		_voile(tete + Vector3(0, -0.05, -0.04), tete + Vector3(0.2, -0.16, -1.5), tete + Vector3(0, -0.34, -0.04), tete + Vector3(0.2, -0.2, -1.5), Vector3(0.1, 0, 0), false, 0.12)
	return tete


func _vergue(c: Vector3, demi: float, r: float) -> void:
	for cote in [-1.0, 1.0]:
		_tube(_bois, c, c + Vector3(cote * demi, 0, 0), r, r * 0.45, 8)
	# Rabans qui tiennent la voile.
	var n := int(demi * 2.0 / 0.42)
	for i in n:
		var x := lerpf(-demi * 0.9, demi * 0.9, (i + 0.5) / n)
		var ep := r * (1.12 - 0.5 * absf(x) / demi)
		_tube(_corde, c + Vector3(x - 0.025, 0, 0), c + Vector3(x + 0.025, 0, 0), ep, ep, 8)


## Beaupré et focs.
func _beaupre(tete: Vector3, pont: float, gai: float) -> void:
	var pied := Vector3(0, _lisse(0.06) + gai + 0.02, _z(0.06))
	var bout := pied + Vector3(0, L * 0.085, -L * 0.27)
	_tube(_bois, pied + (pied - bout) * 0.12, bout, 0.11 + L * 0.003, 0.05, 10)
	_cordage(tete - Vector3(0, tete.y * 0.04, 0), bout, 0.02)
	_cordage(bout, _bord(0.0, 0.3, 1.0) * Vector3(0, 1, 1), 0.022)
	for k in 2:
		var u := 1.0 - 0.34 * k
		var tack := pied.lerp(bout, u * 0.98) + Vector3(0, 0.12, 0)
		var haut := tack.lerp(tete - Vector3(0, tete.y * (0.10 + 0.2 * k), 0), 0.88 - 0.04 * k)
		var s := 0.10 + 0.05 * k
		var clew := Vector3(-0.35, _lisse(s) + gai + 0.75, _z(s) - 0.1)
		_voile(haut, haut + Vector3(0, -0.04, 0.05), tack, clew, Vector3(-0.42, 0, 0), false)
		_cordage(clew, _bord(0.24, _lisse(0.24), -1.0), 0.014)


# --- La barque ----------------------------------------------------------------------------

func _dessiner_barque() -> void:
	_muraille(0.0, 1.0, _quille, _lisse, 30, 10)
	var n := 12
	for j in n:
		var ya := lerpf(_quille(1.0), _lisse(1.0), float(j) / n)
		var yb := lerpf(_quille(1.0), _lisse(1.0), float(j + 1) / n)
		var a := _bord(1.0, ya, 1.0)
		var b := _bord(1.0, yb, 1.0)
		for sens in [1.0, -1.0]:
			var d := Vector3(0, 0, -0.05 if sens < 0.0 else 0.0)
			_quad(_coque if sens > 0.0 else _bois, [Vector3(-a.x, a.y, a.z) + d, a + d, b + d, Vector3(-b.x, b.y, b.z) + d], Vector3(0, 0, sens),
				[Vector2(-a.x, ya + 20), Vector2(a.x, ya + 20), Vector2(b.x, yb + 20), Vector2(-b.x, yb + 20)], [Vector2(ya, ya - 0.7), Vector2(ya, ya - 0.7), Vector2(yb, yb - 0.7), Vector2(yb, yb - 0.7)])
	_ceinture(_sombre, 0.0, 1.0, _lisse, 0.13, 0.06, -0.02)
	_ceinture(_sombre, 0.0, 1.0, func(s: float) -> float: return _lisse(s) - 0.2, 0.05, 0.05, 0.01)
	var w1 := _bord(1.0, _lisse(1.0), 1.0)
	_poutre(_sombre, Vector3(-w1.x, w1.y, w1.z), w1, 0.12, 0.07)
	var pr := _bord(0.0, _quille(0.0), 1.0)
	for i in range(1, 7):
		var p := _bord(0.0, lerpf(_quille(0.0), _lisse(0.0) + 0.14, i / 6.0), 1.0) * Vector3(0, 1, 1)
		_poutre(_sombre, pr * Vector3(0, 1, 1), p, 0.1, 0.13)
		pr = p
	# Fond, membrures, bancs.
	var fond := 0.14
	_plancher(0.08, 0.99, fond, 0.02, 12)
	_pavois(0.08, 0.99, fond, _lisse, 14)
	for s in [0.27, 0.48, 0.9]:
		var w := _bord(s, 0.46, 1.0).x
		_boite(_bois, Vector3(w * 2.0 - 0.1, 0.055, 0.3), _ici(Vector3(0, 0.47, _z(s))))
		_boite(_sombre, Vector3(0.09, 0.32, 0.2), _ici(Vector3(0, 0.3, _z(s))))
	if not t.has("nu"):
		_greer_barque(fond)
	# Avirons couchés, gouvernail et barre, tonnelet, filet lové, fanal.
	for cote in [-1.0, 1.0]:
		var a := Vector3(cote * 0.55, 0.53, _z(0.86))
		var b := Vector3(cote * 0.34, 0.56, _z(0.2))
		_tube(_bois, a, b, 0.025, 0.025, 6)
		_boite(_bois, Vector3(0.15, 0.03, 0.6), Transform3D(Basis.looking_at(b - a, Vector3.UP), b))
	_boite(_sombre, Vector3(0.05, 0.95, 0.34), _ici(Vector3(0, 0.2, w1.z + 0.14)))
	_tube(_bois, Vector3(0, 0.78, w1.z + 0.16), Vector3(0.05, 0.86, w1.z - 0.7), 0.03, 0.022, 6)
	_tour(_bois, [Vector2(0.12, 0), Vector2(0.165, 0.15), Vector2(0.165, 0.27), Vector2(0.12, 0.42), Vector2(0, 0.4)], _ici(Vector3(0.45, fond, _z(0.6))), 12)
	for y in [0.09, 0.3]:
		_tour(_fer, [Vector2(0.15, y), Vector2(0.17, y + 0.02), Vector2(0.165, y + 0.05)], _ici(Vector3(0.45, fond, _z(0.6))), 12)
	_lover(Vector3(-0.4, fond, _z(0.62)), 0.19)
	_fanal(Vector3(0.62, w1.y, w1.z - 0.05), 0.6)
	if not t.has("nu"):
		# Un pierrier sur l'avant : la barque tire un boulet à la fois.
		var c := Vector3(0, _lisse(0.05) + 0.12, _z(0.09))
		_tube(_fer, c - Vector3(0, 0.3, 0), c, 0.03, 0.03, 6)
		_tour(_fer, [Vector2(0, -0.3), Vector2(0.03, -0.27), Vector2(0.075, -0.2), Vector2(0.07, 0.05), Vector2(0.05, 0.38), Vector2(0.075, 0.45), Vector2(0.04, 0.45), Vector2(0, 0.35)], Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 - 0.0), c + Vector3(0, 0.05, 0)), 10)
	_barre = Vector3(0.0, fond, 1.55)
	_places.append(Vector3(0, fond, -0.55))


## Mât court, voile au tiers ocre, avec ses haubans.
func _greer_barque(fond: float) -> void:
	var m := Vector3(0, fond, _z(0.29))
	var h := 4.3
	_tube(_bois, m, m + Vector3(0, h, 0.12), 0.075, 0.04, 10)
	var v := m + Vector3(0.1, h - 0.15, 0.1)
	var av := v + Vector3(0.02, -0.55, -0.75)
	var ar := v + Vector3(0.02, 0.5, 1.25)
	_tube(_bois, av, ar, 0.04, 0.03, 8)
	_voile(av + Vector3(0, -0.04, 0), ar + Vector3(0, -0.04, 0), m + Vector3(0.12, 1.2, -0.8), m + Vector3(0.35, 1.45, 1.45), Vector3(0.38, 0, 0), true)
	for cote in [-1.0, 1.0]:
		_cordage(m + Vector3(0, h - 0.2, 0.1), _bord(0.36, _lisse(0.36), cote), 0.014)
	_cordage(m + Vector3(0, h - 0.2, 0.1), _bord(0.0, _lisse(0.0), 1.0) * Vector3(0, 1, 1), 0.014)
	_cordage(m + Vector3(0.35, 1.45, 1.45), _bord(0.8, _lisse(0.8), 1.0), 0.012, 0.05)
