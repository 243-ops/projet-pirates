extends CanvasLayer
## Création du pirate au début d'une nouvelle partie : peuple, visage, allure et nom.
## Le vrai pirate pose sur la plage, devant la mer ; chaque choix se voit tout de suite sur lui.
## Souris (glisser pour tourner, molette pour approcher) ou manette (flèches, A, stick droit).

signal termine

const Manette = preload("res://scripts/manette.gd")
const Peuples := preload("res://scripts/peuples.gd")
const Apparence := preload("res://scripts/apparence.gd")
const ONGLETS := ["Peuple", "Visage", "Allure"]
const DORE := Color(1.0, 0.86, 0.55)

var joueur: Node3D
## Mode « barbier » : le fauteuil où s'asseoir et le prix. Sans fauteuil, c'est la création du pirate.
var fauteuil: Node3D
var prix := 0
var _avant_coupe: Dictionary = {}
var _place := Vector3.ZERO
var _bouton_payer: Button
## Direction de la caméra vue du pirate, et angle qui le met face à elle.
var _vers_camera := Vector3(0, 0, -1)
var _de_face := 0.0
var apparence: Dictionary = {}
var camera := Camera3D.new()
var fond := Control.new()
var contenu := VBoxContainer.new()
var fiche := VBoxContainer.new()
var champ_nom := LineEdit.new()
var boutons_onglets: Array[Button] = []
var boutons_sexe := {}
## Dernière coupe choisie pour chaque sexe : on la retrouve en changeant d'avis.
var _coupes := {"hommes": 0, "femmes": 0}
var onglet := 0
var angle := 0.35
## 0 = en pied, 1 = gros plan sur le visage.
var zoom := 0.0
var zoom_voulu := 0.0
var glisse := false
var parti := false


func _ready() -> void:
	layer = 61
	apparence = Apparence.completer(GameState.apparence) if fauteuil or not GameState.apparence.is_empty() else Apparence.au_hasard()
	_avant_coupe = apparence.duplicate()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	add_child(camera)
	camera.fov = 38.0
	camera.make_current()
	_installer_pirate()
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.gui_input.connect(_sur_le_fond)
	add_child(fond)
	_construire()
	_choisir_onglet(1 if fauteuil else 0)
	_montrer()
	if fauteuil:
		zoom = 1.0
		_focalisables()[0].grab_focus()
	else:
		boutons_onglets[0].grab_focus()
	fond.modulate.a = 0.0
	create_tween().tween_property(fond, "modulate:a", 1.0, 0.5)


## Le jeu est figé : on pose le pirate au sol à la main et on garde ses animations vivantes.
func _installer_pirate() -> void:
	if fauteuil:
		_place = joueur.global_position
		joueur.tete_nue = true
		joueur.global_position = fauteuil.global_position
		joueur.modele.process_mode = Node.PROCESS_MODE_ALWAYS
		joueur.modele.jouer("Assis")
		joueur._montrer_arme(false)
		_vers_camera = fauteuil.global_basis.z.normalized()
		_de_face = atan2(-_vers_camera.x, -_vers_camera.z)
		return
	var espace := joueur.get_world_3d().direct_space_state
	var rayon := PhysicsRayQueryParameters3D.create(joueur.global_position + Vector3.UP * 0.5, joueur.global_position + Vector3.DOWN * 8.0)
	rayon.exclude = [joueur.get_rid()]
	var touche := espace.intersect_ray(rayon)
	if not touche.is_empty():
		joueur.global_position.y = touche["position"].y
	joueur.modele.process_mode = Node.PROCESS_MODE_ALWAYS
	joueur.modele.jouer("Idle")
	# Un léger contre-jour chaud et une lampe de face, comme chez un portraitiste.
	for l in [[Vector3(-1.6, 2.2, -2.2), Color(1.0, 0.9, 0.76), 0.8], [Vector3(1.8, 2.4, 1.6), Color(1.0, 0.8, 0.6), 0.7]]:
		var lampe := OmniLight3D.new()
		lampe.light_color = l[1]
		lampe.light_energy = l[2]
		lampe.omni_range = 6.0
		add_child(lampe)
		lampe.global_position = joueur.global_position + l[0]


func _process(delta: float) -> void:
	var stick := Manette.axe(JOY_AXIS_RIGHT_X)
	if absf(stick) > 0.2:
		angle += stick * delta * 2.5
	var hauteur_stick := Manette.axe(JOY_AXIS_RIGHT_Y)
	if absf(hauteur_stick) > 0.4:
		zoom_voulu = clampf(zoom_voulu - hauteur_stick * delta * 1.5, 0.0, 1.0)
	zoom = lerpf(zoom, zoom_voulu, 1.0 - exp(-6.0 * delta))
	if joueur == null:
		return
	joueur.corps.rotation.y = _de_face + (0.0 if fauteuil else angle)
	# La caméra est au nord du pirate et regarde la mer ; il est décalé vers la droite de l'écran.
	var taille: float = joueur.modele.scale.y
	var pied: Vector3 = joueur.global_position
	var h := (lerpf(1.0, 1.22, zoom) if fauteuil else lerpf(1.0, 1.66, zoom)) * taille
	var recul := lerpf(3.9, 1.5, zoom)
	if fauteuil:
		recul = lerpf(2.6, 1.35, zoom)
	# Dans le fauteuil, c'est la caméra qui tourne autour du client.
	var vers := _vers_camera.rotated(Vector3.UP, clampf(angle, -1.1, 1.1) if fauteuil else 0.0)
	camera.global_position = pied + vers * recul + Vector3.UP * (h + lerpf(0.25, 0.04, zoom))
	camera.look_at(pied + Vector3(0, h, 0))
	# À droite de l'image : le panneau couvre le tiers gauche, la fiche le bord droit.
	camera.h_offset = -recul * 0.045


# --- Interface -------------------------------------------------------------------

func _construire() -> void:
	var colonne := _panneau(Control.PRESET_LEFT_WIDE, 28, 28 + 430)
	var titre := _texte("Au Fil du Rasoir" if fauteuil else "Qui es-tu ?", 38 if fauteuil else 46, DORE)
	titre.add_theme_font_override("font", preload("res://assets/polices/titre.ttf"))
	colonne.add_child(titre)
	# Le sexe d'abord : il change le corps, les coupes proposées et la forme des tenues.
	var sexes := HBoxContainer.new()
	sexes.add_theme_constant_override("separation", 8)
	colonne.add_child(sexes)
	sexes.visible = fauteuil == null
	for corps in Apparence.SEXES:
		var b := Button.new()
		b.text = Apparence.SEXES[corps]
		b.toggle_mode = true
		b.custom_minimum_size.y = 42
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_changer_sexe.bind(corps))
		sexes.add_child(b)
		boutons_sexe[corps] = b
	var barre := HBoxContainer.new()
	barre.add_theme_constant_override("separation", 8)
	colonne.add_child(barre)
	barre.visible = fauteuil == null
	for i in ONGLETS.size():
		var b := Button.new()
		b.text = ONGLETS[i]
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_choisir_onglet.bind(i))
		barre.add_child(b)
		boutons_onglets.append(b)
	contenu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenu.add_theme_constant_override("separation", 9)
	colonne.add_child(contenu)
	var ligne_nom := HBoxContainer.new()
	ligne_nom.add_theme_constant_override("separation", 8)
	ligne_nom.add_child(_texte("Nom", 19))
	champ_nom.max_length = 24
	champ_nom.focus_mode = Control.FOCUS_CLICK # à la manette on resterait coincé dans le texte
	champ_nom.placeholder_text = "Pirate"
	champ_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ_nom.text_changed.connect(func(t: String): apparence["nom"] = t.strip_edges())
	ligne_nom.add_child(champ_nom)
	var autre := Button.new()
	autre.text = "Autre"
	autre.pressed.connect(func():
		apparence["nom"] = Apparence.nom_au_hasard()
		champ_nom.text = apparence["nom"])
	ligne_nom.add_child(autre)
	colonne.add_child(ligne_nom)
	ligne_nom.visible = fauteuil == null
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 8)
	colonne.add_child(bas)
	for b in [["Garder ma tête", _renoncer], ["Payer", _payer]] if fauteuil else [["Au hasard", _hasard], ["Prendre la mer", _valider]]:
		var bouton := Button.new()
		bouton.text = b[0]
		bouton.custom_minimum_size.y = 46
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.pressed.connect(b[1])
		bas.add_child(bouton)
		_bouton_payer = bouton
	if not fauteuil:
		Manette.ecrire(_bouton_payer, "Prendre la mer", "Prendre la mer ({START})")
		# Tout en haut, « haut » mène directement au départ.
		for corps in boutons_sexe:
			boutons_sexe[corps].focus_neighbor_top = boutons_sexe[corps].get_path_to(_bouton_payer)
	# Fiche du peuple, en bas à droite.
	var cadre := PanelContainer.new()
	cadre.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cadre.offset_right = -28
	cadre.offset_left = -28 - 330
	cadre.offset_bottom = -28
	cadre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.add_child(cadre)
	cadre.visible = fauteuil == null
	cadre.add_child(_marges(fiche, 18))
	fiche.add_theme_constant_override("separation", 6)
	var aide := _texte("Glisser : tourner   ·   Molette : approcher", 15, Color(1, 1, 1, 0.75))
	Manette.ecrire(aide, aide.text, "Stick droit : tourner et approcher" + ("" if fauteuil else "   ·   {LB} / {RB} : onglets   ·   {START} : prendre la mer"))
	aide.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	aide.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	aide.offset_right = -28
	aide.offset_top = 24
	aide.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	fond.add_child(aide)


func _panneau(cote: int, gauche: int, droite: int) -> VBoxContainer:
	var cadre := PanelContainer.new()
	cadre.set_anchors_preset(cote)
	cadre.offset_left = gauche
	cadre.offset_right = droite
	cadre.offset_top = 28
	cadre.offset_bottom = -28
	fond.add_child(cadre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	cadre.add_child(_marges(colonne, 20))
	return colonne


func _marges(enfant: Control, n: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + c, n)
	m.add_child(enfant)
	return m


func _texte(t: String, taille := 19, couleur := Color(0.93, 0.92, 0.88)) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	return l


## Options : prendre la mer ; LB / RB : onglet voisin ; B : quitter le fauteuil du barbier sans payer.
func _input(e: InputEvent) -> void:
	if parti:
		return
	if not fauteuil and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		_valider()
		return
	var sens := Manette.sens_onglet(e)
	if sens != 0 and not fauteuil:
		get_viewport().set_input_as_handled()
		_choisir_onglet(wrapi(onglet + sens, 0, boutons_onglets.size()))
		_focalisables()[0].grab_focus()
	elif fauteuil and Manette.est_retour(e):
		get_viewport().set_input_as_handled()
		_renoncer()


func _choisir_onglet(i: int) -> void:
	onglet = i
	zoom_voulu = 1.0 if i == 1 else (0.62 if i == 0 else 0.0)
	for k in boutons_onglets.size():
		boutons_onglets[k].set_pressed_no_signal(k == i)
	_remplir()


## Reconstruit les réglages de l'onglet ; le focus de la manette reste sur le même réglage.
func _remplir() -> void:
	var garde := -1
	var focus := get_viewport().gui_get_focus_owner()
	var liste := _focalisables()
	if focus in liste:
		garde = liste.find(focus)
	for e in contenu.get_children():
		contenu.remove_child(e)
		e.queue_free()
	var p := Peuples.infos(apparence["peuple"])
	match onglet:
		0:
			for id in Peuples.PEUPLES:
				var b := Button.new()
				b.text = Peuples.PEUPLES[id]["nom"]
				b.toggle_mode = true
				b.button_pressed = id == apparence["peuple"]
				b.custom_minimum_size.y = 40
				b.pressed.connect(_changer.bind("peuple", id))
				contenu.add_child(b)
		1:
			var tetes: Array = Apparence.TETES[apparence["corps"]]
			_defileur("Coupe", "tete", tetes.map(func(t): return t["nom"]))
			_defileur("Signe", "marque", Apparence.MARQUES)
			if fauteuil:
				_couleurs("Couleur naturelle", "cheveux", p["cheveux"])
				_couleurs("Teinture", "cheveux", Apparence.TEINTURES, 6)
			else:
				_couleurs("Peau", "peau", p["peaux"])
				_couleurs("Cheveux", "cheveux", p["cheveux"])
				_couleurs("Yeux", "yeux", Apparence.YEUX)
		2:
			_curseur("Taille", "taille")
			_curseur("Carrure", "carrure")
			_couleurs("Chemise", "haut", Apparence.TISSUS)
			_couleurs("Pantalon", "bas", Apparence.TISSUS)
			var note := _texte("Tu débarques presque sans rien : le reste de ta tenue se gagne, s'achète ou se coud.", 16, Color(0.75, 0.78, 0.85))
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			contenu.add_child(note)
	if garde >= 0:
		var nouveaux := _focalisables()
		if garde < nouveaux.size():
			nouveaux[garde].grab_focus()


func _focalisables() -> Array:
	return contenu.find_children("*", "Control", true, false).filter(func(c): return c.focus_mode == Control.FOCUS_ALL)


func _defileur(nom: String, cle: String, valeurs: Array) -> void:
	contenu.add_child(_texte(nom, 17, DORE))
	var ligne := HBoxContainer.new()
	for sens in [-1, 0, 1]:
		if sens == 0:
			var l := _texte(valeurs[apparence[cle]], 20)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ligne.add_child(l)
			continue
		var b := Button.new()
		b.text = "<" if sens < 0 else ">"
		b.custom_minimum_size = Vector2(48, 38)
		b.pressed.connect(func(): _changer(cle, posmod(apparence[cle] + sens, valeurs.size())))
		ligne.add_child(b)
	contenu.add_child(ligne)


func _couleurs(nom: String, cle: String, couleurs: Array, premier := 0) -> void:
	contenu.add_child(_texte(nom, 17, DORE))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	for i in couleurs.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(42, 38)
		b.tooltip_text = "%s %d" % [nom, i + 1]
		var choisi: bool = apparence[cle] == i + premier
		for etat in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new()
			s.bg_color = couleurs[i]
			s.draw_center = etat != "focus"
			s.set_corner_radius_all(8)
			s.set_border_width_all(3 if choisi or etat != "normal" else 1)
			s.border_color = Color.WHITE if etat == "focus" else (DORE if choisi or etat == "hover" else Color(0, 0, 0, 0.6))
			if etat == "focus":
				s.set_expand_margin_all(3)
			b.add_theme_stylebox_override(etat, s)
		b.pressed.connect(_changer.bind(cle, i + premier))
		ligne.add_child(b)
	contenu.add_child(ligne)


func _curseur(nom: String, cle: String) -> void:
	contenu.add_child(_texte(nom, 17, DORE))
	var c := HSlider.new()
	c.min_value = 0.0
	c.max_value = 1.0
	c.step = 0.1
	c.value = apparence[cle]
	c.custom_minimum_size.y = 26
	c.value_changed.connect(func(v: float):
		apparence[cle] = v
		_montrer())
	contenu.add_child(c)


# --- Choix -------------------------------------------------------------------------

func _changer(cle: String, valeur) -> void:
	apparence[cle] = valeur
	apparence = Apparence.completer(apparence)
	_remplir()
	_montrer()


func _changer_sexe(corps: String) -> void:
	_coupes[apparence["corps"]] = apparence["tete"]
	apparence["tete"] = _coupes[corps]
	_changer("corps", corps)


## Tout au hasard, sauf le sexe : c'est un vrai choix.
func _hasard() -> void:
	apparence = Apparence.au_hasard(apparence["corps"])
	_remplir()
	_montrer()


## Applique l'apparence au pirate et met la fiche du peuple à jour.
func _montrer() -> void:
	GameState.apparence = apparence.duplicate()
	GameState.apparence_change.emit()
	for corps in boutons_sexe:
		boutons_sexe[corps].set_pressed_no_signal(corps == apparence["corps"])
	if fauteuil:
		joueur.modele.jouer("Assis")
		joueur._montrer_arme(false)
		var change := apparence != _avant_coupe
		_bouton_payer.text = "Payer %d or" % prix if change else "Rien de changé"
		_bouton_payer.disabled = not change or GameState.pieces_or < prix
		if change and GameState.pieces_or < prix:
			_bouton_payer.text = "Il te faut %d or" % prix
	if not champ_nom.has_focus():
		champ_nom.text = apparence["nom"]
	for e in fiche.get_children():
		fiche.remove_child(e)
		e.queue_free()
	var p := Peuples.infos(apparence["peuple"])
	fiche.add_child(_texte(p["nom"], 28, DORE))
	fiche.add_child(_texte(p["pays"], 16, Color(0.65, 0.8, 0.95)))
	for t in [[p["description"], Color(0.93, 0.92, 0.88)], [p["avantage"], Color(0.62, 0.92, 0.6)]]:
		var l := _texte(t[0], 17, t[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 290
		fiche.add_child(l)


func _sur_le_fond(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			glisse = e.pressed
			if e.pressed and champ_nom.has_focus():
				champ_nom.release_focus()
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_voulu = minf(zoom_voulu + 0.15, 1.0)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_voulu = maxf(zoom_voulu - 0.15, 0.0)
	elif e is InputEventMouseMotion and glisse:
		angle += e.relative.x * 0.01


func _payer() -> void:
	if parti or GameState.pieces_or < prix:
		return
	GameState.ajouter_or(-prix)
	Sons.jouer("pieces")
	GameState.afficher_message("Zacharie souffle sur ses ciseaux : « Voilà une tête qui mérite sa prime. »")
	_valider()
	GameState.sauvegarder.call_deferred(true)


func _renoncer() -> void:
	apparence = _avant_coupe
	_valider()


func _valider() -> void:
	if parti:
		return
	parti = true
	if String(apparence["nom"]).is_empty():
		apparence["nom"] = "Pirate"
	GameState.apparence = Apparence.completer(apparence)
	GameState.apparence_change.emit()
	joueur.modele.process_mode = Node.PROCESS_MODE_INHERIT
	joueur.corps.rotation.y = 0.0
	if fauteuil:
		joueur.tete_nue = false
		joueur.global_position = _place
		GameState.apparence_change.emit()
		joueur._montrer_arme(true)
	var a := create_tween()
	a.tween_property(fond, "modulate:a", 0.0, 0.35)
	a.tween_callback(func():
		termine.emit()
		queue_free())
