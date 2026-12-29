extends Control
## Boussole en haut de l'écran : elle tourne avec la caméra.
## Elle montre les points cardinaux, les îles, l'objectif de la quête (losange doré
## et distance), les missions annexes (pastilles de couleur, scripts/reperes.gd) et, si la vigie fait partie de l'équipage, les navires ennemis (points rouges).
## Le nord est vers -Z.

## Angle visible de chaque côté du centre.
const DEMI_CHAMP := PI / 2.0
const CARDINAUX := {"N": 0.0, "E": PI / 2.0, "S": PI, "O": -PI / 2.0}
const Reperes = preload("res://scripts/reperes.gd")
const COULEUR_FOND := Color(0.1, 0.07, 0.04, 0.6)
const COULEUR_TRAIT := Color(0.95, 0.85, 0.6, 0.8)
const COULEUR_OBJECTIF := Color(1, 0.8, 0.25)
const COULEUR_ILE := Color(0.55, 0.85, 0.55)
const COULEUR_ENNEMI := Color(0.95, 0.25, 0.2)


func _process(_delta: float) -> void:
	queue_redraw()


## Direction (en radians) d'un point vu depuis « depuis » : 0 = nord, PI/2 = est.
static func cap_vers(depuis: Vector3, vers: Vector3) -> float:
	return atan2(vers.x - depuis.x, -(vers.z - depuis.z))


## Position horizontale sur la boussole, ou NAN si hors du champ.
func _abscisse(cap: float, cap_camera: float) -> float:
	var ecart := wrapf(cap - cap_camera, -PI, PI)
	if absf(ecart) > DEMI_CHAMP:
		return NAN
	return size.x / 2.0 + ecart / DEMI_CHAMP * size.x / 2.0


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var police := get_theme_default_font()
	var oeil := camera.global_position
	var avant := -camera.global_basis.z
	var cap_camera := atan2(avant.x, -avant.z)
	var milieu := size.y / 2.0

	draw_rect(Rect2(Vector2.ZERO, size), COULEUR_FOND)
	# Petits traits tous les 15 degrés, et les points cardinaux.
	for i in 24:
		var x := _abscisse(deg_to_rad(i * 15.0), cap_camera)
		if not is_nan(x):
			draw_line(Vector2(x, size.y - 6), Vector2(x, size.y), COULEUR_TRAIT, 1.0)
	for lettre in CARDINAUX:
		var x := _abscisse(CARDINAUX[lettre], cap_camera)
		if not is_nan(x):
			var couleur := Color(1, 0.45, 0.35) if lettre == "N" else Color.WHITE
			draw_string(police, Vector2(x - 20, milieu + 7), lettre,
				HORIZONTAL_ALIGNMENT_CENTER, 40, 20, couleur)

	# Les îles (sauf celle où l'on se trouve). Les noms ne se chevauchent pas :
	# si deux îles sont dans la même direction, seul le nom de la plus proche s'affiche.
	var iles := get_tree().get_nodes_in_group("ile")
	iles.sort_custom(func(a, b): return a.distance_a_la_cote(oeil) < b.distance_a_la_cote(oeil))
	var noms_places: Array[float] = []
	for ile in iles:
		if ile.distance_a_la_cote(oeil) < 0.0:
			continue
		var x := _abscisse(cap_vers(oeil, ile.global_position), cap_camera)
		if not is_nan(x):
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 6, size.y - 2), Vector2(x + 6, size.y - 2), Vector2(x, size.y - 12)]), COULEUR_ILE)
			var libre := true
			for autre in noms_places:
				if absf(autre - x) < 130.0:
					libre = false
			if libre:
				noms_places.append(x)
				draw_string(police, Vector2(x - 90, size.y + 16), ile.nom_ile,
					HORIZONTAL_ALIGNMENT_CENTER, 180, 13, COULEUR_ILE)

	# Les navires ennemis, repérés par la vigie.
	if GameState.a_dans_equipage("vigie"):
		for navire in get_tree().get_nodes_in_group("navire"):
			if not navire.has_method("est_ennemi"):
				continue
			var x := _abscisse(cap_vers(oeil, navire.global_position), cap_camera)
			if not is_nan(x):
				draw_circle(Vector2(x, 9), 5.0, COULEUR_ENNEMI)

	# Les missions annexes : une pastille de couleur (la même que dans la liste), avec la distance.
	var distances: Array[float] = []
	for mission in Reperes.missions(get_tree(), oeil):
		var ou: Vector3 = mission["position"]
		var x := _abscisse(cap_vers(oeil, ou), cap_camera)
		var hors_champ := is_nan(x)
		if hors_champ:
			x = size.x - 5.0 if wrapf(cap_vers(oeil, ou) - cap_camera, -PI, PI) > 0.0 else 5.0
		draw_circle(Vector2(x, milieu), 5.0 if hors_champ else 7.5, Color(0.05, 0.04, 0.03, 0.9))
		draw_circle(Vector2(x, milieu), 3.6 if hors_champ else 5.8, mission["couleur"])
		if mission["finie"] and not hors_champ:
			draw_string(police, Vector2(x - 8, milieu + 5), "?", HORIZONTAL_ALIGNMENT_CENTER, 16, 13, Color(0.05, 0.04, 0.03))
		if not hors_champ and distances.all(func(autre: float) -> bool: return absf(autre - x) > 46.0):
			distances.append(x)
			draw_string_outline(police, Vector2(x - 40, size.y + 32), "%d m" % roundi(Vector2(ou.x - oeil.x, ou.z - oeil.z).length()),
				HORIZONTAL_ALIGNMENT_CENTER, 80, 13, 4, Color(0, 0, 0, 0.7))
			draw_string(police, Vector2(x - 40, size.y + 32), "%d m" % roundi(Vector2(ou.x - oeil.x, ou.z - oeil.z).length()),
				HORIZONTAL_ALIGNMENT_CENTER, 80, 13, mission["couleur"])

	# L'objectif de la quête.
	if GameState.a_un_objectif:
		var cap := cap_vers(oeil, GameState.objectif)
		var x := _abscisse(cap, cap_camera)
		var distance := Vector2(GameState.objectif.x - oeil.x, GameState.objectif.z - oeil.z).length()
		if is_nan(x):
			# Hors du champ : une flèche sur le bord, du bon côté.
			var a_droite := wrapf(cap - cap_camera, -PI, PI) > 0.0
			x = size.x - 10.0 if a_droite else 10.0
			var pointe := 8.0 if a_droite else -8.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(x + pointe, milieu), Vector2(x - pointe, milieu - 8), Vector2(x - pointe, milieu + 8)]),
				COULEUR_OBJECTIF)
		else:
			draw_colored_polygon(PackedVector2Array([
				Vector2(x, milieu - 10), Vector2(x + 8, milieu), Vector2(x, milieu + 10), Vector2(x - 8, milieu)]),
				COULEUR_OBJECTIF)
			draw_string(police, Vector2(x - 60, size.y + 32), "%d m" % roundi(distance),
				HORIZONTAL_ALIGNMENT_CENTER, 120, 16, COULEUR_OBJECTIF)

	# Repère central.
	draw_line(Vector2(size.x / 2.0, 0), Vector2(size.x / 2.0, 6), Color.WHITE, 2.0)
