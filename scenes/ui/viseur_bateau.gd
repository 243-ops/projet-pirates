extends Control
## Le viseur des canons : courbe du boulet, cercle où il tombera sur l'eau, navire verrouillé et recharge.
## Quand un artilleur tient les canons, il ne reste que la marque du navire qu'il vise et son nom.

const Mer = preload("res://scripts/mer.gd")
const Navigation = preload("res://scripts/navigation.gd")
const CLAIR := Color(1.0, 0.95, 0.8, 0.95)
const ROUGE := Color(1.0, 0.35, 0.25)
const OR := Color(1.0, 0.78, 0.32)
const OMBRE := Color(0, 0, 0, 0.55)

var bateau: Node3D
var _police: Font = preload("res://assets/polices/texte.ttf")
var _lisse := Vector3.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	bateau = get_tree().get_first_node_in_group("barque_joueur") as Node3D
	visible = bateau != null and bateau.pilote != null and not GameState.en_dialogue
	if visible:
		queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or bateau == null or bateau.pilote == null:
		return
	var v: Dictionary = bateau.visee()
	var auto: String = bateau.artilleur()
	var pret: float = 1.0 - clampf(bateau.recharge_canon / bateau.delai_canon(), 0.0, 1.0)
	var cible: Node3D = v["cible"]
	if cible:
		_cadre(camera, cible, v, auto, pret)
	if auto != "":
		if cible == null:
			_texte(size * Vector2(0.5, 0.0) + Vector2(0, 128), "%s surveille l'horizon" % auto, 16, CLAIR)
		return
	_lisse = v["point"] if _lisse.distance_to(v["point"]) > 60.0 else _lisse.lerp(v["point"], 0.35)
	var couleur := ROUGE if cible else CLAIR
	# La courbe du boulet, en pointillés de plus en plus gros.
	var direction: Vector3 = v["direction"]
	var hausse := Navigation.angle_de_tir(v["portee"], bateau.FORCE_CANON)
	var depart := bateau.global_position + Vector3.UP * 1.6 + direction * 2.0
	var elan: Vector3 = (direction * cos(hausse) + Vector3.UP * sin(hausse)) * bateau.FORCE_CANON
	var duree: float = v["portee"] / (bateau.FORCE_CANON * cos(hausse))
	for i in range(2, 13):
		var t := duree * i / 13.0
		var p := depart + elan * t + Vector3.DOWN * 4.9 * t * t
		if not camera.is_position_behind(p):
			draw_circle(camera.unproject_position(p), 2.6, Color(couleur, 0.25 + 0.05 * i))
	# Le point de chute : un cercle couché sur les vagues.
	var tour := PackedVector2Array()
	var croix := PackedVector2Array()
	for i in 33:
		var q := _lisse + Vector3(cos(TAU * i / 32.0), 0, sin(TAU * i / 32.0)) * 2.6
		q.y = Mer.hauteur(q.x, q.z) + 0.15
		if camera.is_position_behind(q):
			return
		tour.append(camera.unproject_position(q))
		if i % 8 == 0 and i < 32:
			croix.append(tour[-1])
	draw_polyline(tour, OMBRE, 6.0, true)
	draw_polyline(tour, couleur, 2.8, true)
	var milieu := (croix[0] + croix[2]) * 0.5
	for p in croix:
		draw_line(p, p.lerp(milieu, 0.45), couleur, 2.4)
	draw_circle(milieu, 2.5, couleur)
	# La recharge : un anneau qui se remplit, doré quand le canon est prêt.
	var o := milieu + Vector2(0, -34)
	draw_arc(o, 11.0, 0, TAU, 28, OMBRE, 6.0, true)
	draw_arc(o, 11.0, -PI / 2.0, -PI / 2.0 + TAU * pret, 28, OR if pret >= 1.0 else CLAIR, 3.5, true)
	if pret >= 1.0:
		draw_circle(o, 4.0, OR)
	if cible == null:
		_texte(milieu + Vector2(0, 30), "%d m" % roundi(v["portee"]), 15, CLAIR)


## Quatre coins autour du navire visé, et sa distance.
func _cadre(camera: Camera3D, navire: Node3D, v: Dictionary, auto: String, pret: float) -> void:
	var milieu := navire.global_position + Vector3.UP * 2.0
	if camera.is_position_behind(milieu):
		return
	var o := camera.unproject_position(milieu)
	var d := camera.global_position.distance_to(milieu)
	var demi := clampf(navire.rayon_coque * 1.5 / d * size.y * 0.75, 22.0, 170.0)
	var bouge := demi + 5.0 * (1.0 - pret)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var coin: Vector2 = o + s * bouge
		for t in [[6.0, OMBRE], [3.0, OR if auto != "" else ROUGE]]:
			draw_line(coin, coin - Vector2(s.x * demi * 0.4, 0), t[1], t[0])
			draw_line(coin, coin - Vector2(0, s.y * demi * 0.4), t[1], t[0])
	var texte := "%d m" % roundi(v["portee"])
	_texte(o + Vector2(0, bouge + 20.0), ("%s vise  ·  " % auto if auto != "" else "") + texte, 15, CLAIR)


func _texte(o: Vector2, texte: String, taille: int, couleur: Color) -> void:
	draw_string_outline(_police, o + Vector2(-150, 0), texte, HORIZONTAL_ALIGNMENT_CENTER, 300, taille, 5, Color(0, 0, 0, 0.75))
	draw_string(_police, o + Vector2(-150, 0), texte, HORIZONTAL_ALIGNMENT_CENTER, 300, taille, couleur)
