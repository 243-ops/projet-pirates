extends RefCounted
## Ouvrages dessinés en code pour les îles à thème : phare, pont en dos d'âne, guirlandes, passerelles, lanternes.

const Tourneur = preload("res://scripts/tourneur.gd")
const Carcasse = preload("res://scripts/carcasse.gd")
const BOIS = preload("res://assets/materiaux/bois.tres")


static func unie(couleur: Color, lumiere := 0.0, rugosite := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.roughness = rugosite
	if lumiere > 0.0:
		m.emission_enabled = true
		m.emission = couleur
		m.emission_energy_multiplier = lumiere
	return m


static func planches(teinte := Color(0.8, 0.68, 0.52)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/planches.gdshader")
	m.set_shader_parameter("bois", preload("res://assets/polyhaven/textures/bois_couleur.jpg"))
	m.set_shader_parameter("relief", preload("res://assets/polyhaven/textures/bois_normale.jpg"))
	m.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	m.set_shader_parameter("teinte", teinte)
	return m


static func _maille(parent: Node3D, forme: Mesh, matiere: Material, t: Transform3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.material_override = matiere
	m.transform = t
	parent.add_child(m)
	return m


static func boite(parent: Node3D, taille: Vector3, t: Transform3D, matiere: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = taille
	return _maille(parent, b, matiere, t)


## Pièces de bois en un seul maillage : liste de [début, fin, largeur, épaisseur].
static func charpente(parent: Node3D, pieces: Array, matiere: Material, solide := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pieces:
		Carcasse.piece(st, p[0], p[1], p[2], p[3])
	var m := _maille(parent, st.commit(), matiere, Transform3D.IDENTITY)
	if solide:
		m.create_trimesh_collision()
	return m


## Phare : tour de pierre chaulée à bandes, galerie, lanterne qui tourne la nuit.
static func phare(parent: Node3D, position: Vector3, hauteur: float) -> Node3D:
	var n := Node3D.new()
	n.position = position
	parent.add_child(n)
	var k := hauteur / 24.0
	var pierre := StandardMaterial3D.new()
	pierre.albedo_texture = preload("res://assets/polyhaven/textures/roche_couleur.jpg")
	pierre.normal_enabled = true
	pierre.normal_texture = preload("res://assets/polyhaven/textures/roche_normale.jpg")
	pierre.uv1_triplanar = true
	pierre.uv1_scale = Vector3.ONE * 0.3
	pierre.albedo_color = Color(1.5, 1.4, 1.25)
	var chaux: StandardMaterial3D = pierre.duplicate()
	chaux.albedo_color = Color(2.6, 2.45, 2.2)
	var rouge: StandardMaterial3D = pierre.duplicate()
	rouge.albedo_color = Color(1.7, 0.42, 0.3)
	Tourneur.objet(n, [Vector2(4.4, -0.5), Vector2(4.4, 0.5), Vector2(4.0, 0.9), Vector2(3.8, 2.6), Vector2(3.95, 2.7), Vector2(3.95, 3.0), Vector2(3.4, 3.2)].map(func(p): return p * k), pierre, Vector3.ZERO, 28)
	var rayon := func(y: float) -> float: return lerpf(3.4, 2.1, pow((y - 3.0) / 15.0, 0.8))
	for i in 5:
		var y1 := 3.0 + i * 3.0
		Tourneur.objet(n, [Vector2(rayon.call(y1), y1) * k, Vector2(rayon.call(y1 + 1.5), y1 + 1.5) * k, Vector2(rayon.call(y1 + 3.0), y1 + 3.0) * k], rouge if i % 2 else chaux, Vector3.ZERO, 28)
	Tourneur.objet(n, [Vector2(2.1, 17.4), Vector2(3.1, 18.2), Vector2(3.2, 18.5), Vector2(3.2, 18.7), Vector2(0.1, 18.72)].map(func(p): return p * k), pierre, Vector3.ZERO, 28)
	var fer := unie(Color(0.07, 0.08, 0.09), 0.0, 0.45)
	fer.metallic = 0.7
	var barres := []
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		var p1 := Vector3(cos(a) * 3.05, 18.7, sin(a) * 3.05) * k
		var p2 := Vector3(cos(b) * 3.05, 18.7, sin(b) * 3.05) * k
		barres.append([p1, p1 + Vector3.UP * 1.1 * k, 0.07, 0.07])
		barres.append([p1 + Vector3.UP * 1.1 * k, p2 + Vector3.UP * 1.1 * k, 0.1, 0.07])
		barres.append([p1 + Vector3.UP * 0.55 * k, p2 + Vector3.UP * 0.55 * k, 0.05, 0.05])
	for i in 8:
		var a := TAU * i / 8.0
		barres.append([Vector3(cos(a) * 1.5, 18.7, sin(a) * 1.5) * k, Vector3(cos(a) * 1.5, 21.2, sin(a) * 1.5) * k, 0.1, 0.1])
	charpente(n, barres, fer)
	Tourneur.objet(n, [Vector2(0.65, 19.0), Vector2(0.8, 19.6), Vector2(0.65, 20.6)].map(func(p): return p * k), unie(Color(1.0, 0.82, 0.5), 5.0), Vector3.ZERO, 16)
	var verre := unie(Color(0.75, 0.88, 0.95, 0.22), 0.0, 0.05)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Tourneur.objet(n, [Vector2(1.45, 18.8), Vector2(1.45, 21.1)].map(func(p): return p * k), verre, Vector3.ZERO, 8)
	var cuivre := unie(Color(0.24, 0.46, 0.4), 0.0, 0.5)
	cuivre.metallic = 0.4
	Tourneur.objet(n, [Vector2(2.0, 21.1), Vector2(2.0, 21.3), Vector2(1.6, 21.9), Vector2(0.9, 22.7), Vector2(0.25, 23.1), Vector2(0.12, 23.4), Vector2(0.3, 23.7), Vector2(0.02, 24.3)].map(func(p): return p * k), cuivre, Vector3.ZERO, 16)
	# Porte et fenêtres.
	boite(n, Vector3(1.5, 2.4, 0.4), Transform3D(Basis(), Vector3(0, 1.2, 3.95 * k)), BOIS)
	for i in 4:
		var y := 5.0 + i * 3.4
		var a := i * 1.7 + 0.4
		var r: float = rayon.call(y)
		boite(n, Vector3(0.7, 1.2, 0.3), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * r, y, cos(a) * r) * k), unie(Color(1.0, 0.75, 0.4), 1.6))
	var feu := OmniLight3D.new()
	feu.position.y = 20.0 * k
	feu.light_color = Color(1.0, 0.8, 0.5)
	feu.light_energy = 3.0
	feu.omni_range = 36.0
	n.add_child(feu)
	# Les deux faisceaux qui balaient la mer.
	var tourne := Node3D.new()
	tourne.position.y = 19.9 * k
	n.add_child(tourne)
	var faisceau := ShaderMaterial.new()
	faisceau.shader = Shader.new()
	faisceau.shader.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
void fragment() {
	float bord = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = vec3(1.0, 0.8, 0.5);
	ALPHA = bord * pow(UV.y > 0.5 ? 0.0 : 1.0 - UV.y * 2.0, 2.0) * 0.16;
}"""
	for cote in [0.0, PI]:
		var c := CylinderMesh.new()
		c.top_radius = 0.5
		c.bottom_radius = 7.0
		c.height = 75.0
		c.cap_top = false
		c.cap_bottom = false
		var f := _maille(tourne, c, faisceau, Transform3D(Basis(Vector3.UP, cote) * Basis(Vector3.RIGHT, -PI / 2.0), Basis(Vector3.UP, cote) * Vector3(0, 0, 37.5)))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tour := n.create_tween().set_loops()
	tour.tween_property(tourne, "rotation:y", TAU, 14.0).from(0.0)
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 4.2 * k
	cy.height = 18.0 * k
	forme.shape = cy
	forme.position.y = 9.0 * k
	corps.add_child(forme)
	n.add_child(corps)
	return n


## Pont en dos d'âne entre deux points, avec garde-corps.
static func pont(parent: Node3D, a: Vector3, b: Vector3, largeur: float, fleche: float, matiere: Material) -> void:
	var pieces := []
	var cote := (b - a).cross(Vector3.UP).normalized() * largeur * 0.5
	var n := maxi(int(a.distance_to(b) / 0.42), 4)
	var p := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3.UP * sin(t * PI) * fleche
	for i in n:
		var q: Vector3 = p.call((i + 0.5) / n)
		pieces.append([q - cote, q + cote, 0.4, 0.12])
	for c in [cote, -cote]:
		for i in 8:
			var q1: Vector3 = p.call(i / 8.0) + c
			var q2: Vector3 = p.call((i + 1) / 8.0) + c
			pieces.append([q1 + Vector3.DOWN * 0.2, q2 + Vector3.DOWN * 0.2, 0.2, 0.3])
			pieces.append([q1 + Vector3.UP * 0.95, q2 + Vector3.UP * 0.95, 0.12, 0.1])
			if i % 2 == 0:
				pieces.append([q1 + Vector3.DOWN * 0.1, q1 + Vector3.UP * 1.05, 0.14, 0.14])
		pieces.append([p.call(1.0) + c, p.call(1.0) + c + Vector3.UP * 1.05, 0.14, 0.14])
	charpente(parent, pieces, matiere, true)


static func _courbe(a: Vector3, b: Vector3, creux: float, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.DOWN * creux * 4.0 * t * (1.0 - t)


## Guirlande de fanions triangulaires.
static func fanions(parent: Node3D, a: Vector3, b: Vector3, creux: float, couleurs: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(int(a.distance_to(b) / 0.8), 3)
	for i in n:
		var p1 := _courbe(a, b, creux, float(i) / n)
		var p2 := _courbe(a, b, creux, (i + 0.8) / n)
		var bas := (p1 + p2) * 0.5 + Vector3.DOWN * 0.75
		var normale := (p2 - p1).cross(Vector3.UP).normalized()
		for p in [p1, p2, bas]:
			st.set_normal(normale)
			st.set_color(couleurs[i % couleurs.size()])
			st.set_uv(Vector2(0, 1.0 if p == bas else 0.0))
			st.add_vertex(p)
		var fil := _courbe(a, b, creux, (i + 1.0) / n)
		for p in [p1, fil, p1 + Vector3.DOWN * 0.05, fil, fil + Vector3.DOWN * 0.05, p1 + Vector3.DOWN * 0.05]:
			st.set_normal(normale)
			st.set_color(Color(0.2, 0.17, 0.14))
			st.set_uv(Vector2.ZERO)
			st.add_vertex(p)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/world/fanion.gdshader")
	var vue := _maille(parent, st.commit(), m, Transform3D.IDENTITY)
	vue.visibility_range_end = 260.0


## Lampions suspendus à un fil.
static func lampions(parent: Node3D, a: Vector3, b: Vector3, creux: float, couleur: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(int(a.distance_to(b) / 2.2), 2)
	for i in n * 2:
		Carcasse.piece(st, _courbe(a, b, creux, i / (n * 2.0)), _courbe(a, b, creux, (i + 1) / (n * 2.0)), 0.04, 0.04)
	_maille(parent, st.commit(), unie(Color(0.15, 0.12, 0.1)), Transform3D.IDENTITY)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Tourneur.forme([Vector2(0.02, -0.5), Vector2(0.13, -0.46), Vector2(0.21, -0.28), Vector2(0.13, -0.1), Vector2(0.05, -0.02)], 10)
	mm.instance_count = n - 1
	for i in n - 1:
		mm.set_instance_transform(i, Transform3D(Basis(), _courbe(a, b, creux, (i + 1.0) / n)))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = unie(couleur, 2.4)
	m.visibility_range_end = 220.0
	parent.add_child(m)
