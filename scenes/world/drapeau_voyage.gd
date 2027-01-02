extends Node3D
## Le drapeau de voyage d'une île (scripts/voyage.gd). Il se plante tout seul près de la côte, sur un sol plat ;
## gris et en bas du mât tant que l'île est inconnue, il monte et prend ses couleurs quand le joueur débarque.

const Iles = preload("res://scripts/iles.gd")
const Lieux = preload("res://scripts/lieux.gd")
const HAUTEUR := 5.2
const TOILE := "shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 fond : source_color = vec3(0.72, 0.1, 0.1);
uniform float eveil = 0.0;
varying vec2 place;
void vertex() {
	place = UV;
	float t = TIME * 3.2;
	VERTEX.z += sin(UV.x * 7.0 - t) * 0.17 * UV.x + sin(UV.x * 13.0 - t * 1.7 + UV.y * 3.0) * 0.05 * UV.x;
	VERTEX.y -= UV.x * UV.x * 0.12;
	NORMAL = normalize(vec3(-cos(UV.x * 7.0 - t) * 0.7 * UV.x, 0.0, 1.0));
}
void fragment() {
	vec2 p = (place - vec2(0.45, 0.42)) * vec2(1.6, 1.0);
	float r = length(p);
	float rayons = step(0.55, fract(atan(p.y, p.x) / 6.2832 * 12.0)) * step(0.19, r) * step(r, 0.29);
	float soleil = step(r, 0.16) + rayons;
	float vague = step(abs(place.y - 0.84 - sin(place.x * 25.0) * 0.03), 0.028);
	vec3 c = mix(fond, vec3(1.0, 0.8, 0.35), clamp(soleil + vague, 0.0, 1.0));
	c *= 0.93 + 0.07 * sin(place.x * 420.0) * sin(place.y * 300.0);
	ALBEDO = mix(vec3(dot(c, vec3(0.33))) * 0.9, c, eveil);
	ROUGHNESS = 0.9;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}"
## Emplacements choisis à la main (x, z depuis le centre de l'île).
const PLACES := {"depart": Vector2(7, 51), "orvelane": Vector2(-360, 50), "valcendre": Vector2(-338, -60)}

@export var distance_interaction := 3.2
var id := ""
var pose := false
var hisse := false
var _toile := MeshInstance3D.new()
var _matiere := ShaderMaterial.new()
var _attente := 0.0


func _ready() -> void:
	add_to_group("drapeau_voyage")
	hide()
	var bois: Material = preload("res://assets/materiaux/bois.tres")
	_cylindre(0.05, 0.075, HAUTEUR, HAUTEUR * 0.5, bois)
	_cylindre(0.0, 0.11, 0.24, HAUTEUR + 0.1, _or())
	_cylindre(0.42, 0.55, 0.35, 0.12, preload("res://assets/materiaux/roche.tres"))
	_cylindre(0.13, 0.13, 0.08, 1.0, _or())
	var plan := PlaneMesh.new()
	plan.orientation = PlaneMesh.FACE_Z
	plan.size = Vector2(1.9, 1.15)
	plan.subdivide_width = 20
	plan.subdivide_depth = 3
	plan.center_offset = Vector3(1.0, 0, 0)
	_toile.mesh = plan
	var s := Shader.new()
	s.code = TOILE
	_matiere.shader = s
	_toile.material_override = _matiere
	_toile.extra_cull_margin = 0.5
	_toile.position.y = 1.2
	add_child(_toile)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 0.35
	tube.height = 2.0
	forme.shape = tube
	forme.position.y = 1.0
	corps.add_child(forme)
	add_child(corps)
	corps.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 4:
		await get_tree().physics_frame
	_planter()
	corps.process_mode = Node.PROCESS_MODE_INHERIT


func _cylindre(haut: float, bas: float, h: float, y: float, matiere: Material) -> void:
	var m := CylinderMesh.new()
	m.top_radius = haut
	m.bottom_radius = bas
	m.height = h
	m.radial_segments = 14
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = matiere
	mi.position.y = y
	add_child(mi)


func _or() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.7, 0.25)
	m.metallic = 0.9
	m.roughness = 0.35
	return m


## Cherche un sol plat près du rivage, du côté où l'on arrive, loin des hameaux et des stèles.
func _planter() -> void:
	var f: Dictionary = Iles.ILES[id]
	var centre := Vector3(f["position"].x, 0, f["position"].y)
	var pays := get_tree().current_scene.get_node_or_null("Ile_" + id) if get_tree().current_scene else null
	if PLACES.has(id):
		var p: Vector2 = PLACES[id]
		var y := 1.0
		if pays and pays.has_method("refuge"):
			y = pays.terrain.altitude(p.x, p.y)
		else:
			y = _sol(centre + Vector3(p.x, 0, p.y)).get("position", Vector3.UP).y
		global_position = centre + Vector3(p.x, y, p.y)
		pose = true
	else:
		var arrive := atan2(-centre.z, -centre.x)
		for part: float in [0.86, 0.8, 0.74, 0.9, 0.66, 0.55, 0.4]:
			for i in 24:
				var a := arrive + TAU / 24.0 * (i / 2 + i % 2) * (1.0 if i % 2 else -1.0)
				var q := Vector3(cos(a), 0, sin(a)) * float(f["rayon"]) * part
				if not Lieux.zones(id).all(func(z: Vector3) -> bool: return Vector2(q.x - z.x, q.z - z.y).length() > z.z + 1.0):
					continue
				var t := _sol(centre + q)
				if t.is_empty() or t["normal"].y < 0.93 or t["position"].y < 0.85 or t["position"].y > 3.2:
					continue
				# Il faut aussi de la place autour pour arriver.
				var libre := true
				for c: Vector3 in [Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
					var autour := _sol(centre + q + c)
					if autour.is_empty() or absf(autour["position"].y - t["position"].y) > 0.7:
						libre = false
				if libre:
					global_position = t["position"]
					pose = true
					break
			if pose:
				break
	if pose:
		show()
		add_to_group("interactif")
		if GameState.drapeaux.get("visite_" + id, false):
			_hisser(true)


func _sol(p: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 45.0, p + Vector3.DOWN * 3.0, 1))


## Où le joueur arrive : à deux pas du mât, côté terre.
func arrivee() -> Vector3:
	var vers := Vector3(Iles.ILES[id]["position"].x, 0, Iles.ILES[id]["position"].y) - global_position
	vers.y = 0.0
	var p := global_position + (vers.normalized() if vers.length() > 1.0 else Vector3.BACK) * 1.5
	var pays := get_tree().current_scene.get_node_or_null("Ile_" + id)
	if pays and pays.has_method("refuge"):
		return Vector3(p.x, pays.terrain.altitude(p.x - pays.global_position.x, p.z - pays.global_position.z) + 0.4, p.z)
	return p + Vector3.UP * 0.4


func _process(delta: float) -> void:
	_attente -= delta
	if _attente > 0.0 or not pose or hisse:
		return
	_attente = 0.4
	if GameState.drapeaux.get("visite_" + id, false):
		var joueur := get_tree().get_first_node_in_group("joueur") as Node3D
		_hisser(joueur == null or joueur.global_position.distance_to(global_position) > 260.0)


func _hisser(tout_de_suite: bool) -> void:
	hisse = true
	if tout_de_suite:
		_toile.position.y = HAUTEUR - 0.7
		_matiere.set_shader_parameter("eveil", 1.0)
		return
	var monte := create_tween().set_parallel()
	monte.tween_property(_toile, "position:y", HAUTEUR - 0.7, 2.6).set_trans(Tween.TRANS_SINE)
	monte.tween_method(func(v: float) -> void: _matiere.set_shader_parameter("eveil", v), 0.0, 1.0, 2.6)
	Sons.jouer("coffre", global_position)
	if GameState.drapeaux.get("premier_drapeau", false) or id != "depart":
		GameState.afficher_message("Drapeau hissé : %s ! Tu peux y revenir d'un coup depuis ta carte (M)." % Iles.ILES[id]["nom"])
	GameState.drapeaux["premier_drapeau"] = true


func texte_invite() -> String:
	return "E : voyager vers une île déjà visitée" if hisse else "E : regarder le drapeau"


func interagir(_joueur: Node3D) -> void:
	if not hisse:
		GameState.afficher_message("Le drapeau n'est pas encore hissé.")
		return
	var carte := get_tree().current_scene.get_node_or_null("Carte")
	if carte:
		carte.ouvrir.call_deferred()
