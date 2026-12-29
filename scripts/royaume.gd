extends "res://scripts/ile.gd"
## Un royaume : une très grande île au sol sculpté (terrain_royaume.gd) couverte de forêts (foret_royaume.gd).
## Tout ce qu'on y trouve est décrit dans un fichier de données (orvelane.gd).
## Rien n'est affiché tant que le joueur est loin : le sol, les bâtisses puis les habitants arrivent à mesure qu'il approche.

const Iles := preload("res://scripts/iles.gd")
const TerrainRoyaume := preload("res://scripts/terrain_royaume.gd")
const Foret := preload("res://scripts/foret_royaume.gd")
const Lieu := preload("res://scripts/lieux_royaume.gd")
const Donnees := preload("res://scripts/orvelane.gd")
const Fanal := preload("res://scripts/fanal_royaume.gd")

## Distances : à la côte pour le sol et les bâtisses, au bord d'un lieu pour ses habitants.
const AFFICHER := 700.0
const PEUPLER := 200.0
const CACHER := 380.0

@export var id := "orvelane"

var terrain: TerrainRoyaume
var foret: Foret
var lieux := {}
var fanal: Node3D
var recolte: Node3D
## Lieux où les ennemis cherchent leur chemin (lu par chemins.gd) : centre et rayon.
var zones_chemins: Array[Dictionary] = []
var pret := false
var _en_cours := false
var _attente := 0.0
var _place_prise: Array[Vector3] = []


func _ready() -> void:
	rayon = Iles.ILES[id]["rayon"]
	nom_ile = Iles.ILES[id]["nom"]
	super._ready()
	terrain = TerrainRoyaume.new()
	terrain.name = "Terrain"
	add_child(terrain)
	a_un_ponton = true
	zone_ponton = Rect2(-435, 30, 46, 12)
	bout_du_ponton = Vector3(-431, 3.9, 40.8)
	for cle in Donnees.LIEUX:
		var f: Dictionary = Donnees.LIEUX[cle].duplicate(true)
		var l := Lieu.new()
		l.name = "Lieu_" + cle
		l.cle = cle
		l.id = id
		l.fiche = f
		l.donnees = Donnees
		l.terrain = terrain
		l.niveau = Iles.ILES[id]["niveau"]
		l.position = Vector3(f["centre"].x, 0, f["centre"].y)
		l.rotation.y = deg_to_rad(f.get("rot", 0.0))
		lieux[cle] = l
		if f.has("ennemis"):
			zones_chemins.append({"lieu": l, "centre": l.position, "rayon": f["rayon"] + 12.0})
		for b in f.get("batisses", []):
			var p: Vector3 = l.transform * Vector3(b[1], 0, b[2])
			_place_prise.append(Vector3(p.x, p.z, b[4].get("r", 5.5)))
	var grotte: Vector3 = preload("res://scripts/grottes.gd").GROTTES[id]["entree"]
	_place_prise.append(Vector3(grotte.x, grotte.y, 8.0))
	_placer_maisons()
	for cle in lieux:
		add_child(lieux[cle])
	GameState.partie_chargee.connect(_verifier_missions)


# --- Où poser les maisons ---------------------------------------------------------------

func _placer_maisons() -> void:
	for cle in lieux:
		var l: Lieu = lieux[cle]
		if not l.fiche.has("ronde"):
			continue
		var r: Dictionary = l.fiche["ronde"]
		var h := RandomNumberGenerator.new()
		h.seed = r["graine"]
		for i in r["nombre"]:
			var a: float = TAU * i / r["nombre"] + h.randf_range(-0.05, 0.05)
			var d: float = r["rayon"] + h.randf_range(-1.0, 2.5)
			_essayer_maison(l, l.position + Vector3(sin(a) * d, 0, cos(a) * d), a + PI + h.randf_range(-0.12, 0.12), h.randi() % 6)
	for rue in Donnees.RUES:
		var h := RandomNumberGenerator.new()
		h.seed = rue["graine"]
		var points: Array = rue["points"]
		for i in points.size() - 1:
			var a := Vector2(points[i][0], points[i][1])
			var b := Vector2(points[i + 1][0], points[i + 1][1])
			var n: int = maxi(1, int(a.distance_to(b) / rue["pas"]))
			var cote := (b - a).normalized().orthogonal()
			for k in n + 1:
				for s in [-1.0, 1.0]:
					var p: Vector2 = a.lerp(b, float(k) / n) + cote * s * (rue["ecart"] + h.randf_range(0.0, 1.8))
					_essayer_maison(lieux["place"], Vector3(p.x, 0, p.y), atan2(-cote.x * s, -cote.y * s) + h.randf_range(-0.1, 0.1), h.randi() % 6)


## Pose une maison si l'endroit est libre, hors des routes et des champs, et pas trop pentu.
func _essayer_maison(l: Lieu, p: Vector3, angle: float, v: int) -> void:
	for z in _place_prise:
		if Vector2(p.x - z.x, p.z - z.y).length() < z.z + 4.6:
			return
	var m: Array = Lieu.MAISONS[v]
	var t := Transform3D(Basis(Vector3.UP, angle), p)
	var devant: Vector3 = t * Vector3(0, 0, m[1] * 0.5 + 0.8)
	var y := terrain.altitude(devant.x, devant.z)
	if y < 1.6:
		return
	for x in [-0.5, 0.0, 0.5]:
		for z in [-0.5, 0.0, 0.5]:
			var q: Vector3 = t * Vector3(m[0] * x, 0, m[1] * z)
			var c := terrain.masque(q.x, q.z)
			var e := terrain.altitude(q.x, q.z) - y
			if c.g > 0.2 or e > 1.7 or e < -4.0:
				return
			if c.r > 0.4 and not l.fiche.has("ronde"):
				return
			if _sur_la_route(q.x, q.z, 3.2):
				return
	_place_prise.append(Vector3(p.x, p.z, 4.6))
	# En repère du lieu, à la hauteur du pas de la porte.
	var local := l.transform.affine_inverse() * p
	l.fiche["batisses"].append(["maison_posee", local.x, local.z, rad_to_deg(angle), {"v": v, "y": y + 0.12}])


static func _segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


func _sur_la_route(x: float, z: float, ecart: float) -> bool:
	for r in Donnees.ROUTES:
		for i in r.size() - 1:
			if _segment(Vector2(x, z), Vector2(r[i][0], r[i][1]), Vector2(r[i + 1][0], r[i + 1][1])) < ecart:
				return true
	return false


# --- Côte et débarquement ----------------------------------------------------------------

func distance_a_la_cote(p: Vector3) -> float:
	var q := Vector2(p.x - global_position.x, p.z - global_position.z)
	return q.length() - terrain.rayon_cote(q.x, q.y)


func point_de_debarquement(p: Vector3) -> Variant:
	var bout := to_global(bout_du_ponton)
	if Vector2(p.x - bout.x, p.z - bout.z).length() < 11.0:
		return bout
	if distance_a_la_cote(p) < 8.0:
		var q := to_local(p)
		var d := Vector2(q.x, q.z).normalized()
		var r := terrain.rayon_cote(q.x, q.z)
		# On remonte jusqu'à avoir les pieds au sec.
		for i in 12:
			var s := d * (r - 2.0 - i)
			var y := terrain.altitude(s.x, s.y)
			if y > 0.5:
				return to_global(Vector3(s.x, y + 0.6, s.y))
	return null


## Le lieu habité le plus proche : c'est là que le joueur se réveille.
func refuge(p: Vector3) -> Vector3:
	var q := to_local(p)
	var mieux := Vector3.INF
	for cle in lieux:
		var l: Lieu = lieux[cle]
		if l.fiche.has("refuge"):
			var r: Vector3 = l.transform * Vector3(l.fiche["refuge"][0], 0, l.fiche["refuge"][1])
			if Vector2(r.x - q.x, r.z - q.z).length() < Vector2(mieux.x - q.x, mieux.z - q.z).length() or mieux == Vector3.INF:
				mieux = r
	mieux.y = terrain.altitude(mieux.x, mieux.z) + 0.6
	return to_global(mieux)


func nom_du_refuge(p: Vector3) -> String:
	var r := to_local(refuge(p))
	for cle in lieux:
		if Vector2(lieux[cle].position.x - r.x, lieux[cle].position.z - r.z).length() < 25.0:
			return lieux[cle].fiche["nom"]
	return nom_ile


# --- Affichage au fil du voyage -----------------------------------------------------------

func _process(delta: float) -> void:
	_attente -= delta
	if _attente > 0.0:
		return
	_attente = 0.25
	var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
	if joueur == null:
		return
	var p := joueur.global_position
	var bateau := get_tree().get_first_node_in_group("barque_joueur") as Node3D
	if bateau and not joueur.is_visible_in_tree():
		p = bateau.global_position
	if not pret:
		if not _en_cours and distance_a_la_cote(p) < AFFICHER:
			_afficher()
		return
	_suivre(p, false)


func _afficher(vite := false) -> void:
	_en_cours = true
	terrain.afficher()
	_poser_lac()
	foret = Foret.new()
	foret.name = "Foret"
	foret.terrain = terrain
	foret.zones_libres = zones_libres()
	add_child(foret)
	for cle in lieux:
		if vite:
			lieux[cle].batir(true)
		else:
			await lieux[cle].batir()
	fanal = Fanal.new()
	fanal.name = "Feu"
	fanal.position = Vector3(104, terrain.altitude(104, -121), -121)
	add_child(fanal)
	recolte = preload("res://scripts/recolte_royaume.gd").new()
	recolte.name = "Recolte"
	recolte.terrain = terrain
	recolte.zones_libres = foret.zones_libres
	add_child(recolte)
	await foret.semer()
	pret = true
	_verifier_missions()


## Endroits gardés sans arbres ni buissons (x, z, rayon).
func zones_libres() -> Array[Vector3]:
	var z: Array[Vector3] = []
	for p in _place_prise:
		if p.z > 0.0:
			z.append(Vector3(p.x, p.y, p.z + 1.0))
	for cle in lieux:
		var f: Dictionary = lieux[cle].fiche
		z.append(Vector3(f["centre"].x, f["centre"].y, f["rayon"] - 4.0))
	var lac: Dictionary = Donnees.LAC
	z.append(Vector3(lac["centre"].x, lac["centre"].y, lac["rayon"] - 1.0))
	return z


func _suivre(p: Vector3, vite: bool) -> void:
	var q := to_local(p)
	if recolte and q.y < 300.0:
		recolte.suivre(q)
	for cle in lieux:
		var l: Lieu = lieux[cle]
		var d := Vector2(l.position.x - q.x, l.position.z - q.z).length()
		var bord: float = d - l.fiche["rayon"]
		if bord < PEUPLER and not l.peuple:
			l.peupler(vite)
			if not vite:
				return  # un lieu à la fois
		if not vite:
			l.surveiller_camp(d)
		# Loin d'ici, les habitants s'arrêtent (les bâtisses restent visibles).
		if l.peuple:
			var actif := bord < CACHER
			if l.get_meta("actif", true) != actif:
				l.set_meta("actif", actif)
				l.process_mode = Node.PROCESS_MODE_INHERIT if actif else Node.PROCESS_MODE_DISABLED
				for n in l.get_children():
					if n.has_method("interagir") and n.has_method("texte_invite") and n.get("est_ouvert") == null:
						n.visible = actif
	_verifier_missions()


## Baron déjà vaincu ou fanal déjà allumé avant d'avoir accepté la mission : ça compte quand même.
func _verifier_missions() -> void:
	for m in [["baron_ronce", "chef_orvelane"], ["fanal_rallume", "fanal_orvelane"]]:
		if GameState.drapeaux.get(m[1], false) and GameState.etat_mission(m[0]) == GameState.MISSION_EN_COURS and not GameState.mission_reussie(m[0]):
			GameState.ajouter_compteur(m[0])


func _poser_lac() -> void:
	var lac: Dictionary = Donnees.LAC
	var d := CylinderMesh.new()
	d.top_radius = lac["rayon"] + 6.0
	d.bottom_radius = d.top_radius
	d.height = 0.01
	d.radial_segments = 48
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/eau_dormante.gdshader")
	m.set_shader_parameter("bruit", terrain.bruit())
	m.set_shader_parameter("rides", preload("res://assets/textures/vagues_normale.png"))
	m.set_shader_parameter("fond", Color(0.05, 0.16, 0.17))
	m.set_shader_parameter("part_lentilles", 0.12)
	m.set_shader_parameter("lueur", Color.BLACK)
	var eau := MeshInstance3D.new()
	eau.name = "Lac"
	eau.mesh = d
	eau.material_override = m
	eau.position = Vector3(lac["centre"].x, lac["eau"], lac["centre"].y)
	eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(eau)


## Pour les tests et les photos : tout construire d'un coup autour d'un point.
func tout_preparer(p: Vector3) -> void:
	if not pret:
		if _en_cours:
			while not pret:
				await get_tree().process_frame
		else:
			await _afficher(true)
	_suivre(p, true)
	foret.finir(to_local(p))
