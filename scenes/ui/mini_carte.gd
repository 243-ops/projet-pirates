extends Control
## La mini-carte, en haut à droite : le joueur au milieu, le haut = là où regarde la caméra.
## Le fond est une photo de l'île prise d'en haut, faite d'avance (outils/photographier_iles.gd), ou le royaume peint.
## Photographier pendant le jeu obligerait la carte graphique à re-préparer toute l'île : réservé aux îles sans photo (Aubemer).
## Dessus : objectif, missions, personnes à voir, marchands, ennemis, bateau et drapeaux de voyage.
## N (ou L1 maintenu + L3) change le zoom.

const Reperes = preload("res://scripts/reperes.gd")
const VueDuCiel = preload("res://scripts/vue_du_ciel.gd")
const Manette = preload("res://scripts/manette.gd")
const Iles = preload("res://scripts/iles.gd")
## Portée (m) des trois zooms, à pied et en mer.
const PORTEES := [[45.0, 170.0], [80.0, 320.0], [24.0, 90.0]]
const COTE_PHOTO := 768
const PHOTOS := "res://assets/textures/vues_iles/%s.webp"
const OR := Color(0.95, 0.76, 0.38)
const OBJECTIF := Color(1.0, 0.8, 0.25)
## Calque réservé à l'océan : l'appareil photo ne le voit pas (l'île est détourée).
const CALQUE_MER := 1 << 10

var zoom := 0
var portee := 45.0
var centre := Vector3.ZERO
var angle := 0.0
var vues := {}          ## île → { texture, eclat, demi }
var _fond := ColorRect.new()
var _matiere := ShaderMaterial.new()
var _marques := Control.new()
var _points: Array[Dictionary] = []
var _attente := 0.0
var _photo_en_cours := false
var _police: Font = preload("res://assets/polices/texte.ttf")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_matiere.shader = preload("res://scenes/ui/mini_carte.gdshader")
	_fond.material = _matiere
	for c: Control in [_fond, _marques]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_marques.draw.connect(_dessiner)


func _unhandled_input(event: InputEvent) -> void:
	var par_manette: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_LEFT_STICK and Manette.regles_tenues
	if event.is_action_pressed(&"zoom_carte") or par_manette:
		zoom = (zoom + 1) % PORTEES.size()


## Ce que la carte suit : le joueur, ou son bateau quand il navigue.
func _suivi() -> Node3D:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur and joueur.en_bateau:
		return get_tree().get_first_node_in_group("barque_joueur") as Node3D
	return joueur


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var qui := _suivi()
	var camera := get_viewport().get_camera_3d()
	if qui == null or camera == null:
		return
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	var en_mer: bool = joueur.en_bateau
	centre = qui.global_position
	var avant := -camera.global_basis.z
	angle = atan2(avant.x, -avant.z)
	portee = lerpf(portee, PORTEES[zoom][1 if en_mer else 0], 1.0 - exp(-7.0 * delta))
	_attente -= delta
	if _attente <= 0.0:
		_attente = 0.25
		_releve()
		_choisir_vue()
	_matiere.set_shader_parameter("joueur", Vector2(centre.x, centre.z))
	_matiere.set_shader_parameter("angle", angle)
	_matiere.set_shader_parameter("portee", portee)
	_marques.queue_redraw()


# --- Le fond ------------------------------------------------------------------

func _choisir_vue() -> void:
	var grotte := get_tree().get_first_node_in_group("sous_terre")
	if grotte:
		var p: Array = grotte.plan["plan"]
		_matiere.set_shader_parameter("a_une_vue", true)
		_matiere.set_shader_parameter("vue", grotte.texture_plan)
		_matiere.set_shader_parameter("eclat", 1.0)
		_matiere.set_shader_parameter("demi_vue", p[2])
		_matiere.set_shader_parameter("centre_vue", Vector2(grotte.global_position.x + p[0], grotte.global_position.z + p[1]))
		return
	var ici := ""
	var plus_pres := 90.0
	for id: String in Iles.connues():
		var f: Dictionary = Iles.ILES[id]
		var d: float = Vector2(centre.x, centre.z).distance_to(f["position"]) - f["rayon"]
		if d < plus_pres:
			plus_pres = d
			ici = id
	if ici != "" and Iles.ILES[ici]["theme"] == "royaume":
		var roy := get_tree().current_scene.get_node_or_null("Ile_" + ici) as Node3D
		var peinte := VueDuCiel.royaume(roy)
		if peinte:
			vues[ici] = {"texture": peinte, "eclat": 1.0, "demi": VueDuCiel.DEMI}
	elif ici != "" and not vues.has(ici) and ResourceLoader.exists(PHOTOS % ici):
		vues[ici] = {"texture": load(PHOTOS % ici), "eclat": 1.0, "demi": Iles.ILES[ici]["rayon"] + 22.0}
	elif ici != "" and not vues.has(ici) and not _photo_en_cours and DisplayServer.get_name() != "headless":
		_photographier(ici)
	var v: Dictionary = vues.get(ici, {})
	_matiere.set_shader_parameter("a_une_vue", not v.is_empty())
	if not v.is_empty():
		_matiere.set_shader_parameter("vue", v["texture"])
		_matiere.set_shader_parameter("eclat", v["eclat"])
		_matiere.set_shader_parameter("demi_vue", v["demi"])
		_matiere.set_shader_parameter("centre_vue", Iles.ILES[ici]["position"])


## Une photo de l'île à la verticale, sans la mer ni la brume, rendue une seule fois.
func _photographier(id: String) -> void:
	_photo_en_cours = true
	var f: Dictionary = Iles.ILES[id]
	var demi: float = f["rayon"] + 22.0
	var vue := SubViewport.new()
	vue.size = Vector2i(COTE_PHOTO, COTE_PHOTO)
	vue.transparent_bg = true
	vue.own_world_3d = false
	vue.msaa_3d = Viewport.MSAA_2X
	vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = demi * 2.0
	camera.near = 1.0
	camera.far = 121.2
	camera.cull_mask = 0xFFFFF & ~CALQUE_MER
	var ambiance := Environment.new()
	ambiance.background_mode = Environment.BG_COLOR
	ambiance.background_color = Color(0, 0, 0, 0)
	ambiance.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiance.ambient_light_color = Color(0.95, 0.95, 1.0)
	ambiance.ambient_light_energy = 0.55
	camera.environment = ambiance
	vue.add_child(camera)
	add_child(vue)
	camera.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(f["position"].x, 120.0, f["position"].y))
	camera.make_current()
	var ocean := get_tree().current_scene.get_node_or_null("Ocean")
	for n in ([ocean] + ocean.find_children("*", "VisualInstance3D", true, false)) if ocean else []:
		if n is VisualInstance3D:
			n.layers = CALQUE_MER
	vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	var image := vue.get_texture().get_image()
	vue.queue_free()
	_photo_en_cours = false
	if image == null or image.is_empty():
		return
	# Prise de nuit, la photo est sombre : on règle son éclat sur la clarté du milieu de l'île.
	var petit := image.get_region(Rect2i(COTE_PHOTO / 4, COTE_PHOTO / 4, COTE_PHOTO / 2, COTE_PHOTO / 2))
	petit.convert(Image.FORMAT_RGBA8)
	petit.resize(8, 8, Image.INTERPOLATE_LANCZOS)
	var clarte := 0.0
	for i in 64:
		clarte += petit.get_pixel(i % 8, i / 8).get_luminance() / 64.0
	image.generate_mipmaps()
	vues[id] = {"texture": ImageTexture.create_from_image(image), "eclat": clampf(0.42 / maxf(clarte, 0.02), 0.6, 5.0), "demi": demi}


# --- Les marques ---------------------------------------------------------------

## Relève les repères proches quatre fois par seconde (les ennemis sont suivis à chaque image).
func _releve() -> void:
	_points.clear()
	var loin := portee * 1.5
	for n in get_tree().get_nodes_in_group("interactif"):
		if not n is Node3D or not n.is_visible_in_tree() or n.global_position.distance_to(centre) > loin:
			continue
		if n.is_in_group("filon"):
			_points.append({"noeud": n, "genre": "filon"})
		elif n.is_in_group("grotte"):
			_points.append({"noeud": n, "genre": "grotte"})
		elif n.get("id_mission") != null:
			if GameState.etat_mission(n.id_mission) == 0 and n._condition_remplie():
				_points.append({"noeud": n, "genre": "a_prendre"})
		elif n.get("boutique") != null or n.is_in_group("commerce"):
			_points.append({"noeud": n, "genre": "marchand"})
	for n in get_tree().get_nodes_in_group("ennemi"):
		if n is Node3D and n.global_position.distance_to(centre) < loin and n.is_visible_in_tree():
			_points.append({"noeud": n, "genre": "ennemi"})
	for n in get_tree().get_nodes_in_group("navire"):
		if n.has_method("est_ennemi") and n.est_ennemi() and n.global_position.distance_to(centre) < loin:
			_points.append({"noeud": n, "genre": "navire"})
	for n in get_tree().get_nodes_in_group("drapeau_voyage"):
		if n.global_position.distance_to(centre) < loin:
			_points.append({"noeud": n, "genre": "drapeau"})


## Position sur la carte ; « bord » garde le repère visible au bord s'il est plus loin.
func _place(p: Vector3, bord := false) -> Vector2:
	var d := (Vector2(p.x - centre.x, p.z - centre.z) / portee).rotated(-angle)
	if d.length() > 0.93:
		if not bord:
			return Vector2.INF
		d = d.normalized() * 0.93
	return size * 0.5 + d * size.x * 0.5


func _dessiner() -> void:
	var m := size * 0.5
	var r := size.x * 0.5
	# En mer, les îles sans photo sont de simples disques.
	var rond := PackedVector2Array()
	for i in 40:
		rond.append(m + Vector2.from_angle(TAU * i / 40.0) * (r - 2.0))
	for id: String in Iles.connues() if get_tree().get_first_node_in_group("sous_terre") == null else []:
		var f: Dictionary = Iles.ILES[id]
		var d: Vector2 = f["position"] - Vector2(centre.x, centre.z)
		if vues.has(id) or d.length() > f["rayon"] + portee:
			continue
		var cote := PackedVector2Array()
		for i in 32:
			cote.append(m + (d + Vector2.from_angle(TAU * i / 32.0) * f["rayon"]).rotated(-angle) / portee * r)
		for morceau in Geometry2D.intersect_polygons(cote, rond):
			_marques.draw_colored_polygon(morceau, f["couleur"].darkened(0.15))
	for p in _points:
		if is_instance_valid(p["noeud"]) and p["noeud"].is_inside_tree():
			_marque(p["genre"], _place(p["noeud"].global_position), p["noeud"])
	var bateau := get_tree().get_first_node_in_group("barque_joueur") as Node3D
	if bateau and bateau.pilote == null and GameState.bateau_debloque:
		_marque("bateau", _place(bateau.global_position), bateau)
	for mission in Reperes.missions(get_tree(), centre):
		var o := _place(mission["position"], true)
		_marques.draw_circle(o, 6.5, Color(0.05, 0.05, 0.08))
		_marques.draw_circle(o, 5.0, mission["couleur"])
		if mission["finie"]:
			_lettre(o, "?", Color(0.05, 0.05, 0.08))
	if GameState.a_un_objectif:
		var o := _place(GameState.objectif, true)
		for t in [[9.5, Color(0.1, 0.06, 0.02)], [7.0, OBJECTIF]]:
			_marques.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -t[0]), o + Vector2(t[0], 0), o + Vector2(0, t[0]), o + Vector2(-t[0], 0)]), t[1])
	# Le joueur : une flèche tournée comme lui.
	var qui := _suivi()
	if qui:
		var corps: Node3D = qui.corps if qui.get("corps") is Node3D else qui
		var face := -corps.global_basis.z
		var cap := atan2(face.x, -face.z) - angle
		for t in [[1.35, Color(0.08, 0.05, 0.03)], [1.0, Color.WHITE]]:
			var fleche := PackedVector2Array()
			for q in [Vector2(0, -10), Vector2(7, 7), Vector2(0, 3), Vector2(-7, 7)]:
				fleche.append(m + (q * t[0]).rotated(cap))
			_marques.draw_colored_polygon(fleche, t[1])
	# Le cadre et le nord.
	_marques.draw_arc(m, r - 1.0, 0, TAU, 72, Color(0.1, 0.06, 0.03, 0.9), 7.0, true)
	_marques.draw_arc(m, r - 1.0, 0, TAU, 72, OR, 3.0, true)
	var nord := m + Vector2(0, -r + 1.0).rotated(-angle)
	_marques.draw_circle(nord, 10.0, Color(0.1, 0.06, 0.03))
	_lettre(nord, "N", Color(1.0, 0.5, 0.4), 15)


func _marque(genre: String, o: Vector2, noeud: Node3D) -> void:
	if o == Vector2.INF:
		return
	var noir := Color(0.05, 0.04, 0.05)
	match genre:
		"ennemi":
			if noeud.is_in_group("ennemi"):
				_marques.draw_circle(o, 4.5, noir)
				_marques.draw_circle(o, 3.2, Color(1.0, 0.25, 0.2))
		"navire":
			_marques.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(7, 6), o + Vector2(-7, 6)]), Color(1.0, 0.25, 0.2))
		"a_prendre":
			_marques.draw_circle(o, 8.0, noir)
			_marques.draw_circle(o, 6.6, Color(1.0, 0.85, 0.3))
			_lettre(o, "!", noir)
		"marchand":
			_marques.draw_circle(o, 6.0, noir)
			_marques.draw_circle(o, 4.6, Color(0.95, 0.72, 0.25))
			_marques.draw_circle(o, 2.2, Color(0.6, 0.38, 0.1))
		"bateau":
			_marques.draw_colored_polygon(PackedVector2Array([o + Vector2(-9, 2), o + Vector2(9, 2), o + Vector2(5, 7), o + Vector2(-5, 7)]), Color(0.5, 0.3, 0.16))
			_marques.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -9), o + Vector2(7, 0), o + Vector2(0, 0)]), Color(0.97, 0.94, 0.86))
		"filon":
			if noeud.visible:
				_marques.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -5), o + Vector2(4.5, 0), o + Vector2(0, 5), o + Vector2(-4.5, 0)]), noir)
				_marques.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -3.6), o + Vector2(3.2, 0), o + Vector2(0, 3.6), o + Vector2(-3.2, 0)]), Color(0.55, 0.85, 1.0))
		"grotte":
			_marques.draw_circle(o, 8.0, Color(0.75, 0.72, 0.66))
			_marques.draw_circle(o + Vector2(0, 1), 5.6, noir)
			_marques.draw_rect(Rect2(o + Vector2(-5.6, 1), Vector2(11.2, 5)), noir)
		"drapeau":
			_marques.draw_line(o + Vector2(-3, 8), o + Vector2(-3, -9), noir, 3.0)
			_marques.draw_colored_polygon(PackedVector2Array([o + Vector2(-2, -9), o + Vector2(9, -5), o + Vector2(-2, -1)]),
				Color(0.95, 0.3, 0.25) if noeud.get("hisse") else Color(0.6, 0.6, 0.6))


func _lettre(o: Vector2, texte: String, couleur: Color, taille := 13) -> void:
	_marques.draw_string(_police, o + Vector2(-10, taille * 0.36), texte, HORIZONTAL_ALIGNMENT_CENTER, 20, taille, couleur)
