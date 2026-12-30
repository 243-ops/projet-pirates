extends Node3D
## La Vieille Dormeuse elle-même : tête, cou, nageoires et queue (assets/fabrique/dormeuse.glb, sculpté par outils/dormeuse.py), posés autour
## de la carapace par ile_thematique.gd (repère de carapace.gd : +X vers la tête). Elle respire, elle souffle par les narines, et un œil
## s'entrouvre quand on l'a débarrassée de Maître Rabot. On peut lui murmurer à l'oreille (murmure_dormeuse.gd).

const Effets := preload("res://scripts/effets.gd")
const Atelier := preload("res://scripts/atelier.gd")
const TEXTURES := "res://assets/polyhaven/textures/"
const OEIL := Vector3(55.4, 5.55, 3.35)
const RAYON_OEIL := 1.42
const NARINE := Vector3(62.6, 4.75, 0.72)
## Un souffle complet (s).
const SOUFFLE := 14.0

var _peau: ShaderMaterial
var _hauts: Array[Node3D] = []
var _bas: Array[Node3D] = []
var _temps := 0.0
var _souffle_fait := false
var _ouvert := 0.0
var _regarde := 0.0


func _ready() -> void:
	var sculpture: Node3D = load("res://assets/fabrique/dormeuse.glb").instantiate()
	var corps := StaticBody3D.new()
	corps.name = "Corps"
	corps.add_to_group("modele_solide")
	var vue := MeshInstance3D.new()
	vue.mesh = (sculpture.find_child("Peau") as MeshInstance3D).mesh
	_peau = _matiere(false)
	vue.material_override = _peau
	corps.add_child(vue)
	var forme := CollisionShape3D.new()
	forme.shape = (sculpture.find_child("Solide") as MeshInstance3D).mesh.create_trimesh_shape()
	corps.add_child(forme)
	add_child(corps)
	sculpture.free()
	var paupiere := _matiere(true)
	for cote: float in [1.0, -1.0]:
		_monter_oeil(cote, paupiere)
	var murmure: Node3D = load("res://scripts/murmure_dormeuse.gd").new()
	murmure.name = "Murmure"
	murmure.position = Vector3(56.6, 1.6, -7.2)
	murmure.bete = self
	add_child(murmure)
	if GameState.drapeaux.get("chef_dormeuse", false):
		_ouvert = 0.45


func _matiere(paupiere: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/peau_tortue.gdshader")
	m.set_shader_parameter("grain", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + "roche_normale.jpg"))
	m.set_shader_parameter("mousse", load(TEXTURES + "lande_couleur.jpg"))
	m.set_shader_parameter("bruit", Atelier._nuages())
	m.set_shader_parameter("paupiere", paupiere)
	return m


func _monter_oeil(cote: float, paupiere: Material) -> void:
	var orbite := Node3D.new()
	orbite.name = "Oeil"
	orbite.position = OEIL * Vector3(1, 1, cote)
	# Il regarde de côté, un peu vers l'avant.
	orbite.rotation.y = deg_to_rad(16.0 if cote > 0.0 else 164.0)
	add_child(orbite)
	var globe := MeshInstance3D.new()
	var boule := SphereMesh.new()
	boule.radius = RAYON_OEIL * 0.93
	boule.height = boule.radius * 2.0
	globe.mesh = boule
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/oeil_tortue.gdshader")
	m.set_shader_parameter("bruit", Atelier._nuages())
	globe.material_override = m
	orbite.add_child(globe)
	for haut in [true, false]:
		var pivot := Node3D.new()
		var peau := MeshInstance3D.new()
		peau.mesh = _coque(1.0 if haut else -1.0)
		peau.material_override = paupiere
		pivot.add_child(peau)
		orbite.add_child(pivot)
		(_hauts if haut else _bas).append(pivot)


## Demi-coquille plissée, bord épais : la paupière du haut (sens 1) ou du bas (-1).
func _coque(sens: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nu := 48
	var nv := 22
	var point := func(i: int, j: int) -> Vector3:
		var a := TAU * (i % nu) / nu
		var e := lerpf(-0.05, PI * 0.5, float(j) / nv)
		var pli := 0.028 * sin(e * 21.0) * sin(clampf(e * 2.0, 0.0, PI)) + 0.012 * sin(a * 23.0 + e * 5.0)
		var bord := 0.07 * exp(-pow((e - 0.03) / 0.07, 2.0))
		var r := RAYON_OEIL * (1.0 + pli + bord)
		return Vector3(cos(a) * cos(e) * r, sens * sin(e) * r, sin(a) * cos(e) * r)
	for i in nu:
		for j in nv:
			var ordre: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
			if sens > 0.0:
				ordre = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
			for c in ordre:
				st.add_vertex(point.call(i + c.x, j + c.y))
	st.generate_normals()
	st.index()
	return st.commit()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 240.0 * 240.0:
		return
	_temps += delta
	var t := fmod(_temps, SOUFFLE)
	# Elle inspire longtemps, elle souffle plus vite.
	var plein := smoothstep(0.0, 7.0, t) * (1.0 - smoothstep(8.0, 11.5, t))
	_peau.set_shader_parameter("respire", plein)
	if t < 8.0:
		_souffle_fait = false
	elif not _souffle_fait:
		_souffle_fait = true
		_souffler()
	var but := 0.0
	if GameState.drapeaux.get("chef_dormeuse", false):
		but = 0.45
	if _regarde > 0.0:
		_regarde -= delta
		but = 1.0
	_ouvert = lerpf(_ouvert, but, 1.0 - exp(-delta * 1.1))
	var bat := smoothstep(0.985, 1.0, sin(_temps * 0.9)) * minf(_ouvert * 2.0, 1.0)
	var angle := deg_to_rad(4.0) + (_ouvert * (1.0 - bat)) * deg_to_rad(38.0)
	for i in 2:
		_hauts[i].rotation.x = -angle
		_bas[i].rotation.x = angle * 0.55


## Elle ouvre grand les yeux un moment.
func regarder(duree: float) -> void:
	_regarde = duree


func _souffler() -> void:
	for cote: float in [1.0, -1.0]:
		var ou := to_global(NARINE * Vector3(1, 1, cote))
		Effets.bouffee(get_parent(), ou, Color(0.95, 0.93, 0.92, 0.5), 22, 1.3, 2.6, 3.4, global_basis * Vector3(3.2, 0.9, cote * 0.8), false)
	Sons.jouer("ronflement", to_global(NARINE), 2.0, 0.04)
