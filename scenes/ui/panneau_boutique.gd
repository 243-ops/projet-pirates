extends CanvasLayer
## Le comptoir de tous les marchands : rayons à gauche, essayage au milieu, prix et statistiques dessous.
## Le vendeur fournit : nom, phrase(), rayons() → [{nom, articles}], acheter(article) et utiliser(article) → message,
## apercu(article) → { "tenue": objets portés } ou { "objet": Node3D }.
## Un article = { id, nom, detail, prix, etat } ; etat : "" (à vendre), "a_toi", "porte" ou "ferme".

signal termine

const Manette := preload("res://scripts/manette.gd")
const Apparence := preload("res://scripts/apparence.gd")
const Objets := preload("res://scripts/objets.gd")
const DORE := Color(1.0, 0.86, 0.55)
const ETATS := {"a_toi": "à toi", "porte": "porté", "ferme": "—"}

var vendeur: Node
var rayons: Array = []
var rayon := 0
var choisi: Dictionary = {}
var fond := Control.new()
var barre := HBoxContainer.new()
var liste := VBoxContainer.new()
var defilement := ScrollContainer.new()
var bourse := Label.new()
var parole := Label.new()
var nom := Label.new()
var detail := RichTextLabel.new()
var bouton := Button.new()
var vue := SubViewport.new()
var plateau := Node3D.new()
var mannequin: Node3D
var _objet: Node3D
var _montre := ""
var angle := 0.35
var zoom := 0.0
var _parti := false


func _ready() -> void:
	layer = 60
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_construire()
	_installer_vue()
	rayons = vendeur.rayons()
	parole.text = vendeur.phrase()
	_montrer_rayon(0)
	fond.modulate.a = 0.0
	create_tween().tween_property(fond, "modulate:a", 1.0, 0.25)


# --- Interface -------------------------------------------------------------------

func _construire() -> void:
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var voile := ColorRect.new()
	voile.color = Color(0.02, 0.03, 0.05, 0.62)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.add_child(voile)
	var panneau := PanelContainer.new()
	panneau.set_anchors_preset(Control.PRESET_CENTER)
	panneau.custom_minimum_size = Vector2(1120, 640)
	panneau.position = Vector2(-560, -320)
	fond.add_child(panneau)
	var marges := MarginContainer.new()
	for c in ["left", "right", "top", "bottom"]:
		marges.add_theme_constant_override("margin_" + c, 16)
	panneau.add_child(marges)
	var tout := VBoxContainer.new()
	tout.add_theme_constant_override("separation", 8)
	marges.add_child(tout)

	var haut := HBoxContainer.new()
	tout.add_child(haut)
	var titre := Label.new()
	titre.text = vendeur.nom
	titre.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	titre.add_theme_font_size_override("font_size", 32)
	titre.add_theme_color_override("font_color", DORE)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	haut.add_child(titre)
	bourse.add_theme_font_size_override("font_size", 22)
	bourse.add_theme_color_override("font_color", DORE)
	haut.add_child(bourse)
	parole.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parole.add_theme_color_override("font_color", Color(0.86, 0.84, 0.76))
	parole.custom_minimum_size.y = 26
	tout.add_child(parole)
	barre.add_theme_constant_override("separation", 6)
	tout.add_child(barre)

	var milieu := HBoxContainer.new()
	milieu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	milieu.add_theme_constant_override("separation", 14)
	tout.add_child(milieu)
	defilement.custom_minimum_size.x = 440
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.follow_focus = true
	milieu.add_child(defilement)
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_theme_constant_override("separation", 3)
	defilement.add_child(liste)
	var cadre := SubViewportContainer.new()
	cadre.stretch = true
	cadre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cadre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cadre.gui_input.connect(_sur_la_vue)
	cadre.add_child(vue)
	milieu.add_child(cadre)
	var fiche := VBoxContainer.new()
	fiche.custom_minimum_size.x = 260
	milieu.add_child(fiche)
	nom.add_theme_font_size_override("font_size", 22)
	nom.add_theme_color_override("font_color", DORE)
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fiche.add_child(nom)
	detail.bbcode_enabled = true
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fiche.add_child(detail)
	bouton.custom_minimum_size.y = 46
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_valider)
	fiche.add_child(bouton)

	var bas := HBoxContainer.new()
	tout.add_child(bas)
	var aide := Label.new()
	aide.add_theme_font_size_override("font_size", 14)
	aide.modulate = Color(1, 1, 1, 0.7)
	aide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Manette.ecrire(aide, "Clic : acheter ou porter   ·   Glisser : tourner   ·   Molette : approcher",
		"{A} : acheter ou porter   ·   {LB} / {RB} : rayons   ·   Stick droit : tourner, approcher   ·   {B} : partir")
	bas.add_child(aide)
	var sortir := Button.new()
	sortir.text = "Au revoir"
	sortir.pressed.connect(partir)
	bas.add_child(sortir)


func _montrer_rayon(n: int, place := 0) -> void:
	rayon = wrapi(n, 0, maxi(rayons.size(), 1))
	bourse.text = "%d pièces d'or" % GameState.pieces_or
	for b in barre.get_children():
		barre.remove_child(b)
		b.queue_free()
	for i in rayons.size():
		var b := Button.new()
		b.text = rayons[i]["nom"]
		b.toggle_mode = true
		b.button_pressed = i == rayon
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): _montrer_rayon(i))
		barre.add_child(b)
	for l in liste.get_children():
		liste.remove_child(l)
		l.queue_free()
	if rayons.is_empty():
		return
	for a in rayons[rayon]["articles"]:
		var b := Button.new()
		b.custom_minimum_size.y = 40
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "  " + String(a["nom"])
		b.clip_text = true
		var prix := Label.new()
		prix.text = "installé" if a["etat"] == "porte" and a.has("action") else ETATS.get(a["etat"], "%d or" % a["prix"])
		prix.add_theme_font_size_override("font_size", 16)
		prix.add_theme_color_override("font_color", Color(0.55, 0.85, 0.55) if a["etat"] in ["a_toi", "porte"] else
			(DORE if GameState.pieces_or >= int(a["prix"]) else Color(0.9, 0.45, 0.4)))
		prix.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		prix.position.x -= 14
		prix.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		b.add_child(prix)
		b.focus_entered.connect(_choisir.bind(a))
		b.mouse_entered.connect(b.grab_focus)
		b.pressed.connect(func():
			_choisir(a)
			_valider())
		liste.add_child(b)
	if liste.get_child_count() > 0:
		(liste.get_child(clampi(place, 0, liste.get_child_count() - 1)) as Control).grab_focus.call_deferred()


func _choisir(a: Dictionary) -> void:
	if choisi == a and _montre == a["id"]:
		return
	choisi = a
	nom.text = a["nom"]
	detail.text = a["detail"]
	match a["etat"]:
		"": bouton.text = "Acheter · %d or" % a["prix"]
		"a_toi": bouton.text = a.get("action", "Porter")
		"porte": bouton.text = "Installé" if a.has("action") else "Porté"
		_: bouton.text = "Pas maintenant"
	bouton.disabled = a["etat"] in ["porte", "ferme"] or (a["etat"] == "" and GameState.pieces_or < int(a["prix"]))
	_essayer.call_deferred(a)


func _valider() -> void:
	if choisi.is_empty() or _parti:
		return
	var place := maxi(liste.get_children().find(get_viewport().gui_get_focus_owner()), 0)
	var etat: String = choisi["etat"]
	if etat == "" and GameState.pieces_or < int(choisi["prix"]):
		_dire("Il te manque %d pièces d'or." % (int(choisi["prix"]) - GameState.pieces_or))
		return
	if etat == "":
		GameState.ajouter_or(-int(choisi["prix"]))
		GameState.gagner_competence("commerce", 3)
		Sons.jouer("pieces")
		_dire(vendeur.acheter(choisi))
		GameState.sauvegarder(true)
	elif etat == "a_toi":
		_dire(vendeur.utiliser(choisi))
	else:
		return
	rayons = vendeur.rayons()
	_montre = ""
	_montrer_rayon(rayon, place)


func _dire(texte: String) -> void:
	if texte != "":
		parole.text = texte


# --- Essayage --------------------------------------------------------------------

func _installer_vue() -> void:
	vue.own_world_3d = true
	vue.msaa_3d = Viewport.MSAA_4X
	vue.transparent_bg = false
	var ciel := Sky.new()
	var couleurs := ProceduralSkyMaterial.new()
	couleurs.sky_top_color = Color(0.16, 0.13, 0.11)
	couleurs.sky_horizon_color = Color(0.62, 0.46, 0.32)
	couleurs.ground_horizon_color = Color(0.45, 0.32, 0.22)
	couleurs.ground_bottom_color = Color(0.1, 0.07, 0.05)
	couleurs.sun_angle_max = 0.0
	ciel.sky_material = couleurs
	var milieu := Environment.new()
	milieu.background_mode = Environment.BG_COLOR
	milieu.background_color = Color(0.16, 0.135, 0.115)
	milieu.sky = ciel
	milieu.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	milieu.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	milieu.ambient_light_energy = 1.5
	milieu.tonemap_mode = Environment.TONE_MAPPER_ACES
	var monde := WorldEnvironment.new()
	monde.environment = milieu
	vue.add_child(monde)
	for l in [[Vector3(-35, 35, 0), Color(1.0, 0.95, 0.87), 1.25], [Vector3(-15, -150, 0), Color(0.6, 0.75, 1.0), 0.9]]:
		var lampe := DirectionalLight3D.new()
		lampe.rotation_degrees = l[0]
		lampe.light_color = l[1]
		lampe.light_energy = l[2]
		lampe.shadow_enabled = l[2] > 1.0
		vue.add_child(lampe)
	var socle := MeshInstance3D.new()
	var disque := CylinderMesh.new()
	disque.top_radius = 0.75
	disque.bottom_radius = 0.8
	disque.height = 0.08
	disque.material = preload("res://assets/materiaux/bois.tres")
	socle.mesh = disque
	socle.position.y = -0.04
	plateau.add_child(socle)
	vue.add_child(plateau)
	var oeil := Camera3D.new()
	oeil.name = "Oeil"
	oeil.fov = 32.0
	vue.add_child(oeil)
	oeil.make_current()


func _essayer(a: Dictionary) -> void:
	if a != choisi or _montre == a["id"]:
		return
	_montre = a["id"]
	var montre: Dictionary = vendeur.apercu(a)
	if _objet:
		_objet.queue_free()
		_objet = null
	if montre.has("objet"):
		_objet = montre["objet"]
		plateau.add_child(_objet)
		# Toujours de la même taille à l'écran, posé sur le socle.
		var boite := AABB()
		var premier := true
		for mi in _objet.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = _relatif(mi) * mi.get_aabb()
			boite = b if premier else boite.merge(b)
			premier = false
		if not premier:
			var k: float = 1.55 / maxf(boite.size.y, maxf(boite.size.x, boite.size.z))
			_objet.scale *= k
			var c := boite.get_center()
			_objet.position = -Vector3(c.x, boite.position.y, c.z) * k
			_objet.position.y += maxf(0.0, (0.9 - boite.size.y * k) * 0.5)
	if mannequin:
		mannequin.visible = _objet == null
	if _objet:
		return
	if mannequin == null:
		mannequin = preload("res://scripts/personnage_modele.gd").new()
		plateau.add_child(mannequin)
		mannequin.charger(load("res://assets/quaternius/hommes-modulaires/Adventurer.gltf"))
		mannequin.rotation.y = PI
	Apparence.appliquer(mannequin, GameState.apparence, montre.get("tenue", GameState.equipes), Objets)
	mannequin.jouer("Idle")


func _relatif(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p != _objet and p is Node3D:
		t = p.transform * t
		p = p.get_parent()
	return t


func _process(delta: float) -> void:
	var stick := Manette.axe(JOY_AXIS_RIGHT_X)
	if absf(stick) > 0.2:
		angle += stick * delta * 3.0
	elif _objet:
		angle += delta * 0.35
	var haut := Manette.axe(JOY_AXIS_RIGHT_Y)
	if absf(haut) > 0.4:
		zoom = clampf(zoom - haut * delta * 1.5, 0.0, 1.0)
	plateau.rotation.y = angle
	var oeil := vue.get_node("Oeil") as Camera3D
	var h := lerpf(0.93, 1.4, zoom) if _objet == null else 0.75
	oeil.position = Vector3(0, h + 0.18, lerpf(4.1, 1.9, zoom))
	oeil.look_at(Vector3(0, h, 0))


func _sur_la_vue(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		angle += event.relative.x * 0.01
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = minf(zoom + 0.12, 1.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = maxf(zoom - 0.12, 0.0)


func _input(event: InputEvent) -> void:
	var sens := Manette.sens_onglet(event)
	if sens != 0:
		get_viewport().set_input_as_handled()
		_montrer_rayon(rayon + sens)
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		partir()


func partir() -> void:
	if _parti:
		return
	_parti = true
	var t := create_tween()
	t.tween_property(fond, "modulate:a", 0.0, 0.18)
	await t.finished
	termine.emit()
	queue_free()
