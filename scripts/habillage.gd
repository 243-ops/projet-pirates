extends RefCounted
## Rend visibles les objets équipés sur un personnage Quaternius modulaire
## (voir personnage_modele.gd) : chapeaux, gants, cape, bijoux et armes faits en code,
## parties du corps Quaternius pour le torse, les jambes et les pieds.
## Les positions sont données dans l'espace du squelette au repos (mètres, +Z = devant),
## puis converties pour suivre l'os (BoneAttachment3D « Habit_<os> »).

## Niveau de l'objet (0 à 5) → tenue Quaternius utilisée pour la partie du corps.
const PARTIES_PAR_NIVEAU := {
	"torse": ["Beach", "Casual_2", "Farmer", "Adventurer", "Adventurer", "King"],
	"jambes": ["Beach", "Casual_2", "Farmer", "Adventurer", "Adventurer", "King"],
	"pieds": ["Beach", "Beach", "Farmer", "Adventurer", "King", "King"],
}
## Même chose pour la silhouette féminine.
const PARTIES_FEMMES := {
	"torse": ["Casual", "Soldier", "Adventurer", "Adventurer", "Medieval", "Medieval"],
	"jambes": ["Punk", "Casual", "Worker", "Soldier", "Medieval", "Medieval"],
	"pieds": ["Formal", "Casual", "Worker", "Witch", "Medieval", "Medieval"],
}
const PARTIE_DU_CORPS := {"torse": "Body", "jambes": "Legs", "pieds": "Feet"}
const DOSSIER := "res://assets/corps/%s/"
const DOSSIER_ARMES := "res://assets/quaternius/pirate-kit/"
## Armes du pack pirate par niveau (0 et 1 : bâton et gourdin faits en code).
const ARMES := ["", "", "Weapon_Dagger", "Weapon_Cutlass", "Weapon_Sword_1", "Weapon_Sword_2"]
const Armures := preload("res://scripts/armures.gd")
const Matieres := preload("res://scripts/matieres.gd")
const OR := Color(1.0, 0.78, 0.25)
## Couleurs propres à chaque niveau (sauf objet teint) : chapeaux, gants, capes.
const COULEURS := {
	"tete": [Color.WHITE, Color(0.7, 0.15, 0.12), Color(0.45, 0.3, 0.18), Color(0.16, 0.2, 0.38), Color(0.13, 0.11, 0.1), Color(0.1, 0.08, 0.07)],
	"mains": [Color.WHITE, Color(0.92, 0.9, 0.82), Color(0.42, 0.27, 0.15), Color(0.45, 0.45, 0.5), Color(0.9, 0.88, 0.82), OR],
	"cape": [Color.WHITE, Color(0.88, 0.84, 0.72), Color(0.42, 0.27, 0.15), Color(0.95, 0.78, 0.2), Color(0.25, 0.2, 0.5), Color(0.55, 0.06, 0.08)],
}


## e : emplacement → id d'objet (GameState.equipes). objets : script objets.gd.
static func appliquer(perso: Node3D, e: Dictionary, objets, silhouette := "hommes") -> void:
	var sq: Skeleton3D = perso.squelette
	for enfant in sq.get_children():
		if String(enfant.name).begins_with("Habit_"):
			sq.remove_child(enfant)
			enfant.queue_free()
	perso.retirer_chapeau()
	var armures := {}
	for emplacement in Armures.EMPLACEMENTS:
		var serie: String = objets.infos(e.get(emplacement, "")).get("serie", "")
		if serie != "" and serie != "couronne":
			armures[emplacement] = serie
	var parties: Dictionary = PARTIES_FEMMES if silhouette == "femmes" else PARTIES_PAR_NIVEAU
	for emplacement in ["torse", "jambes", "pieds"]:
		var infos: Dictionary = objets.infos(e.get(emplacement, ""))
		var n: int = clampi(infos.get("niveau", 0), 0, 5)
		var partie: String = PARTIE_DU_CORPS[emplacement]
		var habit: String = Armures.DESSOUS[silhouette][emplacement] if armures.has(emplacement) else parties[emplacement][n]
		perso.porter(partie, load(DOSSIER % silhouette + habit + ".glb"))
		var couleur: Color = infos.get("couleur", Color(0.85, 0.75, 0.65))
		if emplacement == "torse":
			perso.teindre(couleur)
		else:
			teindre_partie(perso, partie, couleur)
	var torse: Dictionary = objets.infos(e.get("torse", ""))
	if torse.get("niveau", 0) == 4 and not armures.has("torse"):
		accessoire(sq, silhouette, "Echarpe", Color(0.5, 0.09, 0.08))
	for emplacement in ["tete", "mains", "cape", "bijou"]:
		var infos: Dictionary = objets.infos(e.get(emplacement, ""))
		if infos.is_empty() or armures.has(emplacement):
			continue
		var n: int = clampi(infos.get("niveau", 1), 1, 5)
		var c: Color = infos.get("couleur", Color.WHITE)
		if COULEURS.has(emplacement) and String(e[emplacement]).get_slice_count("_") <= 2:
			c = COULEURS[emplacement][n]
		match emplacement:
			"tete":
				if infos.get("serie", "") == "couronne":
					couronner(sq, String(e["tete"]).get_slice("_", 2))
				else:
					_chapeau(sq, n, c, silhouette)
			"mains": _gants(sq, n, c, silhouette)
			"cape": _cape(sq, n, c)
			"bijou": _bijou(sq, n)
	Armures.habiller(perso, armures)
	var arme: Dictionary = objets.infos(e.get("arme", ""))
	_arme(perso, -1 if arme.is_empty() else clampi(arme.get("niveau", 0), 0, 5), arme.get("serie", ""))


## Multiplie la couleur des vêtements d'une partie (pas la peau).
static func teindre_partie(perso: Node3D, partie: String, couleur: Color) -> void:
	for maillage in perso._parties_du_corps():
		if perso._partie_de(String(maillage.name)) != partie:
			continue
		for i in maillage.mesh.get_surface_count():
			var matiere := maillage.mesh.surface_get_material(i) as StandardMaterial3D
			if matiere == null or matiere.resource_name.to_lower().contains("skin"):
				continue
			var copie: StandardMaterial3D = matiere.duplicate()
			copie.albedo_color = matiere.albedo_color * couleur.lightened(0.35)
			maillage.set_surface_override_material(i, copie)


# --- Construction --------------------------------------------------------------

static func _matiere(c: Color, metal := 0.0, rugosite := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rugosite
	return m


## Les accessoires de tête faits en code ont été dessinés pour un crâne plus gros : on les ramène au vrai.
const TETE := Vector3(0.84, 0.93, 0.84)


## Ajoute un maillage placé en espace squelette (au repos) qui suit l'os donné. 
## « exact » : la position est donnée dans l'espace des maillages du corps (voir liaison), au millimètre.
static func _poser(sq: Skeleton3D, os: String, maillage: Mesh, matiere: Material, t: Transform3D, exact := false) -> void:
	var i := sq.find_bone(os)
	if i < 0:
		return
	if os == "Head" and not exact:
		var o: Vector3 = sq.get_bone_global_rest(i).origin
		t = Transform3D(Basis.from_scale(TETE), o - TETE * o) * t
	var nom := "Habit_" + os.replace(".", "_")
	var attache: BoneAttachment3D = sq.get_node_or_null(nom)
	if attache == null:
		attache = BoneAttachment3D.new()
		attache.name = nom
		attache.bone_name = os
		sq.add_child(attache)
	var mi := MeshInstance3D.new()
	mi.mesh = maillage
	mi.material_override = matiere
	mi.transform = (liaison(sq, os).affine_inverse() if exact else sq.get_bone_global_rest(i).affine_inverse()) * t
	if matiere is ShaderMaterial:
		mi.set_meta("cape", true)
	attache.add_child(mi)


## Place de l'os dans l'espace où les maillages du corps ont été dessinés : elle diffère un peu de sa place au repos.
static func liaison(sq: Skeleton3D, os: String) -> Transform3D:
	var numero := sq.find_bone(os)
	for m in sq.get_children():
		if m is MeshInstance3D and m.skin:
			for k in m.skin.get_bind_count():
				if m.skin.get_bind_name(k) == os or (m.skin.get_bind_name(k) == &"" and m.skin.get_bind_bone(k) == numero):
					return m.skin.get_bind_pose(k).affine_inverse()
	return sq.get_bone_global_rest(numero)


## Comme _poser, mais la position est relative à l'origine de l'os (axes du squelette).
static func _pres_de(sq: Skeleton3D, os: String, maillage: Mesh, matiere: Material, decalage: Vector3, rotation_deg := Vector3.ZERO) -> void:
	var i := sq.find_bone(os)
	if i < 0:
		return
	var origine: Vector3 = sq.get_bone_global_rest(i).origin
	var b := Basis.from_euler(rotation_deg * PI / 180.0)
	_poser(sq, os, maillage, matiere, Transform3D(b, origine + decalage))


## Comme _poser, mais dans les axes de l'os (Y le long de l'os) : pour les mains et les bras.
static func _sur_os(sq: Skeleton3D, os: String, maillage: Mesh, matiere: Material, decalage: Vector3, echelle := Vector3.ONE) -> void:
	var i := sq.find_bone(os)
	if i < 0:
		return
	var repos: Transform3D = sq.get_bone_global_rest(i)
	var t := Transform3D(Basis.from_scale(echelle), decalage)
	_poser(sq, os, maillage, matiere, repos * t)


static func _cylindre(haut: float, bas: float, h: float, cotes := 20) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = haut
	m.bottom_radius = bas
	m.height = h
	m.radial_segments = cotes
	m.rings = 1
	return m


static func _sphere(r: float, h := -1.0, demi := false) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 if h < 0.0 else h
	m.is_hemisphere = demi
	m.radial_segments = 16
	m.rings = 8
	return m


static func _anneau(interieur: float, exterieur: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = interieur
	m.outer_radius = exterieur
	m.rings = 24
	m.ring_segments = 8
	return m


static func _boite(taille: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = taille
	return m


## Pièce taillée sur le corps (assets/corps/<sexe>/Accessoires.glb) : elle plie avec lui, comme un vêtement.
## c : couleur de l'étoffe principale ; l'or, les plumes et les rubans gardent la leur.
static func accessoire(sq: Skeleton3D, silhouette: String, nom: String, c := Color.WHITE) -> void:
	var scene: Node = (load(DOSSIER % silhouette + "Accessoires.glb") as PackedScene).instantiate()
	Matieres.personnage(scene)
	var m: MeshInstance3D = scene.find_child(nom, true, false)
	m.get_parent().remove_child(m)
	m.owner = null
	m.name = "Habit_" + nom
	sq.add_child(m)
	m.skeleton = NodePath("..")
	var principale := m.mesh.surface_get_material(0).resource_name
	for i in m.mesh.get_surface_count():
		var origine := m.mesh.surface_get_material(i) as StandardMaterial3D
		if origine.resource_name == principale and c != Color.WHITE:
			var copie: StandardMaterial3D = origine.duplicate()
			copie.albedo_color = c
			m.set_surface_override_material(i, copie)
	scene.free()


## 1 bandeau, 2 bonnet de cuir, 3 bonnet de marin, 4 tricorne, 5 chapeau de capitaine.
## Une couronne de royaume (scripts/joyaux.gd), posée juste au-dessus du front.
static func couronner(sq: Skeleton3D, sorte: String, tour := 0.0) -> void:
	var os := liaison(sq, "Head").origin
	var t := Transform3D(Basis(Vector3.RIGHT, -0.12) * Basis(Vector3.UP, tour), os + Vector3(0, 0.168, 0.0))
	for piece in preload("res://scripts/joyaux.gd").dessiner(sorte):
		_poser(sq, "Head", piece[0], piece[1], t, true)


static func _chapeau(sq: Skeleton3D, n: int, c: Color, silhouette := "hommes") -> void:
	accessoire(sq, silhouette, "Chapeau_%d" % n, c)


## 1 bandages, 2 gants de cuir, 3 mitaines, 4 gants d'escrime, 5 gantelets dorés.
static func _gants(sq: Skeleton3D, n: int, c: Color, silhouette := "hommes") -> void:
	accessoire(sq, silhouette, "Gants_%d" % n, c if n < 5 else Color.WHITE)


## Cape dans le dos, de plus en plus longue ; ciré avec col, capitaine avec bordure d'or.
static func _cape(sq: Skeleton3D, n: int, c: Color, galon := OR) -> void:
	var longueur: float = [0.0, 0.38, 0.75, 0.85, 1.0, 1.1][n]
	var ouverture: float = [0.0, 1.5, 1.15, 1.25, 1.1, 1.2][n]
	var tissu := _etoffe(c)
	_poser(sq, "Chest", _toile(longueur, ouverture, 0.0), tissu, Transform3D(Basis(), Vector3(0, 1.48, 0.04)))
	if n >= 3:
		_poser(sq, "Chest", _col(sq), tissu, Transform3D.IDENTITY, true)
	if n == 5:
		var bordure := _etoffe(galon, 0.8)
		_poser(sq, "Chest", _toile(longueur + 0.04, ouverture + 0.06, -0.01), bordure, Transform3D(Basis(), Vector3(0, 1.48, 0.04)))
		var devant := _dessus(sq, Vector3(0, 1.43, 0), Vector3.BACK)
		_poser(sq, "Chest", _cylindre(0.024, 0.027, 0.012, 24), _matiere(galon, 0.9, 0.25), Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0)), devant.get("position", Vector3(0, 1.43, 0.13)) + Vector3(0, 0, 0.014)), true)


static func _etoffe(c: Color, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/cape.gdshader")
	m.set_shader_parameter("couleur", c)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("tissu", Matieres.ETOFFES["laine"]["normale"])
	m.set_shader_parameter("plis", Matieres.PLIS_NORMALE)
	return m


## Col drapé de la cape : une écharpe d'étoffe plissée qui repose sur les épaules, tout autour du cou.
static func _col(sq: Skeleton3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 72
	var nv := 14
	var axes: Array[Vector3] = []
	var dirs: Array[Vector3] = []
	var loins := PackedFloat32Array()
	for j in nv + 1:
		var v := float(j) / nv
		for i in nu:
			var a := TAU * i / nu
			var devant := (1.0 - cos(a)) / 2.0
			var axe := Vector3(0, lerpf(1.555, 1.475, v) - 0.055 * devant * v, 0.0)
			var dir := Vector3(sin(a), lerpf(0.25, 1.0, v) * (1.0 - devant), -cos(a)).normalized()
			var r := _dessus(sq, axe, dir, lerpf(0.13, 0.17, v) + 0.12 * devant)
			axes.append(axe)
			dirs.append(dir)
			loins.append((r.get("position", axe + dir * 0.09) - axe).length())
	# L'étoffe est tendue : elle passe par-dessus les creux et les revers au lieu de les suivre.
	var tendu := PackedFloat32Array()
	for j in nv + 1:
		for i in nu:
			var haut := 0.0
			for dj in range(-2, 3):
				for di in range(-3, 4):
					haut = maxf(haut, loins[clampi(j + dj, 0, nv) * nu + posmod(i + di, nu)])
			tendu.append(haut)
	for j in nv + 1:
		var v := float(j) / nv
		for i in nu + 1:
			var a := TAU * i / nu
			var somme := 0.0
			for dj in range(-1, 2):
				for di in range(-2, 3):
					somme += tendu[clampi(j + dj, 0, nv) * nu + posmod(i + di, nu)]
			var pli := 0.0035 * sin(a * 9.0 + v * 7.0) + 0.0028 * sin(a * 5.0 - v * 15.0) + 0.0022 * sin(v * 22.0 + sin(a * 3.0) * 2.0)
			var gonfle := 0.016 * pow(sin(PI * clampf(v * 0.92 + 0.06, 0.0, 1.0)), 0.6)
			var n := j * nu + i % nu
			st.set_uv(Vector2(float(i) / nu * 1.4, v * 0.25))
			st.add_vertex(axes[n] + dirs[n] * (somme / 15.0 + 0.005 + gonfle + pli * sin(PI * v)))
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			for coin in [0, nu + 1, 1, 1, nu + 1, nu + 2]:
				st.add_index(k + coin)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Toile de cape : arc autour des épaules qui s'évase et part vers l'arrière en descendant.
static func _toile(longueur: float, ouverture: float, ecart: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 28
	var nv := 18
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var a := lerpf(-ouverture, ouverture, u)
			var r := lerpf(0.16, 0.3, v) + ecart
			var x := sin(a) * r
			var z := -cos(a) * r * 0.85 - v * v * 0.14 - ecart + 0.012 * sin(u * PI * 5.0) * v
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x, -v * longueur, z))
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			# L'endroit du tissu regarde dehors : sinon la cape se fait de l'ombre à elle-même (grain).
			for coin in [0, nu + 1, 1, 1, nu + 1, nu + 2]:
				st.add_index(k + coin)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Forme d'un corps habillé, pour poser un objet dessus par un rayon. mots : début du nom des matières gardées ("" = toutes).
static var _formes := {}


static func forme_de(m: MeshInstance3D, mot := "") -> TriangleMesh:
	var cle := "%d/%s" % [m.mesh.get_rid().get_id(), mot]
	if not _formes.has(cle):
		var points := PackedVector3Array()
		for s in m.mesh.get_surface_count():
			var matiere := m.mesh.surface_get_material(s)
			if mot != "" and matiere and not matiere.resource_name.begins_with(mot):
				continue
			var t: Array = m.mesh.surface_get_arrays(s)
			var pos: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
			for k in t[Mesh.ARRAY_INDEX]:
				points.append(pos[k] * 100.0)
		var f := TriangleMesh.new()
		f.create_from_faces(points)
		_formes[cle] = f
	return _formes[cle]


## Premier point touché par un rayon. (Les triangles sont plus petits que la tolérance de Godot : on calcule en centimètres.)
static func toucher(forme: TriangleMesh, depuis: Vector3, vers: Vector3) -> Dictionary:
	var r := forme.intersect_ray(depuis * 100.0, vers)
	if not r.is_empty():
		r["position"] = r["position"] / 100.0
	return r


## Point le plus en dehors du corps et des habits, sur le rayon qui part de « axe » (squelette au repos) vers « dir ».
static func _dessus(sq: Skeleton3D, axe: Vector3, dir: Vector3, loin := 0.5) -> Dictionary:
	var mieux := {}
	for m in sq.get_children():
		if m is MeshInstance3D and (String(m.name).ends_with("_Body") or String(m.name).ends_with("_Head")):
			var tete := String(m.name).ends_with("_Head")
			var r := toucher(forme_de(m, "Skin" if tete else ""), axe + dir * loin, -dir)
			if not r.is_empty() and (mieux.is_empty() or (r["position"] - axe).dot(dir) > (mieux["position"] - axe).dot(dir)):
				mieux = r
	return mieux


## Cordon ou chaîne qui retombe autour du cou et repose sur les habits. Rend les points, du dos au devant puis au dos.
static func _collier(sq: Skeleton3D, matiere: Material, creux: float, rayon: float) -> Array:
	var points := []
	for i in 49:
		var a := TAU * i / 48.0
		var devant := (1.0 - cos(a)) / 2.0
		var axe := Vector3(0, 1.515 - creux * pow(devant, 1.6), 0.0)
		# Sur les côtés, le cordon se pose sur la pente des épaules : on le cherche en biais, d'en haut.
		var dir := Vector3(sin(a), 1.0 - devant * devant, -cos(a)).normalized()
		var r := _dessus(sq, axe, dir, lerpf(0.16, 0.4, devant))
		points.append((r["position"] if not r.is_empty() else axe + dir * 0.075) + dir * rayon)
	for tour in 2:
		var lisse := points.duplicate()
		for i in range(1, 48):
			lisse[i] = (points[i - 1] + points[i] * 2.0 + points[i + 1]) / 4.0
		points = lisse
	_poser(sq, "Chest", _tube(points, rayon), matiere, Transform3D.IDENTITY, true)
	return points


static func _tube(points: Array, rayon: float, cotes := 6) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var t: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var x := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := x.cross(t)
		for j in cotes + 1:
			var n := x * cos(TAU * j / cotes) + y * sin(TAU * j / cotes)
			st.set_normal(n)
			st.add_vertex(points[i] + n * rayon)
	for i in points.size() - 1:
		for j in cotes:
			var k := i * (cotes + 1) + j
			for c in [0, 1, cotes + 1, 1, cotes + 2, cotes + 1]:
				st.add_index(k + c)
	return st.commit()


## 1 collier de coquillages, 2 bracelet de corail, 3 amulette de nacre, 4 anneau de perle, 5 médaillon d'or.
static func _bijou(sq: Skeleton3D, n: int) -> void:
	var cordon := _matiere(Color(0.3, 0.21, 0.12))
	var perle := _matiere(Color(0.97, 0.97, 1.0), 0.2, 0.1)
	match n:
		1:
			var p := _collier(sq, cordon, 0.05, 0.0018)
			for i in range(15, 34, 3):
				var taille := 0.011 + 0.004 * (1.0 - absf(i - 24) / 9.0)
				_poser(sq, "Chest", _sphere(taille, taille * 2.6), _matiere(Color(0.95, 0.9, 0.8), 0.0, 0.3), Transform3D(Basis.from_euler(Vector3(0.2, 0, (i - 24) * 0.05)), p[i] + Vector3(0, -taille * 1.1, 0.003)), true)
		2:
			var corail := _matiere(Color(0.85, 0.25, 0.2), 0.0, 0.4)
			for os in ["LowerArm.L", "LowerArm.R"]:
				for i in 16:
					var a := TAU * i / 16.0
					_sur_os(sq, os, _sphere(0.0065 + 0.0015 * (i % 2)), corail, Vector3(cos(a) * 0.036, 0.205, sin(a) * 0.032))
		3:
			var p := _collier(sq, cordon, 0.13, 0.0018)
			_poser(sq, "Chest", _sphere(0.021, 0.056), _matiere(Color(0.8, 0.92, 0.95), 0.35, 0.12), Transform3D(Basis.from_scale(Vector3(1, 1, 0.45)), p[24] + Vector3(0, -0.028, 0.006)), true)
			_poser(sq, "Chest", _anneau(0.004, 0.008), _matiere(OR, 0.9, 0.25), Transform3D(Basis(), p[24]), true)
		4:
			for os in ["Ring1.L"]:
				_sur_os(sq, os, _anneau(0.0085, 0.0115), _matiere(OR, 0.9, 0.25), Vector3(0, 0.022, 0))
				_sur_os(sq, os, _sphere(0.0055), perle, Vector3(0, 0.022, 0.012))
			for x in [-1.0, 1.0]:
				_poser(sq, "Head", _sphere(0.0065), perle, Transform3D(Basis(), liaison(sq, "Head").origin + LOBE * Vector3(x, 1, 1) + Vector3(0, -0.006, 0)), true)
		5:
			var p := _collier(sq, _matiere(OR, 0.9, 0.3), 0.15, 0.0026)
			var plat := Basis.from_euler(Vector3(PI / 2.0 - 0.15, 0, 0))
			_poser(sq, "Chest", _cylindre(0.028, 0.028, 0.006, 32), _matiere(OR, 0.95, 0.25), Transform3D(plat, p[24] + Vector3(0, -0.028, 0.004)), true)
			_poser(sq, "Chest", _anneau(0.024, 0.030), _matiere(OR.darkened(0.2), 0.95, 0.3), Transform3D(plat, p[24] + Vector3(0, -0.028, 0.006)), true)
			_poser(sq, "Chest", _sphere(0.010, 0.012), _matiere(Color(0.55, 0.03, 0.05), 0.1, 0.05), Transform3D(plat, p[24] + Vector3(0, -0.028, 0.007)), true)


## Lobe de l'oreille gauche, par rapport à l'os de la tête.
const LOBE := Vector3(0.078, 0.062, 0.0)

## Longueur réelle de chaque arme (m), par niveau.
const LONGUEURS := [0.95, 0.72, 0.46, 0.86, 0.95, 1.02]


## Arme en main droite : bâton noueux, gourdin clouté, puis armes du pack pirate.
## Remet en main l'arme portée (après un coup de pioche…).
static func rendre_arme(perso: Node3D, objets) -> void:
	var arme: Dictionary = objets.infos(GameState.equipes.get("arme", ""))
	_arme(perso, -1 if arme.is_empty() else clampi(arme.get("niveau", 0), 0, 5), arme.get("serie", ""))


static func _arme(perso: Node3D, n: int, metal := "") -> void:
	if metal != "":
		perso.tenir_objet(preload("res://scripts/armes.gd").forger(metal), 1.06)
	elif n < 0:
		perso.tenir(null)
	elif n >= 2:
		perso.tenir(load(DOSSIER_ARMES + ARMES[n] + ".gltf"), LONGUEURS[n])
	else:
		perso.tenir_objet(_baton() if n == 0 else _gourdin(), LONGUEURS[n])


## Bois veiné dont la couleur moyenne est « c » (la texture est sombre, on la compense).
static func _bois(c: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = _matiere(Color(c.r / 0.29, c.g / 0.255, c.b / 0.192), 0.0, 0.9)
	m.albedo_texture = preload("res://assets/materiaux/bois.tres").albedo_texture
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(3, 0.8, 3)
	return m


static func _piece(parent: Node3D, maillage: Mesh, matiere: Material, ou: Vector3, tourne := Vector3.ZERO, taille := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = maillage
	mi.material_override = matiere
	mi.transform = Transform3D(Basis.from_euler(tourne * PI / 180.0) * Basis.from_scale(taille), ou)
	parent.add_child(mi)


## Suite de tronçons le long de +Y : [hauteur, rayon, décalage x, décalage z].
static func _manche(objet: Node3D, matiere: Material, profil: Array) -> void:
	for k in profil.size() - 1:
		var a: Array = profil[k]
		var b: Array = profil[k + 1]
		var pa := Vector3(a[2], a[0], a[3])
		var pb := Vector3(b[2], b[0], b[3])
		var q := Quaternion(Vector3.UP, (pb - pa).normalized())
		_piece(objet, _cylindre(b[1], a[1], pa.distance_to(pb) + 0.004, 12), matiere, (pa + pb) / 2.0, q.get_euler() * 180.0 / PI)
		_piece(objet, _sphere(b[1]), matiere, pb)
	_piece(objet, _sphere(profil[0][1]), matiere, Vector3(profil[0][2], profil[0][0], profil[0][3]))


## Une branche ramassée sur la plage : un peu tordue, un nœud, une prise en ficelle.
static func _baton() -> Node3D:
	var objet := Node3D.new()
	var bois := _bois(Color(0.52, 0.4, 0.28))
	_manche(objet, bois, [[-0.16, 0.017, 0.004, 0.0], [0.08, 0.018, 0.0, 0.0], [0.3, 0.02, 0.008, 0.004], [0.5, 0.022, -0.006, 0.008], [0.68, 0.025, 0.006, 0.0], [0.78, 0.022, 0.016, -0.004]])
	_piece(objet, _cylindre(0.007, 0.012, 0.06, 8), bois, Vector3(0.026, 0.49, 0.008), Vector3(0, 0, -50))
	var ficelle := _matiere(Color(0.62, 0.52, 0.36), 0.0, 1.0)
	for k in 9:
		_piece(objet, _anneau(0.0145, 0.0215), ficelle, Vector3(0, -0.055 + 0.0135 * k, 0), Vector3(4, 0, 3))
	return objet


## Gourdin : manche fin gainé de cuir, tête épaisse cerclée de fer et cloutée.
static func _gourdin() -> Node3D:
	var objet := Node3D.new()
	var fer := _matiere(Color(0.36, 0.36, 0.4), 0.85, 0.4)
	_manche(objet, _bois(Color(0.4, 0.27, 0.17)), [[-0.12, 0.024, 0.0, 0.0], [-0.1, 0.018, 0.0, 0.0], [0.1, 0.019, 0.0, 0.0], [0.3, 0.036, 0.0, 0.0], [0.45, 0.05, 0.0, 0.0], [0.53, 0.046, 0.0, 0.0]])
	_piece(objet, _cylindre(0.021, 0.021, 0.15, 12), _matiere(Color(0.24, 0.14, 0.09)), Vector3.ZERO)
	for y in [0.31, 0.5]:
		_piece(objet, _cylindre(0.052 if y > 0.4 else 0.041, 0.053 if y > 0.4 else 0.038, 0.025, 16), fer, Vector3(0, y, 0))
	for k in 10:
		var a := TAU * k / 5.0 + (0.6 if k >= 5 else 0.0)
		_piece(objet, _sphere(0.009), fer, Vector3(cos(a) * 0.047, 0.38 if k < 5 else 0.44, sin(a) * 0.047))
	return objet
