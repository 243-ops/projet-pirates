extends RefCounted
## L'apparence d'un personnage : peuple, silhouette, tête, couleurs, signe particulier, taille.
## `appliquer()` se rappelle après chaque changement de tenue (voir player.gd) ;
## `peupler()` donne un peuple à un habitant ou à un bandit sans toucher à ses vêtements.

const Peuples := preload("res://scripts/peuples.gd")
const Habillage := preload("res://scripts/habillage.gd")

## Têtes proposées : « modele » = tenue d'où vient la tête, « ajout » = coupe rangée dans son propre fichier (<modele>_<ajout>.glb).
const TETES := {
	"hommes": [
		{"nom": "Ébouriffé", "modele": "Beach"}, {"nom": "Court", "modele": "Casual_2"},
		{"nom": "Bouclé", "modele": "Casual_Hoodie"}, {"nom": "Mèche", "modele": "Suit"},
		{"nom": "Barbe fournie", "modele": "Adventurer"}, {"nom": "Crête", "modele": "Punk"},
		{"nom": "Vieux loup de mer", "modele": "King"},
		{"nom": "Moustache", "modele": "Worker"},
		{"nom": "Catogan", "modele": "Suit", "ajout": "catogan"},
		{"nom": "Nattes de corsaire", "modele": "Casual_2", "ajout": "nattes"},
		{"nom": "Barbe tressée", "modele": "Adventurer", "ajout": "barbe_tressee"},
	],
	"femmes": [
		{"nom": "Carré", "modele": "Casual"}, {"nom": "Chignon", "modele": "Formal"},
		{"nom": "Mi-long", "modele": "Soldier"}, {"nom": "Ras", "modele": "Adventurer"},
		{"nom": "Mèche colorée", "modele": "SciFi"}, {"nom": "Crête", "modele": "Punk"},
		{"nom": "Longs", "modele": "Witch"},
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
	var dossier := "res://assets/corps/%s/" % a["corps"]
	if not String(perso.scene_modele.resource_path).begins_with(dossier):
		perso.changer_tenue("%s/%s" % [a["corps"], "Beach" if a["corps"] == "hommes" else "Casual"])
	Habillage.appliquer(perso, e, objets, a["corps"])
	var fichier: String = tete["modele"] + ("_" + tete["ajout"] if tete.has("ajout") else "")
	perso.porter("Head", load(dossier + fichier + ".glb"))
	Habillage.Armures.ecreter(perso, objets.infos(e.get("tete", "")).has("serie"))
	# La tenue de départ prend les couleurs choisies ; les vraies tenues gardent les leurs.
	if objets.infos(e.get("torse", "")).get("niveau", 0) == 0:
		_teindre_uni(perso, "Body", TISSUS[a["haut"]])
	if objets.infos(e.get("jambes", "")).get("niveau", 0) == 0:
		_teindre_uni(perso, "Legs", TISSUS[a["bas"]])
	var p := Peuples.infos(a["peuple"])
	var couvert: bool = objets.infos(e.get("tete", "")).get("niveau", 0) >= 1 or tete["nom"] == "Capuche"
	var cheveux: Color = (p["cheveux"] + TEINTURES)[a["cheveux"]]
	colorer(perso, p["peaux"][a["peau"]], cheveux, YEUX[a["yeux"]], tete["nom"] != "Capuche", couvert)
	_traits(perso.squelette, a["peuple"], p["peaux"][a["peau"]], cheveux, couvert)
	_marque(perso.squelette, a["marque"])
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
	colorer(perso, peau, cheveux, iris, false)
	var couvert := false
	for m in perso._parties_du_corps():
		if String(m.name) in ["Medieval_Head", "Witch_Head", "Worker_Head", "Farmer_Head", "King_Head", "Swat_Head"]:
			couvert = true
	_traits(perso.squelette, peuple, peau, cheveux, couvert)


## Matière → rôle : « peau », « cheveux », « sourcils », « yeux » ; les autres sont des tissus.
const ROLES := {"Skin": "peau", "Hair": "cheveux", "Hair_Dessous": "cheveux", "Sourcils": "sourcils", "Iris": "yeux"}


## « tete_nue » : on enlève le chapeau fourni avec la tête et on montre les cheveux qu'il cachait.
static func colorer(perso: Node3D, peau: Color, cheveux: Color, yeux: Color, tete_nue: bool, couvert := false) -> void:
	for m in perso._parties_du_corps():
		var chapeau := false
		for i in m.mesh.get_surface_count():
			chapeau = chapeau or _nom_matiere(m, i).ends_with("_Chapeau")
		for i in m.mesh.get_surface_count():
			var nom := _nom_matiere(m, i)
			if (nom.ends_with("_Chapeau") and tete_nue) or (nom == "Hair_Dessous" and (couvert or (chapeau and not tete_nue))):
				m.set_surface_override_material(i, _invisible())
				continue
			var role: String = ROLES.get(nom, "")
			if role == "":
				continue
			var c: Color = {"peau": peau, "cheveux": cheveux, "sourcils": cheveux.lerp(peau, 0.18), "yeux": yeux}[role]
			m.set_surface_override_material(i, _copie(m.mesh.surface_get_material(i), c, role))


static func _nom_matiere(m: MeshInstance3D, i: int) -> String:
	var matiere := m.mesh.surface_get_material(i)
	return matiere.resource_name if matiere else ""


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


# --- Signes des peuples ----------------------------------------------------------
# Positions relatives à l'os « Head » : yeux à y = 0,10, dessus du crâne à 0,24, +Z = devant,
# tempes à x = ±0,095.

static var _grains := {}


static func _grain(relief: bool) -> NoiseTexture2D:
	if not _grains.has(relief):
		var bruit := FastNoiseLite.new()
		bruit.seed = 7
		bruit.frequency = 0.035
		bruit.fractal_octaves = 5
		var g := NoiseTexture2D.new()
		g.width = 256
		g.height = 256
		g.seamless = true
		g.generate_mipmaps = true
		g.as_normal_map = relief
		g.bump_strength = 6.0
		if not relief:
			g.color_ramp = Gradient.new()
			g.color_ramp.set_color(0, Color(0.62, 0.6, 0.58))
			g.color_ramp.set_color(1, Color.WHITE)
		g.noise = bruit
		_grains[relief] = g
	return _grains[relief]


static func _mat(c: Color, rugosite := 0.7, lueur := 0.0) -> StandardMaterial3D:
	var cle := "%s/%s/%s" % [c.to_html(), rugosite, lueur]
	if not _matieres.has(cle):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rugosite
		m.rim_enabled = true
		m.rim = 0.08
		if c.a >= 1.0:
			# Un grain fin (corne, écorce, corail…) : rien de vivant n'est parfaitement lisse.
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 9.0
			m.normal_enabled = true
			m.normal_scale = 0.7
			m.normal_texture = _grain(true)
			m.albedo_texture = _grain(false)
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
			var c := Vector2(s * (0.046 + 0.0095 * k), 0.066 + 0.007 * k)
			_trait(sq, _encre(Color(0.55, 1.0, 0.85), 0.4, 1.6), [c - Vector2(0.0038 - 0.0007 * k, 0), c + Vector2(0.0038 - 0.0007 * k, 0)], 0.0042 - 0.0007 * k)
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
		var feu := _encre(Color(1.0, 0.36, 0.06), 0.5, 2.2)
		_trait(sq, feu, [Vector2(s * 0.044, 0.080), Vector2(s * 0.049, 0.068), Vector2(s * 0.047, 0.058), Vector2(s * 0.054, 0.042)], 0.0016)
		_trait(sq, feu, [Vector2(s * 0.049, 0.066), Vector2(s * 0.058, 0.060), Vector2(s * 0.062, 0.050)], 0.0012)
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


## Marque dessinée à même la peau du visage : un trait qui suit le relief et se fond sur ses bords.
## points : (x, y) par rapport à l'os de la tête, vus de face ; large : demi-largeur au milieu.
static func _trait(sq: Skeleton3D, matiere: StandardMaterial3D, points: Array, large: float, saillie := 0.0006) -> void:
	var peau: TriangleMesh = null
	for m in sq.get_children():
		if m is MeshInstance3D and String(m.name).ends_with("_Head"):
			peau = Habillage.forme_de(m, "Skin")
	if peau == null:
		return
	var o := Habillage.liaison(sq, "Head").origin
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pas := 6 * (points.size() - 1)
	for i in pas + 1:
		var k := mini(i / 6, points.size() - 2)
		var a: Vector2 = points[k]
		var b: Vector2 = points[k + 1]
		var p := a.lerp(b, i / 6.0 - k)
		var cote := (b - a).normalized().orthogonal() * large * (0.25 + 0.75 * sqrt(sin(PI * (i + 0.3) / (pas + 0.6))))
		for j in 5:
			var q := p + cote * (j - 2) / 2.0
			var r := Habillage.toucher(peau, o + Vector3(q.x, q.y, 0.3), Vector3.FORWARD)
			var bord := absi(j - 2) == 2 or i == 0 or i == pas
			st.set_color(Color(1, 1, 1, 0.0 if bord else 1.0))
			var n: Vector3 = r.get("normal", Vector3.BACK)
			st.set_normal(n if n.z > 0.0 else -n)
			st.add_vertex(r.get("position", o + Vector3(q.x, q.y, 0.08)) + (n if n.z > 0.0 else -n) * saillie)
	for i in pas:
		for j in 4:
			for c in [0, 1, 5, 1, 6, 5]:
				st.add_index(i * 5 + j + c)
	Habillage._poser(sq, "Head", st.commit(), matiere, Transform3D.IDENTITY, true)


## Matière d'une marque sur la peau (transparente vers ses bords).
static func _encre(c: Color, rugosite := 0.6, lueur := 0.0) -> StandardMaterial3D:
	var cle := "encre%s/%s/%s" % [c.to_html(), rugosite, lueur]
	if not _matieres.has(cle):
		var m: StandardMaterial3D = _mat(c, rugosite, lueur).duplicate()
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.rim_enabled = false
		_matieres[cle] = m
	return _matieres[cle]


## Cache-œil : une coque de cuir posée sur l'orbite, et son lien autour de la tête.
static func _cache_oeil(sq: Skeleton3D) -> void:
	var peau: TriangleMesh = null
	for m in sq.get_children():
		if m is MeshInstance3D and String(m.name).ends_with("_Head"):
			peau = Habillage.forme_de(m, "Skin")
	if peau == null:
		return
	var o := Habillage.liaison(sq, "Head").origin
	var cuir := _mat(Color(0.07, 0.05, 0.04), 0.55)
	var centre := Vector2(0.033, 0.098)
	var tour := []
	for i in 28:
		var a := TAU * i / 28.0
		var q := centre + Vector2(cos(a) * 0.026, sin(a) * (0.021 if sin(a) > 0.0 else 0.025))
		var p: Vector3 = Habillage.toucher(peau, o + Vector3(q.x, q.y, 0.3), Vector3.FORWARD).get("position", o + Vector3(q.x, q.y, 0.075))
		tour.append(p + Vector3(0.0004, 0, 0.0016))
	var milieu := Vector3.ZERO
	for p in tour:
		milieu += p / 28.0
	milieu.z += 0.009
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 7:
		for i in 29:
			var r := j / 6.0
			var p: Vector3 = milieu.lerp(tour[i % 28], r)
			p.z = lerpf(milieu.z, tour[i % 28].z, r * r * r)
			st.add_vertex(p)
	for j in 6:
		for i in 28:
			for c in [0, 1, 29, 1, 30, 29]:
				st.add_index(j * 29 + i + c)
	st.generate_normals()
	var double: StandardMaterial3D = cuir.duplicate()
	double.cull_mode = BaseMaterial3D.CULL_DISABLED
	Habillage._poser(sq, "Head", st.commit(), double, Transform3D.IDENTITY, true)
	tour.append(tour[0])
	Habillage._poser(sq, "Head", Habillage._tube(tour, 0.0013), cuir, Transform3D.IDENTITY, true)
	# Le lien : un cercle penché, du front (à droite) à la nuque, en passant sous l'oreille gauche.
	for bout in [1.0, -1.0]:
		var lien := []
		for i in 25:
			var a := lerpf(0.42, PI, i / 24.0) if bout > 0.0 else lerpf(0.30, -PI, i / 24.0)
			var h := 0.105 + (0.022 if bout < 0.0 else -0.004) * minf(1.0, i / 6.0) - 0.0 * i
			if bout < 0.0:
				h += 0.022 * sin(clampf(i / 24.0, 0, 1) * PI)
			var dir := Vector3(sin(a), 0, cos(a))
			var axe := o + Vector3(0, h, -0.005)
			var r := Habillage.toucher(peau, axe + dir * 0.3, -dir)
			lien.append(r.get("position", axe + dir * 0.09) + dir * 0.0022)
		Habillage._poser(sq, "Head", Habillage._tube(lien, 0.0019), cuir, Transform3D.IDENTITY, true)


## Signe particulier (voir MARQUES).
static func _marque(sq: Skeleton3D, n: int) -> void:
	match n:
		1:
			var rose := _encre(Color(0.70, 0.40, 0.35, 0.85), 0.35)
			_trait(sq, rose, [Vector2(-0.040, 0.142), Vector2(-0.043, 0.122), Vector2(-0.0425, 0.105), Vector2(-0.047, 0.078), Vector2(-0.053, 0.052)], 0.0026, 0.0009)
			for k in 3:
				var c := Vector2(-0.046 - 0.0028 * k, 0.082 - 0.011 * k)
				_trait(sq, rose, [c + Vector2(-0.006, 0.0015), c + Vector2(0.006, -0.0005)], 0.0011)
		2:
			_cache_oeil(sq)
		3:
			var ocre := _encre(Color(0.86, 0.85, 0.78, 0.8), 0.85)
			for s in [-1.0, 1.0]:
				for k in 2:
					_trait(sq, ocre, [Vector2(s * 0.029, 0.071 - 0.013 * k), Vector2(s * 0.045, 0.069 - 0.012 * k), Vector2(s * 0.061, 0.075 - 0.011 * k)], 0.0042)
			_trait(sq, ocre, [Vector2(0, 0.012), Vector2(0, -0.012)], 0.0035)
		4:
			var brun := _encre(Color(0.36, 0.18, 0.10, 0.62), 0.6)
			var g := RandomNumberGenerator.new()
			g.seed = 4
			for i in 34:
				var c := Vector2(g.randfn(0.0, 0.028), g.randfn(0.070, 0.009))
				if absf(c.x) < 0.06:
					var t := g.randf_range(0.0009, 0.0018)
					_trait(sq, brun, [c - Vector2(t, 0), c + Vector2(t, 0)], t)
		5:
			var dore := _mat(Color(1.0, 0.78, 0.25), 0.25)
			dore.metallic = 0.9
			var o := Habillage.liaison(sq, "Head").origin
			for s in [-1.0, 1.0]:
				Habillage._poser(sq, "Head", Habillage._anneau(0.0085, 0.0108), dore, Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2.0)), o + Habillage.LOBE * Vector3(s, 1, 1) + Vector3(0, -0.008, 0)), true)


## Un marin noyé qui marche encore : chair verdâtre, cheveux trempés, yeux laiteux, algues en travers des épaules, bernacles.
static func noyer(perso: Node3D, graine: int) -> void:
	if not perso.modulaire:
		return
	var g := RandomNumberGenerator.new()
	g.seed = graine
	perso.teindre([Color(0.2, 0.25, 0.22), Color(0.27, 0.26, 0.2), Color(0.17, 0.2, 0.24)][g.randi() % 3])
	colorer(perso, Color(0.6, 0.66, 0.58).lerp(Color(0.62, 0.65, 0.68), g.randf()), Color(0.05, 0.07, 0.05), Color(0.82, 0.92, 0.88), false)
	var sq: Skeleton3D = perso.squelette
	if sq == null:
		return
	var algues := [_mat(Color(0.06, 0.1, 0.035), 0.35), _mat(Color(0.13, 0.12, 0.04), 0.35)]
	var croute := _mat(Color(0.55, 0.55, 0.47), 0.9)
	# Mèches d'algues sur la tête, puis sur les épaules.
	for k in 13:
		var a := g.randf_range(-2.5, 2.5) + PI
		var d := Vector3(sin(a), 0, cos(a))
		var haut := Vector3(0, 0.2, -0.01) + d * 0.03
		_tige(sq, "Head", algues[k % 2], [haut, Vector3(0, 0.15, -0.01) + d * 0.1, Vector3(0, 0.04, -0.01) + d * 0.125, Vector3(0, -g.randf_range(0.04, 0.16), 0) + d * g.randf_range(0.12, 0.15)], 0.011, 0.004, 5)
	for s in [["UpperArm.L", 1.0], ["UpperArm.R", -1.0]]:
		for k in 5:
			var z := g.randf_range(-0.07, 0.07)
			var x: float = s[1] * g.randf_range(-0.04, 0.09)
			_tige(sq, s[0], algues[k % 2], [Vector3(x, 0.075, z * 0.4), Vector3(x, 0.05, z + 0.03 * signf(z)), Vector3(x, -g.randf_range(0.08, 0.2), z + 0.05 * signf(z))], 0.012, 0.005, 5)
		for k in 7:
			var a := g.randf() * TAU
			_forme(sq, s[0], Habillage._cylindre(0.35, 1.0, 1.0, 7), croute, Vector3(s[1] * g.randf_range(0.0, 0.1), 0.062 + 0.012 * cos(a), 0.05 * sin(a)), Vector3(g.randf_range(-25, 25), 0, g.randf_range(-25, 25)), Vector3(0.012, 0.016, 0.012) * g.randf_range(0.7, 1.5))
