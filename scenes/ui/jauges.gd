extends Control
## Les barres du pirate, dessinées en code : un médaillon à la couleur du fruit (son niveau, son expérience tout autour), la vie, et
## le pouvoir. La perte récente reste visible un instant, la barre du pouvoir tremble quand un coup coûte trop cher, et le médaillon
## s'orne à chaque stade du fruit. Écran calme : quand tout est plein et qu'aucun danger n'approche, tout s'efface.

const Reglages = preload("res://scripts/reglages.gd")
const Titre := preload("res://assets/polices/titre.ttf")
const OR := Color(0.95, 0.76, 0.38)
const NUIT := Color(0.05, 0.05, 0.08, 0.72)
const ROUGE := Color(0.86, 0.2, 0.17)
const BOIS := Color(0.72, 0.5, 0.28)
const CENTRE := Vector2(30, 30)
const RAYON := 21.0
## Secondes de calme avant que les barres s'effacent.
const CALME := 4.0

var vie := 100.0
var vie_max := 100.0
var vie_vue := 100.0
## La part claire qui suit la perte avec retard.
var perte := 100.0
var coque := 0.0
var coque_max := 100.0
var en_mer := false
var garde := 1.0
var energie_vue := 0.0
var perte_energie := 0.0
var _attente := 0.0
var _temps := 0.0
var _reveil := CALME
var _choc := 0.0
var _joueur: Node3D


func _ready() -> void:
	name = "Jauges"
	add_to_group("jauges")
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(14, 10)
	size = Vector2(380, 62)
	GameState.garde_change.connect(func(v: float, m: float):
		garde = v / maxf(m, 1.0)
		if garde < 0.995:
			_reveil = CALME)


func changer_vie(v: int, m: int) -> void:
	if v < vie:
		_attente = 0.6
		_choc = 1.0
	vie = v
	vie_max = maxf(m, 1.0)
	_reveil = CALME


func changer_coque(v: int, m: int, montrer: bool) -> void:
	coque = v
	coque_max = maxf(m, 1.0)
	en_mer = montrer
	_reveil = CALME


## Montrer les barres quelques secondes (le fruit évolue, une épreuve commence…).
func reveiller() -> void:
	_reveil = CALME


func _process(delta: float) -> void:
	_temps += delta
	if not is_instance_valid(_joueur):
		_joueur = get_tree().get_first_node_in_group("joueur")
		return
	var essence: Node = _joueur.essence
	vie_vue = lerpf(vie_vue, vie, 1.0 - exp(-14.0 * delta))
	_attente -= delta
	perte = maxf(perte, vie_vue) if _attente > 0.0 else move_toward(perte, vie_vue, vie_max * 0.7 * delta)
	_choc = move_toward(_choc, 0.0, 3.0 * delta)
	energie_vue = lerpf(energie_vue, essence.energie, 1.0 - exp(-16.0 * delta))
	perte_energie = maxf(move_toward(perte_energie, energie_vue, 45.0 * delta), energie_vue)
	var plein: bool = vie >= vie_max and (not GameState.has_fruit or essence.energie >= essence.maximum() - 0.5)
	if en_mer:
		plein = vie >= vie_max and coque >= coque_max
	if not plein or essence.refus > 0.0 or _danger():
		_reveil = CALME
	_reveil -= delta
	var montrer: bool = _reveil > 0.0 or not Reglages.valeur("ecran_calme")
	modulate.a = move_toward(modulate.a, 1.0 if montrer else 0.0, (6.0 if montrer else 1.2) * delta)
	scale = Vector2.ONE * float(Reglages.valeur("taille_barres"))
	queue_redraw()


func _danger() -> bool:
	if Engine.get_process_frames() % 10 != 0:
		return false
	for n in get_tree().get_nodes_in_group("ennemi"):
		if n is Node3D and not n.get("mort") and n.global_position.distance_squared_to(_joueur.global_position) < 324.0:
			return true
	return false


func _draw() -> void:
	if not is_instance_valid(_joueur) or modulate.a <= 0.0:
		return
	var fruit: bool = GameState.has_fruit and _joueur.pouvoir != null
	var x := CENTRE.x + RAYON - 2.0
	var bas := vie / vie_max < 0.3
	var secousse := Vector2(sin(_temps * 70.0), cos(_temps * 53.0)) * 2.5 * _choc
	var teinte := ROUGE.lightened(0.18 + 0.18 * sin(_temps * 5.0)) if bas else ROUGE
	_barre(Rect2(Vector2(x, 12) + secousse, Vector2(270, 19)), vie_vue / vie_max, perte / vie_max, teinte, Color(1.0, 0.86, 0.62, 0.85), 1)
	# Le bouclier : un liseré clair par-dessus la vie tant qu'on se protège.
	if _joueur.en_garde:
		_contour(Rect2(Vector2(x - 2, 9), Vector2(275, 25)), Color(0.6, 0.85, 1.0, 0.75 + 0.25 * sin(_temps * 9.0)), 2.0)
	_ecrire("%d / %d" % [vie, vie_max], Vector2(x + 14, 27), 15, Color.WHITE)
	if en_mer:
		_barre(Rect2(x - 2, 35, 236, 14), coque / coque_max, coque / coque_max, BOIS, BOIS, 3)
		_ecrire("Coque %d / %d" % [coque, coque_max], Vector2(x + 14, 47), 12, Color.WHITE)
	elif fruit:
		_pouvoir(x)
	if garde < 0.995:
		var l := (268.0 if not (fruit or en_mer) else 150.0)
		var y := 36.0 if not (fruit or en_mer) else 53.0
		draw_rect(Rect2(x + 6, y, l, 4), NUIT)
		draw_rect(Rect2(x + 6, y, l * garde, 4), Color(0.35, 0.65, 1.0))
	_medaillon(fruit)


## La couleur du fruit ; un fruit rouge tire vers l'orange, pour ne pas se confondre avec la vie.
func _teinte() -> Color:
	var c: Color = _joueur.pouvoir.couleur
	if c.s > 0.4 and (c.h < 0.045 or c.h > 0.93):
		return Color.from_hsv(0.075, c.s, maxf(c.v, 0.9))
	return c


func _pouvoir(x: float) -> void:
	var essence: Node = _joueur.essence
	var c := _teinte()
	var stade: int = essence.stade()
	var m: float = essence.maximum()
	# Elle s'allonge avec la réserve et les stades.
	var long := 175.0 + (m - 100.0) * 1.0
	var ou := Vector2(x - 2.0, 35.0)
	if essence.refus > 0.0:
		ou.x += sin(_temps * 60.0) * 5.0 * essence.refus
	var r := Rect2(ou, Vector2(long, 13))
	var teinte := c.lerp(Color(1.0, 0.3, 0.25), essence.refus * 0.7)
	_barre(r, energie_vue / m, perte_energie / m, teinte, c.lightened(0.6), 2)
	# La matière du fruit : des lueurs qui coulent dans la barre.
	var plein := r.size.x * clampf(energie_vue / m, 0.0, 1.0)
	for i in 5:
		var p := fposmod(_temps * 26.0 + i * 47.0, 235.0)
		if p < plein - 14.0:
			draw_line(r.position + Vector2(p + 6, 11), r.position + Vector2(p + 13, 3), Color(1, 1, 1, 0.22), 2.5, true)
	# Des crans tous les 25 ; au premier stade, la barre est encore fendillée.
	for i in range(1, int(m / 25.0) + 1):
		var px := r.size.x * i * 25.0 / m
		if px < r.size.x - 4.0:
			draw_line(r.position + Vector2(px, 9), r.position + Vector2(px, 13), Color(0, 0, 0, 0.5), 1.5)
	if stade == 1:
		for p: float in [38.0, 97.0, 141.0]:
			draw_polyline([r.position + Vector2(p, 0), r.position + Vector2(p + 5, 5), r.position + Vector2(p + 2, 8), r.position + Vector2(p + 7, 13)],
				Color(0.05, 0.04, 0.05, 0.75), 1.4, true)
	# Un joyau au bout par stade gagné.
	for i in stade - 1:
		_losange(r.position + Vector2(r.size.x + 9.0 + 13.0 * i, 6.5), 6.0, c.lightened(0.25), OR)


func _medaillon(fruit: bool) -> void:
	var stade: int = _joueur.essence.stade() if fruit else 1
	var c: Color = _teinte() if fruit else ROUGE
	# Pétales, puis rayons qui tournent.
	if stade >= 2:
		var nombre: int = [0, 0, 4, 8, 12][stade]
		var tourne := _temps * (0.5 if stade >= 4 else 0.0) + PI / 4.0
		for i in nombre:
			var a := tourne + TAU * i / nombre
			var d := Vector2.from_angle(a)
			var cote := d.orthogonal() * (6.0 if nombre < 8 else 4.0)
			var pointe := CENTRE + d * (RAYON + (8.0 if stade < 4 or i % 2 == 0 else 5.0))
			draw_colored_polygon([CENTRE + d * (RAYON - 3.0) + cote, pointe, CENTRE + d * (RAYON - 3.0) - cote], OR if i % 2 == 0 else c.lightened(0.2))
	draw_circle(CENTRE, RAYON + 2.0, Color(0.09, 0.06, 0.05, 0.95), true, -1.0, true)
	draw_circle(CENTRE, RAYON - 3.5, c.darkened(0.55), true, -1.0, true)
	draw_circle(CENTRE - Vector2(4, 5), RAYON - 10.0, Color(c.lightened(0.1), 0.35), true, -1.0, true)
	draw_arc(CENTRE, RAYON, 0.0, TAU, 48, OR.darkened(0.55), 3.0, true)
	if not fruit:
		_coeur(CENTRE + Vector2(0, 1), 8.0 + 0.8 * sin(_temps * 5.0), Color(1.0, 0.75, 0.7))
		return
	var essence: Node = _joueur.essence
	var n: int = essence.niveau()
	var part := 1.0
	if n < essence.NIVEAU_MAX:
		part = float(int(essence.fiche()["xp"]) - essence.seuil(n)) / (essence.seuil(n + 1) - essence.seuil(n))
	if part > 0.0:
		draw_arc(CENTRE, RAYON, -PI / 2.0, -PI / 2.0 + TAU * part, 48, OR, 3.0, true)
	var texte := str(n)
	var l := Titre.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_ecrire(texte, CENTRE + Vector2(-l / 2.0, 8.5), 24, Color(1.0, 0.95, 0.85), Titre)
	# Un point attend d'être placé.
	if essence.points_libres() > 0:
		var ou := CENTRE + Vector2(16, 16 + sin(_temps * 4.0))
		draw_circle(ou, 8.0, OR, true, -1.0, true)
		draw_line(ou - Vector2(4, 0), ou + Vector2(4, 0), Color(0.15, 0.09, 0.04), 2.5)
		draw_line(ou - Vector2(0, 4), ou + Vector2(0, 4), Color(0.15, 0.09, 0.04), 2.5)


## Une barre au bout biseauté, ombrée de haut en bas. `biais` : force du biseau.
func _barre(r: Rect2, part: float, trace: float, c: Color, claire: Color, biais: int) -> void:
	draw_colored_polygon(_forme(r.grow(2.5), 1.0), Color(0.09, 0.06, 0.05, 0.9))
	draw_colored_polygon(_forme(r, 1.0), NUIT)
	if trace > part + 0.003:
		draw_colored_polygon(_forme(r, trace), claire)
	if part > 0.01:
		var f := _forme(r, part)
		draw_polygon(f, PackedColorArray([c.lightened(0.28), c.lightened(0.28), c.darkened(0.3), c.darkened(0.3)]))
		draw_line(f[0] + Vector2(2, 2.5), f[1] + Vector2(-1, 2.5), Color(1, 1, 1, 0.3), 1.5)
	_contour(r.grow(1.5), OR.darkened(0.15 * biais), 1.3)


func _forme(r: Rect2, part: float) -> PackedVector2Array:
	var l := maxf(r.size.x * clampf(part, 0.0, 1.0), 1.0)
	var b := minf(r.size.y * 0.45, l)
	return [r.position, r.position + Vector2(l, 0), r.position + Vector2(l - b, r.size.y), r.position + Vector2(0, r.size.y)]


func _contour(r: Rect2, c: Color, large: float) -> void:
	var f := _forme(r, 1.0)
	f.append(f[0])
	draw_polyline(f, c, large, true)


func _losange(ou: Vector2, t: float, c: Color, bord: Color) -> void:
	var f := PackedVector2Array([ou + Vector2(0, -t), ou + Vector2(t * 0.8, 0), ou + Vector2(0, t), ou + Vector2(-t * 0.8, 0)])
	draw_colored_polygon(f, c)
	f.append(f[0])
	draw_polyline(f, bord, 1.4, true)


func _coeur(ou: Vector2, t: float, c: Color) -> void:
	var f := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		f.append(ou + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * t / 16.0)
	draw_colored_polygon(f, c)


func _ecrire(texte: String, ou: Vector2, taille: int, c: Color, police: Font = null) -> void:
	if police == null:
		police = get_theme_default_font()
	draw_string_outline(police, ou, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 5, Color(0.05, 0.03, 0.02, 0.9))
	draw_string(police, ou, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)
