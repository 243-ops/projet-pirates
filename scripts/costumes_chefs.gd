extends RefCounted
## Les costumes des chefs d'île. Même squelette et mêmes proportions que le pirate du joueur
## (tenues modulaires Quaternius), recolorés, avec des accessoires faits en code.
## Positions en mètres dans l'espace du squelette au repos (+Z = devant), voir habillage.gd.

const H = preload("res://scripts/habillage.gd")
const ARMES := "res://assets/quaternius/pirate-kit/"

## id → tenue de base et couleurs de remplacement des matières du modèle.
const TENUES := {
	"mycelia": {"tenue": "femmes/Witch", "couleurs": {"Purple": Color(0.32, 0.06, 0.1), "Brown2": Color(0.5, 0.38, 0.3),
		"Skin": Color(0.78, 0.66, 0.72), "Hair_Black": Color(0.85, 0.82, 0.78), "Brown": Color(0.22, 0.13, 0.12)}},
	"marais": {"tenue": "hommes/Farmer,Farmer,Farmer,Adventurer", "couleurs": {"Skin": Color(0.36, 0.5, 0.46), "LightBlue": Color(0.1, 0.2, 0.2),
		"Red": Color(0.14, 0.26, 0.24), "Beige": Color(0.3, 0.36, 0.28), "Brown": Color(0.12, 0.13, 0.1), "Brown2": Color(0.1, 0.12, 0.1),
		"Hair": Color(0.12, 0.22, 0.16), "Eyebrows": Color(0.1, 0.18, 0.14)}},
	"braisebec": {"tenue": "hommes/Beach,Worker,Worker,Punk", "couleurs": {"Skin": Color(0.42, 0.2, 0.13), "Red": Color(1.0, 0.4, 0.08),
		"Red_Dark": Color(0.2, 0.1, 0.07), "Worker_Yellow": Color(0.3, 0.16, 0.08), "Worker_Vest": Color(0.25, 0.13, 0.07), "White": Color(0.2, 0.17, 0.16),
		"LightBrown": Color(0.14, 0.1, 0.09), "Grey": Color(0.12, 0.11, 0.12), "Hair": Color(1.0, 0.4, 0.08), "Eyebrows": Color(1.0, 0.45, 0.1), "LightBlue": Color(0.2, 0.15, 0.13)}},
	"givre": {"tenue": "hommes/King", "couleurs": {"Skin": Color(0.6, 0.74, 0.85), "Blue": Color(0.12, 0.24, 0.4), "Gold": Color(0.7, 0.88, 1.0),
		"Beige": Color(0.75, 0.82, 0.9), "Metal": Color(0.55, 0.68, 0.8), "Metal_Dark": Color(0.25, 0.33, 0.45), "DarkBrown": Color(0.16, 0.18, 0.24)}},
	"coques": {"tenue": "hommes/Suit", "couleurs": {"Skin": Color(0.42, 0.62, 0.55), "Suit": Color(0.05, 0.22, 0.2), "Black": Color(0.05, 0.1, 0.1),
		"Tie": Color(0.75, 0.6, 0.25), "White": Color(0.62, 0.74, 0.66), "DarkBrown": Color(0.1, 0.09, 0.08), "Grey": Color(0.1, 0.16, 0.16),
		"Hair": Color(0.65, 0.75, 0.7), "Eyebrows": Color(0.65, 0.75, 0.7)}},
	"orvelane": {"tenue": "hommes/King,Adventurer,Adventurer,Farmer", "couleurs": {"Blue": Color(0.13, 0.2, 0.1), "Gold": Color(0.42, 0.36, 0.16), "Beige": Color(0.4, 0.34, 0.24),
		"Metal": Color(0.3, 0.3, 0.26), "Metal_Dark": Color(0.16, 0.16, 0.14), "DarkBrown": Color(0.12, 0.08, 0.06), "Brown": Color(0.16, 0.1, 0.07), "Hair": Color(0.32, 0.3, 0.26),
		"Eyebrows": Color(0.32, 0.3, 0.26), "Skin": Color(0.72, 0.6, 0.5), "LightBlue": Color(0.16, 0.2, 0.12), "Red": Color(0.3, 0.06, 0.06)}},
}


static func habiller(perso: Node3D, id: String) -> void:
	perso.changer_tenue(TENUES[id]["tenue"])
	for maillage in perso.modele.find_children("*", "MeshInstance3D", true, false):
		# Le pistolet ou l'épée fournis avec certaines tenues sont enlevés.
		if maillage.name in ["Pistol", "Sword", "Backpack"]:
			maillage.hide()
			continue
		_recolorer(maillage, TENUES[id]["couleurs"])
	var sq: Skeleton3D = perso.squelette
	match id:
		"mycelia": _amanite(perso, sq)
		"marais": _veilleur(perso, sq)
		"braisebec": _forgeron(perso, sq)
		"givre": _mordgel(perso, sq)
		"coques": _amiral(perso, sq)
		"orvelane": _baron(perso, sq)


static func _recolorer(maillage: MeshInstance3D, couleurs: Dictionary) -> void:
	for i in maillage.mesh.get_surface_count():
		var m := maillage.mesh.surface_get_material(i) as StandardMaterial3D
		if m and couleurs.has(m.resource_name):
			var copie: StandardMaterial3D = m.duplicate()
			copie.albedo_color = couleurs[m.resource_name]
			maillage.set_surface_override_material(i, copie)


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


## Dame Amanite : grand chapeau d'amanite, collerette de lamelles, cape sombre, bâton à spores.
static func _amanite(perso: Node3D, sq: Skeleton3D) -> void:
	var rouge := H._matiere(Color(0.62, 0.05, 0.06), 0.0, 0.35)
	var creme := H._matiere(Color(0.93, 0.87, 0.76))
	H._pres_de(sq, "Head", H._sphere(0.42, 0.36, true), rouge, Vector3(0, 0.17, 0), Vector3(-7, 0, 0))
	H._pres_de(sq, "Head", H._cylindre(0.415, 0.12, 0.07, 32), creme, Vector3(0, 0.14, 0), Vector3(-7, 0, 0))
	for p in [Vector3(0, 0.51, 0.02), Vector3(0.2, 0.43, 0.1), Vector3(-0.17, 0.44, 0.15), Vector3(0.08, 0.41, 0.26), Vector3(-0.31, 0.32, 0.05),
			Vector3(0.33, 0.3, 0.02), Vector3(-0.12, 0.44, -0.2), Vector3(0.2, 0.39, -0.2), Vector3(-0.2, 0.3, 0.29)]:
		H._pres_de(sq, "Head", H._sphere(0.045, 0.05), creme, p)
	H._cape(sq, 5, Color(0.3, 0.05, 0.09))
	for i in 9:
		var a := deg_to_rad(-120.0 + 30.0 * i)
		H._pres_de(sq, "Neck", H._cylindre(0.0, 0.05, 0.2, 5), creme, Vector3(sin(a) * 0.15, 0.04, cos(a) * 0.12 - 0.02),
			Vector3(rad_to_deg(cos(a)) * 0.6, 0, -rad_to_deg(sin(a)) * 0.6))
	var baton := Node3D.new()
	_piece(baton, H._cylindre(0.022, 0.03, 1.7, 7), H._matiere(Color(0.3, 0.2, 0.14)), Vector3.ZERO)
	_piece(baton, H._sphere(0.17, 0.17, true), rouge, Vector3(0, 0.86, 0))
	_piece(baton, H._sphere(0.09), _brillant(Color(0.85, 0.4, 1.0), 3.0), Vector3(0, 0.8, 0))
	perso.tenir_objet(baton, 1.75, {"incline": -25.0})


## Le Veilleur Noyé : ciré à capuche, algues et coquillages, lanterne allumée, ancre en guise d'arme.
static func _veilleur(perso: Node3D, sq: Skeleton3D) -> void:
	var cire := H._matiere(Color(0.12, 0.2, 0.17), 0.1, 0.35)
	cire.cull_mode = BaseMaterial3D.CULL_DISABLED
	H._cape(sq, 4, Color(0.1, 0.17, 0.15))
	H._pres_de(sq, "Head", H._sphere(0.17, 0.2, true), cire, Vector3(0, 0.13, -0.02), Vector3(-10, 0, 0))
	H._pres_de(sq, "Head", H._cylindre(0.17, 0.3, 0.035, 26), cire, Vector3(0, 0.13, -0.04), Vector3(-12, 0, 0))
	var algue := H._matiere(Color(0.16, 0.36, 0.14))
	for i in 9:
		var a := TAU * i / 9.0
		H._pres_de(sq, "Neck", H._boite(Vector3(0.03, 0.2 + 0.09 * (i % 3), 0.012)), algue,
			Vector3(sin(a) * 0.17, -0.12 - 0.045 * (i % 3), cos(a) * 0.14), Vector3(0, rad_to_deg(a), 6.0 * (i % 3 - 1)))
	var nacre := H._matiere(Color(0.75, 0.72, 0.62))
	for p in [Vector3(0.17, 0.1, 0.02), Vector3(0.2, 0.06, 0.06), Vector3(0.15, 0.13, 0.07), Vector3(-0.18, 0.08, -0.03), Vector3(-0.15, 0.12, 0.04)]:
		H._pres_de(sq, "Chest", H._cylindre(0.012, 0.036, 0.05, 6), nacre, p, Vector3(0, 0, -45 if p.x > 0.0 else 45))
	for x in [-0.035, 0.035]:
		H._pres_de(sq, "Head", H._sphere(0.017), _brillant(Color(0.5, 1.0, 0.65), 5.0), Vector3(x, 0.095, 0.1))
	# La lanterne pend à la main gauche.
	H._sur_os(sq, "Wrist.L", H._anneau(0.06, 0.075), H._matiere(Color(0.2, 0.2, 0.2), 0.7, 0.5), Vector3(0, 0.12, 0))
	H._sur_os(sq, "Wrist.L", H._cylindre(0.08, 0.08, 0.2, 6), _brillant(Color(0.5, 1.0, 0.6), 4.0), Vector3(0, 0.28, 0))
	H._sur_os(sq, "Wrist.L", H._cylindre(0.1, 0.1, 0.03, 6), H._matiere(Color(0.2, 0.2, 0.2), 0.7, 0.5), Vector3(0, 0.17, 0))
	H._sur_os(sq, "Wrist.L", H._cylindre(0.1, 0.1, 0.03, 6), H._matiere(Color(0.2, 0.2, 0.2), 0.7, 0.5), Vector3(0, 0.39, 0))
	var ancre := Node3D.new()
	var modele_ancre: Node3D = load(ARMES + "Prop_Anchor.gltf").instantiate()
	modele_ancre.rotation_degrees = Vector3(-90, 0, 0)
	ancre.add_child(modele_ancre)
	perso.tenir_objet(ancre, 1.2, {"prise": -0.17})


## Henrik Cœur-de-Forge : torse nu fendu de lave, épaulières d'enclume, tablier, masse chauffée à blanc.
static func _forgeron(perso: Node3D, sq: Skeleton3D) -> void:
	var fer := H._matiere(Color(0.1, 0.09, 0.1), 0.8, 0.45)
	var cuir := H._matiere(Color(0.2, 0.11, 0.06))
	var lave := _brillant(Color(1.0, 0.36, 0.06), 5.0)
	H._pres_de(sq, "Chest", H._sphere(0.06), lave, Vector3(0.03, 0.03, 0.115))
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		H._pres_de(sq, "Chest", H._boite(Vector3(0.014, 0.1 + 0.03 * (i % 2), 0.02)), lave,
			Vector3(0.03 + sin(a) * 0.095, 0.03 + cos(a) * 0.09, 0.115 - absf(sin(a)) * 0.012), Vector3(0, 0, -rad_to_deg(a) + 18.0 * (i % 3 - 1)))
	for cote in [-1.0, 1.0]:
		H._pres_de(sq, "UpperArm.L" if cote > 0.0 else "UpperArm.R", H._sphere(0.125, 0.15, true), fer, Vector3(0.0, -0.01, 0), Vector3(0, 0, -24 * cote))
		for i in 3:
			H._pres_de(sq, "UpperArm.L" if cote > 0.0 else "UpperArm.R", H._cylindre(0.0, 0.03, 0.12, 5), fer,
				Vector3((0.03 + 0.035 * i) * cote, 0.15 - 0.03 * i, 0), Vector3(0, 0, -(12.0 + 20.0 * i) * cote))
	H._pres_de(sq, "Hips", H._boite(Vector3(0.3, 0.42, 0.03)), cuir, Vector3(0, -0.1, 0.15), Vector3(-6, 0, 0))
	H._pres_de(sq, "Hips", H._anneau(0.15, 0.185), fer, Vector3(0, 0.1, 0))
	H._pres_de(sq, "Hips", H._cylindre(0.05, 0.05, 0.03, 8), lave, Vector3(0, 0.1, 0.18), Vector3(90, 0, 0))
	H._gants(sq, 5, Color(0.12, 0.1, 0.1))
	# Barbe de braise.
	for i in 5:
		var x := -0.05 + 0.025 * i
		H._pres_de(sq, "Head", H._cylindre(0.03, 0.0, 0.15 - 1.1 * absf(x), 5), _brillant(Color(1.0, 0.42, 0.08), 1.8), Vector3(x, -0.045, 0.09 - absf(x) * 0.4))
	var masse := Node3D.new()
	_piece(masse, H._cylindre(0.028, 0.028, 1.3, 8), cuir, Vector3.ZERO)
	_piece(masse, H._boite(Vector3(0.24, 0.24, 0.42)), fer, Vector3(0, 0.62, 0))
	_piece(masse, H._boite(Vector3(0.25, 0.25, 0.1)), lave, Vector3(0, 0.62, 0.18))
	_piece(masse, H._boite(Vector3(0.25, 0.25, 0.1)), lave, Vector3(0, 0.62, -0.18))
	perso.tenir_objet(masse, 1.45, {"prise": -0.35})


## Mordgel : roi des glaces, couronne et épaules hérissées de cristaux, col de fourrure, double hache.
static func _mordgel(perso: Node3D, sq: Skeleton3D) -> void:
	var glace := _brillant(Color(0.5, 0.82, 1.0), 0.7)
	glace.roughness = 0.08
	var fourrure := H._matiere(Color(0.86, 0.9, 0.95))
	H._cape(sq, 4, Color(0.55, 0.66, 0.78))
	for i in 9:
		var a := TAU * i / 9.0
		H._pres_de(sq, "Head", H._cylindre(0.0, 0.028, 0.2 + 0.07 * (i % 2), 5), glace, Vector3(sin(a) * 0.115, 0.27, cos(a) * 0.115),
			Vector3(rad_to_deg(cos(a)) * 0.25, 0, -rad_to_deg(sin(a)) * 0.25))
	for i in 14:
		var a := TAU * i / 14.0
		H._pres_de(sq, "Neck", H._sphere(0.055), fourrure, Vector3(sin(a) * 0.17, -0.05, cos(a) * 0.12 - 0.02))
	for cote in [-1.0, 1.0]:
		for i in 4:
			H._pres_de(sq, "UpperArm.L" if cote > 0.0 else "UpperArm.R", H._cylindre(0.0, 0.045 - 0.005 * i, 0.32 - 0.05 * i, 5), glace,
				Vector3((0.0 + 0.03 * i) * cote, 0.13 - 0.02 * i, -0.05 + 0.035 * i), Vector3(8 * (i - 1.5), 0, -(14.0 + 17.0 * i) * cote))
	for i in 5:
		var x := -0.05 + 0.025 * i
		H._pres_de(sq, "Head", H._cylindre(0.026, 0.0, 0.2 - 1.6 * absf(x), 5), glace, Vector3(x, -0.08, 0.1 - absf(x) * 0.4))
	perso.tenir(load(ARMES + "Weapon_DoubleAxe.gltf"), 1.15)


## Le Baron Ronce : couronne et épaulières de ronces, cape élimée vert sombre, barbe grise, hache de bûcheron.
static func _baron(perso: Node3D, sq: Skeleton3D) -> void:
	var tige := H._matiere(Color(0.17, 0.1, 0.07), 0.0, 0.85)
	var epine := H._matiere(Color(0.5, 0.42, 0.24), 0.0, 0.5)
	H._cape(sq, 5, Color(0.11, 0.17, 0.08))
	# Couronne : trois tiges tressées, inclinées chacune à sa façon, hérissées d'épines.
	for k in 3:
		for i in 14:
			var a := TAU * i / 14.0
			var h := 0.19 + 0.02 * sin(a * 3.0 + k * 2.1)
			H._pres_de(sq, "Head", H._cylindre(0.011, 0.011, 0.075, 6), tige, Vector3(sin(a) * 0.125, h, cos(a) * 0.135), Vector3(0, rad_to_deg(a), 90 + 12 * (k - 1)))
	for i in 11:
		var a := TAU * i / 11.0
		H._pres_de(sq, "Head", H._cylindre(0.0, 0.014, 0.075 + 0.05 * (i % 2), 5), epine, Vector3(sin(a) * 0.14, 0.235, cos(a) * 0.15), Vector3(rad_to_deg(cos(a) * 0.45), 0, rad_to_deg(-sin(a) * 0.45)))
	for cote in [-1.0, 1.0]:
		var os := "UpperArm.L" if cote > 0.0 else "UpperArm.R"
		H._pres_de(sq, os, H._sphere(0.1, 0.12, true), tige, Vector3(0.01 * cote, 0.03, 0), Vector3(0, 0, -20 * cote))
		for i in 6:
			var a := TAU * i / 6.0
			H._pres_de(sq, os, H._cylindre(0.0, 0.018, 0.15, 5), epine, Vector3((0.02 + 0.05 * cos(a)) * cote, 0.12, 0.06 * sin(a)), Vector3(rad_to_deg(sin(a) * 0.6), 0, rad_to_deg(-cos(a) * 0.6 - 0.3) * cote))
	# Barbe grise en pointe, une rose fanée au col.
	for i in 5:
		var x := -0.04 + 0.02 * i
		H._pres_de(sq, "Head", H._cylindre(0.022, 0.004, 0.16 - 1.6 * absf(x), 5), H._matiere(Color(0.36, 0.33, 0.29)), Vector3(x, -0.05, 0.1 - absf(x) * 0.4), Vector3(-6, 0, 50.0 * x))
	H._pres_de(sq, "Chest", H._sphere(0.03), H._matiere(Color(0.45, 0.05, 0.07)), Vector3(0.07, 0.1, 0.13))
	perso.tenir(load(ARMES + "Weapon_DoubleAxe.gltf"), 1.2)


## L'Amiral Vert-de-Gris : grand uniforme rongé par la mer, bicorne, épaulettes de cuivre, sabre fantôme.
static func _amiral(perso: Node3D, sq: Skeleton3D) -> void:
	var cuivre := H._matiere(Color(0.28, 0.62, 0.5), 0.7, 0.45)
	var drap := H._matiere(Color(0.04, 0.15, 0.14))
	H._cape(sq, 5, Color(0.04, 0.2, 0.18))
	# Bicorne : une demi-sphère très aplatie, large d'une épaule à l'autre, avec un galon.
	var tete := sq.get_bone_global_rest(sq.find_bone("Head")).origin
	H._poser(sq, "Head", H._sphere(0.3, 0.3, true), drap, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.42)), tete + Vector3(0, 0.16, 0)))
	H._poser(sq, "Head", H._anneau(0.292, 0.306), cuivre, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.42)), tete + Vector3(0, 0.17, 0)))
	H._pres_de(sq, "Head", H._cylindre(0.05, 0.05, 0.02, 8), cuivre, Vector3(0, 0.27, 0.125), Vector3(65, 0, 0))
	H._pres_de(sq, "Head", H._sphere(0.04, 0.36), H._matiere(Color(0.7, 0.85, 0.78)), Vector3(0.2, 0.42, 0.0), Vector3(0, 0, -38))
	for cote in [-1.0, 1.0]:
		var os := "UpperArm.L" if cote > 0.0 else "UpperArm.R"
		H._pres_de(sq, os, H._cylindre(0.09, 0.09, 0.03, 14), cuivre, Vector3(0.01 * cote, 0.07, 0), Vector3(0, 0, -12 * cote))
		for i in 7:
			var a := PI * i / 6.0
			H._pres_de(sq, os, H._cylindre(0.011, 0.011, 0.1, 5), cuivre, Vector3((0.01 + sin(a) * 0.085) * cote, 0.02, cos(a) * 0.085))
	for i in 4:
		for x in [-0.06, 0.06]:
			H._pres_de(sq, "Chest", H._sphere(0.014), cuivre, Vector3(x, 0.09 - 0.075 * i, 0.125))
	# Longue barbe d'algues et regard de fantôme.
	for i in 7:
		var x := -0.06 + 0.02 * i
		H._pres_de(sq, "Head", H._cylindre(0.018, 0.004, 0.24 - 1.7 * absf(x), 5), H._matiere(Color(0.2, 0.42, 0.32)), Vector3(x, -0.09, 0.09 - absf(x) * 0.4), Vector3(4.0 * (i % 3 - 1), 0, 60.0 * x))
	for x in [-0.035, 0.035]:
		H._pres_de(sq, "Head", H._sphere(0.016), _brillant(Color(0.4, 1.0, 0.8), 5.0), Vector3(x, 0.095, 0.1))
	perso.tenir(load(ARMES + "Weapon_Cutlass.gltf"), 1.2)
