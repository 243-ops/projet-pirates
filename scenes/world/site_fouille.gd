extends "res://scripts/decor_code.gd"
## Un chantier de fouille : une grande pierre gravée couchée dans son talus, encore sous la terre, un carré de cordes et quelques outils.
## Posé par scripts/pages_de_pierre.gd ; la fouille elle-même est l'écran scenes/ui/fouille.gd.

signal demandee(ile: String)

const Fouilles := preload("res://scripts/fouilles.gd")
const Ecran := preload("res://scenes/ui/fouille.gd")
const Modeles := preload("res://scripts/ressources_modeles.gd")
const LARGE := 3.3
const HAUTE := 2.5
## Couleur de la terre du talus selon l'île (sinon : terre brune).
const TERRES := {"givre": ["neige", Color(1, 1, 1)], "sablier": ["sable", Color(1.0, 0.82, 0.60)], "recif": ["sable", Color(0.95, 0.90, 0.82)],
	"ilot": ["sable", Color(1.0, 0.95, 0.85)], "depart": ["sable", Color(1.0, 0.93, 0.80)], "braisebec": ["terre", Color(0.42, 0.40, 0.40)],
	"coques": ["sable", Color(0.80, 0.78, 0.74)], "mycelia": ["humus", Color(0.85, 0.80, 0.75)], "marais": ["humus", Color(0.75, 0.75, 0.65)]}

@export var distance_interaction := 3.6
var ile := "depart"
var _gravure: ShaderMaterial
var _eclat: Node3D
var _lanterne: OmniLight3D


func _ready() -> void:
	_hasard.seed = hash("site " + ile)
	_dessiner(_talus, 170.0)
	_dessiner(_piquets, 60.0)
	_pierre_gravee()
	_outils_poses()
	_bloc(Vector3(0, 0.55, -0.75), Vector3(LARGE + 0.4, 1.1, 1.9), "Pierre")
	_eclat = Modeles.eclat(1.9)
	_eclat.position.z = 0.35
	add_child(_eclat)
	add_to_group("interactif")
	rafraichir()


## Avant : terre et coin visible. Après : pierre propre, cassures recollées, une petite lanterne laissée là.
func rafraichir() -> void:
	var faite := Fouilles.a_la_page(ile)
	_gravure.set_shader_parameter("couverte", 0.0 if faite else 1.0)
	_gravure.set_shader_parameter("fissures", 0.8 if faite else 0.0)
	_eclat.visible = not faite


func texte_invite() -> String:
	if Fouilles.a_la_page(ile):
		return "E : relire « %s »" % Fouilles.SITES[ile]["nom"]
	return "E : fouiller" if GameState.drapeaux.get("archeologue", 0) else "E : regarder la pierre"


func interagir(_joueur: Node3D) -> void:
	demandee.emit(ile)


## Le haut de la dalle est appuyé au talus : elle penche de 38° vers celui qui la regarde.
func _repere() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-52.0)), Vector3(0, 0.98, -0.42))


func _pierre_gravee() -> void:
	# Contour cassé, face gravée légèrement en creux, tranche épaisse.
	var tour := PackedVector2Array()
	for i in 44:
		var a := TAU * i / 44.0
		var d := Vector2(cos(a), sin(a))
		var bord := d / maxf(absf(d.x), absf(d.y))
		tour.append(bord * 0.5 * (1.0 - _hasard.randf() * 0.045) - Vector2(0, 0))
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tranche := SurfaceTool.new()
	tranche.begin(Mesh.PRIMITIVE_TRIANGLES)
	var au_large := func(p: Vector2, z: float) -> Vector3: return Vector3(p.x * LARGE, p.y * HAUTE, z)
	for i in tour.size():
		var p := tour[i]
		var q := tour[(i + 1) % tour.size()]
		for s in [Vector2.ZERO, q, p]:
			face.set_normal(Vector3.BACK)
			face.set_uv(Vector2(s.x + 0.5, 0.5 - s.y))
			face.add_vertex(au_large.call(s, 0.16))
		var dehors := Vector3(p.x + q.x, p.y + q.y, 0.15).normalized()
		for s: Array in [[p, 0.16], [q, 0.16], [q * 1.05, -0.2], [p, 0.16], [q * 1.05, -0.2], [p * 1.05, -0.2]]:
			tranche.set_normal(dehors)
			tranche.set_uv(Vector2(float(i), s[1]))
			tranche.add_vertex(au_large.call(s[0], s[1]))
	face.generate_tangents()
	_gravure = ShaderMaterial.new()
	_gravure.shader = load("res://scenes/world/fresque_pierre.gdshader")
	_gravure.set_shader_parameter("relief", load("res://assets/textures/fresques/%s.png" % ile))
	_gravure.set_shader_parameter("grain", Atelier._nuages())
	_gravure.set_shader_parameter("graines", Ecran.graines(ile))
	var terre: Array = TERRES.get(ile, ["terre", Color(0.9, 0.8, 0.7)])
	var brune: Color = Color(0.27, 0.20, 0.13) * terre[1] if terre[0] != "neige" else Color(0.80, 0.84, 0.90)
	_gravure.set_shader_parameter("sable", Vector3(brune.r, brune.g, brune.b))
	var vue := MeshInstance3D.new()
	vue.name = "Gravure"
	vue.mesh = face.commit()
	vue.material_override = _gravure
	vue.transform = _repere()
	vue.visibility_range_end = 120.0
	add_child(vue)
	var cote := MeshInstance3D.new()
	cote.mesh = tranche.commit()
	cote.material_override = _pierre("roche", Color(1.35, 1.26, 1.12), 0.55, 0.0, 0.85)
	cote.transform = _repere()
	cote.visibility_range_end = 120.0
	add_child(cote)


func _terre(texture: String, teinte: Color, echelle: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEXTURES + texture + "_couleur.jpg")
	m.albedo_color = teinte
	if ResourceLoader.exists(TEXTURES + texture + "_normale.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(TEXTURES + texture + "_normale.jpg")
	m.roughness = 0.97
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * echelle
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Le talus : un dos de terre derrière la pierre, et le bourrelet de déblais devant.
func _talus() -> void:
	var terre: Array = TERRES.get(ile, ["terre", Color(0.9, 0.8, 0.7)])
	var m := _terre(terre[0], terre[1], 0.45)
	var bruit := FastNoiseLite.new()
	bruit.seed = hash(ile)
	bruit.frequency = 0.55
	var haut := func(x: float, z: float) -> float:
		var dos := 1.72 * exp(-pow(x / 2.15, 4.0)) * exp(-pow((z + 1.75) / 1.15, 2.0))
		var bourrelet := 0.30 * exp(-pow((Vector2(x / 1.25, z - 0.35).length() - 2.0) / 0.42, 2.0)) * smoothstep(-0.6, 0.8, z)
		var loin := Vector2(x / 3.4, (z + 0.5) / 3.3).length()
		return (dos + bourrelet) * (1.0 + 0.22 * bruit.get_noise_2d(x * 2.0, z * 2.0)) + 0.05 * bruit.get_noise_2d(x * 5.0, z * 5.0) + 0.07 - 0.55 * smoothstep(0.72, 1.0, loin)
	var pas := 0.24
	for j in 30:
		for i in 30:
			var x := (i - 15) * pas
			var z := (j - 17) * pas
			if Vector2(x / 3.5, (z + 0.5) / 3.4).length() > 1.05:
				continue
			var coins := []
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p: Vector2 = Vector2(x, z) + c * pas
				coins.append(Vector3(p.x, haut.call(p.x, p.y), p.y))
			_a._quad(m, coins, Vector3.UP, [], [], true)
	# Quelques cailloux sortis de la fouille.
	var caillou: Mesh = Nature.variantes("boulder_01")[0]
	var unite := 1.0 / caillou.get_aabb().get_longest_axis_size()
	for i in 13:
		var a := _hasard.randf_range(0.1, PI - 0.1)
		var c := Vector3(cos(a) * 2.6, 0, 0.35 + sin(a) * 2.0) + Vector3(_hasard.randf_range(-0.4, 0.4), 0, _hasard.randf_range(-0.3, 0.3))
		c.y = haut.call(c.x, c.z) - 0.02
		_poser("boulder_01", 0, c, _hasard.randf() * 360.0, _hasard.randf_range(0.12, 0.42) * unite).visibility_range_end = 45.0


## Le carré de fouille : quatre piquets, deux cordes, un fanion.
func _piquets() -> void:
	var bois := _bois(1.15)
	var coins := [Vector3(-2.35, 0, -0.9), Vector3(-2.5, 0, 1.9), Vector3(2.5, 0, 1.9), Vector3(2.35, 0, -0.9)]
	for i in 4:
		var c: Vector3 = coins[i]
		c.y = _sol_ici(c)
		coins[i] = c
		_a._tube(bois, c + Vector3.DOWN * 0.3, c + Vector3(_hasard.randf_range(-0.05, 0.05), 0.85, _hasard.randf_range(-0.05, 0.05)), 0.035, 0.028)
	for h: float in [0.42, 0.72]:
		_a._cordage(coins[0] + Vector3.UP * h, coins[1] + Vector3.UP * h, 0.011, 0.06)
		_a._cordage(coins[2] + Vector3.UP * h, coins[3] + Vector3.UP * h, 0.011, 0.06)
	var rouge := _toile(Color(0.55, 0.10, 0.07))
	rouge.cull_mode = BaseMaterial3D.CULL_DISABLED
	var haut: Vector3 = coins[1] + Vector3.UP * 0.84
	_a._quad(rouge, [haut, haut + Vector3(0.30, -0.02, 0.05), haut + Vector3(0.28, -0.20, 0.07), haut + Vector3(0, -0.18, 0)], Vector3(0, 0, 1))


func _sol_ici(p: Vector3) -> float:
	var g := to_global(p)
	var t := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * 3.0, g + Vector3.DOWN * 3.0, 1))
	return to_local(t.position).y if not t.is_empty() else 0.0


func _outils_poses() -> void:
	for o in [["wooden_bucket_01", Vector3(1.85, 0, 1.0), 20.0, 0.95], ["wooden_broom", Vector3(2.32, 0, -0.55), 10.0, 0.9]]:
		var p: Vector3 = o[1]
		p.y = _sol_ici(p) + (0.06 if o[0] == "wooden_bucket_01" else 0.0)
		_poser(o[0], 0, p, o[2], o[3])
