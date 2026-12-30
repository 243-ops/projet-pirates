extends Node3D
## Le monde répond au pouvoir : une idée logique doit marcher. La glace fait un radeau sur l'eau, la lave y durcit,
## la foudre court dans l'eau, le vent porte, la roche soulève, la ronce s'accroche en hauteur, la lumière reste allumée,
## l'écho montre ce qui est caché… `sur_l_eau()` et `sur_le_sol()` sont appelées par projectile.gd.
## Chaque trace dure quelques secondes ; il n'y en a jamais plus de quelques-unes à la fois (`GENRES`).

const Effets = preload("res://scripts/effets.gd")
const Mer = preload("res://scripts/mer.gd")

## genre : [durée, nombre au plus, écart minimal entre deux]
const GENRES := {
	"radeau": [16.0, 10, 1.1], "pilier": [14.0, 4, 2.2], "souffle": [7.0, 2, 3.0], "flammes": [6.0, 5, 1.6],
	"lueur": [30.0, 5, 2.5], "nuage": [7.0, 3, 3.0], "bond": [20.0, 3, 2.5], "flaque": [12.0, 4, 2.0],
}
const SOL := {"feu": "flammes", "lave": "flammes", "vent": "souffle", "gravite": "souffle", "roche": "pilier", "metal": "pilier",
	"cristal": "pilier", "corail": "pilier", "sable": "pilier", "glace": "pilier", "lumiere": "lueur", "astre": "lueur",
	"ombre": "nuage", "brume": "nuage", "venin": "nuage", "spore": "bond", "eau": "flaque"}
## Ce que le pirate se dit la première fois.
const REMARQUES := {
	"radeau": "L'eau a durci… Je peux marcher dessus !",
	"pilier": "Le sol se soulève ! Si je tire à mes pieds…",
	"souffle": "Le vent monte. Il pourrait me porter là-haut.",
	"flammes": "Ça brûle ! Et ça éclaire.",
	"lueur": "La lumière reste accrochée. Pratique, dans une grotte.",
	"nuage": "Là-dedans, personne ne me verra.",
	"bond": "Un champignon… et il rebondit !",
	"flaque": "Une flaque. La foudre adorerait ça.",
	"liane": "Les ronces s'accrochent… et elles me tirent !",
	"courant": "La foudre court dans l'eau : tous ceux qui s'y baignent la sentent.",
	"echo": "L'écho revient : il y a quelque chose, là.",
}

var genre := ""
var element := ""
var couleur := Color.WHITE
var taille := 1.0
var degats := 5
var temps := 0.0
var _coup := 0.3
var _corps: AnimatableBody3D
var _base := Vector3.ZERO
var _vue: Node3D


# --- Les deux portes d'entrée ---------------------------------------------------------------

## Le tir entre dans l'eau. Vrai s'il s'y arrête.
static func sur_l_eau(joueur: Node3D, p: Resource, lieu: Vector3, force: int) -> bool:
	match String(p.element):
		"glace", "lave":
			if _creer(joueur, p, "radeau", lieu, force):
				Effets.bouffee(joueur.get_parent(), lieu + Vector3.UP * 0.2, Color(0.95, 0.98, 1.0, 0.7), 14, 0.6, 1.2, 1.6, Vector3.UP * 0.8)
			return true
		"foudre":
			_courant(joueur, lieu, force, 9.0, p.couleur)
			return true
	Effets.gerbe_eau(joueur.get_parent(), lieu)
	return false


## Le tir touche le sol, un mur, un rocher. `normale` = vers où regarde la surface.
static func sur_le_sol(joueur: Node3D, p: Resource, lieu: Vector3, normale: Vector3, force: int) -> void:
	var e := String(p.element)
	match e:
		"ronce":
			# Un tir sur une paroi, en hauteur : la liane hisse le pirate.
			if normale.y < 0.6 and lieu.y > joueur.global_position.y + 2.2 and lieu.distance_to(joueur.global_position) < 26.0 \
					and not joueur.en_bateau and not joueur.mort:
				_remarquer("liane")
				joueur.tracter(lieu + normale * 0.7, p.couleur)
			return
		"foudre":
			for f in joueur.get_tree().get_nodes_in_group("monde_flaque"):
				if f.global_position.distance_to(lieu) < 3.5:
					_courant(joueur, f.global_position, force, 5.0, p.couleur)
			return
		"echo":
			_reveler(joueur, lieu, p.couleur)
			return
	# L'eau et la glace éteignent ; le feu fait fondre.
	if e in ["eau", "glace", "brume"]:
		_effacer(joueur, "flammes", lieu, 3.0)
	if e in ["feu", "lave"]:
		for r in joueur.get_tree().get_nodes_in_group("monde_radeau") + joueur.get_tree().get_nodes_in_group("monde_pilier"):
			if r.element == "glace" and r.global_position.distance_to(lieu) < 3.0:
				r.finir()
	if normale.y > 0.6 and SOL.has(e):
		_creer(joueur, p, SOL[e], lieu, force)


static func _creer(joueur: Node3D, p: Resource, quoi: String, lieu: Vector3, force: int) -> bool:
	var g: Array = GENRES[quoi]
	var deja := joueur.get_tree().get_nodes_in_group("monde_" + quoi)
	for d: Node3D in deja:
		if Vector2(d.global_position.x - lieu.x, d.global_position.z - lieu.z).length() < g[2]:
			return false
	if deja.size() >= g[1]:
		deja[0].finir()
	var n := new()
	n.genre = quoi
	n.element = p.element
	n.couleur = p.couleur
	n.taille = clampf(p.taille, 0.5, 2.0)
	n.degats = maxi(1, int(force * 0.2))
	n.position = lieu
	n.add_to_group("monde_" + quoi)
	joueur.get_tree().current_scene.add_child(n)
	_remarquer(quoi)
	return true


static func _remarquer(quoi: String) -> void:
	if not GameState.drapeaux.get("monde_" + quoi, false):
		GameState.drapeaux["monde_" + quoi] = true
		GameState.afficher_message("« %s »" % REMARQUES[quoi])


static func _effacer(joueur: Node3D, quoi: String, lieu: Vector3, rayon: float) -> void:
	for n in joueur.get_tree().get_nodes_in_group("monde_" + quoi):
		if n.global_position.distance_to(lieu) < rayon:
			Effets.bouffee(joueur.get_parent(), n.global_position, Color(0.9, 0.95, 1.0, 0.6), 10, 0.7, 1.2, 1.4, Vector3.UP)
			n.finir()


static func _courant(joueur: Node3D, lieu: Vector3, force: int, rayon: float, teinte: Color) -> void:
	Effets.onde(joueur.get_parent(), lieu + Vector3.UP * 0.1, teinte, rayon, 0.5)
	for e in joueur.get_tree().get_nodes_in_group("ennemi"):
		if not e is Node3D or not e.has_method("subir_degats"):
			continue
		var p: Vector3 = e.global_position
		var dans_l_eau: bool = absf(p.y - lieu.y) < 1.5 and Vector2(p.x - lieu.x, p.z - lieu.z).length() < rayon
		if dans_l_eau:
			_remarquer("courant")
			e.subir_degats(maxi(1, force / 2), lieu)
			Effets.eclat(joueur.get_parent(), p + Vector3.UP * 0.6, teinte, 10)


## L'écho fait briller quelques secondes ce que l'on peut ramasser ou ouvrir alentour, même derrière un mur.
static func _reveler(joueur: Node3D, lieu: Vector3, teinte: Color) -> void:
	Effets.onde(joueur.get_parent(), lieu + Vector3.UP * 0.2, teinte, 28.0, 1.2)
	var vus := 0
	for n in joueur.get_tree().get_nodes_in_group("interactif"):
		if vus >= 14 or not n is Node3D or n is CharacterBody3D or n.global_position.distance_to(lieu) > 28.0:
			continue
		vus += 1
		var m := Sprite3D.new()
		m.texture = Effets.rond_doux()
		m.pixel_size = 0.9 / maxf(m.texture.get_width(), 1.0)
		m.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		m.no_depth_test = true
		m.shaded = false
		m.modulate = Color(teinte, 0.85)
		joueur.get_parent().add_child(m)
		m.global_position = n.global_position + Vector3.UP * 0.5
		var t := m.create_tween()
		t.tween_interval(5.0)
		t.tween_property(m, "modulate:a", 0.0, 1.0)
		t.tween_callback(m.queue_free)
	if vus > 0:
		_remarquer("echo")


# --- La trace elle-même ---------------------------------------------------------------------

func _ready() -> void:
	_base = position
	match genre:
		"radeau":
			_solide(1.3 + 0.7 * taille, 0.5)
		"pilier":
			_solide(0.95 + 0.35 * taille, 1.4 + 1.1 * taille)
		"souffle":
			_vue = preload("res://scripts/souffle.gd").new()
			_vue.haut = position.y + (4.5 if element == "gravite" else 5.0 + 3.0 * taille)
			add_child(_vue)
		"flammes":
			_flammes()
		"lueur":
			_lueur()
		"nuage":
			_nuage()
		"bond":
			_vue = preload("res://scripts/champignon.gd").creer(0.7, 0.8 + 0.2 * taille, "dome", "pourpre", randi())
			add_child(_vue)
			_vue.scale = Vector3.ONE * 0.05
			create_tween().tween_property(_vue, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"flaque":
			_flaque()


## Un bloc sur lequel on marche : il monte de l'eau ou du sol en emportant qui se tient dessus.
func _solide(rayon: float, haut: float) -> void:
	var h := RandomNumberGenerator.new()
	h.randomize()
	_corps = AnimatableBody3D.new()
	_corps.sync_to_physics = false
	_corps.set_meta("haut", haut)
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = rayon * 0.92
	cylindre.height = haut
	forme.shape = cylindre
	forme.position.y = haut * 0.5
	_corps.add_child(forme)
	var m := MeshInstance3D.new()
	var Glaces := load("res://scripts/glaces.gd")
	m.mesh = Glaces.bloc(h, rayon, haut, 0.04, _matiere_du_bloc(Glaces))
	_corps.add_child(m)
	_corps.position.y = -haut
	add_child(_corps)
	Sons.jouer("pierre_brisee", global_position, -10.0)


func _matiere_du_bloc(Glaces: GDScript) -> Material:
	match element:
		"glace":
			return Glaces.matiere(0.0, 0.4)
		"roche":
			return load("res://assets/materiaux/roche.tres")
		"sable":
			return load("res://assets/materiaux/sable.tres")
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.08, 0.08) if element == "lave" else couleur.darkened(0.25)
	m.roughness = {"metal": 0.35, "cristal": 0.12}.get(element, 0.85)
	m.metallic = 0.9 if element == "metal" else 0.0
	if element in ["lave", "cristal"]:
		m.emission_enabled = true
		m.emission = couleur
		m.emission_energy_multiplier = 0.18
	if element == "cristal":
		# Une masse translucide et sombre, aux arêtes brillantes.
		m.albedo_color = Color(couleur.darkened(0.45), 0.82)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic_specular = 0.9
		m.rim_enabled = true
		m.rim = 0.8
		m.emission_energy_multiplier = 0.08
	return m


func _flammes() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/feu.gdshader")
	m.set_shader_parameter("bruit", preload("res://scripts/atelier.gd")._nuages())
	_vue = Node3D.new()
	add_child(_vue)
	for i in 5:
		var q := MeshInstance3D.new()
		var plan := QuadMesh.new()
		plan.size = Vector2(0.75, 0.95 - 0.09 * i) * (0.7 + 0.4 * taille)
		q.mesh = plan
		q.material_override = m
		q.position = Vector3(cos(i * 2.4) * 0.16 * i, plan.size.y * 0.48, sin(i * 2.4) * 0.16 * i)
		q.rotation.y = PI * i / 5.0
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vue.add_child(q)
	_allumer(Color(1.0, 0.5, 0.2), 1.6, 8.0, 0.8)


func _lueur() -> void:
	var s := Sprite3D.new()
	s.texture = Effets.rond_doux()
	s.pixel_size = (0.45 + 0.2 * taille) / maxf(s.texture.get_width(), 1.0)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.modulate = couleur.lightened(0.4)
	s.position.y = 1.3
	add_child(s)
	_vue = s
	_allumer(couleur.lerp(Color(1.0, 0.92, 0.75), 0.4), 2.0, 9.0 + 4.0 * taille, 1.3)


func _allumer(teinte: Color, energie: float, portee: float, haut: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = teinte
	l.light_energy = energie
	l.omni_range = portee
	l.position.y = haut
	add_child(l)


func _nuage() -> void:
	var g := CPUParticles3D.new()
	g.amount = 34
	g.lifetime = 2.4
	g.preprocess = 0.6
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.6
	q.material = Effets.matiere_particule(false)
	g.mesh = q
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	g.emission_sphere_radius = 1.6 + 0.7 * taille
	g.position.y = 1.0
	g.gravity = Vector3.UP * 0.1
	g.initial_velocity_max = 0.4
	var teinte := {"ombre": Color(0.05, 0.04, 0.09), "venin": Color(0.32, 0.42, 0.12)}.get(element, Color(0.85, 0.88, 0.92)) as Color
	var fondu := Gradient.new()
	fondu.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fondu.colors = PackedColorArray([Color(teinte, 0.0), Color(teinte, 0.5), Color(teinte, 0.5), Color(teinte, 0.0)])
	g.color_ramp = fondu
	add_child(g)
	_vue = g


func _flaque() -> void:
	var q := MeshInstance3D.new()
	var plan := PlaneMesh.new()
	plan.size = Vector2.ONE * (2.4 + 1.2 * taille)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/powers/nappe.gdshader")
	m.set_shader_parameter("couleur", couleur.darkened(0.3))
	m.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	m.set_shader_parameter("force", 0.45)
	plan.material = m
	q.mesh = plan
	q.position.y = 0.06
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)


func finir() -> void:
	if genre != "":
		remove_from_group("monde_" + genre)
	if _corps or genre == "flammes":
		Effets.bouffee(get_parent(), global_position + Vector3.UP * 0.4, Color(0.85, 0.88, 0.9, 0.6), 8, 0.5, 0.8, 1.2, Vector3.ZERO)
	queue_free()


func _physics_process(delta: float) -> void:
	temps += delta
	var duree: float = GENRES[genre][0]
	if temps >= duree:
		finir()
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	match genre:
		"radeau":
			global_position.y = Mer.hauteur(global_position.x, global_position.z)
			# Il remonte à fleur d'eau, puis s'enfonce à la fin.
			_corps.position.y = lerpf(-0.8, -0.3, smoothstep(0.0, 0.4, temps)) - 0.9 * smoothstep(duree - 1.5, duree, temps)
		"pilier":
			var haut: float = _corps.get_meta("haut")
			_corps.position.y = -haut * (1.0 - smoothstep(0.0, 0.55, temps) * (1.0 - smoothstep(duree - 1.2, duree, temps)))
		"nuage":
			_vue.emitting = temps < duree - 2.0
			if joueur and joueur.global_position.distance_to(global_position) < 2.2 + 0.7 * taille:
				joueur.brume = 0.25
			if element == "venin":
				_blesser(delta, 2.2, ["poison"])
		"flammes":
			_vue.scale = Vector3.ONE * minf(temps * 4.0, 1.0) * clampf((duree - temps) * 1.2, 0.05, 1.0)
			_blesser(delta, 1.3, ["brulure"])
		"bond":
			if joueur and joueur.velocity.y < 1.0 and joueur.global_position.distance_to(global_position + Vector3.UP * 0.7) < 1.1:
				joueur.velocity.y = 12.0 + 2.0 * taille
				_vue.scale = Vector3(1.25, 0.55, 1.25)
				create_tween().tween_property(_vue, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				Sons.jouer("goutte", global_position)


func _blesser(delta: float, rayon: float, effets: Array) -> void:
	_coup -= delta
	if _coup > 0.0:
		return
	_coup = 0.7
	for e in get_tree().get_nodes_in_group("ennemi"):
		if e is Node3D and e.has_method("subir_attaque") and e.global_position.distance_to(global_position) < rayon:
			e.subir_attaque({"degats": degats, "origine": e.global_position, "perforant": false, "element": element,
				"effets": effets, "regles": {}, "leger": true})
