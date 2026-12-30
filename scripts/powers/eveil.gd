extends Node3D
## L'Éveil : pendant la Déferlante d'un fruit au dernier stade, le décor change autour du pirate. Une nappe s'étend au sol,
## des formes propres à la famille en jaillissent, et tout ennemi qui marche dessus en subit les effets.
## Le décor suit le relief et rentre dans le sol à la fin.

const Effets = preload("res://scripts/effets.gd")

const RAYON := 11.0
const NOMBRE := 46
## Forme qui pousse : "pointe" (cristal, glace, pierre), "colonne" (orgues), "tige" (plante), "bulle" (eau, brume, spore), "flamme".
const FORMES := {"eau": "bulle", "feu": "flamme", "foudre": "pointe", "ronce": "tige", "glace": "pointe", "venin": "bulle", "vent": "flamme",
	"roche": "colonne", "ombre": "flamme", "lumiere": "colonne", "corail": "tige", "sable": "pointe", "metal": "colonne", "echo": "bulle",
	"gravite": "bulle", "brume": "bulle", "lave": "flamme", "cristal": "pointe", "spore": "tige", "astre": "bulle"}

var joueur: Node3D
var duree := 8.0
var _temps := 0.0
var _coup := 0.6
var _nappe := ShaderMaterial.new()
var _pousses: Array = []


static func repandre(qui: Node3D, duree_voulue: float) -> Node3D:
	var e := new()
	e.joueur = qui
	e.duree = duree_voulue
	qui.get_parent().add_child(e)
	e.global_position = qui.global_position
	return e


func _ready() -> void:
	add_to_group("eveil")
	var plan := PlaneMesh.new()
	plan.size = Vector2.ONE * RAYON * 2.0
	_nappe.shader = preload("res://scripts/powers/nappe.gdshader")
	_nappe.set_shader_parameter("couleur", joueur.pouvoir.couleur)
	_nappe.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	_nappe.set_shader_parameter("force", 0.0)
	plan.material = _nappe
	var sol := MeshInstance3D.new()
	sol.mesh = plan
	sol.position.y = 0.25
	sol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sol)
	var lampe := OmniLight3D.new()
	lampe.light_color = joueur.pouvoir.couleur
	lampe.light_energy = 2.5
	lampe.omni_range = RAYON * 1.6
	lampe.position.y = 3.0
	add_child(lampe)
	_planter.call_deferred()


func _planter() -> void:
	var genre: String = FORMES[joueur.essence.famille()]
	var forme := _forme(genre)
	var espace := get_world_3d().direct_space_state
	var ignores: Array[RID] = [joueur.get_rid()]
	for n in get_tree().get_nodes_in_group("ennemi"):
		if n is CollisionObject3D:
			ignores.append(n.get_rid())
	for i in NOMBRE:
		# Une spirale régulière, en laissant de la place au pirate.
		var r := 2.6 + (RAYON - 3.0) * sqrt(float(i) / NOMBRE)
		var a := i * 2.399
		var p := global_position + Vector3(cos(a) * r, 0, sin(a) * r)
		var rayon := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p + Vector3.DOWN * 6.0)
		rayon.exclude = ignores
		var touche := espace.intersect_ray(rayon)
		if touche.is_empty() or touche["normal"].y < 0.5:
			continue
		var m := MeshInstance3D.new()
		m.mesh = forme
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.global_position = touche["position"]
		m.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))
		m.scale = Vector3.ONE * 0.01
		_pousses.append([m, r / RAYON * 0.7, randf_range(0.6, 1.5), randf() * TAU])


func _forme(genre: String) -> Mesh:
	var c: Color = joueur.pouvoir.couleur
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = c.lightened(0.15)
	matiere.roughness = 0.25
	matiere.emission_enabled = true
	matiere.emission = c
	matiere.emission_energy_multiplier = 0.55
	var cylindre := CylinderMesh.new()
	cylindre.radial_segments = 6
	cylindre.rings = 0
	match genre:
		"pointe":
			cylindre.top_radius = 0.0
			cylindre.bottom_radius = 0.24
			cylindre.height = 1.6
		"colonne":
			cylindre.top_radius = 0.24
			cylindre.bottom_radius = 0.27
			cylindre.height = 1.5
		"tige":
			cylindre.top_radius = 0.3
			cylindre.bottom_radius = 0.05
			cylindre.height = 1.3
			cylindre.radial_segments = 9
		"flamme":
			cylindre.top_radius = 0.0
			cylindre.bottom_radius = 0.3
			cylindre.height = 1.7
			cylindre.radial_segments = 8
			matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			matiere.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			matiere.albedo_color = Color(c, 0.5)
			matiere.emission_energy_multiplier = 1.4
		"bulle":
			var boule := SphereMesh.new()
			boule.radius = 0.4
			boule.height = 0.8
			boule.radial_segments = 16
			boule.rings = 8
			matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			matiere.albedo_color = Color(c.lightened(0.3), 0.45)
			matiere.rim_enabled = true
			boule.material = matiere
			return boule
	cylindre.material = matiere
	return cylindre


func _physics_process(delta: float) -> void:
	_temps += delta
	if _temps >= duree or not is_instance_valid(joueur):
		queue_free()
		return
	var fin := clampf((duree - _temps) / 0.8, 0.0, 1.0)
	_nappe.set_shader_parameter("force", minf(_temps * 1.6, 1.0) * fin)
	for p in _pousses:
		var m: MeshInstance3D = p[0]
		var pousse := smoothstep(0.0, 0.35, _temps - p[1]) * fin
		var vie := 1.0 + 0.12 * sin(_temps * 5.0 + p[3])
		m.scale = Vector3(p[2], maxf(p[2] * vie, 0.01), p[2]) * maxf(pousse, 0.01)
	_coup -= delta
	if _coup <= 0.0:
		_coup = 0.8
		for ennemi in get_tree().get_nodes_in_group("ennemi"):
			if ennemi is Node3D and not ennemi.get("mort") and ennemi.has_method("subir_attaque") \
					and ennemi.global_position.distance_to(global_position) < RAYON:
				ennemi.subir_attaque({"degats": int(9 * GameState.bonus_combat()), "origine": global_position, "perforant": true,
					"element": joueur.pouvoir.element, "effets": joueur.pouvoir.effets})
