extends Control
## Autour de la main ouverte : les gestes possibles, le nom de la version, et trois jauges sans chiffres
## (force, portée, coût) qui montrent ce que le dernier geste a changé.

const Manette = preload("res://scripts/manette.gd")
const ENCRE := Color(1, 0.96, 0.88)
## geste → [mot, direction autour de la main]
const AUTOUR := {"etirer": ["Étirer", Vector2(0, -1)], "ecraser": ["Écraser", Vector2(0, 1)],
	"presser": ["Presser", Vector2(-1, 0)], "gonfler": ["Gonfler", Vector2(1, 0)]}

var _police: Font = preload("res://assets/polices/texte.ttf")
var _eclat := {}
var _visible := 0.0
var _valeurs := [0.0, 0.0, 0.0]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.01)
	var j := get_tree().get_first_node_in_group("joueur")
	var f = j.faconnage if j else null
	var ouvert: bool = f != null and f.actif
	_visible = move_toward(_visible, 1.0 if ouvert else 0.0, delta * 6.0)
	if ouvert:
		if not f.change.is_connected(_sur_geste):
			f.change.connect(_sur_geste)
		var vrai := mesures(j)
		for i in 3:
			_valeurs[i] = lerpf(_valeurs[i], vrai[i], 1.0 - exp(-10.0 * delta))
	for id in _eclat:
		_eclat[id] = maxf(_eclat[id] - delta * 2.0, 0.0)
	visible = _visible > 0.0
	if visible:
		queue_redraw()


func _sur_geste(id: String, _reussi: bool) -> void:
	_eclat[id] = 1.0


## Force, portée et coût du pouvoir tenu, chacun entre 0 et 1.
static func mesures(j: Node3D, regles := {}) -> Array:
	var p = j.pouvoir
	if not regles.is_empty():
		p = p.duplicate()
		p.appliquer_regles(regles)
	return [clampf(p.force_par_coup() / (75.0 * p.puissance), 0.03, 1.0),
		clampf(p.portee() / 160.0, 0.03, 1.0), clampf((p.cout() - 0.6) / 3.0, 0.03, 1.0)]


func _draw() -> void:
	var j := get_tree().get_first_node_in_group("joueur")
	var camera := get_viewport().get_camera_3d()
	if j == null or camera == null or j.pouvoir == null or camera.is_position_behind(j.faconnage.global_position):
		return
	var p = j.pouvoir
	var f = j.faconnage
	var c := camera.unproject_position(f.global_position)
	c = c.clamp(Vector2(190, 170), size - Vector2(330, 190))
	var teinte: Color = p.couleur.lightened(0.35)
	for id: String in AUTOUR:
		var d: Vector2 = AUTOUR[id][1]
		var e: float = _eclat.get(id, 0.0)
		var m := c + d * (104.0 + 14.0 * e)
		var encre := Color(ENCRE.lerp(teinte, e), _visible * (0.75 + 0.25 * e))
		_fleche(m, d, encre)
		if d.x == 0.0:
			_ecrire(m + Vector2(0, -20 if d.y < 0.0 else 32), AUTOUR[id][0], 18, encre)
		else:
			_ecrire(m + Vector2(d.x * 48, 6), AUTOUR[id][0], 18, encre)
	# Les deux gestes de bouton, le conseil et les versions.
	var bas := c.y + 164.0
	_ecrire(Vector2(c.x, bas), p.nom_technique(), 22, Color(teinte, _visible))
	var aide := "%s : diviser   ·   %s : courber   ·   %s : conseille-moi" % ([Manette.nom_bouton(JOY_BUTTON_Y), Manette.nom_gachette(JOY_AXIS_TRIGGER_LEFT),
		Manette.nom_bouton(JOY_BUTTON_A)] if Manette.active else ["Clic gauche", "Clic droit", "Espace"])
	_ecrire(Vector2(maxf(c.x, 290.0), bas + 25), aide, 15, Color(ENCRE, _visible * 0.85))
	var suite := "Relâcher : garder   ·   Secouer : annuler"
	if not j.techniques.is_empty():
		suite += "   ·   %s : tes versions" % ("Flèche droite" if Manette.active else "Molette")
	_ecrire(Vector2(maxf(c.x, 290.0), bas + 45), suite, 15, Color(ENCRE, _visible * 0.85))
	if f.conseil != "":
		_ecrire(Vector2(maxf(c.x, 290.0), c.y - 156), "« %s »" % f.conseil, 18, Color(1, 0.86, 0.5, _visible))
	# Les trois jauges, avec la marque de ce que valait le pouvoir en ouvrant la main.
	var ancien := mesures(j, f.avant)
	for i in 3:
		var o := c + Vector2(205, -34 + 30 * i)
		var l := 108.0
		draw_rect(Rect2(o + Vector2(-2, -2), Vector2(l + 4, 11)), Color(0, 0, 0, 0.55 * _visible))
		draw_rect(Rect2(o, Vector2(l * _valeurs[i], 7)), Color(teinte if i < 2 else Color(1, 0.7, 0.35), _visible))
		draw_rect(Rect2(o + Vector2(l * float(ancien[i]) - 1, -4), Vector2(2, 15)), Color(1, 1, 1, 0.9 * _visible))
		_ecrire(o + Vector2(l * 0.5, -6), ["Force", "Portée", "Coût"][i], 14, Color(ENCRE, 0.9 * _visible))


func _fleche(m: Vector2, d: Vector2, encre: Color) -> void:
	var cote := d.orthogonal()
	draw_circle(m, 13.0, Color(0, 0, 0, 0.45 * encre.a))
	draw_colored_polygon(PackedVector2Array([m + d * 8.0, m - d * 5.0 + cote * 7.0, m - d * 5.0 - cote * 7.0]), encre)


func _ecrire(m: Vector2, texte: String, taille: int, encre: Color) -> void:
	var l := _police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	draw_string_outline(_police, m - Vector2(l * 0.5, 0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 6, Color(0, 0, 0, 0.8 * encre.a))
	draw_string(_police, m - Vector2(l * 0.5, 0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, encre)
