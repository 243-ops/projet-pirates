extends "res://scripts/atelier.gd"
## Modèles des matériaux à ramasser (voir scripts/objets.gd, MATERIAUX), dessinés en code, à taille réelle.
## `modele(materiau, k)` : maillage de la variante k (3 par matériau), partagé par toutes les îles.
## Ajouter un matériau = une fonction `_<id>()` ici.

const Nature := preload("res://scripts/nature.gd")
const Minerais := preload("res://scripts/minerais.gd")
const Pierres := preload("res://scripts/pierres.gd")
const VARIANTES := 3
## Ce qui pousse reste droit ; le reste se couche selon la pente.
const PLANTES := ["lin", "coton"]

static var _modeles := {}

var _g := RandomNumberGenerator.new()
var _rocs := []


static func modele(materiau: String, k: int) -> Mesh:
	var cle := "%s%d" % [materiau, k % VARIANTES]
	if not _modeles.has(cle):
		var a = load("res://scripts/ressources_modeles.gd").new()
		a._g.seed = hash(cle)
		if materiau.begins_with("filon_"):
			a._gisement(materiau.trim_prefix("filon_"), true)
		elif Minerais.connait(materiau) and materiau != "fer":
			a._gisement(materiau, false)
		elif a.has_method("_" + materiau):
			a.call("_" + materiau)
		else:
			a._cuir()
		var forme: ArrayMesh = a._fondre()
		for r in a._rocs:  # morceaux de roche scannée, gardés tels quels
			var st := SurfaceTool.new()
			st.append_from(r[0], 0, r[1])
			st.set_material(r[2])
			st.commit(forme)
		_modeles[cle] = forme
	return _modeles[cle]


## Petite étoile qui scintille de temps en temps à la hauteur `y` : on repère l'objet sans qu'il brille en permanence.
static func eclat(y: float) -> MeshInstance3D:
	if not _modeles.has("eclat"):
		var q := QuadMesh.new()
		q.size = Vector2(0.42, 0.42)
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/items/eclat.gdshader")
		q.material = m
		_modeles["eclat"] = q
	var etoile := MeshInstance3D.new()
	etoile.mesh = _modeles["eclat"]
	etoile.position.y = y
	etoile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	etoile.visibility_range_end = 25.0
	return etoile


static func _glane(nom: String, teinte: Color, bout: Color, reglages := {}) -> ShaderMaterial:
	if not _matieres.has("glane_" + nom):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/items/glane.gdshader")
		m.set_shader_parameter("teinte", teinte)
		m.set_shader_parameter("bout", bout)
		m.set_shader_parameter("bruit", _nuages())
		for r in reglages:
			m.set_shader_parameter(r, reglages[r])
		_matieres["glane_" + nom] = m
	return _matieres["glane_" + nom]


# --- Formes --------------------------------------------------------------------------

func _h(a: float, b: float) -> float:
	return _g.randf_range(a, b)


## Surface courbe : f(u, v) → point, u et v de 0 à 1. UV2 = (écart au milieu, v).
func _nappe(m: Material, f: Callable, nu: int, nv: int, lisse := true) -> void:
	for i in nu:
		for j in nv:
			var c := [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
			var p := []
			var uv2 := []
			for q: Vector2 in c:
				var u := q.x / nu
				var v := q.y / nv
				p.append(f.call(u, v))
				uv2.append(Vector2(u * 2.0 - 1.0, v))
			_quad(m, p, Vector3.ZERO, [], uv2, lisse)


## Boule bosselée.
func _motte(m: Material, c: Vector3, r: Vector3, bosse := 0.15, nu := 10, nv := 6, lisse := true) -> void:
	var k := _g.randf() * 20.0
	_nappe(m, func(u: float, v: float) -> Vector3:
		var a := TAU * (0.0 if u > 0.999 else u)
		var d := Vector3(sin(PI * v) * cos(a), -cos(PI * v), sin(PI * v) * sin(a))
		var e := sin(d.x * 5.1 + k) + sin(d.y * 6.3 + k * 1.7) + sin(d.z * 5.7 + k * 2.3)
		return c + d * r * (1.0 + bosse * e / 2.0), nu, nv, lisse)


## Objet tourné aux arêtes adoucies.
func _vase(m: Material, profil: Array, t: Transform3D, cotes: int) -> void:
	_nappe(m, func(u: float, v: float) -> Vector3:
		var a := TAU * (0.0 if u > 0.999 else u)
		var p: Vector2 = profil[roundi(v * (profil.size() - 1))]
		return t * Vector3(cos(a) * p.x, p.y, sin(a) * p.x), cotes, profil.size() - 1)


func _tige(m: Material, points: Array, ra: float, rb: float, cotes := 5) -> void:
	var n := points.size() - 1
	for i in n:
		_tube(m, points[i], points[i + 1], lerpf(ra, rb, float(i) / n), lerpf(ra, rb, float(i + 1) / n), cotes)


## Feuille ou pétale : part de `p` vers `d`, retombe de `chute`.
func _feuille(m: Material, p: Vector3, d: Vector3, long: float, large: float, chute := 0.25, creux := 0.2, n := 4) -> void:
	d = d.normalized()
	var cote := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var haut := cote.cross(d)
	_nappe(m, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var l := large * 0.5 * pow(maxf(sin(PI * (0.06 + 0.92 * v)), 0.0), 0.75)
		return p + d * long * v + cote * x * l + haut * absf(x) * l * creux * 2.0 - Vector3.UP * chute * long * v * v, 2, n)


## Valve de coquillage couchée dans le repère `t` (creux vers +Y, charnière vers -Z).
func _valve(dehors: Material, dedans: Material, t: Transform3D, long: float, large: float, fond: float, cotes := 0, onde := 0.03) -> void:
	var k := _g.randf() * 9.0
	for face in 2:
		var retrait := 0.0 if face == 0 else 0.035 * long
		_nappe(dehors if face == 0 else dedans, func(u: float, v: float) -> Vector3:
			var a := TAU * (0.0 if u > 0.999 else u)
			var bord := Vector3(sin(a) * large * 0.5 * (1.0 + 0.14 * cos(a)), 0, cos(a) * long * 0.5) * (1.0 + onde * sin(a * 5.0 + k) + onde * 0.6 * sin(a * 11.0 + k))
			var sommet := Vector3(0, 0, -long * 0.32)
			var q := sommet.lerp(bord, v)
			q.y = -fond * pow(1.0 - pow(v, 2.2), 0.7)
			if face == 0:
				q.y += sin(v * 30.0) * 0.004 * long * v + (sin(a * cotes) * 0.022 * long * v if cotes else 0.0)
			else:
				q = Vector3(q.x * 0.97, q.y * 0.94 + retrait * (1.0 - v), q.z * 0.97)
			return t * q, maxi(24, cotes * 3), 9)


func _tourne(p: Vector3, x := 0.0, y := 0.0, z := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))), p)


# --- Plantes -------------------------------------------------------------------------

func _lin() -> void:
	var tige := _glane("lin_tige", Color(0.2, 0.32, 0.11), Color(0.42, 0.46, 0.19), {"jour": 0.8, "vent": 0.14})
	var fleur := _glane("lin_fleur", Color(0.62, 0.7, 0.9), Color(0.13, 0.24, 0.68), {"jour": 0.5, "vent": 0.14, "taches": 0.15, "bascule": 0.3})
	var coeur := _glane("lin_coeur", Color(0.75, 0.6, 0.2), Color(0.75, 0.6, 0.2), {"vent": 0.14})
	var graine := _glane("lin_graine", Color(0.42, 0.31, 0.12), Color(0.55, 0.43, 0.2), {"vent": 0.14})
	for i in 24:
		var a := i * 2.4
		var r := 0.028 * sqrt(i)
		var h := _h(0.46, 0.74)
		var pied := Vector3(cos(a) * r, -0.03, sin(a) * r)
		var penche := Vector3(cos(a), 0, sin(a)) * (0.05 + r * 0.9) + Vector3(_h(-0.04, 0.04), 0, _h(-0.04, 0.04))
		var axe := func(v: float) -> Vector3: return pied + penche * v * v + Vector3.UP * h * v
		_tige(tige, [axe.call(0.0), axe.call(0.35), axe.call(0.7), axe.call(1.0)], 0.0036, 0.002, 4)
		for f in 9:
			var v := 0.14 + 0.085 * f
			var b := f * 2.4 + a
			_feuille(tige, axe.call(v), Vector3(cos(b), 1.3, sin(b)), _h(0.045, 0.065), 0.008, 0.2, 0.1, 2)
		for b in _g.randi_range(1, 3):
			var c := _g.randf() * TAU
			var bout: Vector3 = axe.call(1.0) + Vector3(cos(c) * 0.05, _h(0.0, 0.06), sin(c) * 0.05)
			_tige(tige, [axe.call(0.86), bout], 0.002, 0.0014, 3)
			if _g.randf() < 0.62:
				var face := Vector3(cos(c) * 0.5, 1.0, sin(c) * 0.5).normalized()
				var u := face.cross(Vector3.RIGHT).normalized()
				var w := face.cross(u)
				for p in 5:
					var e := TAU * p / 5.0
					_feuille(fleur, bout, u * cos(e) + w * sin(e) + face * 0.45, 0.022, 0.021, 0.1, 0.12, 3)
				_motte(coeur, bout + face * 0.004, Vector3.ONE * 0.003, 0.0, 5, 3)
			else:
				_motte(graine, bout, Vector3(0.0065, 0.008, 0.0065), 0.05, 6, 4)


func _coton() -> void:
	var bois := _glane("coton_bois", Color(0.26, 0.15, 0.09), Color(0.3, 0.24, 0.12), {"vent": 0.05})
	var feuille := _glane("coton_feuille", Color(0.2, 0.33, 0.1), Color(0.36, 0.42, 0.15), {"jour": 0.8, "vent": 0.05, "taches": 0.5})
	var capsule := _glane("coton_capsule", Color(0.2, 0.11, 0.055), Color(0.32, 0.2, 0.1), {"vent": 0.05})
	var ouate := _glane("coton_ouate", Color(0.86, 0.83, 0.76), Color(0.93, 0.91, 0.86), {"vent": 0.05, "taches": 0.13, "rugueux": 1.0, "jour": 0.25})
	var fini := []
	for i in 4:
		var a := TAU * i / 4.0 + _h(-0.4, 0.4)
		var h := _h(0.5, 0.72)
		var axe := func(v: float) -> Vector3: return Vector3(cos(a), 0, sin(a)) * (0.02 + 0.2 * v * v) + Vector3.UP * (h * v - 0.03)
		_tige(bois, [axe.call(0.0), axe.call(0.4), axe.call(0.75), axe.call(1.0)], 0.009, 0.004)
		fini.append([axe.call(1.0), Vector3(cos(a) * 0.35, 1, sin(a) * 0.35)])
		for b in 4:
			var v := 0.3 + 0.17 * b
			var c := a + (1.0 if b % 2 else -1.0) * _h(0.7, 1.5)
			var d := Vector3(cos(c), _h(0.35, 0.8), sin(c)).normalized()
			var p: Vector3 = axe.call(v)
			var q := p + d * _h(0.09, 0.16)
			_tige(bois, [p, q], 0.004, 0.0026, 4)
			if b == 1 or b == 3:
				fini.append([q, d + Vector3.UP * 0.6])
			for f in 3:
				var e := c + (f - 1.0) * 1.7
				var fd := Vector3(cos(e), 0.25, sin(e)).normalized()
				var fp := p.lerp(q, 0.55)
				_tige(feuille, [fp, fp + fd * 0.045], 0.0018, 0.0013, 3)
				for lobe in [-0.75, 0.0, 0.75]:
					var l := fd.rotated(Vector3.UP, lobe)
					_feuille(feuille, fp + fd * 0.042, l, 0.105 if lobe == 0.0 else 0.08, 0.06, 0.45, 0.2, 4)
	for f in fini:
		var d: Vector3 = f[1].normalized()
		var u := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK).normalized()
		var w := d.cross(u)
		var p: Vector3 = f[0]
		var k := _g.randf() * TAU
		for s in 5:
			var e := k + TAU * s / 5.0
			_feuille(capsule, p - d * 0.004, (u * cos(e) + w * sin(e)) + d * 0.35, 0.05, 0.024, 0.0, 0.5, 3)
		for s in 5:
			var e := k + 0.6 + TAU * s / 5.0
			_motte(ouate, p + d * 0.026 + (u * cos(e) + w * sin(e)) * 0.02, Vector3(0.024, 0.026, 0.024) * _h(0.9, 1.15), 0.2, 9, 6)
		_motte(ouate, p + d * 0.046, Vector3.ONE * 0.023, 0.2, 9, 6)


# --- Bords de mer --------------------------------------------------------------------

func _plume() -> void:
	var rachis := _glane("plume_tuyau", Color(0.75, 0.7, 0.58), Color(0.4, 0.38, 0.35), {"rugueux": 0.4})
	var barbe := _glane("plume_barbe", Color(0.86, 0.86, 0.84), Color(0.09, 0.09, 0.1), {"bascule": 0.86, "fondu": 0.12, "stries": 0.35, "taches": 0.12, "jour": 0.3})
	var grise := _glane("plume_grise", Color(0.6, 0.62, 0.65), Color(0.3, 0.32, 0.35), {"stries": 0.4, "taches": 0.2, "jour": 0.2})
	var duvet := _glane("plume_duvet", Color(0.8, 0.8, 0.78), Color(0.8, 0.8, 0.78), {"rugueux": 1.0, "taches": 0.1, "jour": 0.4})
	for i in 5:
		var plantee := i == 0
		var long := _h(0.36, 0.44) if i < 3 else _h(0.17, 0.24)
		var a := _g.randf() * TAU
		var t := _tourne(Vector3(0, -0.03, 0), _h(-20, -10), rad_to_deg(a), 0) if plantee else _tourne(Vector3(cos(a) * 0.13, 0.014 + 0.012 * i, sin(a) * 0.13), 85.0 + _h(-3, 3), rad_to_deg(a) + _h(60, 120) * i, _h(-12, 12))
		if not plantee:
			t.origin -= t.basis.y * long * 0.4
		var courbe := long * _h(0.08, 0.16)
		var axe := func(v: float) -> Vector3: return t * Vector3(0, v * long, -courbe * v * v)
		_tige(rachis, [axe.call(0.0), axe.call(0.3), axe.call(0.6), axe.call(0.96)], 0.0032, 0.001, 5)
		for cote in [-1.0, 1.0]:
			var large := long * (0.075 if cote > 0 else 0.045)
			var fente := _h(0.35, 0.8)
			_nappe(barbe if i % 2 == 0 else grise, func(u: float, v: float) -> Vector3:
				var w := 0.2 + 0.8 * v
				var l := large * pow(sin(PI * clampf(0.05 + v * 0.93, 0.0, 1.0)), 0.45) * (1.0 - 0.2 * v)
				var dent := 1.0 - 0.5 * maxf(0.0, 1.0 - absf(v - fente) * 26.0)
				return t * Vector3(cote * u * l * dent, w * long + u * l * 0.55 - 0.02 * long, -courbe * w * w + u * u * l * 0.35), 2, 26)
		for d in 9:
			var b := _g.randf() * TAU
			_feuille(duvet, axe.call(0.17 + 0.01 * d), t.basis * Vector3(cos(b), 0.7, sin(b) * 0.4), 0.028, 0.005, 0.1, 0.0, 2)


func _ecaille() -> void:
	var ecaille := _glane("ecaille", Color(0.16, 0.34, 0.4), Color(0.6, 0.7, 0.66), {"nacre": 0.75, "rugueux": 0.22, "metal": 0.35, "taches": 0.25, "bascule": 0.62, "jour": 0.2})
	var arete := _glane("arete", Color(0.72, 0.66, 0.53), Color(0.8, 0.75, 0.63), {"rugueux": 0.6})
	for i in 26:
		var a := i * 2.4
		var r := 0.032 * sqrt(i)
		var t := _tourne(Vector3(cos(a) * r, 0.05 * exp(-r * 9.0) + 0.012, sin(a) * r), _h(-28, 28), _g.randf() * 360.0, _h(-28, 28))
		var e := _h(0.036, 0.056)
		_nappe(ecaille, func(u: float, v: float) -> Vector3:
			var b := lerpf(-1.25, 1.25, u)
			var q := Vector3(sin(b) * v, 0, cos(b) * v) * e * (1.0 + 0.05 * cos(b * 12.0) * v)
			return t * (q * Vector3(0.85, 1, 1) + Vector3(0, -(q.x * q.x + (q.z - e * 0.5) * (q.z - e * 0.5)) * 6.0, -e * 0.5)), 8, 4)
	# L'arête du poisson, restée à côté.
	var s := _tourne(Vector3(0.13, 0.02, -0.05), 0, _h(0, 360), 0)
	var dos := func(v: float) -> Vector3: return s * Vector3(sin(v * 2.4) * 0.03, 0.006 * sin(v * 5.0), (v - 0.5) * 0.34)
	for k in 14:
		var v := k / 14.0
		_tube(arete, dos.call(v), dos.call(v + 1.0 / 14.0), 0.0045 * (1.0 - v * 0.6), 0.0032 * (1.0 - v * 0.6), 6)
		if k > 1 and k < 12:
			for c in [-1.0, 1.0]:
				var l := 0.06 * sin(PI * (0.15 + v * 0.75))
				_tige(arete, [dos.call(v), dos.call(v) + s.basis * Vector3(c * l * 0.7, 0.012, l * 0.35), dos.call(v) + s.basis * Vector3(c * l, 0.002, l * 0.8)], 0.0018, 0.0007, 3)
	for c in [-0.5, 0.5]:
		_feuille(arete, dos.call(1.0), s.basis * Vector3(c, 0.05, 0.8), 0.06, 0.02, 0.0, 0.1, 3)
	_motte(arete, dos.call(-0.05), Vector3(0.014, 0.016, 0.024), 0.15, 8, 5)


func _fer() -> void:
	var rouille := _glane("fer_rouille", Color(0.17, 0.075, 0.035), Color(0.27, 0.125, 0.055), {"taches": 0.8, "rugueux": 0.9, "fondu": 1.0, "relief": 1.2})
	var minerai := _glane("fer_minerai", Color(0.3, 0.29, 0.29), Color(0.4, 0.37, 0.35), {"taches": 0.35, "rugueux": 0.34, "metal": 0.95, "relief": 0.5})
	var noms := ["namaqualand_boulder_02", "namaqualand_boulder_04", "namaqualand_boulder_05"]
	for i in 4:
		var a := i * 2.1 + _h(-0.3, 0.3)
		var d := 0.0 if i == 0 else 0.21
		var large := 0.42 if i == 0 else _h(0.13, 0.22)
		var maille: Mesh = Nature.variantes(noms[_g.randi() % 3])[0]
		var boite: AABB = maille.get_aabb()
		var e := large / maxf(maxf(boite.size.x, boite.size.z), boite.size.y * 1.3)
		var pied := Vector3(cos(a) * d, -0.02, sin(a) * d)
		_rocs.append([maille, Transform3D(Basis(Vector3.UP, _h(0, TAU)).scaled(Vector3.ONE * e), pied), _roche_rouillee(maille)])
		# Le métal affleure : petits cristaux cubiques serrés en deux ou trois filons.
		var haut := boite.size.y * e
		for filon in (3 if i == 0 else 1):
			var b := _h(0, TAU)
			for k in 9:
				var n := Vector3(cos(b), _h(0.2, 1.3), sin(b)).normalized()
				b += _h(-0.16, 0.2)
				var t := _h(0.014, 0.036) * (1.0 if i == 0 else 0.6)
				var p := _surface(maille, _rocs[-1][1], pied + Vector3.UP * haut * 0.4, n)
				_boite(minerai, Vector3(t, t * _h(0.7, 1.2), t * _h(0.7, 1.1)), Transform3D(Basis.from_euler(Vector3(_h(0, 3), _h(0, 3), _h(0, 3))), p))
	for i in 12:
		var a := _g.randf() * TAU
		var r := _h(0.22, 0.36)
		_motte(rouille if i % 3 else minerai, Vector3(cos(a) * r, 0.006, sin(a) * r), Vector3.ONE * _h(0.008, 0.02), 0.25, 7, 5, i % 3 > 0)


## La pierre scannée, brunie par le fer.
func _roche_rouillee(maille: Mesh) -> Material:
	var origine: Material = maille.surface_get_material(0)
	if not _matieres.has(["rouille", origine]):
		var m: Material = origine.duplicate()
		if m is StandardMaterial3D:
			m.albedo_color = Color(0.4, 0.33, 0.3)
		_matieres[["rouille", origine]] = m
	return _matieres[["rouille", origine]]


## Point de la pierre rencontré depuis `centre` dans la direction `n`.
func _surface(maille: Mesh, t: Transform3D, centre: Vector3, n: Vector3) -> Vector3:
	var inverse := t.affine_inverse()
	var loin := centre + n * 2.0
	var touche := maille.generate_triangle_mesh().intersect_segment(inverse * loin, inverse * centre)
	return t * touche["position"] if touche else centre


func _nacre() -> void:
	var croute := _glane("nacre_croute", Color(0.2, 0.17, 0.14), Color(0.38, 0.33, 0.27), {"relief": 1.6, "taches": 0.8, "rugueux": 0.95})
	var nacre := _glane("nacre", Color(0.62, 0.62, 0.62), Color(0.78, 0.74, 0.74), {"relief": 0.0, "nacre": 0.85, "rugueux": 0.16, "metal": 0.25, "taches": 0.12})
	_valve(croute, nacre, _tourne(Vector3(0, 0.075, 0), 24, _h(0, 360), _h(-8, 8)), 0.27, 0.21, 0.06, 0, 0.035)
	_valve(croute, nacre, _tourne(Vector3(0.17, 0.05, 0.09), 14, _h(0, 360), 14), 0.16, 0.125, 0.04, 0, 0.035)
	_valve(croute, nacre, _tourne(Vector3(-0.13, 0.005, 0.15), 180, _h(0, 360), 8), 0.14, 0.11, 0.035, 0, 0.035)
	for i in 6:
		var a := _g.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * _h(0.16, 0.26) + Vector3.UP * 0.008
		_feuille(nacre, p, Vector3(_h(-1, 1), 0.12, _h(-1, 1)), _h(0.03, 0.05), 0.025, 0.0, 0.2, 2)


func _perle() -> void:
	var croute := _glane("huitre", Color(0.17, 0.16, 0.14), Color(0.42, 0.39, 0.33), {"relief": 1.8, "taches": 0.9, "rugueux": 0.95})
	var nacre := _glane("huitre_nacre", Color(0.66, 0.65, 0.63), Color(0.5, 0.48, 0.5), {"relief": 0.0, "nacre": 0.5, "rugueux": 0.2, "metal": 0.15, "taches": 0.15, "bascule": 0.85})
	var chair := _glane("huitre_chair", Color(0.42, 0.38, 0.32), Color(0.3, 0.27, 0.24), {"rugueux": 0.2, "taches": 0.4, "jour": 0.3})
	var perle := _glane("perle", Color(0.9, 0.87, 0.82), Color(0.9, 0.87, 0.82), {"relief": 0.0, "nacre": 0.28, "rugueux": 0.12, "metal": 0.1, "taches": 0.03})
	var t := _tourne(Vector3(0, 0.05, 0), 6, _h(0, 360), 0)
	_valve(croute, nacre, t, 0.24, 0.19, 0.045, 0, 0.055)
	_valve(croute, nacre, t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(112)) * Basis(Vector3.BACK, PI), Vector3(0, 0.1, -0.15)), 0.23, 0.185, 0.04, 0, 0.055)
	_motte(chair, t * Vector3(0, -0.024, 0.0), Vector3(0.065, 0.014, 0.075), 0.14, 12, 6)
	_motte(perle, t * Vector3(0.01, 0.006, 0.02), Vector3.ONE * 0.021, 0.0, 18, 12)
	for i in 3:
		var a := i * 2.2 + 1.0
		_valve(croute, nacre, _tourne(Vector3(cos(a) * 0.19, 0.012, sin(a) * 0.19), 180 + _h(-14, 14), _h(0, 360), _h(-14, 14)), _h(0.08, 0.12), 0.08, 0.026, 0, 0.055)


func _corail() -> void:
	var rouge := _glane("corail", Color(0.42, 0.028, 0.02), Color(0.62, 0.11, 0.07), {"relief": 0.8, "taches": 0.3, "rugueux": 0.55, "bascule": 0.8})
	var socle := _glane("corail_socle", Color(0.2, 0.18, 0.15), Color(0.32, 0.29, 0.24), {"relief": 1.6, "taches": 0.8, "rugueux": 0.95})
	_motte(socle, Vector3(0, 0.015, 0), Vector3(0.13, 0.06, 0.11), 0.2, 9, 6, false)
	for i in 4:
		var a := TAU * i / 4.0 + _h(-0.4, 0.4)
		_branche(rouge, Vector3(cos(a) * 0.03, 0.04, sin(a) * 0.03), Vector3(cos(a) * 0.55, 1, sin(a) * 0.55).normalized(), 0.13, 0.017, 4)


func _branche(m: Material, p: Vector3, d: Vector3, long: float, r: float, reste: int) -> void:
	var milieu := p + d * long * 0.5 + Vector3(_h(-1, 1), _h(-0.3, 0.5), _h(-1, 1)) * long * 0.1
	var bout := p + d * long
	_tige(m, [p, milieu, bout], r, r * 0.74, 7)
	_motte(m, bout, Vector3.ONE * r * (0.8 if reste else 1.05), 0.05, 7, 4)
	if reste == 0:
		return
	var axe := Vector3(_h(-1, 1), _h(-0.2, 0.2), _h(-1, 1)).normalized()
	for s in [-1.0, 1.0]:
		var n := (d.rotated(axe, s * _h(0.35, 0.65)) + Vector3.UP * 0.18).normalized()
		_branche(m, bout, n, long * _h(0.62, 0.82), r * 0.74, reste - 1)


## La soie marine : la barbe dorée d'une grande coquille plantée dans le sable.
func _soie() -> void:
	var coque := _glane("soie_coque", Color(0.13, 0.075, 0.045), Color(0.33, 0.2, 0.115), {"relief": 0.9, "taches": 0.6, "rugueux": 0.5, "jour": 0.35, "bascule": 0.7, "fondu": 0.9})
	var fil := _glane("soie_fil", Color(0.42, 0.3, 0.12), Color(0.85, 0.74, 0.45), {"rugueux": 0.28, "metal": 0.35, "taches": 0.2, "jour": 0.4, "vent": 0.1})
	var tour := _tourne(Vector3(0, -0.04, 0), 10, _h(0, 360), _h(-9, 9))
	for c in [-1.0, 1.0]:
		var t := tour * _tourne(Vector3.ZERO, c * 5.0)
		_nappe(coque, func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			var l := 0.03 + 0.1 * pow(v, 0.75)
			var y := v * 0.46 - x * x * 0.09 * v * v
			return t * Vector3(x * l, y + 0.006 * sin(x * 24.0) * v, c * (0.012 + 0.035 * (1.0 - x * x) * sin(PI * (0.12 + 0.8 * v)) + 0.0028 * sin(x * 38.0) * v)), 28, 12)
	for i in 70:
		var a := _g.randf() * TAU
		var depart := tour * Vector3(_h(0.02, 0.05), _h(0.09, 0.15), _h(-0.02, 0.02))
		var d := (tour.basis * Vector3(1, 0, 0)).lerp(Vector3(cos(a), 0, sin(a)), 0.35).normalized()
		var l := _h(0.13, 0.27)
		_nappe(fil, func(u: float, v: float) -> Vector3:
			var q := depart + d * l * v + Vector3.UP * (0.07 * sin(PI * v) - v * v * (depart.y - 0.008))
			return q + d.cross(Vector3.UP) * ((u - 0.5) * 0.0035 + 0.012 * sin(v * 7.0 + a * 3.0) * v), 1, 7)


# --- Objets rares --------------------------------------------------------------------

func _cuir() -> void:
	var cuir := _glane("peau", Color(0.2, 0.095, 0.045), Color(0.29, 0.15, 0.075), {"relief": 0.9, "taches": 0.45, "rugueux": 0.62, "fondu": 1.0})
	var t := _tourne(Vector3(0, 0.068, 0), 0, _h(0, 360), 0)
	_nappe(cuir, func(u: float, v: float) -> Vector3:
		var a := v * TAU * 2.6 + 0.6
		var r := 0.02 + 0.048 * v
		var bord := (u * 2.0 - 1.0) * (0.23 + 0.012 * sin(a * 1.7))
		var q := Vector3(bord, sin(a) * r, cos(a) * r)
		return t * (q + Vector3(0, 0.003 * sin(u * 17.0), 0)), 10, 46)
	for x in [-0.12, 0.13]:
		for k in 14:
			var a := TAU * k / 14.0
			var b := TAU * (k + 1) / 14.0
			_tube(_corde, t * Vector3(x, sin(a) * 0.072, cos(a) * 0.072), t * Vector3(x, sin(b) * 0.072, cos(b) * 0.072), 0.006, 0.006, 5)
		_motte(_corde, t * Vector3(x, 0.075, 0.01), Vector3(0.013, 0.01, 0.013), 0.1, 6, 4)
		for s in [-1.0, 1.0]:
			_tige(_corde, [t * Vector3(x, 0.078, 0.01), t * Vector3(x + s * 0.03, 0.08, 0.05), t * Vector3(x + s * 0.045, 0.03, 0.083)], 0.004, 0.003, 4)


func _teinture() -> void:
	var terre := _glane("pot", Color(0.25, 0.135, 0.085), Color(0.31, 0.18, 0.115), {"relief": 0.6, "taches": 0.45, "rugueux": 0.9})
	var bleu := _glane("indigo", Color(0.02, 0.03, 0.16), Color(0.035, 0.05, 0.26), {"relief": 1.2, "taches": 0.5, "rugueux": 0.9})
	var linge := _glane("linge_teint", Color(0.05, 0.075, 0.3), Color(0.5, 0.47, 0.4), {"relief": 1.0, "taches": 0.4, "rugueux": 0.95, "bascule": 0.75})
	_vase(terre, [Vector2(0, 0), Vector2(0.06, 0), Vector2(0.095, 0.05), Vector2(0.1, 0.09), Vector2(0.075, 0.135), Vector2(0.07, 0.15), Vector2(0.085, 0.165), Vector2(0.076, 0.17), Vector2(0.062, 0.15)], _ici(Vector3.ZERO), 28)
	_motte(bleu, Vector3(0, 0.14, 0), Vector3(0.066, 0.02, 0.066), 0.15, 14, 6)
	var k := _g.randf() * 6.0
	_nappe(linge, func(u: float, v: float) -> Vector3:
		var a := TAU * (0.0 if u > 0.999 else u)
		var r := v * (0.19 + 0.02 * sin(a * 3.0 + k))
		return Vector3(cos(a) * r, 0.006 + 0.01 * v * (1.0 + sin(a * 7.0 + k + v * 4.0)), sin(a) * r), 30, 6)


func _fil_or() -> void:
	var bois := _glane("bobine", Color(0.2, 0.11, 0.055), Color(0.28, 0.16, 0.085), {"taches": 0.4, "rugueux": 0.6})
	var or_ := _glane("fil_or", Color(0.95, 0.6, 0.2), Color(1.0, 0.7, 0.3), {"relief": 0.0, "metal": 1.0, "rugueux": 0.3, "taches": 0.1})
	var t := _tourne(Vector3(0, 0.055, 0), 90, 0, 0)
	t = _tourne(Vector3.ZERO, 0, _h(0, 360), 0) * t
	for y in [-0.075, 0.062]:
		_tour(bois, [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.004), Vector2(0.055, 0.009), Vector2(0.05, 0.013), Vector2(0, 0.013)], t * _ici(Vector3(0, y, 0)), 22)
	var profil := []
	for i in 45:
		profil.append(Vector2(0.036 + 0.003 * sin(PI * i / 44.0) + (0.0016 if i % 2 else 0.0), -0.062 + 0.124 * i / 44.0))
	_tour(or_, profil, t, 20)
	var bout := t * Vector3(0.037, 0.02, 0)
	var fuite := Vector3(t.basis.x.x, 0, t.basis.x.z).normalized()
	var trait_ := [bout]
	for i in 12:
		trait_.append(Vector3(bout.x, 0.004, bout.z) + fuite * 0.02 * (i + 1) + fuite.cross(Vector3.UP) * 0.03 * sin(i * 0.9))
	_tige(or_, trait_, 0.0016, 0.0016, 4)


# --- Objets des missions annexes (scenes/items/objet_mission.gd) ---------------------

## Herbe de lune : feuilles argentées en rosette et clochettes pâles, à peine lumineuses la nuit.
func _herbe_lune() -> void:
	var feuille := _glane("lune_feuille", Color(0.1, 0.17, 0.12), Color(0.42, 0.5, 0.47), {"jour": 0.3, "vent": 0.1, "taches": 0.25, "stries": 0.15, "rugueux": 0.5, "bascule": 0.65, "fondu": 1.0})
	var tige := _glane("lune_tige", Color(0.14, 0.2, 0.13), Color(0.3, 0.36, 0.3), {"vent": 0.1})
	var fleur := _glane("lune_fleur", Color(0.42, 0.48, 0.68), Color(0.85, 0.89, 0.97), {"jour": 0.6, "vent": 0.1, "taches": 0.08, "lueur": 0.16})
	var coeur := _glane("lune_coeur", Color(0.8, 0.72, 0.42), Color(0.8, 0.72, 0.42), {"vent": 0.1, "lueur": 0.2})
	for i in 22:
		var a := i * 2.4
		var v := i / 22.0
		_feuille(feuille, Vector3(cos(a), 0, sin(a)) * 0.012, Vector3(cos(a), 0.4 + 1.9 * v, sin(a)), _h(0.2, 0.3), 0.032, 0.7 - 0.45 * v, 0.3, 7)
	for i in 5:
		var a := TAU * i / 5.0 + _h(-0.4, 0.4)
		var h := _h(0.4, 0.56)
		var cote := Vector3(cos(a), 0, sin(a))
		var axe := func(v: float) -> Vector3: return cote * (0.02 + 0.17 * v * v * v) + Vector3.UP * h * (v - 0.12 * v * v * v * v)
		_tige(tige, [axe.call(0.0), axe.call(0.4), axe.call(0.7), axe.call(0.88), axe.call(1.0)], 0.0042, 0.002, 5)
		for f in 4:
			var p: Vector3 = axe.call(1.0 - 0.13 * f)
			var bas := (cote * _h(0.3, 0.7) * (1.0 if f % 2 == 0 else -0.8) + Vector3.DOWN).normalized()
			var u := bas.cross(Vector3.RIGHT if absf(bas.x) < 0.7 else Vector3.BACK).normalized()
			var w := bas.cross(u)
			var q := p + bas * 0.018
			_tige(tige, [p, q], 0.0015, 0.0012, 3)
			var e := 1.0 - 0.13 * (3 - f)
			_nappe(fleur, func(x: float, v: float) -> Vector3:
				var b := TAU * (0.0 if x > 0.999 else x)
				var r := (0.004 + 0.017 * pow(sin(minf(v * 1.9, 1.35)), 0.8) + 0.011 * pow(v, 5.0)) * e
				return q + bas * (0.042 * v + 0.007 * cos(b * 5.0) * pow(v, 6.0)) * e + (u * cos(b) + w * sin(b)) * r, 20, 8)
			_motte(coeur, q + bas * 0.036 * e, Vector3(0.0035, 0.007, 0.0035), 0.0, 6, 4)


## Fiole d'huile de lampe à demi enfoncée dans la vase : verre ambré, bouchon ciré, étiquette, cordelette.
func _fiole_huile() -> void:
	var verre := StandardMaterial3D.new()
	verre.albedo_color = Color(0.5, 0.27, 0.05, 0.8)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	verre.roughness = 0.07
	verre.metallic_specular = 0.75
	verre.emission_enabled = true
	verre.emission = Color(0.4, 0.18, 0.02)
	verre.emission_energy_multiplier = 0.25
	var huile := _unie(Color(0.5, 0.26, 0.04), 0.25, 0.0)
	var cire := _unie(Color(0.32, 0.05, 0.03), 0.45, 0.0)
	var papier := _unie(Color(0.55, 0.46, 0.31), 0.95, 0.0)
	var corde := _unie(Color(0.5, 0.39, 0.23), 0.95, 0.0)
	var vase_ := _glane("fiole_vase", Color(0.035, 0.03, 0.02), Color(0.14, 0.12, 0.08), {"taches": 0.6, "relief": 0.8, "rugueux": 0.4})
	_motte(vase_, Vector3(0, -0.02, 0), Vector3(0.2, 0.06, 0.18), 0.3, 16, 8)
	var t := Transform3D(Basis.from_euler(Vector3(_h(-0.25, 0.25), _h(0, TAU), _h(-0.35, 0.35))), Vector3(0, -0.02, 0))
	_vase(huile, [Vector2(0, 0.012), Vector2(0.088, 0.02), Vector2(0.092, 0.16), Vector2(0, 0.162)], t, 20)
	_vase(verre, [Vector2(0, 0), Vector2(0.09, 0.004), Vector2(0.1, 0.03), Vector2(0.1, 0.19), Vector2(0.075, 0.245), Vector2(0.034, 0.285), Vector2(0.032, 0.35), Vector2(0.043, 0.36), Vector2(0.03, 0.368)], t, 22)
	_vase(cire, [Vector2(0.04, 0.335), Vector2(0.045, 0.37), Vector2(0.034, 0.4), Vector2(0, 0.405)], t, 14)
	for i in 3:
		_vase(corde, [Vector2(0.033, 0.292 + 0.011 * i), Vector2(0.041, 0.297 + 0.011 * i), Vector2(0.033, 0.302 + 0.011 * i)], t, 14)
	for i in 6:
		var a := 0.22 * i
		var b := 0.22 * (i + 1)
		_quad(papier, [t * Vector3(cos(a) * 0.1025, 0.07, sin(a) * 0.1025), t * Vector3(cos(b) * 0.1025, 0.07, sin(b) * 0.1025), t * Vector3(cos(b) * 0.1025, 0.155, sin(b) * 0.1025), t * Vector3(cos(a) * 0.1025, 0.155, sin(a) * 0.1025)], t.basis * Vector3(cos(a), 0, sin(a)), [], [], true)


## Morille bleue : chapeau creusé d'alvéoles, pied blanc bleuté, un peu de mousse.
## Cerf-volant tombé dans l'herbe : losange de toile, baguettes, queue nouée.
func _cerf_volant() -> void:
	var tons := [_unie(Color(0.55, 0.07, 0.045), 0.85, 0.0), _unie(Color(0.78, 0.55, 0.15), 0.85, 0.0)]
	var bois := _unie(Color(0.32, 0.21, 0.11), 0.8, 0.0)
	var t := _tourne(Vector3(0, 0.42, 0), -0.95, _h(-0.6, 0.6), 0.1)
	var o := t * Vector3(0, 0.08, 0.03)
	var bouts := [t * Vector3(0, 0.45, 0), t * Vector3(0.42, 0.08, -0.05), t * Vector3(0, -0.58, 0), t * Vector3(-0.42, 0.08, -0.05)]
	for i in 4:
		var a: Vector3 = bouts[i]
		var b: Vector3 = bouts[(i + 1) % 4]
		_quad(tons[i % 2], [o, a, a.lerp(b, 0.5), b], t.basis.z)
		_quad(tons[i % 2], [b, a.lerp(b, 0.5), a, o], -t.basis.z)
		_tige(bois, [o, a], 0.012, 0.009)
	var p: Vector3 = bouts[2]
	for i in 7:
		var q := Vector3(p.x + 0.09 * sin(i * 1.3 + 0.8), 0.02, p.z + 0.1)
		_tige(tons[1], [p, q], 0.01, 0.01)
		if i % 2:
			_quad(tons[0], [q, q + Vector3(0.08, 0.02, 0.03), q + Vector3(0.08, 0.02, -0.03), q], Vector3.UP)
			_quad(tons[0], [q, q + Vector3(-0.08, 0.02, -0.03), q + Vector3(-0.08, 0.02, 0.03), q], Vector3.UP)
		p = q


func _morille() -> void:
	var chapeau := _glane("morille", Color(0.035, 0.055, 0.085), Color(0.3, 0.42, 0.5), {"taches": 0.25, "relief": 0.6, "rugueux": 0.7, "bascule": 0.5, "fondu": 0.7})
	var pied := _glane("morille_pied", Color(0.3, 0.42, 0.58), Color(0.72, 0.72, 0.66), {"stries": 0.2, "taches": 0.2, "bascule": 0.4})
	var mousse := _glane("morille_mousse", Color(0.06, 0.1, 0.025), Color(0.24, 0.31, 0.09), {"taches": 0.5, "relief": 0.9})
	_motte(mousse, Vector3(0, -0.01, 0), Vector3(0.17, 0.05, 0.15), 0.3, 14, 7)
	for i in 3:
		var h := [0.34, 0.24, 0.17][i] * _h(0.9, 1.1) as float
		var a := _h(0, TAU)
		var c := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.1)
		var penche := Vector3(cos(a), 0, sin(a)) * 0.12 * h
		_vase(pied, [Vector2(0.105 * h, 0), Vector2(0.13 * h, 0.06 * h), Vector2(0.095 * h, 0.2 * h), Vector2(0.09 * h, 0.4 * h), Vector2(0.1 * h, 0.5 * h)], Transform3D(Basis.IDENTITY, c), 12)
		var k := _h(0, 9)
		# UV2.y = profondeur de l'alvéole : fond sombre, crêtes claires.
		var nu := 44
		var nv := 30
		for u in nu:
			for v in nv:
				var p := []
				var uv := []
				for q: Vector2 in [Vector2(u, v), Vector2(u + 1, v), Vector2(u + 1, v + 1), Vector2(u, v + 1)]:
					var y := q.y / nv
					var b := TAU * q.x / nu
					var rang := y * 7.0
					var ligne := absf(sin(b * 4.0 + PI / 2.0 * floorf(rang) + 0.35 * sin(rang * 2.0 + k)))
					var crete := maxf(1.0 - ligne * 1.9, 1.0 - 2.2 * absf(sin(PI * rang)))
					crete = clampf(crete, 0.0, 1.0)
					var r := h * 0.235 * pow(maxf(sin(PI * pow(0.1 + 0.9 * y, 0.62)), 0.0), 0.7) * (0.8 + 0.2 * crete)
					p.append(c + penche * y + Vector3(cos(b) * r, h * (0.36 + 0.64 * y), sin(b) * r))
					uv.append(Vector2(0, crete))
				_quad(chapeau, p, Vector3.ZERO, [], uv, true)


## Sac de jute entrouvert, plein de minerai de fer.
func _sac_minerai() -> void:
	var jute := _glane("jute", Color(0.17, 0.115, 0.065), Color(0.34, 0.25, 0.15), {"taches": 0.45, "relief": 0.8, "rugueux": 0.95, "stries": 0.35})
	var minerai := _glane("fer_minerai", Color(0.3, 0.29, 0.29), Color(0.4, 0.37, 0.35), {"taches": 0.35, "rugueux": 0.34, "metal": 0.95, "relief": 0.5})
	var rouille := _glane("fer_rouille", Color(0.17, 0.075, 0.035), Color(0.27, 0.125, 0.055), {"taches": 0.8, "rugueux": 0.9, "fondu": 1.0, "relief": 1.2})
	var k := _h(0, 9)
	var profil := [0.0, 0.17, 0.215, 0.225, 0.21, 0.18, 0.15, 0.155, 0.185, 0.17, 0.12]
	var hauts := [0.0, 0.0, 0.05, 0.13, 0.22, 0.3, 0.35, 0.385, 0.41, 0.395, 0.34]
	_nappe(jute, func(u: float, v: float) -> Vector3:
		var a := TAU * (0.0 if u > 0.999 else u)
		var i := roundi(v * 10.0)
		var pli := 1.0 + (0.035 + 0.05 * smoothstep(0.4, 0.7, v)) * sin(a * 9.0 + k + v * 2.0) + 0.05 * sin(a * 3.0 + k)
		return Vector3(cos(a), 0, sin(a) * 0.88) * profil[i] * pli + Vector3.UP * (hauts[i] + 0.018 * sin(a * 2.0 + k) * v), 40, 10)
	for i in 16:
		var a := _g.randf() * TAU
		var r := sqrt(_g.randf()) * 0.13
		_motte(minerai if i % 3 == 0 else rouille, Vector3(cos(a) * r, 0.36 + 0.06 * (1.0 - r / 0.13), sin(a) * r), Vector3.ONE * _h(0.028, 0.05), 0.3, 7, 5, false)
	for i in 5:
		var a := _g.randf() * TAU
		_motte(minerai if i % 2 else rouille, Vector3(cos(a), 0.06, sin(a)) * _h(0.27, 0.36), Vector3.ONE * _h(0.022, 0.04), 0.3, 7, 5, false)


## Grand coquillage en spirale, couché sur le sable, l'ouverture rose tournée vers le haut.
func _coquillage() -> void:
	var dehors := _glane("conque", Color(0.6, 0.47, 0.34), Color(0.78, 0.7, 0.58), {"relief": 0.8, "taches": 0.5, "rugueux": 0.6, "fondu": 1.0})
	var dedans := _glane("conque_rose", Color(0.72, 0.36, 0.3), Color(0.82, 0.58, 0.5), {"relief": 0.0, "nacre": 0.2, "rugueux": 0.2, "taches": 0.1, "fondu": 1.0})
	var t := _tourne(Vector3(0, 0.075, 0), 84, _h(0, 360), 12)
	const TOURS := 5.0
	var spire := func(u: float, v: float, gros: float) -> Vector3:
		var a := v * TAU * TOURS
		var e := pow(2.0, (v - 1.0) * TOURS * 0.95)
		var b := TAU * (0.0 if u > 0.999 else u)
		var r := 0.058 * e * gros * (1.0 + 0.16 * maxf(0.0, sin(b)) * maxf(0.0, sin(a * 4.0)))
		var c := Vector3(cos(a), 0, sin(a)) * (0.05 * e + cos(b) * r)
		return t * (c + Vector3.UP * (0.2 - 0.26 * e + sin(b) * r * 1.35 - maxf(0.0, -sin(b)) * r * 0.9 * v * v))
	_nappe(dehors, func(u: float, v: float) -> Vector3: return spire.call(u, v, 1.0), 18, 110)
	_nappe(dedans, func(u: float, v: float) -> Vector3: return spire.call(u, 0.955 + 0.045 * v, 0.6 + 0.5 * v), 18, 8)


# --- Minerais (scripts/minerais.gd) -------------------------------------------------------

static func gemme(nom: String, teinte: Color, bout: Color, feu: float, lueur := 0.0, rugueux := 0.07) -> ShaderMaterial:
	if not _matieres.has("gemme_" + nom):
		var m := ShaderMaterial.new()
		m.shader = load("res://scenes/items/gemme.gdshader")
		m.set_shader_parameter("teinte", teinte)
		m.set_shader_parameter("bout", bout)
		m.set_shader_parameter("feu", feu)
		m.set_shader_parameter("lueur", lueur)
		m.set_shader_parameter("rugueux", rugueux)
		m.set_shader_parameter("bruit", _nuages())
		_matieres["gemme_" + nom] = m
	return _matieres["gemme_" + nom]


## Pierre scannée teintée comme la gangue du minerai.
func _roche_teintee(maille: Mesh, id: String, teinte: Color) -> Material:
	var origine: Material = maille.surface_get_material(0)
	if not _matieres.has([id, origine]):
		var m: Material = origine.duplicate()
		if m is StandardMaterial3D:
			m.albedo_color = teinte * 1.25
		_matieres[[id, origine]] = m
	return _matieres[[id, origine]]


## Un gisement : pierres de gangue d'où sort le minerai. « filon » = gros, planté dans la paroi (+Y = vers le joueur).
func _gisement(id: String, filon: bool) -> void:
	var r: Dictionary = Minerais.MINERAIS[id]
	var m: Material
	if r.has("gemme"):
		m = gemme(id, r["teinte"], r["bout"], r["gemme"], 0.0, 0.5 if id == "soufre" else 0.22 if id == "sel" else 0.07)
	else:
		m = _glane("minerai_" + id, r["teinte"], r["bout"], {"taches": 0.35, "rugueux": r["rugueux"], "metal": r["metal"], "relief": 0.6, "bascule": 0.8, "lueur": r.get("lueur", 0.0)})
	var noms := ["namaqualand_boulder_02", "namaqualand_boulder_04", "namaqualand_boulder_05"]
	var forme: String = r["forme"]
	for i in (5 if filon else 3):
		var a := i * 2.4 + _h(-0.3, 0.3)
		var d := 0.0 if i == 0 else (_h(0.32, 0.5) if filon else 0.17)
		var large := (_h(0.85, 1.0) if filon else 0.34) if i == 0 else (_h(0.35, 0.6) if filon else _h(0.1, 0.17))
		var maille: Mesh = Nature.variantes(noms[_g.randi() % 3])[0]
		var boite: AABB = maille.get_aabb()
		var e := large / maxf(maxf(boite.size.x, boite.size.z), boite.size.y * 1.3)
		var pied := Vector3(cos(a) * d, -0.14 if filon else -0.02, sin(a) * d)
		_rocs.append([maille, Transform3D(Basis(Vector3.UP, _h(0, TAU)).scaled(Vector3.ONE * e), pied), _roche_teintee(maille, id, r["gangue"])])
		var t: Transform3D = _rocs[-1][1]
		var coeur := pied + Vector3.UP * boite.size.y * e * 0.35
		for veine in (3 if i == 0 else 1):
			var b := _h(0, TAU)
			var h := _h(0.5, 1.6)
			for k in ({"cristal": 5, "octaedre": 3, "goutte": 4}.get(forme, 11) as int):
				var n := Vector3(cos(b), h, sin(b)).normalized()
				b += _h(-0.1, 0.24)
				h += _h(-0.16, 0.16)
				_grain_de(m, forme, _surface(maille, t, coeur, n), n, large * _h(0.55, 1.1))


## Un morceau de minerai qui sort de la pierre au point p, vers n.
func _grain_de(m: Material, forme: String, p: Vector3, n: Vector3, taille: float) -> void:
	match forme:
		"cristal":
			var axe := (n + Vector3(_h(-0.5, 0.5), _h(-0.1, 0.5), _h(-0.5, 0.5))).normalized()
			var long := taille * _h(0.12, 0.34)
			Pierres._prisme(_st(m), p - axe * long * 0.25, axe, long * _h(0.16, 0.24), long * 1.25, 0.28, _h(0, TAU))
		"octaedre":
			var axe := (n + Vector3(_h(-0.4, 0.4), 0.2, _h(-0.4, 0.4))).normalized()
			var c := taille * _h(0.07, 0.115)
			var tour := _h(0, TAU)
			for s in [-1.0, 1.0]:
				Pierres._prisme(_st(m), p + axe * c * 0.4, axe * s, c, c * 1.15, 1.0, tour * s, 4)
		"goutte":
			_motte(m, p, Vector3.ONE * taille * _h(0.05, 0.1), 0.18, 12, 8)
		"cube":
			var t := taille * _h(0.045, 0.11)
			_boite(m, Vector3(t, t * _h(0.7, 1.2), t * _h(0.7, 1.1)), Transform3D(Basis.from_euler(Vector3(_h(0, 3), _h(0, 3), _h(0, 3))), p))
		_:
			var t := taille * _h(0.025, 0.065)
			_motte(m, p, Vector3(t * _h(0.8, 1.6), t * _h(0.6, 1.0), t * _h(0.8, 1.5)), 0.32, 9, 6)


func _acier() -> void:
	_lingots("acier")


func _bronze() -> void:
	_lingots("bronze")


## Trois lingots coulés, empilés de travers.
func _lingots(id: String) -> void:
	var c: Color = Minerais.LINGOTS[id]["teinte"]
	var m := _glane("lingot_" + id, c, c * 0.45, {"taches": 0.5, "rugueux": 0.36, "metal": 0.95, "relief": 0.25, "bascule": 0.7})
	for i in 3:
		var t := Transform3D(Basis(Vector3.UP, [0.1, 0.16, 1.25][i] + _h(-0.08, 0.08)), Vector3([-0.065, 0.065, 0.0][i], [0.0, 0.0, 0.056][i], 0))
		var bas := []
		var haut := []
		for k in 4:
			var sx: float = [-1.0, 1.0, 1.0, -1.0][k]
			var sz: float = [-1.0, -1.0, 1.0, 1.0][k]
			bas.append(t * Vector3(sx * 0.052, 0.0, sz * 0.135))
			haut.append(t * Vector3(sx * 0.038, 0.055, sz * 0.118))
		_quad(m, haut, t.basis * Vector3.UP)
		for k in 4:
			var j := (k + 1) % 4
			_quad(m, [bas[k], bas[j], haut[j], haut[k]], (bas[k] + bas[j]) * 0.5 - t.origin)


## Bois flotté : deux branches blanchies par le sel, lisses, et un bout de corde.
func _bois_flotte() -> void:
	var gris := _glane("bois_flotte", Color(0.4, 0.35, 0.29), Color(0.56, 0.52, 0.45), {"taches": 0.45, "rugueux": 0.95, "stries": 0.5, "relief": 1.2})
	for i in 3:
		var a := i * 0.7 + _h(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var l := _h(0.28, 0.4)
		var r := _h(0.022, 0.036)
		var points := []
		for k in 7:
			var u := k / 6.0 * 2.0 - 1.0
			points.append(d * l * u + Vector3(-d.z, 0, d.x) * 0.05 * sin(u * 3.0 + i) + Vector3.UP * (0.03 + i * 0.035 + 0.02 * u * u))
		_tige(gris, points, r, r * 0.55, 9)
		_tige(gris, [points[3], points[3] + d.rotated(Vector3.UP, 0.8) * 0.09 + Vector3.UP * 0.03, points[3] + d.rotated(Vector3.UP, 0.6) * 0.17 + Vector3.UP * 0.05], r * 0.5, r * 0.2, 6)


## Caisse de vivres à demi prise dans le givre : lattes clouées, corde, neige sur le couvercle.
func _vivres() -> void:
	var bois := _glane("caisse_bois", Color(0.2, 0.13, 0.075), Color(0.42, 0.31, 0.2), {"taches": 0.4, "relief": 0.7, "rugueux": 0.88, "stries": 0.8})
	var corde := _unie(Color(0.5, 0.39, 0.23), 0.95, 0.0)
	var blanc := _glane("caisse_neige", Color(0.62, 0.7, 0.8), Color(0.84, 0.89, 0.95), {"taches": 0.3, "relief": 0.4, "rugueux": 0.75})
	var t := Transform3D(Basis.from_euler(Vector3(_h(-0.14, 0.14), _h(0, TAU), _h(-0.18, 0.18))), Vector3(0, 0.12, 0))
	var l := Vector3(0.56, 0.36, 0.38)
	for i in 3:
		var y := -l.y / 2.0 + (i + 0.5) * l.y / 3.0
		for s in [-1.0, 1.0]:
			_boite(bois, Vector3(l.x, l.y / 3.0 - 0.008, 0.02), t * Transform3D(Basis(Vector3.BACK, _h(-0.008, 0.008)), Vector3(0, y, s * l.z / 2.0)))
			_boite(bois, Vector3(0.02, l.y / 3.0 - 0.008, l.z), t * Transform3D(Basis.IDENTITY, Vector3(s * l.x / 2.0, y, 0)))
		_boite(bois, Vector3(l.x + 0.03, 0.02, l.z / 3.0 - 0.008), t * Transform3D(Basis.IDENTITY, Vector3(0, l.y / 2.0, (i - 1) * l.z / 3.0)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_boite(bois, Vector3(0.05, l.y + 0.01, 0.024), t * Transform3D(Basis.IDENTITY, Vector3(sx * (l.x / 2.0 - 0.03), 0, sz * (l.z / 2.0 + 0.014))))
	for x in [-0.12, 0.12]:
		for i in 4:
			var c := [Vector3(x, 0.196, -0.21), Vector3(x, 0.196, 0.21), Vector3(x, -0.18, 0.21), Vector3(x, -0.18, -0.21)]
			_tube(corde, t * c[i], t * c[(i + 1) % 4], 0.011, 0.011, 6)
	_motte(blanc, t * Vector3(_h(-0.06, 0.06), 0.195, 0.02), Vector3(0.25, 0.055, 0.17), 0.25, 18, 9)
	_motte(blanc, Vector3(_h(-0.1, 0.1), -0.02, _h(-0.1, 0.1)), Vector3(0.44, 0.1, 0.36), 0.3, 20, 9)


## Un médaillon de marin, à demi pris dans le sable contre un galet, sa chaîne étalée devant lui.
func _fiole_sable() -> void:
	var verre := StandardMaterial3D.new()
	verre.albedo_color = Color(0.7, 0.85, 0.78, 0.28)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	verre.roughness = 0.05
	verre.metallic_specular = 0.8
	var grains := _unie(Color(1.0, 0.68, 0.3), 0.8, 0.0, 0.35)
	var bronze := _unie(Color(0.4, 0.26, 0.1), 0.35, 0.85)
	var sable := _glane("fiole_dune", Color(0.55, 0.34, 0.17), Color(0.8, 0.55, 0.3), {"relief": 0.4, "rugueux": 0.95})
	_motte(sable, Vector3(0, -0.02, 0), Vector3(0.24, 0.06, 0.2), 0.3, 16, 8)
	# Un petit sablier de poche, fiché de travers dans le sable.
	var t := _tourne(Vector3(0, 0.05, 0), _h(-24, 24), 0, _h(-20, 20))
	_vase(verre, [Vector2(0.0, 0.03), Vector2(0.06, 0.035), Vector2(0.075, 0.075), Vector2(0.05, 0.125), Vector2(0.012, 0.155), Vector2(0.05, 0.185), Vector2(0.075, 0.235), Vector2(0.06, 0.275), Vector2(0.0, 0.28)], t, 28)
	# Le sable est en haut, collé au bouchon.
	_vase(grains, [Vector2(0.0, 0.2), Vector2(0.03, 0.225), Vector2(0.066, 0.243), Vector2(0.054, 0.27), Vector2(0.0, 0.273)], t, 24)
	for y: float in [0.015, 0.28]:
		_vase(bronze, [Vector2(0.0, y), Vector2(0.085, y), Vector2(0.092, y + 0.008), Vector2(0.085, y + 0.018), Vector2(0.0, y + 0.018)], t, 28)
	for k in 3:
		var a := TAU * k / 3.0
		_tige(bronze, [t * Vector3(cos(a) * 0.08, 0.02, sin(a) * 0.08), t * Vector3(cos(a) * 0.08, 0.29, sin(a) * 0.08)], 0.006, 0.006)


func _eclat_lentille() -> void:
	var verre := StandardMaterial3D.new()
	verre.albedo_color = Color(0.62, 0.86, 0.84, 0.62)
	verre.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	verre.roughness = 0.04
	verre.metallic_specular = 0.9
	verre.emission_enabled = true
	verre.emission = Color(0.12, 0.3, 0.3)
	verre.emission_energy_multiplier = 0.35
	var laiton := _unie(Color(0.42, 0.29, 0.1), 0.4, 0.85)
	var galet := _glane("medaillon_galet", Color(0.16, 0.16, 0.15), Color(0.3, 0.29, 0.26), {"relief": 0.8, "rugueux": 0.6})
	_motte(galet, Vector3(0.05, 0.02, -0.12), Vector3(0.24, 0.12, 0.14), 0.2, 16, 9)
	# Un quartier de lentille à gradins, planté contre un galet : chaque anneau de verre est un prisme courbe.
	var t := _tourne(Vector3(0, -0.02, 0.0), -16, _h(-20, 20), _h(-14, 14))
	var ouvre := _h(1.5, 1.9)
	for k in 4:
		var r := 0.1 + 0.075 * k
		var bombe := 0.075 - 0.008 * k
		_nappe(verre, func(u: float, v: float) -> Vector3:
			var a := 0.75 + (u - 0.5) * (ouvre - 0.12 * absf(sin(k * 2.3))) + PI / 2.0 - 0.75
			var tour := TAU * v
			var p := Vector2(cos(tour) * 0.034, sin(tour) * bombe * (1.0 if sin(tour) > 0.0 else 0.35))
			return t * Vector3(cos(a) * (r + p.x), sin(a) * (r + p.x), p.y), 22, 10)
	var arc: Array[Vector3] = []
	for k in 15:
		var a := PI / 2.0 + (k / 14.0 - 0.5) * ouvre * 0.94
		arc.append(t * Vector3(cos(a) * 0.372, sin(a) * 0.372, 0.0))
	_tige(laiton, arc, 0.014, 0.014)


func _medaillon() -> void:
	var laiton := _glane("medaillon", Color(0.2, 0.2, 0.1), Color(0.72, 0.52, 0.22), {"relief": 0.5, "taches": 0.35, "rugueux": 0.32, "metal": 0.75, "bascule": 0.4})
	var creux := _glane("medaillon_creux", Color(0.07, 0.08, 0.045), Color(0.14, 0.13, 0.07), {"rugueux": 0.8, "metal": 0.3})
	var galet := _glane("medaillon_galet", Color(0.16, 0.16, 0.15), Color(0.3, 0.29, 0.26), {"relief": 0.8, "rugueux": 0.6})
	_motte(galet, Vector3(0, 0.05, -0.1), Vector3(0.19, 0.12, 0.12), 0.18, 16, 9)
	# Le disque, face vers +Z, légèrement renversé : bord perlé, ancre gravée.
	var t := _tourne(Vector3(0, 0.115, 0.045), 68, 0, _h(-14, 14))
	_vase(laiton, [Vector2(0.0, -0.012), Vector2(0.1, -0.012), Vector2(0.118, -0.004), Vector2(0.118, 0.01), Vector2(0.105, 0.016), Vector2(0.097, 0.007), Vector2(0.0, 0.009)], t, 40)
	for k in 26:
		var a := TAU * k / 26.0
		_motte(laiton, t * Vector3(cos(a) * 0.107, 0.014, sin(a) * 0.107), Vector3.ONE * 0.0075, 0.0, 7, 5)
	_tige(creux, [t * Vector3(0, 0.01, -0.05), t * Vector3(0, 0.01, 0.05)], 0.006, 0.006)
	_tige(creux, [t * Vector3(-0.026, 0.01, -0.03), t * Vector3(0.026, 0.01, -0.03)], 0.005, 0.005)
	_tige(creux, [t * Vector3(-0.045, 0.01, 0.018), t * Vector3(-0.032, 0.01, 0.042), t * Vector3(0, 0.01, 0.054), t * Vector3(0.032, 0.01, 0.042), t * Vector3(0.045, 0.01, 0.018)], 0.005, 0.005)
	# La chaîne : maillons alternés, de l'anneau jusqu'au sable.
	var depart: Vector3 = t * Vector3(0, 0.0, -0.13)
	_motte(laiton, depart, Vector3(0.016, 0.016, 0.012), 0.0, 9, 6)
	for k in 30:
		var u := k / 29.0
		var p := Vector3(0.03 + 0.2 * sin(u * 2.6), lerpf(depart.y, 0.0, smoothstep(0.0, 0.3, u)) + 0.007, lerpf(depart.z, 0.24, u) + 0.05 * sin(u * 7.0))
		p.x = lerpf(depart.x, p.x, smoothstep(0.0, 0.2, u))
		_motte(laiton, p, Vector3(0.011, 0.005, 0.008) if k % 2 else Vector3(0.007, 0.007, 0.011), 0.0, 7, 5)


## Bernacle géante : un volcan de plaques cannelées, un bec entrouvert, quelques petites au pied.
func _bernacle() -> void:
	var test := _glane("bernacle", Color(0.42, 0.38, 0.33), Color(0.82, 0.77, 0.68), {"relief": 0.7, "taches": 0.4, "rugueux": 0.8})
	var bec := _glane("bernacle_bec", Color(0.16, 0.12, 0.13), Color(0.5, 0.36, 0.34), {"rugueux": 0.35, "nacre": 0.25})
	var noir := _glane("bernacle_fond", Color(0.02, 0.015, 0.02), Color(0.03, 0.02, 0.02), {"rugueux": 0.6})
	for b: Array in [[Vector3.ZERO, 0.42, 0.62], [Vector3(0.5, -0.02, 0.12), 0.2, 0.26], [Vector3(-0.38, -0.02, 0.32), 0.17, 0.2], [Vector3(-0.2, -0.02, -0.46), 0.23, 0.3], [Vector3(0.36, -0.02, -0.36), 0.13, 0.15]]:
		var o: Vector3 = b[0]
		var r: float = b[1]
		var h: float = b[2]
		var k := _g.randf() * 9.0
		var paroi := func(u: float, v: float, dedans: float) -> Vector3:
			var a := TAU * (0.0 if u > 0.999 else u)
			var plaque := absf(sin(a * 3.0 + k))
			var cote := 1.0 + 0.05 * sin(a * 24.0) * (1.0 - v * 0.6) - 0.09 * pow(1.0 - plaque, 5.0)
			var l := r * lerpf(1.12, 0.46, pow(v, 0.72)) * cote * dedans
			return o + Vector3(cos(a) * l, h * v * (1.0 + 0.09 * plaque * v) - 0.05, sin(a) * l)
		_nappe(test, func(u: float, v: float) -> Vector3: return paroi.call(u, v, 1.0), 54, 10)
		_nappe(test, func(u: float, v: float) -> Vector3: return (paroi.call(u, 1.0, 1.0) as Vector3).lerp(paroi.call(u, 0.62, 0.72), v), 54, 3)
		_nappe(noir, func(u: float, v: float) -> Vector3: return (paroi.call(u, 0.64, 0.75) as Vector3).lerp(o + Vector3.UP * h * 0.5, v), 24, 2)
		for s: float in [-1.0, 1.0]:
			_nappe(bec, func(u: float, v: float) -> Vector3:
				var x := (u * 2.0 - 1.0)
				return o + Vector3(x * r * 0.4 * (1.0 - v * v * 0.75), h * (0.55 + 0.52 * v), s * r * (0.3 * (1.0 - x * x) * (1.0 - v) + 0.035)), 10, 6)


## Marteau de maître forgeron (mission de Valcendre).
## Une manivelle de vanne : volant de fonte à cinq rayons, poignée de bois, moyeu carré.
func _manivelle() -> void:
	var fonte := _glane("fonte_vanne", Color(0.09, 0.14, 0.14), Color(0.3, 0.13, 0.06), {"taches": 0.45, "rugueux": 0.5, "metal": 0.6, "relief": 0.6})
	var bois := _glane("manche", Color(0.16, 0.08, 0.04), Color(0.3, 0.17, 0.09), {"taches": 0.3, "rugueux": 0.6, "stries": 0.5, "relief": 0.4})
	var t := _tourne(Vector3(0, 0.11, 0), 26, 0, _h(-20, 20))
	var jante := []
	for i in 29:
		var a := TAU * i / 28.0
		jante.append(t * Vector3(cos(a) * 0.2, 0, sin(a) * 0.2))
	_tige(fonte, jante, 0.018, 0.018)
	for k in 5:
		var a := TAU * k / 5.0
		_tige(fonte, [t * Vector3.ZERO, t * Vector3(cos(a + 0.2) * 0.1, 0.012, sin(a + 0.2) * 0.1), t * Vector3(cos(a) * 0.2, 0, sin(a) * 0.2)], 0.015, 0.012)
	_tour(fonte, [Vector2(0.0, -0.05), Vector2(0.034, -0.05), Vector2(0.045, -0.02), Vector2(0.045, 0.02), Vector2(0.03, 0.035), Vector2(0.0, 0.035)], t, 12)
	_tour(bois, [Vector2(0.0, 0.0), Vector2(0.02, 0.01), Vector2(0.027, 0.06), Vector2(0.02, 0.12), Vector2(0.0, 0.13)], t * Transform3D(Basis(), Vector3(0.2, 0.0, 0)), 10)


## Une grappe de braise : raisins presque noirs au cœur rouge, rafle et deux feuilles de cendre.
func _grappe() -> void:
	var grain := _glane("raisin_braise", Color(0.13, 0.015, 0.03), Color(0.55, 0.06, 0.02), {"taches": 0.5, "rugueux": 0.18, "relief": 0.1, "nacre": 0.2})
	var rafle := _glane("rafle", Color(0.16, 0.13, 0.05), Color(0.27, 0.2, 0.09), {"rugueux": 0.8, "stries": 0.5})
	var feuille := _glane("feuille_vigne", Color(0.32, 0.12, 0.04), Color(0.5, 0.25, 0.07), {"taches": 0.5, "rugueux": 0.75})
	for k in 46:
		var u := k / 46.0
		var r := 0.085 * (1.0 - u) * (0.55 + 0.45 * sin(u * 9.0 + 1.2)) + 0.02
		var a := k * 2.399
		_motte(grain, Vector3(cos(a) * r, 0.045 + 0.05 * absf(sin(a * 0.7)) * (1.0 - u), -0.11 + 0.27 * u + sin(a) * r * 0.25), Vector3.ONE * _h(0.021, 0.027), 0.03, 10, 7)
	_tige(rafle, [Vector3(0, 0.07, -0.1), Vector3(0.01, 0.09, -0.17), Vector3(-0.03, 0.08, -0.25)], 0.007, 0.01)
	for s in [-1.0, 1.0]:
		_motte(feuille, Vector3(s * 0.075, 0.075, -0.16), Vector3(0.075, 0.006, 0.06), 0.3, 12, 6)


func _marteau() -> void:
	var bois := _glane("manche", Color(0.16, 0.08, 0.04), Color(0.3, 0.17, 0.09), {"taches": 0.3, "rugueux": 0.6, "stries": 0.5, "relief": 0.4})
	var acier := _glane("fer_minerai", Color(0.3, 0.29, 0.29), Color(0.4, 0.37, 0.35), {"taches": 0.35, "rugueux": 0.34, "metal": 0.95, "relief": 0.5})
	var cuivre := _glane("cuivre_marteau", Color(0.5, 0.22, 0.1), Color(0.7, 0.36, 0.18), {"taches": 0.3, "rugueux": 0.3, "metal": 0.95, "relief": 0.2})
	var penche := Transform3D(Basis(Vector3.BACK, 0.5 + 0.12 * _h(0, 3)), Vector3(0.12, 0.05, 0))
	_tour(bois, [Vector2(0.0, 0.0), Vector2(0.026, 0.01), Vector2(0.03, 0.06), Vector2(0.021, 0.16), Vector2(0.02, 0.5), Vector2(0.0, 0.52)], penche, 10)
	_tour(cuivre, [Vector2(0.03, 0.02), Vector2(0.033, 0.03), Vector2(0.033, 0.055), Vector2(0.03, 0.06)], penche, 10)
	_boite(acier, Vector3(0.11, 0.11, 0.12), penche * Transform3D(Basis(), Vector3(0.0, 0.47, 0)))
	_boite(acier, Vector3(0.13, 0.13, 0.05), penche * Transform3D(Basis(), Vector3(0.0, 0.47, 0.085)))
	_boite(acier, Vector3(0.04, 0.11, 0.1), penche * Transform3D(Basis(), Vector3(0.0, 0.47, -0.1)))
	_boite(cuivre, Vector3(0.118, 0.018, 0.124), penche * Transform3D(Basis(), Vector3(0.0, 0.47, 0)))
