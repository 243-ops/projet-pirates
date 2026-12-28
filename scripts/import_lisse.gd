@tool
extends EditorScenePostImport
## Lisse les personnages au moment de l'import (voir « import_script » dans les fichiers .gltf.import) :
## - les facettes disparaissent (lumière continue) et chaque triangle est découpé en suivant la courbe ;
## - UV = tissu à l'échelle réelle (en mètres), UV2 = grands plis enroulés autour du tronc et des membres ;
## - couleur des points = creux assombris (plis, cou, aisselles).
## Les noms, les matières et le squelette ne changent pas.

## Angle (degrés) au-delà duquel une arête reste vive.
const ANGLE_TISSU := 72.0
const ANGLE_PEAU := 130.0
const ANGLE_METAL := 42.0
## En dessous de ce nombre de triangles, une partie est découpée deux fois (têtes, mains, chaussures).
const PETITE_PARTIE := 1300
## Force du bombé entre deux points (0 = plat).
const BOMBE := 0.8


func _post_import(scene: Node) -> Object:
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is ArrayMesh and m.skin != null:
			m.mesh = lisser(m.mesh)
	return scene


static func _angle(matiere: Material) -> float:
	var nom := matiere.resource_name.to_lower() if matiere else ""
	if nom.contains("skin"):
		return ANGLE_PEAU
	if nom.contains("metal") or nom.contains("gold"):
		return ANGLE_METAL
	return ANGLE_TISSU


static func _cle(p: Vector3) -> Vector3i:
	return Vector3i((p * 20000.0).round())


static func lisser(source: ArrayMesh) -> ArrayMesh:
	# Coins : une entrée par sommet de triangle, reliée à un point soudé (points à la même position).
	var points := PackedVector3Array()
	var numero := {}
	var coins := PackedInt32Array()
	var faces_surface := PackedInt32Array()
	var os: Array = []
	var poids: Array = []
	var cosinus: Array = []
	for s in source.get_surface_count():
		cosinus.append(cos(deg_to_rad(_angle(source.surface_get_material(s)))))
		var t := source.surface_get_arrays(s)
		var v: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = t[Mesh.ARRAY_INDEX]
		var par_point: int = t[Mesh.ARRAY_BONES].size() / v.size()
		var vers := PackedInt32Array()
		vers.resize(v.size())
		for i in v.size():
			var cle := _cle(v[i])
			if not numero.has(cle):
				numero[cle] = points.size()
				points.append(v[i])
				os.append(t[Mesh.ARRAY_BONES].slice(i * par_point, (i + 1) * par_point))
				poids.append(t[Mesh.ARRAY_WEIGHTS].slice(i * par_point, (i + 1) * par_point))
			vers[i] = numero[cle]
		for k in range(0, index.size(), 3):
			var a := vers[index[k]]
			var b := vers[index[k + 1]]
			var c := vers[index[k + 2]]
			if a == b or b == c or a == c:
				continue
			coins.append_array([a, b, c])
			faces_surface.append(s)
	var normales := _normales(points, coins, faces_surface, cosinus)
	var tours := 2 if faces_surface.size() < PETITE_PARTIE else 1
	for tour in tours:
		var r := _decouper(points, coins, faces_surface, normales, os, poids)
		points = r[0]
		coins = r[1]
		faces_surface = r[2]
		normales = r[3]
	return _assembler(source, points, coins, faces_surface, normales, os, poids)


## Normale de chaque coin : moyenne des faces voisines qui ne font pas un angle trop vif.
static func _normales(points: PackedVector3Array, coins: PackedInt32Array, faces_surface: PackedInt32Array, cosinus: Array) -> PackedVector3Array:
	var nf := faces_surface.size()
	var plan := PackedVector3Array()
	plan.resize(nf)
	var angles := PackedFloat32Array()
	angles.resize(nf * 3)
	var voisines: Array = []
	voisines.resize(points.size())
	for f in nf:
		var p := [points[coins[f * 3]], points[coins[f * 3 + 1]], points[coins[f * 3 + 2]]]
		# Godot tourne dans le sens des aiguilles d'une montre.
		plan[f] = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		for k in 3:
			angles[f * 3 + k] = (p[(k + 1) % 3] - p[k]).angle_to(p[(k + 2) % 3] - p[k])
			var i := coins[f * 3 + k]
			if voisines[i] == null:
				voisines[i] = PackedInt32Array()
			voisines[i].append(f * 3 + k)
	var sortie := PackedVector3Array()
	sortie.resize(nf * 3)
	for f in nf:
		var limite: float = cosinus[faces_surface[f]]
		for k in 3:
			var n := Vector3.ZERO
			for coin in voisines[coins[f * 3 + k]]:
				var g: int = coin / 3
				if faces_surface[g] == faces_surface[f] and plan[g].dot(plan[f]) >= limite:
					n += plan[g] * angles[coin]
			sortie[f * 3 + k] = n.normalized() if n.length() > 0.0001 else plan[f]
	return sortie


## Coupe chaque triangle en quatre ; le milieu des arêtes suit la courbe donnée par les normales.
static func _decouper(points: PackedVector3Array, coins: PackedInt32Array, faces_surface: PackedInt32Array,
		normales: PackedVector3Array, os: Array, poids: Array) -> Array:
	# Direction moyenne de chaque point ; nulle pour les toiles à deux faces, qui restent en place.
	var sens := PackedVector3Array()
	sens.resize(points.size())
	var nombre := PackedFloat32Array()
	nombre.resize(points.size())
	for c in coins.size():
		sens[coins[c]] += normales[c]
		nombre[coins[c]] += 1.0
	for i in points.size():
		var l := sens[i].length() / maxf(nombre[i], 1.0)
		sens[i] = sens[i].normalized() if l > 0.45 else Vector3.ZERO
	var milieux := {}
	var c2 := PackedInt32Array()
	var s2 := PackedInt32Array()
	var n2 := PackedVector3Array()
	for f in faces_surface.size():
		var i := [coins[f * 3], coins[f * 3 + 1], coins[f * 3 + 2]]
		var n := [normales[f * 3], normales[f * 3 + 1], normales[f * 3 + 2]]
		var m := [0, 0, 0]
		var nm := [n[0], n[0], n[0]]
		for k in 3:
			var a: int = i[k]
			var b: int = i[(k + 1) % 3]
			var cle := Vector2i(mini(a, b), maxi(a, b))
			if not milieux.has(cle):
				var e := points[b] - points[a]
				var p := (points[a] + points[b]) * 0.5
				var leve := (sens[b] * e.dot(sens[b]) - sens[a] * e.dot(sens[a])) * 0.25 * BOMBE
				milieux[cle] = points.size()
				points.append(p + leve.limit_length(e.length() * 0.16))
				var melange := _meler(os[a], poids[a], os[b], poids[b])
				os.append(melange[0])
				poids.append(melange[1])
			m[k] = milieux[cle]
			var somme: Vector3 = n[k] + n[(k + 1) % 3]
			nm[k] = somme.normalized() if somme.length() > 0.01 else n[k]
		c2.append_array([i[0], m[0], m[2], m[0], i[1], m[1], m[2], m[1], i[2], m[0], m[1], m[2]])
		n2.append_array([n[0], nm[0], nm[2], nm[0], n[1], nm[1], nm[2], nm[1], n[2], nm[0], nm[1], nm[2]])
		for k in 4:
			s2.append(faces_surface[f])
	return [points, c2, s2, n2]


static func _meler(os_a: Variant, poids_a: Variant, os_b: Variant, poids_b: Variant) -> Array:
	var total := {}
	for k in os_a.size():
		total[os_a[k]] = total.get(os_a[k], 0.0) + poids_a[k] * 0.5
	for k in os_b.size():
		total[os_b[k]] = total.get(os_b[k], 0.0) + poids_b[k] * 0.5
	var liste := total.keys()
	liste.sort_custom(func(x, y): return total[x] > total[y])
	var o := PackedInt32Array()
	var p := PackedFloat32Array()
	var somme := 0.0
	for k in os_a.size():
		o.append(liste[k] if k < liste.size() else 0)
		p.append(total[liste[k]] if k < liste.size() else 0.0)
		somme += p[k]
	for k in p.size():
		p[k] /= maxf(somme, 0.0001)
	return [o, p]


## Assombrit les creux : un point plus bas que ses voisins reçoit moins de lumière.
static func _creux(points: PackedVector3Array, coins: PackedInt32Array, normales: PackedVector3Array) -> PackedFloat32Array:
	var somme := PackedVector3Array()
	somme.resize(points.size())
	var n := PackedVector3Array()
	n.resize(points.size())
	var nombre := PackedFloat32Array()
	nombre.resize(points.size())
	for c in range(0, coins.size(), 3):
		for k in 3:
			var i := coins[c + k]
			somme[i] += points[coins[c + (k + 1) % 3]] + points[coins[c + (k + 2) % 3]]
			nombre[i] += 2.0
			n[i] += normales[c + k]
	var r := PackedFloat32Array()
	r.resize(points.size())
	for i in points.size():
		r[i] = clampf((somme[i] / maxf(nombre[i], 1.0) - points[i]).dot(n[i].normalized()) / 0.004, -0.35, 1.0)
	# Deux passes de flou pour éviter les taches.
	for passe in 2:
		var total := r.duplicate()
		var parts := PackedFloat32Array()
		parts.resize(points.size())
		parts.fill(1.0)
		for c in range(0, coins.size(), 3):
			for k in 3:
				var i := coins[c + k]
				total[i] += r[coins[c + (k + 1) % 3]] + r[coins[c + (k + 2) % 3]]
				parts[i] += 2.0
		for i in points.size():
			r[i] = total[i] / parts[i]
	return r


## Tissu : projection à plat selon la face, en mètres, toujours dans le même sens autour du corps.
static func _uv(p: Vector3, plan: Vector3) -> Vector2:
	var a := plan.abs()
	if a.y > a.x and a.y > a.z:
		return Vector2(p.x, p.z * signf(plan.y))
	if a.x > a.z:
		return Vector2(-p.z * signf(plan.x), -p.y)
	return Vector2(p.x * signf(plan.z), -p.y)


## Plis : enroulés autour du bras, de la jambe ou du tronc (1 tour = un nombre entier de motifs).
static func _uv2(p: Vector3, centre: Vector3, bras: Vector2, jambes: bool) -> Vector2:
	if not jambes and absf(centre.x) > 0.23 and centre.y > 1.1:
		return Vector2(p.x * 2.2, atan2(p.y - bras.x, p.z - bras.y) / TAU)
	# Pantalon : chaque jambe a son tour, la jonction tombe au milieu comme une vraie couture.
	var cx := signf(centre.x) * 0.1 if jambes else 0.0
	return Vector2(atan2(p.x - cx, p.z) / TAU, -p.y * 1.1)


static func _assembler(source: ArrayMesh, points: PackedVector3Array, coins: PackedInt32Array, faces_surface: PackedInt32Array,
		normales: PackedVector3Array, os: Array, poids: Array) -> ArrayMesh:
	var creux := _creux(points, coins, normales)
	var bras := Vector2.ZERO
	var nb := 0
	for p in points:
		if absf(p.x) > 0.3 and p.y > 1.1:
			bras += Vector2(p.y, p.z)
			nb += 1
	var jambes := source.get_aabb().end.y < 1.25
	bras = bras / nb if nb > 0 else Vector2(1.42, 0.0)
	# Là où deux matières se touchent (ourlet, col, ceinture), une fine ombre de contact.
	var couche := PackedInt32Array()
	couche.resize(points.size())
	for c in coins.size():
		couche[coins[c]] |= 1 << faces_surface[c / 3]
	var final := ImporterMesh.new()
	var boite := source.get_aabb()
	for s in source.get_surface_count():
		var nom := source.surface_get_material(s).resource_name.to_lower() if source.surface_get_material(s) else ""
		var meches := boite.position.y > 1.3 and ["hair", "moustache", "white", "pink", "red"].any(func(mot): return nom.contains(mot))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var par_point: int = os[0].size()
		if par_point == 8:
			st.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS)
		var vus := {}
		var suivant := 0
		for f in faces_surface.size():
			if faces_surface[f] != s:
				continue
			var p := [points[coins[f * 3]], points[coins[f * 3 + 1]], points[coins[f * 3 + 2]]]
			var plan: Vector3 = (normales[f * 3] + normales[f * 3 + 1] + normales[f * 3 + 2]).normalized()
			var centre: Vector3 = (p[0] + p[1] + p[2]) / 3.0
			var plis := [_uv2(p[0], centre, bras, jambes), _uv2(p[1], centre, bras, jambes), _uv2(p[2], centre, bras, jambes)]
			# Le tour complet ne doit pas revenir en arrière au milieu d'un triangle.
			var axe := 1 if not jambes and absf(centre.x) > 0.23 and centre.y > 1.1 else 0
			for k in [1, 2]:
				plis[k][axe] -= roundf(plis[k][axe] - plis[0][axe])
			var a_plat := [_uv(p[0], plan), _uv(p[1], plan), _uv(p[2], plan)]
			if meches:
				# Cheveux : les mèches partent du sommet du crâne et descendent.
				for k in 3:
					a_plat[k] = Vector2(atan2(p[k].x, p[k].z - 0.02) / TAU * 0.8, Vector2(p[k].x, p[k].z - 0.02).length() - p[k].y)
					if k > 0:
						a_plat[k].x -= roundf((a_plat[k].x - a_plat[0].x) / 0.8) * 0.8
			for k in 3:
				var i := coins[f * 3 + k]
				var n := normales[f * 3 + k]
				var uv: Vector2 = a_plat[k]
				var cle := [i, Vector3i((n * 60.0).round()), Vector2i((uv * 5000.0).round()), Vector2i((plis[k] * 2000.0).round())]
				if not vus.has(cle):
					vus[cle] = suivant
					suivant += 1
					var clair := 1.0 - 0.5 * maxf(creux[i], 0.0) - 0.12 * minf(creux[i], 0.0)
					if couche[i] & (couche[i] - 1) != 0:
						clair *= 0.72
					st.set_normal(n)
					st.set_uv(uv)
					st.set_uv2(plis[k])
					st.set_color(Color(minf(clair, 1.0), minf(clair, 1.0), minf(clair, 1.0)))
					st.set_bones(os[i])
					st.set_weights(poids[i])
					st.add_vertex(p[k])
				st.add_index(vus[cle])
		if suivant == 0:
			# Surface vide : on garde l'originale pour ne pas décaler les numéros.
			final.add_surface(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(s), [], {}, source.surface_get_material(s), source.surface_get_name(s))
			continue
		st.generate_tangents()
		var drapeaux := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if par_point == 8 else 0
		final.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, source.surface_get_material(s), source.surface_get_name(s), drapeaux)
	final.generate_lods(25.0, 60.0, [])
	var maille := final.get_mesh()
	maille.resource_name = source.resource_name
	return maille
