extends CanvasLayer
## Carte du monde (touche M) : les mers, les îles (scripts/iles.gd), le joueur, le bateau et l'objectif.
## Survoler une île affiche sa fiche ; cliquer fixe le cap (objectif de la boussole).
## Elle note aussi les îles visitées (drapeaux « visite_<id> »), même fermée.

const Iles := preload("res://scripts/iles.gd")
const DEMI_MONDE := 600.0

var fond: ColorRect
var zone: Control
var titre: Label
var infos: Label
var description: Label
var dangers: Label
var etat: Label
var survolee := ""
var _attente := 0.0


func _ready() -> void:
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
	aide.text = "Survole une île pour la décrire · Clic : fixer le cap · M ou Échap : fermer"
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
	var cote := minf(taille.y - 60.0, taille.x - 420.0)
	zone.size = Vector2(cote, cote)
	var panneau: Control = fond.get_node("Fiche")
	panneau.position = Vector2(cote + 60.0, 40.0)
	panneau.custom_minimum_size = Vector2(taille.x - cote - 100.0, 0)
	panneau.size = panneau.custom_minimum_size


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"carte"):
		get_viewport().set_input_as_handled()
		if fond.visible:
			fermer()
		elif not get_tree().paused and not GameState.en_dialogue:
			ouvrir()
	elif fond.visible and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		fermer()


func ouvrir() -> void:
	fond.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	zone.queue_redraw()


func fermer() -> void:
	fond.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Note les îles où le joueur met le pied (vérifié deux fois par seconde).
func _process(delta: float) -> void:
	_attente -= delta
	if _attente > 0.0 or get_tree().paused:
		return
	_attente = 0.5
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null or not joueur.is_visible_in_tree():
		return
	var p := Vector2(joueur.global_position.x, joueur.global_position.z)
	for id in Iles.ILES:
		var ile: Dictionary = Iles.ILES[id]
		if not GameState.drapeaux.get("visite_" + id, false) and p.distance_to(ile["position"]) < ile["rayon"] + 2.0:
			GameState.drapeaux["visite_" + id] = true
			if id == "depart":
				continue
			GameState.afficher_message("Tu découvres %s (%s) ! Elle est notée sur ta carte (M)." % [ile["nom"], ile["mer"]])
			GameState.gagner_xp(20 * int(ile["niveau"]))
			GameState.sauvegarder(true)


func _vers_carte(p: Vector2) -> Vector2:
	return (p + Vector2(DEMI_MONDE, DEMI_MONDE)) / (2.0 * DEMI_MONDE) * zone.size.x


func _dessiner() -> void:
	var police := zone.get_theme_default_font()
	var c := zone.size.x
	var echelle := c / (2.0 * DEMI_MONDE)
	zone.draw_rect(Rect2(Vector2.ZERO, zone.size), Color(0.1, 0.27, 0.42))
	for mer in Iles.MERS:
		var centre := _vers_carte(mer["centre"])
		var couleur: Color = mer["couleur"]
		for i in 4:
			zone.draw_circle(centre, (200.0 - i * 40.0) * echelle, Color(couleur, 0.05))
	var quadrillage := Color(1, 1, 1, 0.06)
	for i in range(1, 12):
		var x := i * c / 12.0
		zone.draw_line(Vector2(x, 0), Vector2(x, c), quadrillage)
		zone.draw_line(Vector2(0, x), Vector2(c, x), quadrillage)
	for mer in Iles.MERS:
		var centre := _vers_carte(mer["centre"]) + Vector2(0, 70.0 * echelle)
		_texte(police, mer["nom"], centre, 15, Color(1, 1, 1, 0.35))
	zone.draw_rect(Rect2(Vector2.ZERO, zone.size), Color(0.85, 0.7, 0.45), false, 3.0)
	_texte(police, "N", Vector2(c * 0.5, 22), 20, Color(1.0, 0.4, 0.35))
	for id in Iles.ILES:
		var ile: Dictionary = Iles.ILES[id]
		var p := _vers_carte(ile["position"])
		var r := maxf(ile["rayon"] * echelle, 6.0)
		var visitee: bool = GameState.drapeaux.get("visite_" + id, false)
		zone.draw_circle(p, r + 3.0, Color(0.95, 0.88, 0.65))
		zone.draw_circle(p, r, ile["couleur"] if visitee else Color(ile["couleur"], 0.55))
		if id == survolee:
			zone.draw_arc(p, r + 7.0, 0, TAU, 32, Color.WHITE, 2.0)
		var nom: String = ile["nom"] if visitee else ile["nom"] + " ?"
		_texte(police, nom, p + Vector2(0, r + 18.0), 14, Color.WHITE if visitee else Color(0.8, 0.8, 0.8))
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


func _texte(police: Font, texte: String, centre: Vector2, taille: int, couleur: Color) -> void:
	var largeur := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	zone.draw_string_outline(police, centre - Vector2(largeur * 0.5, 0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1,
		taille, 4, Color(0, 0, 0, 0.7))
	zone.draw_string(police, centre - Vector2(largeur * 0.5, 0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


func _ile_sous(p: Vector2) -> String:
	var echelle := zone.size.x / (2.0 * DEMI_MONDE)
	for id in Iles.ILES:
		var ile: Dictionary = Iles.ILES[id]
		if p.distance_to(_vers_carte(ile["position"])) < maxf(ile["rayon"] * echelle, 6.0) + 10.0:
			return id
	return ""


func _clic_zone(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var id := _ile_sous(event.position)
		if id != survolee:
			survolee = id
			_remplir_fiche(id)
			zone.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and survolee != "":
		var ile: Dictionary = Iles.ILES[survolee]
		GameState.definir_objectif(Vector3(ile["position"].x, 0.0, ile["position"].y))
		GameState.afficher_message("Cap sur %s !" % ile["nom"])
		zone.queue_redraw()


func _remplir_fiche(id: String) -> void:
	if id == "":
		titre.text = "Carte du monde"
		infos.text = "%d îles connues · %d visitées · ta prime : %d or (%s)" % [Iles.ILES.size(), _nombre_visitees(),
			GameState.prime, GameState.rang_prime()]
		description.text = "Les mers sont de plus en plus dangereuses à mesure qu'on s'éloigne de l'Île du Départ. Regarde le niveau conseillé avant de lever l'ancre !"
		dangers.text = ""
		etat.text = ""
		return
	var ile: Dictionary = Iles.ILES[id]
	var visitee: bool = GameState.drapeaux.get("visite_" + id, false)
	titre.text = ile["nom"]
	infos.text = "%s · niveau conseillé %d · à %d m" % [ile["mer"], ile["niveau"], _distance(ile)]
	description.text = ile["description"]
	dangers.text = "Dangers : " + ile["dangers"]
	etat.text = "✔ Déjà visitée" if visitee else "Pas encore visitée"
	etat.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if visitee else Color(0.8, 0.8, 0.8))


func _distance(ile: Dictionary) -> int:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null:
		return 0
	return int(Vector2(joueur.global_position.x, joueur.global_position.z).distance_to(ile["position"]))


func _nombre_visitees() -> int:
	var n := 0
	for id in Iles.ILES:
		if GameState.drapeaux.get("visite_" + id, false):
			n += 1
	return n
