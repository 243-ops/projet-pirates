extends CanvasLayer
## Carte du monde (touche M) : les mers, les îles (scripts/iles.gd), le joueur, le bateau et l'objectif.
## Survoler une île affiche sa fiche ; cliquer fixe le cap (objectif de la boussole).
## Elle note aussi les îles visitées (drapeaux « visite_<id> »), même fermée.

const Manette = preload("res://scripts/manette.gd")
const Iles := preload("res://scripts/iles.gd")
## Tout le monde connu, en mètres (x, z).
const MONDE: Rect2 = Iles.MONDE
const VueDuCiel = preload("res://scripts/vue_du_ciel.gd")
const Royaumes := preload("res://scripts/royaumes.gd")

var fond: ColorRect
var zone: Control
var titre: Label
var infos: Label
var description: Label
var dangers: Label
var etat: Label
var survolee := ""
var _attente := 0.0
## Royaume → le pays peint vu du ciel.
var _vignettes := {}
var _lieu := ""
## Viseur déplacé au stick quand on joue à la manette.
var viseur := Vector2.ZERO


var _gouverner := Button.new()
var _propose: Node
var _pointe := Vector2.ZERO


func _ready() -> void:
	add_to_group("carte")
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	fond = ColorRect.new()
	fond.color = Color(0.03, 0.05, 0.08, 0.85)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.hide()
	add_child(fond)
	zone = Control.new()
	zone.position = Vector2(30, 30)
	zone.mouse_filter = Control.MOUSE_FILTER_STOP
	zone.draw.connect(_dessiner)
	zone.gui_input.connect(_clic_zone)
	fond.add_child(zone)
	var panneau := PanelContainer.new()
	panneau.name = "Fiche"
	fond.add_child(panneau)
	var lignes := VBoxContainer.new()
	lignes.add_theme_constant_override("separation", 10)
	panneau.add_child(lignes)
	titre = _label(lignes, 26, Color(1.0, 0.85, 0.45))
	infos = _label(lignes, 15, Color(0.75, 0.85, 0.95))
	description = _label(lignes, 16, Color.WHITE)
	dangers = _label(lignes, 15, Color(1.0, 0.6, 0.5))
	etat = _label(lignes, 15, Color(0.6, 1.0, 0.6))
	var aide := _label(lignes, 13, Color(0.7, 0.7, 0.7))
	Manette.ecrire(aide, "Survole une île pour la décrire · Clic : fixer le cap · M ou Échap : fermer")
	_gouverner.name = "Gouverner"
	_gouverner.focus_mode = Control.FOCUS_NONE
	_gouverner.pressed.connect(_ouvrir_la_table)
	_gouverner.hide()
	lignes.add_child(_gouverner)
	_remplir_fiche("")
	get_viewport().size_changed.connect(_placer)
	_placer()


func _label(parent: Control, taille: int, couleur: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	parent.add_child(l)
	return l


func _placer() -> void:
	var taille := get_viewport().get_visible_rect().size
	var fiche := clampf(taille.x * 0.24, 260.0, 380.0)
	var e := minf((taille.y - 60.0) / MONDE.size.y, (taille.x - fiche - 90.0) / MONDE.size.x)
	zone.size = MONDE.size * e
	zone.position = Vector2(30, (taille.y - zone.size.y) * 0.5)
	var panneau: Control = fond.get_node("Fiche")
	panneau.position = Vector2(zone.size.x + 60.0, zone.position.y)
	panneau.custom_minimum_size = Vector2(taille.x - zone.size.x - 90.0, 0)
	panneau.size = panneau.custom_minimum_size


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"carte"):
		get_viewport().set_input_as_handled()
		if fond.visible:
			fermer()
		elif not get_tree().paused and not GameState.en_dialogue:
			ouvrir()
	elif fond.visible and (event.is_action_pressed(&"pause") or Manette.est_retour(event)):
		get_viewport().set_input_as_handled()
		fermer()
	elif fond.visible and _gouverner.visible and event.is_pressed() and (event is InputEventKey and event.keycode == KEY_G or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		_ouvrir_la_table()
	elif fond.visible and event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == JOY_BUTTON_A:
			_fixer_le_cap()
		elif event.is_action_pressed(&"interagir"):
			_voyager()
	elif fond.visible and event.is_action_pressed(&"interagir"):
		get_viewport().set_input_as_handled()
		_voyager()


## Le royaume que l'on peut gouverner de loin : sa volière est bâtie (scripts/regne.gd). S'il y en a plusieurs, le plus proche de ce que l'on montre.
func _regne_a_portee() -> Node:
	var trouve: Node = null
	var proche := INF
	for r in get_tree().get_nodes_in_group("regne"):
		if not r.actif() or not r.bati("voliere"):
			continue
		var ou: Vector2 = Iles.ILES[r.id]["position"]
		var d := _vers_carte(ou).distance_to(_pointe)
		if d < proche:
			proche = d
			trouve = r
	return trouve


func _proposer_de_gouverner() -> void:
	var r := _regne_a_portee()
	_gouverner.visible = r != null
	if r and r != _propose:
		Manette.ecrire(_gouverner, "G : gouverner %s" % r.R.NOM, "{Y} : gouverner %s" % r.R.NOM)
	_propose = r


func _ouvrir_la_table() -> void:
	var r := _regne_a_portee()
	if r:
		fermer()
		get_tree().current_scene.ouvrir_table(r.id)


func ouvrir() -> void:
	fond.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur:
		viseur = _vers_carte(Vector2(joueur.global_position.x, joueur.global_position.z)).clamp(Vector2.ZERO, zone.size)
		_pointe = viseur
	_proposer_de_gouverner()
	zone.queue_redraw()


## Le stick gauche (ou la croix) promène le viseur ; il ralentit sur les îles pour les attraper facilement.
func _promener_viseur(delta: float) -> void:
	var s := Vector2(Manette.axe(JOY_AXIS_LEFT_X), Manette.axe(JOY_AXIS_LEFT_Y))
	for b in [[JOY_BUTTON_DPAD_LEFT, Vector2.LEFT], [JOY_BUTTON_DPAD_RIGHT, Vector2.RIGHT], [JOY_BUTTON_DPAD_UP, Vector2.UP], [JOY_BUTTON_DPAD_DOWN, Vector2.DOWN]]:
		if Input.is_joy_button_pressed(Manette.appareil, b[0]):
			s += b[1] * 0.7
	if s.length() < 0.2:
		return
	viseur = (viseur + s.limit_length() * zone.size.x * (0.22 if survolee != "" else 0.5) * delta).clamp(Vector2.ZERO, zone.size)
	_survoler(viseur)
	zone.queue_redraw()


func fermer() -> void:
	fond.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Note les îles où le joueur met le pied (vérifié deux fois par seconde).
func _process(delta: float) -> void:
	if fond.visible:
		for id: String in Royaumes.DONNEES:
			if not _vignettes.has(id):
				var peinte := VueDuCiel.royaume(get_parent().get_node_or_null("Ile_" + id))
				if peinte:
					_vignettes[id] = peinte
					zone.queue_redraw()
	if fond.visible and Manette.active:
		_promener_viseur(delta)
	_attente -= delta
	if _attente > 0.0 or get_tree().paused:
		return
	_attente = 0.5
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or not joueur.is_visible_in_tree():
		return
	var p := Vector2(joueur.global_position.x, joueur.global_position.z)
	for id in Iles.connues():
		var ile: Dictionary = Iles.ILES[id]
		if not GameState.drapeaux.get("visite_" + id, false) and _sur(id, ile, joueur.global_position):
			GameState.drapeaux["visite_" + id] = true
			if id == "depart":
				continue
			GameState.afficher_message("Tu découvres %s (%s) ! Elle est notée sur ta carte (M)." % [ile["nom"], ile["mer"]])
			GameState.gagner_xp(20 * int(ile["niveau"]))
			GameState.sauvegarder(true)


func _sur(id: String, ile: Dictionary, p: Vector3) -> bool:
	if ile["theme"] == "royaume":
		var n := get_parent().get_node_or_null("Ile_" + id)
		return n != null and n.distance_a_la_cote(p) < 2.0
	return Vector2(p.x, p.z).distance_to(ile["position"]) < ile["rayon"] + 2.0


func _echelle() -> float:
	return zone.size.x / MONDE.size.x


func _vers_carte(p: Vector2) -> Vector2:
	return (p - MONDE.position) * _echelle()


## Le lieu du royaume sous la souris.
func _lieu_sous(p: Vector2, id: String) -> String:
	var lieux: Dictionary = Royaumes.DONNEES[id].LIEUX
	for cle in lieux:
		if p.distance_to(_vers_carte(Iles.ILES[id]["position"] + lieux[cle]["centre"])) < 11.0:
			return cle
	return ""


func _dessiner() -> void:
	var police := zone.get_theme_default_font()
	var c := zone.size.x
	var echelle := _echelle()
	zone.draw_rect(Rect2(Vector2.ZERO, zone.size), Color(0.1, 0.27, 0.42))
	for mer in Iles.MERS:
		var centre := _vers_carte(mer["centre"])
		var couleur: Color = mer["couleur"]
		for i in 4:
			zone.draw_circle(centre, mer.get("rayon", 200.0) * (1.0 - i * 0.2) * echelle, Color(couleur, 0.05))
	var quadrillage := Color(1, 1, 1, 0.06)
	for i in range(1, 24):
		zone.draw_line(Vector2(i * 100.0 * echelle, 0), Vector2(i * 100.0 * echelle, zone.size.y), quadrillage)
		if i < 22:
			zone.draw_line(Vector2(0, i * 100.0 * echelle), Vector2(c, i * 100.0 * echelle), quadrillage)
	for mer in Iles.MERS:
		var centre := _vers_carte(mer["centre"]) + Vector2(0, (mer["rayon"] - 30.0 if mer.has("rayon") else 85.0) * echelle)
		_texte(police, mer["nom"], centre, 13, Color(1, 1, 1, 0.35))
	zone.draw_rect(Rect2(Vector2.ZERO, zone.size), Color(0.85, 0.7, 0.45), false, 3.0)
	_texte(police, "N", Vector2(c * 0.5, 22), 20, Color(1.0, 0.4, 0.35))
	for id in Iles.connues():
		var ile: Dictionary = Iles.ILES[id]
		var p := _vers_carte(ile["position"])
		var r := maxf(ile["rayon"] * echelle, 6.0)
		var visitee: bool = GameState.drapeaux.get("visite_" + id, false)
		if _vignettes.has(id):
			var cote: float = VueDuCiel.DEMI * echelle
			zone.draw_texture_rect(_vignettes[id], Rect2(p - Vector2(cote, cote), Vector2(cote, cote) * 2.0), false, Color.WHITE if visitee else Color(0.75, 0.72, 0.66, 0.8))
			_texte(police, ile["nom"] if visitee else ile["nom"] + " ?", p - Vector2(0, cote + 4.0), 17, Color(1.0, 0.92, 0.7))
			var donnees: GDScript = Royaumes.DONNEES[id]
			for cle in donnees.LIEUX if visitee else {}:
				var l: Vector2 = _vers_carte(ile["position"] + donnees.LIEUX[cle]["centre"])
				zone.draw_circle(l, 4.5 if cle == _lieu and id == survolee else 3.0, Color(0.15, 0.08, 0.05))
				zone.draw_circle(l, 3.0 if cle == _lieu and id == survolee else 1.8, Color(1.0, 0.85, 0.45))
				if cle not in donnees.SANS_NOM:
					_texte(police, donnees.LIEUX[cle].get("court", donnees.LIEUX[cle]["nom"]), l - Vector2(0, 7), 11, Color(1, 0.97, 0.9))
			continue
		zone.draw_circle(p, r + 3.0, Color(0.95, 0.88, 0.65))
		zone.draw_circle(p, r, ile["couleur"] if visitee else Color(ile["couleur"], 0.55))
		if id == survolee:
			zone.draw_arc(p, r + 7.0, 0, TAU, 32, Color.WHITE, 2.0)
		var nom: String = ile["nom"] if visitee else ile["nom"] + " ?"
		if GameState.drapeaux.get("chef_" + id, false):
			# Une île délivrée : un petit fanion rouge.
			var f := p + Vector2(0, -r)
			zone.draw_line(f + Vector2(0, 4), f + Vector2(0, -15), Color(0.2, 0.12, 0.08), 2.0, true)
			zone.draw_colored_polygon(PackedVector2Array([f + Vector2(1, -15), f + Vector2(14, -11), f + Vector2(1, -6)]), Color(0.85, 0.16, 0.12))
		_texte(police, nom, p + Vector2(0, r + 15.0), 12, Color.WHITE if visitee else Color(0.8, 0.8, 0.8))
	if GameState.a_un_objectif:
		var o := _vers_carte(Vector2(GameState.objectif.x, GameState.objectif.z))
		zone.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(7, 0), o + Vector2(0, 8),
			o + Vector2(-7, 0)]), Color(1.0, 0.85, 0.2))
	var bateau := get_tree().get_first_node_in_group("barque_joueur") as Node3D
	if bateau:
		var b := _vers_carte(Vector2(bateau.global_position.x, bateau.global_position.z))
		zone.draw_circle(b, 5.0, Color(0.55, 0.35, 0.2))
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur and joueur.is_visible_in_tree():
		var j := _vers_carte(Vector2(joueur.global_position.x, joueur.global_position.z))
		zone.draw_circle(j, 7.0, Color.WHITE)
		zone.draw_circle(j, 5.0, Color(0.9, 0.2, 0.2))
		_texte(police, "Toi", j + Vector2(0, -12), 13, Color.WHITE)
	if Manette.active:
		for t in [[5.0, Color(0, 0, 0, 0.6)], [2.5, Color(1.0, 0.92, 0.6)]]:
			zone.draw_arc(viseur, 13.0, 0, TAU, 32, t[1], t[0], true)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				zone.draw_line(viseur + d * 8.0, viseur + d * 19.0, t[1], t[0])


func _texte(police: Font, texte: String, centre: Vector2, taille: int, couleur: Color) -> void:
	var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	zone.draw_string_outline(police, centre - Vector2(largeur * 0.5, 0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1,
		taille, 4, Color(0, 0, 0, 0.7))
	zone.draw_string(police, centre - Vector2(largeur * 0.5, 0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


func _ile_sous(p: Vector2) -> String:
	var echelle := _echelle()
	for id in Iles.connues():
		var ile: Dictionary = Iles.ILES[id]
		if p.distance_to(_vers_carte(ile["position"])) < maxf(ile["rayon"] * echelle, 6.0) + 10.0:
			return id
	return ""


func _clic_zone(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_survoler(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_fixer_le_cap()


func _survoler(p: Vector2) -> void:
	_pointe = p
	_proposer_de_gouverner()
	var id := _ile_sous(p)
	var lieu := _lieu_sous(p, id) if Royaumes.DONNEES.has(id) and GameState.drapeaux.get("visite_" + id, false) else ""
	if id != survolee or lieu != _lieu:
		survolee = id
		_lieu = lieu
		_remplir_fiche(id)
		zone.queue_redraw()


func _fixer_le_cap() -> void:
	if survolee != "":
		var ile: Dictionary = Iles.ILES[survolee]
		var but: Vector2 = ile["position"]
		var nom: String = ile["nom"]
		if _lieu != "":
			but += Royaumes.DONNEES[survolee].LIEUX[_lieu]["centre"]
			nom = Royaumes.DONNEES[survolee].LIEUX[_lieu]["nom"]
		elif ile["theme"] == "royaume":
			but += Royaumes.DONNEES[survolee].PONTON["zone"].get_center()  # le port, plutôt que le milieu des terres
		GameState.definir_objectif(Vector3(but.x, 0.0, but.y))
		GameState.afficher_message("Cap sur %s !" % nom)
		zone.queue_redraw()


## Voyage automatique vers l'île survolée, si son drapeau est hissé.
func _voyager() -> void:
	var voyage := get_tree().get_first_node_in_group("voyage")
	if survolee == "" or voyage == null:
		return
	if voyage.empechement(survolee) == "":
		fermer()
		voyage.partir(survolee)


func _remplir_fiche(id: String) -> void:
	if id == "":
		titre.text = "Carte du monde"
		infos.text = "%d îles connues · %d visitées" % [Iles.connues().size(), _nombre_visitees()]
		description.text = "Les mers sont de plus en plus dangereuses à mesure qu'on s'éloigne de l'Île du Départ. Regarde le niveau conseillé avant de lever l'ancre !"
		dangers.text = ""
		etat.text = ""
		return
	var ile: Dictionary = Iles.ILES[id]
	var visitee: bool = GameState.drapeaux.get("visite_" + id, false)
	titre.text = ile["nom"]
	infos.text = "%s · niveau conseillé %d · à %d m" % [ile["mer"], ile["niveau"], _distance(ile)]
	description.text = ile["description"]
	if _lieu != "":
		titre.text = Royaumes.DONNEES[survolee].LIEUX[_lieu]["nom"]
		infos.text = ile["nom"]
	dangers.text = "Dangers : " + ile["dangers"]
	var voyage := get_tree().get_first_node_in_group("voyage")
	var raison: String = voyage.empechement(id) if voyage else ""
	Manette.ecrire(etat, "Pas encore visitée" if not visitee else "✔ Drapeau hissé\nE : voyager jusqu'ici" if raison == "" else "✔ Drapeau hissé\n%s" % raison)
	etat.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if visitee else Color(0.8, 0.8, 0.8))


func _distance(ile: Dictionary) -> int:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null:
		return 0
	return int(Vector2(joueur.global_position.x, joueur.global_position.z).distance_to(ile["position"]))


func _nombre_visitees() -> int:
	var n := 0
	for id in Iles.connues():
		if GameState.drapeaux.get("visite_" + id, false):
			n += 1
	return n
