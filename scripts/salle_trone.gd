extends "res://scripts/grotte.gd"
## La salle du trône d'un royaume (décor : decor_trone.gd). Comme une grotte : bâtie à 500 m quand on pousse la porte du château, groupe
## « sous_terre ». La Régente et les quatre voix y attendent le joueur, la couronne sur son coussin.

const Decor := preload("res://scripts/decor_trone.gd")
const Joyaux := preload("res://scripts/joyaux.gd")
const PNJ := preload("res://scenes/pnj/pnj.tscn")
const Sortie := preload("res://scripts/sortie_grotte.gd")

var couronne: Node3D
var habitants: Array[Node3D] = []
var _joyau: Node3D


static func entrer_dans_la_salle(joueur: Node3D, pilote: Node3D, seuil_dehors: Vector3) -> void:
	var arbre := joueur.get_tree()
	if arbre.get_first_node_in_group("sous_terre") or arbre.get_first_node_in_group("rideau"):
		return
	var rideau := _rideau(arbre, "La salle du trône", pilote.D.NOM)
	joueur.process_mode = Node.PROCESS_MODE_DISABLED
	await rideau.create_tween().tween_property(rideau.get_child(0), "modulate:a", 1.0, 0.45).finished
	var s: Node3D = load("res://scripts/salle_trone.gd").new()
	s.name = "SalleTrone"
	s.id = pilote.id
	s.couronne = pilote
	s.seuil = seuil_dehors
	s._joueur = joueur
	s.position = Vector3(seuil_dehors.x, Grottes.ALTITUDE, seuil_dehors.z)
	arbre.current_scene.add_child(s)
	joueur.global_position = s.to_global(Vector3(0, 0.3, 10.6))
	joueur.velocity = Vector3.ZERO
	joueur.corps.rotation.y = 0.0
	joueur.pivot.rotation.y = 0.0
	joueur.reset_physics_interpolation()
	for i in 4:
		await arbre.physics_frame
	joueur.process_mode = Node.PROCESS_MODE_INHERIT
	await arbre.create_timer(1.1).timeout
	_lever(rideau)


func _ready() -> void:
	add_to_group("sous_terre")
	fiche = {"nom": "La salle du trône", "clarte": 0.55}
	plan = {"plan": [0.0, 0.0, 14.0]}
	brume = Color(0.03, 0.027, 0.028)
	vue = 110.0
	ambiance = Color(0.42, 0.37, 0.34)
	texture_plan = _dessiner_plan()
	couronne.salle = self
	add_child(load(couronne.D.get_script_constant_map().get("DECOR", "res://scripts/decor_trone.gd")).batir(couronne.D.COULEURS))
	_poser_la_table()
	_poser_sortie()
	_poser_gens()
	_poussiere_d_or(40, 0.05, false)
	if _joueur:
		_camera_loin = _joueur.camera.far
		_joueur.camera.far = 160.0
	GameState.partie_chargee.connect(quitter.bind(false))


func _process(_delta: float) -> void:
	if is_instance_valid(_joueur) and not _en_sortie and _joueur.global_position.y < global_position.y - 6.0 and _joueur.global_position.y > 300.0:
		_joueur.global_position = to_global(Vector3(0, 0.4, 9.0))
		_joueur.velocity = Vector3.ZERO


func _dessiner_plan() -> ImageTexture:
	var t := 128
	var image := Image.create(t, t, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.05, 0.045, 0.045))
	var e := t / 28.0
	var pose := func(x: float, z: float, l: float, p: float, c: Color) -> void:
		image.fill_rect(Rect2i(int((x - l / 2.0 + 14.0) * e), int((z - p / 2.0 + 14.0) * e), maxi(int(l * e), 2), maxi(int(p * e), 2)), c)
	pose.call(0, 0, Decor.DX * 2.0, Decor.DZ * 2.0, Color(0.42, 0.37, 0.3))
	pose.call(0, 1.0, 2.4, 22.0, Color(0.5, 0.1, 0.1))
	pose.call(0, -10.8, 7.6, 4.4, Color(0.62, 0.55, 0.44))
	pose.call(0, -11.0, 1.2, 1.0, Color(0.95, 0.75, 0.3))
	pose.call(Decor.TABLE.x, Decor.TABLE.z, 2.2, 3.0, Color(0.35, 0.22, 0.12))
	for z: float in Decor.TRAVEES:
		for c in [-1.0, 1.0]:
			pose.call(c * Decor.PILIER, z, 0.9, 0.9, Color(0.2, 0.18, 0.16))
	return ImageTexture.create_from_image(image)


## La maquette du pays, et l'endroit d'où l'on gouverne (scripts/table_regne.gd).
func _poser_la_table() -> void:
	var regne := get_tree().current_scene.get_node_or_null("Regne_" + id)
	if regne == null:
		return
	var t := preload("res://scripts/table_regne.gd").new()
	t.name = "TableDuRoyaume"
	t.regne = regne
	t.position = Decor.TABLE
	add_child(t)


func _poser_sortie() -> void:
	var s := Sortie.new()
	s.name = "Sortie"
	s.texte = "E : redescendre dans la cour"
	s.grotte = self
	s.position = Vector3(0, 0.3, 12.2)
	add_child(s)


# --- Ceux qui sont là --------------------------------------------------------------------

func _poser_gens() -> void:
	for h in habitants:
		if is_instance_valid(h):
			h.queue_free()
	habitants.clear()
	var D: GDScript = couronne.D
	var decidee: bool = couronne.acte() == "fini"
	_habitant(D.REGENT, Vector3(1.9, 0.66, -9.6), 0.0)
	for k in 2:
		_habitant(D.GARDES[k], Vector3(-2.6 if k == 0 else 2.6, 0.06, 10.6), 180.0)
	if not decidee or couronne.etat().get("decision", "") == "rendue":
		for a: Array in D.ASSEMBLEE:
			_habitant(D.VOIX[a[0]]["qui"], Vector3(a[1], 0.06, a[2]), a[3])
	if GameState.drapeaux.get(D.JUGEMENT_FAITS[0], false):
		var c := _habitant(D.COPISTE["nom"], Decor.TABLE + Vector3(-1.75, 0, -1.3), 90.0, D.COPISTE["tenue"])
		c.lignes = PackedStringArray(D.COPISTE["lignes"])
	if not decidee:
		_poser_la_couronne()
	elif couronne.etat().get("decision", "") == "partagee":
		_coiffer(habitants[0], _moitie(), PI)
	couronne._brancher()


func _habitant(nom: String, ou: Vector3, lacet: float, tenue := "") -> Node3D:
	var p := PNJ.instantiate()
	p.nom = nom
	p.tenue = tenue if tenue != "" else couronne.D.TENUES.get(nom, "hommes/Swat")
	p.position = ou
	p.rotation.y = deg_to_rad(lacet) + PI  # un habitant regarde vers -Z
	p.lignes = PackedStringArray(couronne.D.DANS_LA_SALLE.get(nom, ["…"]))
	add_child(p)
	habitants.append(p)
	return p


## Une demi-couronne sur la tête d'un habitant (tournée : son côté complète celui du joueur).
func _coiffer(pnj: Node3D, sorte: String, tour := 0.0) -> void:
	preload("res://scripts/habillage.gd").couronner(pnj.modele.squelette, sorte, tour)


func _moitie() -> String:
	return String(couronne.D.DECISIONS[1]["objet"]).trim_prefix("tete_6_")


func _poser_la_couronne() -> void:
	_joyau = preload("res://scripts/couronne_posee.gd").new()
	_joyau.name = "Couronne"
	_joyau.couronne = couronne
	_joyau.position = Vector3(0, 0.66, -9.2)
	add_child(_joyau)


# --- Le couronnement ----------------------------------------------------------------------

func celebrer() -> void:
	if is_instance_valid(_joyau):
		_joyau.queue_free()
	_poussiere_d_or(500, 1.0, true)
	Sons.jouer("conque", to_global(Vector3(0, 2, 8)), -4.0)
	for h in habitants:
		if is_instance_valid(h):
			h.modele.jouer_action("Wave", 1.6)
	if couronne.etat().get("decision", "") == "partagee":
		_coiffer(habitants[0], "partagee", PI)
	if is_instance_valid(_joueur):
		Effets.onde(self, _joueur.global_position, Color(1.0, 0.8, 0.35), 6.0)


## Poussière dans la lumière, ou pluie de pétales dorés le jour du sacre.
func _poussiere_d_or(nombre: int, taille: float, fete: bool) -> void:
	var p := CPUParticles3D.new()
	p.amount = nombre
	p.lifetime = 7.0
	p.one_shot = fete
	p.explosiveness = 0.35 if fete else 0.0
	p.preprocess = 0.0 if fete else 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5.0, 0.4, 11.0) if fete else Vector3(7.0, 3.0, 10.0)
	p.position.y = 7.6 if fete else 3.4
	p.direction = Vector3.DOWN if fete else Vector3.RIGHT
	p.spread = 30.0 if fete else 180.0
	p.initial_velocity_min = 0.5 if fete else 0.03
	p.initial_velocity_max = 1.2 if fete else 0.1
	p.gravity = Vector3(0, -0.35, 0) if fete else Vector3.ZERO
	p.angular_velocity_min = -160.0
	p.angular_velocity_max = 160.0
	p.angle_max = 360.0
	var m := QuadMesh.new()
	m.size = Vector2(0.06, 0.04) if fete else Vector2(0.012, 0.012)
	var couleur := StandardMaterial3D.new()
	couleur.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	couleur.billboard_keep_scale = true
	couleur.cull_mode = BaseMaterial3D.CULL_DISABLED
	couleur.albedo_color = Color(1.0, 0.74, 0.3) if fete else Color(1.0, 0.9, 0.75, 0.5)
	couleur.metallic = 0.6 if fete else 0.0
	couleur.roughness = 0.4
	couleur.emission_enabled = true
	couleur.emission = Color(0.9, 0.5, 0.12) * (0.5 if fete else 0.2) * clampf(taille * 20.0, 0.2, 1.0)
	if not fete:
		couleur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = couleur
	p.mesh = m
	add_child(p)
	if fete:
		p.finished.connect(p.queue_free)
