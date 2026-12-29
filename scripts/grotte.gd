extends "res://scripts/decor_code.gd"
## L'intérieur d'une grotte (scripts/grottes.gd). Bâti quand le joueur entre, jeté quand il sort ; groupe « sous_terre ».
## Entrée en (0, 0, 1), la grotte s'enfonce vers -Z. cycle_jour.gd, ambiance.gd et la mini-carte lisent ce groupe.

const Grottes := preload("res://scripts/grottes.gd")
const Minerais := preload("res://scripts/minerais.gd")
const Modeles := preload("res://scripts/ressources_modeles.gd")
const Pierres := preload("res://scripts/pierres.gd")
const Champignon := preload("res://scripts/champignon.gd")
const Effets := preload("res://scripts/effets.gd")
const Rodeurs := preload("res://scripts/rodeurs.gd")
const DOSSIER := "res://assets/fabrique/grottes/"

var id := "depart"
var fiche: Dictionary
var plan: Dictionary
## Où l'on ressort : position dans le monde.
var seuil := Vector3.ZERO
## Couleur et portée de la brume, lumière ambiante : lus par cycle_jour.gd.
var brume := Color.BLACK
var vue := 45.0
var ambiance := Color(0.3, 0.35, 0.4)
var texture_plan: Texture2D

var _joueur: Node3D
var _lanterne: OmniLight3D
var _flammes: Array[OmniLight3D] = []
var _temps := 0.0
var _goutte := 2.0
var _camera_loin := 0.0
var _en_sortie := false


## Fait entrer le joueur (rideau noir) ; `seuil_dehors` = où il ressortira.
static func entrer(joueur: Node3D, id_grotte: String, seuil_dehors: Vector3) -> void:
	var arbre := joueur.get_tree()
	if arbre.get_first_node_in_group("sous_terre") or arbre.get_first_node_in_group("rideau"):
		return
	var rideau := _rideau(arbre, Grottes.GROTTES[id_grotte]["nom"], Grottes.GROTTES[id_grotte]["devise"])
	joueur.process_mode = Node.PROCESS_MODE_DISABLED
	await rideau.create_tween().tween_property(rideau.get_child(0), "modulate:a", 1.0, 0.45).finished
	var g: Node3D = load("res://scripts/grotte.gd").new()
	g.name = "Grotte"
	g.id = id_grotte
	g.seuil = seuil_dehors
	g._joueur = joueur
	g.position = Vector3(seuil_dehors.x, Grottes.ALTITUDE, seuil_dehors.z)
	arbre.current_scene.add_child(g)
	joueur.global_position = g.to_global(Vector3(0, 0.25, -1.6))
	joueur.velocity = Vector3.ZERO
	joueur.corps.rotation.y = 0.0
	joueur.pivot.rotation.y = 0.0
	joueur.reset_physics_interpolation()
	for i in 4:
		await arbre.physics_frame
	joueur.process_mode = Node.PROCESS_MODE_INHERIT
	await arbre.create_timer(1.1).timeout
	_lever(rideau)


## Rend le joueur au grand jour.
func sortir() -> void:
	if _en_sortie:
		return
	_en_sortie = true
	var rideau := _rideau(get_tree(), "", "")
	_joueur.process_mode = Node.PROCESS_MODE_DISABLED
	await rideau.create_tween().tween_property(rideau.get_child(0), "modulate:a", 1.0, 0.4).finished
	_joueur.process_mode = Node.PROCESS_MODE_INHERIT
	_lever_bientot(rideau)
	quitter()


## Statique : la grotte n'existe déjà plus quand le rideau se lève.
static func _lever_bientot(rideau: CanvasLayer) -> void:
	await rideau.get_tree().create_timer(0.35).timeout
	_lever(rideau)


## Sortie immédiate (K.O., chargement d'une partie si `deplacer` est faux).
func quitter(deplacer := true) -> void:
	remove_from_group("sous_terre")
	if is_instance_valid(_joueur):
		if deplacer:
			_joueur.global_position = seuil
			_joueur.velocity = Vector3.ZERO
			_joueur.reset_physics_interpolation()
		if _camera_loin > 0.0:
			_joueur.camera.far = _camera_loin
	if is_instance_valid(_lanterne):
		_lanterne.queue_free()
	var chemins := get_tree().get_first_node_in_group("chemins")
	if chemins:
		chemins.oublier(self)
	queue_free()


static func _rideau(arbre: SceneTree, titre: String, devise: String) -> CanvasLayer:
	var rideau := CanvasLayer.new()
	rideau.layer = 60
	rideau.add_to_group("rideau")
	var noir := ColorRect.new()
	noir.color = Color(0.012, 0.012, 0.014)
	noir.modulate.a = 0.0
	noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	for l in [[titre, "titre", 46, -20.0, Color(1.0, 0.87, 0.6)], [devise, "texte", 20, 54.0, Color(0.8, 0.76, 0.68)]]:
		var texte := Label.new()
		texte.text = l[0]
		texte.set_anchors_preset(Control.PRESET_FULL_RECT)
		texte.offset_top = l[3] * 2.0
		texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		texte.add_theme_font_override("font", load("res://assets/polices/%s.ttf" % l[1]))
		texte.add_theme_font_size_override("font_size", l[2])
		texte.add_theme_color_override("font_color", l[4])
		noir.add_child(texte)
	rideau.add_child(noir)
	arbre.current_scene.add_child(rideau)
	return rideau


static func _lever(rideau: CanvasLayer) -> void:
	rideau.remove_from_group("rideau")
	var t := rideau.create_tween()
	t.tween_property(rideau.get_child(0), "modulate:a", 0.0, 0.8)
	t.tween_callback(rideau.queue_free)


func _ready() -> void:
	add_to_group("sous_terre")
	fiche = Grottes.GROTTES[id]
	plan = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + id + ".json"))
	brume = fiche["brume"][0]
	vue = fiche["brume"][1]
	ambiance = fiche["ambiance"]
	texture_plan = load(DOSSIER + id + "_plan.png")
	_hasard.seed = hash(id)
	_parois()
	_entree()
	_eaux()
	_eclairer()
	_cristaux()
	_filons()
	_au_sol()
	_dessiner(_boiseries, 0.0)
	_tresor()
	_poussiere()
	_son()
	if _joueur:
		_camera_loin = _joueur.camera.far
		_joueur.camera.far = 160.0
		_lanterne = OmniLight3D.new()
		_lanterne.light_color = Color(1.0, 0.74, 0.46)
		_lanterne.light_energy = 0.85
		_lanterne.omni_range = 9.0
		_lanterne.omni_attenuation = 1.4
		_lanterne.position = Vector3(0.35, 1.9, 0.5)
		_joueur.add_child(_lanterne)
	GameState.partie_chargee.connect(quitter.bind(false))
	var chemins := get_tree().get_first_node_in_group("chemins")
	if chemins:
		await get_tree().physics_frame
		chemins.preparer_grotte(self, _boite_monde())
	_ennemis()
	if not GameState.drapeaux.get("grotte_" + id, false):
		GameState.drapeaux["grotte_" + id] = true
		GameState.gagner_xp(40)
		GameState.afficher_message("Tu découvres : %s." % fiche["nom"])


func _boite_monde() -> AABB:
	var b: Array = plan["boite"]
	var bas := Vector3(b[0][0], b[0][1], b[0][2])
	return AABB(global_position + bas, Vector3(b[1][0], b[1][1], b[1][2]) - bas)


func _process(delta: float) -> void:
	_temps += delta
	for i in _flammes.size():
		var l := _flammes[i]
		l.light_energy = l.get_meta("force") * (1.0 + sin(_temps * 9.0 + i * 1.7) * 0.06 + sin(_temps * 15.7 + i * 2.9) * 0.07)
	_goutte -= delta
	if _goutte <= 0.0 and is_instance_valid(_joueur):
		_goutte = _hasard.randf_range(1.2, 5.0) / (0.4 + float(fiche["humide"]))
		var a := randf() * TAU
		Sons.jouer("goutte", _joueur.global_position + Vector3(cos(a), 0.4, sin(a)) * randf_range(3.0, 11.0), -9.0, 0.3)
	# Filet de sécurité : personne ne tombe sous la roche.
	if is_instance_valid(_joueur) and _joueur.global_position.y < global_position.y + float(plan["boite"][0][1]) - 4.0:
		_joueur.global_position = to_global(Vector3(0, 0.3, -1.6))
		_joueur.velocity = Vector3.ZERO


static func _p(l: Array) -> Vector3:
	return Vector3(l[0], l[1], l[2])


static func _n(l: Array) -> Vector3:
	return Vector3(l[3], l[4], l[5]).normalized()


## Repère posé sur la paroi : +Y = vers l'air.
static func _sur(l: Array, tour := 0.0, creux := 0.0) -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP, _n(l))) * Basis(Vector3.UP, tour), _p(l) - _n(l) * creux)


func _parois() -> void:
	var scene: Node = load(DOSSIER + id + ".glb").instantiate()
	var roche: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var vue_roche := MeshInstance3D.new()
	vue_roche.name = "Roche"
	vue_roche.mesh = roche.mesh
	vue_roche.material_override = Grottes.matiere(id)
	add_child(vue_roche)
	var corps := StaticBody3D.new()
	corps.name = "Roche_Solide"
	var forme := CollisionShape3D.new()
	forme.shape = roche.mesh.create_trimesh_shape()
	forme.shape.backface_collision = true
	corps.add_child(forme)
	add_child(corps)
	scene.free()


## Le jour qui entre par la bouche, et le passage pour ressortir.
func _entree() -> void:
	var jour := MeshInstance3D.new()
	jour.name = "Jour"
	jour.mesh = QuadMesh.new()
	jour.mesh.size = Vector2(9, 8)
	jour.position = Vector3(0, 1.5, 3.6)
	jour.rotation.y = PI
	jour.material_override = Atelier._unie(Color(0.75, 0.86, 1.0), 1.0, 0.0, 2.4)
	add_child(jour)
	_bloquer(Vector3(0, 2, 2.6), Vector3(9, 8, 0.4))
	var l := SpotLight3D.new()
	l.light_color = Color(0.78, 0.88, 1.0)
	l.light_energy = 9.0
	l.spot_range = 17.0
	l.spot_angle = 34.0
	l.spot_attenuation = 0.8
	l.shadow_enabled = true
	l.position = Vector3(0, 2.6, 3.0)
	l.rotation_degrees.x = -11.0
	add_child(l)
	var sortie := Node3D.new()
	sortie.set_script(preload("res://scripts/sortie_grotte.gd"))
	sortie.name = "Sortie"
	sortie.grotte = self
	sortie.position = Vector3(0, 0.4, 1.6)
	add_child(sortie)


func _bloquer(p: Vector3, taille: Vector3) -> void:
	_bloc(p, taille, "Mur")


func _eaux() -> void:
	for m: Array in plan["mares"]:
		var d := CylinderMesh.new()
		d.top_radius = m[3]
		d.bottom_radius = m[3]
		d.height = 0.01
		d.radial_segments = 48
		var eau := MeshInstance3D.new()
		eau.name = "Mare"
		eau.mesh = d
		eau.position = _p(m)
		eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := ShaderMaterial.new()
		if fiche.get("lave", false):
			s.shader = load("res://scenes/world/lave.gdshader")
			_lampe(_p(m) + Vector3.UP * 1.0, Color(1.0, 0.35, 0.08), 4.5, m[3] * 4.0, true)
			_brulure(_p(m), m[3])
		else:
			s.shader = load("res://scenes/world/eau_dormante.gdshader")
			s.set_shader_parameter("rides", preload("res://assets/textures/vagues_normale.png"))
			var c: Color = fiche["cristal"]
			s.set_shader_parameter("fond", Color(0.02, 0.05, 0.052))
			s.set_shader_parameter("part_lentilles", 0.0)
			s.set_shader_parameter("lueur", Color(c.r, c.g, c.b) * 0.035)
		s.set_shader_parameter("bruit", Atelier._nuages())
		eau.material_override = s
		add_child(eau)
		if not fiche.get("lave", false):
			# L'eau noire renvoie la salle et ses lumières.
			var miroir := ReflectionProbe.new()
			miroir.size = Vector3(m[3] * 2.0 + 9.0, 12.0, m[3] * 2.0 + 9.0)
			miroir.position = _p(m) + Vector3.UP * 5.0
			miroir.origin_offset = Vector3.DOWN * 3.6
			miroir.box_projection = true
			miroir.interior = true
			miroir.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
			miroir.max_distance = 40.0
			add_child(miroir)


func _brulure(p: Vector3, rayon: float) -> void:
	var horloge := Timer.new()
	horloge.wait_time = 0.6
	horloge.autostart = true
	add_child(horloge)
	horloge.timeout.connect(func() -> void:
		if not is_instance_valid(_joueur) or _joueur.mort:
			return
		var j := to_local(_joueur.global_position)
		if j.y < p.y + 0.12 and Vector2(j.x - p.x, j.z - p.z).length() < rayon:
			_joueur.subir_degats(14, to_global(p)))


func _lampe(p: Vector3, c: Color, force: float, portee: float, ombre := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	# Une roche noire boit la lumière : on y éclaire plus fort.
	force *= clampf(0.5 / (fiche["roche"] as Color).get_luminance(), 1.0, 1.9)
	force *= float(fiche.get("clarte", 1.0))
	l.light_energy = force
	l.omni_range = portee
	l.omni_attenuation = 1.25
	l.position = p
	l.shadow_enabled = ombre
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.distance_fade_enabled = true
	l.distance_fade_begin = 38.0
	l.distance_fade_length = 10.0
	l.distance_fade_shadow = 15.0
	l.set_meta("force", force)
	add_child(l)
	return l


func _eclairer() -> void:
	var genre: String = fiche["lampes"]
	var lampes: Array = plan["lampes"]
	if genre == "lanterne" or genre == "torche":
		_dessiner(_appliques, 0.0)
		for i in lampes.size():
			var l: Array = lampes[i]
			var bout := _p(l) + Vector3(_n(l).x, 0, _n(l).z).normalized() * 0.62 + Vector3.DOWN * (0.42 if genre == "lanterne" else -0.35)
			_flammes.append(_lampe(bout, Color(1.0, 0.7, 0.42) if genre == "lanterne" else Color(1.0, 0.62, 0.36), 4.6, 14.0, i % 2 == 0))
		return
	var c: Color = fiche["cristal"]
	for i in lampes.size():
		var l: Array = lampes[i]
		var n := _n(l)
		if genre == "cristal":
			var bloc := _gerbe(i, 0.7)
			bloc.transform = _sur(l, i * 1.3, 0.12) * Transform3D(Basis().scaled(Vector3.ONE * 1.25), Vector3.ZERO)
			add_child(bloc)
			_lampe(_p(l) + n * 0.8, c.lerp(Color.WHITE, 0.3), 6.5, 15.0, i % 2 == 0)
		else:
			# Une colonie de champignons lumineux accrochée à la paroi.
			for k in 4:
				var h := _hasard.randf_range(0.3, 0.75)
				var ch := Champignon.creer(h, h * _hasard.randf_range(0.5, 0.7), ["cloche", "parasol", "dome"][k % 3], "azur", i * 7 + k)
				var cote := n.cross(Vector3.UP).normalized()
				ch.position = _p(l) + cote * (k - 1.5) * 0.36 + Vector3.UP * _hasard.randf_range(-0.5, 0.35) - n * 0.12
				ch.basis = Basis(Quaternion(Vector3.UP, (Vector3.UP + n * 0.75).normalized()))
				add_child(ch)
			_lampe(_p(l) + n * 0.7, Color(0.4, 0.88, 0.95), 5.5, 14.0, i % 2 == 0)
	if genre == "champignon":
		Champignon.regler_nuit(1.0)


## Consoles de fer, lanternes ou torches.
func _appliques() -> void:
	var fer := Atelier._unie(Color(0.1, 0.085, 0.075), 0.7, 0.6)
	var flamme := Atelier._unie(Color(1.0, 0.62, 0.22), 1.0, 0.0, 6.0)
	var torche: bool = fiche["lampes"] == "torche"
	for l: Array in plan["lampes"]:
		var n := Vector3(_n(l).x, 0, _n(l).z).normalized()
		var p := _p(l)
		if torche:
			var bois := _bois(0.5)
			_a._tube(fer, p - n * 0.2 + Vector3.DOWN * 0.1, p + n * 0.3 + Vector3.DOWN * 0.1, 0.022, 0.018, 6)
			_a._tube(bois, p + n * 0.24 + Vector3.DOWN * 0.42, p + n * 0.42 + Vector3.UP * 0.2, 0.025, 0.036, 8)
			_a._tube(Atelier._unie(Color(0.03, 0.025, 0.02), 1.0, 0.0), p + n * 0.4 + Vector3.UP * 0.14, p + n * 0.46 + Vector3.UP * 0.32, 0.05, 0.056, 8)
			_feu_de_torche(p + n * 0.46 + Vector3.UP * 0.5)
			continue
		var bout := p + n * 0.62
		_a._tube(fer, p - n * 0.2, bout + n * 0.05, 0.02, 0.016, 6)
		_a._tube(fer, p - n * 0.2 + Vector3.DOWN * 0.42, p + n * 0.4, 0.014, 0.012, 6)
		_poser("wooden_lantern_01", 0, bout + Vector3.DOWN * 0.72, rad_to_deg(atan2(n.x, n.z)), 1.35).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_a._tour(flamme, [Vector2(0, 0), Vector2(0.03, 0.03), Vector2(0.022, 0.09), Vector2(0, 0.16)], Transform3D(Basis.IDENTITY, bout + Vector3.DOWN * 0.6), 7)


func _feu_de_torche(p: Vector3) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/feu.gdshader")
	m.set_shader_parameter("bruit", Atelier._nuages())
	for i in 2:
		var f := MeshInstance3D.new()
		f.mesh = QuadMesh.new()
		f.mesh.size = Vector2(0.34, 0.62)
		f.material_override = m
		f.position = p
		f.rotation.y = PI * 0.5 * i
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)


var _gerbes := {}

func _gerbe(k: int, h := 0.55) -> MeshInstance3D:
	var cle := [k % 4, h]
	if not _gerbes.has(cle):
		var c: Color = fiche["cristal"]
		var m := Modeles.gemme("grotte_" + id, Color(c.r, c.g, c.b) * 0.35, c.lerp(Color.WHITE, 0.25), 0.6, 0.55, 0.12)
		var g := Pierres.gerbe(5 + k % 3, h, m, 90 + k % 4)
		for f in g.get_children():
			f.free()
		_gerbes[cle] = [g.mesh, m]
		g.free()
	var v := MeshInstance3D.new()
	v.mesh = _gerbes[cle][0]
	v.material_override = _gerbes[cle][1]
	v.visibility_range_end = 60.0
	return v


func _cristaux() -> void:
	var liste: Array = plan["cristaux"]
	for i in liste.size():
		if _hasard.randf() > float(fiche["part_cristaux"]):
			if fiche["lampes"] == "champignon" and _n(liste[i]).y > 0.1:
				var h := _hasard.randf_range(0.25, 0.9)
				var ch := Champignon.creer(h, h * _hasard.randf_range(0.4, 0.65), ["parasol", "dome", "cloche", "coupe"][i % 4], ["azur", "violet", "ivoire"][i % 3], 400 + i)
				ch.position = _p(liste[i]) - _n(liste[i]) * 0.08
				ch.basis = Basis(Quaternion(Vector3.UP, (Vector3.UP * 2.0 + _n(liste[i])).normalized()))
				add_child(ch)
			continue
		var g := _gerbe(i)
		g.transform = _sur(liste[i], i * 2.1, 0.1) * Transform3D(Basis().scaled(Vector3.ONE * _hasard.randf_range(0.6, 1.5)), Vector3.ZERO)
		add_child(g)
		if i % 6 == 0:
			_lampe(_p(liste[i]) + _n(liste[i]) * 0.7, fiche["cristal"], 0.8, 4.5)


## Les filons : les plus communs près de l'entrée, les plus rares au fond.
func _filons() -> void:
	var places: Array = plan["filons"].duplicate()
	places.sort_custom(func(a: Array, b: Array) -> bool: return _p(a).length() < _p(b).length())
	var noms: Array = fiche["minerais"]
	for i in places.size():
		var avance := float(i) / maxf(places.size() - 1.0, 1.0)
		var k := clampi(roundi(avance * (noms.size() - 1) + _hasard.randf_range(-1.8, 1.8)), 0, noms.size() - 1)
		var f: StaticBody3D = preload("res://scenes/items/filon.gd").new()
		f.name = "Filon"
		f.materiau = noms[k]
		f.transform = _sur(places[i], _hasard.randf() * TAU, 0.06)
		add_child(f, true)


func _au_sol() -> void:
	var sols: Array = plan["sols"]
	var noms: Array = fiche["sols"]
	for i in sols.size():
		var p := _p(sols[i])
		if i % 4 == 0:
			var r := preload("res://scenes/items/ressource.gd").new()
			r.materiau = noms[(i / 4) % noms.size()]
			r.normale = _n(sols[i])
			r.position = p
			add_child(r)
		elif i % 4 < 3:
			var cailloux := MeshInstance3D.new()
			var liste := Nature.variantes("rock_moss_set_02")
			cailloux.mesh = liste[_hasard.randi() % liste.size()]
			cailloux.material_override = _pierre_brute()
			cailloux.transform = _sur(sols[i], _hasard.randf() * TAU, 0.05) * Transform3D(Basis().scaled(Vector3.ONE * _hasard.randf_range(0.35, 1.1)), Vector3.ZERO)
			cailloux.visibility_range_end = 40.0
			add_child(cailloux)


var _brute: StandardMaterial3D

func _pierre_brute() -> StandardMaterial3D:
	if _brute == null:
		_brute = StandardMaterial3D.new()
		_brute.albedo_texture = load(TEXTURES + "falaise_couleur.jpg")
		_brute.normal_enabled = true
		_brute.normal_texture = load(TEXTURES + "falaise_normale.jpg")
		_brute.uv1_triplanar = true
		_brute.uv1_scale = Vector3.ONE * 0.8
		_brute.albedo_color = fiche["roche"]
		_brute.roughness = lerpf(0.95, 0.5, fiche["humide"])
	return _brute


## Étais de mine dans les galeries, caisses et outils des mineurs près de l'entrée ; membrures de navire à la Cale engloutie.
func _boiseries() -> void:
	if not fiche["etais"]:
		return
	var galeries: Array = plan["galeries"]
	for i in galeries.size():
		var g: Array = galeries[i]
		var avant := Vector3(g[3], 0, g[4])
		var cote := avant.cross(Vector3.UP)
		var p := _p(g)
		var r := float(g[5])
		if id == "coques":
			_membrure(p, cote, r)
			continue
		var bois := _bois(_hasard.randf_range(0.42, 0.6))
		var h := 2.35 + _hasard.randf_range(-0.05, 0.12)
		var large := r * 0.8
		for s: float in [-1.0, 1.0]:
			var pied := p + cote * large * s + Vector3.DOWN * 0.35
			var tete := p + cote * (large - 0.1) * s + Vector3.UP * h
			_a._poutre(bois, pied, tete, 0.2, 0.2)
			_a._poutre(bois, p + cote * (large - 0.08) * s + Vector3.UP * (h - 0.55), p + cote * (large - 0.62) * s + Vector3.UP * h, 0.1, 0.12)
			_bloc((pied + tete) * 0.5, Vector3(0.24, h + 0.3, 0.24), "Bois")
		_a._poutre(bois, p - cote * (r + 0.5) + Vector3.UP * (h + 0.1), p + cote * (r + 0.5) + Vector3.UP * (h + 0.14), 0.22, 0.24)
		for k in 3:
			var d := avant * (k - 1) * 0.42
			_a._poutre(_bois(0.5), p + d - cote * r * 0.8 + Vector3.UP * (h + 0.27), p + d + cote * r * 0.8 + Vector3.UP * (h + 0.29), 0.26, 0.05)
	# Le coin des mineurs : à deux pas de l'entrée, contre la paroi.
	var mur := 0
	for f: Array in plan["sols"]:
		var p := _p(f)
		if p.z < -9.0 and p.z > -26.0 and mur < 4:
			match mur:
				0: _poser("wooden_barrels_01", 0, p, _hasard.randf() * 360.0, 0.9)
				1: _poser("wooden_crate_01", 0, p, _hasard.randf() * 360.0, 1.0)
				2: _poser("wooden_bucket_01", 0, p, 30.0, 1.0)
				3: _poser("wooden_crate_02", 0, p, _hasard.randf() * 360.0, 1.0)
			mur += 1


func _membrure(p: Vector3, cote: Vector3, r: float) -> void:
	var bois := _bois(0.38)
	for s: float in [-1.0, 1.0]:
		var avant := Vector3.INF
		for k in 7:
			var a := lerpf(-0.5, 1.45, k / 6.0)
			var q := p + cote * s * cos(a) * r * 1.02 + Vector3.UP * (sin(a) * 1.75 + 0.85)
			if avant != Vector3.INF:
				_a._poutre(bois, avant, q, 0.2, 0.26)
			avant = q


func _tresor() -> void:
	var t: Array = plan["tresor"][0]
	var coffre := preload("res://scenes/items/coffre.tscn").instantiate()
	coffre.drapeau = "coffre_grotte_" + id
	coffre.recompense_or = fiche["or"]
	coffre.position = _p(t)
	coffre.rotation.y = atan2(-t[0], -t[2])
	add_child(coffre)
	_lampe(_p(t) + Vector3.UP * 1.6, Color(1.0, 0.8, 0.45), 2.4, 7.0)


func _ennemis() -> void:
	var roles: Array = fiche["ennemis"]
	var salles: Array = plan["salles"]
	if GameState.drapeaux.get("sans_ennemis", false):
		return
	for i in roles.size():
		# Une salle sur deux est gardée ; jamais la première.
		var s: Array = salles[1 + (i / 2) % (salles.size() - 1)]
		var place := _p(s)
		var mieux := INF
		for f: Array in plan["sols"]:
			var d := _p(f).distance_to(_p(s) + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * float(s[3]) * 0.45)
			if d < mieux:
				mieux = d
				place = _p(f)
		var fabrique := _un_garde.bind(roles[i], i)
		var b: Node3D = fabrique.call()
		b.position = place + Vector3.UP * 0.3
		add_child(b)
		Rodeurs.surveiller(self, b, fabrique)


func _un_garde(role: String, i: int) -> Node3D:
	var b := preload("res://scenes/ennemis/bandit.tscn").instantiate()
	b.role = role
	b.vie_max = fiche["vie"]
	b.degats = fiche["degats"]
	b.butin = 14 + int(fiche["vie"]) / 8
	b.vitesse = 4.0
	b.distance_detection = 12.0
	b.distance_abandon = 24.0
	if fiche["peuple"] == "os":
		b.apparence = load("res://assets/quaternius/pirate-kit/%s.gltf" % ["Characters_Skeleton", "Characters_Skeleton_Headless"][i % 2])
	return b


## Grains de poussière (ou braises, ou givre) qui flottent autour du joueur.
func _poussiere() -> void:
	if _joueur == null:
		return
	var e := GPUParticles3D.new()
	e.name = "Poussiere"
	e.amount = 70
	e.lifetime = 7.0
	e.preprocess = 6.0
	e.local_coords = false
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 2.5, 9)
	p.gravity = Vector3(0, 0.05 if fiche.get("lave", false) else -0.02, 0)
	p.initial_velocity_max = 0.12
	p.spread = 180.0
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.25
	e.process_material = p
	var grain := QuadMesh.new()
	grain.size = Vector2.ONE * 0.022
	var m := StandardMaterial3D.new()
	var braise: bool = fiche.get("lave", false)
	m.albedo_color = Color(1.0, 0.4, 0.1, 0.9) if braise else Color(0.9, 0.88, 0.8, 0.4)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if braise else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = preload("res://scripts/cycle_jour.gd")._rond_doux()
	grain.material = m
	e.draw_pass_1 = grain
	e.set_script(preload("res://scripts/suit_joueur.gd"))
	add_child(e)


func _son() -> void:
	var souffle := AudioStreamPlayer.new()
	souffle.name = "Souffle"
	souffle.stream = Sons.flux_en_boucle("grotte")
	souffle.volume_db = -14.0
	souffle.autoplay = true
	add_child(souffle)
