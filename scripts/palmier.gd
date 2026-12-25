extends Node3D
## Un vrai palmier, dessiné en code : tronc courbe à anneaux, palmes découpées qui bougent au vent,
## vieilles palmes sèches qui pendent et noix de coco. Quatre formes partagées par tous les palmiers.

const VARIANTES := 4
static var _maillages: Array = []
static var _matiere: ShaderMaterial

@export var hauteur := 8.0


func _ready() -> void:
	var p := global_position
	var graine := absi(int(p.x * 7.0 + p.z * 13.0))
	rotation.y += float(graine % 360) * PI / 180.0
	add_child(creer(graine, hauteur * (0.85 + 0.3 * float(graine % 7) / 6.0)))


## Un palmier prêt à poser (pied en y = 0), de la hauteur voulue.
static func creer(graine: int, h: float) -> MeshInstance3D:
	if _maillages.is_empty():
		_matiere = ShaderMaterial.new()
		_matiere.shader = preload("res://scenes/world/palmier.gdshader")
		_matiere.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
		for i in VARIANTES:
			_maillages.append(_dessiner(i))
	var m := MeshInstance3D.new()
	m.mesh = _maillages[graine % VARIANTES]
	m.material_override = _matiere
	m.scale = Vector3.ONE * h / 8.0
	return m


static func _dessiner(numero: int) -> ArrayMesh:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 40 + numero
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var penche := [0.9, 1.9, 0.35, 2.6][numero] as float
	var h := 6.6
	# Tronc : des anneaux un peu évasés vers le haut, pied renflé.
	var tours := 34
	var cotes := 10
	for i in tours + 1:
		var s := float(i) / tours
		var centre := _axe(s, penche, h)
		var r := lerpf(0.2, 0.125, s) + 0.17 * exp(-s * 14.0) + (0.022 if i % 2 == 0 else -0.012)
		var clair := 0.85 if i % 2 == 0 else 0.5
		for c in cotes + 1:
			var a := TAU * c / cotes
			var n := Vector3(cos(a), 0.25 if i % 2 == 0 else -0.25, sin(a)).normalized()
			st.set_normal(n)
			st.set_uv(Vector2(c / float(cotes) * 0.5, s * 1.5))
			st.set_uv2(Vector2.ZERO)
			st.set_color(Color(0.36 * clair, 0.27 * clair, 0.185 * clair, 0.0))
			st.add_vertex(centre + Vector3(cos(a), 0, sin(a)) * r)
	for i in tours:
		for c in cotes:
			var k := i * (cotes + 1) + c
			for d in [0, 1, cotes + 1, 1, cotes + 2, cotes + 1]:
				st.add_index(k + d)
	var sommets := (tours + 1) * (cotes + 1)
	var tete := _axe(1.0, penche, h)
	var nombre := 19
	for i in nombre:
		var a := i * 2.39996 + hasard.randf_range(-0.2, 0.2)
		var age := float(i) / nombre  # 0 = jeune, dressée ; 1 = vieille, pendante
		sommets = _palme(st, sommets, tete, a, age, hasard)
	# Noix de coco.
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		sommets = _noix(st, sommets, tete + Vector3(cos(a) * 0.2, -0.18, sin(a) * 0.2), 0.13)
	return st.commit()


static func _axe(s: float, penche: float, h: float) -> Vector3:
	return Vector3(penche * s * s, h * s, 0.25 * penche * sin(s * PI) * 0.5)


static func _palme(st: SurfaceTool, base: int, tete: Vector3, angle: float, age: float, hasard: RandomNumberGenerator) -> int:
	var plat := Vector3(cos(angle), 0, sin(angle))
	var cote := Vector3(-sin(angle), 0, cos(angle))
	var longueur := lerpf(2.5, 3.5, sin(age * PI)) * hasard.randf_range(0.92, 1.08)
	var leve := lerpf(1.25, -0.35, age)
	var chute := lerpf(1.1, 1.9, age)
	var seche := age > 0.86
	var vert := Color(0.08, 0.2, 0.03).lerp(Color(0.03, 0.115, 0.02), age)
	var bout := Color(0.3, 0.38, 0.06).lerp(Color(0.12, 0.25, 0.04), age)
	if seche:
		vert = Color(0.3, 0.19, 0.08)
		bout = Color(0.46, 0.33, 0.15)
	var phase := hasard.randf()
	var point := func(s: float) -> Vector3:
		return tete + plat * longueur * (s * cos(leve * 0.75) - 0.12 * s * s) + Vector3.UP * longueur * (sin(leve) * s - chute * 0.42 * s * s)
	var folioles := 24
	var n := base
	for f in folioles:
		var s := lerpf(0.13, 1.0, float(f) / (folioles - 1))
		var p: Vector3 = point.call(s)
		var avant: Vector3 = (point.call(minf(s + 0.03, 1.03)) - point.call(s - 0.03)).normalized()
		var haut := cote.cross(avant).normalized()
		if haut.y < 0.0:
			haut = -haut
		var taille := longueur * 0.29 * pow(sin(PI * lerpf(0.16, 0.93, s)), 0.7) * hasard.randf_range(0.88, 1.1)
		for sens in [-1.0, 1.0]:
			var vers: Vector3 = (cote * sens * lerpf(1.0, 0.45, s * s) + avant * lerpf(0.45, 1.1, s) + haut * 0.28).normalized()
			var large := avant * 0.082 * (1.15 - 0.4 * s)
			var milieu: Vector3 = p + vers * taille * 0.5
			var fin: Vector3 = p + vers * taille + Vector3.DOWN * taille * (0.55 if seche else 0.34)
			var normale: Vector3 = (haut + cote * sens * -0.35).normalized()
			var teinte := vert.lerp(bout, 0.25 + 0.5 * s + hasard.randf_range(-0.12, 0.12))
			for v in [[p - large * 0.5, 0.0], [p + large * 0.5, 0.0], [milieu + large, 0.5], [milieu - large, 0.5], [fin, 1.0]]:
				var c := teinte.lerp(bout, v[1] * 0.5)
				c.a = clampf(s * 0.75 + v[1] * 0.25, 0.02, 1.0)
				st.set_normal(normale)
				st.set_uv(Vector2(s, v[1]))
				st.set_uv2(Vector2(phase, 0))
				st.set_color(c)
				st.add_vertex(v[0])
			for d in [0, 1, 2, 0, 2, 3, 3, 2, 4]:
				st.add_index(n + d)
			n += 5
	# La nervure.
	var pas := 9
	for i in pas + 1:
		var s := float(i) / pas
		var p: Vector3 = point.call(s)
		for sens in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(s, 0.5))
			st.set_uv2(Vector2(phase, 0))
			var c := Color(0.34, 0.36, 0.12).lerp(bout, s)
			c.a = clampf(s * 0.75, 0.02, 1.0)
			st.set_color(c)
			st.add_vertex(p + cote * sens * lerpf(0.055, 0.008, s) + Vector3.UP * 0.012)
	for i in pas:
		for d in [0, 1, 2, 1, 3, 2]:
			st.add_index(n + i * 2 + d)
	return n + (pas + 1) * 2


static func _noix(st: SurfaceTool, base: int, centre: Vector3, r: float) -> int:
	for i in 5:
		for c in 8:
			var t := PI * i / 4.0
			var a := TAU * c / 7.0
			var v := Vector3(sin(t) * cos(a), cos(t) * 1.15, sin(t) * sin(a))
			st.set_normal(v.normalized())
			st.set_uv(Vector2(c, i) * 0.1)
			st.set_uv2(Vector2.ZERO)
			st.set_color(Color(0.2, 0.13, 0.06, 0.0))
			st.add_vertex(centre + v * r)
	for i in 4:
		for c in 7:
			for d in [0, 1, 8, 1, 9, 8]:
				st.add_index(base + i * 8 + c + d)
	return base + 40
