extends RefCounted
## Les armures des forgerons : quatre séries (cuir clouté, mailles, acier, amiral) sur cinq emplacements.
## Chaque plaque est taillée dans la forme du corps porté (« coque » : on découpe une zone, on la lisse, on la décolle
## de la peau) : elle épouse donc toutes les silhouettes et suit les animations. Les casques sont tournés en code.

const EMPLACEMENTS := ["tete", "torse", "jambes", "pieds", "mains"]
## niveau : force de la série ; teinte : couleur de l'habit porté dessous.
const SERIES := {
	"cloute": {"niveau": 2, "prix": 120, "habit": Color(0.62, 0.5, 0.36),
		"noms": {"tete": "Casque de cuir clouté", "torse": "Broigne cloutée", "jambes": "Cuissards cloutés", "pieds": "Bottes ferrées", "mains": "Brassards cloutés"}},
	"maille": {"niveau": 3, "prix": 240, "habit": Color(0.5, 0.42, 0.33),
		"noms": {"tete": "Camail de mailles", "torse": "Haubert de mailles", "jambes": "Chausses de mailles", "pieds": "Solerets de mailles", "mains": "Manches de mailles"}},
	"plate": {"niveau": 4, "prix": 480, "habit": Color(0.32, 0.3, 0.33),
		"noms": {"tete": "Cabasset d'acier", "torse": "Cuirasse d'acier", "jambes": "Cuissards d'acier", "pieds": "Solerets d'acier", "mains": "Canons d'avant-bras"}},
	"amiral": {"niveau": 5, "prix": 950, "habit": Color(0.2, 0.22, 0.36),
		"noms": {"tete": "Heaume d'amiral", "torse": "Cuirasse d'amiral", "jambes": "Cuissards d'amiral", "pieds": "Solerets d'amiral", "mains": "Gantelets d'amiral"}},
	# Forgées sur commande avec les métaux rares (minerais.gd, CHEFS_D_OEUVRE).
	"mythril": {"niveau": 6, "prix": 400, "habit": Color(0.24, 0.3, 0.36), "sur_commande": true,
		"noms": {"tete": "Casque de mythril", "torse": "Cuirasse de mythril", "jambes": "Cuissards de mythril", "pieds": "Solerets de mythril", "mains": "Gantelets de mythril"}},
	"orichalque": {"niveau": 7, "prix": 700, "habit": Color(0.16, 0.1, 0.1), "sur_commande": true,
		"noms": {"tete": "Heaume d'orichalque", "torse": "Cuirasse d'orichalque", "jambes": "Cuissards d'orichalque", "pieds": "Solerets d'orichalque", "mains": "Gantelets d'orichalque"}},
}
## Habit porté sous l'armure (parties Quaternius), assez près du corps.
const DESSOUS := {
	"hommes": {"torse": "Casual_2", "jambes": "Farmer", "pieds": "Adventurer"},
	"femmes": {"torse": "Casual", "jambes": "Soldier", "pieds": "Worker"},
}
const ACIER := Color(0.5, 0.485, 0.47)
const ACIER_BLEU := Color(0.12, 0.155, 0.26)
const LAITON := Color(0.95, 0.68, 0.28)
const CUIR := Color(0.27, 0.15, 0.085)

## Hauteur (corps au repos) au-dessus de laquelle le casque remplace le crâne.
const COUPE_CRANE := 1.71

static var _coques := {}
static var _matieres := {}


static func stats(emplacement: String, n: int) -> Dictionary:
	match emplacement:
		"tete": return {"defense": 3 * n, "garde": 4 * n}
		"torse": return {"defense": 5 * n + 2, "vie": 8 * n, "vitesse": -0.01 * n}
		"jambes": return {"defense": 3 * n + 2, "vitesse": -0.005 * n}
		"pieds": return {"defense": 2 * n + 1, "vitesse": 0.02 * n}
		"mains": return {"defense": 2 * n, "degats_arme": 2 * n}
	return {}


## Pose les pièces d'armure portées : « pieces » = emplacement → série.
static func habiller(perso: Node3D, pieces: Dictionary) -> void:
	for emplacement in pieces:
		var serie: String = pieces[emplacement]
		if emplacement == "tete":
			_casque(perso.squelette, serie)
			continue
		for plaque in _plaques(emplacement, serie):
			_poser(perso, plaque, serie)


# --- Les plaques -----------------------------------------------------------------

## Zone d'une plaque, dans le corps au repos (bras écartés, mètres) : « axe » torse / bras / jambe ;
## « de » et « a » = début et fin le long de l'axe (hauteur, ou distance au milieu pour les bras) ;
## « sol » = écart avec le corps ; « devant » = de combien le bas (ou le haut) descend au milieu.
static func _plaques(emplacement: String, serie: String) -> Array:
	var m := {"cloute": "cloute", "maille": "maille", "plate": "acier", "amiral": "amiral", "mythril": "mythril", "orichalque": "orichalque"}[serie] as String
	var dur := serie in ["plate", "amiral", "mythril", "orichalque"]
	match emplacement:
		"torse":
			var p := []
			match serie:
				"cloute":
					p = [{"axe": "torse", "de": 1.03, "a": 1.47, "sol": 0.013, "large": 0.185, "pointe": 0.0, "m": m},
						{"axe": "bras", "de": 0.165, "a": 0.27, "sol": 0.02, "dessus": true, "m": m},
						{"axe": "bassin", "de": 0.86, "a": 1.05, "sol": 0.02, "m": m},
						{"axe": "bassin", "de": 0.995, "a": 1.045, "sol": 0.03, "m": "cuir"}]
				"maille":
					p = [{"axe": "torse", "de": 1.0, "a": 1.485, "sol": 0.01, "large": 0.19, "m": m},
						{"axe": "bras", "de": 0.17, "a": 0.36, "sol": 0.011, "m": m},
						{"axe": "bras", "de": 0.3, "a": 0.56, "sol": 0.006, "m": "matelas"},
						{"axe": "bassin", "de": 0.82, "a": 1.05, "sol": 0.02, "m": m},
						{"axe": "bassin", "de": 0.995, "a": 1.04, "sol": 0.031, "m": "cuir"}]
				_:
					p = [{"axe": "torse", "de": 1.095, "a": 1.475, "sol": 0.021, "large": 0.165, "arete": 0.02, "m": m},
						{"axe": "torse", "de": 0.99, "a": 1.15, "sol": 0.016, "large": 0.3, "arete": 0.012, "m": m},
						{"axe": "bassin", "de": 0.955, "a": 1.045, "sol": 0.021, "m": m},
						{"axe": "bassin", "de": 0.905, "a": 0.985, "sol": 0.028, "m": m},
						{"axe": "bassin", "de": 0.85, "a": 0.93, "sol": 0.035, "m": m},
						{"axe": "bras", "de": 0.14, "a": 0.56, "sol": 0.006, "m": "matelas"},
						{"axe": "bras", "de": 0.145, "a": 0.225, "sol": 0.034, "dessus": true, "m": m},
						{"axe": "bras", "de": 0.21, "a": 0.265, "sol": 0.025, "dessus": true, "m": m},
						{"axe": "bras", "de": 0.25, "a": 0.305, "sol": 0.017, "dessus": true, "m": m}]
			return p
		"mains":
			var p := [{"axe": "bras", "de": 0.40, "a": 0.575, "sol": 0.012, "m": m}]
			if dur:
				p.append({"axe": "bras", "de": 0.33, "a": 0.385, "sol": 0.02, "m": m})
				p.append({"axe": "bras", "de": 0.555, "a": 0.6, "sol": 0.019, "m": m})
				p.append({"axe": "bras", "de": 0.585, "a": 0.68, "sol": 0.01, "dessus": true, "m": m})
			elif serie == "maille":
				p[0]["de"] = 0.33
				p.append({"axe": "bras", "de": 0.545, "a": 0.58, "sol": 0.017, "m": "cuir"})
			else:
				for x in [0.42, 0.54]:
					p.append({"axe": "bras", "de": x, "a": x + 0.018, "sol": 0.017, "m": "cuir"})
			return p
		"jambes":
			match serie:
				"cloute":
					return [{"axe": "jambe", "de": 0.58, "a": 0.86, "sol": 0.014, "dehors": true, "m": m},
						{"axe": "jambe", "de": 0.47, "a": 0.56, "sol": 0.018, "dehors": true, "m": "cuir"}]
				"maille":
					return [{"axe": "jambe", "de": 0.3, "a": 0.9, "sol": 0.01, "m": m},
						{"axe": "jambe", "de": 0.47, "a": 0.56, "sol": 0.02, "dehors": true, "m": "acier"}]
			return [{"axe": "jambe", "de": 0.75, "a": 0.9, "sol": 0.024, "dehors": true, "m": m},
				{"axe": "jambe", "de": 0.58, "a": 0.77, "sol": 0.016, "dehors": true, "m": m},
				{"axe": "jambe", "de": 0.465, "a": 0.565, "sol": 0.028, "dehors": true, "m": m},
				{"axe": "jambe", "de": 0.41, "a": 0.48, "sol": 0.018, "dehors": true, "m": m}]
		"pieds":
			var p := [{"axe": "jambe", "de": 0.11, "a": 0.4, "sol": 0.017, "dehors": serie != "maille", "m": m},
				{"axe": "pied", "de": 0.035, "a": 0.2, "sol": 0.01, "m": m}]
			if serie == "maille":
				p[0]["sol"] = 0.014
				p.append({"axe": "jambe", "de": 0.36, "a": 0.385, "sol": 0.022, "m": "cuir"})
			return p
	return []


static func _poser(perso: Node3D, plaque: Dictionary, _serie: String) -> void:
	var partie := {"torse": "Body", "bras": "Body", "bassin": "Legs", "jambe": "Legs", "pied": "Feet"}[plaque["axe"]] as String
	var parties := [partie]
	# Une botte haute couvre le bas de la jambe : la jambière se taille sur les deux.
	if plaque["axe"] == "jambe" and float(plaque["de"]) < 0.4:
		parties.append("Feet")
	var sq: Skeleton3D = perso.squelette
	var sources: Array = perso._parties_du_corps().filter(func(m): return perso._partie_de(String(m.name)) in parties)
	if sources.is_empty():
		return
	var cle := str(sources.map(func(m): return m.mesh.get_rid().get_id())) + str(plaque)
	if not _coques.has(cle):
		_coques[cle] = _tailler(sources.map(func(m): return m.mesh), plaque)
	var maillage: ArrayMesh = _coques[cle]
	if maillage == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Habit_Plaque_1"
	mi.mesh = maillage
	mi.material_override = matiere(plaque["m"])
	sq.add_child(mi, true)
	mi.skin = sources[0].skin
	mi.skeleton = NodePath("..")


## Distance (m) au bord de la plaque : positive dedans, négative dehors.
static func _bord(p: Vector3, q: Dictionary) -> float:
	var axe: String = q["axe"]
	var v := absf(p.x) if axe == "bras" else p.y
	var d := minf(v - float(q["de"]), float(q["a"]) - v)
	match axe:
		"torse":
			d = minf(d, float(q["large"]) - absf(p.x))
			if q["a"] > 1.4:
				# Encolure : un creux rond autour du cou, plus profond devant.
				var creux := 0.082 if p.z > 0.03 else 0.075
				d = minf(d, Vector3(p.x, (p.y - 1.49) * 0.9, 0.0).length() - creux)
				# Emmanchure : la plaque se rétrécit vers l'épaule.
				if p.y > 1.28:
					d = minf(d, 0.165 - absf(p.x) + (0.03 if q["m"] in ["maille", "cloute"] else 0.0))
			if q.get("arete", 0.0) > 0.0 and p.z > 0.0:
				d = minf(d, p.y - float(q["de"]) + 0.028 * maxf(0.0, 1.0 - absf(p.x) / 0.1) - 0.028)
		"bras":
			if q.get("dessus", false):
				d = minf(d, p.y - 1.375)
		"jambe":
			if q.get("dehors", false):
				var a := atan2(p.x * signf(p.x) - 0.1, p.z - 0.02)
				d = minf(d, (deg_to_rad(105.0) - absf(wrapf(a - 0.35, -PI, PI))) * 0.075)
	return d


## Coordonnées en mètres, pour que mailles et clous gardent leur taille.
static func _uv(p: Vector3, axe: String) -> Vector2:
	match axe:
		"torse", "bassin": return Vector2(atan2(p.x, p.z - 0.03) * 0.15, p.y)
		"bras": return Vector2(atan2(p.z + 0.0, p.y - 1.4) * 0.05, absf(p.x))
		"pied": return Vector2(p.x, p.z)
	return Vector2(atan2(absf(p.x) - 0.1, p.z - 0.02) * 0.075, p.y)


static func _tailler(maillages: Array, q: Dictionary) -> ArrayMesh:
	var axe: String = q["axe"]
	var numeros := {}
	var points: Array[Vector3] = []
	var os: Array = []
	var poids: Array = []
	var triangles := PackedInt32Array()
	var par_sommet := 4
	for m in maillages:
		for s in m.get_surface_count():
			var t: Array = m.surface_get_arrays(s)
			var pos: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
			var ind: PackedInt32Array = t[Mesh.ARRAY_INDEX] if t[Mesh.ARRAY_INDEX] else PackedInt32Array(range(pos.size()))
			var b = t[Mesh.ARRAY_BONES]
			var w = t[Mesh.ARRAY_WEIGHTS]
			var n := int(b.size() / pos.size())
			var ou := PackedInt32Array()
			ou.resize(pos.size())
			for i in pos.size():
				var p := pos[i]
				ou[i] = -1
				if _bord(p, q) < -0.06:
					continue
				var cle := Vector3i((p * 2000.0).round())
				if not numeros.has(cle):
					numeros[cle] = points.size()
					points.append(p)
					# Quatre os suffisent (les plus lourds d'abord dans les modèles importés).
					os.append(PackedInt32Array([b[i * n], b[i * n + 1], b[i * n + 2], b[i * n + 3]]))
					var total: float = maxf(w[i * n] + w[i * n + 1] + w[i * n + 2] + w[i * n + 3], 0.001)
					poids.append(PackedFloat32Array([w[i * n] / total, w[i * n + 1] / total, w[i * n + 2] / total, w[i * n + 3] / total]))
				ou[i] = numeros[cle]
			for k in range(0, ind.size(), 3):
				var a := ou[ind[k]]
				var c := ou[ind[k + 1]]
				var e := ou[ind[k + 2]]
				if a >= 0 and c >= 0 and e >= 0 and a != c and c != e and a != e:
					triangles.append_array([a, c, e])
	if triangles.is_empty():
		return null
	# Lissage : une plaque de métal n'a pas les plis du tissu.
	var lisse := PackedVector3Array(points)
	var passes := 5 if q["m"] in ["maille", "cloute"] else 12
	for passe in passes:
		var somme := PackedVector3Array()
		var compte := PackedInt32Array()
		somme.resize(points.size())
		compte.resize(points.size())
		for k in range(0, triangles.size(), 3):
			var a := triangles[k]
			var c := triangles[k + 1]
			var e := triangles[k + 2]
			somme[a] += lisse[c] + lisse[e]
			somme[c] += lisse[a] + lisse[e]
			somme[e] += lisse[a] + lisse[c]
			compte[a] += 2
			compte[c] += 2
			compte[e] += 2
		for i in points.size():
			if compte[i] > 0:
				lisse[i] = lisse[i].lerp(somme[i] / compte[i], 0.6)
	var normales := _normales(lisse, triangles)
	var sol := float(q["sol"])
	var arete := float(q.get("arete", 0.0))
	var dehors := PackedVector3Array()
	var dedans := PackedVector3Array()
	dehors.resize(points.size())
	dedans.resize(points.size())
	for i in points.size():
		var depasse := maxf(0.0, (points[i] - lisse[i]).dot(normales[i]) - sol * 0.5)
		var p := lisse[i] + normales[i] * (sol + depasse)
		if arete > 0.0 and normales[i].z > 0.0:
			# Pli central de la cuirasse.
			p.z += arete * maxf(0.0, 1.0 - absf(p.x) / 0.11) * smoothstep(1.46, 1.3, points[i].y)
		dehors[i] = p
		dedans[i] = lisse[i] + normales[i] * sol * 0.2
	normales = _normales(dehors, triangles)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(0, triangles.size(), 3):
		_couper(st, [triangles[k], triangles[k + 1], triangles[k + 2]], points, dehors, dedans, normales, os, poids, q)
	var brut := st.commit()
	if brut.get_surface_count() == 0:
		return null
	st.create_from(brut, 0)
	st.generate_tangents()
	return st.commit()


static func _normales(p: PackedVector3Array, triangles: PackedInt32Array) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(p.size())
	for k in range(0, triangles.size(), 3):
		var a := p[triangles[k]]
		var c := (p[triangles[k + 2]] - a).cross(p[triangles[k + 1]] - a)
		for j in 3:
			n[triangles[k + j]] += c
	for i in n.size():
		n[i] = n[i].normalized()
	return n


## Garde la part du triangle qui est dans la plaque ; le long de la coupe, une tranche donne son épaisseur au métal.
static func _couper(st: SurfaceTool, tri: Array, points: Array[Vector3], dehors: PackedVector3Array, dedans: PackedVector3Array,
		normales: PackedVector3Array, os: Array, poids: Array, q: Dictionary) -> void:
	var f := [_bord(points[tri[0]], q), _bord(points[tri[1]], q), _bord(points[tri[2]], q)]
	if f[0] <= 0.0 and f[1] <= 0.0 and f[2] <= 0.0:
		return
	var forme := []
	for j in 3:
		var a: int = tri[j]
		var b: int = tri[(j + 1) % 3]
		var fa: float = f[j]
		var fb: float = f[(j + 1) % 3]
		if fa > 0.0:
			forme.append([dehors[a], dedans[a], normales[a], points[a], fa, a, false])
		if (fa > 0.0) != (fb > 0.0):
			var t := fa / (fa - fb)
			forme.append([dehors[a].lerp(dehors[b], t), dedans[a].lerp(dedans[b], t), normales[a].lerp(normales[b], t).normalized(),
				points[a].lerp(points[b], t), 0.0, a if t < 0.5 else b, true])
	var repere := _uv(forme[0][3], q["axe"])
	for k in range(1, forme.size() - 1):
		for s in [forme[0], forme[k], forme[k + 1]]:
			_sommet(st, s, s[0], s[2], repere, os, poids, q)
	for k in forme.size():
		var a: Array = forme[k]
		var b: Array = forme[(k + 1) % forme.size()]
		if a[6] and b[6]:
			var n: Vector3 = (b[0] - a[0]).cross(a[2]).normalized()
			for s in [[a, 0], [a, 1], [b, 0], [b, 0], [a, 1], [b, 1]]:
				_sommet(st, s[0], s[0][s[1]], n, repere, os, poids, q)


static func _sommet(st: SurfaceTool, s: Array, p: Vector3, n: Vector3, repere: Vector2, os: Array, poids: Array, q: Dictionary) -> void:
	var uv := _uv(s[3], q["axe"])
	var tour := TAU * {"torse": 0.15, "bassin": 0.15, "bras": 0.05, "jambe": 0.075, "pied": 0.0}[q["axe"]] as float
	if tour > 0.0:
		uv.x = repere.x + wrapf(uv.x - repere.x, -tour / 2.0, tour / 2.0)
	st.set_uv(uv)
	st.set_uv2(Vector2(s[4], 0.0))
	st.set_normal(n)
	st.set_bones(os[s[5]])
	st.set_weights(poids[s[5]])
	st.add_vertex(p)


# --- Matières --------------------------------------------------------------------

static func matiere(nom: String) -> ShaderMaterial:
	if not _matieres.has(nom):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/armure.gdshader")
		var r: Array = {
			"cloute": [0, CUIR, Color(0.6, 0.55, 0.45)], "maille": [1, ACIER * 0.9, ACIER * 0.9],
			"acier": [2, ACIER, ACIER * 0.8], "amiral": [2, ACIER_BLEU, LAITON], "mythril": [2, Color(0.5, 0.7, 0.8), Color(0.75, 0.88, 0.95)], "orichalque": [2, Color(0.72, 0.2, 0.09), Color(0.95, 0.66, 0.25)], "cuir": [3, CUIR * 0.7, CUIR * 0.7], "matelas": [4, Color(0.2, 0.17, 0.15), Color.BLACK],
			"laiton": [2, LAITON, LAITON]}[nom]
		m.set_shader_parameter("genre", r[0])
		m.set_shader_parameter("couleur", r[1])
		m.set_shader_parameter("bordure", r[2])
		_matieres[nom] = m
	return _matieres[nom]


# --- Casques ---------------------------------------------------------------------

## Forme tournée autour de la tête : profil = [rayon, hauteur] de bas en haut ; retouche(angle, v, point) déforme.
## angle 0 = devant. « ouvert » : angle (radians) laissé libre devant.
static func _tourner(profil: Array, retouche := Callable(), ouvert := 0.0, bord := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cotes := 48
	var long := 0.0
	for j in profil.size():
		if j > 0:
			long += Vector2(profil[j][0], profil[j][1]).distance_to(Vector2(profil[j - 1][0], profil[j - 1][1]))
		for i in cotes + 1:
			var a := lerpf(ouvert, TAU - ouvert, float(i) / cotes)
			var r: float = profil[j][0]
			var p := Vector3(sin(a) * r * 0.94, profil[j][1], cos(a) * r * 1.08)
			if retouche.is_valid():
				p = retouche.call(a, float(j) / (profil.size() - 1), p)
			st.set_uv(Vector2(a * 0.13, long))
			var d := long
			if ouvert > 0.0:
				d = minf(d, (minf(a, TAU - a) - ouvert) * r)
			st.set_uv2(Vector2(d if bord > 0.0 else 1.0, 0.0))
			st.add_vertex(p)
	for j in profil.size() - 1:
		for i in cotes:
			var k := j * (cotes + 1) + i
			for c in [0, 1, cotes + 1, 1, cotes + 2, cotes + 1]:
				st.add_index(k + c)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _sur_tete(sq: Skeleton3D, maillage: Mesh, m: Material, ou := Vector3.ZERO, tourne := Vector3.ZERO) -> void:
	preload("res://scripts/habillage.gd")._pres_de(sq, "Head", maillage, m, Vector3(0, 0.143, 0.004) + ou, tourne)


## Profil d'une calotte de rayon r et de hauteur h, à partir du bord.
static func _calotte(r: float, h: float, debut := 0.0) -> Array:
	var p := []
	for i in 11:
		var a := PI / 2.0 * i / 10.0
		p.append([maxf(r * cos(a), 0.0005), debut + h * sin(a)])
	return p


## Sous un casque, on retire le haut du crâne et des cheveux : rien ne dépasse du métal.
## À appeler après avoir posé la tête (apparence.gd) ; « casque » faux : la tête redevient entière.
static func ecreter(perso: Node3D, casque: bool) -> void:
	for mi in perso._parties_du_corps():
		if perso._partie_de(String(mi.name)) != "Head":
			continue
		if mi.has_meta("entier"):
			mi.mesh = mi.get_meta("entier")
		if not casque:
			continue
		var origine: ArrayMesh = mi.mesh
		mi.set_meta("entier", origine)
		var cle := "crane%d" % origine.get_rid().get_id()
		if not _coques.has(cle):
			var coupe := ArrayMesh.new()
			for s in origine.get_surface_count():
				var t: Array = origine.surface_get_arrays(s)
				var pos: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
				var garde := PackedInt32Array()
				var ind: PackedInt32Array = t[Mesh.ARRAY_INDEX]
				for k in range(0, ind.size(), 3):
					if minf(pos[ind[k]].y, minf(pos[ind[k + 1]].y, pos[ind[k + 2]].y)) < COUPE_CRANE:
						garde.append_array([ind[k], ind[k + 1], ind[k + 2]])
				t[Mesh.ARRAY_INDEX] = garde if not garde.is_empty() else PackedInt32Array([0, 0, 0])
				coupe.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t, [], {}, origine.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				coupe.surface_set_material(s, origine.surface_get_material(s))
				coupe.surface_set_name(s, origine.surface_get_name(s))
			_coques[cle] = coupe
		mi.mesh = _coques[cle]


static func _casque(sq: Skeleton3D, serie: String) -> void:
	var crete := func(force: float) -> Callable:
		return func(_a: float, _v: float, p: Vector3) -> Vector3:
			p.y += force * exp(-pow(p.x / 0.02, 2.0)) * smoothstep(0.02, 0.1, p.y)
			return p
	match serie:
		"cloute":
			_sur_tete(sq, _tourner(_calotte(0.14, 0.155)), matiere("cloute"))
			_sur_tete(sq, _tourner([[0.142, -0.012], [0.147, 0.0], [0.147, 0.022], [0.142, 0.034]], Callable(), 0.0, 0.0), matiere("acier"))
			_sur_tete(sq, _tourner([[0.118, -0.12], [0.128, -0.06], [0.14, 0.0]], Callable(), 1.15), matiere("cloute"))
		"maille":
			_sur_tete(sq, _tourner(_calotte(0.138, 0.15), Callable(), 0.0, 0.0), matiere("maille"))
			_sur_tete(sq, _tourner([[0.185, -0.25], [0.15, -0.215], [0.118, -0.175], [0.122, -0.1], [0.134, -0.03], [0.138, 0.002]],
				func(a: float, v: float, p: Vector3) -> Vector3:
					# Le bas retombe sur les épaules, plus large de côté.
					p.x *= 1.0 + 0.12 * (1.0 - v)
					return p, 0.95), matiere("maille"))
			_sur_tete(sq, _tourner([[0.142, 0.0], [0.146, 0.008], [0.146, 0.024], [0.142, 0.032]], Callable(), 0.0, 0.0), matiere("cuir"))
		"plate", "mythril":
			var bord := func(a: float, v: float, p: Vector3) -> Vector3:
				# Bord relevé devant et derrière, comme une coque de barque.
				p.y += (1.0 - v) * (0.035 * pow(absf(cos(a)), 3.0) - 0.022)
				p.z *= 1.0 + 0.16 * (1.0 - v)
				return p
			_sur_tete(sq, _tourner(_calotte(0.143, 0.175), crete.call(0.03)), matiere("mythril" if serie == "mythril" else "acier"))
			_sur_tete(sq, _tourner([[0.215, 0.0], [0.19, 0.012], [0.16, 0.016], [0.143, 0.02]], bord), matiere("mythril" if serie == "mythril" else "acier"))
			_sur_tete(sq, _tourner([[0.21, -0.004], [0.143, 0.012]], bord, 0.0, 0.0), _double(matiere("mythril" if serie == "mythril" else "acier")))
			_sur_tete(sq, _tourner([[0.146, 0.018], [0.149, 0.026], [0.146, 0.034]], Callable(), 0.0, 0.0), matiere("laiton"))
		"amiral", "orichalque":
			_sur_tete(sq, _tourner(_calotte(0.145, 0.17), crete.call(0.035)), matiere(serie))
			# Couvre-nuque et joues, d'une seule pièce.
			_sur_tete(sq, _tourner([[0.165, -0.15], [0.142, -0.11], [0.136, -0.05], [0.145, 0.004]],
				func(a: float, v: float, p: Vector3) -> Vector3:
					p.y += 0.05 * (1.0 - v) * maxf(0.0, cos(a) + 0.4)
					return p, 1.0), _double(matiere(serie)))
			_sur_tete(sq, _tourner([[0.147, 0.0], [0.153, 0.008], [0.153, 0.024], [0.147, 0.032]], Callable(), 0.0, 0.0), matiere("laiton"))
			# Visière courte.
			_sur_tete(sq, _tourner([[0.2, -0.012], [0.175, 0.004], [0.148, 0.012]], func(a: float, v: float, p: Vector3) -> Vector3:
				var k := smoothstep(0.1, 0.8, cos(a))
				return Vector3(p.x, p.y, p.z) if k > 0.99 else p.lerp(Vector3(sin(a) * 0.139, 0.012, cos(a) * 0.16), 1.0 - k)), _double(matiere(serie)))
			_cimier(sq)


## Même matière, visible des deux côtés (bords et joues).
static func _double(m: ShaderMaterial) -> ShaderMaterial:
	var nom := "double_%d" % m.get_instance_id()
	if not _matieres.has(nom):
		var d: ShaderMaterial = m.duplicate()
		d.shader = preload("res://scripts/armure_double.gdshader")
		_matieres[nom] = d
	return _matieres[nom]


## Cimier de crins rouges, du front à la nuque.
static func _cimier(sq: Skeleton3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := RandomNumberGenerator.new()
	g.seed = 7
	for i in 260:
		var t := g.randf()
		var a := lerpf(-0.75, 1.9, t)
		var base := Vector3(g.randf_range(-0.012, 0.012), 0.012 + cos(a) * 0.175, -sin(a) * 0.155)
		var dir := Vector3(g.randf_range(-0.22, 0.22), cos(a), -sin(a) - 0.35).normalized()
		var long := g.randf_range(0.075, 0.1) * (0.75 + 0.5 * sin(PI * t))
		var cote := Vector3(g.randf_range(-1, 1), 0, g.randf_range(-1, 1)).normalized() * 0.0035
		var bout := base + dir * long + Vector3(0, -0.018, -0.02)
		var milieu := base + dir * long * 0.6
		for p in [base - cote, base + cote, milieu - cote, milieu - cote, base + cote, milieu + cote, milieu - cote, milieu + cote, bout]:
			st.set_normal((Vector3(p.x * 9.0, 0.6, 0.0) + dir).normalized())
			st.add_vertex(p)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.05, 0.05)
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sur_tete(sq, st.commit(), m)
