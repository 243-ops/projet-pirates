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
const DOSSIER := "res://assets/quaternius/%s-modulaires/"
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
		if serie != "":
			armures[emplacement] = serie
	var parties: Dictionary = PARTIES_FEMMES if silhouette == "femmes" else PARTIES_PAR_NIVEAU
	for emplacement in ["torse", "jambes", "pieds"]:
		var infos: Dictionary = objets.infos(e.get(emplacement, ""))
		var n: int = clampi(infos.get("niveau", 0), 0, 5)
		var partie: String = PARTIE_DU_CORPS[emplacement]
		var habit: String = Armures.DESSOUS[silhouette][emplacement] if armures.has(emplacement) else parties[emplacement][n]
		perso.porter(partie, load(DOSSIER % silhouette + habit + ".gltf"))
		var couleur: Color = infos.get("couleur", Color(0.85, 0.75, 0.65))
		if emplacement == "torse":
			perso.teindre(couleur)
		else:
			teindre_partie(perso, partie, couleur)
	var torse: Dictionary = objets.infos(e.get("torse", ""))
	if torse.get("niveau", 0) == 4 and not armures.has("torse"):
		_ceinture(sq, Color(0.6, 0.08, 0.08))
	for emplacement in ["tete", "mains", "cape", "bijou"]:
		var infos: Dictionary = objets.infos(e.get(emplacement, ""))
		if infos.is_empty() or armures.has(emplacement):
			continue
		var n: int = clampi(infos.get("niveau", 1), 1, 5)
		var c: Color = infos.get("couleur", Color.WHITE)
		if COULEURS.has(emplacement) and String(e[emplacement]).get_slice_count("_") <= 2:
			c = COULEURS[emplacement][n]
		match emplacement:
			"tete": _chapeau(sq, n, c)
			"mains": _gants(sq, n, c)
			"cape": _cape(sq, n, c)
			"bijou": _bijou(sq, n)
	Armures.habiller(perso, armures)
	var arme: Dictionary = objets.infos(e.get("arme", ""))
	_arme(perso, -1 if arme.is_empty() else clampi(arme.get("niveau", 0), 0, 5))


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


## Ajoute un maillage placé en espace squelette (au repos) qui suit l'os donné.
static func _poser(sq: Skeleton3D, os: String, maillage: Mesh, matiere: Material, t: Transform3D) -> void:
	var i := sq.find_bone(os)
	if i < 0:
		return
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
	mi.transform = sq.get_bone_global_rest(i).affine_inverse() * t
	if matiere is ShaderMaterial:
		mi.set_meta("cape", true)
	attache.add_child(mi)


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


## 1 bandeau, 2 bonnet de cuir, 3 bonnet de marin, 4 tricorne, 5 chapeau de capitaine.
static func _chapeau(sq: Skeleton3D, n: int, c: Color) -> void:
	var tissu := _matiere(c)
	var fonce := _matiere(c.darkened(0.15))
	for m in [tissu, fonce]:
		Matieres.tissu(m, "cuir" if n == 2 else ("laine" if n >= 3 else "lin"))
	match n:
		1:
			_pres_de(sq, "Head", _cylindre(0.122, 0.122, 0.045), tissu, Vector3(0, 0.16, 0.0), Vector3(-8, 0, 0))
			_pres_de(sq, "Head", _sphere(0.03), tissu, Vector3(0, 0.15, -0.13))
			_pres_de(sq, "Head", _boite(Vector3(0.05, 0.12, 0.01)), tissu, Vector3(0.02, 0.08, -0.14), Vector3(10, 0, 15))
		2:
			_pres_de(sq, "Head", _sphere(0.132, 0.15, true), fonce, Vector3(0, 0.16, -0.005))
			_pres_de(sq, "Head", _anneau(0.118, 0.137), fonce, Vector3(0, 0.165, 0))
		3:
			_pres_de(sq, "Head", _sphere(0.15, 0.2, true), tissu, Vector3(0, 0.17, -0.01))
			_pres_de(sq, "Head", _anneau(0.13, 0.16), fonce, Vector3(0, 0.175, -0.01))
			_pres_de(sq, "Head", _sphere(0.04), _matiere(Color(0.9, 0.15, 0.12)), Vector3(0, 0.28, -0.01))
		4:
			_pres_de(sq, "Head", _cylindre(0.11, 0.125, 0.12), fonce, Vector3(0, 0.25, 0))
			# Bord à trois pointes : un cylindre à trois côtés, une pointe vers l'avant.
			_pres_de(sq, "Head", _cylindre(0.25, 0.25, 0.05, 3), fonce, Vector3(0, 0.2, 0), Vector3(0, -90, 0))
			_pres_de(sq, "Head", _cylindre(0.255, 0.255, 0.012, 3), _matiere(OR, 0.8, 0.3), Vector3(0, 0.226, 0), Vector3(0, -90, 0))
		5:
			_pres_de(sq, "Head", _cylindre(0.12, 0.135, 0.17), fonce, Vector3(0, 0.27, 0))
			_pres_de(sq, "Head", _cylindre(0.3, 0.3, 0.025, 28), fonce, Vector3(0, 0.19, 0), Vector3(-6, 0, 0))
			_pres_de(sq, "Head", _anneau(0.13, 0.145), _matiere(OR, 0.9, 0.25), Vector3(0, 0.22, 0))
			_pres_de(sq, "Head", _sphere(0.045, 0.32), _matiere(Color(0.95, 0.95, 0.92)), Vector3(0.12, 0.33, -0.04), Vector3(0, 0, -35))
			_pres_de(sq, "Head", _sphere(0.03, 0.22), _matiere(Color(0.75, 0.1, 0.1)), Vector3(0.1, 0.32, -0.08), Vector3(0, 0, -25))


## 1 bandages, 2 gants de cuir, 3 mitaines, 4 gants d'escrime, 5 gantelets dorés.
static func _gants(sq: Skeleton3D, n: int, c: Color) -> void:
	var m := _matiere(c, 0.85 if n == 5 else 0.0, 0.3 if n == 5 else 0.8)
	if n < 5:
		Matieres.tissu(m, "lin" if n == 1 else "cuir")
	for cote in [".L", ".R"]:
		match n:
			1:
				_sur_os(sq, "LowerArm" + cote, _cylindre(0.042, 0.048, 0.16, 10), m, Vector3(0, 0.15, 0))
				_sur_os(sq, "Wrist" + cote, _sphere(0.045, 0.1), m, Vector3(0, 0.04, 0), Vector3(1.0, 1.0, 0.6))
			2:
				_sur_os(sq, "Wrist" + cote, _sphere(0.05, 0.15), m, Vector3(0, 0.06, 0), Vector3(1.0, 1.0, 0.65))
				_sur_os(sq, "Wrist" + cote, _cylindre(0.05, 0.045, 0.06), m, Vector3(0, -0.01, 0))
			3:
				_sur_os(sq, "Wrist" + cote, _sphere(0.05, 0.1), m, Vector3(0, 0.03, 0), Vector3(1.0, 1.0, 0.65))
				_sur_os(sq, "LowerArm" + cote, _cylindre(0.048, 0.05, 0.1, 12), m, Vector3(0, 0.2, 0))
			4:
				_sur_os(sq, "Wrist" + cote, _sphere(0.05, 0.15), m, Vector3(0, 0.06, 0), Vector3(1.0, 1.0, 0.65))
				_sur_os(sq, "Wrist" + cote, _cylindre(0.045, 0.075, 0.1), m, Vector3(0, -0.04, 0))
			5:
				_sur_os(sq, "Wrist" + cote, _sphere(0.056, 0.16), m, Vector3(0, 0.06, 0), Vector3(1.0, 1.0, 0.7))
				_sur_os(sq, "LowerArm" + cote, _cylindre(0.055, 0.065, 0.18, 12), m, Vector3(0, 0.15, 0))


## Cape dans le dos, de plus en plus longue ; ciré avec col, capitaine avec bordure d'or.
static func _cape(sq: Skeleton3D, n: int, c: Color) -> void:
	var longueur: float = [0.0, 0.38, 0.75, 0.85, 1.0, 1.1][n]
	var ouverture: float = [0.0, 1.5, 1.15, 1.25, 1.1, 1.2][n]
	var tissu := _etoffe(c)
	_poser(sq, "Chest", _toile(longueur, ouverture, 0.0), tissu, Transform3D(Basis(), Vector3(0, 1.48, 0.04)))
	if n >= 3:
		_poser(sq, "Chest", _anneau(0.09, 0.13), _matiere(c), Transform3D(Basis.from_euler(Vector3(deg_to_rad(-15), 0, 0)), Vector3(0, 1.5, 0.06)))
	if n == 5:
		var bordure := _etoffe(OR, 0.8)
		_poser(sq, "Chest", _toile(longueur + 0.04, ouverture + 0.06, -0.01), bordure, Transform3D(Basis(), Vector3(0, 1.48, 0.04)))
		_poser(sq, "Chest", _sphere(0.03), _matiere(OR, 0.9, 0.25), Transform3D(Basis(), Vector3(0, 1.44, 0.19)))


static func _etoffe(c: Color, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/cape.gdshader")
	m.set_shader_parameter("couleur", c)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("tissu", Matieres.ETOFFES["laine"]["normale"])
	m.set_shader_parameter("plis", Matieres.PLIS_NORMALE)
	return m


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


## 1 collier de coquillages, 2 bracelet de corail, 3 amulette de nacre, 4 anneau de perle, 5 médaillon d'or.
static func _bijou(sq: Skeleton3D, n: int) -> void:
	var cordon := _matiere(Color(0.35, 0.25, 0.15))
	match n:
		1:
			_pres_de(sq, "Neck", _anneau(0.075, 0.085), cordon, Vector3(0, -0.04, 0.0), Vector3(25, 0, 0))
			for i in 5:
				var a := deg_to_rad(-50.0 + 25.0 * i)
				_pres_de(sq, "Neck", _sphere(0.016, 0.022), _matiere(Color(0.98, 0.94, 0.86)), Vector3(sin(a) * 0.085, -0.075 + absf(sin(a)) * 0.03, 0.08 + cos(a) * 0.02))
		2:
			_sur_os(sq, "Wrist.L", _anneau(0.04, 0.056), _matiere(Color(0.95, 0.35, 0.3)), Vector3(0, -0.02, 0))
			_sur_os(sq, "Wrist.R", _anneau(0.04, 0.056), _matiere(Color(0.95, 0.35, 0.3)), Vector3(0, -0.02, 0))
		3:
			_pres_de(sq, "Neck", _anneau(0.078, 0.084), cordon, Vector3(0, -0.05, 0.0), Vector3(35, 0, 0))
			_pres_de(sq, "Chest", _sphere(0.03, 0.05), _matiere(Color(0.85, 0.95, 1.0), 0.3, 0.15), Vector3(0, 0.03, 0.12))
		4:
			_sur_os(sq, "Wrist.L", _anneau(0.02, 0.03), _matiere(OR, 0.9, 0.25), Vector3(0, 0.09, 0))
			_sur_os(sq, "Wrist.L", _sphere(0.022), _matiere(Color(0.97, 0.97, 1.0), 0.2, 0.1), Vector3(0, 0.09, 0.03))
			_pres_de(sq, "Head", _sphere(0.016), _matiere(Color(0.97, 0.97, 1.0), 0.2, 0.1), Vector3(0.085, 0.06, 0.02))
		5:
			_pres_de(sq, "Neck", _anneau(0.078, 0.086), _matiere(OR, 0.9, 0.3), Vector3(0, -0.05, 0.0), Vector3(35, 0, 0))
			_pres_de(sq, "Chest", _cylindre(0.045, 0.045, 0.012), _matiere(OR, 0.95, 0.2), Vector3(0, 0.02, 0.125), Vector3(90, 0, 0))


## Écharpe de corsaire nouée à la taille.
static func _ceinture(sq: Skeleton3D, c: Color) -> void:
	_pres_de(sq, "Hips", _anneau(0.14, 0.17), _matiere(c), Vector3(0, 0.1, 0.0), Vector3(0, 0, 0))
	_pres_de(sq, "Hips", _boite(Vector3(0.06, 0.2, 0.02)), _matiere(c), Vector3(0.1, 0.0, 0.14), Vector3(0, 0, 10))


## Longueur réelle de chaque arme (m), par niveau.
const LONGUEURS := [0.95, 0.72, 0.46, 0.86, 0.95, 1.02]


## Arme en main droite : bâton noueux, gourdin clouté, puis armes du pack pirate.
static func _arme(perso: Node3D, n: int) -> void:
	if n < 0:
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
