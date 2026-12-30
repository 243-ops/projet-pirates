extends CanvasLayer
## La fouille d'une page de pierre, en trois gestes : brosser la terre, remettre les morceaux, traduire le signe.
## Souris (bouton tenu) ou stick gauche. Ouvert par main.gd `ouvrir_fouille(île)` ; `reussie` et `temoin` donnent le résultat.
## Tests et photos : `brosser(uv)`, `aller_a(phase)`, `repondre(k)`.

signal termine

const Manette := preload("res://scripts/manette.gd")
const Fouilles := preload("res://scripts/fouilles.gd")
const Atelier := preload("res://scripts/atelier.gd")
const DORE := Color(1.0, 0.86, 0.55)
const TAILLE := Vector2(760, 570)
const MASQUE := Vector2i(128, 96)
const PINCEAU := 0
const MORCEAUX := 1
const SIGNE := 2
const PAGE := 3
const AIDES := ["Tiens le bouton et brosse la terre, par petits gestes.", "Attrape chaque morceau et remets-le à sa place.", "Regarde la fresque : que veut dire ce signe ?", ""]
const AIDES_MANETTE := ["Stick gauche : brosser la terre, par petits gestes.", "Stick gauche : bouger · Croix : prendre, puis lâcher.", "Regarde la fresque : que veut dire ce signe ?", ""]

var ile := "depart"
var phase := PINCEAU
var reussie := false
## Témoin cru : 0 la pierre, 1 le papier, -1 si la page n'en a pas.
var temoin := -1
var du_premier_coup := true
var fiche: Dictionary

var _fond := Control.new()
var _table := Control.new()
var _dalle := ColorRect.new()
var _outil := Control.new()
var _poussiere := CPUParticles2D.new()
var _titre := Label.new()
var _aide := Label.new()
var _jauge := ProgressBar.new()
var _cote := PanelContainer.new()
var _colonne := VBoxContainer.new()
var _octets := PackedByteArray()
var _image: Image
var _texture: ImageTexture
var _morceaux: Array[ColorRect] = []
var _graines := PackedVector2Array()
var _main := TAILLE / 2.0
var _avant := TAILLE / 2.0
var _tenu := -1
var _prise := Vector2.ZERO
var _brosse := false
var _change := false
var _son := 0.0
var _parti := false


func _ready() -> void:
	layer = 60
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	fiche = Fouilles.SITES[ile]
	_graines = graines(ile)
	_construire()
	_phase(PINCEAU)
	_fond.modulate.a = 0.0
	create_tween().tween_property(_fond, "modulate:a", 1.0, 0.3)


## Les cinq cassures d'une pierre : toujours les mêmes pour une île (partagées avec la vraie pierre et le carnet).
static func graines(nom: String) -> PackedVector2Array:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = hash("fresque " + nom)
	var liste := PackedVector2Array()
	for p in [Vector2(0.5, 0.52), Vector2(0.2, 0.22), Vector2(0.8, 0.25), Vector2(0.22, 0.8), Vector2(0.78, 0.8)]:
		liste.append(p + Vector2(hasard.randf_range(-0.08, 0.08), hasard.randf_range(-0.08, 0.08)))
	return liste


# --- Mise en place -----------------------------------------------------------------

func _matiere(seul: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/ui/fresque_ecran.gdshader")
	m.set_shader_parameter("relief", load("res://assets/textures/fresques/%s.png" % ile))
	m.set_shader_parameter("terre", _texture)
	m.set_shader_parameter("grain", Atelier._nuages())
	m.set_shader_parameter("graines", _graines)
	m.set_shader_parameter("seul", seul)
	return m


func _construire() -> void:
	_fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fond)
	var nuit := ColorRect.new()
	nuit.color = Color(0.035, 0.026, 0.02, 0.9)
	nuit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fond.add_child(nuit)
	_octets.resize(MASQUE.x * MASQUE.y)
	_octets.fill(255)
	_image = Image.create_from_data(MASQUE.x, MASQUE.y, false, Image.FORMAT_R8, _octets)
	_texture = ImageTexture.create_from_image(_image)
	_table.size = TAILLE
	_fond.add_child(_table)
	_dalle.size = TAILLE
	_dalle.material = _matiere(-1)
	_table.add_child(_dalle)
	_poussiere.emitting = false
	_poussiere.amount = 40
	_poussiere.lifetime = 0.7
	_poussiere.spread = 180.0
	_poussiere.initial_velocity_min = 20.0
	_poussiere.initial_velocity_max = 90.0
	_poussiere.gravity = Vector2(0, 160)
	_poussiere.scale_amount_min = 1.5
	_poussiere.scale_amount_max = 4.0
	_poussiere.color = Color(0.74, 0.60, 0.42, 0.55)
	_table.add_child(_poussiere)
	_outil.draw.connect(_dessiner_outil)
	_outil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_table.add_child(_outil)
	for l: Label in [_titre, _aide]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if l == _titre else Control.PRESET_BOTTOM_WIDE)
		_fond.add_child(l)
	_titre.text = "%s · %s" % [fiche["nom"], Fouilles.AGES[fiche["age"]]["nom"]]
	_titre.add_theme_font_size_override("font_size", 30)
	_titre.add_theme_color_override("font_color", DORE)
	_titre.offset_top = 14
	_aide.add_theme_font_size_override("font_size", 19)
	_aide.offset_top = -44
	_aide.offset_bottom = -12
	_jauge.show_percentage = false
	_jauge.max_value = 1.0
	_jauge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_jauge.offset_left = -120
	_jauge.offset_right = 120
	_jauge.offset_top = 56
	_jauge.offset_bottom = 64
	_fond.add_child(_jauge)
	_cote.custom_minimum_size = Vector2(430, 0)
	_cote.hide()
	_fond.add_child(_cote)
	var marge := MarginContainer.new()
	for c in ["left", "right", "top", "bottom"]:
		marge.add_theme_constant_override("margin_" + c, 16)
	_cote.add_child(marge)
	_colonne.add_theme_constant_override("separation", 10)
	marge.add_child(_colonne)


func _phase(n: int) -> void:
	phase = n
	Manette.ecrire(_aide, AIDES[n], AIDES_MANETTE[n])
	_jauge.visible = n <= MORCEAUX
	_outil.visible = n <= MORCEAUX
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if n <= MORCEAUX else Input.MOUSE_MODE_VISIBLE
	match n:
		MORCEAUX: _briser()
		SIGNE: _demander_le_signe()
		PAGE: _montrer_la_page()


# --- Chaque image ------------------------------------------------------------------

func _process(delta: float) -> void:
	var ecran := _fond.size
	var a_cote := phase >= SIGNE
	var echelle := minf(1.0, (ecran.y - 150.0) / TAILLE.y) * (0.92 if a_cote else 1.0)
	var but := Vector2((ecran.x - TAILLE.x * echelle) / 2.0 - (225.0 if a_cote else 0.0), (ecran.y - TAILLE.y * echelle) / 2.0 + 14.0)
	var k := 1.0 - exp(-7.0 * delta) if _table.position != Vector2.ZERO else 1.0
	_table.position = _table.position.lerp(but, k)
	_table.scale = _table.scale.lerp(Vector2.ONE * echelle, k)
	_cote.position = Vector2(but.x + TAILLE.x * echelle + 24.0, (ecran.y - _cote.size.y) / 2.0)
	var stick := Vector2(Manette.axe(JOY_AXIS_LEFT_X), Manette.axe(JOY_AXIS_LEFT_Y))
	var au_stick := stick.length() > 0.2
	if au_stick and phase <= MORCEAUX:
		_bouger(_main + stick * stick.length() * 620.0 * delta)
	if phase == PINCEAU:
		_brosser_la_course(_brosse or au_stick, delta)
	elif phase == MORCEAUX and _tenu >= 0:
		_morceaux[_tenu].position = _morceaux[_tenu].position.lerp(_main - _prise, 1.0 - exp(-22.0 * delta))
	# La lumière suit doucement la main : c'est elle qui fait lire les creux.
	var lampe := (_main / TAILLE).lerp(Vector2(0.3, 0.12), 0.45)
	for d in _table.get_children():
		if d is ColorRect:
			(d.material as ShaderMaterial).set_shader_parameter("lampe", lampe - (d.position / TAILLE if d != _dalle else Vector2.ZERO))
	_outil.queue_redraw()


func _bouger(p: Vector2) -> void:
	_main = p.clamp(Vector2(-150, -40), TAILLE + Vector2(150, 40))


func _input(e: InputEvent) -> void:
	if _parti:
		return
	if e.is_action_pressed("pause") or Manette.est_retour(e):
		get_viewport().set_input_as_handled()
		if phase != PAGE:
			partir()
		return
	if phase > MORCEAUX:
		return
	if e is InputEventMouse:
		_bouger((e.position - _table.position) / _table.scale)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_brosse = e.pressed
		if phase == MORCEAUX:
			if e.pressed:
				_prendre()
			else:
				_lacher()
	elif e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A and e.pressed and phase == MORCEAUX:
		if _tenu >= 0:
			_lacher()
		else:
			_prendre()


# --- 1. Le pinceau -------------------------------------------------------------------

func _brosser_la_course(actif: bool, delta: float) -> void:
	var trajet := _main - _avant
	_poussiere.emitting = actif and trajet.length() > 1.0
	_poussiere.position = _main
	if actif:
		var pas := maxi(1, ceili(trajet.length() / 18.0))
		for i in pas:
			brosser((_avant + trajet * (float(i + 1) / pas)) / TAILLE, clampf(trajet.length() / pas / 18.0, 0.06, 1.0))
		_son -= delta
		if trajet.length() > 2.0 and _son <= 0.0:
			_son = 0.24
			Sons.jouer("pinceau")
	_avant = _main
	if _change:
		_change = false
		_image.set_data(MASQUE.x, MASQUE.y, false, Image.FORMAT_R8, _octets)
		_texture.update(_image)
		_jauge.value = propre() / 0.86
		if propre() > 0.86:
			_finir_de_brosser()


## Un coup de pinceau en `uv` (0 à 1). La terre part un peu plus au centre, jamais d'un seul coup.
func brosser(uv: Vector2, force := 1.0) -> void:
	var c := uv * Vector2(MASQUE)
	var r := 10.5
	for y in range(maxi(0, int(c.y - r)), mini(MASQUE.y, int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(MASQUE.x, int(c.x + r) + 1)):
			var d := Vector2(x + 0.5 - c.x, y + 0.5 - c.y).length() / r
			if d < 1.0:
				var i := y * MASQUE.x + x
				_octets[i] = maxi(0, _octets[i] - int(105.0 * force * (1.0 - d * d)))
	_change = true


func propre() -> float:
	var total := 0
	for i in range(0, _octets.size(), 7):
		total += _octets[i]
	return 1.0 - float(total) / (255.0 * ceilf(_octets.size() / 7.0))


## Le dernier souffle : ce qui reste de terre s'envole tout seul.
func _finir_de_brosser() -> void:
	phase = -1
	_poussiere.emitting = false
	_brosse = false
	Sons.jouer("pinceau")
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		for i in _octets.size():
			_octets[i] = int(_octets[i] * v)
		_image.set_data(MASQUE.x, MASQUE.y, false, Image.FORMAT_R8, _octets)
		_texture.update(_image), 0.9, 0.0, 0.6)
	t.tween_interval(0.5)
	t.tween_callback(func() -> void:
		if phase == -1:
			_phase(MORCEAUX))


# --- 2. Les morceaux -----------------------------------------------------------------

func _briser() -> void:
	Sons.jouer("pierre_brisee")
	_octets.fill(0)
	_image.set_data(MASQUE.x, MASQUE.y, false, Image.FORMAT_R8, _octets)
	_texture.update(_image)
	(_dalle.material as ShaderMaterial).set_shader_parameter("ombre", 0.84)
	var hasard := RandomNumberGenerator.new()
	hasard.seed = hash(ile)
	var ordre := [1, 2, 3, 4]
	for k in 5:
		var m := ColorRect.new()
		m.size = TAILLE
		m.material = _matiere(k)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_table.add_child(m)
		_table.move_child(m, _outil.get_index())
		_morceaux.append(m)
	# Celui du milieu n'a pas bougé ; les autres ont glissé vers une place voisine.
	for i in 4:
		var de: int = ordre[i]
		var vers: int = ordre[(i + 1 + hasard.randi() % 3) % 4]
		var saut := (_graines[vers] - _graines[de]) * TAILLE * hasard.randf_range(0.62, 0.95) + Vector2(hasard.randf_range(-60, 60), hasard.randf_range(-50, 50))
		create_tween().tween_property(_morceaux[de], "position", saut, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_jauge.value = 0.2


## Le morceau de la découpe sous ce point (même calcul que fresque.gdshaderinc).
func _numero(p: Vector2) -> int:
	var uv := p / TAILLE
	if uv.x < 0.0 or uv.y < 0.0 or uv.x > 1.0 or uv.y > 1.0:
		return -1
	uv += 0.012 * Vector2(sin(uv.y * 31.0) + 0.6 * sin(uv.y * 73.0 + 1.0), sin(uv.x * 27.0 + 2.0) + 0.6 * sin(uv.x * 67.0))
	var mieux := -1
	var pres := 9.0
	for i in 5:
		var d := ((uv - _graines[i]) * Vector2(1.333, 1.0)).length()
		if d < pres:
			pres = d
			mieux = i
	return mieux


func _prendre() -> void:
	# Celui du dessus d'abord.
	for i in range(_table.get_child_count() - 1, -1, -1):
		var k := _morceaux.find(_table.get_child(i) as ColorRect)
		if k > 0 and _morceaux[k].position != Vector2.ZERO and _numero(_main - _morceaux[k].position) == k:
			_tenu = k
			_prise = _main - _morceaux[k].position
			_table.move_child(_morceaux[k], _outil.get_index() - 1)
			Sons.jouer("pas_pierre")
			return


func _lacher() -> void:
	if _tenu < 0:
		return
	var m := _morceaux[_tenu]
	m.position = _main - _prise
	_tenu = -1
	if m.position.length() < 42.0:
		caler(_morceaux.find(m))


func caler(k: int) -> void:
	_morceaux[k].position = Vector2.ZERO
	Sons.jouer("impact")
	var places := _morceaux.filter(func(m: ColorRect) -> bool: return m.position == Vector2.ZERO).size()
	_jauge.value = places / 5.0
	# Posé, il passe sous ceux qui restent à placer.
	_table.move_child(_morceaux[k], 1)
	if places == 5:
		phase = -1
		var t := create_tween()
		t.tween_interval(0.35)
		t.tween_callback(func() -> void:
			var d := _dalle.material as ShaderMaterial
			d.set_shader_parameter("ombre", 0.0)
			d.set_shader_parameter("fissures", 0.8)
			for m in _morceaux:
				m.queue_free()
			_morceaux.clear()
			Sons.jouer("cloche_3")
			_phase(SIGNE))


# --- 3. Le signe, puis la page ---------------------------------------------------------

func _vider() -> void:
	for n in _colonne.get_children():
		_colonne.remove_child(n)
		n.queue_free()
	_cote.reset_size()
	_cote.show()


func _ecrire(texte: String, taille := 18, couleur := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = texte
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 396
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	_colonne.add_child(l)
	return l


func _bouton(texte: String, quoi: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = 396
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(quoi)
	_colonne.add_child(b)
	return b


var _remarque: Label
var _reponses: Array = []


func _demander_le_signe() -> void:
	_vider()
	var image := TextureRect.new()
	image.texture = Fouilles.image_signe(fiche["signe"][0])
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(396, 170)
	image.modulate = DORE
	_colonne.add_child(image)
	_ecrire("Ce signe veut dire…", 22, DORE)
	_reponses = [fiche["signe"][1], fiche["signe"][2], fiche["signe"][3]]
	var tour := absi(hash(ile + "signe")) % 3
	for i in 3:
		var r: String = _reponses[(i + tour) % 3]
		_bouton("« %s »" % r, func() -> void: repondre(_reponses.find(r)))
	_remarque = _ecrire("", 17, Color(0.86, 0.80, 0.70))
	(_colonne.get_child(2) as Button).grab_focus.call_deferred()


## 0 = le bon sens.
func repondre(k: int) -> void:
	if phase != SIGNE:
		return
	if k != 0:
		du_premier_coup = false
		Sons.jouer("pas_pierre")
		_remarque.text = "Philomène : « %s »" % fiche["aide"]
		return
	Sons.jouer("cloche_5")
	_phase(PAGE)


func _montrer_la_page() -> void:
	_vider()
	_ecrire(fiche["page"], 20)
	if fiche.has("temoins"):
		_ecrire("Deux versions se contredisent. Laquelle crois-tu ?", 19, DORE)
		for k in 2:
			_bouton("%s\n« %s »" % [fiche["temoins"][k][0], fiche["temoins"][k][1]], func() -> void: _finir(k))
	else:
		_ecrire("Signe appris : %s" % fiche["signe"][1], 18, DORE)
		_bouton("Ranger la page dans le carnet", func() -> void: _finir(-1))
	(_colonne.get_child(2) as Button).grab_focus.call_deferred()


func _finir(k: int) -> void:
	temoin = k
	reussie = true
	partir()


func partir() -> void:
	if _parti:
		return
	_parti = true
	var t := create_tween()
	t.tween_property(_fond, "modulate:a", 0.0, 0.2)
	await t.finished
	termine.emit()
	queue_free.call_deferred()


## Aide aux tests et aux photos.
func aller_a(n: int) -> void:
	if n >= MORCEAUX and _morceaux.is_empty() and n == MORCEAUX:
		_phase(MORCEAUX)
	elif n >= SIGNE:
		_octets.fill(0)
		_image.set_data(MASQUE.x, MASQUE.y, false, Image.FORMAT_R8, _octets)
		_texture.update(_image)
		(_dalle.material as ShaderMaterial).set_shader_parameter("fissures", 0.8)
		_phase(n)


# --- La main : un pinceau, ou deux doigts qui pincent ------------------------------------

func _dessiner_outil() -> void:
	var p := _main
	if phase == MORCEAUX:
		var serre := 7.0 if _tenu >= 0 else 13.0
		for s in [-1.0, 1.0]:
			_outil.draw_arc(p, serre, PI * 0.5 + s * 0.5, PI * 0.5 + s * 2.4, 12, Color(0, 0, 0, 0.5), 6.0, true)
			_outil.draw_arc(p, serre, PI * 0.5 + s * 0.5, PI * 0.5 + s * 2.4, 12, DORE, 3.0, true)
		_outil.draw_circle(p, 2.5, DORE)
		return
	var penche := clampf((_main - _avant).x * 0.02, -0.4, 0.4)
	var axe := Vector2(0.62 + penche, -0.78).normalized()
	var cote := axe.orthogonal()
	# Ombre, poils, virole, manche.
	_outil.draw_line(p + Vector2(10, 12), p + axe * 150 + Vector2(26, 30), Color(0, 0, 0, 0.28), 15.0, true)
	for i in 15:
		var e := (i - 7) / 7.0
		var ton := Color(0.80, 0.66, 0.44).lerp(Color(0.52, 0.38, 0.22), absf(sin(i * 2.3)))
		_outil.draw_line(p + cote * e * 21.0 - axe * (3.0 - absf(e) * 5.0), p + axe * 40 + cote * e * 11.0, ton, 3.2, true)
	_outil.draw_colored_polygon([p + axe * 38 - cote * 12, p + axe * 38 + cote * 12, p + axe * 60 + cote * 8, p + axe * 60 - cote * 8], Color(0.62, 0.50, 0.28))
	_outil.draw_line(p + axe * 43 - cote * 11, p + axe * 43 + cote * 11, Color(0.90, 0.78, 0.50), 1.6, true)
	_outil.draw_colored_polygon([p + axe * 60 - cote * 7, p + axe * 60 + cote * 7, p + axe * 104 + cote * 9, p + axe * 168 + cote * 4, p + axe * 168 - cote * 4, p + axe * 104 - cote * 9], Color(0.36, 0.20, 0.11))
	_outil.draw_line(p + axe * 64 + cote * 2.5, p + axe * 160 + cote * 1.5, Color(0.62, 0.38, 0.22), 2.0, true)
