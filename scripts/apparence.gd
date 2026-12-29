extends RefCounted
## L'apparence d'un personnage : peuple, silhouette, tête, couleurs, signe particulier, taille.
## `appliquer()` se rappelle après chaque changement de tenue (voir player.gd) ;
## `peupler()` donne un peuple à un habitant ou à un bandit sans toucher à ses vêtements.

const Peuples := preload("res://scripts/peuples.gd")
const Habillage := preload("res://scripts/habillage.gd")

## Têtes proposées. « cache » : matières à effacer (couronne, casque, capuche…).
const TETES := {
	"hommes": [
		{"nom": "Ébouriffé", "modele": "Beach"}, {"nom": "Court", "modele": "Casual_2"},
		{"nom": "Bouclé", "modele": "Casual_Hoodie"}, {"nom": "Mèche", "modele": "Suit"},
		{"nom": "Barbe fournie", "modele": "Adventurer"}, {"nom": "Crête", "modele": "Punk"},
		{"nom": "Vieux loup de mer", "modele": "King", "cache": ["Gold"]},
		{"nom": "Moustache", "modele": "Worker", "cache": ["Worker_Yellow"]},
		{"nom": "Catogan", "modele": "Suit", "ajout": "catogan"},
		{"nom": "Nattes de corsaire", "modele": "Casual_2", "ajout": "nattes"},
		{"nom": "Barbe tressée", "modele": "Adventurer", "ajout": "barbe_tressee"},
	],
	"femmes": [
		{"nom": "Carré", "modele": "Casual"}, {"nom": "Chignon", "modele": "Formal"},
		{"nom": "Mi-long", "modele": "Soldier"}, {"nom": "Ras", "modele": "Adventurer"},
		{"nom": "Mèche colorée", "modele": "SciFi"}, {"nom": "Crête", "modele": "Punk"},
		{"nom": "Longs", "modele": "Witch", "cache": ["Purple", "Gold"]},
		{"nom": "Capuche", "modele": "Medieval"},
		{"nom": "Queue de cheval", "modele": "Adventurer", "ajout": "queue"},
		{"nom": "Longue tresse", "modele": "Soldier", "ajout": "tresse"},
		{"nom": "Couettes tressées", "modele": "Adventurer", "ajout": "couettes"},
		{"nom": "Très longs", "modele": "Casual", "ajout": "cascade"},
	],
}
const SEXES := {"hommes": "Homme", "femmes": "Femme"}
const MARQUES := ["Aucun", "Cicatrice", "Bandeau sur l'œil", "Peinture de guerre", "Taches de rousseur", "Anneaux d'oreille"]
const YEUX := [Color("2b1a10"), Color("5b3a1a"), Color("2d5a7a"), Color("2f6b3f"), Color("7d7f86"), Color("b0701c"), Color("7a2f6e"), Color("9c1f1f")]
## Teintures du barbier, en plus des couleurs naturelles de chaque peuple (index 6 à 11).
const TEINTURES := [Color("e8e6e0"), Color("d23a6e"), Color("2f74c9"), Color("34a06a"), Color("7a3fb0"), Color("f0b020")]
const TISSUS := [Color("b8ad99"), Color("e9e2d0"), Color("9c3b30"), Color("3d5f8c"), Color("4f7a4a"), Color("c99a3a"), Color("5b4670"), Color("3a3a40")]
const PRENOMS := ["Alma", "Brisco", "Corvin", "Doria", "Ébène", "Falk", "Galia", "Hector", "Isma", "Jorah", "Kali", "Lazare",
	"Maro", "Nérine", "Oswin", "Pernelle", "Quill", "Roxane", "Sarto", "Tamsin", "Ulric", "Vesper", "Wanda", "Yaël", "Zéphyr"]
const SURNOMS := ["Brise-Lame", "des Embruns", "Sans-Boussole", "le Sel", "Trois-Nœuds", "de l'Aube", "Pied-Marin", "la Houle",
	"Vent-Debout", "Vieille-Corde", "des Bas-Fonds", "Cœur-de-Quille"]

const DEFAUT := {
	"nom": "Pirate", "peuple": "alizeen", "corps": "hommes", "tete": 0, "peau": 1, "cheveux": 1, "yeux": 1,
	"marque": 0, "taille": 0.5, "carrure": 0.5, "haut": 0, "bas": 0,
}

static var _matieres: Dictionary = {}


## Complète une apparence incomplète (ancienne sauvegarde) et corrige les valeurs hors limites.
static func completer(a: Dictionary) -> Dictionary:
	var r := DEFAUT.duplicate()
	for cle in r:
		if a.has(cle) and (typeof(a[cle]) == typeof(r[cle]) or (r[cle] is not String and (a[cle] is int or a[cle] is float))):
			r[cle] = int(a[cle]) if r[cle] is int else a[cle]
	if not Peuples.PEUPLES.has(r["peuple"]):
		r["peuple"] = "alizeen"
	if not TETES.has(r["corps"]):
		r["corps"] = "hommes"
	r["tete"] = clampi(r["tete"], 0, TETES[r["corps"]].size() - 1)
	r["peau"] = clampi(r["peau"], 0, 5)
	r["cheveux"] = clampi(r["cheveux"], 0, 5 + TEINTURES.size())
	r["yeux"] = clampi(r["yeux"], 0, YEUX.size() - 1)
	r["marque"] = clampi(r["marque"], 0, MARQUES.size() - 1)
	for t in ["haut", "bas"]:
		r[t] = clampi(r[t], 0, TISSUS.size() - 1)
	for t in ["taille", "carrure"]:
		r[t] = clampf(r[t], 0.0, 1.0)
	return r


static func au_hasard(corps := "") -> Dictionary:
	var a := DEFAUT.duplicate()
	a["peuple"] = Peuples.PEUPLES.keys().pick_random()
	a["corps"] = corps if corps != "" else TETES.keys().pick_random()
	a["tete"] = randi() % TETES[a["corps"]].size()
	a["peau"] = randi() % 6
	a["cheveux"] = randi() % 6
	a["yeux"] = randi() % YEUX.size()
	a["marque"] = [0, 0, 1, 2, 3, 4, 5].pick_random()
	a["taille"] = snappedf(randf(), 0.1)
	a["carrure"] = snappedf(randf(), 0.1)
	a["haut"] = randi() % TISSUS.size()
	a["bas"] = randi() % TISSUS.size()
	a["nom"] = nom_au_hasard()
	return a


static func nom_au_hasard() -> String:
	return "%s %s" % [PRENOMS.pick_random(), SURNOMS.pick_random()]


## Habille et colore tout le personnage. e : objets équipés (GameState.equipes).
static func appliquer(perso: Node3D, a: Dictionary, e: Dictionary, objets) -> void:
	a = completer(a)
	var tete: Dictionary = TETES[a["corps"]][a["tete"]]
	var dossier := "res://assets/quaternius/%s-modulaires/" % a["corps"]
	if not String(perso.scene_modele.resource_path).begins_with(dossier):
		perso.changer_tenue("%s/%s" % [a["corps"], "Beach" if a["corps"] == "hommes" else "Casual"])
	Habillage.appliquer(perso, e, objets, a["corps"])
	perso.porter("Head", load(dossier + tete["modele"] + ".gltf"))
	Habillage.Armures.ecreter(perso, objets.infos(e.get("tete", "")).has("serie"))
	# La tenue de départ prend les couleurs choisies ; les vraies tenues gardent les leurs.
	if objets.infos(e.get("torse", "")).get("niveau", 0) == 0:
		_teindre_uni(perso, "Body", TISSUS[a["haut"]])
	if objets.infos(e.get("jambes", "")).get("niveau", 0) == 0:
		_teindre_uni(perso, "Legs", TISSUS[a["bas"]])
	var p := Peuples.infos(a["peuple"])
	var couvert: bool = objets.infos(e.get("tete", "")).get("niveau", 0) >= 2 or tete["nom"] == "Capuche"
	var cheveux: Color = (p["cheveux"] + TEINTURES)[a["cheveux"]]
	colorer(perso, p["peaux"][a["peau"]], cheveux, YEUX[a["yeux"]], tete.get("cache", []))
	_traits(perso.squelette, a["peuple"], p["peaux"][a["peau"]], cheveux, couvert)
	_coiffure(perso.squelette, tete.get("ajout", ""), cheveux)
	_marque(perso.squelette, a["marque"])
	_regard(perso.squelette, YEUX[a["yeux"]], p["peaux"][a["peau"]])
	perso.scale = Vector3(lerpf(0.9, 1.12, a["carrure"]), lerpf(0.92, 1.08, a["taille"]), lerpf(0.9, 1.12, a["carrure"]))


## Donne un peuple à un personnage déjà habillé (habitants, bandits) ; tirage fixe selon la graine.
static func peupler(perso: Node3D, peuple: String, graine: int) -> void:
	if not perso.modulaire or not Peuples.PEUPLES.has(peuple):
		return
	var g := RandomNumberGenerator.new()
	g.seed = graine
	var p := Peuples.infos(peuple)
	var peau: Color = p["peaux"][g.randi() % 6]
	var cheveux: Color = p["cheveux"][g.randi() % 6]
	var iris: Color = YEUX[g.randi() % YEUX.size()]
	colorer(perso, peau, cheveux, iris, [])
	var couvert := false
	for m in perso._parties_du_corps():
		if String(m.name) in ["Medieval_Head", "Witch_Head", "Worker_Head", "Farmer_Head", "King_Head"]:
			couvert = true
	_traits(perso.squelette, peuple, peau, cheveux, couvert)
	_regard(perso.squelette, iris, peau)


## Rôle d'une matière du modèle : « peau », « cheveux », « sourcils », « yeux » ou "" (tissu).
static func _role(matiere: String, partie: String, tete: String) -> String:
	if matiere.begins_with("Skin"):
		return "peau"
	if partie != "Head":
		return ""
	match matiere:
		"Eye":
			return "yeux"
		"Eyebrows":
			return "cheveux" if tete == "Worker_Head" else "sourcils"
		"Hair", "Hair_Blond", "Hair_Black", "Hair_White", "Moustache":
			return "cheveux"
		"Hair_Brown":
			return "sourcils" if tete in ["Casual_Head", "Suit_Head", "Punk_Head"] else "cheveux"
		"Brown":
			return "yeux"
		"Red", "Red_Dark":
			return "" if tete == "Farmer_Head" else "cheveux"
		"Pink":
			return "cheveux"
		"White":
			return "cheveux" if tete == "Medieval_Head" else ""
		"DarkBrown":
			return "cheveux" if tete == "Worker_Head" else ""
	return ""


static func colorer(perso: Node3D, peau: Color, cheveux: Color, yeux: Color, caches: Array) -> void:
	for m in perso._parties_du_corps():
		var partie: String = perso._partie_de(String(m.name))
		for i in m.mesh.get_surface_count():
			var origine := m.mesh.surface_get_material(i) as StandardMaterial3D
			if origine == null:
				continue
			var nom := origine.resource_name
			if partie == "Head" and nom in caches:
				m.set_surface_override_material(i, _invisible())
				continue
			var role := _role(nom, partie, String(m.name))
			if role == "":
				continue
			var c := peau
			match role:
				"cheveux": c = cheveux
				"sourcils": c = cheveux.darkened(0.35)
				"yeux": c = Color(0.13, 0.08, 0.06)  # Contour des yeux : l'œil lui-même est posé par _regard.
				"peau":
					if nom == "Skin_Darker":
						c = peau.darkened(0.12)
			m.set_surface_override_material(i, _copie(origine, c, role))


## Une seule copie par couleur, partagée par tous les personnages qui la portent.
static func _copie(origine: StandardMaterial3D, c: Color, role: String) -> StandardMaterial3D:
	var cle := "%d/%s" % [origine.get_instance_id(), c.to_html()]
	if not _matieres.has(cle):
		var m: StandardMaterial3D = origine.duplicate()
		# La lumière du jeu éclaircit beaucoup : on fonce pour retrouver la couleur choisie.
		m.albedo_color = Color(pow(c.r, 1.12) * 0.86, pow(c.g, 1.12) * 0.83, pow(c.b, 1.12) * 0.79)
		if role == "peau":
			m.backlight = c * Color(0.1, 0.045, 0.035)
		_matieres[cle] = m
	return _matieres[cle]


static func _invisible() -> StandardMaterial3D:
	if not _matieres.has("invisible"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.albedo_color = Color(0, 0, 0, 0)
		_matieres["invisible"] = m
	return _matieres["invisible"]


static func _teindre_uni(perso: Node3D, partie: String, couleur: Color) -> void:
	for m in perso._parties_du_corps():
		if perso._partie_de(String(m.name)) != partie:
			continue
		for i in m.mesh.get_surface_count():
			var origine := m.mesh.surface_get_material(i) as StandardMaterial3D
			if origine == null or origine.resource_name.begins_with("Skin"):
				continue
			# On garde les écarts de clair et de foncé entre les tissus d'une même pièce.
			var c := couleur if i <= 1 else couleur.lightened(0.35)
			m.set_surface_override_material(i, _copie(origine, c, ""))


# --- Coupes construites en code --------------------------------------------------

## Mèche souple : points du chemin et rayon à chaque point, un peu aplatie.
static func _meche(sq: Skeleton3D, matiere: Material, points: Array, rayons: Array, os := "Head") -> void:
	for k in points.size() - 1:
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		var q := Quaternion(Vector3.UP, (a - b).normalized())
		_forme(sq, os, Habillage._cylindre(rayons[k], rayons[k + 1], a.distance_to(b) + 0.002, 10), matiere, (a + b) / 2.0, q.get_euler() * 180.0 / PI)
		_forme(sq, os, Habillage._sphere(rayons[k + 1]), matiere, b)


## Tresse : brins qui se croisent de a vers b, un lien et une petite houppe au bout.
static func _natte(sq: Skeleton3D, matiere: Material, lien: Material, a: Vector3, b: Vector3, r: float, bosse := Vector3.ZERO) -> void:
	var n := maxi(4, roundi(a.distance_to(b) / (r * 1.05)))
	var cote := (b - a).cross(Vector3(0, 0, 1)).normalized()
	for k in n:
		var t := float(k) / (n - 1)
		var c := a.lerp(b, t) + bosse * sin(t * PI)
		var s := 1.0 if k % 2 == 0 else -1.0
		var e := r * lerpf(1.0, 0.62, t)
		_forme(sq, "Head", Habillage._sphere(1.0), matiere, c + cote * s * e * 0.38, Vector3(0, 0, s * 34.0), Vector3(e * 0.82, e * 1.15, e * 0.8))
	_forme(sq, "Head", Habillage._cylindre(r * 0.5, r * 0.5, r * 0.6, 10), lien, b)
	_forme(sq, "Head", Habillage._sphere(1.0), matiere, b + Vector3(0, -r * 1.1, 0), Vector3.ZERO, Vector3(r * 0.55, r * 1.3, r * 0.5))


static func _coiffure(sq: Skeleton3D, coupe: String, cheveux: Color) -> void:
	if coupe == "":
		return
	var m := _mat(Color(pow(cheveux.r, 1.12) * 0.86, pow(cheveux.g, 1.12) * 0.83, pow(cheveux.b, 1.12) * 0.79), 0.75)
	var lien := _mat(Color(0.55, 0.12, 0.1))
	match coupe:
		"catogan":
			_forme(sq, "Head", Habillage._cylindre(0.024, 0.024, 0.022, 12), lien, Vector3(0, 0.055, -0.118), Vector3(70, 0, 0))
			_meche(sq, m, [Vector3(0, 0.07, -0.095), Vector3(0, 0.05, -0.13), Vector3(0, 0.0, -0.15), Vector3(0, -0.07, -0.15), Vector3(0, -0.12, -0.14)], [0.03, 0.022, 0.03, 0.022, 0.006])
		"queue":
			_forme(sq, "Head", Habillage._cylindre(0.026, 0.026, 0.024, 12), lien, Vector3(0, 0.185, -0.125), Vector3(60, 0, 0))
			_meche(sq, m, [Vector3(0, 0.17, -0.09), Vector3(0, 0.19, -0.135), Vector3(0, 0.17, -0.185), Vector3(0, 0.09, -0.21), Vector3(0, -0.02, -0.2), Vector3(0, -0.12, -0.185), Vector3(0, -0.19, -0.18)],
				[0.04, 0.026, 0.04, 0.045, 0.04, 0.027, 0.006])
		"tresse":
			_natte(sq, m, lien, Vector3(0, 0.05, -0.115), Vector3(0, -0.34, -0.17), 0.034, Vector3(0, 0, -0.03))
		"couettes":
			for s in [-1.0, 1.0]:
				_forme(sq, "Head", Habillage._cylindre(0.02, 0.02, 0.018, 10), lien, Vector3(s * 0.092, 0.06, -0.05), Vector3(0, 0, s * 25.0))
				_natte(sq, m, lien, Vector3(s * 0.1, 0.045, -0.04), Vector3(s * 0.085, -0.23, 0.165), 0.025, Vector3(s * 0.025, 0, 0.055))
		"cascade":
			for k in 11:
				var a := deg_to_rad(-100.0 + 20.0 * k)
				var d := Vector3(sin(a), 0, -cos(a))
				var bas := -0.2 - 0.05 * cos(a) - 0.02 * (k % 2)
				_meche(sq, m, [d * 0.085 + Vector3(0, 0.15, 0), d * 0.112 + Vector3(0, 0.06, 0), d * 0.12 + Vector3(0, -0.04, -0.01), d * 0.145 + Vector3(0, (bas - 0.04) * 0.6, -0.03), d * 0.135 + Vector3(0, bas, -0.04)],
					[0.025, 0.033, 0.032, 0.03, 0.006])
		"nattes":
			for k in 7:
				var a := deg_to_rad(-105.0 + 35.0 * k)
				var d := Vector3(sin(a), 0, -cos(a))
				_natte(sq, m, _mat(Color(0.95, 0.72, 0.25), 0.3), d * 0.1 + Vector3(0, 0.1, 0), d * 0.135 + Vector3(0, -0.1 - 0.02 * (k % 2), -0.01), 0.018, d * 0.012)
		"barbe_tressee":
			for s in [-1.0, 1.0]:
				_natte(sq, m, _mat(Color(0.95, 0.72, 0.25), 0.3), Vector3(s * 0.022, -0.045, 0.1), Vector3(s * 0.034, -0.18, 0.13), 0.019)


# --- Signes des peuples ----------------------------------------------------------
# Positions relatives à l'os « Head » : yeux à y = 0,10, dessus du crâne à 0,24, +Z = devant,
# tempes à x = ±0,095.

static func _mat(c: Color, rugosite := 0.7, lueur := 0.0) -> StandardMaterial3D:
	var cle := "%s/%s/%s" % [c.to_html(), rugosite, lueur]
	if not _matieres.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rugosite
		m.rim_enabled = true
		m.rim = 0.08
		m.cull_mode = BaseMaterial3D.CULL_DISABLED if c.a < 1.0 else BaseMaterial3D.CULL_BACK
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if lueur > 0.0:
			m.emission_enabled = true
			m.emission = Color(c, 1.0)
			m.emission_energy_multiplier = lueur
		_matieres[cle] = m
	return _matieres[cle]


## Pose une forme près d'un os : centre, orientation (degrés), étirement.
static func _forme(sq: Skeleton3D, os: String, maillage: Mesh, matiere: Material, ou: Vector3, tourne := Vector3.ZERO, taille := Vector3.ONE) -> void:
	var i := sq.find_bone(os)
	if i < 0:
		return
	var b := Basis.from_euler(tourne * PI / 180.0) * Basis.from_scale(taille)
	Habillage._poser(sq, os, maillage, matiere, Transform3D(b, sq.get_bone_global_rest(i).origin + ou))


## Suite de tronçons qui s'affinent le long d'une courbe : cornes, branches de corail, antennes.
static func _tige(sq: Skeleton3D, os: String, matiere: Material, points: Array, r0: float, r1: float, cotes := 8) -> void:
	for k in points.size() - 1:
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		var ra := lerpf(r0, r1, float(k) / (points.size() - 1))
		var rb := lerpf(r0, r1, float(k + 1) / (points.size() - 1))
		var axe := (b - a).normalized()
		var q := Quaternion(Vector3.UP, axe) if absf(axe.y) < 0.999 else Quaternion.IDENTITY
		_forme(sq, os, Habillage._cylindre(rb, ra, a.distance_to(b) * 1.08, cotes), matiere, (a + b) / 2.0, q.get_euler() * 180.0 / PI)


static func _traits(sq: Skeleton3D, peuple: String, peau: Color, cheveux: Color, couvert: bool) -> void:
	match peuple:
		"lanternois": _traits_lanternois(sq, peau)
		"cendreux": _traits_cendreux(sq)
		"givrin": _traits_givrins(sq, couvert)
		"mycelien": _traits_myceliens(sq, cheveux, couvert)
		"corallin": _traits_corallins(sq, cheveux)
		"aigrette": _traits_aigrettes(sq, cheveux, couvert)


static func _traits_lanternois(sq: Skeleton3D, peau: Color) -> void:
	var voile := _mat(Color(peau.lerp(Color(0.5, 0.95, 0.85), 0.45), 0.72), 0.3, 0.25)
	var arete := _mat(peau.darkened(0.3))
	var lueur := _mat(Color(0.55, 1.0, 0.85), 0.4, 2.2)
	for s in [-1.0, 1.0]:
		# Voile d'oreille : trois rayons et la membrane.
		for k in 3:
			var angle: float = [38.0, 8.0, -22.0][k]
			var dir := Vector3(s * 0.75, sin(deg_to_rad(angle)), -0.55).normalized()
			var base := Vector3(s * 0.1, 0.085, 0.0)
			var l: float = [0.12, 0.135, 0.09][k]
			_tige(sq, "Head", arete, [base, base + dir * l], 0.006, 0.002, 6)
			_forme(sq, "Head", Habillage._sphere(1.0), voile, base + dir * l * 0.52, Vector3(0, s * 36.0, s * angle), Vector3(l * 0.5, 0.03, 0.004))
		# Taches qui luisent sur les pommettes et le long du front.
		for k in 3:
			_forme(sq, "Head", Habillage._sphere(1.0), lueur, Vector3(s * (0.058 + 0.013 * k), 0.066 + 0.006 * k, 0.113 - 0.017 * k), Vector3.ZERO, Vector3.ONE * (0.0062 - 0.001 * k))
		for k in 4:
			Habillage._sur_os(sq, "LowerArm" + (".L" if s > 0 else ".R"), Habillage._sphere(0.007), lueur, Vector3(0.0, 0.04 + 0.05 * k, 0.04 - 0.002 * k))


static func _traits_cendreux(sq: Skeleton3D) -> void:
	var basalte := _mat(Color(0.12, 0.1, 0.1), 0.55)
	var braise := _mat(Color(1.0, 0.36, 0.06), 0.5, 2.6)
	for s in [-1.0, 1.0]:
		var corne: Array = []
		for k in 7:
			var t := k / 6.0
			corne.append(Vector3(s * (0.078 + 0.075 * sin(t * 2.2)), 0.185 + 0.13 * t, 0.055 - 0.13 * sin(t * PI * 0.62) + 0.05 * t * t))
		_tige(sq, "Head", basalte, corne, 0.026, 0.003, 9)
		_forme(sq, "Head", Habillage._anneau(0.021, 0.029), braise, corne[0] + Vector3(s * 0.004, 0.012, -0.003), Vector3(-15, 0, s * -25.0))
		# Fissures de braise sous les yeux et sur les avant-bras.
		_forme(sq, "Head", Habillage._boite(Vector3(0.004, 0.034, 0.004)), braise, Vector3(s * 0.066, 0.058, 0.107), Vector3(0, s * 35.0, s * 18.0))
		_forme(sq, "Head", Habillage._boite(Vector3(0.0035, 0.02, 0.004)), braise, Vector3(s * 0.075, 0.045, 0.099), Vector3(0, s * 40.0, s * -30.0))
		for k in 3:
			Habillage._sur_os(sq, "LowerArm" + (".L" if s > 0 else ".R"), Habillage._boite(Vector3(0.008, 0.05, 0.006)), braise, Vector3(0.008 * (k % 2), 0.05 + 0.055 * k, 0.041 - 0.002 * k))


static func _cristal(sq: Skeleton3D, os: String, ou: Vector3, tourne: Vector3, h: float, r: float) -> void:
	var glace := _mat(Color(0.72, 0.92, 1.0, 0.86), 0.08, 0.3)
	_forme(sq, os, Habillage._cylindre(r, r * 0.8, h * 0.6, 6), glace, ou, tourne)
	var b := Basis.from_euler(tourne * PI / 180.0)
	_forme(sq, os, Habillage._cylindre(0.0, r, h * 0.4, 6), glace, ou + b.y * h * 0.5, tourne)


static func _traits_givrins(sq: Skeleton3D, couvert: bool) -> void:
	# Diadème de cristaux au ras des cheveux, comme poussé du front.
	if not couvert:
		for k in 7:
			var a := deg_to_rad(-66.0 + 22.0 * k)
			var h: float = [0.05, 0.075, 0.1, 0.135, 0.1, 0.075, 0.05][k]
			_cristal(sq, "Head", Vector3(sin(a) * 0.106, 0.215 + 0.012 * cos(a), 0.02 + cos(a) * 0.1), Vector3(8.0 * cos(a), 0, -rad_to_deg(a) * 0.45), h, 0.012 + h * 0.05)
	for s in [-1.0, 1.0]:
		_cristal(sq, "Head", Vector3(s * 0.082, 0.045, 0.082), Vector3(20, 0, s * -35.0), 0.028, 0.0055)
		var bras: String = "UpperArm" + (".L" if s > 0 else ".R")
		for k in 3:
			_cristal(sq, bras, Vector3(s * (0.015 + 0.035 * k), 0.045 - 0.018 * k, -0.02), Vector3(-18, 0, s * -(15.0 + 22.0 * k)), 0.11 - 0.022 * k, 0.017 - 0.002 * k)


static func _champignon(sq: Skeleton3D, os: String, ou: Vector3, tourne: Vector3, r: float, chapeau: Color) -> void:
	var b := Basis.from_euler(tourne * PI / 180.0)
	_forme(sq, os, Habillage._cylindre(r * 0.24, r * 0.34, r * 1.5, 10), _mat(Color(0.93, 0.87, 0.75)), ou, tourne)
	var haut := ou + b.y * r * 0.7
	_forme(sq, os, Habillage._sphere(1.0, 1.0, true), _mat(chapeau, 0.45), haut, tourne, Vector3(r, r * 0.85, r))
	_forme(sq, os, Habillage._cylindre(r * 0.98, r * 0.55, r * 0.16, 16), _mat(Color(0.88, 0.8, 0.68)), haut - b.y * r * 0.07, tourne)
	for k in 5:
		var a := TAU * k / 5.0 + r * 90.0
		var h := 0.42 if k % 2 == 0 else 0.68
		var cote := sqrt(1.0 - h * h)
		var p := Vector3(cos(a) * cote * r, h * r * 0.85, sin(a) * cote * r)
		_forme(sq, os, Habillage._sphere(1.0), _mat(Color(0.97, 0.93, 0.84)), haut + b * p, tourne, Vector3.ONE * r * 0.13)


static func _traits_myceliens(sq: Skeleton3D, cheveux: Color, couvert: bool) -> void:
	var c := cheveux.lerp(Color(0.75, 0.25, 0.3), 0.35)
	if not couvert:
		_champignon(sq, "Head", Vector3(0.045, 0.25, -0.01), Vector3(-6, 0, -16), 0.078, c)
		_champignon(sq, "Head", Vector3(-0.055, 0.24, 0.012), Vector3(8, 0, 24), 0.048, c.lightened(0.15))
		_champignon(sq, "Head", Vector3(-0.012, 0.24, -0.07), Vector3(-30, 0, 6), 0.055, c.darkened(0.1))
	_champignon(sq, "Head", Vector3(0.108, 0.14, -0.03), Vector3(-10, 0, -70), 0.028, c.lightened(0.1))
	_champignon(sq, "Head", Vector3(-0.108, 0.115, -0.025), Vector3(-10, 0, 75), 0.024, c)
	for s in [-1.0, 1.0]:
		var bras: String = "UpperArm" + (".L" if s > 0 else ".R")
		_champignon(sq, bras, Vector3(s * 0.02, 0.055, -0.01), Vector3(-8, 0, s * -25.0), 0.042, c)
		_champignon(sq, bras, Vector3(s * 0.055, 0.02, 0.015), Vector3(12, 0, s * -55.0), 0.027, c.lightened(0.15))


static func _traits_corallins(sq: Skeleton3D, cheveux: Color) -> void:
	var teinte := Color("ff7f66") if cheveux.r < 0.6 else Color("d64a6e")
	var corail := _mat(teinte, 0.6, 0.12)
	var bout := _mat(teinte.lightened(0.5), 0.6, 0.12)
	var nacre := _mat(Color(0.97, 0.92, 0.88), 0.2)
	for s in [-1.0, 1.0]:
		var pied := Vector3(s * 0.088, 0.175, -0.012)
		var coude := Vector3(s * 0.142, 0.235, -0.045)
		var cime := Vector3(s * 0.158, 0.325, -0.06)
		_tige(sq, "Head", corail, [pied, coude, cime], 0.017, 0.009)
		var rameaux := [[coude, Vector3(s * 0.2, 0.262, -0.035)], [coude.lerp(cime, 0.4), Vector3(s * 0.118, 0.318, -0.03)],
			[coude.lerp(cime, 0.6), Vector3(s * 0.198, 0.33, -0.09)], [pied.lerp(coude, 0.6), Vector3(s * 0.15, 0.2, -0.105)]]
		for r in rameaux:
			_tige(sq, "Head", corail, r, 0.0105, 0.0075)
			_forme(sq, "Head", Habillage._sphere(0.0095), bout, r[1])
		_forme(sq, "Head", Habillage._sphere(0.011), bout, cime)
		# Coquille à l'oreille : un petit éventail strié.
		for k in 5:
			var a := deg_to_rad(-50.0 + 25.0 * k)
			_forme(sq, "Head", Habillage._sphere(1.0), nacre, Vector3(s * 0.108, 0.075 + cos(a) * 0.016, 0.018 + sin(a) * 0.018), Vector3(rad_to_deg(a), 0, 0), Vector3(0.006, 0.02, 0.006))
		# Bernacles sur l'épaule.
		for k in 4:
			var bras: String = "UpperArm" + (".L" if s > 0 else ".R")
			_forme(sq, bras, Habillage._cylindre(0.009, 0.019 - 0.002 * k, 0.022, 8), nacre if k % 2 else corail,
				Vector3(s * (0.01 + 0.024 * k), 0.05 - 0.012 * k, 0.02 - 0.022 * (k % 3)), Vector3(0, 0, s * -(10.0 + 18.0 * k)))


static func _plume(sq: Skeleton3D, os: String, base: Vector3, dir: Vector3, l: float, large: float, c: Color) -> void:
	dir = dir.normalized()
	var plat := Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.BACK
	var large_vers := plat.cross(dir).normalized()
	var b := Basis(dir.cross(large_vers).normalized(), dir, large_vers)
	var e := b.get_euler() * 180.0 / PI
	_forme(sq, os, Habillage._sphere(1.0), _mat(c, 0.75), base + dir * l * 0.45, e, Vector3(0.006, l * 0.55, large))
	_forme(sq, os, Habillage._sphere(1.0), _mat(c.darkened(0.4), 0.75), base + dir * l * 0.78, e, Vector3(0.007, l * 0.2, large * 0.7))


static func _traits_aigrettes(sq: Skeleton3D, cheveux: Color, couvert: bool) -> void:
	var vive := cheveux.lerp(Color("e8842c"), 0.45)
	if not couvert:
		for k in 6:
			var t := k / 5.0
			var dir := Vector3(0.0, 1.0 - 0.75 * t, -0.55 - 0.7 * t)
			var ecart := 0.016 * (1.0 if k % 2 else -1.0)
			_plume(sq, "Head", Vector3(ecart, 0.232 - 0.05 * t * t, 0.075 - 0.165 * t), dir + Vector3(ecart * 5.0, 0, 0), 0.19 - 0.045 * t, 0.026, vive if k % 2 else cheveux)
	for s in [-1.0, 1.0]:
		for k in 3:
			var angle: float = [48.0, 22.0, -4.0][k]
			_plume(sq, "Head", Vector3(s * 0.1, 0.095, 0.0), Vector3(s * 0.55, sin(deg_to_rad(angle)), -0.75), [0.14, 0.13, 0.1][k], 0.019, [cheveux, vive, cheveux.lightened(0.25)][k])
		var bras: String = "UpperArm" + (".L" if s > 0 else ".R")
		for k in 4:
			_plume(sq, bras, Vector3(s * (0.012 + 0.018 * k), 0.045 - 0.014 * k, -0.02), Vector3(s * (0.4 + 0.15 * k), 0.12 - 0.3 * k, -0.6), 0.12, 0.024, vive if k % 2 else cheveux)


## Pupille et point de lumière : les yeux des modèles sont d'une seule couleur.
static func _regard(sq: Skeleton3D, iris := Color(0.3, 0.2, 0.12), peau := Color(0.85, 0.62, 0.48)) -> void:
	# Positions relevées sur les modèles (toutes les têtes ont le même visage), dans les axes du maillage.
	var pose := _pose_du_visage(sq)
	var poser := func(m: Material, ou: Vector3, tourne: Vector3, taille: Vector3) -> void:
		var b := Basis.from_euler(tourne * PI / 180.0) * Basis.from_scale(taille)
		Habillage._poser(sq, "Head", Habillage._sphere(1.0), m, pose * Transform3D(b, ou))
	# Le visage des femmes est six millimètres plus bas.
	var femme := false
	for m in sq.find_children("*_Head", "MeshInstance3D", true, false):
		femme = femme or m.mesh.resource_path.contains("femmes")
	var bas := -0.0055 if femme else 0.0
	for s in [-1.0, 1.0]:
		# L'œil du modèle (une boule sombre) sert de contour ; le blanc, l'iris et la pupille sont posés devant.
		var oeil := Vector3(s * 0.0447, 1.6965 + bas, 0.1455 if not femme else 0.1475)
		poser.call(_mat(Color(0.78, 0.75, 0.72), 0.25), oeil + Vector3(0, -0.0006, 0.0082), Vector3.ZERO, Vector3(0.0131, 0.008, 0.0085))
		var centre := oeil + Vector3(-s * 0.001, 0.0, 0.016)
		poser.call(_mat(iris.darkened(0.25), 0.12), centre, Vector3.ZERO, Vector3(0.0074, 0.0079, 0.0019))
		poser.call(_mat(Color(0.02, 0.015, 0.02), 0.05), centre + Vector3(0, 0, 0.0009), Vector3.ZERO, Vector3(0.0036, 0.004, 0.0015))
		poser.call(_mat(Color(1, 1, 1), 0.3, 0.5), centre + Vector3(0.0022, 0.0032, 0.002), Vector3.ZERO, Vector3.ONE * 0.0011)
	# Bouche : deux lèvres qui suivent l'arrondi du visage, un trait d'ombre entre elles.
	var levre := peau.darkened(0.14).lerp(Color(0.55, 0.16, 0.15), 0.34 if femme else 0.22)
	var bouche := Vector3(0, 1.611 + bas, 0.1485)
	poser.call(_mat(levre.darkened(0.12), 0.6), bouche + Vector3(0, 0.0032, 0), Vector3.ZERO, Vector3(0.0225, 0.0036, 0.0088))
	poser.call(_mat(levre, 0.55), bouche + Vector3(0, -0.0042, -0.0003), Vector3.ZERO, Vector3(0.0195, 0.0046, 0.009))
	poser.call(_mat(levre.darkened(0.6), 0.8), bouche, Vector3.ZERO, Vector3(0.0225, 0.0011, 0.0091))


## Passage du maillage de la tête au squelette au repos (les deux sont un peu décalés).
static func _pose_du_visage(sq: Skeleton3D) -> Transform3D:
	var os := sq.find_bone("Head")
	for m in sq.find_children("*_Head", "MeshInstance3D", true, false):
		if m.skin == null:
			continue
		for k in m.skin.get_bind_count():
			if m.skin.get_bind_bone(k) == os or m.skin.get_bind_name(k) == "Head":
				return sq.get_bone_global_rest(os) * m.skin.get_bind_pose(k)
	return Transform3D()


## Signe particulier (voir MARQUES).
static func _marque(sq: Skeleton3D, n: int) -> void:
	match n:
		1:
			var rose := _mat(Color(0.72, 0.36, 0.33), 0.5)
			_forme(sq, "Head", Habillage._boite(Vector3(0.0045, 0.075, 0.004)), rose, Vector3(-0.048, 0.088, 0.118), Vector3(-4, -24, 12))
			for k in 2:
				_forme(sq, "Head", Habillage._boite(Vector3(0.016, 0.003, 0.004)), rose, Vector3(-0.049 + 0.004 * k, 0.064 + 0.012 * k, 0.118), Vector3(-4, -24, 12))
		2:
			var cuir := _mat(Color(0.07, 0.06, 0.06), 0.6)
			_forme(sq, "Head", Habillage._sphere(1.0), cuir, Vector3(0.037, 0.1, 0.114), Vector3(0, 18, 0), Vector3(0.027, 0.024, 0.012))
			_forme(sq, "Head", Habillage._anneau(0.97, 1.03), cuir, Vector3(0, 0.125, 0.012), Vector3(-4, 0, 17), Vector3(0.105, 0.1, 0.112))
		3:
			var ocre := _mat(Color(0.85, 0.86, 0.82), 0.8)
			for s in [-1.0, 1.0]:
				for k in 2:
					_forme(sq, "Head", Habillage._boite(Vector3(0.036, 0.0065, 0.003)), ocre, Vector3(s * 0.057, 0.066 - 0.014 * k, 0.1115 - 0.002 * k), Vector3(0, s * 34.0, s * 12.0))
			_forme(sq, "Head", Habillage._boite(Vector3(0.006, 0.016, 0.003)), ocre, Vector3(0, -0.006, 0.116), Vector3(8, 0, 0))
		4:
			var brun := _mat(Color(0.42, 0.22, 0.14), 0.7)
			for s in [-1.0, 1.0]:
				for k in 6:
					_forme(sq, "Head", Habillage._sphere(1.0), brun, Vector3(s * (0.034 + 0.0085 * k), 0.066 + 0.008 * ((k * 2) % 3), 0.1235 - 0.0045 * k), Vector3.ZERO, Vector3.ONE * 0.0027)
		5:
			var dore := _mat(Color(1.0, 0.78, 0.25), 0.25)
			dore.metallic = 0.9
			for s in [-1.0, 1.0]:
				_forme(sq, "Head", Habillage._anneau(0.011, 0.0155), dore, Vector3(s * 0.106, 0.04, 0.018), Vector3(0, 0, 90))
