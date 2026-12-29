extends "res://scripts/decor_code.gd"
## Le camp des naufrageurs, sur le Récif des Mouettes : tente en vieille voile, feu de camp, butin, pieux, guet, pavillon,
## poteau du prisonnier, épave échouée et canot tiré sur la grève. Repère : centre de l'île, sol du plateau à y = 1.

const Carcasse := preload("res://scripts/carcasse.gd")
const Navire := preload("res://scripts/navire.gd")
const SOL := 1.0
const FEU := Vector3(6, SOL, 10)
const TENTE := Vector3(12.8, SOL, 15.6)
const TOUR_TENTE := -30.0
const GUET := Vector3(20.5, SOL, 13.5)
const MAT := Vector3(3.2, SOL, 17.4)
const POTEAU := Vector3(15, SOL, 22.6)
## x, z, côté du bras.
const LANTERNES := [Vector3(10.2, 19.6, 1), Vector3(1.2, 21.4, 1)]
const BUTIN := [
	# Près du coffre.
	["wooden_crate_01", 0, 7.3, 21.9, 0.0, 12.0, 1.0], ["wooden_crate_02", 0, 6.2, 21.3, 0.0, 55.0, 1.0], ["wooden_barrels_01", 0, 10.7, 22.6, 0.0, 0.0, 1.0],
	["wicker_basket_01", 0, 8.2, 22.9, 0.0, 30.0, 1.0],
	# Derrière la tente et vers le feu.
	["wine_barrel_01", 0, 16.4, 17.6, 0.0, 80.0, 1.0], ["wooden_crate_01", 0, 17.4, 16.6, 0.0, 33.0, 1.0], ["wooden_barrels_01", 1, 3.0, 13.2, 0.0, 40.0, 1.0],
	["wooden_bucket_01", 0, 7.9, 11.6, 0.0, 0.0, 1.0], ["wooden_stool_01", 0, 9.0, 8.7, 0.0, 20.0, 1.0],
	["wine_bottles_01", 0, 4.6, 12.1, 0.0, 0.0, 1.0], ["wooden_bowl_01", 0, 7.2, 8.4, 0.0, 0.0, 1.0],
	# Sous la tente.
	["wicker_basket_02", 0, 13.9, 14.2, 0.0, 10.0, 1.0], ["jug_01", 0, 12.4, 13.6, 0.0, 0.0, 1.0],
]
## Pieux taillés, en arc : début, fin (degrés) autour du camp.
const PIEUX := [[-28.0, -4.0], [24.0, 44.0], [150.0, 172.0]]

static var _feu: ShaderMaterial
var _lampe: OmniLight3D
var _temps := 0.0


func _ready() -> void:
	_hasard.seed = 88
	_dessiner(_foyer, 70.0)
	_dessiner(_charpente, 130.0)
	_dessiner(_palissade, 90.0)
	_tente()
	_flammes()
	_pavillon()
	_garnir(BUTIN, SOL)
	_accrocher(LANTERNES, SOL)
	var ecu := _poser("kite_shield", 0, Vector3(5.75, SOL + 0.7, 20.75), 200.0, 1.0)
	ecu.rotation_degrees.x = -14.0
	_bloc(POTEAU + Vector3.UP * 1.2, Vector3(0.34, 2.4, 0.34))
	_bloc(FEU + Vector3.UP * 0.2, Vector3(1.0, 0.5, 1.0), "Feu")
	_bloc(MAT + Vector3.UP * 3.0, Vector3(0.3, 6.0, 0.3))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_bloc(GUET + Vector3(x * 1.2, 1.5, z * 1.2), Vector3(0.3, 3.0, 0.3))
	for i in 3:
		await get_tree().physics_frame
	_epave()
	_canot()


func _process(delta: float) -> void:
	_temps += delta
	if _lampe:
		_lampe.light_energy = 3.0 + sin(_temps * 11.0) * 0.25 + sin(_temps * 17.3 + 1.0) * 0.3 + sin(_temps * 5.1) * 0.2


func _sol(x: float, z: float) -> float:
	var g := to_global(Vector3(x, 0, z))
	var t := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP * 12.0, g + Vector3.DOWN * 5.0, 1))
	return to_local(t.position).y if not t.is_empty() else 0.0


# --- Pièces dessinées -----------------------------------------------------------------------------

func _foyer() -> void:
	var charbon := Atelier._unie(Color(0.025, 0.022, 0.02), 0.95, 0.0)
	var cendre := Atelier._unie(Color(0.26, 0.25, 0.235), 1.0, 0.0)
	var braise := Atelier._unie(Color(1.0, 0.22, 0.03), 1.0, 0.0, 3.0)
	var fer := Atelier._unie(Color(0.06, 0.055, 0.05), 0.65, 0.6)
	var bois := _bois(1.1)
	for i in 13:
		var a := TAU * i / 13.0 + _hasard.randf_range(-0.1, 0.1)
		Nature.poser(self, "rock_moss_set_02", FEU + Vector3(cos(a) * 0.78, -0.03, sin(a) * 0.78), _hasard.randf() * 360.0, _hasard.randf_range(0.13, 0.2), i)
	_a._tour(cendre, [Vector2(0.74, -0.02), Vector2(0.55, 0.035), Vector2(0.25, 0.08), Vector2(0, 0.09)], Transform3D(Basis.IDENTITY, FEU), 16)
	for i in 6:
		var a := TAU * i / 6.0 + _hasard.randf_range(-0.2, 0.2)
		var pied := FEU + Vector3(cos(a) * 0.56, 0.06, sin(a) * 0.56)
		var tete := FEU + Vector3(cos(a + 2.7) * 0.1, 0.42 + 0.03 * i, sin(a + 2.7) * 0.1)
		_a._tube(bois, pied, pied.lerp(tete, 0.42), 0.055, 0.052, 8)
		_a._tube(charbon, pied.lerp(tete, 0.4), tete, 0.054, 0.034, 8)
	for i in 34:
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 0.42
		var t := _hasard.randf_range(0.03, 0.065)
		_a._boite(braise if i % 3 == 0 else charbon, Vector3(t, t * 0.7, t * 1.3), _a._ici(FEU + Vector3(cos(a) * r, 0.1, sin(a) * r), Vector3(_hasard.randf(), a, 0)))
	# Trépied et marmite.
	var haut := FEU + Vector3(0, 1.95, 0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		_a._tube(bois, FEU + Vector3(cos(a) * 1.15, 0, sin(a) * 1.15), haut + Vector3(-cos(a) * 0.12, 0.18, -sin(a) * 0.12), 0.036, 0.026, 7)
	_enrouler(haut, 0.06, 4)
	_a._tube(fer, haut, FEU + Vector3(0, 1.22, 0), 0.008, 0.008, 5)
	var m := Transform3D(Basis.IDENTITY, FEU + Vector3(0, 0.84, 0))
	_a._tour(fer, [Vector2(0, 0), Vector2(0.13, 0.015), Vector2(0.2, 0.08), Vector2(0.225, 0.17), Vector2(0.2, 0.26), Vector2(0.215, 0.29), Vector2(0.19, 0.29), Vector2(0.18, 0.24), Vector2(0, 0.24)], m, 18)
	for c in [-1.0, 1.0]:
		_a._tube(fer, FEU + Vector3(c * 0.2, 1.11, 0), FEU + Vector3(0, 1.26, 0), 0.007, 0.007, 5)
	# Troncs pour s'asseoir.
	for s in [[Vector3(3.6, 0, 8.4), 1.95, 62.0], [Vector3(7.0, 0, 13.0), 1.7, 8.0], [Vector3(8.6, 0, 6.9), 1.5, 130.0]]:
		var p: Vector3 = s[0] + Vector3.UP * (SOL + 0.17)
		var d := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(s[2])) * float(s[1]) * 0.5
		var ecorce := _bois(0.95)
		_a._tube(ecorce, p - d, p + d, 0.22, 0.19, 12)
		for bout in [[p - d, -d, 0.215], [p + d, d, 0.185]]:
			var axe: Vector3 = bout[1].normalized()
			_a._tube(_bois(1.5), bout[0] - axe * 0.02, bout[0] + axe * 0.006, bout[2], bout[2] - 0.01, 12)
		_bloc(p, Vector3(float(s[1]), 0.4, 0.4), "Tronc", s[2])


func _charpente() -> void:
	var bois := _bois(1.25)
	var vieux := _bois(1.5)
	# Tente : deux chevalets, un faîtage, des haubans et leurs piquets.
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(TOUR_TENTE)), TENTE)
	for z in [-2.3, 2.3]:
		for c in [-1.0, 1.0]:
			_a._tube(bois, t * Vector3(c * 2.0, -0.1, z), t * Vector3(-c * 0.18, 2.72, z), 0.05, 0.036, 7)
		_enrouler(t * Vector3(0, 2.5, z), 0.075, 3)
		_a._cordage(t * Vector3(0, 2.52, z), t * Vector3(0, 0.05, z * 1.75), 0.013, 0.05)
		_a._tube(bois, t * Vector3(0, -0.1, z * 1.72), t * Vector3(0, 0.26, z * 1.8), 0.026, 0.02, 6)
	_a._tube(bois, t * Vector3(0, 2.5, -2.75), t * Vector3(0, 2.5, 2.75), 0.042, 0.036, 8)
	for c in [-1.0, 1.0]:
		for z in [-2.0, -0.7, 0.7, 2.0]:
			var pied := t * Vector3(c * 2.35, 0.02, z)
			_a._tube(bois, pied + Vector3.DOWN * 0.1, pied + t.basis * Vector3(c * 0.07, 0.2, 0), 0.02, 0.016, 6)
			_a._cordage(t * Vector3(c * 1.98, 0.24, z), pied + Vector3.UP * 0.12, 0.009, 0.0)
	# Couchage : paillasse, couverture, sac en guise d'oreiller.
	var laine := _toile(Color(0.3, 0.12, 0.09))
	_a._boite(_toile(Color(0.5, 0.42, 0.27)), Vector3(0.86, 0.13, 1.9), t * Transform3D(Basis.IDENTITY, Vector3(-0.85, 0.07, -0.7)))
	_a._boite(laine, Vector3(0.92, 0.05, 1.15), t * Transform3D(Basis(Vector3.UP, 0.05), Vector3(-0.85, 0.155, -0.35)))
	_sac(_toiles()[0], t * Transform3D(Basis(Vector3.RIGHT, 1.45).scaled(Vector3.ONE * 0.6), Vector3(-0.85, 0.2, -1.75)))
	for i in 3:
		_sac(_toiles()[i], t * Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(1.0 + 0.1 * i, 0.0, -1.8 + i * 0.55)))
	# Le mât du pavillon.
	_a._tube(bois, MAT + Vector3.DOWN * 0.3, MAT + Vector3(0.12, 6.3, 0.05), 0.085, 0.05, 9)
	_a._cordage(MAT + Vector3(0.12, 6.1, 0.05), MAT + Vector3(0.2, 1.1, 0.1), 0.009, 0.06)
	_enrouler(MAT + Vector3(0.02, 1.1, 0.0), 0.085, 4)
	for i in 5:
		var a := TAU * i / 5.0
		Nature.poser(self, "rock_moss_set_02", MAT + Vector3(cos(a) * 0.24, -0.04, sin(a) * 0.24), i * 77.0, 0.16, i + 2)
	# Le poteau de Pépin et ses cordes.
	_a._tube(vieux, POTEAU + Vector3.DOWN * 0.2, POTEAU + Vector3(0.03, 2.45, 0), 0.15, 0.125, 10)
	for h in [0.95, 1.3]:
		_enrouler(POTEAU + Vector3(0.01, h, 0), 0.15, 5)
	_a._cordage(POTEAU + Vector3(-0.16, 0.98, 0), POTEAU + Vector3(-0.75, 0.02, 0.3), 0.014, 0.12)
	_a._lover(POTEAU + Vector3(-0.95, 0.02, 0.4), 0.2)
	_guet(bois, vieux)


## Petit guet de bois flotté, face au large.
func _guet(bois: Material, vieux: Material) -> void:
	var y := 2.9
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_a._tube(bois, GUET + Vector3(x * 1.35, -0.3, z * 1.35), GUET + Vector3(x * 1.05, 4.9 if z > 0.0 else 4.6, z * 1.05), 0.095, 0.07, 8)
			_enrouler(GUET + Vector3(x * 1.16, y - 0.1, z * 1.16), 0.1, 4)
	for c in [-1.0, 1.0]:
		for k in [-1.0, 1.0]:
			_a._tube(bois, GUET + Vector3(k * 1.3, 0.3, c * 1.3), GUET + Vector3(-k * 1.15, y - 0.3, c * 1.16), 0.045, 0.04, 7)
			_a._tube(bois, GUET + Vector3(c * 1.3, 0.3, k * 1.3), GUET + Vector3(c * 1.16, y - 0.3, -k * 1.15), 0.045, 0.04, 7)
		_a._tube(bois, GUET + Vector3(-1.5, y - 0.1, c * 1.16), GUET + Vector3(1.5, y - 0.1, c * 1.16), 0.07, 0.06, 8)
		_a._tube(bois, GUET + Vector3(c * 1.09, y + 0.85, -1.3), GUET + Vector3(c * 1.09, y + 0.85, 1.3), 0.042, 0.036, 7)
	_a._tube(bois, GUET + Vector3(1.09, y + 0.9, -1.3), GUET + Vector3(-1.09, y + 0.9, -1.3), 0.036, 0.042, 7)
	for i in 11:
		var x := -1.32 + i * 0.264
		_a._boite(vieux if i % 3 else bois, Vector3(0.24, 0.045, _hasard.randf_range(2.6, 3.0)), _a._ici(GUET + Vector3(x, y + 0.01 + _hasard.randf_range(0, 0.012), _hasard.randf_range(-0.06, 0.06)), Vector3(0, _hasard.randf_range(-0.03, 0.03), 0)))
	# Échelle, côté camp.
	for c in [-0.24, 0.24]:
		_a._tube(bois, GUET + Vector3(-2.15, 0, c), GUET + Vector3(-1.38, y + 0.6, c), 0.038, 0.032, 7)
	for i in 9:
		var k := (i + 1) / 10.0
		var p := GUET + Vector3(lerpf(-2.15, -1.38, k), (y + 0.6) * k, 0)
		_a._tube(vieux, p + Vector3(0, 0, -0.31), p + Vector3(0, _hasard.randf_range(-0.03, 0.03), 0.31), 0.02, 0.02, 6)
	_bloc(GUET + Vector3(0, y, 0), Vector3(2.8, 0.12, 2.8), "Plancher")


func _palissade() -> void:
	var bois := _bois(1.1)
	var taille := _bois(1.7)
	for arc in PIEUX:
		var n := int((arc[1] - arc[0]) / 2.6)
		var lie := []
		for i in n + 1:
			var a := deg_to_rad(lerpf(arc[0], arc[1], float(i) / n))
			var dehors := Vector3(cos(a), 0, sin(a))
			var p := Vector3(10, SOL, 14.5) + dehors * (11.6 if arc[0] < 100.0 else 10.2)
			if Vector2(p.x, p.z).length() > 28.5:
				continue
			var haut := _hasard.randf_range(1.35, 1.9)
			var tete := p + dehors * (0.55 + _hasard.randf_range(0, 0.25)) + Vector3(_hasard.randf_range(-0.12, 0.12), haut, _hasard.randf_range(-0.12, 0.12))
			_a._tube(bois, p + Vector3.DOWN * 0.3, tete, 0.075, 0.065, 8)
			_a._tube(taille, tete, tete + (tete - p).normalized() * 0.3, 0.064, 0.006, 8)
			lie.append(p.lerp(tete, 0.55))
			if i % 2 == 0:
				_bloc(p + dehors * 0.3 + Vector3.UP * 0.8, Vector3(0.7, 1.6, 0.9), "Pieu", -rad_to_deg(a))
		for i in lie.size() - 1:
			_a._tube(bois, lie[i], lie[i + 1], 0.035, 0.035, 6)


# --- Toiles, feu ----------------------------------------------------------------------------------

func _voile(teinte: Color, pieces := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/toile_usee.gdshader")
	m.set_shader_parameter("trame", Atelier.TISSU)
	m.set_shader_parameter("bruit", Atelier._nuages())
	m.set_shader_parameter("teinte", Vector3(teinte.r, teinte.g, teinte.b))
	m.set_shader_parameter("pieces", pieces)
	return m


## Une toile : `forme(u, v)` → position, `bord(u, v)` → Vector2(distance au bord libre, liberté au vent).
func _tendre(large: float, long: float, nu: int, nv: int, forme: Callable, bord: Callable, matiere: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			st.set_uv(Vector2(u * large, v * long))
			st.set_uv2(bord.call(u, v))
			st.add_vertex(forme.call(u, v))
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			for s in [0, 1, nu + 2, 0, nu + 2, nu + 1]:
				st.add_index(k + s)
	st.generate_normals()
	st.generate_tangents()
	var vue := MeshInstance3D.new()
	vue.mesh = st.commit()
	vue.material_override = matiere
	vue.visibility_range_end = 140.0
	add_child(vue)
	return vue


func _tente() -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(TOUR_TENTE)), TENTE)
	var nuages := FastNoiseLite.new()
	nuages.frequency = 0.55
	# u : d'un bord à l'autre par-dessus le faîte ; v : de l'arrière à l'avant.
	var forme := func(u: float, v: float) -> Vector3:
		var c := u * 2.0 - 1.0
		var z := lerpf(-2.45, 2.45, v)
		var k := absf(c)
		# La toile pend entre le faîtage et les piquets, et fait des poches.
		var creux := sin(k * PI) * (0.13 + 0.05 * cos(z * 4.8)) + sin(k * PI) * nuages.get_noise_2d(c * 4.0, z * 2.0) * 0.16
		var y := lerpf(2.55, 0.12, k) - creux - sin(v * PI) * 0.09 * (1.0 - k)
		var pince := 0.06 * absf(sin((z + 2.0) * PI / 1.33)) * k * k
		return t * Vector3(c * (2.05 - pince) - signf(c) * creux * 0.5, y + pince, z)
	var bord := func(u: float, v: float) -> Vector2:
		return Vector2(minf(minf(u, 1.0 - u) * 6.6, minf(v, 1.0 - v) * 4.9), 0.12 * sin(u * PI * 2.0) * sin(u * PI * 2.0) * sin(v * PI))
	_tendre(6.6, 4.9, 44, 26, forme, bord, _voile(Color(0.4, 0.32, 0.2)))
	# Fond de la tente et auvent rouge passé, relevé sur deux perches.
	var fond := func(u: float, v: float) -> Vector3:
		var large := 2.02 * v
		return t * Vector3(lerpf(-large, large, u), lerpf(2.5, 0.06, v), -2.3 - 0.12 * sin(v * PI) - 0.05 * sin(u * 14.0) * v)
	_tendre(4.0, 2.6, 20, 14, fond, func(_u: float, v: float) -> Vector2: return Vector2((1.0 - v) * 2.5 + 0.03, 0.15 * v), _voile(Color(0.34, 0.27, 0.17)))
	var auvent := func(u: float, v: float) -> Vector3:
		var c := u * 2.0 - 1.0
		return t * Vector3(c * lerpf(1.45, 1.75, v), lerpf(2.12, 1.98, v) - 0.16 * sin(u * PI) * v - 0.22 * sin(v * PI) - absf(c) * 0.12 * (1.0 - v), lerpf(2.1, 4.3, v))
	_tendre(3.3, 2.3, 22, 14, auvent, func(u: float, v: float) -> Vector2: return Vector2(minf(minf(u, 1.0 - u) * 3.3, (1.0 - v) * 2.3) + 0.01, 0.35 * v * sin(u * PI)), _voile(Color(0.3, 0.075, 0.045)))
	_dessiner(_perches, 110.0)
	# On entre sous la tente ; ses pans, eux, sont solides.
	for c in [-1.0, 1.0]:
		var corps := StaticBody3D.new()
		corps.name = "Tente"
		var pan := CollisionShape3D.new()
		pan.shape = BoxShape3D.new()
		pan.shape.size = Vector3(0.1, 3.2, 4.7)
		corps.add_child(pan)
		corps.transform = t * Transform3D(Basis(Vector3.BACK, c * 0.7), Vector3(c * 1.05, 1.3, 0))
		add_child(corps, true)
	_bloc(t * Vector3(0, 1.0, -2.35), Vector3(3.6, 2.0, 0.12), "Tente", TOUR_TENTE)


func _perches() -> void:
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(TOUR_TENTE)), TENTE)
	for c in [-1.0, 1.0]:
		_a._tube(_bois(1.25), t * Vector3(c * 1.74, -0.1, 4.28), t * Vector3(c * 1.72, 2.12, 4.28), 0.036, 0.03, 7)
		_a._cordage(t * Vector3(c * 1.72, 2.0, 4.28), t * Vector3(c * 2.5, 0.05, 5.3), 0.01, 0.04)


func _pavillon() -> void:
	var m := _voile(Color(0.05, 0.045, 0.05), 0.0)
	m.set_shader_parameter("pavillon", true)
	var forme := func(u: float, v: float) -> Vector3:
		return MAT + Vector3(0.14 + u * 1.85, 6.05 - v * 1.2 - u * u * 0.3, 0.05 + 0.14 * sin(u * 7.0 + v) * u)
	_tendre(1.9, 1.2, 26, 12, forme, func(u: float, v: float) -> Vector2: return Vector2(minf((1.0 - u) * 1.9, minf(v, 1.0 - v) * 1.2 + 0.03), u * 1.3), m)


func _flammes() -> void:
	if _feu == null:
		_feu = ShaderMaterial.new()
		_feu.shader = load("res://scenes/world/feu.gdshader")
		_feu.set_shader_parameter("bruit", Atelier._nuages())
	for i in 4:
		var vue := MeshInstance3D.new()
		var plan := QuadMesh.new()
		plan.size = Vector2(0.85, 1.0 - 0.08 * i)
		vue.mesh = plan
		vue.material_override = _feu
		vue.position = FEU + Vector3(cos(i * 2.4) * 0.07, 0.56, sin(i * 2.4) * 0.07)
		vue.rotation.y = PI * i / 4.0
		vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vue.visibility_range_end = 120.0
		add_child(vue)
	_lampe = OmniLight3D.new()
	_lampe.light_color = Color(1.0, 0.5, 0.2)
	_lampe.omni_range = 11.0
	_lampe.omni_attenuation = 1.3
	_lampe.shadow_enabled = true
	_lampe.distance_fade_enabled = true
	_lampe.distance_fade_begin = 60.0
	_lampe.distance_fade_shadow = 25.0
	_lampe.position = FEU + Vector3(0, 0.95, 0.0)
	add_child(_lampe)
	# Étincelles.
	var e := GPUParticles3D.new()
	e.amount = 14
	e.lifetime = 1.7
	e.position = FEU + Vector3.UP * 0.4
	e.visibility_range_end = 45.0
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3(0.2, 1, 0.1)
	p.spread = 14.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0.25, 0.25, 0.1)
	p.turbulence_enabled = true
	p.turbulence_noise_strength = 0.6
	e.process_material = p
	var grain := BoxMesh.new()
	grain.size = Vector3.ONE * 0.013
	grain.material = Atelier._unie(Color(1.0, 0.45, 0.1), 1.0, 0.0, 4.0)
	e.draw_pass_1 = grain
	add_child(e)


# --- Sur la grève ---------------------------------------------------------------------------------

func _epave() -> void:
	var bois := StandardMaterial3D.new()
	bois.albedo_texture = load(TEXTURES + "bois_couleur.jpg")
	bois.normal_enabled = true
	bois.normal_texture = load(TEXTURES + "bois_normale.jpg")
	bois.uv1_triplanar = true
	bois.uv1_scale = Vector3.ONE * 0.5
	bois.albedo_color = Color(1.75, 1.65, 1.5)
	bois.roughness = 0.92
	var k := Carcasse.creer(13.5, 4.6, 3.3, bois, 31)
	var p := Vector3(-23.6, 0, 16.6)
	k.transform = Transform3D(Basis(Vector3.UP, 2.19) * Basis(Vector3.RIGHT, 0.62) * Basis(Vector3.BACK, 0.07), Vector3(p.x, _sol(p.x, p.z) - 0.9, p.z))
	add_child(k)
	for corps in k.find_children("*", "StaticBody3D", true, false):
		corps.add_to_group("modele_solide")
	Carcasse.mat(self, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 1.36), Vector3(-19.0, 0.95, 19.5)), 7.0, bois, Color(0.5, 0.46, 0.38), 8)


func _canot() -> void:
	var n := Navire.construire("barque")
	var p := Vector3(-5.6, 0, -25.6)
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(24.0)) * Basis(Vector3.BACK, 0.2), Vector3(p.x, _sol(p.x, p.z) + 0.3, p.z))
	add_child(n)
	_bloc(n.position + Vector3.UP * 0.2, Vector3(1.7, 1.0, 5.0), "Canot", 24.0)
