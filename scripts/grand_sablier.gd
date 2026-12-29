extends "res://scripts/decor_code.gd"
## Le Grand Sablier, au milieu de l'Île Sablier : vingt-cinq mètres de verre, de bronze et de grès, à demi couché par les siècles, où le
## sable coule vers le HAUT. Autour, douze pierres levées comptent les heures. Posé par ile_thematique.gd (+Z vers le centre du monde).
## La nuit, la colonne de sable luit (groupe « cite_nuit », cycle_jour.gd).

const Gres := preload("res://scripts/gres.gd")
## Pied du verre, hauteur du verre, plus grand rayon.
const BAS := 2.3
const HAUT := 21.0
const PANSE := 5.0
const COL := 0.36
const COLONNES := 6
const R_COLONNE := 6.35
## Colonne rompue, et hauteur (part de HAUT) où elle a cassé.
const ROMPUE := 4
const CASSURE := 0.34
const RONDE := 16.6
## Toute la machine penche.
const PENCHE := 0.05

var _verre: ShaderMaterial
var _vif: ShaderMaterial
var _tas: ShaderMaterial
var _lueur: OmniLight3D


func _ready() -> void:
	_hasard.seed = 1212
	var penche := Transform3D(Basis(Vector3(0.8, 0, 0.6), PENCHE), Vector3(0, 0.95, 0))
	_solides(penche)
	_dessiner(_socle, 0.0)
	_dessiner(_monture, 0.0, penche)
	_dessiner(_debris, 160.0)
	for i in 2:
		await get_tree().process_frame
	_souffler(penche)
	_heures()
	regler_nuit(0.0)
	add_to_group("cite_nuit")


func regler_nuit(n: float) -> void:
	for m: ShaderMaterial in [_verre, _vif, _tas]:
		if m:
			m.set_shader_parameter("nuit", n)
	if _lueur:
		_lueur.light_energy = 0.5 + 2.6 * n


## Rayon intérieur du verre à la hauteur h (0 à 1).
static func galbe(h: float) -> float:
	var t := absf(2.0 * h - 1.0)
	return COL + (PANSE - COL) * pow(sin(minf(t * 1.32, 1.0) * PI * 0.5), 1.5) * (1.0 - 0.16 * smoothstep(0.76, 1.0, t))


static func _angle(i: int) -> float:
	return TAU * (i + 0.5) / COLONNES


func _solides(penche: Transform3D) -> void:
	var socle := StaticBody3D.new()
	socle.name = "Pierre"
	socle.add_to_group("modele_solide")
	var forme := CollisionShape3D.new()
	var cone := CylinderMesh.new()
	cone.bottom_radius = 11.2
	cone.top_radius = 8.4
	cone.height = 1.45
	cone.radial_segments = 24
	cone.rings = 0
	forme.shape = cone.create_convex_shape()
	forme.position.y = 0.225
	socle.add_child(forme)
	for d: Array in [[7.4, 1.35, 0.65], [PANSE * 0.9, 9.0, 5.5], [7.4, 1.4, BAS + HAUT + 0.4]]:
		var c := CollisionShape3D.new()
		c.shape = CylinderShape3D.new()
		c.shape.radius = d[0]
		c.shape.height = d[1]
		c.transform = penche * Transform3D(Basis.IDENTITY, Vector3(0, d[2], 0))
		socle.add_child(c)
	add_child(socle)


## Trois marches octogonales de grès, à demi ensablées.
func _socle() -> void:
	var pierre := Gres.matiere()
	for k in 3:
		var r := 11.0 - k * 1.15
		var y := 0.1 + k * 0.38
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			var pa := Vector3(cos(a), 0, sin(a))
			var pb := Vector3(cos(b), 0, sin(b))
			# Chaque marche : trois blocs, disjoints par l'âge.
			for j in 3:
				var p := pa.lerp(pb, j / 3.0 + 0.004)
				var q := pa.lerp(pb, (j + 1) / 3.0 - 0.004)
				var baisse := _hasard.randf_range(-0.07, 0.03)
				var dedans := (r - 2.6) / r
				var haut := Vector3.UP * (y + 0.38 + baisse)
				_a._quad(pierre, [p * r + haut, q * r + haut, q * r * dedans + haut, p * r * dedans + haut], Vector3.UP)
				_a._quad(pierre, [p * r + Vector3.UP * (y - 0.4), q * r + Vector3.UP * (y - 0.4), q * r + haut, p * r + haut], (p + q))
				for bout: Array in [[p, p - q], [q, q - p]]:
					_a._quad(pierre, [bout[0] * r + Vector3.UP * (y - 0.4), bout[0] * r * dedans + Vector3.UP * (y - 0.4), bout[0] * r * dedans + haut, bout[0] * r + haut], bout[1])
	_a._tour(pierre, [Vector2(8.6, 0.8), Vector2(8.5, 0.9), Vector2(0.0, 0.92)], Transform3D.IDENTITY, 48)


## Les deux plateaux, leurs cercles de bronze gravés, les colonnes.
func _monture() -> void:
	var pierre := Gres.matiere()
	var bronze := Atelier._unie(Color(0.3, 0.19, 0.085), 0.42, 0.85)
	var vert := Atelier._unie(Color(0.13, 0.27, 0.21), 0.78, 0.35)
	var sommet := BAS + HAUT
	for d: Array in [[0.0, 1.0], [sommet + 1.15, -1.0]]:
		var tr := Transform3D(Basis.from_scale(Vector3(1, d[1], 1)) if d[1] > 0.0 else Basis(Vector3.RIGHT, PI), Vector3(0, d[0], 0))
		_a._tour(pierre, [Vector2(7.6, -0.1), Vector2(7.6, 0.22), Vector2(7.3, 0.34), Vector2(7.2, 0.86), Vector2(7.45, 0.98), Vector2(7.45, 1.15), Vector2(5.6, 1.18)], tr, 72)
		_a._tour(pierre, [Vector2(0.0, -0.08), Vector2(7.6, -0.1)], tr, 72)
		_a._tour(bronze, [Vector2(7.24, 0.4), Vector2(7.36, 0.44), Vector2(7.36, 0.78), Vector2(7.24, 0.82)], tr, 72)
		_a._tour(vert, [Vector2(5.75, 1.12), Vector2(5.7, 1.36), Vector2(5.45, 1.42), Vector2(5.2, 1.3), Vector2(4.4, 1.26), Vector2(0.0, 1.2)], tr, 60)
		# Soixante traits, les douze plus longs marquent les heures.
		for i in 60:
			var a := TAU * i / 60.0
			var fort := i % 5 == 0
			_a._boite(vert if fort else bronze, Vector3(0.09, 0.34 if fort else 0.16, 0.16 if fort else 0.09), tr * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 7.37, 0.61, sin(a) * 7.37)))
	for i in COLONNES:
		var a := _angle(i)
		var pied := Vector3(cos(a) * R_COLONNE, 1.1, sin(a) * R_COLONNE)
		var haut := HAUT + 2.35 - 1.1
		if i == ROMPUE:
			_fut(pierre, bronze, Transform3D(Basis.IDENTITY, pied), haut * CASSURE, true)
			_fut(pierre, bronze, Transform3D(Basis(Vector3.RIGHT, PI), pied + Vector3.UP * haut), haut * 0.13, true)
			continue
		_fut(pierre, bronze, Transform3D(Basis.IDENTITY, pied), haut, false)
	# Les frettes du col : un double anneau tenu par six bras.
	var milieu := BAS + HAUT * 0.5
	for s in [-1.0, 1.0]:
		_a._tour(bronze, [Vector2(COL + 0.1, -0.12), Vector2(COL + 0.42, -0.1), Vector2(COL + 0.46, 0.0), Vector2(COL + 0.42, 0.1), Vector2(COL + 0.1, 0.12)], Transform3D(Basis.IDENTITY, Vector3(0, milieu + s * 0.55, 0)), 28)
	for i in COLONNES:
		if i == ROMPUE:
			continue
		var d := Vector3(cos(_angle(i)), 0, sin(_angle(i)))
		_a._tube(bronze, Vector3(0, milieu, 0) + d * (COL + 0.4), Vector3(0, milieu, 0) + d * (R_COLONNE - 0.5), 0.09, 0.14, 10)
		_a._tour(bronze, [Vector2(0.0, -0.3), Vector2(0.24, -0.2), Vector2(0.3, 0.0), Vector2(0.24, 0.2), Vector2(0.0, 0.3)], Transform3D(Basis.IDENTITY, Vector3(0, milieu, 0) + d * 3.2), 14)


## Une colonne : base, fût torse à huit cannelures, bagues de bronze, chapiteau.
func _fut(pierre: Material, bronze: Material, tr: Transform3D, haut: float, casse: bool) -> void:
	_a._tour(pierre, [Vector2(0.72, 0.0), Vector2(0.72, 0.22), Vector2(0.6, 0.34), Vector2(0.56, 0.6), Vector2(0.44, 0.72)], tr, 24)
	if not casse:
		_a._tour(pierre, [Vector2(0.44, haut - 0.72), Vector2(0.56, haut - 0.6), Vector2(0.6, haut - 0.34), Vector2(0.72, haut - 0.22), Vector2(0.72, haut)], tr, 24)
	var n := int(haut * 2.2)
	var cotes := 32
	for j in n:
		var v := [float(j) / n, float(j + 1) / n]
		for k in cotes:
			var p := []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var h: float = lerpf(0.6, haut - (0.0 if casse else 0.6), v[c.y])
				var a := TAU * (k + c.x) / cotes
				var r := 0.4 + 0.055 * cos(a * 8.0 - h * 0.9)
				if casse and v[c.y] == 1.0:
					h += 0.45 * sin(a * 2.0 + 1.0) + 0.16 * sin(a * 7.0)
				p.append(tr * Vector3(cos(a) * r, h, sin(a) * r))
			var m := TAU * (k + 0.5) / cotes
			_a._quad(pierre, p, tr.basis * Vector3(cos(m), 0, sin(m)))
	for h: float in ([0.8] if casse else [0.8, haut * 0.25, haut * 0.75, haut - 0.8]):
		_a._tour(bronze, [Vector2(0.44, h - 0.12), Vector2(0.52, h - 0.08), Vector2(0.54, h), Vector2(0.52, h + 0.08), Vector2(0.44, h + 0.12)], tr, 24)


## Le fût tombé, en trois tronçons, et des éclats de verre dans le sable.
func _debris() -> void:
	var pierre := Gres.matiere()
	var bronze := Atelier._unie(Color(0.3, 0.19, 0.085), 0.42, 0.85)
	var a := _angle(ROMPUE)
	var d := Vector3(cos(a), 0, sin(a))
	for t: Array in [[11.4, 0.55, 0.12, 4.2], [14.6, 0.05, -0.25, 3.0]]:
		var axe := d.rotated(Vector3.UP, t[2] + 0.35)
		var base := Basis(axe.cross(Vector3.UP), axe, Vector3.UP).orthonormalized()
		var p := d * float(t[0]) + Vector3.UP * (0.35 + float(t[1]))
		_fut(pierre, bronze, Transform3D(base * Basis(Vector3.RIGHT, -0.08), p), t[3], true)
		_bloc(p + axe * float(t[3]) * 0.5, Vector3(0.9, 0.9, t[3]), "Pierre", rad_to_deg(atan2(axe.x, axe.z)))
	var eclat := StandardMaterial3D.new()
	eclat.albedo_color = Color(0.45, 0.62, 0.54, 0.6)
	eclat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	eclat.roughness = 0.08
	eclat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 26:
		var b := PI * 0.5 + _hasard.randf_range(-0.55, 0.55)
		var r := _hasard.randf_range(9.0, 14.5)
		var h := _hasard.randf_range(0.25, 0.95)
		var t := _a._ici(Vector3(cos(b) * r, 0.02 + maxf(11.0 - r, 0.0) * 0.38, sin(b) * r), Vector3(_hasard.randf_range(-0.7, 0.7), _hasard.randf() * TAU, _hasard.randf_range(-0.6, 0.6)))
		_a._quad(eclat, [t * Vector3(-0.3 * h, -0.2, 0), t * Vector3(0.35 * h, -0.2, 0), t * Vector3(0.12 * h, h, 0.03), t * Vector3(-0.16 * h, h * 0.7, 0)], t.basis.z)


## Le verre, le tas du bas, le tas pendu au plafond, et la colonne qui monte.
func _souffler(penche: Transform3D) -> void:
	var bruit := Atelier._nuages()
	_verre = ShaderMaterial.new()
	_verre.shader = load("res://scenes/world/verre_sablier.gdshader")
	_verre.set_shader_parameter("bruit", bruit)
	_tas = ShaderMaterial.new()
	_tas.shader = load("res://scenes/world/sable_vif.gdshader")
	_tas.set_shader_parameter("bruit", bruit)
	_tas.set_shader_parameter("sable", load(TEXTURES + "sable_couleur.jpg"))
	_vif = _tas.duplicate()
	_vif.set_shader_parameter("coulee", 1.0)
	var pied := penche * Transform3D(Basis.IDENTITY, Vector3(0, BAS, 0))
	# Trous : angle, hauteur, taille (part de la hauteur). Le premier s'ouvre vers la plage où l'on accoste.
	var trous := [[PI * 0.5, 0.13, 0.115], [PI * 0.5 + 0.35, 0.2, 0.06], [2.6, 0.84, 0.05]]
	var perce := func(a: float, v: float) -> float:
		var t := 0.0
		for o: Array in trous:
			var e := Vector2(angle_difference(a, o[0]) * galbe(v) / HAUT, v - o[1]).length()
			t = maxf(t, 1.0 - 0.5 * e / float(o[2]))
		return clampf(t, 0.0, 1.0)
	_vue(_revolution(func(v: float) -> Vector2: return Vector2(galbe(v), v * HAUT), 96, 72, perce), _verre, pied, "Verre")
	# Le tas du bas : un cône creusé en entonnoir, puisque le sable s'en va par le haut.
	var plein := 0.235
	_vue(_revolution(func(v: float) -> Vector2:
		var r := (1.0 - v) * (galbe(plein * 0.82) - 0.06)
		var h := plein * 0.55 + 0.16 * plein * sin(v * PI) + plein * 0.45 * pow(v, 6.0)
		return Vector2(r, h * HAUT), 20, 56), _tas, pied, "Tas")
	_vue(_revolution(func(v: float) -> Vector2:
		var h := v * plein * 0.56
		return Vector2(galbe(h) - 0.06, h * HAUT), 14, 56), _tas, pied, "Fond")
	# Le tas du haut pend du plafond, pointe en bas.
	var part := 0.3
	_vue(_revolution(func(v: float) -> Vector2:
		var h := 1.0 - part + v * part
		return Vector2(minf(galbe(h) - 0.06, pow(v, 1.25) * PANSE * 1.35), h * HAUT), 24, 56), _tas, pied, "Plafond")
	_vue(_revolution(func(v: float) -> Vector2:
		return Vector2(0.17 + 0.3 * pow(absf(2.0 * v - 1.0), 5.0) + 0.02 * sin(v * 40.0), lerpf(plein * 0.93, 1.0 - part + 0.012, v) * HAUT), 48, 16), _vif, pied, "Colonne")
	# Le sable répandu par la brèche.
	_vue(_revolution(func(v: float) -> Vector2: return Vector2((1.0 - v) * 4.4, 2.3 * pow(v, 1.35)), 16, 40), _repandu(), Transform3D(Basis.from_scale(Vector3(0.95, 1, 1.35)), Vector3(0, 0.75, 6.2)), "Coulee")
	_lueur = OmniLight3D.new()
	_lueur.light_color = Color(1.0, 0.68, 0.32)
	_lueur.omni_range = 22.0
	_lueur.position = pied * Vector3(0, HAUT * 0.5, 0)
	add_child(_lueur)
	# Des grains qui montent autour, jusque dans le ciel.
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 40, 28))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pas := ParticleProcessMaterial.new()
	pas.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pas.emission_ring_axis = Vector3.UP
	pas.emission_ring_radius = 11.0
	pas.emission_ring_inner_radius = 6.0
	pas.emission_ring_height = 0.5
	pas.direction = Vector3.UP
	pas.spread = 4.0
	pas.initial_velocity_min = 1.2
	pas.initial_velocity_max = 3.2
	pas.gravity = Vector3.ZERO
	pas.orbit_velocity_min = 0.015
	pas.orbit_velocity_max = 0.05
	p.process_material = pas
	var grain := BoxMesh.new()
	grain.size = Vector3.ONE * 0.045
	grain.material = Atelier._unie(Color(1.0, 0.72, 0.36), 0.8, 0.0, 0.9)
	p.draw_pass_1 = grain
	p.position.y = 0.6
	add_child(p)


func _repandu() -> ShaderMaterial:
	var m: ShaderMaterial = _tas.duplicate()
	m.set_shader_parameter("vitesse", 0.0)
	return m


func _vue(maille: ArrayMesh, matiere: Material, tr: Transform3D, nom: String) -> void:
	var vue := MeshInstance3D.new()
	vue.name = nom
	vue.mesh = maille
	vue.material_override = matiere
	vue.transform = tr
	if matiere == _verre:
		vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vue)


## Surface tournée : `profil(v)` → Vector2(rayon, hauteur) ; `trou(angle, v)` → COLOR.r.
func _revolution(profil: Callable, nv: int, nu: int, trou := Callable()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		var v := float(j) / nv
		var p: Vector2 = profil.call(v)
		for i in nu + 1:
			var a := TAU * i / nu
			st.set_uv(Vector2(3.0 * i / nu, p.y / 7.0))
			st.set_color(Color(trou.call(a, v) if trou.is_valid() else 0.0, 0, 0))
			st.add_vertex(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			for s: int in [0, 1, nu + 1, 1, nu + 2, nu + 1]:
				st.add_index(k + s)
	st.generate_normals()
	return st.commit()


## Douze pierres levées ; la k-ième porte k clous de bronze. Deux sont tombées, une manque : la septième.
func _heures() -> void:
	var bronze := Atelier._unie(Color(0.34, 0.22, 0.09), 0.4, 0.85)
	for h in range(1, 13):
		if h == 7:
			continue
		var a := TAU * h / 12.0 - PI * 0.5
		var haut := _hasard.randf_range(2.8, 4.6)
		var borne := Gres.borne(haut + 1.2, 0.85, 60 + h)
		var tr := Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a) * RONDE, -1.2, sin(a) * RONDE))
		if h in [4, 10]:
			tr = tr * Transform3D(Basis(Vector3.RIGHT, 1.32), Vector3(0, 1.4, -1.2))
		else:
			tr = tr * Transform3D(Basis(Vector3.RIGHT, _hasard.randf_range(-0.1, 0.1)) * Basis(Vector3.BACK, _hasard.randf_range(-0.07, 0.07)), Vector3.ZERO)
		borne.transform = tr
		add_child(borne, true)
		var clous := Atelier.new()
		for k in h:
			var rang := k / 3
			var p := Vector3((k % 3 - (mini(h - rang * 3, 3) - 1) * 0.5) * 0.3, haut + 0.55 - rang * 0.32, -0.5)
			clous._tour(bronze, [Vector2(0.0, 0.1), Vector2(0.06, 0.08), Vector2(0.095, 0.0), Vector2(0.095, -0.14)], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), p), 12)
		var vue := MeshInstance3D.new()
		vue.mesh = clous._fondre()
		vue.visibility_range_end = 60.0
		borne.add_child(vue)
