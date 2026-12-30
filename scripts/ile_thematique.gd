extends "res://scripts/ile.gd"
## Île construite en code à partir de sa fiche dans scripts/iles.gd (`id`) :
## sol, relief, monument, décor, matériaux à récolter et bandits selon le niveau.
## Thèmes : champignons, pilotis, marais, volcan, glacier, epaves.

const Iles := preload("res://scripts/iles.gd")
const Decor := preload("res://scripts/decor.gd")
const Recolte := preload("res://scripts/recolte.gd")
const Navire = preload("res://scripts/navire.gd")
const Aubemer := preload("res://scripts/aubemer.gd")
const ModeleImporte := preload("res://scripts/modele_importe.gd")
const Rodeurs := preload("res://scripts/rodeurs.gd")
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
var sols_decor := PackedStringArray(["Plage"])


const Chef = preload("res://scenes/ennemis/chef.gd")
const Herbe = preload("res://scripts/herbe.gd")
const Lieux = preload("res://scripts/lieux.gd")
const Faune = preload("res://scripts/faune.gd")


const Relief = preload("res://scripts/relief.gd")
const Champignon = preload("res://scripts/champignon.gd")
const Pierres = preload("res://scripts/pierres.gd")
const Ouvrages = preload("res://scripts/ouvrages.gd")
const BRUIT = preload("res://assets/textures/ecume.png")
const TEXTURES := "res://assets/polyhaven/textures/"

## La cité engloutie (scripts/aubemer.gd), sur son île seulement.
var cite: Node3D
## Le sol sculpté (null pour la cité sur pilotis, qui a un plancher).
var sol: Relief = null
## Aspect des rochers et des feuillages posés par le décor (voir _retoucher).
var roche_teinte := Color(0.6, 0.6, 0.6)
var roche_dessus := Color(0.3, 0.36, 0.18)
var roche_part := 0.6
var roche_gris := 0.6
var feuilles_teinte := Color(0, 0, 0, 0)
var neige := 0.0
var _retouches := {}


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
		"desert": _desert()
		"pitons": _pitons()
		"tortue": _tortue()
		"phare": _phare()
		"aubemer":
			hauteur_rive = 1.25
			cite = Aubemer.new()
			cite.name = "Cite"
			add_child(cite)
	_recolte()
	_bandits()
	var lieux := Lieux.new()
	lieux.name = "Lieux"
	lieux.id = id
	add_child(lieux)
	if fiche["theme"] not in ["pilotis", "aubemer"]:
		var faune := Faune.new()
		faune.name = "Faune"
		faune.rayon = rayon
		add_child(faune)


## On débarque là où le sol est bas et plat : jamais dans une falaise ni dans le bassin du port.
func point_de_debarquement(p: Vector3) -> Variant:
	var lieu: Variant = super.point_de_debarquement(p)
	if lieu == null:
		return null
	var depart := Vector2(p.x - global_position.x, p.z - global_position.z).angle()
	# Et jamais dans un rocher, une épave ou une pile de caisses.
	var requete := PhysicsShapeQueryParameters3D.new()
	var corps := CapsuleShape3D.new()
	corps.radius = 0.5
	corps.height = 1.6
	requete.shape = corps
	for i in 40:
		var ecart := ceilf(i / 2.0) * 0.08 * (1.0 if i % 2 else -1.0)
		for retrait: float in [4.0, 6.0, 8.0]:
			var q := Vector2.from_angle(depart + ecart) * (rayon - retrait)
			var h := _hauteur(q.x, q.y)
			if h > 0.25 and h < 3.0 and (sol == null or sol.normale(q.x, q.y).y > 0.85):
				var libre := global_position + Vector3(q.x, h + 0.7, q.y)
				requete.transform.origin = libre + Vector3.UP * 0.6
				if get_world_3d().direct_space_state.intersect_shape(requete, 1).is_empty():
					return libre
	return lieu


## Hauteur du sol en un point (repère de l'île).
func _hauteur(x: float, z: float) -> float:
	if sol:
		return sol.altitude(x, z)
	if fiche["theme"] == "aubemer":
		return Aubemer.altitude(x, z)
	return QUAI if _sur_le_quai(Vector2(x, z)) else -5.0


func _pose(p: Vector3, plus := 0.0) -> Vector3:
	return Vector3(p.x, _hauteur(p.x, p.z) + plus, p.z)


# --- Briques communes ---------------------------------------------------------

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


## Le sol sculpté de l'île (scripts/relief.gd) avec sa matière : réglages de terrain.gdshader.
func _relief(couche: String, reglages: Dictionary, plats: Array[Vector3] = [], autre: Material = null) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/terrain.gdshader")
	m.set_shader_parameter("sable", load(TEXTURES + "sable_couleur.jpg"))
	m.set_shader_parameter("sable_relief", load(TEXTURES + "sable_normale.jpg"))
	m.set_shader_parameter("herbe", load(TEXTURES + couche + "_couleur.jpg"))
	m.set_shader_parameter("roche", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("roche_relief", load(TEXTURES + "roche_normale.jpg"))
	m.set_shader_parameter("bruit", BRUIT)
	m.set_shader_parameter("gris", roche_gris)
	for cle in reglages:
		m.set_shader_parameter(cle, reglages[cle])
	sol = Relief.new()
	sol.name = "Plage"
	sol.id = id
	sol.rayon = rayon
	sol.graine = hasard.randi() % 50
	sol.matiere = autre if autre else m
	sol.couche_bas = reglages.get("couche_bas", 1.4)
	sol.couche_taches = reglages.get("couche_taches", 1.0)
	# Restent plats : les lieux, l'arène du chef et la grève où l'on accoste.
	var greve := Lieux._direction(id, 0.0) * (rayon - 7.0)
	sol.plats = Lieux.zones(id, false) + occupes + plats
	sol.plats.append(Vector3(greve.x, greve.y, 6.0))
	add_child(sol)


## Brins d'herbe sur la couche verte du relief.
func _tapis(pied: Color, pointe: Color, densite := 6.0, allonge := 1.0, bande := Vector2(1.0, 60.0), part := 1.0, plan: Texture2D = null, cote := 80.0) -> void:
	var tapis := Herbe.new()
	tapis.relief = sol
	tapis.rayon_vert = rayon * part
	tapis.pied = pied
	tapis.pointe = pointe
	tapis.densite = densite
	tapis.allonge = allonge
	tapis.bande = bande
	tapis.plan_sol = plan
	tapis.cote_plan = cote
	for z in Lieux.zones(id):
		tapis.zones_libres.append(Vector3(global_position.x + z.x, global_position.z + z.y, z.z * 0.8))
	add_child(tapis)


## Un matériau de roche (scenes/world/rocher.gdshader) aux couleurs de l'île.
func _roche(teinte: Color, dessus: Color, part: float, rugosite := 0.9) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/rocher.gdshader")
	m.set_shader_parameter("roche", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + "roche_normale.jpg"))
	m.set_shader_parameter("bruit", BRUIT)
	m.set_shader_parameter("teinte", teinte)
	m.set_shader_parameter("dessus", dessus)
	m.set_shader_parameter("part", part)
	m.set_shader_parameter("rugosite", rugosite)
	m.set_shader_parameter("gris", roche_gris)
	return m


## Met les modèles du décor aux couleurs de l'île : rochers, feuillages, troncs, neige.
func _retoucher(modele: Node3D, chemin: String) -> void:
	for m: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		if chemin.contains("Rock_") or chemin.contains("Pebble"):
			if not _retouches.has("roche"):
				_retouches["roche"] = _roche(roche_teinte, roche_dessus, roche_part)
			m.material_override = _retouches["roche"]
			continue
		for i in m.mesh.get_surface_count():
			var vue: Material = m.get_active_material(i)
			if vue == null:
				continue
			if not _retouches.has(vue):
				var copie: Material = vue.duplicate()
				if copie is ShaderMaterial:
					copie.set_shader_parameter("neige", neige)
					if feuilles_teinte.a > 0.0 and not chemin.contains("Mushroom") and not chemin.contains("Plant_7"):
						copie.set_shader_parameter("repeint", feuilles_teinte)
				elif copie is StandardMaterial3D:
					# Écorce : les troncs orangés du pack deviennent brun gris.
					copie.albedo_color = Color(0.3, 0.33, 0.4) if chemin.contains("Pine") else copie.albedo_color
					if fiche["theme"] == "volcan":
						copie.albedo_color = Color(0.22, 0.2, 0.2)
				_retouches[vue] = copie
			m.set_surface_override_material(i, _retouches[vue])


## Un disque d'eau dormante posé à l'altitude des mares.
func _eau(centre: Vector3, large: float, fond: Color, lentilles: float, lueur := Color.BLACK) -> void:
	var d := CylinderMesh.new()
	d.top_radius = large
	d.bottom_radius = large
	d.height = 0.01
	d.radial_segments = 48
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/eau_dormante.gdshader")
	m.set_shader_parameter("bruit", BRUIT)
	m.set_shader_parameter("rides", preload("res://assets/textures/vagues_normale.png"))
	m.set_shader_parameter("fond", fond)
	m.set_shader_parameter("part_lentilles", lentilles)
	m.set_shader_parameter("lueur", lueur)
	var eau := MeshInstance3D.new()
	eau.mesh = d
	eau.material_override = m
	eau.position = Vector3(centre.x, Relief.EAU, centre.z)
	eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(eau)


## Un endroit libre, sec et pas trop pentu ; Vector3.INF si rien n'a été trouvé.
func _place(r_min: float, r_max: float, large := 1.0, pente := 0.8, y_min := 0.85, y_max := 60.0) -> Vector3:
	for essai in 30:
		var p := _pose(_point_au_hasard(r_min, r_max))
		if p.y < y_min or p.y > y_max or not _libre(p, large):
			continue
		if sol and sol.normale(p.x, p.z).y < pente:
			continue
		return p
	return Vector3.INF


## Navire amarré, voiles au vent, avec une coque solide.
func _navire_a_quai(genre: String, lieu: Vector3, cap: float) -> void:
	var n: Node3D = Navire.construire(genre)
	n.position = lieu
	n.rotation.y = cap
	add_child(n)
	var infos: Dictionary = Navire.TYPES[genre]
	var corps := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(infos["B"] * 1.8, infos["H"] * 2.0, infos["L"] * 0.9)
	corps.add_child(c)
	n.add_child(corps)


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
	n.fond = 0.0
	if chemin.begins_with(PIRATE):
		match fiche["theme"]:
			"epaves":  # bois gris, longtemps dans l'eau
				n.patine = Color(0.6, 0.62, 0.6)
				n.gris = 0.8
				n.algues = 1.0
			_:
				n.patine = Color(1.0, 0.86, 0.7)
				n.gris = 0.6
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
	d.retouche = _retoucher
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

## Mycélia : un plateau moussu sous le Grand Chapeau, une forêt de champignons, un étang noir.
## Le sous-bois est semé par decor_mycelia.gd, le hameau dessiné par hameau_mycelia.gd.
func _champignons() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/sous_bois.gdshader")
	for paire: Array in [["sable", "sable"], ["mousse", "rocher_moussu"], ["humus", "humus"], ["boue", "terre"], ["roche", "falaise"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("pierre", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("plan", load("res://assets/textures/mycelia_sol.png"))
	m.set_shader_parameter("bruit", BRUIT)
	_relief("herbe", {"couche_taches": 1.3}, [], m)
	var roi := sol.point(215.0, 9.0)
	occupes.append(Vector3(roi.x, roi.z, 4.0))
	Champignon.poser(self, roi, 27.0, 14.5, "parasol", "pourpre", 5)
	# Sa cour : des géants de toutes les formes, serrés sur les hauteurs.
	var genres := [["dome", "pourpre"], ["cloche", "violet"], ["parasol", "rouille"], ["dome", "rouille"], ["cloche", "ivoire"], ["parasol", "violet"], ["coupe", "azur"]]
	for i in 26:
		var h := hasard.randf_range(4.0, 8.0) if i > 8 else hasard.randf_range(9.0, 15.0)
		var g: Array = genres[i % genres.size()]
		var large := h * hasard.randf_range(0.3, 0.42) * (0.7 if g[0] == "cloche" else 1.0)
		var p := _place(5.0, 32.0, large * 0.45, 0.8, 1.1)
		if p == Vector3.INF:
			continue
		occupes.append(Vector3(p.x, p.z, large * 0.62))
		Champignon.poser(self, p, h, large, g[0], g[1], i + 11)
	var etang := sol.point(180.0, 28.0)
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var q := _pose(etang + Vector3(cos(a), 0, sin(a)) * hasard.randf_range(6.0, 8.0))
		var h := hasard.randf_range(0.9, 2.6)
		Champignon.poser(self, q, h, h * 0.42, "coupe" if i % 2 else "cloche", "azur", 80 + i)
		occupes.append(Vector3(q.x, q.z, 0.6))
	_eau(etang, 9.0, Color(0.012, 0.022, 0.018), 0.22, Color(0.0, 0.02, 0.02))
	_tapis(Color(0.05, 0.075, 0.03), Color(0.3, 0.34, 0.14), 5.0, 0.8)
	# Spores dans la lumière, et brume basse entre les pieds.
	_particules(Vector3(0, 6, 0), 90, Vector3(32, 6, 32), Color(0.95, 0.9, 0.72, 0.5), 0.045,
		Vector3(0.12, 0.12, 0), 10.0, 0.5)
	_particules(Vector3(0, 2.2, 0), 16, Vector3(30, 0.8, 30), Color(0.55, 0.6, 0.56, 0.1), 11.0, Vector3(0.18, 0.0, 0.05), 16.0, 0.0)
	var nature: Node3D = load("res://scripts/decor_mycelia.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	nature.etang = etang
	add_child(nature)
	var zone: Vector3 = Lieux.zones(id)[0]
	var hameau: Node3D = load("res://scripts/hameau_mycelia.gd").new()
	hameau.name = "Hameau"
	hameau.position = _pose(Vector3(zone.x, 0, zone.y))
	hameau.rotation.y = atan2(-zone.x, -zone.y)
	add_child(hameau)


# --- Escale des Mille Quais -----------------------------------------------------

const QUAI := 1.45
const CANAL := Vector2(12.5, 17.5)
## Bassin du port : direction (degrés), demi-largeur (m), début (m du centre).
const PORT := Vector3(270.0, 7.5, 26.5)


func _sur_le_quai(p: Vector2) -> bool:
	var r := p.length()
	if r > rayon - 1.0 or (r > CANAL.x and r < CANAL.y):
		return false
	var u := Lieux._direction(id, PORT.x)
	return not (p.dot(u) > PORT.z and absf(p.cross(u)) < PORT.y)


## Escale : une cité de planches, son canal rond, son port et son grand phare.
func _pilotis() -> void:
	hauteur_rive = QUAI
	var decor: Node3D = load("res://scripts/decor_escale.gd").new()
	decor.name = "Decor"
	decor.position.y = QUAI
	_plancher(decor)
	for lieu in [["port", PORT.x, PORT.z], ["marche", 0.0, 31.0], ["chantier", 180.0, 31.0]]:
		var ou: Vector2 = Lieux._direction(id, lieu[1]) * float(lieu[2])
		decor.set(lieu[0], Transform3D(Basis(Vector3.UP, atan2(-ou.x, -ou.y)), Vector3(ou.x, 0, ou.y)))
	for l: Vector3 in decor.FANAUX:
		occupes.append(Vector3(l.x, l.y, 0.9))
	Ouvrages.phare(self, Vector3(0, QUAI, 0), 27.0)
	occupes.append(Vector3(0, 0, 5.0))
	# Quatre ponts sur le canal, et des descentes dans l'eau entre eux.
	for i in 4:
		var u := Lieux._direction(id, i * 90.0)
		var v := Lieux._direction(id, i * 90.0 + 45.0)
		var u3 := Vector3(u.x, 0, u.y)
		var v3 := Vector3(v.x, 0, v.y)
		# Seules les collisions servent ici : decor_escale.gd dessine les planches.
		var de := u3 * (CANAL.x - 0.6)
		var vers := u3 * (CANAL.y + 0.6)
		Ouvrages.pont(self, de + Vector3.UP * (QUAI - 0.04), vers + Vector3.UP * (QUAI - 0.04), 3.4, 1.1, Ouvrages.BOIS)
		(get_child(-1) as Node3D).hide()
		decor.ponts.append([de, vers, 1.1])
		var pente := []
		var travers := v3.cross(Vector3.UP)
		for k in 11:
			var q := v3 * lerpf(CANAL.y + 0.1, CANAL.y - 3.4, k / 10.0) + Vector3.UP * lerpf(QUAI - 0.08, -0.9, k / 10.0)
			pente.append([q - travers, q + travers, 0.4, 0.12])
		Ouvrages.charpente(self, pente, Ouvrages.BOIS, true).hide()
		decor.descentes.append([v3 * (CANAL.y + 0.1) + Vector3.DOWN * 0.08, v3 * (CANAL.y - 3.4) + Vector3.DOWN * (QUAI + 0.9)])
	# Le bassin du port, avec ses navires à quai.
	var port := Lieux._direction(id, PORT.x)
	var large := port.rotated(PI / 2.0)
	var cap := atan2(-port.x, -port.y)
	for d in [[-3.6, 35.0, "sloop"], [3.4, 34.5, "marchand"]]:
		var q: Vector2 = port * d[1] + large * d[0]
		_navire_a_quai(d[2], Vector3(q.x, 0.0, q.y), cap)
	# Maisons à étages autour de la place, de toutes les tailles.
	var toits: Array[Vector3] = []
	var murs := [Color(0.93, 0.85, 0.68), Color(0.72, 0.82, 0.8), Color(0.9, 0.68, 0.52), Color(0.86, 0.84, 0.78), Color(0.8, 0.75, 0.55)]
	for i in 27:
		var dehors := i >= 14
		var a := TAU * i / 14.0 + 0.1 if not dehors else TAU * (i - 14) / 13.0 + 0.3
		var r := 32.8 if dehors else 22.4 + 1.2 * (i % 2)
		var p := Vector3(cos(a) * r, QUAI, sin(a) * r)
		var large_m: float = [6.0, 4.0, 6.0, 8.0, 4.0][i % 5]
		if not _libre(p, large_m * (0.2 if dehors else 0.36)) or (p.x * port.x + p.z * port.y > PORT.z - 4.5 and absf(Vector2(p.x, p.z).cross(port)) < PORT.y + large_m * 0.5 + 0.5):
			continue
		# On garde libres les avenues des ponts.
		var avenue := false
		for k in 4:
			avenue = avenue or absf(angle_difference(a, Lieux._direction(id, k * 90.0).angle())) * r < large_m * 0.5 + 1.6
		if avenue:
			continue
		var maison := MAISON.instantiate()
		maison.largeur = large_m
		maison.profondeur = 5.0
		maison.hauteur_murs = 6.2 if i % 3 == 0 else 3.2
		maison.position = p
		maison.rotation.y = atan2(-p.x, -p.z)
		maison.peinte = true
		maison.couleur_murs = murs[i % murs.size()]
		maison.couleur_toit = Color.from_hsv(hasard.randf_range(0.0, 0.08), 0.6, 0.62)
		add_child(maison)
		decor.maisons.append([maison.transform.translated(Vector3.DOWN * QUAI), large_m, i % 3 == 0])
		occupes.append(Vector3(p.x, p.z, large_m * 0.55))
		toits.append(p + Vector3.UP * (maison.hauteur_murs + 1.4) - Vector3(cos(a), 0, sin(a)) * 2.6)
	# Guirlandes du phare aux maisons, lampions d'une maison à l'autre.
	var fetes := [Color(0.78, 0.2, 0.16), Color(0.93, 0.82, 0.55), Color(0.16, 0.42, 0.5), Color(0.86, 0.5, 0.16)]
	for i in toits.size():
		if i % 2 == 0:
			var u := Vector3(toits[i].x, 0, toits[i].z).normalized()
			Ouvrages.fanions(self, u * 3.0 + Vector3.UP * 15.5, toits[i], 2.6, fetes)
		if i > 0 and toits[i].distance_to(toits[i - 1]) < 17.0:
			Ouvrages.lampions(self, toits[i - 1] + Vector3.DOWN * 1.4, toits[i] + Vector3.DOWN * 1.4, 1.1, Color(1.0, 0.62, 0.28))
	# Marchandises en tas, hors du fond du port.
	occupes.append(Vector3(port.x * 28.0, port.y * 28.0, 11.0))
	for i in 18:
		var p := _place(19.0, 36.0, 1.5)
		if p == Vector3.INF or absf(p.y - QUAI) > 0.1:
			continue
		occupes.append(Vector3(p.x, p.z, 1.6))
		decor.tas.append(Vector2(p.x, p.z))
	add_child(decor)
	var mouettes: Node3D = load("res://scripts/mouettes.gd").new()
	mouettes.name = "Mouettes"
	mouettes.axe = Vector3(0, 0, 0)
	mouettes.en_vol = 9
	mouettes.posees = 9
	mouettes.perchees = 0
	mouettes.rive = Vector2(19, 37)
	mouettes.nids = [] as Array[Vector2]
	add_child(mouettes)
	_lumiere(Vector3(0, 9, 0), Color(1.0, 0.75, 0.45), 2.0, 34.0)
	var habitants := [
		["Capucine la changeuse", "femmes/Medieval", ["Bienvenue aux Mille Quais ! Ici, tout s'achète et tout se vend.", "Les pavillons du phare ? Un pour chaque port qui commerce avec nous."]],
		["Barnabé le docker", "hommes/Farmer", ["Pas d'armes sur les quais, l'ami. La règle est la même pour tout le monde.", "On dit qu'au-delà de la Mer de Cendre, il y a des forgerons qui vivent dans un volcan."]],
		["Nella la cartographe", "femmes/Soldier", ["Ouvre ta carte avec M : j'y ai noté toutes les îles connues.", "Le Cimetière des Coques, au sud-ouest… Les épaves y cachent de l'or, mais ceux qui y vont rentrent rarement."]],
	]
	for i in habitants.size():
		var a := TAU * i / 3.0 + 0.9
		var pnj := PNJ.instantiate()
		pnj.nom = habitants[i][0]
		pnj.tenue = habitants[i][1]
		pnj.lignes = PackedStringArray(habitants[i][2])
		pnj.position = Vector3(cos(a) * 9.0, QUAI, sin(a) * 9.0)
		pnj.rotation.y = hasard.randf() * TAU
		add_child(pnj)


## Le plancher (nœud « Plage ») : dalle de planches percée par le canal et le port, jupe de planches. Pieux et garde-corps
## n'existent ici que pour leurs collisions ; `decor` reçoit de quoi les dessiner.
func _plancher(decor: Node3D) -> void:
	var corps := StaticBody3D.new()
	corps.name = "Plage"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COTES := 160
	var bord := rayon - 1.0
	var rayons := [0.0, 6.0, CANAL.x, CANAL.y, 20.0, 23.0, PORT.z, 28.5, 30.5, 32.5, 34.5, 36.5, bord]
	var face := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		for p in [a, b, c, a, c, d]:
			st.set_normal(n)
			st.add_vertex(p)
	var mur := func(a: Vector2, b: Vector2, n: Vector2) -> void:
		# Une jupe de planches descend sous l'eau : on ne passe pas sous la cité.
		var h := Vector3(0, QUAI, 0)
		var f := Vector3(0, -3.0, 0)
		var p := Vector3(a.x, 0, a.y)
		var q := Vector3(b.x, 0, b.y)
		var n3 := Vector3(n.x, 0, n.y)
		if (q - p).cross(Vector3.DOWN).dot(n3) < 0.0:
			face.call(p + h, p + f, q + f, q + h, n3)
		else:
			face.call(p + h, q + h, q + f, p + f, n3)
	var port := Lieux._direction(id, PORT.x)
	var travers := port.rotated(PI / 2.0)
	var trou := PackedVector2Array([port * PORT.z - travers * PORT.y, port * PORT.z + travers * PORT.y,
		port * 60.0 + travers * PORT.y, port * 60.0 - travers * PORT.y])
	for i in rayons.size() - 1:
		if rayons[i] == CANAL.x:
			continue
		for k in COTES:
			var u := Vector2.from_angle(TAU * k / COTES)
			var v := Vector2.from_angle(TAU * (k + 1) / COTES)
			var quad := PackedVector2Array([u * rayons[i], u * rayons[i + 1], v * rayons[i + 1], v * rayons[i]])
			for reste in Geometry2D.clip_polygons(quad, trou):
				var index := Geometry2D.triangulate_polygon(reste)
				for t in range(0, index.size(), 3):
					var a: Vector2 = reste[index[t]]
					var b: Vector2 = reste[index[t + 1]]
					var c: Vector2 = reste[index[t + 2]]
					if (b - a).cross(c - a) < 0.0:
						var g := b
						b = c
						c = g
					for q in [a, b, c]:
						st.set_normal(Vector3.UP)
						st.add_vertex(Vector3(q.x, QUAI, q.y))
	for k in COTES:
		var u := Vector2.from_angle(TAU * k / COTES)
		var v := Vector2.from_angle(TAU * (k + 1) / COTES)
		mur.call(u * CANAL.x, v * CANAL.x, u)
		mur.call(u * CANAL.y, v * CANAL.y, -u)
		if _sur_le_quai(u * (bord - 0.1)) or _sur_le_quai(v * (bord - 0.1)):
			mur.call(u * bord, v * bord, u)
	var fin := sqrt(bord * bord - PORT.y * PORT.y)
	mur.call(port * PORT.z - travers * PORT.y, port * PORT.z + travers * PORT.y, port)
	mur.call(port * PORT.z - travers * PORT.y, port * fin - travers * PORT.y, travers)
	mur.call(port * PORT.z + travers * PORT.y, port * fin + travers * PORT.y, -travers)
	var vue := MeshInstance3D.new()
	vue.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/plancher_quai.gdshader")
	m.set_shader_parameter("bois", load(TEXTURES + "poutre_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + "poutre_normale.jpg"))
	m.set_shader_parameter("bruit", BRUIT)
	m.set_shader_parameter("port", port)
	m.set_shader_parameter("port_taille", Vector2(PORT.y, PORT.z))
	vue.material_override = m
	corps.add_child(vue)
	var forme := CollisionShape3D.new()
	var maille: ConcavePolygonShape3D = vue.mesh.create_trimesh_shape()
	maille.backface_collision = true
	forme.shape = maille
	corps.add_child(forme)
	add_child(corps)
	# Pieux, lisse de bordure et garde-corps.
	var pieces := []
	var poser := func(p: Vector2, haut: float) -> void:
		pieces.append([Vector3(p.x, -3.0, p.y), Vector3(p.x, haut, p.y), 0.42, 0.42])
	var suivre := func(points: Array, rampe: Callable) -> void:
		for k in points.size() - 1:
			var a: Vector2 = points[k]
			var b: Vector2 = points[k + 1]
			var garde: bool = rampe.call((a + b) * 0.5)
			decor.bords.append([a, b, garde])
			poser.call(a, QUAI + (1.15 if garde else 0.35))
			pieces.append([Vector3(a.x, QUAI + 0.06, a.y), Vector3(b.x, QUAI + 0.06, b.y), 0.36, 0.2])
			if garde:
				pieces.append([Vector3(a.x, QUAI + 1.0, a.y), Vector3(b.x, QUAI + 1.0, b.y), 0.16, 0.12])
				pieces.append([Vector3(a.x, QUAI + 0.55, a.y), Vector3(b.x, QUAI + 0.55, b.y), 0.1, 0.1])
	var cercle := func(r: float, n: int) -> Array:
		return range(n + 1).map(func(k): return Vector2.from_angle(TAU * k / n) * r)
	var ouvert := func(q: Vector2, pas: float, large: float) -> bool:
		for k in 8:
			var u := Lieux._direction(id, k * pas)
			if q.dot(u) > 0.0 and absf(q.cross(u)) < large:
				return true
		return false
	suivre.call(cercle.call(CANAL.x, 40), func(q): return not ouvert.call(q, 90.0, 2.4))
	suivre.call(cercle.call(CANAL.y, 48), func(q): return not ouvert.call(q, 45.0, 2.4))
	var tour: Array = cercle.call(bord, 96)
	for k in 96:
		if _sur_le_quai(tour[k] * 0.99) and _sur_le_quai(tour[k + 1] * 0.99):
			suivre.call([tour[k], tour[k + 1]], func(q): return k % 24 > 5 and not ouvert.call(q, 90.0, 5.0))
	Ouvrages.charpente(corps, pieces, Ouvrages.BOIS, true).hide()
	# Bord du bassin : pieux et bordure, sans garde-corps ni collision (on y accoste).
	for c in [[port * PORT.z - travers * PORT.y, port * PORT.z + travers * PORT.y], [port * PORT.z - travers * PORT.y, port * fin - travers * PORT.y], [port * PORT.z + travers * PORT.y, port * fin + travers * PORT.y]]:
		for k in 6:
			decor.bords.append([c[0].lerp(c[1], k / 6.0), c[0].lerp(c[1], (k + 1) / 6.0), false])


## Vieux arbres du marais : x, z, hauteur, espèce (scripts/arbre_marais.gd). outils/masque_marais.py les recopie. Le premier est l'Ancien.
const ARBRES_MARAIS := [[4.4, -12.2, 23.0, 0], [9.2, -4.4, 10.5, 1], [-24.7, -8.0, 9.5, 2], [-5.1, -24.6, 12.0, 3], [-4.7, 27.9, 12.0, 1], [18.3, 20.9, 10.5, 2],
	[-14.6, -9.0, 9.5, 3], [16.9, -25.4, 10.5, 1], [29.4, -3.7, 8.5, 2], [-11.4, -2.7, 8.5, 1], [8.5, -22.7, 9.5, 3], [-12.7, 22.6, 12.0, 3], [23.4, 15.0, 10.5, 1],
	[21.4, -18.1, 9.5, 2], [-30.0, 8.0, 8.5, 2], [-24.0, 24.0, 9.5, 1], [28.0, -12.0, 8.5, 1]]
## Bouts des passerelles du marais (x, z).
const PASSERELLES := [[Vector2(4.75, 17.35), Vector2(3.2, 2.3)], [Vector2(-13.9, -13.7), Vector2(3.2, 2.3)], [Vector2(-16.0, 9.35), Vector2(3.2, 2.3)]]


## Marais des Lanternes : eau noire, vieux arbres drapés de mousse, joncs, nénuphars, lucioles et passerelles.
func _marais() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/sous_bois.gdshader")
	for paire: Array in [["sable", "sable"], ["mousse", "rocher_moussu"], ["humus", "humus"], ["boue", "terre"], ["roche", "falaise"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("pierre", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("plan", load("res://assets/textures/marais_sol.png"))
	m.set_shader_parameter("bruit", BRUIT)
	_relief("herbe", {}, [], m)
	_eau(Vector3.ZERO, rayon * 0.74, Color(0.02, 0.045, 0.04), 0.14)
	var arbres := preload("res://scripts/arbre_marais.gd")
	var ancien := Vector3.ZERO
	for a: Array in ARBRES_MARAIS:
		var p := _pose(Vector3(a[0], 0, a[1]))
		occupes.append(Vector3(a[0], a[1], 4.5 if a[3] == 0 else 2.4))
		arbres.poser(self, p, a[2], a[3], 0.0 if a[3] == 0 else a[0] * 1.7)
		if a[3] == 0:
			ancien = p
	var nature: Node3D = load("res://scripts/decor_marais.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	add_child(nature)
	var zones := Lieux.zones(id)
	var ouvrages: Node3D = load("res://scripts/passerelles_marais.gd").new()
	ouvrages.name = "Passerelles"
	ouvrages.relief = sol
	ouvrages.ancien = ancien
	ouvrages.camp = _pose(Vector3(zones[1].x, 0, zones[1].y))
	for l: Array in PASSERELLES:
		ouvrages.passerelles.append([_pose(Vector3(l[0].x, 0, l[0].y)), _pose(Vector3(l[1].x, 0, l[1].y))])
	add_child(ouvrages)
	var hameau: Node3D = load("res://scripts/hameau_marais.gd").new()
	hameau.name = "Hameau"
	hameau.position = _pose(Vector3(zones[0].x, 0, zones[0].y))
	hameau.rotation.y = atan2(-zones[0].x, -zones[0].y)
	add_child(hameau)
	# Brume basse, et lucioles.
	_particules(Vector3(0, 1.4, 0), 34, Vector3(26, 0.4, 26), Color(0.62, 0.68, 0.6, 0.13), 8.0,
		Vector3(0.35, 0, 0.1), 14.0)
	_particules(Vector3(0, 2.4, 0), 90, Vector3(28, 1.6, 28), Color(0.85, 1.0, 0.35, 1.0), 0.07,
		Vector3(0.25, 0.15, 0.2), 6.0, 5.0)


## Braisebec : cendre noire, cône fendu de coulées, orgues de basalte, vapeur sur la mer.
func _volcan() -> void:
	roche_teinte = Color(0.36, 0.34, 0.34)
	roche_dessus = Color(0.13, 0.12, 0.12)
	roche_part = 0.6
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/volcan_sol.gdshader")
	for paire: Array in [["sable", "sable"], ["mousse", "rocher_moussu"], ["brule", "lande"], ["boue", "terre"], ["roche", "falaise"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("pierre", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("plan", load("res://assets/textures/braisebec_sol.png"))
	m.set_shader_parameter("bruit", BRUIT)
	_relief("sable", {}, [], m)
	m.set_shader_parameter("centre", sol.centre_volcan)
	var c := Vector3(sol.centre_volcan.x, 0, sol.centre_volcan.y)
	occupes.append(Vector3(c.x, c.z, 25.0))
	var lac := MeshInstance3D.new()
	var disque := CylinderMesh.new()
	disque.top_radius = 7.0
	disque.bottom_radius = 7.0
	disque.height = 0.1
	lac.mesh = disque
	var lave := ShaderMaterial.new()
	lave.shader = preload("res://scenes/world/lave.gdshader")
	lave.set_shader_parameter("bruit", BRUIT)
	lac.material_override = lave
	lac.position = c + Vector3.UP * 20.5
	add_child(lac)
	_lumiere(c + Vector3.UP * 26.0, Color(1.0, 0.42, 0.13), 7.0, 45.0)
	for a in [92.0, 165.0, 282.0]:
		for r in [17.0, 27.0]:
			var u := Lieux._direction(id, a)
			var p := _pose(c + Vector3(u.x, 0, u.y) * r, 3.0)
			_lumiere(p, Color(1.0, 0.38, 0.1), 2.6, 14.0)
	# Panache de fumée, braises, et vapeur là où la lave touche la mer.
	_particules(c + Vector3.UP * 29.0, 34, Vector3(3.5, 1, 3.5), Color(0.2, 0.18, 0.18, 0.6), 13.0, Vector3(1.4, 4.0, 0.6), 13.0)
	_particules(c + Vector3.UP * 22.0, 50, Vector3(5, 1, 5), Color(1.0, 0.55, 0.18, 1.0), 0.28, Vector3(0.4, 6.0, 0), 2.6, 5.0)
	_particules(Vector3(0, 5, 0), 70, Vector3(38, 5, 38), Color(1.0, 0.5, 0.16, 1.0), 0.09, Vector3(0.5, 0.8, 0.2), 6.0, 5.0)
	var mer := Lieux._direction(id, 282.0) * (rayon - 3.0)
	_particules(Vector3(mer.x, 1.5, mer.y), 46, Vector3(3.5, 0.6, 3.5), Color(0.92, 0.93, 0.95, 0.2), 5.0, Vector3(0.8, 2.2, 0.3), 6.0)
	# Orgues basaltiques : la falaise regarde vers la mer.
	var basalte := _roche(Color(0.5, 0.47, 0.47), Color(0.26, 0.24, 0.23), 0.45, 0.82)
	for d in [[318.0, 35.0, 7.0, 12.0], [330.0, 38.5, 4.0, 6.0], [302.0, 38.0, 4.0, 7.0], [82.0, 37.0, 4.5, 9.0], [160.0, 38.5, 4.0, 7.0], [240.0, 40.0, 4.5, 5.0]]:
		var p := sol.point(d[0], d[1])
		if not _libre(p, d[2] * 0.5):
			continue
		var t := Transform3D(Basis(Vector3.UP, atan2(p.x, p.z)), Vector3(p.x, 0.3, p.z))
		var o := preload("res://scripts/basalte.gd").orgues(d[2], d[3], basalte, int(d[0]), func(x: float, z: float) -> float:
			var q := t * Vector3(x, 0, z)
			return _hauteur(q.x, q.z) - 0.3)
		o.transform = t
		add_child(o)
		occupes.append(Vector3(p.x, p.z, d[2] * 1.15))
	var nature: Node3D = load("res://scripts/decor_braisebec.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	add_child(nature)
	var zones := Lieux.zones(id)
	var hameau: Node3D = load("res://scripts/hameau_braisebec.gd").new()
	hameau.name = "Hameau"
	hameau.position = _pose(Vector3(zones[0].x, 0, zones[0].y))
	hameau.rotation.y = atan2(-zones[0].x, -zones[0].y)
	add_child(hameau)
	# Cheminée de la forge, étincelles du foyer, fumerolles au pied du cône.
	_particules(hameau.transform * Vector3(1.4, 5.2, -5.2), 16, Vector3(0.15, 0.1, 0.15), Color(0.16, 0.15, 0.15, 0.3), 1.5, Vector3(0.5, 1.3, 0.2), 5.0)
	_particules(hameau.transform * Vector3(1.4, 1.1, -5.0), 14, Vector3(0.3, 0.05, 0.25), Color(1.0, 0.6, 0.2, 1.0), 0.02, Vector3(0.1, 1.1, 0), 1.1, 5.0)
	for a in [30.0, 128.0, 215.0]:
		var u := Lieux._direction(id, a) * 27.0
		_particules(_pose(c + Vector3(u.x, 0, u.y), 0.2), 9, Vector3(0.5, 0.1, 0.5), Color(0.85, 0.84, 0.78, 0.13), 2.6, Vector3(0.5, 1.2, 0.2), 5.0)
	_brulures(c)


## La lave brûle : les coulées et le lac du cratère.
func _brulures(centre: Vector3) -> void:
	var minuteur := Timer.new()
	minuteur.wait_time = 0.7
	minuteur.autostart = true
	add_child(minuteur)
	minuteur.timeout.connect(func():
		var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
		if joueur == null or joueur.global_position.distance_to(global_position) > rayon + 40.0:
			return
		var p := to_local(joueur.global_position)
		var au_lac := Vector2(p.x - centre.x, p.z - centre.z).length() < 6.0 and p.y < 21.5
		if au_lac or (sol.lave(p.x, p.z) > 0.45 and p.y < sol.altitude(p.x, p.z) + 0.5):
			joueur.subir_degats(8, joueur.global_position + Vector3.DOWN))


## Dent-de-Givre : la dent de roche et de glace, un lac gelé, des séracs, la banquise et des sapins enneigés.
const SERACS := [[236.0, 12.0, 6.0], [296.0, 15.0, 7.5], [336.0, 26.0, 4.5], [75.0, 14.5, 3.4], [205.0, 20.0, 4.0]]
## Cascades gelées : x, z du haut, direction de la pente (degrés), largeur.
const CASCADES := [[9.0, -5.5, 172.0, 3.4], [7.5, -19.0, 200.0, 2.2], [16.0, 16.5, 120.0, 2.0]]


func _glacier() -> void:
	roche_teinte = Color(0.55, 0.62, 0.72)
	roche_dessus = Color(0.86, 0.92, 1.0)
	roche_part = 1.0
	neige = 0.55
	var Glaces := load("res://scripts/glaces.gd")
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/glacier_sol.gdshader")
	for paire: Array in [["greve", "sable"], ["neige", "neige"], ["pas", "neige_pas"], ["maigre", "neige_maigre"], ["roche", "falaise"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("pierre", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("plan", load("res://assets/textures/givre_sol.png"))
	m.set_shader_parameter("bruit", BRUIT)
	_relief("sable", {}, [], m)
	# Lac gelé : on y marche.
	var lac := sol.point(92.0, 24.0)
	var plaque := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = 9.0
	cylindre.height = 0.3
	forme.shape = cylindre
	plaque.add_child(forme)
	var vue := MeshInstance3D.new()
	var disque := CylinderMesh.new()
	disque.top_radius = 9.0
	disque.bottom_radius = 9.0
	disque.height = 0.3
	vue.mesh = disque
	vue.material_override = Glaces.matiere(1.0)
	plaque.add_child(vue)
	plaque.position = Vector3(lac.x, 0.57, lac.z)
	add_child(plaque)
	occupes.append(Vector3(lac.x, lac.z, 8.6))
	var h := RandomNumberGenerator.new()
	h.seed = 90
	for d: Array in SERACS:
		var p := sol.point(d[0], d[1])
		if not _libre(p, 1.5):
			continue
		occupes.append(Vector3(p.x, p.z, d[2] * 0.45))
		_glacon(Glaces.serac(h, d[2], Glaces.matiere(0.0, 1.0, 0.6)), p, 0.0, 1.0)
	var pente := func(x: float, z: float) -> float: return sol.altitude(x, z)
	for d: Array in CASCADES:
		var gelee := MeshInstance3D.new()
		gelee.name = "Cascade"
		gelee.mesh = Glaces.cascade(h, pente, Vector2(d[0], d[1]), Vector2.from_angle(deg_to_rad(d[2])), d[3], Glaces.matiere(0.0, 0.8, 1.0))
		add_child(gelee, true)
	# Plaques échouées sur la grève ; les autres dérivent (banquise.gd).
	var arrivee := Lieux._direction(id, 0.0).angle()
	var blocs := []
	for i in 6:
		blocs.append(Glaces.bloc(h, h.randf_range(0.7, 1.6), h.randf_range(0.5, 1.1), 0.12, Glaces.matiere()))
	for i in 46:
		var a := TAU * i / 46.0 + h.randf_range(-0.06, 0.06)
		var p := Vector3(cos(a), 0, sin(a)) * (rayon - h.randf_range(-0.5, 4.0))
		if absf(angle_difference(a, arrivee)) < 0.3 or not _libre(p, -1.0):
			continue
		p.y = maxf(sol.altitude(p.x, p.z), -0.4) - 0.15
		if p.y < 1.6:
			_glacon(blocs[i % 6], p, 0.22, h.randf_range(0.6, 1.3))
	var banquise: Node3D = load("res://scripts/banquise.gd").new()
	banquise.name = "Banquise"
	banquise.rayon = rayon
	banquise.libres = [[arrivee, 0.32], [Vector2(6.0, -34.0).angle(), 0.2]]
	add_child(banquise)
	var nature: Node3D = load("res://scripts/decor_givre.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	add_child(nature)
	var camp := Lieux.zones(id)[0]
	var hameau: Node3D = load("res://scripts/hameau_givre.gd").new()
	hameau.name = "Hameau"
	hameau.position = _pose(Vector3(camp.x, 0, camp.y))
	hameau.rotation.y = atan2(-camp.x, -camp.y)
	add_child(hameau)
	_particules(Vector3(0, 25, 0), 420, Vector3(45, 3, 45), Color(1, 1, 1, 0.9), 0.05,
		Vector3(0.9, -2.0, 0.3), 12.0, 0.5)
	# Neige chassée au ras du sol, panache au sommet de la Dent.
	_particules(Vector3(-6, 1.3, 4), 16, Vector3(26, 0.3, 26), Color(0.85, 0.92, 1.0, 0.08), 7.0,
		Vector3(2.6, 0, 0.7), 7.0)
	_particules(_pose(Vector3(12.7, 0, -6.0), 0.5), 12, Vector3(1.5, 0.6, 1.5), Color(0.9, 0.95, 1.0, 0.16), 4.5,
		Vector3(3.2, 0.3, 0.9), 4.0)


## Un bloc de glace solide, tourné et penché au hasard.
func _glacon(maille: Mesh, p: Vector3, penche: float, taille: float) -> void:
	var corps: StaticBody3D = load("res://scripts/nature.gd").rocher(maille)
	corps.name = "Glace"
	corps.add_to_group("modele_solide")
	corps.transform = Transform3D(Basis.from_euler(Vector3(hasard.randfn(0, 1) * penche, hasard.randf() * TAU, hasard.randfn(0, 1) * penche)).scaled(Vector3.ONE * taille), p)
	add_child(corps, true)

## Coques échouées : type, x, z, cap (degrés), gîte, tangage, hauteur de la flottaison au-dessus du sol. Les reporter dans outils/masque_coques.py.
const EPAVES := [["galion", -8.5, -6.1, 118.6, 9.0, 2.0, 0.2], ["brick", 20.0, 25.8, -52.3, -15.0, 3.0, 0.25], ["squelette", 15.5, -28.0, 68.0, 11.0, -3.0, 0.35],
	["cotre", -25.0, 21.0, 40.0, 24.0, 4.0, 0.2], ["chaloupe", 29.5, -13.5, 20.0, 32.0, 0.0, 0.3]]


## Cimetière des Coques : des navires échoués à demi ensablés, le plus grand ouvert sur son trésor, des aiguilles de roche et des dunes.
func _epaves() -> void:
	roche_gris = 0.85
	roche_teinte = Color(0.42, 0.42, 0.42)
	roche_dessus = Color(0.45, 0.42, 0.37)
	roche_part = 0.5
	var geante := Lieux._direction(id, 265.0) * 10.0
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/coques_sol.gdshader")
	for paire: Array in [["sable", "sable"], ["herbe", "lande"], ["vase", "humus"], ["roche", "falaise"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("pierre", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("plan", load("res://assets/textures/coques_sol.png"))
	m.set_shader_parameter("bruit", load("res://scripts/atelier.gd")._nuages())
	_relief("sable", {}, [Vector3(geante.x, geante.y, 9.5)], m)
	# Oyats des dunes, là où le plan est vert.
	_tapis(Color(0.12, 0.12, 0.07), Color(0.46, 0.45, 0.31), 9.0, 1.45, Vector2(0.5, 14.0), 1.0, load("res://assets/textures/coques_sol.png"), 92.0)
	var Epave := load("res://scripts/epave.gd")
	for d: Array in EPAVES:
		var corps: StaticBody3D = Epave.echouer(d[0])
		var tour := Basis(Vector3.UP, deg_to_rad(d[3]))
		corps.transform = Transform3D(tour * Basis(Vector3.RIGHT, deg_to_rad(d[5])) * Basis(Vector3.BACK, deg_to_rad(d[4])), Vector3(d[1], maxf(_hauteur(d[1], d[2]), 0.1) + d[6], d[2]))
		add_child(corps, true)
		var infos: Dictionary = Epave.TYPES_EPAVES[d[0]]
		for k in 5:
			var q: Vector3 = corps.position + tour.z * infos["L"] * 0.22 * (k - 2.0)
			occupes.append(Vector3(q.x, q.z, infos["B"] + 0.3))
	var coffre := COFFRE.instantiate()
	coffre.recompense_or = 600
	coffre.drapeau = "coffre_coques"
	coffre.position = _pose(Vector3(geante.x, 0, geante.y), 0.05)
	add_child(coffre)
	_lumiere(coffre.position + Vector3.UP * 2.0, Color(0.5, 0.9, 0.8), 1.4, 9.0)
	var nature: Node3D = load("res://scripts/decor_coques.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	add_child(nature)
	var camp := Lieux.zones(id)[0]
	var hameau: Node3D = load("res://scripts/hameau_coques.gd").new()
	hameau.name = "Hameau"
	hameau.position = _pose(Vector3(camp.x, 0, camp.y))
	hameau.rotation.y = atan2(-camp.x, -camp.y)
	add_child(hameau)
	_particules(Vector3(0, 1.6, 0), 26, Vector3(30, 0.6, 30), Color(0.72, 0.77, 0.82, 0.12), 9.0,
		Vector3(0.5, 0, 0.1), 13.0)


# --- Désert (Île Sablier) --------------------------------------------------------

## Arches et cheminées de grès : genre, x, z, tour, taille…, graine (voir scripts/gres.gd). Recopiées dans outils/masque_sablier.py.
const GRES := [["arche", -34.0, 23.0, 35.0, 15.0, 10.5, 2.1, 3], ["arche", 15.0, -58.0, -20.0, 11.0, 7.5, 1.5, 8], ["cheminee", -41.0, 13.0, 0.0, 9.5, 1.5, 0.0, 4], ["cheminee", -45.0, 18.0, 90.0, 7.0, 1.2, 0.0, 6],
	["cheminee", -37.5, 7.5, 40.0, 5.6, 1.0, 0.0, 9], ["cheminee", 50.0, -8.0, 10.0, 8.0, 1.3, 0.0, 12], ["cheminee", 54.0, 12.0, 70.0, 7.5, 1.25, 0.0, 15], ["cheminee", 50.5, 17.0, 20.0, 5.0, 0.95, 0.0, 17],
	["cheminee", 6.0, 58.0, 0.0, 8.5, 1.35, 0.0, 21]]


func _desert() -> void:
	roche_gris = 0.4
	roche_teinte = Color(0.9, 0.6, 0.4)
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/sablier_sol.gdshader")
	for paire: Array in [["sable", "sable"], ["herbe", "lande"], ["reg", "neige_maigre"], ["roche", "roche"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("plan", load("res://assets/textures/sablier_sol.png"))
	m.set_shader_parameter("bruit", load("res://scripts/atelier.gd")._nuages())
	occupes.append(Vector3(0, 0, 18.5))
	var Gres := load("res://scripts/gres.gd")
	for g: Array in GRES:
		occupes.append(Vector3(g[1], g[2], 1.0))
	_relief("sable", {}, [], m)
	for i in GRES.size():
		occupes.pop_back()
	for g: Array in GRES:
		var pierre: StaticBody3D = Gres.arche(g[4], g[5], g[6], g[7]) if g[0] == "arche" else Gres.cheminee(g[4], g[5], g[7])
		var tour := Basis(Vector3.UP, deg_to_rad(g[3]))
		pierre.transform = Transform3D(tour, Vector3(g[1], _hauteur(g[1], g[2]) - 0.9, g[2]))
		add_child(pierre, true)
		if g[0] == "arche":
			for s in [-0.5, 0.5]:
				var q: Vector3 = pierre.position + tour.x * float(g[4]) * s
				occupes.append(Vector3(q.x, q.z, float(g[6]) * 1.6))
		else:
			occupes.append(Vector3(g[1], g[2], float(g[5]) * 1.6))
	var mare := sol.point(240.9, 40.0)
	occupes.append(Vector3(mare.x, mare.z, 8.5))
	_eau(mare, 10.0, Color(0.02, 0.07, 0.065), 0.04, Color(0.0, 0.05, 0.045))
	_tapis(Color(0.1, 0.13, 0.04), Color(0.5, 0.5, 0.2), 9.0, 1.2, Vector2(0.6, 9.0), 1.0, load("res://assets/textures/sablier_sol.png"), 160.0)
	var vers := atan2(-global_position.x, -global_position.z)
	var machine: Node3D = load("res://scripts/grand_sablier.gd").new()
	machine.name = "GrandSablier"
	machine.position = _pose(Vector3.ZERO)
	machine.rotation.y = vers
	add_child(machine)
	var coffre := COFFRE.instantiate()
	coffre.recompense_or = 700
	coffre.drapeau = "coffre_sablier"
	coffre.position = _pose(sol.point(46.9, 48.0), 0.05)
	add_child(coffre)
	var nature: Node3D = load("res://scripts/decor_sablier.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	nature.etang = mare
	add_child(nature)
	var camp := Lieux.zones(id)[0]
	var hameau: Node3D = load("res://scripts/hameau_sablier.gd").new()
	hameau.name = "Hameau"
	hameau.position = _pose(Vector3(camp.x, 0, camp.y))
	hameau.rotation.y = atan2(-camp.x, -camp.y)
	add_child(hameau)


# --- Haut-Perchoir : pitons, ponts de corde et souffles --------------------------

## Caillou-du-Phare : un rocher, un phare à escalier extérieur, la maison de la gardienne.
func _phare() -> void:
	roche_gris = 0.7
	roche_teinte = Color(0.62, 0.64, 0.64)
	var plan := load("res://assets/textures/caillou_sol.png")
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/sous_bois.gdshader")
	for paire: Array in [["sable", "falaise"], ["mousse", "lande"], ["humus", "rocher_moussu"], ["boue", "dalles"], ["roche", "falaise"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("pierre", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("plan", plan)
	m.set_shader_parameter("cote_plan", 44.0)
	m.set_shader_parameter("gris", 0.85)
	m.set_shader_parameter("bruit", load("res://scripts/atelier.gd")._nuages())
	_relief("sable", {}, [], m)
	var ou: Vector3 = sol.point(180.0, 3.0)
	occupes.append(Vector3(ou.x, ou.z, 4.6))
	_tapis(Color(0.1, 0.13, 0.06), Color(0.42, 0.46, 0.24), 9.0, 0.9, Vector2(0.9, 9.0), 1.0, plan, 44.0)
	var phare: Node3D = load("res://scripts/phare_caillou.gd").new()
	phare.name = "Phare"
	phare.position = ou
	phare.rotation.y = -Vector2(-ou.x, -ou.z).angle()
	add_child(phare)
	var place := Lieux.zones(id)[0]
	var maison: Node3D = load("res://scripts/maison_caillou.gd").new()
	maison.name = "Hameau"
	maison.position = Vector3(place.x, _hauteur(place.x, place.y), place.y)
	maison.rotation.y = atan2(-place.x, -place.y) + 0.9
	add_child(maison)
	var nature: Node3D = load("res://scripts/decor_caillou.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	add_child(nature)


func _pitons() -> void:
	roche_gris = 0.5
	roche_teinte = Color(0.9, 0.86, 0.78)
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/sous_bois.gdshader")
	for paire: Array in [["sable", "sable"], ["mousse", "lande"], ["humus", "rocher_moussu"], ["boue", "terre"], ["roche", "falaise"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("pierre", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("plan", load("res://assets/textures/perchoir_sol.png"))
	m.set_shader_parameter("cote_plan", 125.0)
	m.set_shader_parameter("bruit", load("res://scripts/atelier.gd")._nuages())
	var Pitons := load("res://scripts/pitons.gd")
	for p: Array in Pitons.PITONS:
		occupes.append(Vector3(p[0], p[1], float(p[2]) * 1.35))
	for s: Array in Pitons.SOUFFLES:
		occupes.append(Vector3(s[0], s[1], 2.6))
	_relief("sable", {}, [], m)
	for k in Pitons.PITONS.size():
		add_child(Pitons.dresser(k), true)
	var ponts: Node3D = load("res://scripts/ponts_perchoir.gd").new()
	ponts.name = "Ponts"
	add_child(ponts)
	for s: Array in Pitons.SOUFFLES:
		var souffle: Node3D = load("res://scripts/souffle.gd").new()
		souffle.position = Vector3(s[0], _hauteur(s[0], s[1]), s[1])
		souffle.haut = global_position.y + float(s[2])
		add_child(souffle, true)
	_tapis(Color(0.09, 0.13, 0.045), Color(0.44, 0.48, 0.2), 8.0, 1.1, Vector2(0.6, 9.0), 1.0, load("res://assets/textures/perchoir_sol.png"), 125.0)
	_particules(Vector3(0, 2.5, 0), 34, Vector3(46, 2.0, 46), Color(0.86, 0.9, 0.92, 0.075), 13.0, Vector3(0.35, 0.0, 0.1), 16.0, 0.0)
	var harpe: Node3D = load("res://scripts/harpe_vents.gd").new()
	harpe.name = "Harpe"
	var h: Array = Pitons.PITONS[4]
	harpe.position = Vector3(h[0] - 1.0, Pitons.sommet(4, h[0] - 1.0, h[1] - 1.0) - 0.05, h[1] - 1.0)
	harpe.rotation.y = atan2(-h[0], -h[1])
	add_child(harpe)
	var seul: Array = Pitons.PITONS[6]
	var coffre := COFFRE.instantiate()
	coffre.recompense_or = 600
	coffre.drapeau = "coffre_perchoir"
	coffre.position = Vector3(seul[0], Pitons.sommet(6, seul[0], seul[1]) + 0.05, seul[1])
	add_child(coffre)
	var nature: Node3D = load("res://scripts/decor_perchoir.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	add_child(nature)
	var place := Lieux.zones(id)[0]
	var hameau: Node3D = load("res://scripts/hameau_perchoir.gd").new()
	hameau.name = "Hameau"
	hameau.position = Vector3(place.x, 17.0, place.y)
	hameau.rotation.y = atan2(-place.x, -place.y)
	add_child(hameau)


# --- La Vieille Dormeuse : une tortue assez vieille pour qu'on y habite --------------

func _tortue() -> void:
	roche_teinte = Color(0.95, 0.88, 0.8)
	var Carapace := load("res://scripts/carapace.gd")
	var plan: Texture2D = load("res://assets/textures/dormeuse_sol.png")
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/carapace.gdshader")
	for paire: Array in [["sable", "sable"], ["mousse", "lande"], ["boue", "terre"], ["roche", "falaise"]]:
		m.set_shader_parameter(paire[0], load(TEXTURES + paire[1] + "_couleur.jpg"))
		m.set_shader_parameter(paire[0] + "_relief", load(TEXTURES + paire[1] + "_normale.jpg"))
	m.set_shader_parameter("plan", plan)
	m.set_shader_parameter("ecailles", load("res://assets/textures/dormeuse_ecailles.png"))
	m.set_shader_parameter("bruit", load("res://scripts/atelier.gd")._nuages())
	var repere: Transform3D = Carapace.repere()
	# Le corps garde sa place : ni bandit, ni filon, ni arbre dans les nageoires.
	for c: Array in [[34.0, 0.0, 6.0], [43.0, 0.0, 5.0], [53.0, 0.0, 7.5], [61.0, 0.0, 4.0], [29.0, 27.0, 5.5], [33.0, 38.0, 5.5], [29.0, 49.0, 5.0], [19.0, 55.0, 4.0],
			[29.0, -27.0, 5.5], [33.0, -38.0, 5.5], [29.0, -49.0, 5.0], [19.0, -55.0, 4.0], [-32.0, 22.0, 5.0], [-40.0, 31.0, 5.0], [-32.0, -22.0, 5.0], [-40.0, -31.0, 5.0], [-39.0, 1.0, 3.5], [-47.0, 4.0, 3.0]]:
		var q: Vector2 = Carapace.ici(Vector2(c[0], c[1]))
		occupes.append(Vector3(q.x, q.y, c[2]))
	_relief("sable", {}, [], m)
	_tapis(Color(0.07, 0.12, 0.035), Color(0.36, 0.46, 0.15), 10.0, 1.1, Vector2(0.6, 13.5), 1.0, plan, 136.0)
	_particules(Vector3(0, 3.0, 0), 26, Vector3(56, 2.5, 56), Color(0.96, 0.84, 0.8, 0.06), 14.0, Vector3(0.2, 0.0, 0.1), 18.0, 0.0)
	var corps: Node3D = load("res://scripts/dormeuse.gd").new()
	corps.name = "Tortue"
	corps.transform = repere
	add_child(corps)
	# Le coffre du dessous : sous la queue, là où personne n'ose regarder.
	var coffre := COFFRE.instantiate()
	coffre.recompense_or = 620
	coffre.drapeau = "coffre_dormeuse"
	var k: Vector2 = Carapace.ici(Vector2(-41.0, 7.5))
	coffre.position = Vector3(k.x, _hauteur(k.x, k.y), k.y)
	coffre.rotation.y = atan2(k.x, k.y)
	add_child(coffre)
	var nature: Node3D = load("res://scripts/decor_dormeuse.gd").new()
	nature.name = "Nature"
	nature.occupes = occupes.duplicate()
	add_child(nature)
	var hameau: Node3D = load("res://scripts/hameau_dormeuse.gd").new()
	hameau.name = "Hameau"
	hameau.transform = Transform3D(repere.basis, Vector3.UP * Carapace.HAUT)
	add_child(hameau)
	var plaie: Node3D = load("res://scripts/plaie_dormeuse.gd").new()
	plaie.name = "Plaie"
	plaie.transform = repere
	add_child(plaie)


# --- Ressources et ennemis -------------------------------------------------------

func _recolte() -> void:
	var r := Node3D.new()
	r.name = "Recolte"
	r.set_script(Recolte)
	r.materiaux = PackedStringArray(fiche["materiaux"])
	r.nombre = fiche.get("nombre", 14)
	r.filons = PackedStringArray(fiche.get("filons", []))
	r.nombre_filons = fiche.get("nombre_filons", 0)
	r.bois_flottes = fiche.get("bois", 0)
	r.libre = _libre
	r.rayon_min = 4.0
	r.rayon_max = rayon - 5.0
	if id in ["escale", "perchoir"]:
		r.hauteur_max = 2.5 if id == "escale" else 6.0
	r.graine = hasard.randi()
	add_child(r)


## Faux si ce point est dans un lieu habité ou près d'une stèle.
func _libre(p: Vector3, marge := 0.0) -> bool:
	# À Mycélia, les géants gardent leurs places : le plan du sol peint sous leurs pieds les connaît (outils/masque_mycelia.py).
	return (Lieux.zones(id, id != "mycelia") + occupes).all(func(z): return Vector2(p.x - z.x, p.z - z.y).length() > z.z + marge)


func _bandits() -> void:
	var n: int = fiche["niveau"]
	for i in fiche.get("bandits", 0):
		var a: float = TAU * i / maxf(1.0, fiche["bandits"]) + 0.5
		for essai in 24:
			var q := Vector3(cos(a), 0, sin(a)) * rayon * 0.7
			if _libre(q) and (sol == null or sol.accessible(q.x, q.z)):
				break
			a += 0.25
		var b := _un_bandit(i, n)
		b.position = _pose(Vector3(cos(a), 0, sin(a)) * rayon * 0.7, 0.6)
		add_child(b)
		Rodeurs.surveiller(self, b, _un_bandit.bind(i, n))
	_chef(n)


func _un_bandit(i: int, n: int) -> Node3D:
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
		b.peuple = "noye"
	return b


## Le chef de l'île (scenes/ennemis/chef.gd), sauf s'il est déjà vaincu.
func _chef(n: int) -> void:
	await get_tree().process_frame  # la sauvegarde est rechargée après la construction des îles
	await get_tree().process_frame
	if fiche.has("cachee") or not Chef.CHEFS.has(id) or GameState.drapeaux.get("chef_" + id, false):
		return
	var c := BANDIT.instantiate()
	c.set_script(Chef)
	c.id = id
	c.vie_max = 160 + 90 * n
	c.degats = 8 + 3 * n
	c.butin = 60 * n
	c.vitesse = 4.6
	c.position = _pose(_place_du_chef(), 0.6)
	add_child(c)


## Il attend du côté de l'île tourné vers le centre du monde (là où l'on accoste d'habitude) ;
## au volcan, au pied de la pente, pas dessus.
func _place_du_chef() -> Vector3:
	var vers := -global_position.normalized() * rayon * (0.78 if fiche["theme"] == "volcan" else 0.45)
	return Vector3(vers.x, 0.0, vers.z)
