extends Node3D
## Tapis de vrais brins d'herbe (MultiMesh) sur les collines et les plaques vertes d'une île.
## Placé au centre de l'île. Découpé en carrés, cachés au loin, pour rester rapide.

const CARRE := 12.0

## Rayon du plateau où poussent les plaques (0 = seulement sur la colline).
@export var rayon_vert := 0.0
## Altitude du plateau.
@export var plateau := 1.0
## La colline (sphère) : centre local et rayon ; rayon 0 = pas de colline.
@export var centre_colline := Vector3.ZERO
@export var rayon_colline := 0.0
## Sol sculpté (scripts/relief.gd) : l'herbe suit alors ses hauteurs et sa couche verte.
var relief: Node3D = null
## Hauteur des brins (1 = herbe courte ; roseaux : 3 ou plus) et bande d'altitude où ils poussent.
var allonge := 1.0
var bande := Vector2(1.0, 60.0)
## Touffes par mètre carré.
@export var densite := 9.0
@export var pied := Color(0.10, 0.17, 0.05)
@export var pointe := Color(0.43, 0.52, 0.20)
## À laisser libre, en coordonnées globales : (x, z, rayon). Vide : on reprend celles du décor.
@export var zones_libres: Array[Vector3] = []

## Plan du sol (Île du Départ, voir scripts/decor_depart.gd) : il décide alors où l'herbe pousse.
@export var suit_le_plan := false
## Plan du sol propre à cette île (centré sur elle) et largeur couverte, en mètres.
@export var plan_sol: Texture2D
@export var cote_plan := 80.0
const DecorDepart = preload("res://scripts/decor_depart.gd")
var _plan: Image
var _murs: Array = []

var matiere: ShaderMaterial


## Même formule que dans scenes/world/sol.gdshader.
static func verdure(x: float, z: float) -> float:
	return (sin(x * 0.11 + 1.3 * sin(z * 0.07)) + sin(z * 0.13 + 1.7 * sin(x * 0.09)) + 0.5 * sin(x * 0.31 + z * 0.27)) / 2.5


func _ready() -> void:
	add_to_group("herbe")
	matiere = ShaderMaterial.new()
	matiere.shader = preload("res://scenes/world/herbe.gdshader")
	matiere.set_shader_parameter("pied", pied)
	matiere.set_shader_parameter("pointe", pointe)
	if suit_le_plan:
		_plan = DecorDepart.image()
		_murs = DecorDepart.batiments(get_parent().get_parent())
	elif plan_sol:
		_plan = plan_sol.get_image()
	_semer()


func _process(_delta: float) -> void:
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur:
		matiere.set_shader_parameter("joueur", joueur.global_position)


func _semer() -> void:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 77
	var pas := 1.0 / sqrt(densite)
	var portee := rayon_vert
	if rayon_colline > 0.0:
		portee = maxf(portee, Vector2(centre_colline.x, centre_colline.z).length() + rayon_colline)
	portee = minf(portee, get_parent().get("rayon") - 5.0) if get_parent().get("rayon") != null else portee
	var carres := {}
	var n := int(portee / pas)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var x := (i + hasard.randf_range(-0.6, 0.6)) * pas
			var z := (j + hasard.randf_range(-0.6, 0.6)) * pas
			if x * x + z * z > portee * portee:
				continue
			var y := plateau
			var sur_colline := false
			if rayon_colline > 0.0:
				var dx := x - centre_colline.x
				var dz := z - centre_colline.z
				var reste := rayon_colline * rayon_colline - dx * dx - dz * dz
				if reste > 0.0 and centre_colline.y + sqrt(reste) > plateau:
					y = centre_colline.y + sqrt(reste)
					sur_colline = true
			var gx := global_position.x + x
			var gz := global_position.z + z
			if relief != null:
				y = relief.altitude(x, z)
				if y < bande.x or y > bande.y or relief.normale(x, z).y < 0.8:
					continue
				if plan_sol and hasard.randf() > smoothstep(0.35, 0.85, DecorDepart.plan(_plan, x, z, cote_plan).g):
					continue
				if not plan_sol and allonge < 2.0 and relief.couche(x, z, y) < hasard.randf_range(0.0, 0.3):
					continue
			elif _plan:
				var c := DecorDepart.plan(_plan, x, z, cote_plan) if plan_sol else DecorDepart.plan(_plan, gx, gz)
				if hasard.randf() > smoothstep(0.2, 0.75, c.g) * (1.0 - 0.6 * c.b) or DecorDepart.dans_un_batiment(_murs, gx, gz, 0.1):
					continue
			elif not sur_colline:
				var v := verdure(gx, gz) - smoothstep(rayon_vert * 0.72, rayon_vert, sqrt(x * x + z * z)) * 1.6
				if v < 0.12 or hasard.randf() > v * 3.0:
					continue
			if _libre(gx, gz):
				continue
			var cle := Vector2i(floori(x / CARRE), floori(z / CARRE))
			if not carres.has(cle):
				carres[cle] = []
			var taille := hasard.randf_range(0.65, 1.25)
			carres[cle].append(Transform3D(Basis(Vector3.UP, hasard.randf() * TAU).scaled(Vector3(1.0 + (allonge - 1.0) * 0.35, taille * allonge, 1.0 + (allonge - 1.0) * 0.35)), Vector3(x, y - 0.03, z)))
	var brin := touffe()
	for cle in carres:
		var liste: Array = carres[cle]
		# Mélangé : on peut n'en montrer qu'une partie (réglage des graphismes) sans trou visible.
		for k in range(liste.size() - 1, 0, -1):
			var autre := hasard.randi_range(0, k)
			var garde = liste[k]
			liste[k] = liste[autre]
			liste[autre] = garde
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = brin
		mm.instance_count = liste.size()
		var milieu := Vector3((cle.x + 0.5) * CARRE, liste[0].origin.y, (cle.y + 0.5) * CARRE)
		for k in liste.size():
			var t: Transform3D = liste[k]
			t.origin -= milieu
			mm.set_instance_transform(k, t)
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = matiere
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = milieu
		m.visibility_range_end = 60.0 if _plan else 85.0
		m.visibility_range_end_margin = 12.0
		add_child(m)


func regler_densite(part: float) -> void:
	for m in get_children():
		if m is MultiMeshInstance3D:
			m.multimesh.visible_instance_count = int(m.multimesh.instance_count * part)


func _libre(x: float, z: float) -> bool:
	for zone in zones_libres:
		if (x - zone.x) * (x - zone.x) + (z - zone.y) * (z - zone.y) < zone.z * zone.z:
			return true
	return false


## Une touffe : dix brins fins, courbés, de tailles différentes.
static func touffe() -> ArrayMesh:
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 10:
		var angle := TAU * b / 10.0 + 0.7 * b
		var dehors := Vector3(cos(angle), 0, sin(angle))
		var cote := Vector3(-dehors.z, 0, dehors.x) * 0.013
		var base := dehors * (0.03 + 0.055 * (b % 4))
		var h := 0.2 + 0.06 * ((b * 3) % 7)
		var milieu := base + dehors * 0.05 + Vector3.UP * h * 0.6
		var bout := base + dehors * (0.12 + 0.035 * (b % 4)) + Vector3.UP * h
		var points := [base - cote, base + cote, milieu + cote * 0.7, milieu - cote * 0.7, bout]
		var hauts := [0.0, 0.0, 0.6, 0.6, 1.0]
		for k in [0, 1, 2, 0, 2, 3, 3, 2, 4]:
			outil.set_normal(dehors)
			outil.set_uv(Vector2(0.5, hauts[k]))
			outil.add_vertex(points[k])
	return outil.commit()
