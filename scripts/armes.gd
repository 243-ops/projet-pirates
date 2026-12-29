extends RefCounted
## Armes forgées en code (lames à biseaux, gardes, poignées filetées, haches, pistolet à silex), en mètres.
## La poignée suit +Y, l'origine est là où la main serre, le tranchant regarde +X. Le pistolet, lui, vise vers +X.
## `personnage_modele.gd` tenir() et les râteliers s'en servent à la place des modèles du même nom.

const P = preload("res://scripts/parures.gd")

const MODELES := ["Weapon_Cutlass", "Weapon_Dagger", "Weapon_Sword_1", "Weapon_Sword_2", "Weapon_Axe", "Weapon_DoubleAxe", "Weapon_Pistol"]

static var _matieres := {}


static func connait(nom: String) -> bool:
	return MODELES.has(nom)


static func forger(nom: String) -> Node3D:
	var o := Node3D.new()
	o.name = nom
	match nom:
		"Weapon_Cutlass": _sabre(o)
		"Weapon_Dagger": _dague(o)
		"Weapon_Sword_1": _epee(o)
		"Weapon_Sword_2": _epee_de_capitaine(o)
		"Weapon_Axe": _hache(o, false)
		"Weapon_DoubleAxe": _hache(o, true)
		"Weapon_Pistol": _pistolet(o)
		"mythril": _lame_rare(o, "mythril", "argent", "saphir")
		"orichalque": _lame_rare(o, "orichalque", "or", "rubis")
		"Pioche_1": _pioche(o, "fer")
		"Pioche_2": _pioche(o, "bronze")
		"Pioche_3": _pioche(o, "acier")
		"Pioche_4": _pioche(o, "diamant")
	return o


static func _m(sorte: String) -> StandardMaterial3D:
	if not _matieres.has(sorte):
		_matieres[sorte] = {
			"acier": func(): return P.matiere(Color(0.72, 0.73, 0.76), 0.95, 0.27, 0.0, 0.16, 5.0),
			"fer": func(): return P.matiere(Color(0.27, 0.26, 0.26), 0.9, 0.5, 0.0, 0.8, 9.0),
			"laiton": func(): return P.matiere(Color(0.80, 0.55, 0.22), 0.95, 0.3, 0.0, 0.3, 8.0),
			"cuir": func(): return P.matiere(Color(0.16, 0.085, 0.05), 0.0, 0.62, 0.0, 1.3, 22.0),
			"bois": func(): return P.matiere(Color(0.30, 0.17, 0.09), 0.0, 0.55, 0.0, 0.9, 7.0),
			"bronze": func(): return P.matiere(Color(0.55, 0.32, 0.13), 0.9, 0.42, 0.0, 0.6, 9.0),
			"argent": func(): return P.matiere(Color(0.86, 0.87, 0.9), 1.0, 0.22, 0.0, 0.2, 8.0),
			"or": func(): return P.matiere(Color(1.0, 0.72, 0.28), 1.0, 0.24, 0.0, 0.2, 8.0),
			"mythril": func(): return P.matiere(Color(0.62, 0.84, 0.95), 0.95, 0.16, 0.12, 0.1, 5.0),
			"orichalque": func(): return P.matiere(Color(0.95, 0.32, 0.13), 0.95, 0.2, 0.12, 0.1, 5.0),
			"diamant": func(): return P.matiere(Color(0.75, 0.9, 1.0), 0.2, 0.05, 0.2, 0.0),
			"saphir": func(): return P.matiere(Color(0.02, 0.1, 0.6), 0.1, 0.06, 0.2, 0.0),
			"rubis": func(): return P.matiere(Color(0.5, 0.01, 0.03), 0.1, 0.06, 0.15, 0.0),
			"fil": func(): return P.matiere(Color(0.66, 0.58, 0.44), 0.8, 0.4, 0.0, 0.2),
		}[sorte].call()
		var m: StandardMaterial3D = _matieres[sorte]
		if sorte in ["acier", "laiton", "argent", "or", "mythril", "orichalque", "diamant", "saphir"]:
			m.albedo_texture = null  # métal poli : la couleur est unie, seul le relief vit
		elif sorte == "bois":
			m.albedo_texture = preload("res://assets/materiaux/bois.tres").albedo_texture
			m.albedo_color = Color(1.25, 0.95, 0.8)
			m.uv1_scale = Vector3(4, 1.1, 4)
			m.normal_scale = 0.35
	return _matieres[sorte]


static func _mettre(o: Node3D, maille: Mesh, sorte: String, ou := Vector3.ZERO, rot := Vector3.ZERO, taille := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = maille
	mi.material_override = _m(sorte)
	mi.transform = Transform3D(Basis.from_euler(rot * PI / 180.0) * Basis.from_scale(taille), ou)
	o.add_child(mi)


## Surface tendue entre des tours de points, à facettes nettes (une lame a des arêtes).
static func _facettes(tours: Array) -> ArrayMesh:
	var st := P._debut()
	st.set_smooth_group(-1)
	var n: int = tours[0].size()
	for i in tours.size() - 1:
		for j in n:
			var k := (j + 1) % n
			for p in [tours[i][j], tours[i + 1][j], tours[i][k], tours[i][k], tours[i + 1][j], tours[i + 1][k]]:
				st.add_vertex(p)
	for bout in [[0, false], [tours.size() - 1, true]]:
		var t: Array = tours[bout[0]]
		for j in range(1, n - 1):
			for p in ([t[0], t[j + 1], t[j]] if bout[1] else [t[0], t[j], t[j + 1]]):
				st.add_vertex(p)
	return P._fin(st)


## Lame de « y0 » à « y0 + longueur ». « courbe » : recul de la pointe ; « double » : deux tranchants.
static func _lame(y0: float, longueur: float, large: float, epais: float, courbe: float, double: bool, ventre := 0.0) -> ArrayMesh:
	var tours := []
	for i in 49:
		var u := i / 48.0
		var pointe := clampf((1.0 - u) / 0.16, 0.0, 1.0)
		var l := large * (1.0 - 0.18 * u + ventre * smoothstep(0.35, 0.78, u)) * pow(pointe, 0.62 if double else 0.5)
		var e := epais * (1.0 - 0.5 * u) * pow(pointe, 0.35)
		var y := y0 + longueur * u
		var x0 := -courbe * u * u
		var dos := x0 - l * 0.5
		var fil := x0 + l * 0.5
		if not double:
			dos = x0 - large * 0.5 * (1.0 - 0.18 * u) + (1.0 - pointe) * large * 0.25
			fil = maxf(dos + 0.0006, dos + l)
		var creux := 0.45 * smoothstep(0.02, 0.06, u) * (1.0 - smoothstep(0.62, 0.72, u))
		var tour := []
		if double:
			for q in [[0.0, 0.05], [0.24, 0.8], [0.40, 1.0], [0.5, 1.0 - creux], [0.60, 1.0], [0.76, 0.8], [1.0, 0.05]]:
				tour.append(Vector3(lerpf(dos, fil, q[0]), y, e * q[1]))
			for q in [[0.76, 0.8], [0.60, 1.0], [0.5, 1.0 - creux], [0.40, 1.0], [0.24, 0.8]]:
				tour.append(Vector3(lerpf(dos, fil, q[0]), y, -e * q[1]))
		else:
			for q in [[0.0, 0.8], [0.06, 1.0], [0.16, 1.0], [0.27, 1.0 - creux], [0.38, 0.95], [0.72, 0.62], [1.0, 0.03]]:
				tour.append(Vector3(lerpf(dos, fil, q[0]), y, e * q[1]))
			for q in [[0.72, 0.62], [0.38, 0.95], [0.27, 1.0 - creux], [0.16, 1.0], [0.06, 1.0], [0.0, 0.8]]:
				tour.append(Vector3(lerpf(dos, fil, q[0]), y, -e * q[1]))
		tours.append(tour)
	return _facettes(tours)


## Fusée gainée de cuir, serrée par un fil torsadé.
static func _poignee(o: Node3D, bas: float, haut: float, r: float) -> void:
	_mettre(o, P.tour(P.lisse([[r * 0.8, bas], [r * 0.95, lerpf(bas, haut, 0.2)], [r * 1.1, lerpf(bas, haut, 0.55)], [r * 0.9, haut]]), 20), "cuir", Vector3.ZERO, Vector3.ZERO, Vector3(1.12, 1, 0.9))
	var st := P._debut()
	var points := []
	var tours := int((haut - bas) / 0.0085)
	for i in tours * 14 + 1:
		var u := float(i) / (tours * 14)
		var a := TAU * tours * u
		var rr := r * (0.86 + 0.24 * sin(PI * clampf(u * 0.9 + 0.05, 0.0, 1.0)))
		points.append(Vector3(cos(a) * rr * 1.12, lerpf(bas, haut, u), sin(a) * rr * 0.9))
	P.tige(st, points, 0.0011, 0.0011, 5)
	_mettre(o, P._fin(st), "fil")


static func _pommeau(o: Node3D, y: float, r: float, sorte: String) -> void:
	_mettre(o, P.tour(P.lisse([[0.0, -r * 1.35], [r * 0.25, -r * 1.3], [r * 0.3, -r * 1.05], [r * 0.85, -r * 0.75], [r, -r * 0.2], [r * 0.7, r * 0.35], [r * 0.45, r * 0.5], [r * 0.55, r * 0.62], [0.0, r * 0.7]]), 28), sorte, Vector3(0, y, 0))


## Quillons : deux branches effilées qui se terminent en boule.
static func _quillons(o: Node3D, y: float, large: float, sorte: String, releve: Vector2) -> void:
	var st := P._debut()
	for c in [-1.0, 1.0]:
		var bout := Vector3(c * large, y + (releve.x if c > 0.0 else releve.y), 0)
		P.tige(st, P.courbe(Vector3(0, y, 0), bout, Vector3(0, -signf(bout.y - y) * 0.008, 0), 12), 0.0085, 0.0048, 10)
		_mettre(o, P.tour(P.lisse([[0.0, -0.009], [0.008, -0.004], [0.009, 0.002], [0.0, 0.009]]), 16), sorte, bout)
	_mettre(o, P._fin(st), sorte)
	_mettre(o, P.tour(P.lisse([[0.010, -0.012], [0.017, -0.006], [0.019, 0.0], [0.017, 0.006], [0.010, 0.012]]), 24), sorte, Vector3(0, y, 0), Vector3.ZERO, Vector3(1.15, 1.2, 0.9))


## Coquille : tôle bombée, bordée, qui couvre le dos de la main du côté du tranchant.
static func _coquille(o: Node3D, y: float, r: float, sorte: String, ajours: bool) -> void:
	var st := P._debut()
	var nu := 40
	var nv := 12
	for j in nv + 1:
		var v := float(j) / nv
		for i in nu + 1:
			var a := lerpf(-1.9, 1.9, float(i) / nu)
			var rr := r * v * (1.0 - 0.28 * pow(absf(a) / 1.9, 2.0))
			var cote := 0.0022 * sin(a * 12.0) * sin(PI * v) if ajours else 0.0
			st.add_vertex(Vector3(cos(a) * rr + 0.006 * v, y - 0.055 * pow(v, 2.2) * (0.5 + 0.5 * cos(a * 0.8)) + cote, sin(a) * rr * 0.86))
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			for c in [0, 1, nu + 1, 1, nu + 2, nu + 1]:
				st.add_index(k + c)
	_mettre(o, P._fin(st), sorte)
	var bord := P._debut()
	var points := []
	for i in nu + 1:
		var a := lerpf(-1.9, 1.9, float(i) / nu)
		var rr := r * (1.0 - 0.28 * pow(absf(a) / 1.9, 2.0))
		points.append(Vector3(cos(a) * rr + 0.006, y - 0.055 * (0.5 + 0.5 * cos(a * 0.8)), sin(a) * rr * 0.86))
	P.tige(bord, points, 0.0030, 0.0030, 8)
	_mettre(o, P._fin(bord), sorte)


## Branche qui protège les doigts, de la garde au pommeau.
static func _branche(o: Node3D, haut: Vector3, bas: Vector3, bombe: float, sorte: String, z := 0.0) -> void:
	var st := P._debut()
	P.tige(st, P.courbe(haut, bas, Vector3(bombe, 0, z), 20), 0.0052, 0.0042, 9)
	_mettre(o, P._fin(st), sorte)


## Sabre d'abordage : lame large et courbe, coquille de fer.
static func _sabre(o: Node3D) -> void:
	_mettre(o, _lame(0.066, 0.70, 0.046, 0.0036, 0.10, false, 0.24), "acier")
	_poignee(o, -0.062, 0.056, 0.0145)
	_coquille(o, 0.062, 0.075, "fer", false)
	_branche(o, Vector3(0.072, 0.012, 0), Vector3(0.006, -0.074, 0), 0.026, "fer")
	_quillons(o, 0.062, 0.05, "fer", Vector2(0.0, 0.022))
	_pommeau(o, -0.076, 0.0175, "fer")


## Dague de marin : lame à deux tranchants, petite garde.
static func _dague(o: Node3D) -> void:
	_mettre(o, _lame(0.058, 0.25, 0.031, 0.0036, 0.0, true), "acier")
	_poignee(o, -0.052, 0.046, 0.0125)
	_quillons(o, 0.052, 0.045, "fer", Vector2(0.012, 0.012))
	_pommeau(o, -0.064, 0.0145, "fer")


## Rapière : longue lame droite et fine à gouttière, garde de laiton.
static func _epee(o: Node3D) -> void:
	_mettre(o, _lame(0.066, 0.84, 0.029, 0.0042, 0.0, true), "acier")
	_poignee(o, -0.070, 0.054, 0.014)
	_quillons(o, 0.060, 0.092, "laiton", Vector2(0.018, 0.018))
	var st := P._debut()
	for c in [-1.0, 1.0]:
		var anneau := []
		for i in 25:
			var a := PI * i / 24.0
			anneau.append(Vector3(cos(a) * 0.034, 0.060 - 0.012 * sin(a), c * sin(a) * 0.034))
		P.tige(st, anneau, 0.0036, 0.0036, 8)
	_mettre(o, P._fin(st), "laiton")
	_pommeau(o, -0.086, 0.019, "laiton")


## Épée de capitaine : lame légèrement courbe, panier de laiton ciselé, rubis au pommeau.
static func _epee_de_capitaine(o: Node3D) -> void:
	_mettre(o, _lame(0.070, 0.84, 0.036, 0.0036, 0.055, false, 0.10), "acier")
	_poignee(o, -0.068, 0.058, 0.014)
	_coquille(o, 0.066, 0.078, "laiton", true)
	_branche(o, Vector3(0.076, 0.016, 0), Vector3(0.006, -0.082, 0), 0.028, "laiton")
	for c in [-1.0, 1.0]:
		_branche(o, Vector3(0.050, 0.030, c * 0.050), Vector3(0.008, -0.078, c * 0.004), 0.022, "laiton", c * 0.020)
	_quillons(o, 0.066, 0.058, "laiton", Vector2(0.0, 0.028))
	_pommeau(o, -0.086, 0.020, "laiton")
	_mettre(o, P.tour(P.lisse([[0.0, -0.008], [0.007, -0.004], [0.0085, 0.0], [0.0, 0.007]]), 7), "rubis", Vector3(0, -0.113, 0))


## Lame de métal rare : large, un peu courbe, garde en ailes et gemme au pommeau.
static func _lame_rare(o: Node3D, metal: String, garde: String, gemme: String) -> void:
	_mettre(o, _lame(0.070, 0.92, 0.044, 0.0044, 0.075, false, 0.14), metal)
	_poignee(o, -0.075, 0.056, 0.0145)
	_coquille(o, 0.064, 0.060, garde, true)
	_quillons(o, 0.066, 0.115, garde, Vector2(0.03, 0.045))
	_branche(o, Vector3(0.066, 0.016, 0), Vector3(0.006, -0.088, 0), 0.030, garde)
	_pommeau(o, -0.092, 0.021, garde)
	_mettre(o, P.tour(P.lisse([[0.0, -0.012], [0.010, -0.006], [0.012, 0.0], [0.0, 0.010]]), 7), gemme, Vector3(0, -0.120, 0))
	for c in [-1.0, 1.0]:
		_mettre(o, P.tour([[0.0, -0.006], [0.0075, 0.0], [0.0, 0.004]], 6), gemme, Vector3(0, 0.072, c * 0.020), Vector3(90, 0, 0))


## Pioche de mineur : manche de frêne, fer forgé à deux pointes courbes.
static func _pioche(o: Node3D, metal: String) -> void:
	var fer := "acier" if metal == "diamant" else metal
	var st := P._debut()
	var points := []
	for i in 24:
		var u := i / 23.0
		points.append(Vector3(0.012 * sin(u * 3.0 - 0.6), lerpf(-0.26, 0.60, u), 0))
	P.tige(st, points, 0.0175, 0.0155, 12, 0.014)
	_mettre(o, P._fin(st), "bois", Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 1, 0.9))
	var tete := Vector3(0.012 * sin(2.2), 0.555, 0)
	for c in [-1.0, 1.0]:
		var pointe := P._debut()
		var arc := []
		for i in 14:
			var u := i / 13.0
			arc.append(tete + Vector3(c * (0.012 + 0.25 * u), 0.012 - 0.075 * u * u, 0))
		P.tige(pointe, arc, 0.0185, 0.0035, 8)
		_mettre(o, P._fin(pointe), fer)
		if metal == "diamant":
			_mettre(o, P.tour([[0.0, -0.030], [0.0095, 0.0], [0.006, 0.010], [0.0, 0.012]], 6), "diamant", tete + Vector3(c * 0.255, -0.066, 0), Vector3(0, 0, c * 58.0))
	_mettre(o, P.tour(P.lisse([[0.020, -0.045], [0.026, -0.030], [0.028, 0.0], [0.026, 0.030], [0.020, 0.040]]), 16), fer, tete)
	_mettre(o, P.tour([[0.0195, -0.012], [0.0215, -0.010], [0.0215, 0.010], [0.0195, 0.012]], 20), "fer", Vector3(-0.006, -0.235, 0))


## Fer de hache : mince au tranchant, épais à l'œil, avec barbe.
static func _fer(cote: float, portee: float, haut: float, bas: float) -> ArrayMesh:
	var tours := []
	var nt := 28
	for i in 13:
		var s := i / 12.0
		var devant := []
		var dos := []
		for j in nt + 1:
			var t := 2.0 * j / nt - 1.0
			var evase := lerpf(0.36, 1.0, pow(s, 1.7))
			var y := (haut if t > 0.0 else bas) * t * evase
			var x := 0.016 + portee * s * (1.0 - 0.20 * t * t * s)
			var e := lerpf(0.0135, 0.0052, smoothstep(0.0, 0.55, s)) if s < 0.80 else lerpf(0.0052, 0.0003, (s - 0.80) / 0.20)
			devant.append(Vector3(x * cote, y, e))
			dos.append(Vector3(x * cote, y, -e))
		dos.reverse()
		var tour := devant + dos
		if cote < 0.0:
			tour.reverse()
		tours.append(tour)
	return _facettes(tours)


static func _hache(o: Node3D, double: bool) -> void:
	var haut := 0.62 if double else 0.46
	var st := P._debut()
	var points := []
	for i in 30:
		var u := i / 29.0
		points.append(Vector3((0.010 * sin((u - 0.24) * 5.0)) if not double else 0.0, lerpf(-0.22, haut + 0.07, u), 0))
	P.tige(st, points, 0.0165, 0.0145, 14, 0.012)
	_mettre(o, P._fin(st), "bois", Vector3.ZERO, Vector3.ZERO, Vector3(1.1, 1, 0.85))
	var tete := Vector3(0, haut, 0)
	_mettre(o, _fer(1.0, 0.15 if double else 0.13, 0.135 if double else 0.075, 0.135 if double else 0.12), "acier", tete)
	if double:
		_mettre(o, _fer(-1.0, 0.15, 0.135, 0.135), "acier", tete)
	else:
		_mettre(o, P.tour([[0.0, 0.0], [0.016, 0.0], [0.018, 0.012], [0.014, 0.034], [0.0, 0.034]], 8), "fer", tete + Vector3(-0.012, 0, 0), Vector3(0, 0, 90))
	_mettre(o, P.tour(P.lisse([[0.021, -0.058], [0.025, -0.05], [0.023, -0.03], [0.023, 0.03], [0.025, 0.05], [0.021, 0.058]]), 24), "fer", tete)
	_mettre(o, P.tour(P.lisse([[0.0, 0.018], [0.012, 0.014], [0.018, 0.0], [0.016, -0.01]]), 16), "fer", Vector3(0, haut + 0.075, 0))
	for y in [-0.205, haut - 0.16]:
		_mettre(o, P.tour([[0.0185, -0.012], [0.0205, -0.010], [0.0205, 0.010], [0.0185, 0.012]], 24), "fer", Vector3(0.0 if double else 0.010 * sin(((y + 0.22) / (haut + 0.29) - 0.24) * 5.0), y, 0))
	_poignee(o, -0.075, 0.075, 0.0205)


## Pistolet à silex : crosse de noyer, canon à bagues, platine et chien.
static func _pistolet(o: Node3D) -> void:
	var crosse := P._debut()
	var ligne := []
	for q in [[-0.028, -0.085], [-0.026, -0.055], [-0.018, -0.02], [0.002, 0.014], [0.035, 0.034], [0.08, 0.040], [0.14, 0.040], [0.20, 0.040], [0.255, 0.040]]:
		ligne.append([q[0] + 1.0, q[1]])
	ligne = P.lisse(ligne, 5).map(func(q: Array) -> Vector3: return Vector3(q[0] - 1.0, q[1], 0))
	P.tige(crosse, ligne, 0.0215, 0.0125, 16)
	_mettre(o, P._fin(crosse), "bois", Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.8))
	_mettre(o, P.tour(P.lisse([[0.0, -0.022], [0.014, -0.018], [0.024, -0.004], [0.022, 0.010], [0.018, 0.014]]), 24), "laiton", Vector3(-0.029, -0.088, 0), Vector3(0, 0, -4))
	_mettre(o, P.tour([[0.0, 0.0], [0.0135, 0.0], [0.0135, 0.02], [0.0118, 0.024], [0.0112, 0.10], [0.0125, 0.103], [0.0125, 0.110], [0.0105, 0.113], [0.0095, 0.262], [0.0115, 0.266], [0.0115, 0.278], [0.0060, 0.280], [0.0058, 0.24]], 28), "acier", Vector3(0.045, 0.055, 0), Vector3(0, 0, -90))
	for x in [0.14, 0.235]:
		_mettre(o, P.tour([[0.0165, -0.006], [0.0178, -0.004], [0.0178, 0.004], [0.0165, 0.006]], 24), "laiton", Vector3(x, 0.046, 0), Vector3(0, 0, 90), Vector3(1.05, 1, 0.8))
	# Platine, bassinet, chien et son silex.
	_mettre(o, P.tour(P.lisse([[0.0, 0.0035], [0.010, 0.003], [0.013, 0.0], [0.013, -0.004]]), 24), "fer", Vector3(0.045, 0.040, 0.0165), Vector3(90, 0, 0), Vector3(2.9, 1, 0.95))
	var platine := P._debut()
	P.tige(platine, P.courbe(Vector3(0.030, 0.040, 0.021), Vector3(0.036, 0.082, 0.018), Vector3(-0.012, 0, 0), 10), 0.0058, 0.0042, 8)
	P.tige(platine, P.courbe(Vector3(0.036, 0.082, 0.018), Vector3(0.054, 0.074, 0.018), Vector3(0, 0.005, 0), 6), 0.0048, 0.0040, 8)
	P.tige(platine, P.courbe(Vector3(0.072, 0.050, 0.019), Vector3(0.066, 0.078, 0.018), Vector3(0.004, 0, 0), 6), 0.0050, 0.0030, 6)
	P.tige(platine, P.courbe(Vector3(0.036, 0.020, 0), Vector3(0.030, -0.006, 0), Vector3(0.006, 0, 0), 6), 0.0030, 0.0020, 6)
	_mettre(o, P._fin(platine), "fer")
	var pontet := P._debut()
	P.tige(pontet, P.courbe(Vector3(0.004, -0.002, 0), Vector3(0.080, 0.028, 0), Vector3(0.012, -0.030, 0), 16), 0.0030, 0.0030, 8)
	P.tige(pontet, [Vector3(0.10, 0.026, 0), Vector3(0.18, 0.027, 0), Vector3(0.262, 0.028, 0)], 0.0034, 0.0042, 8)
	_mettre(o, P._fin(pontet), "laiton")
