extends CanvasLayer
## L'écran du règne (étape 4 de PLAN.md) : on se penche sur la table du royaume. On touche un lieu de la maquette, trois cartes se lèvent,
## on en joue une. En haut ce que le pays possède, en bas à gauche le conseil de la régente, au milieu ceux qui demandent audience.
## Les règles sont dans scripts/regne.gd, les données dans scripts/regnes/<id>.gd. Ouvert par main.gd `ouvrir_table(id)`, jeu en pause.

signal termine

const Manette := preload("res://scripts/manette.gd")
const Icone := preload("res://scenes/ui/icone_regne.gd")
const Maquette := preload("res://scripts/maquette_royaume.gd")
const Modele := preload("res://scripts/personnage_modele.gd")
const TITRE := preload("res://assets/polices/titre.ttf")
const DORE := Color(1.0, 0.86, 0.55)
const GRIS := Color(0.78, 0.77, 0.72)
const ROUGE := Color(1.0, 0.55, 0.45)
const VERT := Color(0.66, 0.92, 0.6)
const ONGLETS := ["Carte", "Découvertes", "Règne"]
const NOMS := {"nourriture": "Nourriture", "or": "Trésor", "savoir": "Savoir", "moral": "Moral", "defense": "Défense"}

var regne: Node
var R: GDScript
var onglet := 0
## Lieu ou voisin choisi ("" = on regarde tout le pays).
var choisi := ""
var maquette: Node3D
var camera := Camera3D.new()
var vue := SubViewport.new()
var fond := Control.new()
var _epingles := {}
var _haut := HBoxContainer.new()
var _barre := HBoxContainer.new()
var _main := VBoxContainer.new()
var _conseil := PanelContainer.new()
var _page := PanelContainer.new()
var _visite := PanelContainer.new()
var _annonce := Label.new()
var _regard := Vector3.ZERO
var _but := Vector3.ZERO
var _recul := 1.0
var _recul_voulu := 1.0
var _parti := false
var _pret := 0


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	R = regne.R
	add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dresser_la_table()
	_dresser_l_ecran()
	_pret = Engine.get_process_frames() + 2
	regne.change.connect(_rafraichir)
	get_viewport().size_changed.connect(_placer)
	_rafraichir()
	_placer()
	fond.modulate.a = 0.0
	create_tween().tween_property(fond, "modulate:a", 1.0, 0.35)
	_recul = 1.5
	if not regne.audience().is_empty():
		await get_tree().create_timer(0.9).timeout
		if not _parti:
			_recevoir()


# --- La table, vue d'en haut ----------------------------------------------------------------

func _dresser_la_table() -> void:
	var cadre := SubViewportContainer.new()
	cadre.stretch = true
	fond.add_child(cadre)
	cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cadre.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_choisir(""))
	vue.own_world_3d = true
	vue.msaa_3d = Viewport.MSAA_4X
	cadre.add_child(vue)
	var milieu := Environment.new()
	milieu.background_mode = Environment.BG_COLOR
	milieu.background_color = Color(0.012, 0.01, 0.01)
	milieu.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	milieu.ambient_light_color = Color(0.5, 0.56, 0.68)
	milieu.ambient_light_energy = 0.35
	milieu.tonemap_mode = Environment.TONE_MAPPER_AGX
	milieu.tonemap_exposure = 1.25
	milieu.ssao_enabled = true
	milieu.ssao_radius = 0.12
	milieu.glow_enabled = true
	milieu.glow_intensity = 0.5
	var monde := WorldEnvironment.new()
	monde.environment = milieu
	vue.add_child(monde)
	vue.add_child(preload("res://scripts/decor_trone.gd").table_seule(load("res://scripts/couronnes/%s.gd" % regne.id).COULEURS))
	maquette = Maquette.creer(regne.id, regne)
	maquette.position.y = 0.915
	vue.add_child(maquette)
	# Le jour d'une fenêtre à gauche, rasant ; une lampe chaude de l'autre côté.
	var jour := SpotLight3D.new()
	jour.position = Vector3(-2.6, 2.7, -1.3)
	jour.spot_range = 7.0
	jour.spot_angle = 34.0
	jour.light_color = Color(1.0, 0.94, 0.83)
	jour.light_energy = 26.0
	jour.shadow_enabled = true
	jour.shadow_blur = 1.2
	vue.add_child(jour)
	jour.look_at_from_position(jour.position, Vector3(0.05, 0.9, 0.05))
	var lampe := OmniLight3D.new()
	lampe.position = Vector3(1.6, 1.9, 1.1)
	lampe.light_color = Color(1.0, 0.62, 0.32)
	lampe.light_energy = 0.9
	lampe.omni_range = 4.0
	vue.add_child(lampe)
	camera.fov = 32.0
	camera.near = 0.05
	camera.attributes = CameraAttributesPractical.new()
	vue.add_child(camera)
	camera.make_current()


func _process(delta: float) -> void:
	_regard = _regard.lerp(_but, 1.0 - exp(-delta * 5.0))
	_recul = lerpf(_recul, _recul_voulu, 1.0 - exp(-delta * 4.0))
	var t := Time.get_ticks_msec() * 0.00012
	var cible := Vector3(0, 0.9, 0.04) + _regard
	camera.look_at_from_position(cible + Vector3(sin(t) * 0.05, 2.75, 2.2) * _recul, cible)
	if fond.size.x < 8.0 or vue.size.x < 8 or not camera.is_inside_tree() or Engine.get_process_frames() < _pret:
		return
	var poses: Array[Rect2] = []
	for l: String in _epingles:
		var e: Control = _epingles[l]
		e.visible = onglet == 0 and not _visite.visible and (choisi == "" or choisi == l)
		var p: Vector3 = e.get_meta("ou")
		var q := camera.unproject_position(p) * fond.size / Vector2(vue.size)
		e.position = (q + (Vector2(-e.size.x * 0.5, 12.0) if e.get_meta("sous", false) else Vector2(-e.size.x * 0.5, -e.size.y - 10.0))).clamp(Vector2(10, 110), fond.size - e.size - Vector2(10, 10))
		if not e.visible:
			continue
		# Deux noms ne se couvrent jamais : le second glisse juste au-dessus ou juste en dessous du premier.
		for r in poses:
			var moi := Rect2(e.position, e.size)
			if moi.intersects(r):
				e.position.y = r.position.y - e.size.y - 3.0 if moi.get_center().y < r.get_center().y else r.end.y + 3.0
		poses.append(Rect2(e.position, e.size))


# --- Ce qui ne bouge pas ----------------------------------------------------------------------

func _dresser_l_ecran() -> void:
	var bandeau := PanelContainer.new()
	bandeau.add_theme_stylebox_override("panel", _boite(Color(0.05, 0.05, 0.07, 0.9), 0, Color(0.8, 0.62, 0.3, 0.6), 8))
	fond.add_child(bandeau)
	bandeau.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_haut.add_theme_constant_override("separation", 22)
	bandeau.add_child(_haut)
	fond.add_child(_barre)
	_barre.add_theme_constant_override("separation", 6)
	_barre.position = Vector2(14, 66)
	for k in ONGLETS.size():
		var b := Button.new()
		b.text = ONGLETS[k]
		b.toggle_mode = true
		b.pressed.connect(_ouvrir_onglet.bind(k))
		_barre.add_child(b)
	_conseil.add_theme_stylebox_override("panel", _boite(Color(0.05, 0.05, 0.07, 0.9), 10, Color(0.8, 0.62, 0.3, 0.6), 12))
	fond.add_child(_conseil)
	_main.add_theme_constant_override("separation", 6)
	fond.add_child(_main)
	for p: PanelContainer in [_page, _visite]:
		p.add_theme_stylebox_override("panel", _boite(Color(0.05, 0.05, 0.07, 0.94), 10, Color(0.8, 0.62, 0.3, 0.9), 18))
		p.hide()
		fond.add_child(p)
	_annonce.add_theme_font_size_override("font_size", 19)
	_annonce.add_theme_color_override("font_color", DORE)
	_annonce.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_annonce.add_theme_constant_override("outline_size", 8)
	_annonce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_annonce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.add_child(_annonce)
	var pays: Dictionary = load("res://scripts/%s.gd" % regne.id).LIEUX
	for l: String in R.LIEUX:
		_epingler(l, R.LIEUX[l]["nom"], maquette.ici(pays[l]["centre"]) + Vector3(0, 0.05, 0))
	for v: String in R.VOISINS:
		var a := deg_to_rad(R.VOISINS[v]["bord"])
		var d := Vector2(sin(a), -cos(a))
		d *= 0.86 / maxf(absf(d.x), absf(d.y))
		_epingler(v, R.VOISINS[v]["court"], Vector3(d.x, 0.02, d.y))


func _epingler(l: String, nom: String, ou: Vector3) -> void:
	var b := Button.new()
	b.name = "Epingle_" + l
	b.text = nom
	b.set_meta("ou", ou + Vector3(0, 0.915, 0))
	b.set_meta("nom", nom)
	b.set_meta("sous", R.LIEUX.get(l, {}).get("sous", false))
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(_choisir.bind(l))
	b.draw.connect(func() -> void:
		var x := b.size.x * 0.5
		var y := 1.0 if b.get_meta("sous", false) else b.size.y - 1.0
		b.draw_colored_polygon([Vector2(x - 7, y), Vector2(x + 7, y), Vector2(x, y + (-10.0 if y < 2.0 else 10.0))], Color(0.8, 0.62, 0.3, 0.9)))
	fond.add_child(b)
	_epingles[l] = b


func _placer() -> void:
	var t := fond.size
	_conseil.reset_size()
	_conseil.position = Vector2(14, t.y - _conseil.size.y - 14)
	_main.reset_size()
	var gauche := _conseil.size.x + 28.0
	_main.position = Vector2(gauche + maxf((t.x - gauche - _main.size.x) * 0.5, 0.0), t.y - _main.size.y - 14)
	for p: PanelContainer in [_page, _visite]:
		p.reset_size()
		p.position = Vector2((t.x - p.size.x) * 0.5, maxf(112.0, (t.y + 50.0 - p.size.y) * 0.5))
	_annonce.size = Vector2(t.x, 30)
	_annonce.position = Vector2(0, 104)


# --- Tout remettre à jour ---------------------------------------------------------------------

func _rafraichir() -> void:
	_vider(_haut)
	var titre := _texte(R.NOM, 30, DORE)
	titre.add_theme_font_override("font", TITRE)
	_haut.add_child(titre)
	var jour := _texte("Jour %d\n%s" % [regne.jour(), R.TITRES[regne.decision()]], 13, GRIS)
	jour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_haut.add_child(jour)
	for quoi: String in ["nourriture", "or", "savoir", "moral", "defense"]:
		_haut.add_child(_ressource(quoi))
	var ordres := HBoxContainer.new()
	ordres.alignment = BoxContainer.ALIGNMENT_END
	ordres.tooltip_text = "Un ordre = une carte à jouer. Un nouveau chaque matin, trois en réserve au plus."
	ordres.add_child(_texte("Ordres", 15, GRIS))
	for k in regne.ORDRES_MAX:
		var i := Icone.creer("ordre", 26)
		i.plein = k < regne.ordres()
		ordres.add_child(i)
	_haut.add_child(ordres)
	var nuit := _bouton("", _finir_la_journee)
	nuit.name = "Nuit"
	nuit.focus_mode = Control.FOCUS_NONE
	nuit.disabled = _visite.visible
	nuit.tooltip_text = "On éteint les bougies, et l'on se retrouve demain matin."
	Manette.ecrire(nuit, "Finir la journée", "{Y} : finir la journée")
	_haut.add_child(nuit)
	for k in _barre.get_child_count():
		_barre.get_child(k).set_pressed_no_signal(k == onglet)
	_afficher_conseil()
	_afficher_epingles()
	_afficher_main()
	_afficher_page()
	_placer.call_deferred()


func _ressource(quoi: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.add_child(Icone.creer(quoi, 26))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	if quoi == "defense":
		v.add_child(_texte(str(regne.defense()), 20, Color.WHITE))
		v.add_child(_texte("attaque : %d" % regne.menace(), 13, ROUGE if regne.defense() < regne.menace() else GRIS))
		h.tooltip_text = "La défense du royaume, et la force de la prochaine attaque."
		return h
	var n: int = regne.par_jour(quoi)
	v.add_child(_texte(str(regne.avoir(quoi)) + (" / 100" if quoi == "moral" else ""), 20, Color.WHITE))
	v.add_child(_texte("%s%d par jour" % ["+" if n >= 0 else "−", absi(n)] if quoi != "moral" else _humeur(), 13, ROUGE if n < 0 or quoi == "moral" and regne.avoir(quoi) < 30 else VERT))
	h.tooltip_text = NOMS[quoi]
	return h


func _humeur() -> String:
	var m: int = regne.avoir("moral")
	return "on chante" if m >= 70 else ("on sourit" if m >= 50 else ("on soupire" if m >= 30 else "on gronde"))


func _afficher_conseil() -> void:
	_vider(_conseil)
	_conseil.visible = onglet == 0 and not _visite.visible
	var c: Dictionary = regne.conseil()
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 268
	v.add_theme_constant_override("separation", 7)
	_conseil.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	h.add_child(_portrait(R.REGENTE["tenue"], R.REGENTE["nom"], Vector2(74, 88)))
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(_texte(R.CONSEILLERE, 18, DORE))
	t.add_child(_paragraphe("« " + String(c["mot"]) + " »", 15, Color(0.95, 0.93, 0.86)))
	if c.has("carte") and regne.ordres() > 0:
		var carte: Dictionary = c["carte"]
		var b := _bouton("Son idée : " + String(carte["nom"]), _suivre_le_conseil)
		b.name = "Conseil"
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 268
		b.add_theme_font_size_override("font_size", 15)
		v.add_child(b)


func _afficher_epingles() -> void:
	var c: Dictionary = regne.conseil()
	for l: String in _epingles:
		var b: Button = _epingles[l]
		var nom: String = b.get_meta("nom")
		if R.VOISINS.has(l):
			var ennemi: bool = R.VOISINS[l].get("ennemi", false)
			b.text = nom + ("" if ennemi else "  %d" % int(regne.etat()["amities"][l]))
			b.add_theme_color_override("font_color", Color(0.8, 0.83, 0.86) if ennemi else Color(0.72, 0.92, 0.72))
			b.tooltip_text = "L'ennemi du royaume" if ennemi else "Leur amitié, sur 100"
		else:
			var f: int = R.LIEUX[l]["ouvrages"].filter(func(o: Dictionary) -> bool: return regne.etat()["bati"].has(o["id"])).size()
			b.text = "%s  %d/%d" % [nom, f, R.LIEUX[l]["ouvrages"].size()]
			b.tooltip_text = R.LIEUX[l]["devise"]
		if c.get("lieu", "") == l and regne.ordres() > 0:
			b.text = "★ " + b.text
		b.reset_size()


# --- Les trois cartes -------------------------------------------------------------------------

func _choisir(lieu: String) -> void:
	if _visite.visible or onglet != 0:
		return
	if lieu == choisi:
		lieu = ""
	choisi = lieu
	if lieu == "":
		_but = Vector3.ZERO
		_recul_voulu = 1.0
	else:
		var p: Vector3 = _epingles[lieu].get_meta("ou")
		_recul_voulu = 0.62
		_but = Vector3(p.x - 0.12, 0, p.z + 0.32)
		Sons.jouer("pas_bois", null, -8.0)
	_afficher_main()
	_placer.call_deferred()
	if lieu != "" and Manette.active:
		_premier_bouton(_main)


func _afficher_main() -> void:
	_vider(_main)
	_main.visible = onglet == 0 and choisi != "" and not _visite.visible
	if not _main.visible:
		return
	var l: Dictionary = R.LIEUX[choisi] if R.LIEUX.has(choisi) else R.VOISINS[choisi]
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 14)
	_main.add_child(entete)
	var nom := _texte(l["nom"], 28, DORE)
	nom.add_theme_font_override("font", TITRE)
	nom.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	nom.add_theme_constant_override("outline_size", 8)
	entete.add_child(nom)
	var mot := _texte(l.get("devise", l.get("mot", "")), 15, Color(0.95, 0.92, 0.84))
	mot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	mot.add_theme_constant_override("outline_size", 6)
	mot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(mot)
	var retour := _bouton("Tout le pays", _choisir.bind(""))
	entete.add_child(retour)
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 12)
	_main.add_child(rang)
	var cartes: Array = regne.cartes(choisi)
	if cartes.is_empty():
		rang.add_child(_texte("Tout est bâti ici. Il ne reste qu'à en profiter." if R.LIEUX.has(choisi) else "Rien de plus à faire pour l'instant.", 18, GRIS))
	for k in cartes.size():
		var c := _carte(cartes[k])
		rang.add_child(c)
		c.modulate.a = 0.0
		create_tween().tween_property(c, "modulate:a", 1.0, 0.22).set_delay(0.07 * k)


func _carte(c: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Carte_" + String(c["id"])
	b.custom_minimum_size = Vector2(282, 312)
	var raison: String = regne.empeche(c)
	var libre := raison == ""
	for e: Array in [["normal", 0.35], ["hover", 1.0], ["focus", 1.0], ["pressed", 1.0]]:
		b.add_theme_stylebox_override(e[0], _boite(Color(0.1, 0.09, 0.09, 0.97) if e[0] != "focus" else Color(0, 0, 0, 0), 9, Color(1.0, 0.82, 0.45, e[1]), 0, 3 if e[1] == 1.0 else 2))
	b.pressed.connect(_jouer.bind(c))
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for cote in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + cote, 9)
	b.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)
	v.add_child(_image(c["image"], Vector2(264, 150)))
	v.add_child(_paragraphe(c["nom"], 18, DORE))
	var mot := _paragraphe(c["texte"], 14, Color(0.9, 0.88, 0.82))
	mot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(mot)
	var bas := HBoxContainer.new()
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bas.add_theme_constant_override("separation", 5)
	v.add_child(bas)
	for g: Array in regne.gains(c):
		bas.add_child(Icone.creer(g[0], 18))
		bas.add_child(_texte(String(g[1]).replace(" par jour", "/j"), 15, VERT))
	var vide := Control.new()
	vide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bas.add_child(vide)
	if regne.prix(c) > 0:
		bas.add_child(_texte(str(regne.prix(c)), 18, Color.WHITE if libre else ROUGE))
		bas.add_child(Icone.creer("or", 20))
	else:
		bas.add_child(_texte("gratuit", 15, GRIS))
	if not libre:
		v.add_child(_texte(raison, 14, ROUGE))
		v.modulate = Color(0.72, 0.72, 0.74)
	return b


func _jouer(c: Dictionary) -> void:
	var raison: String = regne.empeche(c)
	if raison != "":
		_dire(raison)
		Sons.jouer("tambour_sec", null, -10.0)
		return
	var dit: String = regne.jouer(c)
	Sons.jouer("pieces", null, -4.0)
	_dire(dit)
	if c.has("bataille"):
		get_tree().create_timer(2.6).timeout.connect(partir)


func _suivre_le_conseil() -> void:
	var c: Dictionary = regne.conseil()
	if not c.has("carte"):
		return
	if choisi != c["lieu"]:
		_choisir(c["lieu"])
	# On montre la carte conseillée : c'est au joueur de la jouer.
	await get_tree().process_frame
	var b := _main.find_child("Carte_" + String(c["carte"]["id"]), true, false) as Button
	if b:
		b.grab_focus()


func _dire(mot: String) -> void:
	_annonce.text = mot
	_annonce.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(3.2)
	t.tween_property(_annonce, "modulate:a", 0.0, 0.8)


## Les bougies s'éteignent, le matin se lève : tout ce qui rapporte a rapporté.
func _finir_la_journee() -> void:
	if _visite.visible or _parti or fond.modulate.v < 1.0:
		return
	if choisi != "":
		_choisir("")
	var t := create_tween()
	t.tween_property(fond, "modulate", Color(0.05, 0.06, 0.12), 0.45)
	await t.finished
	var dit: String = regne.finir_la_journee()
	Sons.jouer("mouette", null, -10.0)
	_dire(dit)
	t = create_tween()
	t.tween_property(fond, "modulate", Color.WHITE, 0.6)
	await t.finished
	if not regne.audience().is_empty() and not _parti:
		_recevoir()


# --- Une audience -----------------------------------------------------------------------------

func _recevoir() -> void:
	var a: Dictionary = regne.audience()
	if a.is_empty():
		return
	_ouvrir_onglet(0)
	_choisir("")
	_visite.show()
	_remplir_visite(a["qui"], a["tenue"], a["texte"], a["reponses"])
	Sons.jouer("tambour" if a["id"] == "raid" else "pas_pierre", null, -6.0)


func _remplir_visite(qui: String, tenue: String, texte: String, reponses: Array) -> void:
	_vider(_visite)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	_visite.add_child(h)
	h.add_child(_portrait(tenue, qui, Vector2(230, 320)))
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(520, 0)
	v.add_theme_constant_override("separation", 9)
	h.add_child(v)
	var nom := _texte(qui, 28, DORE)
	nom.add_theme_font_override("font", TITRE)
	v.add_child(nom)
	var mot := _paragraphe(texte, 20, Color(0.96, 0.94, 0.88))
	mot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(mot)
	for k in reponses.size():
		var b := _bouton("", _repondre.bind(k))
		b.name = "Reponse_%d" % k
		b.custom_minimum_size.y = 58
		var l := VBoxContainer.new()
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_constant_override("separation", -2)
		l.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for e: Array in [[reponses[k][0], 18, Color.WHITE], [reponses[k][1], 14, Color(0.85, 0.9, 0.72)]]:
			var t := _texte(e[0], e[1], e[2])
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_child(t)
		v.add_child(b)
	_afficher_conseil()
	_afficher_main()
	_placer.call_deferred()
	if Manette.active:
		_premier_bouton(_visite)


func _repondre(k: int) -> void:
	var a: Dictionary = regne.audience()
	var dit: String = regne.repondre(k)
	Sons.jouer("pinceau", null, -4.0)
	_vider(_visite)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(540, 0)
	v.add_theme_constant_override("separation", 16)
	_visite.add_child(v)
	var mot := _paragraphe(dit, 22, Color(0.96, 0.94, 0.88))
	mot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(mot)
	var au_combat: bool = a.get("id", "") == "raid" and k == 0
	v.add_child(_bouton("J'y vais !" if au_combat else "Bien", partir if au_combat else _finir_visite))
	_placer.call_deferred()
	if Manette.active:
		_premier_bouton(_visite)


func _finir_visite() -> void:
	_visite.hide()
	_rafraichir()


# --- Découvertes et règne -----------------------------------------------------------------------

func _ouvrir_onglet(k: int) -> void:
	if _visite.visible:
		_rafraichir()
		return
	onglet = k
	if k != 0:
		choisi = ""
		_but = Vector3.ZERO
		_recul_voulu = 1.25
	elif choisi == "":
		_recul_voulu = 1.0
	_rafraichir()
	if Manette.active and k != 0:
		_premier_bouton(_page)


func _afficher_page() -> void:
	_vider(_page)
	_page.visible = onglet != 0
	if onglet == 1:
		_page_decouvertes()
	elif onglet == 2:
		_page_regne()


func _page_decouvertes() -> void:
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 20)
	_page.add_child(rang)
	for c in R.DECOUVERTES.size():
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		rang.add_child(v)
		var t := _texte(R.DECOUVERTES[c]["chemin"], 24, DORE)
		t.add_theme_font_override("font", TITRE)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		for p in R.DECOUVERTES[c]["pas"].size():
			v.add_child(_decouverte(c, p))


func _decouverte(c: int, p: int) -> Button:
	var d: Dictionary = R.DECOUVERTES[c]["pas"][p]
	var raison: String = regne.empeche_decouverte(c, p)
	var su := raison == "su"
	var b := Button.new()
	b.name = "Savoir_" + String(d["id"])
	b.custom_minimum_size = Vector2(350, 138)
	for e: Array in [["normal", 0.3], ["hover", 1.0], ["focus", 1.0], ["pressed", 1.0]]:
		b.add_theme_stylebox_override(e[0], _boite((Color(0.1, 0.17, 0.11, 0.97) if su else Color(0.1, 0.09, 0.09, 0.97)) if e[0] != "focus" else Color(0, 0, 0, 0), 8, Color(0.66, 0.92, 0.6, 0.8) if su else Color(1.0, 0.82, 0.45, e[1]), 0))
	b.pressed.connect(func() -> void:
		if regne.decouvrir(c, p):
			Sons.jouer("cloche_3", null, -8.0)
			_dire("Le royaume sait maintenant : « %s »" % d["nom"])
		elif not su:
			_dire(raison))
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var i := _image(d["id"], Vector2(126, 122))
	h.add_child(i)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	h.add_child(v)
	v.add_child(_paragraphe(d["nom"], 16, DORE))
	var mot := _paragraphe(d["texte"], 13, Color(0.9, 0.88, 0.82))
	mot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(mot)
	var bas := HBoxContainer.new()
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bas.add_theme_constant_override("separation", 4)
	v.add_child(bas)
	for g: Array in regne.gains(d):
		bas.add_child(Icone.creer(g[0], 16))
		bas.add_child(_texte(String(g[1]).replace(" par jour", "/j"), 13, VERT))
	if d.has("rabais"):
		bas.add_child(_texte("Bâtir coûte %d %% de moins" % roundi(d["rabais"] * 100.0), 13, VERT))
	if d.has("calme"):
		bas.add_child(_texte("Le moral remonte seul", 13, VERT))
	if su:
		v.add_child(_texte("Appris", 14, VERT))
	else:
		var prix := HBoxContainer.new()
		prix.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prix.add_child(Icone.creer("savoir", 16))
		prix.add_child(_texte(str(d["savoir"]), 15, Color.WHITE))
		v.add_child(prix)
		if raison != "":
			var r := _paragraphe(raison, 12, ROUGE)
			r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			prix.add_child(r)
			i.modulate = Color(0.7, 0.7, 0.74)
	return b


func _page_regne() -> void:
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 30)
	_page.add_child(rang)
	var g := VBoxContainer.new()
	g.custom_minimum_size.x = 500
	g.add_theme_constant_override("separation", 10)
	rang.add_child(g)
	var t := _texte("Quatre façons d'entrer dans l'histoire", 24, DORE)
	t.add_theme_font_override("font", TITRE)
	g.add_child(t)
	for b: String in R.BUTS:
		var gagne: bool = b in regne.etat()["buts"]
		var l := HBoxContainer.new()
		g.add_child(l)
		var n := _texte(R.BUTS[b]["nom"], 19, VERT if gagne else Color.WHITE)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_child(n)
		l.add_child(_texte("Accompli" if gagne else R.BUTS[b]["texte"], 15, GRIS))
		var barre := ProgressBar.new()
		barre.max_value = 1.0
		barre.step = 0.001
		barre.value = regne.avancee(b)
		barre.show_percentage = false
		barre.custom_minimum_size.y = 12
		g.add_child(barre)
		if gagne:
			g.add_child(_paragraphe(R.BUTS[b]["fin"], 14, DORE))
	var d := VBoxContainer.new()
	d.custom_minimum_size.x = 440
	d.add_theme_constant_override("separation", 9)
	rang.add_child(d)
	var s := CheckButton.new()
	s.name = "Seul"
	s.text = "Laisser %s gouverner en mon absence" % R.CONSEILLERE
	s.button_pressed = regne.etat()["seul"]
	s.toggled.connect(func(oui: bool) -> void: regne.laisser_gouverner(oui))
	d.add_child(s)
	var or_ := HBoxContainer.new()
	or_.add_theme_constant_override("separation", 10)
	d.add_child(or_)
	var donner := _bouton("Offrir 100 or", func() -> void:
		_dire("Le trésor te remercie." if regne.offrir(100) else "Ta bourse est trop légère."))
	donner.name = "Offrir"
	or_.add_child(donner)
	var prendre := _bouton("Puiser 100 or (moral −5)", func() -> void:
		_dire("Le peuple t'a vu faire." if regne.puiser(100) else "Le trésor est trop maigre."))
	prendre.name = "Puiser"
	or_.add_child(prendre)
	d.add_child(_texte("Dans ta bourse : %d or" % GameState.pieces_or, 15, GRIS))
	var j := _texte("Le journal du règne", 20, DORE)
	j.add_theme_font_override("font", TITRE)
	d.add_child(j)
	var lignes: Array = regne.etat()["journal"]
	if lignes.is_empty():
		d.add_child(_texte("Une page blanche. À toi d'écrire.", 15, GRIS))
	for k in mini(lignes.size(), 9):
		d.add_child(_texte(lignes[lignes.size() - 1 - k], 15, Color(0.92, 0.9, 0.84)))


# --- Partir, choisir ----------------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if _parti:
		return
	if e.is_action_pressed(&"pause") or Manette.est_retour(e) or e.is_action_pressed(&"interagir") and not e is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if _visite.visible:
			return
		if onglet != 0:
			_ouvrir_onglet(0)
		elif choisi != "":
			_choisir("")
		else:
			partir()
	elif Manette.sens_onglet(e) != 0:
		get_viewport().set_input_as_handled()
		_ouvrir_onglet(posmod(onglet + Manette.sens_onglet(e), ONGLETS.size()))
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_Y:
		get_viewport().set_input_as_handled()
		_finir_la_journee()
	elif e.is_action_pressed(&"carte"):
		get_viewport().set_input_as_handled()


func partir() -> void:
	if _parti:
		return
	_parti = true
	var t := create_tween()
	t.tween_property(fond, "modulate:a", 0.0, 0.25)
	await t.finished
	termine.emit()
	queue_free()


func _premier_bouton(ou: Node) -> void:
	await get_tree().process_frame
	if not is_instance_valid(ou):
		return
	for b: Button in ou.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text != "Tout le pays":
			b.grab_focus()
			return


# --- Petites pièces -------------------------------------------------------------------------------

func _vider(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _boite(c: Color, rayon: int, bord: Color, marge := 10, epais := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = bord
	s.set_border_width_all(epais)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	return s


func _texte(t: String, taille: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _paragraphe(t: String, taille: int, c: Color) -> Label:
	var l := _texte(t, taille, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return l


func _bouton(t: String, quoi: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(quoi)
	return b


func _image(nom: String, taille: Vector2) -> TextureRect:
	var i := TextureRect.new()
	# Les cartes communes à tous les royaumes (ambassade, trêve…) n'ont qu'une image, rangée avec celles d'Orvelane.
	var chemin := "res://assets/textures/regne/%s/%s.webp" % [regne.id, nom]
	i.texture = load(chemin if ResourceLoader.exists(chemin) else "res://assets/textures/regne/orvelane/%s.webp" % nom)
	i.custom_minimum_size = taille
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	i.clip_contents = true
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


## Quelqu'un en buste, qui respire.
func _portrait(tenue: String, nom: String, taille: Vector2) -> Control:
	var cadre := SubViewportContainer.new()
	cadre.stretch = true
	cadre.custom_minimum_size = taille
	cadre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := SubViewport.new()
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	cadre.add_child(v)
	var m := Environment.new()
	m.background_mode = Environment.BG_COLOR
	m.background_color = Color(0.05, 0.042, 0.04)
	m.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	m.ambient_light_color = Color(0.5, 0.52, 0.6)
	m.ambient_light_energy = 0.5
	m.tonemap_mode = Environment.TONE_MAPPER_AGX
	m.tonemap_exposure = 1.3
	var monde := WorldEnvironment.new()
	monde.environment = m
	v.add_child(monde)
	for l: Array in [[Vector3(-24, 215, 0), Color(1.0, 0.86, 0.68), 1.7], [Vector3(-10, 40, 0), Color(0.55, 0.7, 1.0), 1.1]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		v.add_child(s)
	var p := Modele.new()
	p.tenue = tenue
	v.add_child(p)
	p.charger(preload("res://assets/personnages/Knight.glb"))
	var peuple: String = preload("res://scripts/peuples.gd").HABITANTS.get(nom, "")
	if peuple != "":
		preload("res://scripts/apparence.gd").peupler(p, peuple, nom.hash())
	p.jouer("Idle")
	var o := Camera3D.new()
	o.fov = 26.0
	v.add_child(o)
	var petit := taille.x < 120.0
	o.look_at_from_position(Vector3(-0.12, 1.62, -1.35 if petit else -2.3), Vector3(0, 1.6 if petit else 1.35, 0))
	return cadre
