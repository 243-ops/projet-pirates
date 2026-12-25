extends "res://scripts/ile.gd"
## Île construite en code à partir de sa fiche dans scripts/iles.gd (`id`) :
## sol, relief, monument, décor, matériaux à récolter et bandits selon le niveau.
## Thèmes : champignons, pilotis, marais, volcan, glacier, epaves.

const Iles := preload("res://scripts/iles.gd")
const Decor := preload("res://scripts/decor.gd")
const Recolte := preload("res://scripts/recolte.gd")
const ModeleImporte := preload("res://scripts/modele_importe.gd")
const BANDIT := preload("res://scenes/ennemis/bandit.tscn")
const PNJ := preload("res://scenes/pnj/pnj.tscn")
const MAISON := preload("res://scenes/world/maison.tscn")
const COFFRE := preload("res://scenes/items/coffre.tscn")
const NATURE := "res://assets/quaternius/nature-megakit/"
const PIRATE := "res://assets/kenney/pirate-kit/"

@export var id := "mycelia"

var fiche: Dictionary
var hasard := RandomNumberGenerator.new()
## Endroits déjà pris par un gros décor : Vector3(x, z, rayon).
var occupes: Array[Vector3] = []
var sols_decor := PackedStringArray(["Plage", "Colline"])


const Chef = preload("res://scenes/ennemis/chef.gd")
const Plage = preload("res://scripts/plage.gd")
const Herbe = preload("res://scripts/herbe.gd")
const Lieux = preload("res://scripts/lieux.gd")
const Faune = preload("res://scripts/faune.gd")


func _ready() -> void:
	fiche = Iles.ILES[id]
	rayon = fiche["rayon"]
	nom_ile = fiche["nom"]
	hasard.seed = hash(id)
	super._ready()
	# Une clairière pour le combat contre le chef.
	var arene := _place_du_chef()
	occupes.append(Vector3(arene.x, arene.z, 9.0))
	match fiche["theme"]:
		"champignons": _champignons()
		"pilotis": _pilotis()
		"marais": _marais()
		"volcan": _volcan()
		"glacier": _glacier()
		"epaves": _epaves()
	_recolte()
	_bandits()
	var lieux := Lieux.new()
	lieux.name = "Lieux"
	lieux.id = id
	add_child(lieux)
	if fiche["theme"] != "pilotis":
		var faune := Faune.new()
		faune.name = "Faune"
		faune.rayon = rayon
		add_child(faune)


# --- Briques communes ---------------------------------------------------------

func _matiere(chemin: String, teinte: Color) -> Material:
	var m: Material = load(chemin).duplicate()
	if m is ShaderMaterial:
		# Le sol des îles (scenes/world/sol.gdshader).
		if chemin.ends_with("herbe.tres"):
			teinte = Color(teinte.r * 0.62, teinte.g * 0.74, teinte.b * 0.46)
		m.set_shader_parameter("teinte", teinte)
	else:
		m.albedo_color = teinte
	return m


func _unie(couleur: Color, lumiere := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(couleur, alpha)
	m.roughness = 0.8
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if lumiere > 0.0:
		m.emission_enabled = true
		m.emission = couleur
		m.emission_energy_multiplier = lumiere
	return m


## Plage en pente douce sous l'eau (comme les autres îles).
func _plage(matiere: Material) -> void:
	var plage: StaticBody3D = Plage.new()
	plage.name = "Plage"
	plage.rayon = rayon
	plage.criques = rayon * 0.16
	plage.largeur_plage = 6.0
	plage.graine = hasard.randi() % 50
	plage.matiere = matiere
	add_child(plage)


func _colline(nom: String, centre: Vector3, rayon_sphere: float, matiere: Material) -> void:
	var colline := CSGSphere3D.new()
	colline.name = nom
	colline.use_collision = true
	colline.radius = rayon_sphere
	colline.radial_segments = 48
	colline.rings = 24
	colline.position = centre
	colline.material = matiere
	add_child(colline)
	if not sols_decor.has(nom):
		sols_decor.append(nom)


## Brins d'herbe sur une colline (mêmes centre et rayon que _colline).
func _tapis(centre: Vector3, rayon_sphere: float, pied: Color, pointe: Color, densite := 6.0) -> void:
	var tapis := Herbe.new()
	tapis.centre_colline = centre
	tapis.rayon_colline = rayon_sphere
	tapis.pied = pied
	tapis.pointe = pointe
	tapis.densite = densite
	add_child(tapis)


func _modele(chemin: String, position_locale: Vector3, taille: float, par_hauteur := true,
		collision := true, rotation_y := 0.0) -> Node3D:
	var n := Node3D.new()
	n.set_script(ModeleImporte)
	n.par_hauteur = par_hauteur
	n.collision = collision
	n.longueur = taille
	n.position = position_locale
	n.rotation.y = rotation_y
	n.collision_exacte = true
	if fiche["theme"] == "epaves":
		n.patine = Color(0.52, 0.66, 0.72)  # bois gris, longtemps dans l'eau
	n.scene = load(chemin)
	add_child(n)
	return n


func _decor(fichiers: Array, nombre: int, h_min: float, h_max: float, r_min: float, r_max: float,
		collision := 0.0, libres: Array[Vector3] = []) -> void:
	var d := Node3D.new()
	d.set_script(Decor)
	var modeles: Array[PackedScene] = []
	for f in fichiers:
		modeles.append(load(f if f.begins_with("res://") else NATURE + f + ".gltf"))
	d.modeles = modeles
	d.nombre = nombre
	d.hauteur_min = h_min
	d.hauteur_max = h_max
	d.rayon_min = r_min
	d.rayon_max = r_max
	d.rayon_collision = collision
	d.sols = sols_decor
	d.graine = hasard.randi()
	var zones: Array[Vector3] = []
	for z in libres:
		zones.append(Vector3(global_position.x + z.x, global_position.z + z.y, z.z))
	# Rien ne pousse au milieu des hameaux, des camps et des stèles.
	for z in Lieux.zones(id) + occupes:
		zones.append(Vector3(global_position.x + z.x, global_position.z + z.y, z.z))
	d.zones_libres = zones
	add_child(d)


func _lumiere(position_locale: Vector3, couleur: Color, energie: float, portee: float) -> void:
	var l := OmniLight3D.new()
	l.position = position_locale
	l.light_color = couleur
	l.light_energy = energie
	l.omni_range = portee
	add_child(l)


## Particules simples (spores, fumée, neige, brume).
func _particules(position_locale: Vector3, nombre: int, boite: Vector3, couleur: Color, taille: float,
		vitesse: Vector3, duree: float, lumiere := 0.0) -> void:
	var p := CPUParticles3D.new()
	p.position = position_locale
	p.amount = nombre
	p.lifetime = duree
	p.preprocess = duree
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = boite
	p.direction = vitesse.normalized() if vitesse.length() > 0.0 else Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = vitesse.length() * 0.6
	p.initial_velocity_max = vitesse.length()
	var carre := QuadMesh.new()
	carre.size = Vector2(taille, taille)
	var m := _unie(couleur, lumiere, couleur.a)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	# Tache ronde et floue (sinon les particules sont des carrés).
	var degrade := Gradient.new()
	degrade.set_color(0, Color.WHITE)
	degrade.set_color(1, Color(1, 1, 1, 0))
	var rond := GradientTexture2D.new()
	rond.gradient = degrade
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = rond
	if taille > 2.0:
		# Fumée et brume : éclairées par le soleil ou la lune, et sans coupure nette contre le sol.
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		m.emission_enabled = false
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 3.0
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 2.0
		m.distance_fade_max_distance = 12.0
		m.albedo_texture = preload("res://scripts/cycle_jour.gd")._rond_doux()
	carre.material = m
	p.mesh = carre
	var fondu := Gradient.new()
	fondu.set_color(0, Color(1, 1, 1, 0))
	fondu.add_point(0.2, Color.WHITE)
	fondu.add_point(0.8, Color.WHITE)
	fondu.set_color(fondu.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = fondu
	add_child(p)


func _point_au_hasard(r_min: float, r_max: float) -> Vector3:
	var angle := hasard.randf() * TAU
	var r := lerpf(r_min, r_max, hasard.randf())
	return Vector3(cos(angle) * r, 0.0, sin(angle) * r)


# --- Thèmes --------------------------------------------------------------------

func _champignons() -> void:
	_plage(_matiere("res://assets/materiaux/sable.tres", Color(1.0, 0.95, 0.95)))
	_colline("Colline", Vector3(0, -24, 0), 32.0, _matiere("res://assets/materiaux/herbe.tres", Color(0.85, 0.75, 1.0)))
	_tapis(Vector3(0, -24, 0), 32.0, Color(0.16, 0.12, 0.26), Color(0.55, 0.5, 0.78))
	# Le Grand Chapeau : un champignon plus haut qu'un mât.
	var pied := CSGCylinder3D.new()
	pied.radius = 2.4
	pied.height = 20.0
	pied.position = Vector3(0, 17, 0)
	pied.use_collision = true
	pied.material = _unie(Color(0.95, 0.9, 0.8))
	add_child(pied)
	var chapeau := CSGSphere3D.new()
	chapeau.radius = 11.0
	chapeau.radial_segments = 32
	chapeau.rings = 16
	chapeau.scale = Vector3(1, 0.4, 1)
	chapeau.position = Vector3(0, 27, 0)
	chapeau.material = _unie(Color(0.6, 0.2, 0.38), 0.12)
	add_child(chapeau)
	for i in 9:
		var tache := CSGSphere3D.new()
		var a := TAU * i / 9.0
		tache.radius = 1.1
		tache.position = Vector3(cos(a) * 6.5, 30.2, sin(a) * 6.5)
		tache.material = _unie(Color(1.0, 0.95, 0.6), 2.0)
		add_child(tache)
	_lumiere(Vector3(0, 22, 0), Color(1.0, 0.8, 0.5), 3.0, 30.0)
	_particules(Vector3(0, 12, 0), 80, Vector3(30, 8, 30), Color(1.0, 0.85, 0.3, 0.9), 0.25,
		Vector3(0, 0.4, 0), 8.0, 3.0)
	var centre: Array[Vector3] = [Vector3(0, 0, 4)]
	_decor(["Mushroom_Common", "Mushroom_Laetiporus"], 26, 3.0, 8.0, 7.0, 36.0, 0.5, centre)
	_decor(["Fern_1", "Plant_1", "Plant_7", "Grass_Wispy_Tall", "Flower_3_Group", "Clover_1"], 70, 0.4, 1.2, 4.0, 38.0)


func _pilotis() -> void:
	var bois := load("res://assets/materiaux/bois.tres") as Material
	# Un grand plancher sur pilotis : c'est le « sol » de la cité.
	var plancher := CSGCylinder3D.new()
	plancher.name = "Plage"
	plancher.use_collision = true
	plancher.radius = rayon - 1.0
	plancher.height = 0.5
	plancher.sides = 40
	plancher.position = Vector3(0, 1.2, 0)
	plancher.material = bois
	add_child(plancher)
	var pieux := _unie(Color(0.35, 0.25, 0.17))
	for i in 40:
		var a := TAU * i / 40.0
		for r in [rayon - 2.0, rayon * 0.55]:
			var pieu := CSGCylinder3D.new()
			pieu.radius = 0.35
			pieu.height = 5.0
			pieu.position = Vector3(cos(a) * r, -1.2, sin(a) * r)
			pieu.material = pieux
			add_child(pieu)
	# Garde-corps bas tout autour, sauf aux quatre escales.
	for i in 40:
		var a := TAU * (i + 0.5) / 40.0
		if i % 10 == 0:
			continue
		var barre := CSGBox3D.new()
		barre.size = Vector3(0.15, 0.8, 5.6)
		barre.position = Vector3(cos(a) * (rayon - 1.3), 1.85, sin(a) * (rayon - 1.3))
		barre.rotation.y = -a
		barre.use_collision = true
		barre.material = bois
		add_child(barre)
	# Tour de guet au centre, maisons en cercle tournées vers elle.
	_modele(PIRATE + "tower-complete-large.glb", Vector3(0, 1.45, 0), 16.0)
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var p := Vector3(cos(a) * 22.0, 1.45, sin(a) * 22.0)
		var maison := MAISON.instantiate()
		maison.position = p
		maison.rotation.y = atan2(-p.x, -p.z)
		maison.couleur_murs = Color.from_hsv(hasard.randf_range(0.05, 0.15), 0.25, 0.95)
		maison.couleur_toit = Color.from_hsv(hasard.randf_range(0.0, 0.6), 0.55, 0.7)
		add_child(maison)
	var drapeaux := ["flag-high.glb", "flag-high-pennant.glb", "flag-pennant.glb", "flag.glb"]
	for i in 6:
		var a := TAU * i / 6.0
		_modele(PIRATE + drapeaux[i % 4], Vector3(cos(a) * 12.0, 1.45, sin(a) * 12.0), 6.0, true, false)
	for i in 14:
		var p := _point_au_hasard(9.0, 33.0)
		if not _libre(p):
			continue
		var f: String = ["barrel.glb", "crate.glb", "crate-bottles.glb"][i % 3]
		_modele(PIRATE + f, p + Vector3(0, 1.45, 0), 1.0, true, true, hasard.randf() * TAU)
	_lumiere(Vector3(0, 12, 0), Color(1.0, 0.75, 0.45), 2.0, 40.0)
	var habitants := [
		["Capucine la changeuse", "femmes/Medieval", ["Bienvenue aux Mille Quais ! Ici, tout s'achète et tout se vend.", "Les pavillons de la tour ? Un pour chaque port qui commerce avec nous."]],
		["Barnabé le docker", "hommes/Farmer", ["Pas d'armes sur les quais, l'ami. La règle est la même pour tout le monde.", "On dit qu'au-delà de la Mer de Cendre, il y a des forgerons qui vivent dans un volcan."]],
		["Nella la cartographe", "femmes/Soldier", ["Ouvre ta carte avec M : j'y ai noté toutes les îles connues.", "Le Cimetière des Coques, au sud-ouest… Les épaves y cachent de l'or, mais ceux qui y vont rentrent rarement."]],
	]
	for i in habitants.size():
		var a := TAU * i / 3.0 + 0.9
		var pnj := PNJ.instantiate()
		pnj.nom = habitants[i][0]
		pnj.tenue = habitants[i][1]
		pnj.lignes = PackedStringArray(habitants[i][2])
		pnj.position = Vector3(cos(a) * 15.0, 1.45, sin(a) * 15.0)
		pnj.rotation.y = hasard.randf() * TAU
		add_child(pnj)


func _marais() -> void:
	_plage(_matiere("res://assets/materiaux/sable.tres", Color(0.5, 0.48, 0.35)))
	_colline("Colline", Vector3(-6, -26, 4), 30.0, _matiere("res://assets/materiaux/herbe.tres", Color(0.5, 0.55, 0.38)))
	_tapis(Vector3(-6, -26, 4), 30.0, Color(0.12, 0.15, 0.06), Color(0.42, 0.44, 0.2))
	# Mares d'eau sombre.
	for i in 5:
		var p := _point_au_hasard(10.0, 30.0)
		var mare := CSGCylinder3D.new()
		mare.radius = hasard.randf_range(2.5, 5.0)
		mare.height = 0.1
		mare.position = p + Vector3(0, 1.1, 0)
		var eau := _unie(Color(0.12, 0.18, 0.12))
		eau.roughness = 0.05
		eau.metallic = 0.3
		mare.material = eau
		add_child(mare)
	# Lanternes qui brillent toutes seules.
	var bois := load("res://assets/materiaux/bois.tres") as Material
	for i in 9:
		var p := _point_au_hasard(6.0, 32.0)
		var poteau := CSGCylinder3D.new()
		poteau.radius = 0.12
		poteau.height = 3.0
		poteau.position = p + Vector3(0, 2.0, 0)
		poteau.material = bois
		add_child(poteau)
		var lanterne := CSGBox3D.new()
		lanterne.size = Vector3(0.45, 0.6, 0.45)
		lanterne.position = p + Vector3(0, 3.6, 0)
		lanterne.material = _unie(Color(1.0, 0.65, 0.25), 4.0)
		add_child(lanterne)
		_lumiere(p + Vector3(0, 3.6, 0), Color(1.0, 0.6, 0.25), 1.6, 9.0)
	_particules(Vector3(0, 2.5, 0), 40, Vector3(30, 1.5, 30), Color(0.85, 0.9, 0.85, 0.3), 9.0,
		Vector3(0.4, 0, 0), 12.0)
	_decor(["DeadTree_1", "DeadTree_2", "DeadTree_3", "DeadTree_4", "DeadTree_5", "TwistedTree_1",
		"TwistedTree_3", "TwistedTree_5"], 22, 5.0, 10.0, 5.0, 34.0, 0.4)
	_decor(["Grass_Wispy_Tall", "Grass_Common_Tall", "Fern_1", "Mushroom_Common"], 60, 0.5, 1.3, 3.0, 36.0)


func _volcan() -> void:
	_plage(_matiere("res://assets/materiaux/sable.tres", Color(0.42, 0.38, 0.36)))
	# Le cône du volcan, avec son cratère.
	var cone := CSGPolygon3D.new()
	cone.name = "Volcan"
	cone.use_collision = true
	cone.polygon = PackedVector2Array([Vector2(0, 0.5), Vector2(28, 0.5), Vector2(10, 24), Vector2(7, 24),
		Vector2(5, 20), Vector2(0, 20)])
	cone.mode = CSGPolygon3D.MODE_SPIN
	cone.spin_degrees = 360.0
	cone.spin_sides = 40
	cone.position = Vector3(4, 0, -4)
	var coulees := ShaderMaterial.new()
	coulees.shader = preload("res://scenes/world/volcan.gdshader")
	coulees.set_shader_parameter("couleur", load("res://assets/polyhaven/textures/roche_couleur.jpg"))
	coulees.set_shader_parameter("relief", load("res://assets/polyhaven/textures/roche_normale.jpg"))
	coulees.set_shader_parameter("bruit", load("res://assets/textures/ecume.png"))
	cone.material = coulees
	add_child(cone)
	var lave := CSGCylinder3D.new()
	lave.radius = 6.5
	lave.height = 0.4
	lave.position = Vector3(4, 21, -4)
	lave.material = _unie(Color(1.0, 0.35, 0.05), 6.0)
	add_child(lave)
	_lumiere(Vector3(4, 26, -4), Color(1.0, 0.45, 0.15), 6.0, 60.0)
	for i in 5:
		var a := TAU * i / 5.0
		_lumiere(Vector3(4 + cos(a) * 24.0, 6.5, -4 + sin(a) * 24.0), Color(1.0, 0.4, 0.12), 3.0, 18.0)
	_particules(Vector3(4, 30, -4), 40, Vector3(4, 2, 4), Color(0.3, 0.28, 0.27, 0.5), 8.0,
		Vector3(0.6, 3.0, 0), 10.0)
	_particules(Vector3(4, 22, -4), 30, Vector3(5, 1, 5), Color(1.0, 0.6, 0.2, 1.0), 0.3,
		Vector3(0, 5.0, 0), 2.0, 4.0)
	var libre: Array[Vector3] = [Vector3(4, -4, 29)]
	_decor(["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"], 22, 1.5, 4.0, 28.0, 42.0, 1.0, libre)
	_decor(["DeadTree_2", "DeadTree_4"], 8, 3.0, 5.0, 28.0, 42.0, 0.3)
	_decor(["Pebble_Round_3", "Pebble_Square_4"], 20, 0.3, 0.8, 28.0, 42.0)


func _glacier() -> void:
	# Neige : la texture du sable, très claire et bleutée (relief et ombres douces).
	var neige := _matiere("res://assets/materiaux/sable.tres", Color(0.66, 0.78, 0.98))
	neige.set_shader_parameter("eclat", 2.0)
	neige.set_shader_parameter("force_relief", 0.5)
	neige.set_shader_parameter("blancheur", 0.85)
	_plage(neige)
	_colline("Colline", Vector3(5, -22, -5), 30.0, neige)
	# Crocs de glace bleue.
	var glace := _unie(Color(0.55, 0.8, 1.0), 0.35, 0.85)
	glace.roughness = 0.1
	glace.metallic_specular = 1.0
	for i in 20:
		var p := _point_au_hasard(8.0, 34.0)
		if not _libre(p):
			continue
		occupes.append(Vector3(p.x, p.z, 3.5))
		var croc := CSGCylinder3D.new()
		var h := hasard.randf_range(4.0, 13.0)
		croc.cone = true
		croc.radius = h * 0.22
		croc.height = h
		croc.sides = 6
		croc.use_collision = true
		croc.position = p + Vector3(0, h * 0.5, 0)
		croc.rotation = Vector3(hasard.randf_range(-0.25, 0.25), hasard.randf() * TAU, hasard.randf_range(-0.25, 0.25))
		croc.material = glace
		add_child(croc)
	_particules(Vector3(0, 25, 0), 300, Vector3(45, 3, 45), Color(1, 1, 1, 0.9), 0.15,
		Vector3(0.3, -2.0, 0), 12.0, 0.5)
	_decor(["Pine_1", "Pine_2", "Pine_3", "Pine_4", "Pine_5"], 28, 6.0, 12.0, 6.0, 34.0, 0.5)
	_decor(["Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"], 10, 1.2, 3.0, 6.0, 36.0, 0.8)


func _epaves() -> void:
	_plage(_matiere("res://assets/materiaux/sable.tres", Color(0.72, 0.72, 0.74)))
	_colline("Colline", Vector3(0, -27, 0), 30.0, _matiere("res://assets/materiaux/sable.tres", Color(0.62, 0.62, 0.64)))
	# Épaves échouées, penchées dans tous les sens.
	var epaves := ["ship-wreck.glb", "ship-wreck.glb", "ship-wreck.glb", "ship-ghost.glb", "ship-wreck.glb"]
	for i in epaves.size():
		var a := TAU * i / epaves.size() + 0.3
		var r := 20.0 if i % 2 == 0 else 27.0
		# Pas d'épave sur un camp ou une stèle : on la décale le long de la plage.
		for essai in 20:
			if _libre(Vector3(cos(a), 0, sin(a)) * r):
				break
			a += 0.15
		occupes.append(Vector3(cos(a) * r, sin(a) * r, 8.0))
		var e := _modele(PIRATE + epaves[i], Vector3(cos(a) * r, 0.3, sin(a) * r),
			hasard.randf_range(14.0, 20.0), false, true, a + hasard.randf_range(-0.6, 0.6))
		e.rotation.z = hasard.randf_range(-0.3, 0.3)
	for i in 8:
		var p := _point_au_hasard(6.0, 30.0)
		if not _libre(p):
			continue
		var m := _modele(PIRATE + "mast-ropes.glb", p + Vector3(0, 0.5, 0), hasard.randf_range(5.0, 9.0), true, false, hasard.randf() * TAU)
		m.rotation.x = hasard.randf_range(0.4, 1.2)
	for i in 16:
		var p := _point_au_hasard(4.0, 32.0)
		if not _libre(p):
			continue
		var f: String = ["barrel.glb", "crate.glb", "rocks-sand-a.glb", "rocks-sand-b.glb"][i % 4]
		_modele(PIRATE + f, p + Vector3(0, 1.0, 0), hasard.randf_range(1.0, 2.5), true, true, hasard.randf() * TAU)
	var coffre := COFFRE.instantiate()
	coffre.recompense_or = 600
	coffre.drapeau = "coffre_coques"
	coffre.position = Vector3(0, 3.6, 0)
	add_child(coffre)
	_particules(Vector3(0, 2, 0), 25, Vector3(30, 1, 30), Color(0.8, 0.85, 0.95, 0.1), 10.0,
		Vector3(0.5, 0, 0), 12.0)
	_decor(["DeadTree_1", "DeadTree_3", "Grass_Wispy_Short"], 16, 0.5, 6.0, 4.0, 34.0)


# --- Ressources et ennemis -------------------------------------------------------

func _recolte() -> void:
	var r := Node3D.new()
	r.name = "Recolte"
	r.set_script(Recolte)
	r.materiaux = PackedStringArray(fiche["materiaux"])
	r.nombre = 9
	r.rayon_min = 4.0
	r.rayon_max = rayon - 5.0
	r.graine = hasard.randi()
	add_child(r)


## Faux si ce point est dans un lieu habité ou près d'une stèle.
func _libre(p: Vector3) -> bool:
	return (Lieux.zones(id) + occupes).all(func(z): return Vector2(p.x - z.x, p.z - z.y).length() > z.z)


func _bandits() -> void:
	var n: int = fiche["niveau"]
	for i in fiche.get("bandits", 0):
		var b := BANDIT.instantiate()
		b.vie_max = 40 + 30 * n
		b.degats = 4 + 3 * n
		b.armure = clampf(0.1 * (n - 2), 0.0, 0.4)
		b.butin = 8 * n
		b.vitesse = 4.3 + 0.2 * n
		# Un groupe varié : bretteurs, une brute, un tireur… (squelettes au Cimetière des Coques).
		b.role = ["bretteur", "tireur", "brute", "bretteur", "tireur"][(i + n) % 5]
		if i % 3 != 2:
			b.peuple = preload("res://scripts/peuples.gd").BANDITS.get(fiche["theme"], "")
		if fiche["theme"] == "epaves":
			b.apparence = load("res://assets/quaternius/pirate-kit/%s.gltf" % ["Characters_Skeleton", "Characters_Skeleton_Headless"][i % 2])
		var a: float = TAU * i / maxf(1.0, fiche["bandits"]) + 0.5
		for essai in 24:
			if _libre(Vector3(cos(a), 0, sin(a)) * rayon * 0.7):
				break
			a += 0.25
		b.position = Vector3(cos(a) * rayon * 0.7, 8.0, sin(a) * rayon * 0.7)
		add_child(b)
	_chef(n)


## Le chef de l'île (scenes/ennemis/chef.gd), sauf s'il est déjà vaincu.
func _chef(n: int) -> void:
	await get_tree().process_frame  # la sauvegarde est rechargée après la construction des îles
	await get_tree().process_frame
	if not Chef.CHEFS.has(id) or GameState.drapeaux.get("chef_" + id, false):
		return
	var c := BANDIT.instantiate()
	c.set_script(Chef)
	c.id = id
	c.vie_max = 160 + 90 * n
	c.degats = 8 + 3 * n
	c.butin = 60 * n
	c.vitesse = 4.6
	c.position = _place_du_chef()
	add_child(c)


## Il attend du côté de l'île tourné vers le centre du monde (là où l'on accoste d'habitude) ;
## au volcan, au pied de la pente, pas dessus.
func _place_du_chef() -> Vector3:
	var vers := -global_position.normalized() * rayon * (0.74 if fiche["theme"] == "volcan" else 0.45)
	return Vector3(vers.x, 10.0, vers.z)
