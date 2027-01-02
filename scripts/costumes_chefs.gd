extends RefCounted
## Les costumes des chefs d'île. Même squelette et mêmes proportions que le pirate du joueur
## (assets/corps, voir outils/personnages), recolorés, avec des accessoires faits en code.
## Positions en mètres dans l'espace du squelette au repos (+Z = devant), voir habillage.gd.

const Ecailles := preload("res://scripts/ecailles.gd")
const H = preload("res://scripts/habillage.gd")
const P = preload("res://scripts/parures.gd")
const Apparence = preload("res://scripts/apparence.gd")
const ARMES := "res://assets/quaternius/pirate-kit/"

## id → tenue de base et couleurs de remplacement des matières du modèle.
const TENUES := {
	"mycelia": {"tenue": "femmes/Witch", "couleurs": {
		"Laine_Violette": Color(0.3, 0.055, 0.09), "Gold": Color(0.5, 0.38, 0.3), "Skin": Color(0.78, 0.66, 0.72), "Hair": Color(0.85, 0.82, 0.78),
		"Hair_Dessous": Color(0.85, 0.82, 0.78), "Sourcils": Color(0.6, 0.55, 0.5), "Cuir_Noir": Color(0.2, 0.12, 0.11), "Toile_Noire": Color(0.14, 0.05, 0.07)}},
	"marais": {"tenue": "hommes/Farmer,Farmer,Farmer,Adventurer", "couleurs": {
		"Skin": Color(0.36, 0.5, 0.46), "Lin_Ecru": Color(0.12, 0.22, 0.21), "Cuir_Brun": Color(0.13, 0.2, 0.17), "Cuir_Noir": Color(0.07, 0.09, 0.08),
		"Laine_Brune": Color(0.2, 0.26, 0.2), "Metal": Color(0.4, 0.5, 0.42), "Hair": Color(0.12, 0.22, 0.16), "Hair_Dessous": Color(0.12, 0.22, 0.16), "Sourcils": Color(0.1, 0.18, 0.14)}},
	"braisebec": {"tenue": "hommes/Beach,Worker,Worker,Punk", "couleurs": {
		"Skin": Color(0.42, 0.2, 0.13), "Lin_Ecru": Color(0.2, 0.17, 0.16), "Corde": Color(0.25, 0.13, 0.07), "Toile_Brune": Color(0.14, 0.1, 0.09),
		"Cuir_Noir": Color(0.1, 0.08, 0.08), "Hair": Color(1.0, 0.4, 0.08), "Hair_Dessous": Color(1.0, 0.4, 0.08), "Sourcils": Color(1.0, 0.45, 0.1)}},
	"givre": {"tenue": "hommes/King", "couleurs": {
		"Skin": Color(0.6, 0.74, 0.85), "Velours_Rouge": Color(0.12, 0.24, 0.4), "Velours_Ivoire": Color(0.75, 0.82, 0.9), "Velours_Noir": Color(0.1, 0.14, 0.22),
		"Gold": Color(0.7, 0.88, 1.0), "Cuir_Noir": Color(0.16, 0.18, 0.24), "Lin_Blanc": Color(0.8, 0.88, 0.95), "Hair": Color(0.85, 0.9, 0.96),
		"Hair_Dessous": Color(0.85, 0.9, 0.96), "Sourcils": Color(0.85, 0.9, 0.96)}},
	"battant": {"tenue": "femmes/Suit,Suit,Suit,Soldier_tresse", "couleurs": {
		"Laine_Grise": Color(0.055, 0.085, 0.17), "Laine_Noire": Color(0.045, 0.07, 0.145), "Velours_Noir": Color(0.32, 0.055, 0.05), "Lin_Blanc": Color(0.86, 0.83, 0.76),
		"Gold": Color(0.74, 0.5, 0.24), "Cuir_Noir": Color(0.05, 0.035, 0.03), "Skin": Color(0.5, 0.33, 0.24), "Hair": Color(0.3, 0.29, 0.3), "Hair_Dessous": Color(0.2, 0.19, 0.2), "Sourcils": Color(0.12, 0.11, 0.11)}},
	"cachet": {"tenue": "femmes/Suit", "couleurs": {
		"Laine_Grise": Color(0.1, 0.095, 0.12), "Laine_Noire": Color(0.075, 0.07, 0.09), "Velours_Noir": Color(0.3, 0.29, 0.34), "Lin_Blanc": Color(0.8, 0.79, 0.78),
		"Gold": Color(0.7, 0.7, 0.74), "Cuir_Noir": Color(0.04, 0.04, 0.045), "Hair": Color(0.72, 0.7, 0.68), "Hair_Dessous": Color(0.56, 0.54, 0.53), "Sourcils": Color(0.4, 0.38, 0.37)}},
	"vauclair": {"tenue": "hommes/Suit,Suit,Suit,Suit_catogan", "couleurs": {
		"Laine_Noire": Color(0.2, 0.03, 0.065), "Laine_Grise": Color(0.17, 0.03, 0.055), "Velours_Noir": Color(0.17, 0.025, 0.055), "Velours_Rouge": Color(0.42, 0.34, 0.2), "Lin_Blanc": Color(0.82, 0.78, 0.7),
		"Gold": Color(0.85, 0.62, 0.3), "Cuir_Noir": Color(0.045, 0.03, 0.03), "Hair": Color(0.6, 0.58, 0.55), "Hair_Dessous": Color(0.5, 0.48, 0.45), "Sourcils": Color(0.33, 0.31, 0.29)}},
	"aubemer": {"tenue": "femmes/Suit", "couleurs": {
		"Laine_Grise": Color(0.36, 0.385, 0.43), "Laine_Noire": Color(0.3, 0.32, 0.36), "Velours_Noir": Color(0.24, 0.255, 0.29), "Lin_Blanc": Color(0.7, 0.72, 0.75),
		"Gold": Color(0.6, 0.63, 0.68), "Cuir_Noir": Color(0.05, 0.052, 0.058), "Hair": Color(0.78, 0.79, 0.81), "Hair_Dessous": Color(0.7, 0.71, 0.74), "Sourcils": Color(0.5, 0.5, 0.52)}},
	"perchoir": {"tenue": "femmes/Punk,Punk,Punk,Soldier_tresse", "couleurs": {
		"Skin": Color(0.86, 0.68, 0.56), "Lin_Ecru": Color(0.42, 0.5, 0.56), "Cuir_Noir": Color(0.07, 0.1, 0.15), "Cuir_Brun": Color(0.16, 0.17, 0.2), "Toile_Brune": Color(0.12, 0.17, 0.24),
		"Metal": Color(0.62, 0.68, 0.74), "Hair": Color(0.82, 0.88, 0.94), "Hair_Dessous": Color(0.7, 0.78, 0.86), "Sourcils": Color(0.55, 0.62, 0.7)}},
	"dormeuse": {"tenue": "hommes/Worker,Worker,Worker,Adventurer_barbe_tressee", "couleurs": {
		"Skin": Color(0.74, 0.52, 0.4), "Lin_Bleu": Color(0.3, 0.2, 0.12), "Toile_Brune": Color(0.13, 0.095, 0.065), "Cuir_Fauve": Color(0.24, 0.12, 0.05), "Gold": Color(0.45, 0.3, 0.12),
		"Cuir_Noir": Color(0.1, 0.06, 0.035), "Metal": Color(0.5, 0.42, 0.3),
		"Hair": Color(0.3, 0.12, 0.05), "Hair_Dessous": Color(0.22, 0.09, 0.04), "Sourcils": Color(0.2, 0.08, 0.04)}},
	"sablier": {"tenue": "hommes/Suit,Suit,Suit,Adventurer_barbe_tressee", "couleurs": {
		"Skin": Color(0.62, 0.42, 0.28), "Laine_Noire": Color(0.2, 0.1, 0.05), "Laine_Grise": Color(0.24, 0.17, 0.11), "Velours_Noir": Color(0.2, 0.07, 0.06),
		"Cuir_Noir": Color(0.16, 0.08, 0.04), "Metal": Color(0.8, 0.56, 0.24), "Gold": Color(0.8, 0.56, 0.24), "Lin_Blanc": Color(0.75, 0.62, 0.42),
		"Hair": Color(0.72, 0.66, 0.58), "Hair_Dessous": Color(0.72, 0.66, 0.58), "Sourcils": Color(0.6, 0.54, 0.46)}},
	"coques": {"tenue": "hommes/Suit,Suit,Suit,Adventurer", "couleurs": {
		"Skin": Color(0.42, 0.62, 0.55), "Laine_Noire": Color(0.05, 0.2, 0.18), "Laine_Grise": Color(0.1, 0.26, 0.23), "Velours_Noir": Color(0.04, 0.13, 0.12),
		"Cuir_Noir": Color(0.05, 0.1, 0.1), "Metal": Color(0.28, 0.62, 0.5), "Gold": Color(0.28, 0.62, 0.5), "Lin_Blanc": Color(0.62, 0.74, 0.66),
		"Hair": Color(0.65, 0.75, 0.7), "Hair_Dessous": Color(0.65, 0.75, 0.7), "Sourcils": Color(0.65, 0.75, 0.7)}},
	"valcendre": {"tenue": "hommes/Worker,Worker,Worker,Adventurer_barbe_tressee", "couleurs": {
		"Skin": Color(0.52, 0.33, 0.24), "Lin_Bleu": Color(0.2, 0.115, 0.09), "Lin_Ecru": Color(0.16, 0.13, 0.12), "Lin_Blanc": Color(0.2, 0.15, 0.13), "Toile_Brune": Color(0.1, 0.08, 0.08), "Cuir_Noir": Color(0.07, 0.05, 0.05),
		"Cuir_Fauve": Color(0.15, 0.08, 0.05), "Hair": Color(0.2, 0.07, 0.04), "Hair_Dessous": Color(0.14, 0.05, 0.03), "Sourcils": Color(0.16, 0.06, 0.04)}},
	"orvelane": {"tenue": "hommes/King,Adventurer,Adventurer,Farmer", "couleurs": {
		"Velours_Rouge": Color(0.13, 0.2, 0.1), "Gold": Color(0.42, 0.36, 0.16), "Velours_Ivoire": Color(0.4, 0.34, 0.24), "Velours_Noir": Color(0.12, 0.13, 0.09),
		"Lin_Blanc": Color(0.5, 0.45, 0.35), "Cuir_Noir": Color(0.12, 0.08, 0.06), "Cuir_Fauve": Color(0.16, 0.1, 0.07), "Toile_Grise": Color(0.17, 0.16, 0.12),
		"Hair": Color(0.32, 0.3, 0.26), "Hair_Dessous": Color(0.32, 0.3, 0.26), "Sourcils": Color(0.32, 0.3, 0.26), "Skin": Color(0.72, 0.6, 0.5)}},
}


static func habiller(perso: Node3D, id: String) -> void:
	perso.changer_tenue(TENUES[id]["tenue"])
	for maillage in perso.modele.find_children("*", "MeshInstance3D", true, false):
		_recolorer(maillage, TENUES[id]["couleurs"])
	var sq: Skeleton3D = perso.squelette
	match id:
		"mycelia": _amanite(perso, sq)
		"marais": _veilleur(perso, sq)
		"braisebec": _forgeron(perso, sq)
		"givre": _mordgel(perso, sq)
		"perchoir": _bise_noire(perso, sq)
		"sablier": _marchand_heures(perso, sq)
		"dormeuse": _maitre_rabot(perso, sq)
		"coques": _amiral(perso, sq)
		"valcendre": _marteleur(perso, sq)
		"orvelane": _baron(perso, sq)
		"vauclair": _vauclair(perso, sq)
		"cachet": _cachet(perso, sq)
		"aubemer": _commodore(perso, sq)
		"battant": _amirale(perso, sq)


static func _recolorer(maillage: MeshInstance3D, couleurs: Dictionary) -> void:
	for i in maillage.mesh.get_surface_count():
		var m := maillage.mesh.surface_get_material(i) as StandardMaterial3D
		if m and couleurs.has(m.resource_name):
			var copie: StandardMaterial3D = m.duplicate()
			copie.albedo_color = couleurs[m.resource_name]
			maillage.set_surface_override_material(i, copie)


## L'uniforme de la Compagnie Grise : laine cendre de la tête aux pieds, boutons d'étain.
static func uniforme(perso: Node3D, clarte := 1.0) -> void:
	var laine := Color(0.31, 0.33, 0.365) * clarte
	for m: MeshInstance3D in perso.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.visible:
			_recolorer(m, {"Laine_Noire": laine, "Laine_Grise": laine, "Velours_Noir": laine * 0.75, "Laine": laine, "Gold": Color(0.5, 0.52, 0.56)})


## Les soldats de l'Amirauté d'Airain : bleu nuit, cuir brun, boutons et garnitures d'airain ; le sergent porte la cape.
static func marine(perso: Node3D, grade := false) -> void:
	var nuit := Color(0.06, 0.095, 0.185)
	var airain := Color(0.7, 0.47, 0.22)
	for m: MeshInstance3D in perso.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.visible:
			_recolorer(m, {"Laine_Noire": nuit, "Laine_Grise": nuit, "Laine": nuit, "Laine_Bleue": nuit, "Laine_Verte": nuit, "Toile_Grise": nuit * 1.5, "Cuir_Brun": Color(0.13, 0.075, 0.05), "Toile_Brune": nuit * 1.2, "Toile_Verte": nuit * 1.2, "Lin_Ecru": Color(0.62, 0.58, 0.5),
				"Velours_Noir": nuit * 0.75, "Gold": airain, "Metal": airain * 0.9})
	if perso.squelette:
		var sexe := "femmes" if String(perso.tenue).begins_with("femmes") else "hommes"
		H.accessoire(perso.squelette, sexe, "Chapeau_5" if grade else "Chapeau_3", nuit)
		if perso.squelette.has_node("Habit_Chapeau_5"):
			_recolorer(perso.squelette.get_node("Habit_Chapeau_5"), {"Gold": airain, "Gold_Chapeau": airain, "Plume_Chapeau": Color(0.86, 0.83, 0.76)})
	if grade and perso.squelette:
		H._cape(perso.squelette, 4, nuit * 0.9, airain)


static func _brillant(c: Color, force: float) -> StandardMaterial3D:
	var m := H._matiere(c, 0.0, 0.4)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = force
	return m


## Un objet tenu en main, monté pièce par pièce le long de Y (manche centré sur 0).
static func _piece(objet: Node3D, maille: Mesh, matiere: Material, lieu: Vector3, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = maille
	mi.material_override = matiere
	mi.position = lieu
	mi.rotation_degrees = rot
	objet.add_child(mi)


## Pose un maillage de parures.gd près d'un os (axes du squelette, mètres).
static func _coudre(sq: Skeleton3D, os: String, maille: Mesh, matiere: Material, ou := Vector3.ZERO, rot := Vector3.ZERO, taille := Vector3.ONE) -> void:
	var o := H.liaison(sq, os).origin
	var tourne := Basis.from_euler(rot * PI / 180.0).scaled_local(taille)
	H._poser(sq, os, maille, matiere, Transform3D(tourne, o + ou), true)


## Sur le bras, le squelette est au repos (bras le long du corps) : « cote » vaut 1 à gauche, -1 à droite.
static func _epaule(sq: Skeleton3D, cote: float, maille: Mesh, matiere: Material, ou := Vector3.ZERO, penche := 0.0) -> void:
	var os := "UpperArm.L" if cote > 0.0 else "UpperArm.R"
	var o := sq.get_bone_global_rest(sq.find_bone(os)).origin
	var b := Basis(Vector3.BACK, deg_to_rad(penche * cote)) * Basis.from_scale(Vector3(cote, 1, 1))
	H._poser(sq, os, maille, matiere, Transform3D(b, o + Vector3(ou.x * cote, ou.y, ou.z)))


static func _pointe(base: Vector3, dir: Vector3, longueur: float, rayon: float, courbure := Vector3.ZERO) -> Array:
	return [base, dir.normalized(), longueur, rayon, courbure]


## Bâton tordu, monté le long de Y.
static func _bois_tordu(longueur: float, rayon: float) -> ArrayMesh:
	var st := P._debut()
	var points := []
	for i in 40:
		var u := i / 39.0
		points.append(Vector3(sin(u * 9.0) * 0.014 + sin(u * 23.0) * 0.005, (u - 0.5) * longueur, cos(u * 7.0) * 0.012))
	P.tige(st, points, rayon * 0.8, rayon * 1.15, 12, 0.09)
	return P._fin(st)


## Dame Amanite : grand chapeau d'amanite à lamelles, collerette froncée, cape sombre, bâton à spores.
static func _amanite(perso: Node3D, sq: Skeleton3D) -> void:
	for m in sq.get_children():
		if m is MeshInstance3D and m.mesh:
			for i in m.mesh.get_surface_count():
				if m.mesh.surface_get_material(i).resource_name.ends_with("_Chapeau"):
					m.set_surface_override_material(i, Apparence._invisible())
	var rouge := P.matiere(Color(0.5, 0.035, 0.04), 0.0, 0.38, 0.0, 0.35, 5.0)
	var creme := P.matiere(Color(0.86, 0.78, 0.66), 0.0, 0.85)
	var bosses := func(a: float, u: float) -> Array: return [0.012 * sin(a * 3.0 + 1.0) * u, 0.010 * sin(a * 5.0) * u + 0.006 * sin(a * 2.0 + u * 7.0)]
	var dessus := P.lisse([[0.0, 0.30], [0.11, 0.285], [0.21, 0.225], [0.285, 0.13], [0.315, 0.045], [0.312, 0.018], [0.297, 0.012]])
	var penche := Vector3(-7, 0, 4)
	var ou := Vector3(0, 0.165, -0.01)
	_coudre(sq, "Head", P.tour(dessus, 72, bosses), rouge, ou, penche)
	var lamelles := func(a: float, u: float) -> Array: return [0.012 * sin(a * 3.0 + 1.0) * u, 0.011 * signf(sin(a * 60.0)) * sin(PI * u) + 0.010 * sin(a * 5.0) * u]
	_coudre(sq, "Head", P.tour([[0.09, 0.035], [0.13, 0.05], [0.17, 0.056], [0.21, 0.052], [0.25, 0.04], [0.28, 0.026], [0.299, 0.013]], 240, lamelles), creme, ou, penche)
	# Verrues : écailles irrégulières, plus petites vers le bord.
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 3
	for i in 46:
		var u := sqrt((i + 0.5) / 46.0) * 0.93
		var a := i * 2.39996
		var k := u * (dessus.size() - 14)
		var q: Array = dessus[int(k)]
		var q2: Array = dessus[mini(int(k) + 1, dessus.size() - 1)]
		var pente := atan2(q[1] - q2[1], q2[0] - q[0])
		var r := lerpf(0.030, 0.011, u) * hasard.randf_range(0.7, 1.25)
		var base := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, pente)
		var lieu := Vector3(sin(a) * q[0], q[1] - 0.001, cos(a) * q[0])
		var rond := func(b: float, v: float) -> Array: return [r * 0.22 * sin(b * 3.0 + i) * v + r * 0.12 * sin(b * 7.0 + i) * v, 0.0]
		var verrue := P.tour([[0.0, r * 0.42], [r * 0.45, r * 0.38], [r * 0.8, r * 0.2], [r, -r * 0.1]], 14, rond)
		var t := Transform3D(Basis.from_euler(penche * PI / 180.0), H.liaison(sq, "Head").origin + ou) * Transform3D(base, lieu)
		H._poser(sq, "Head", verrue, creme, t, true)
	H._cape(sq, 5, Color(0.3, 0.05, 0.09))
	var froncee := func(a: float, u: float) -> Array: return [0.012 * sin(a * 24.0) * u, 0.020 * cos(a * 24.0) * u * u + 0.012 * sin(a * 3.0) * u - 0.05 * (0.5 + 0.5 * cos(a)) * u]
	_coudre(sq, "Neck", P.tour(P.lisse([[0.062, 0.05], [0.075, 0.062], [0.115, 0.068], [0.165, 0.098]]), 240, froncee), creme, Vector3(0, 0.0, 0.004))
	var baton := Node3D.new()
	_piece(baton, _bois_tordu(1.7, 0.022), P.matiere(Color(0.24, 0.15, 0.1), 0.0, 0.8, 0.0, 1.4), Vector3.ZERO)
	var petit := []
	for q in dessus:
		petit.append([q[0] * 0.42, q[1] * 0.42])
	_piece(baton, P.tour(petit, 40, func(a: float, u: float) -> Array: return [0.006 * sin(a * 3.0) * u, 0.004 * sin(a * 4.0) * u]), rouge, Vector3(0, 0.83, 0))
	_piece(baton, P.tour([[0.02, 0.0], [0.05, 0.02], [0.09, 0.02], [0.125, 0.006]], 120, func(a: float, u: float) -> Array: return [0.0, 0.004 * signf(sin(a * 30.0)) * sin(PI * u)]), creme, Vector3(0, 0.83, 0))
	for i in 9:
		var a := i * 2.4
		_piece(baton, H._sphere(0.006 + 0.004 * (i % 3)), _brillant(Color(0.75, 0.35, 0.95), 1.8), Vector3(sin(a) * 0.05, 0.79 - 0.018 * i, cos(a) * 0.05))
	perso.tenir_objet(baton, 1.75, {"incline": -25.0})


## Le Veilleur Noyé : ciré et suroît, algues et coquillages, lanterne allumée, ancre en guise d'arme.
static func _veilleur(perso: Node3D, sq: Skeleton3D) -> void:
	var cire := P.matiere(Color(0.075, 0.14, 0.115), 0.0, 0.42, 0.0, 0.5, 6.0)
	H._cape(sq, 4, Color(0.1, 0.17, 0.15))
	# Suroît : calotte à côtes, bord mou, plus long sur la nuque.
	var bord := func(a: float, u: float) -> Array:
		var v := smoothstep(0.55, 1.0, u)
		return [v * (0.045 * (0.5 - 0.5 * cos(a)) + 0.006 * sin(a * 7.0)) - 0.004 * pow(absf(cos(a * 3.0)), 12.0) * (1.0 - v), v * (-0.05 * (0.5 - 0.5 * cos(a)) + 0.012 * cos(a * 2.0) + 0.006 * sin(a * 5.0 + 1.0))]
	_coudre(sq, "Head", P.tour(P.lisse([[0.0, 0.130], [0.05, 0.122], [0.088, 0.085], [0.104, 0.035], [0.109, 0.004], [0.125, -0.004], [0.158, -0.014], [0.185, -0.028], [0.187, -0.033], [0.182, -0.034]]), 72, bord), cire,
		Vector3(0, 0.135, -0.006), Vector3(-6, 0, 0), Vector3(0.95, 1.0, 1.12))
	var algues := []
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 8
	for i in 22:
		# Devant et derrière seulement : sur les côtés il y a les bras.
		var a := lerpf(-0.8, 0.8, (i % 11) / 10.0) + PI * float(i >= 11) + hasard.randf_range(-0.07, 0.07)
		var dehors := Vector3(sin(a), 0, cos(a))
		var points := []
		var longueur := hasard.randf_range(0.16, 0.36)
		for k in 14:
			var y := 1.50 - longueur * k / 13.0 - 0.02 * absf(sin(a))
			var r := H._dessus(sq, Vector3(0, y, 0), dehors, 0.3)
			var p: Vector3 = r.get("position", Vector3(0, y, 0) + dehors * 0.15)
			points.append(p + dehors * 0.012 + Vector3(sin(k * 0.8 + i) * 0.008, 0, 0))
		algues.append([points, Vector3.UP.cross(dehors), hasard.randf_range(0.007, 0.013)])
	_coudre(sq, "Chest", P.rubans(algues), P.matiere(Color(0.10, 0.19, 0.06), 0.0, 0.35), -H.liaison(sq, "Chest").origin)
	var nacre := P.matiere(Color(0.62, 0.57, 0.48), 0.0, 0.5)
	var spirale := func(a: float, u: float) -> Array: return [0.004 * sin(u * 40.0 + a) * u + 0.0025 * sin(a * 9.0) * u, 0.0]
	for i in 11:
		var a := -1.5 + i * 0.3
		var dehors := Vector3(sin(a), 0.75, cos(a)).normalized()
		var r := H._dessus(sq, Vector3(0, 1.44, 0), dehors, 0.3)
		if not r.is_empty():
			var t := 0.012 + 0.007 * (i % 3)
			_coudre(sq, "Chest", P.tour([[0.0, t * 1.9], [t * 0.35, t * 1.4], [t * 0.8, t * 0.7], [t, t * 0.2], [t * 0.8, -t * 0.2], [0.0, -t * 0.3]], 24, spirale), nacre,
				r["position"] - H.liaison(sq, "Chest").origin + dehors * 0.018, Vector3(50 + 30 * (i % 4), 70 * i, 20))
	# La lanterne pend à la main gauche : cage de fer, verre et flamme verte.
	var fer := P.matiere(Color(0.13, 0.12, 0.11), 0.7, 0.55)
	H._sur_os(sq, "Wrist.L", H._anneau(0.052, 0.060), fer, Vector3(0, 0.12, 0))
	H._sur_os(sq, "Wrist.L", P.tour(P.lisse([[0.012, -0.05], [0.03, -0.04], [0.075, 0.0], [0.08, 0.01], [0.06, 0.016]]), 32), fer, Vector3(0, 0.215, 0))
	H._sur_os(sq, "Wrist.L", P.tour(P.lisse([[0.06, 0.0], [0.078, 0.006], [0.08, 0.024], [0.0, 0.03]]), 32), fer, Vector3(0, 0.39, 0))
	var verre := P.matiere(Color(0.55, 0.9, 0.65, 0.22), 0.0, 0.05, 0.25)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	H._sur_os(sq, "Wrist.L", P.tour(P.lisse([[0.05, 0.0], [0.063, 0.05], [0.063, 0.11], [0.05, 0.165]]), 32), verre, Vector3(0, 0.23, 0))
	H._sur_os(sq, "Wrist.L", P.tour(P.lisse([[0.0, 0.0], [0.010, 0.02], [0.022, 0.055], [0.014, 0.075], [0.0, 0.08]]), 16), _brillant(Color(0.4, 1.0, 0.55), 3.0), Vector3(0, 0.30, 0))
	var cage := P._debut()
	for i in 6:
		var d := Vector3(sin(TAU * i / 6.0), 0, cos(TAU * i / 6.0)) * 0.066
		P.tige(cage, P.courbe(d + Vector3(0, 0.22, 0), d + Vector3(0, 0.40, 0), d * 0.18), 0.004, 0.004, 6)
	H._sur_os(sq, "Wrist.L", P._fin(cage), fer, Vector3.ZERO)
	var ancre := Node3D.new()
	var modele_ancre: Node3D = load(ARMES + "Prop_Anchor.gltf").instantiate()
	modele_ancre.rotation_degrees = Vector3(-90, 0, 0)
	ancre.add_child(modele_ancre)
	perso.tenir_objet(ancre, 1.2, {"prise": -0.17})


## Henrik Cœur-de-Forge : poitrine fendue de lave, épaulières de fer à pointes, tablier, masse chauffée à blanc.
static func _forgeron(perso: Node3D, sq: Skeleton3D) -> void:
	var fer := P.matiere(Color(0.17, 0.155, 0.15), 0.85, 0.48, 0.0, 1.0, 7.0)
	var cuir := P.matiere(Color(0.17, 0.09, 0.05), 0.0, 0.62, 0.0, 1.2, 14.0)
	var lave := _brillant(Color(1.0, 0.25, 0.03), 1.7)
	# Fissures de lave qui rayonnent depuis le cœur.
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 21
	var fissures := P._debut()
	var coeur := Vector2(0.018, 1.36)
	for i in 9:
		var a := TAU * i / 9.0 + hasard.randf_range(-0.2, 0.2)
		var branches := [[coeur, a, hasard.randf_range(0.07, 0.13), 0.0045]]
		for b in branches:
			var q: Vector2 = b[0]
			var cap: float = b[1]
			var trace := []
			for k in 9:
				var r := H._dessus(sq, Vector3(q.x, q.y, 0), Vector3.BACK)
				if absf(q.x - coeur.x) > 0.042:
					break
				if not r.is_empty():
					trace.append(r["position"] + Vector3(0, 0, 0.0008))
				cap += hasard.randf_range(-0.55, 0.55)
				q += Vector2(cos(cap), sin(cap)) * b[2] / 8.0
				if k == 4 and b[3] > 0.004:
					branches.append([q, cap + 0.9, b[2] * 0.5, 0.0028])
			if trace.size() > 2:
				P.tige(fissures, trace, b[3], b[3] * 0.15, 6, 0.25)
	_coudre(sq, "Chest", P._fin(fissures), lave, -H.liaison(sq, "Chest").origin)
	for cote in [-1.0, 1.0]:
		_epaule(sq, cote, P.epauliere(0.110, 4), fer, Vector3(-0.012, -0.012, 0), -20.0)
		var piques := []
		for i in 5:
			var a := -0.9 + 0.45 * i
			var d := Vector3(0.55, 0.9, a * 0.8).normalized()
			piques.append(_pointe(Vector3(-0.012, -0.012, 0) + d * 0.106, d, 0.075 - 0.012 * absi(i - 2), 0.013, Vector3(-0.008, 0.004, 0)))
		_epaule(sq, cote, P.pointes(piques, 12), fer)
	# Tablier de cuir : il suit les hanches et tombe en plis raides.
	var tablier := P._debut()
	for j in 25:
		var v := j / 24.0
		for i in 25:
			var u := i / 12.0 - 1.0
			var y := lerpf(1.02, 0.55, v) + 0.03 * u * u * v
			var a := u * lerpf(0.95, 0.75, v)
			var r := lerpf(0.165, 0.20, smoothstep(0.0, 0.5, v)) + 0.007 * sin(u * 7.0 + 1.0) * v + 0.004 * sin(u * 17.0) * v
			tablier.set_uv(Vector2(u, v))
			tablier.add_vertex(Vector3(sin(a) * r * 1.12, y, cos(a) * r))
	for j in 24:
		for i in 24:
			var k := j * 25 + i
			for c in [0, 1, 25, 1, 26, 25]:
				tablier.add_index(k + c)
	_coudre(sq, "Hips", P._fin(tablier), cuir, -H.liaison(sq, "Hips").origin)
	H._gants(sq, 2, Color(0.12, 0.1, 0.1))
	var masse := Node3D.new()
	_piece(masse, _bois_tordu(1.3, 0.021), P.matiere(Color(0.2, 0.12, 0.07), 0.0, 0.7, 0.0, 1.3), Vector3.ZERO)
	var tete := P.tour([[0.0, -0.21], [0.105, -0.21], [0.128, -0.19], [0.128, -0.13], [0.10, -0.10], [0.10, 0.10], [0.128, 0.13], [0.128, 0.19], [0.105, 0.21], [0.0, 0.21]], 8)
	_piece(masse, tete, fer, Vector3(0, 0.62, 0), Vector3(90, 22.5, 0))
	for z in [-0.212, 0.212]:
		_piece(masse, H._cylindre(0.10, 0.10, 0.006, 8), _brillant(Color(1.0, 0.3, 0.05), 1.6), Vector3(0, 0.62, z), Vector3(90, 22.5, 0))
	perso.tenir_objet(masse, 1.45, {"prise": -0.35})


## Mordgel : roi des glaces, couronne et épaules hérissées de cristaux, col de fourrure, double hache.
static func _mordgel(perso: Node3D, sq: Skeleton3D) -> void:
	var glace := _brillant(Color(0.42, 0.68, 0.88), 0.18)
	glace.albedo_color.a = 0.88
	glace.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	glace.roughness = 0.06
	glace.cull_mode = BaseMaterial3D.CULL_DISABLED
	H._cape(sq, 4, Color(0.55, 0.66, 0.78))
	var couronne := []
	for i in 16:
		var a := TAU * i / 16.0
		var d := Vector3(sin(a), 0, cos(a))
		couronne.append([d * 0.088 + Vector3(0, 0.205, 0), d * 0.35 + Vector3.UP, 0.05 + 0.055 * float(i % 4 == 0) + 0.025 * float(i % 2), 0.010 + 0.003 * float(i % 4 == 0)])
	_coudre(sq, "Head", P.cristaux(couronne), glace)
	var col := H._col(sq)
	var poil := P.matiere(Color(0.86, 0.9, 0.96), 0.0, 0.9, 0.0, 0.0)
	poil.albedo_texture = null
	H._poser(sq, "Chest", col, poil, Transform3D.IDENTITY, true)
	H._poser(sq, "Chest", P.fourrure(col, 9000, 0.05), poil, Transform3D.IDENTITY, true)
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 14
	for cote in [-1.0, 1.0]:
		var bloc := []
		for i in 17:
			var a := hasard.randf_range(-1.2, 1.2)
			var h := hasard.randf_range(0.35, 1.3)
			var d := Vector3(cos(a) * cos(h), sin(h), sin(a) * cos(h)).normalized()
			bloc.append([Vector3(-0.01, -0.02, 0) + d * 0.055, d, hasard.randf_range(0.09, 0.15) + 0.09 * float(i % 5 == 0), hasard.randf_range(0.013, 0.022)])
		_epaule(sq, cote, P.cristaux(bloc), glace)
	perso.tenir(load(ARMES + "Weapon_DoubleAxe.gltf"), 1.15)


## Le Baron Ronce : couronne et épaulières de ronces, cape élimée vert sombre, rose au col, hache de bûcheron.
## Le Comte Vauclair : cape lie-de-vin, tricorne, chaîne de sceaux sur la poitrine, rapière.
static func _vauclair(perso: Node3D, sq: Skeleton3D) -> void:
	var dore := P.matiere(Color(0.9, 0.62, 0.26), 0.95, 0.3, 0.0, 0.4, 14.0)
	var cire := P.matiere(Color(0.34, 0.015, 0.03), 0.0, 0.3, 0.0, 0.4, 20.0)
	H._cape(sq, 5, Color(0.19, 0.022, 0.055), Color(0.8, 0.56, 0.25))
	H.accessoire(sq, "hommes", "Chapeau_5", Color(0.16, 0.025, 0.05))
	# La chaîne descend d'une épaule à l'autre ; un sceau de cire pend à chaque creux.
	var chaine := P._debut()
	var sceaux := P._debut()
	var points := []
	for i in 25:
		var u := i / 12.0 - 1.0
		var y := 1.36 - 0.13 * (1.0 - u * u)
		var r := H._dessus(sq, Vector3(u * 0.15, y, 0), Vector3.BACK, 0.5)
		points.append(Vector3(u * 0.15, y, (r["position"].z if not r.is_empty() else 0.12) + 0.007))
	P.tige(chaine, points, 0.0045, 0.0045, 8, 0.25)
	for k in [4, 8, 12, 16, 20]:
		var sceau := P.tour(P.lisse([[0.001, -0.004], [0.02, -0.004], [0.024, 0.0], [0.019, 0.004], [0.013, 0.002], [0.001, 0.005]]), 24)
		sceaux.append_from(sceau, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), points[k] + Vector3(0, -0.022, 0.006)))
	H._poser(sq, "Chest", P._fin(chaine), dore, Transform3D.IDENTITY, true)
	H._poser(sq, "Chest", P._fin(sceaux), cire, Transform3D.IDENTITY, true)
	perso.tenir(load(ARMES + "Weapon_Sword_2.gltf"), 1.2)


## Maître Cachet : cape grise doublée d'argent, collier de sceaux de cire, bâton-sceau plus haut qu'elle, qui fume encore.
static func _cachet(perso: Node3D, sq: Skeleton3D) -> void:
	var bronze := P.matiere(Color(0.62, 0.42, 0.22), 0.9, 0.34, 0.0, 0.5, 14.0)
	var ebene := P.matiere(Color(0.05, 0.035, 0.03), 0.0, 0.4, 0.0, 0.5, 20.0)
	var cire := P.matiere(Color(0.56, 0.54, 0.6), 0.0, 0.22, 0.0, 0.4, 20.0)
	H._cape(sq, 5, Color(0.11, 0.105, 0.135), Color(0.68, 0.68, 0.74))
	var chaine := P._debut()
	var sceaux := P._debut()
	var points := []
	for i in 21:
		var u := i / 10.0 - 1.0
		var y := 1.33 - 0.1 * (1.0 - u * u)
		var r := H._dessus(sq, Vector3(u * 0.11, y, 0), Vector3.BACK, 0.5)
		points.append(Vector3(u * 0.11, y, (r["position"].z if not r.is_empty() else 0.12) + 0.007))
	P.tige(chaine, points, 0.0035, 0.0035, 8, 0.25)
	for k in [4, 7, 10, 13, 16]:
		var sceau := P.tour(P.lisse([[0.001, -0.004], [0.017, -0.004], [0.021, 0.0], [0.016, 0.004], [0.011, 0.002], [0.001, 0.005]]), 24)
		sceaux.append_from(sceau, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), points[k] + Vector3(0, -0.02, 0.006)))
	H._poser(sq, "Chest", P._fin(chaine), bronze, Transform3D.IDENTITY, true)
	H._poser(sq, "Chest", P._fin(sceaux), cire, Transform3D.IDENTITY, true)
	# Le bâton-sceau : manche d'ébène, large cachet de bronze en haut, cire qui a coulé dessus.
	var baton := Node3D.new()
	for piece: Array in [[[[0.001, -0.75], [0.02, -0.74], [0.017, 0.0], [0.02, 0.8], [0.001, 0.82]], ebene], [[[0.02, 0.74], [0.05, 0.8], [0.06, 0.88], [0.15, 0.94], [0.165, 0.98], [0.16, 1.04], [0.14, 1.05], [0.001, 1.045]], bronze],
			[[[0.001, 1.075], [0.09, 1.07], [0.135, 1.055], [0.15, 1.045], [0.001, 1.04]], cire]]:
		var m := MeshInstance3D.new()
		m.mesh = P.tour(P.lisse(piece[0]), 32)
		m.material_override = piece[1]
		baton.add_child(m)
	perso.tenir_objet(baton, 1.8)


static func _baron(perso: Node3D, sq: Skeleton3D) -> void:
	var tige := P.matiere(Color(0.17, 0.10, 0.065), 0.0, 0.8, 0.0, 1.4, 14.0)
	var epine := P.matiere(Color(0.36, 0.25, 0.13), 0.0, 0.5)
	H._cape(sq, 5, Color(0.11, 0.17, 0.08))
	# Ronces tressées autour du chapeau.
	var tresse := P._debut()
	var epines := []
	for k in 4:
		var points := []
		for i in 61:
			var a := TAU * i / 60.0
			var o := a * 5.0 + k * TAU / 4.0
			var d := Vector3(sin(a), 0, cos(a) * 1.08)
			var p := d * (0.112 + 0.010 * cos(o)) + Vector3(0, 0.19 + 0.013 * sin(o) + 0.004 * sin(a * 3.0 + k), 0)
			points.append(p)
			if (i + k * 3) % 7 == 0:
				var dir := (d * (0.7 + 0.4 * cos(o)) + Vector3.UP * (0.6 + sin(o))).normalized()
				epines.append(_pointe(p, dir, 0.026 + 0.022 * float(i % 2), 0.0048, Vector3(cos(a), 0, -sin(a)) * 0.005))
		P.tige(tresse, points, 0.0065, 0.0065, 8, 0.12)
	_coudre(sq, "Head", P._fin(tresse), tige)
	_coudre(sq, "Head", P.pointes(epines), epine)
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 9
	for cote in [-1.0, 1.0]:
		# Épaulière : un nid de ronces entrelacées, qui épouse l'épaule.
		var nid := P._debut()
		var piquants := []
		for k in 26:
			var axe := Vector3(hasard.randf_range(0.0, 1.0), hasard.randf_range(0.2, 1.0), hasard.randf_range(-0.9, 0.9)).normalized()
			var x := axe.cross(Vector3(hasard.randf(), 0.3, hasard.randf_range(-1, 1))).normalized()
			var y := x.cross(axe)
			var points := []
			var r := hasard.randf_range(0.094, 0.114)
			for i in 15:
				var a := lerpf(-1.05, 1.05, i / 14.0)
				var d := (axe * cos(a) + x * sin(a) + y * 0.18 * sin(a * 4.0 + k)).normalized()
				points.append(Vector3(-0.012, -0.018, 0) + d * r)
				if i % 5 == k % 5 and d.y > -0.1:
					piquants.append(_pointe(points[-1], d + x * 0.3, hasard.randf_range(0.022, 0.05), 0.0055, x * 0.004))
			P.tige(nid, points, 0.0085, 0.0045, 7, 0.14)
		_epaule(sq, cote, P._fin(nid), tige)
		_epaule(sq, cote, P.pointes(piquants), epine)
	var revers := H._dessus(sq, Vector3(0.085, 1.36, 0), Vector3.BACK)
	if not revers.is_empty():
		_coudre(sq, "Chest", P.rose(0.034), P.matiere(Color(0.36, 0.02, 0.04), 0.0, 0.7, 0.0, 0.3), revers["position"] - H.liaison(sq, "Chest").origin, Vector3(75, 0, -12))
	perso.tenir(load(ARMES + "Weapon_DoubleAxe.gltf"), 1.2)


## La Commodore Sourdine : tout en gris, cape d'uniforme, bicorne, foulard remonté, épaulettes d'argent ; à la ceinture, une cloche sans battant.
static func _commodore(perso: Node3D, sq: Skeleton3D) -> void:
	var argent := P.matiere(Color(0.55, 0.58, 0.63), 0.85, 0.35, 0.0, 0.8, 12.0)
	H._cape(sq, 5, Color(0.29, 0.31, 0.35), Color(0.6, 0.63, 0.68))
	H.accessoire(sq, "femmes", "Chapeau_5", Color(0.2, 0.215, 0.245))
	_recolorer(sq.get_node("Habit_Chapeau_5"), {"Gold": Color(0.6, 0.63, 0.68), "Gold_Chapeau": Color(0.6, 0.63, 0.68), "Plume_Chapeau": Color(0.5, 0.52, 0.56)})
	H.accessoire(sq, "femmes", "Echarpe", Color(0.27, 0.29, 0.33))
	for cote in [-1.0, 1.0]:
		_epaule(sq, cote, P.tour(P.lisse([[0.0, 0.010], [0.045, 0.009], [0.058, 0.004], [0.064, 0.007], [0.069, 0.0], [0.064, -0.007], [0.052, -0.005]]), 48,
			func(a: float, u: float) -> Array: return [0.0, 0.0018 * sin(a * 36.0) * smoothstep(0.4, 0.7, u)]), argent, Vector3(0.0, 0.064, 0), -16.0)


## L'Amirale Battant : grand uniforme bleu nuit, épaulettes d'airain, deux caisses de tambour à la hanche et la mailloche en main.
static func _amirale(perso: Node3D, sq: Skeleton3D) -> void:
	var airain := P.matiere(Color(0.72, 0.48, 0.22), 0.85, 0.34, 0.0, 0.9, 12.0)
	var peau := P.matiere(Color(0.86, 0.78, 0.62), 0.0, 0.7, 0.0, 0.5)
	var rouge := P.matiere(Color(0.36, 0.05, 0.045), 0.0, 0.5)
	var corde := P.matiere(Color(0.8, 0.72, 0.55), 0.0, 0.85)
	H._cape(sq, 5, Color(0.05, 0.08, 0.16), Color(0.74, 0.5, 0.24))
	H.accessoire(sq, "femmes", "Chapeau_5", Color(0.045, 0.07, 0.145))
	_recolorer(sq.get_node("Habit_Chapeau_5"), {"Gold": Color(0.78, 0.54, 0.26), "Gold_Chapeau": Color(0.78, 0.54, 0.26), "Plume_Chapeau": Color(0.5, 0.07, 0.06)})
	for cote in [-1.0, 1.0]:
		_epaule(sq, cote, P.tour(P.lisse([[0.0, 0.012], [0.045, 0.010], [0.060, 0.004], [0.067, 0.007], [0.072, 0.0], [0.066, -0.007], [0.054, -0.005]]), 48,
			func(a: float, u: float) -> Array: return [0.0, 0.0018 * sin(a * 36.0) * smoothstep(0.4, 0.7, u)]), airain, Vector3(0.0, 0.066, 0), -16.0)
		# Une caisse par hanche : fût laqué, cercles d'airain, peau tendue, cordage en zigzag.
		var lieu := Vector3(0.235 * cote, -0.10, 0.02)
		var penche := Vector3(8.0, 0.0, -12.0 * cote)
		var r := 0.105 if cote > 0.0 else 0.085
		var h := 0.085
		_coudre(sq, "Hips", P.tour([[r, h], [r * 1.02, 0.0], [r, -h]], 40), rouge, lieu, penche)
		_coudre(sq, "Hips", P.tour(P.lisse([[0.0, h + 0.004], [r * 0.7, h + 0.004], [r * 1.0, h]]), 40), peau, lieu, penche)
		_coudre(sq, "Hips", P.tour([[r * 1.0, -h], [r * 0.7, -h - 0.003], [0.0, -h - 0.003]], 40), peau, lieu, penche)
		for y in [-h, h]:
			_coudre(sq, "Hips", P.tour(P.lisse([[r * 1.0, y + 0.012], [r * 1.09, y + 0.008], [r * 1.09, y - 0.008], [r * 1.0, y - 0.012]]), 40), airain, lieu, penche)
		var lacet := P._debut()
		for i in 12:
			var a := TAU * i / 12.0
			var b := TAU * (i + 0.5) / 12.0
			var c := TAU * (i + 1.0) / 12.0
			P.tige(lacet, [Vector3(cos(a) * r * 1.07, h, sin(a) * r * 1.07), Vector3(cos(b) * r * 1.05, -h, sin(b) * r * 1.05)], 0.0028, 0.0028, 5)
			P.tige(lacet, [Vector3(cos(b) * r * 1.05, -h, sin(b) * r * 1.05), Vector3(cos(c) * r * 1.07, h, sin(c) * r * 1.07)], 0.0028, 0.0028, 5)
		_coudre(sq, "Hips", P._fin(lacet), corde, lieu, penche)
	# La mailloche : manche de bois noir, virole d'airain, tête de feutre rouge.
	var arme := Node3D.new()
	_piece(arme, P.tour(P.lisse([[0.0, -0.13], [0.018, -0.12], [0.013, -0.05], [0.012, 0.3], [0.015, 0.62], [0.0, 0.63]]), 16), P.matiere(Color(0.07, 0.045, 0.035), 0.0, 0.35), Vector3.ZERO)
	_piece(arme, P.tour(P.lisse([[0.014, 0.53], [0.024, 0.55], [0.024, 0.58], [0.014, 0.60]]), 20), airain, Vector3.ZERO)
	_piece(arme, P.tour(P.lisse([[0.0, 0.585], [0.045, 0.6], [0.068, 0.655], [0.045, 0.71], [0.0, 0.725]]), 28), P.matiere(Color(0.5, 0.075, 0.06), 0.0, 0.95, 0.0, 1.6, 20.0), Vector3.ZERO)
	perso.tenir_objet(arme, 0.86)


## L'Amiral Vert-de-Gris : grand uniforme rongé par la mer, chapeau à plumes, épaulettes de cuivre à franges, sabre.
static func _amiral(perso: Node3D, sq: Skeleton3D) -> void:
	var cuivre := P.matiere(Color(0.24, 0.5, 0.4), 0.75, 0.5, 0.0, 1.2, 12.0)
	H._cape(sq, 5, Color(0.04, 0.2, 0.18))
	H.accessoire(sq, "hommes", "Chapeau_5", Color(0.035, 0.12, 0.11))
	_recolorer(sq.get_node("Habit_Chapeau_5"), {"Gold": Color(0.28, 0.62, 0.5), "Gold_Chapeau": Color(0.28, 0.62, 0.5)})
	for cote in [-1.0, 1.0]:
		# Plateau ovale bordé d'une torsade, longues franges tout autour.
		_epaule(sq, cote, P.tour(P.lisse([[0.0, 0.012], [0.05, 0.010], [0.066, 0.004], [0.074, 0.008], [0.080, 0.0], [0.074, -0.008], [0.06, -0.006]]), 48,
			func(a: float, u: float) -> Array: return [0.0, 0.002 * sin(a * 40.0) * smoothstep(0.4, 0.7, u)]), cuivre, Vector3(0.0, 0.072, 0), -16.0)
		var franges := P._debut()
		for i in 46:
			var a := lerpf(-1.75, 1.75, i / 45.0)
			var d := Vector3(cos(a), 0, sin(a))
			var h := 0.072 - 0.02 * cos(a)
			P.tige(franges, P.courbe(d * 0.074 + Vector3(0, h, 0), d * 0.082 + Vector3(0, h - 0.062 - 0.004 * sin(i * 2.1), 0), d * 0.006, 6), 0.0030, 0.0036, 6, 0.12)
		_epaule(sq, cote, P._fin(franges), cuivre)
	perso.tenir(load(ARMES + "Weapon_Cutlass.gltf"), 1.2)


## Bise-Noire : manteau de plumes de corbeau sur les épaules, écharpe, et des vents volés plein les flacons, à la ceinture et dans le dos.
static func _bise_noire(perso: Node3D, sq: Skeleton3D) -> void:
	var noire := P.matiere(Color(0.03, 0.045, 0.075), 0.1, 0.38)
	var grise := P.matiere(Color(0.3, 0.38, 0.46), 0.0, 0.6)
	var fer := P.matiere(Color(0.45, 0.5, 0.56), 0.8, 0.4)
	H._cape(sq, 5, Color(0.045, 0.07, 0.12), Color(0.5, 0.58, 0.66))
	H.accessoire(sq, "femmes", "Echarpe", Color(0.34, 0.5, 0.62))
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 12
	for cote in [-1.0, 1.0]:
		for rang in 2:
			var plumes := []
			for i in 13:
				var a := lerpf(-1.5, 1.5, i / 12.0) + hasard.randf_range(-0.06, 0.06)
				var d := Vector3(cos(a), 0, sin(a))
				var l := (0.17 if rang == 0 else 0.11) * hasard.randf_range(0.85, 1.15)
				plumes.append([P.courbe(d * 0.02 + Vector3(0, 0.075 + 0.012 * rang, 0), d * (0.06 + l * 0.7) + Vector3(0, 0.075 - l * 0.62, 0), d * 0.03 + Vector3(0, 0.035, 0), 8), Vector3.UP.cross(d), 0.017 - 0.004 * rang])
			_epaule(sq, cote, P.rubans(plumes), noire if rang == 0 else grise, Vector3.ZERO, -14.0)
	# Trois flacons dans le dos, quatre à la ceinture : un vent y tourne, pâle.
	var verre := H._matiere(Color(0.7, 0.88, 0.98, 0.3), 0.0, 0.05)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var vent := _brillant(Color(0.55, 0.85, 1.0), 1.4)
	var fiole := P.tour(P.lisse([[0.0, -0.09], [0.035, -0.088], [0.04, -0.06], [0.04, 0.02], [0.016, 0.055], [0.014, 0.085]]), 28)
	var bouchon := P.tour(P.lisse([[0.0, 0.078], [0.019, 0.08], [0.019, 0.108], [0.0, 0.112]]), 18)
	var tourne := P._debut()
	var fil := []
	for i in 40:
		var u := i / 39.0
		fil.append(Vector3(cos(u * 22.0) * 0.026 * (1.0 - u * 0.5), -0.075 + 0.11 * u, sin(u * 22.0) * 0.026 * (1.0 - u * 0.5)))
	P.tige(tourne, fil, 0.004, 0.002, 5)
	var spirale := P._fin(tourne)
	for i in 3:
		var ou := Vector3((i - 1) * 0.1, 0.02 + 0.05 * absf(i - 1.0) * -1.0, -0.2)
		var rot := Vector3(0, i * 40.0, (1 - i) * 16.0)
		for m: Array in [[fiole, verre], [bouchon, fer], [spirale, vent]]:
			_coudre(sq, "Chest", m[0], m[1], ou, rot, Vector3.ONE * 1.35)
	for i in 4:
		var a: float = [-0.75, -0.35, 0.4, 0.8][i]
		var dehors := Vector3(sin(a), 0, cos(a))
		var r := H._dessus(sq, Vector3(0, 1.02, 0), dehors, 0.4)
		var p: Vector3 = r.get("position", Vector3(0, 1.02, 0) + dehors * 0.16)
		for m: Array in [[fiole, verre], [bouchon, fer], [spirale, vent]]:
			_coudre(sq, "Hips", m[0], m[1], p + dehors * 0.03 - H.liaison(sq, "Hips").origin, Vector3(0, i * 70.0, 0), Vector3.ONE * 0.75)
	perso.tenir(load(ARMES + "Weapon_Dagger.gltf"), 0.75)


## Maître Rabot : tablier de cuir, écailles volées sur les épaules et dans le dos comme une carapace, peignes à la ceinture, grand racloir.
static func _maitre_rabot(perso: Node3D, sq: Skeleton3D) -> void:
	var ecaille := Ecailles.matiere(true)
	var cuir := P.matiere(Color(0.2, 0.095, 0.04), 0.0, 0.55, 0.0, 1.0, 12.0)
	var fer := P.matiere(Color(0.5, 0.48, 0.45), 0.85, 0.35, 0.0, 0.9, 10.0)
	for cote in [-1.0, 1.0]:
		for i in 3:
			var t := Ecailles.accrochee(Vector3(0.0, 0.115 - 0.035 * i, 0), Vector3(1.0, -0.75 - 0.35 * i, 0), Vector3(0.6, 1, 0), 0.2 - 0.02 * i, 0.27 - 0.02 * i)
			var st := P._debut()
			st.append_from(Ecailles.forme(i), 0, t)
			_epaule(sq, cote, P._fin(st), ecaille, Vector3(-0.02 + 0.03 * i, 0, 0))
	# La carapace du dos : cinq plaques qui se recouvrent.
	for k: Array in [[0.0, 0.26, 0.32, 0.4], [-0.12, 0.13, 0.3, 0.3], [0.12, 0.13, 0.3, 0.3], [0.0, 0.05, 0.36, 0.34], [0.0, -0.14, 0.27, 0.3]]:
		var st := P._debut()
		st.append_from(Ecailles.forme(int(k[1] * 50.0)), 0, Ecailles.accrochee(Vector3.ZERO, Vector3(k[0] * 0.5, -1, -0.12), Vector3(k[0] * 2.0, 0.05, -1), k[2], k[3]))
		_coudre(sq, "Chest", P._fin(st), ecaille, Vector3(k[0], k[1], -0.165 - 0.015 * (0.3 - k[1])))
	# Tablier : une bavette et un devant qui pend, cousus au plus près du corps.
	var bande := P._debut()
	for i in 9:
		var y := 1.32 - i * 0.062
		var r := H._dessus(sq, Vector3(0, y, 0), Vector3.BACK, 0.5)
		var z: float = (r["position"].z if not r.is_empty() else 0.15) + 0.012
		if i < 8:
			var r2 := H._dessus(sq, Vector3(0, y - 0.062, 0), Vector3.BACK, 0.5)
			var z2: float = (r2["position"].z if not r2.is_empty() else 0.15) + 0.012
			var l := 0.11 + 0.012 * i
			for q: Array in [[Vector3(-l, y, z - 0.035), Vector3(0, y, z)], [Vector3(0, y, z), Vector3(l, y, z - 0.035)]]:
				var a: Vector3 = q[0]
				var b: Vector3 = q[1]
				var c := Vector3(b.x * 1.05, y - 0.062, b.z - z + z2)
				var d := Vector3(a.x * 1.05, y - 0.062, a.z - z + z2)
				for p: Vector3 in [a, b, c, a, c, d]:
					bande.add_vertex(p)
	var o := H.liaison(sq, "Hips").origin
	cuir.cull_mode = BaseMaterial3D.CULL_DISABLED
	_coudre(sq, "Hips", P._fin(bande), cuir, -o)
	# Peignes et ciseaux à la ceinture.
	for i in 5:
		var a: float = [-0.9, -0.6, -0.3, 0.55, 0.85][i]
		var dehors := Vector3(sin(a), 0, cos(a))
		var r := H._dessus(sq, Vector3(0, 1.0, 0), dehors, 0.4)
		var p: Vector3 = r.get("position", Vector3(0, 1.0, 0) + dehors * 0.16)
		var st := P._debut()
		if i < 3:
			st.append_from(Ecailles.forme(i), 0, Ecailles.accrochee(Vector3(0, 0.05, 0), Vector3.DOWN, dehors, 0.17, 0.12))
		else:
			P.tige(st, [Vector3(0, 0.08, 0), Vector3(0, 0, 0), Vector3(0, -0.16, 0)], 0.018, 0.008, 6)
		_coudre(sq, "Hips", P._fin(st), ecaille if i < 3 else fer, p + dehors * 0.025 - o)
	perso.tenir_objet(_racloir(), 1.5)


## Grand racloir : manche de bois, lame large en demi-lune.
static func _racloir() -> Node3D:
	var objet := Node3D.new()
	var manche := P._debut()
	P.tige(manche, [Vector3(0, -0.45, 0), Vector3(0.008, 0.1, 0), Vector3(0, 0.95, 0)], 0.021, 0.017, 9, 0.1)
	_piece(objet, P._fin(manche), P.matiere(Color(0.24, 0.13, 0.06), 0.0, 0.7), Vector3.ZERO)
	var lame := P._debut()
	for i in 20:
		var a := lerpf(0.0, PI, i / 20.0)
		var b := lerpf(0.0, PI, (i + 1) / 20.0)
		for z: float in [-1.0, 1.0]:
			var q := [Vector3(cos(a) * 0.09, 0.93 + sin(a) * 0.05, z * 0.012), Vector3(cos(b) * 0.09, 0.93 + sin(b) * 0.05, z * 0.012), Vector3(cos(b) * 0.25, 0.95 + sin(b) * 0.24, 0.0), Vector3(cos(a) * 0.25, 0.95 + sin(a) * 0.24, 0.0)]
			for k: int in ([0, 1, 2, 0, 2, 3] if z > 0.0 else [0, 2, 1, 0, 3, 2]):
				lame.add_vertex(q[k])
	_piece(objet, P._fin(lame), P.matiere(Color(0.62, 0.6, 0.56), 0.9, 0.28, 0.0, 0.6, 14.0), Vector3.ZERO)
	return objet


## Le disque qu'il lance : six écailles en étoile, taillées en dents.
static func disque() -> Node3D:
	var objet := Node3D.new()
	var st := P._debut()
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		st.append_from(Ecailles.forme(i), 0, Ecailles.accrochee(Vector3.UP * 0.02 * (i % 2), d + Vector3(-d.z, 0, d.x) * 0.35, Vector3.UP, 0.62, 0.5))
	_piece(objet, P._fin(st), Ecailles.matiere(true), Vector3.ZERO)
	return objet


## Marchand d'Heures : cape d'ocre, haut-de-forme, une roue dentée sur chaque épaule, un cadran sur la poitrine et, dans le dos, un sablier de
## bronze où luisent les heures qu'il a achetées.
static func _marchand_heures(perso: Node3D, sq: Skeleton3D) -> void:
	var laiton := P.matiere(Color(0.62, 0.4, 0.15), 0.85, 0.34, 0.0, 0.9, 11.0)
	var fonce := P.matiere(Color(0.2, 0.12, 0.05), 0.7, 0.5, 0.0, 1.0, 9.0)
	H._cape(sq, 5, Color(0.5, 0.27, 0.08))
	H.accessoire(sq, "hommes", "Chapeau_5", Color(0.2, 0.08, 0.05))
	_recolorer(sq.get_node("Habit_Chapeau_5"), {"Gold": Color(0.8, 0.56, 0.24), "Gold_Chapeau": Color(0.8, 0.56, 0.24)})
	for cote in [-1.0, 1.0]:
		_epaule(sq, cote, _roue(0.1, 14, 0.016), laiton, Vector3(0.012, 0.075, 0), -18.0)
		_epaule(sq, cote, _roue(0.058, 9, 0.016), fonce, Vector3(0.004, 0.095, 0.02), -18.0)
	# Le sablier du dos : deux plateaux dentés, quatre tiges, le verre et son sable de lumière.
	var dos := Vector3(0, 0.1, -0.215)
	for y in [-0.2, 0.2]:
		_coudre(sq, "Chest", _roue(0.105, 16, 0.02), laiton, dos + Vector3(0, y, 0))
	var tiges := P._debut()
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.086
		P.tige(tiges, [d + Vector3(0, -0.2, 0), d, d + Vector3(0, 0.2, 0)], 0.008, 0.008)
	_coudre(sq, "Chest", P._fin(tiges), fonce, dos)
	var verre := H._matiere(Color(0.75, 0.9, 0.82, 0.25), 0.0, 0.06)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_coudre(sq, "Chest", P.tour(P.lisse([[0.03, -0.185], [0.074, -0.16], [0.078, -0.1], [0.04, -0.035], [0.012, 0.0], [0.04, 0.035], [0.078, 0.1], [0.074, 0.16], [0.03, 0.185]]), 32), verre, dos)
	_coudre(sq, "Chest", P.tour(P.lisse([[0.008, 0.02], [0.03, 0.045], [0.068, 0.1], [0.066, 0.155], [0.02, 0.178]]), 28), _brillant(Color(1.0, 0.62, 0.2), 1.5), dos)
	# Le cadran sur la poitrine.
	_coudre(sq, "Chest", _roue(0.05, 12, 0.012), laiton, Vector3(0, 0.06, 0.165), Vector3(90, 0, 0))
	perso.tenir(load(ARMES + "Weapon_Cutlass.gltf"), 1.15)


## Roue dentée à plat (axe Y), avec un moyeu.
static func _roue(rayon: float, dents: int, epais: float) -> ArrayMesh:
	return P.tour([[0.0, epais * 1.5], [rayon * 0.2, epais * 1.4], [rayon * 0.26, epais * 0.5], [rayon * 0.62, epais * 0.5], [rayon * 0.68, epais], [rayon * 0.86, epais],
		[rayon, epais * 0.7], [rayon, -epais * 0.7], [rayon * 0.86, -epais], [0.0, -epais]], dents * 8,
		func(a: float, u: float) -> Array: return [rayon * 0.09 * clampf(sin(a * dents) * 3.0, -1.0, 1.0) * float(u > 0.6 and u < 0.85), 0.0])


## Le Marteleur : une seule épaule de fer, cerclée de cuivre, un long tablier brûlé, des bracelets de forçat, un marteau-pilon fendu de lave.
static func _marteleur(perso: Node3D, sq: Skeleton3D) -> void:
	var fer := P.matiere(Color(0.13, 0.12, 0.125), 0.85, 0.42, 0.0, 1.1, 8.0)
	var cuivre := P.matiere(Color(0.62, 0.3, 0.14), 0.9, 0.36, 0.0, 0.9, 9.0)
	var cuir := P.matiere(Color(0.13, 0.065, 0.04), 0.0, 0.66, 0.0, 1.3, 14.0)
	var feu := _brillant(Color(1.0, 0.3, 0.05), 1.9)
	_epaule(sq, 1.0, P.epauliere(0.128, 5), fer, Vector3(-0.012, -0.008, 0), -18.0)
	var rivets := []
	for i in 7:
		var a := -1.1 + 0.37 * i
		var d := Vector3(0.62, 0.7, a * 0.9).normalized()
		rivets.append(_pointe(Vector3(-0.012, -0.008, 0) + d * 0.122, d, 0.02, 0.011, Vector3.ZERO))
	_epaule(sq, 1.0, P.pointes(rivets, 10), cuivre)
	# Tablier fendu, rongé par le feu dans le bas.
	var tablier := P._debut()
	for j in 31:
		var v := j / 30.0
		for i in 31:
			var u := i / 15.0 - 1.0
			var bas := 0.46 + 0.035 * sin(u * 13.0) + 0.03 * sin(u * 31.0 + 1.0)
			var y := lerpf(1.04, bas, v)
			var a := u * lerpf(1.0, 0.82, v)
			var r := lerpf(0.166, 0.205, smoothstep(0.0, 0.5, v)) + 0.008 * sin(u * 6.0 + 2.0) * v
			tablier.set_uv(Vector2(u, v))
			tablier.add_vertex(Vector3(sin(a) * r * 1.12, y, cos(a) * r))
	for j in 30:
		for i in 30:
			if j > 15 and (i == 15):
				continue
			var k := j * 31 + i
			for c in [0, 1, 31, 1, 32, 31]:
				tablier.add_index(k + c)
	_coudre(sq, "Hips", P._fin(tablier), cuir, -H.liaison(sq, "Hips").origin)
	H._gants(sq, 3, Color(0.1, 0.085, 0.08))
	# Le marteau-pilon.
	var masse := Node3D.new()
	_piece(masse, _bois_tordu(1.5, 0.023), P.matiere(Color(0.14, 0.075, 0.045), 0.0, 0.7, 0.0, 1.3), Vector3.ZERO)
	var tete := P.tour([[0.0, -0.29], [0.135, -0.29], [0.15, -0.27], [0.15, -0.17], [0.118, -0.13], [0.118, 0.13], [0.15, 0.17], [0.15, 0.27], [0.135, 0.29], [0.0, 0.29]], 6)
	_piece(masse, tete, fer, Vector3(0, 0.72, 0), Vector3(90, 30, 0))
	for z in [-0.15, 0.15]:
		_piece(masse, H._cylindre(0.152, 0.152, 0.022, 6), feu, Vector3(0, 0.72, z), Vector3(90, 30, 0))
	_piece(masse, H._cylindre(0.05, 0.05, 0.2, 12), cuivre, Vector3(0, 0.56, 0))
	perso.tenir_objet(masse, 1.65, {"prise": -0.35})
