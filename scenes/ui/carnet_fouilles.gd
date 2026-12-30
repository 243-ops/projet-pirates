extends VBoxContainer
## L'onglet « Fouilles » : la frise des quatre âges, les pistes à suivre et le mur des théories (deux indices, un fil).

const Fouilles := preload("res://scripts/fouilles.gd")
const Iles := preload("res://scripts/iles.gd")
const Ecran := preload("res://scenes/ui/fouille.gd")
const DORE := Color(1.0, 0.86, 0.55)
const CARTE := Vector2(168, 84)

var _choisi := ""
var _mur: Control
var _reponse: Label
var _cartes := {}


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rafraichir()


func rafraichir() -> void:
	for n in get_children():
		n.queue_free()
	_cartes.clear()
	_choisi = ""
	if int(GameState.drapeaux.get("archeologue", 0)) < 3:
		_ligne("Ce carnet est vide. Une archéologue têtue creuse quelque part à l'est de l'Île du Départ%s." % ("" if GameState.bateau_debloque else ", dit-on… quand les bateaux recommenceront à sortir"), 18)
		return
	_frise()
	_pistes()
	_theories()


func _ligne(texte: String, taille := 16, couleur := Color.WHITE, parent: Node = self) -> Label:
	var l := Label.new()
	l.text = texte
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	parent.add_child(l)
	return l


# --- La frise ----------------------------------------------------------------------------

func _frise() -> void:
	_ligne("%s · %d pages sur %d" % [Fouilles.TITRE, Fouilles.nombre_de_pages(), Fouilles.SITES.size()], 24, DORE)
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 12)
	add_child(rang)
	for k in Fouilles.AGES.size():
		var age: Dictionary = Fouilles.AGES[k]
		var colonne := VBoxContainer.new()
		colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		colonne.size_flags_stretch_ratio = 1.0
		rang.add_child(colonne)
		_ligne(age["nom"], 18, (age["couleur"] as Color).lightened(0.35), colonne)
		var grille := GridContainer.new()
		grille.columns = 2
		colonne.add_child(grille)
		for ile: String in Fouilles.SITES:
			if Fouilles.SITES[ile]["age"] == k:
				grille.add_child(_vignette(ile, age["couleur"]))
		var lues := Fouilles.pages_de(k).size()
		if Fouilles.age_complet(k):
			_ligne(age["bilan"], 14, Color(0.92, 0.88, 0.78), colonne)
			_ligne(age["gain"], 14, DORE, colonne)
		else:
			_ligne("%d page%s sur %d pour comprendre cet âge" % [lues, "s" if lues > 1 else "", Fouilles.PAGES_PAR_AGE], 14, Color(0.75, 0.70, 0.62), colonne)


func _vignette(ile: String, couleur: Color) -> Control:
	var v := ColorRect.new()
	v.custom_minimum_size = Vector2(124, 93)
	if Fouilles.a_la_page(ile):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/ui/fresque_ecran.gdshader")
		m.set_shader_parameter("relief", load("res://assets/textures/fresques/%s.png" % ile))
		m.set_shader_parameter("grain", preload("res://scripts/atelier.gd")._nuages())
		m.set_shader_parameter("terre", _vide())
		m.set_shader_parameter("graines", Ecran.graines(ile))
		m.set_shader_parameter("fissures", 0.7)
		v.material = m
		v.tooltip_text = "%s\n%s" % [Fouilles.SITES[ile]["nom"], Fouilles.SITES[ile]["page"]]
	else:
		v.color = Color(couleur.r, couleur.g, couleur.b, 0.16)
		var l := _ligne("?", 34, Color(couleur.lightened(0.3), 0.7), v)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return v


static var _noir: ImageTexture
static func _vide() -> ImageTexture:
	if _noir == null:
		var i := Image.create(4, 4, false, Image.FORMAT_R8)
		i.fill(Color.BLACK)
		_noir = ImageTexture.create_from_image(i)
	return _noir


# --- Les pistes ----------------------------------------------------------------------------

func _pistes() -> void:
	var reste := Fouilles.SITES.keys().filter(func(i: String) -> bool: return not Fouilles.a_la_page(i))
	if reste.is_empty():
		return
	_ligne("Pistes de Philomène", 20, DORE)
	var connues := Iles.connues()
	for ile: String in reste:
		var rang := HBoxContainer.new()
		rang.add_theme_constant_override("separation", 12)
		add_child(rang)
		_ligne("• " + Fouilles.SITES[ile]["piste"], 16, Color.WHITE, rang)
		if connues.has(ile):
			var b := Button.new()
			b.text = "M'y guider"
			b.pressed.connect(func() -> void:
				get_tree().get_first_node_in_group("fouilles").guider(ile)
				b.text = "Sur la boussole !")
			rang.add_child(b)
	for id: String in Fouilles.PORTES:
		var p: Dictionary = Fouilles.PORTES[id]
		if not Fouilles.etat()["portes"].has(id) and p["signes"].all(func(s: String) -> bool: return Fouilles.signes_connus().has(s)):
			_ligne("• Tu connais maintenant assez de signes pour écrire « %s ». Une porte ancienne attend, sur %s." % [p["phrase"], Iles.ILES[p["ile"]]["nom"]], 16, DORE)


# --- Le mur des théories ---------------------------------------------------------------------

func _theories() -> void:
	_ligne("Le mur des théories", 20, DORE)
	var possibles := Fouilles.fils_possibles().size()
	_reponse = _ligne("Choisis deux indices qui vont ensemble." + (" (Philomène en voit %d à relier.)" % possibles if possibles > 0 else ""), 16, Color(0.86, 0.80, 0.70))
	_mur = Control.new()
	var liste := Fouilles.indices()
	var par_rang := 5
	_mur.custom_minimum_size = Vector2(par_rang * (CARTE.x + 22), ceilf(liste.size() / float(par_rang)) * (CARTE.y + 34) + 20)
	_mur.draw.connect(_dessiner_les_fils)
	add_child(_mur)
	for i in liste.size():
		var id: String = liste[i]
		var b := Button.new()
		b.text = Fouilles.nom_indice(id)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 15)
		var trace := Fouilles.TRACES.has(id)
		for etat in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color(0.62, 0.63, 0.62) if trace else Color(0.84, 0.76, 0.60)
			s.bg_color = s.bg_color.lightened(0.12 if etat == "hover" else 0.0)
			s.border_color = Color(0.75, 0.20, 0.12) if etat in ["focus", "pressed"] else Color(0.35, 0.26, 0.16)
			s.set_border_width_all(3 if etat in ["focus", "pressed"] else 1)
			s.shadow_color = Color(0, 0, 0, 0.45)
			s.shadow_size = 5
			s.shadow_offset = Vector2(2, 4)
			s.set_content_margin_all(8)
			b.add_theme_stylebox_override(etat, s)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Color(0.16, 0.10, 0.06))
		var tour := (absi(hash(id)) % 100) / 100.0
		b.size = CARTE
		b.position = Vector2((i % par_rang) * (CARTE.x + 22) + 8 + tour * 10.0, int(i / float(par_rang)) * (CARTE.y + 34) + 14 + (tour * 14.0))
		b.pivot_offset = CARTE / 2.0
		b.rotation = (tour - 0.5) * 0.09
		b.tooltip_text = Fouilles.TRACES[id]["texte"] if trace else Fouilles.SITES[id]["page"]
		b.pressed.connect(choisir.bind(id))
		_mur.add_child(b)
		_cartes[id] = b
	# Les fils et les épingles passent devant les cartes.
	var devant := Control.new()
	devant.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	devant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	devant.draw.connect(_dessiner_les_fils.bind(devant))
	devant.name = "Fils"
	_mur.add_child(devant)
	for f: String in Fouilles.etat()["fils"]:
		_ligne("%s : %s" % [Fouilles.FILS[f]["titre"], Fouilles.FILS[f]["texte"]], 16)


func choisir(id: String) -> void:
	if _choisi == "" or _choisi == id:
		_choisi = "" if _choisi == id else id
		_reponse.text = "%s… et quoi d'autre ?" % Fouilles.nom_indice(id) if _choisi != "" else "Choisis deux indices qui vont ensemble."
		_mur.get_node("Fils").queue_redraw()
		return
	var fil := Fouilles.fil_entre(_choisi, id)
	if fil != "" and get_tree().get_first_node_in_group("fouilles").relier(_choisi, id):
		rafraichir()
		_reponse.text = "Le fil tient ! « %s »" % Fouilles.FILS[fil]["titre"]
		_reponse.add_theme_color_override("font_color", DORE)
		return
	_reponse.text = "Ces deux-là sont déjà reliés." if fil != "" else "Le fil ne tient pas. « %s » et « %s » n'ont rien à se dire." % [Fouilles.nom_indice(_choisi), Fouilles.nom_indice(id)]
	_choisi = ""
	_mur.get_node("Fils").queue_redraw()


func _dessiner_les_fils(ou: Control = null) -> void:
	if ou == null:
		return
	for f: String in Fouilles.etat()["fils"]:
		var a: Control = _cartes.get(Fouilles.FILS[f]["entre"][0])
		var b: Control = _cartes.get(Fouilles.FILS[f]["entre"][1])
		if a == null or b == null:
			continue
		var p := a.position + Vector2(CARTE.x / 2.0, 7)
		var q := b.position + Vector2(CARTE.x / 2.0, 7)
		var points := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			points.append(p.lerp(q, t) + Vector2(0, sin(PI * t) * (6.0 + p.distance_to(q) * 0.05)))
		ou.draw_polyline(points, Color(0, 0, 0, 0.35), 4.0, true)
		ou.draw_polyline(points, Color(0.78, 0.12, 0.08), 2.2, true)
	for id: String in _cartes:
		var c: Vector2 = _cartes[id].position + Vector2(CARTE.x / 2.0, 7)
		ou.draw_circle(c + Vector2(1, 2), 5.0, Color(0, 0, 0, 0.4))
		ou.draw_circle(c, 5.0, DORE if id == _choisi else Color(0.70, 0.12, 0.08))
		ou.draw_circle(c - Vector2(1.5, 1.5), 1.6, Color(1, 1, 1, 0.6))
