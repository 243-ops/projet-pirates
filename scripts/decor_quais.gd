extends "res://scripts/camp_code.gd"
## Outillage des ports dessiné en code, commun à l'Île du Départ et à l'Escale : bornes, ancre, grue, filets qui sèchent, chantier
## naval. La grue, le séchoir et le chantier sont dessinés à leur place du port de Départ ; `_dessiner(…, ou)` les pose ailleurs.

const Navire := preload("res://scripts/navire.gd")
const HAUT := 1.02
const GRUE := Vector3(-8.6, HAUT, 58.4)
const CALE := Vector3(18.2, 1.0, 49.6)
const CALE_TOUR := 74.0


## Borne d'amarrage en fonte ; `corde` = tours de cordage et glène à côté.
func _borne(p: Vector3, corde: bool) -> void:
	var fonte := Atelier._unie(Color(0.09, 0.085, 0.085), 0.55, 0.6)
	_a._tour(fonte, [Vector2(0.24, 0), Vector2(0.24, 0.05), Vector2(0.15, 0.1), Vector2(0.125, 0.38), Vector2(0.2, 0.46), Vector2(0.205, 0.54), Vector2(0.13, 0.6), Vector2(0, 0.61)], _a._ici(p), 14)
	if corde:
		_enrouler(p + Vector3.UP * 0.18, 0.135, 4)
		_a._lover(p + Vector3(0.75, 0.0, -0.45), 0.34)
		_a._tube(Atelier._unie(Color(0.55, 0.42, 0.25), 0.95, 0.0), p + Vector3(0.14, 0.2, 0), p + Vector3(0.5, 0.03, -0.25), 0.024, 0.024, 5)


## Grande ancre dressée, posée en `o`.
func _ancre(o: Vector3) -> void:
	var fonte := Atelier._unie(Color(0.09, 0.085, 0.085), 0.55, 0.6)
	var fut := o + Vector3(0.3, 1.45, -0.5)
	_a._tube(fonte, o + Vector3(0, 0.08, 0), fut, 0.06, 0.045, 8)
	_a._poutre(_bois(0.6), fut + Vector3(-0.62, -0.12, -0.32), fut + Vector3(0.62, -0.12, 0.32), 0.12, 0.13)
	_anneau(fonte, fut + Vector3(0.02, 0.24, -0.04), 0.11, 0.02)
	for cote in [-1.0, 1.0]:
		var avant := o + Vector3(0, 0.08, 0)
		for k in range(1, 7):
			var a := k / 6.0 * 1.15
			var ici := o + Vector3(sin(a) * 0.72 * cote, 0.08 + (1.0 - cos(a)) * 0.72, sin(a) * -0.1)
			_a._tube(fonte, avant, ici, 0.06 - 0.005 * k, 0.055 - 0.005 * k, 7)
			avant = ici
		_a._boite(fonte, Vector3(0.05, 0.26, 0.24), Transform3D(Basis.from_euler(Vector3(0, 0, -0.5 * cote)), avant + Vector3(-0.04 * cote, -0.05, 0)))


func _grue() -> void:
	var clair := _bois(0.95)
	var fonce := _bois(0.68)
	var fer := Atelier._unie(Color(0.13, 0.11, 0.1), 0.6, 0.6)
	var g := GRUE
	_dalle(_pierre("roche", Color(1.3, 1.22, 1.1), 0.55, 0.0, 0.85), Vector3(1.5, 0.3, 1.5), Transform3D(Basis.IDENTITY, g + Vector3(0, 0.13, 0)))
	_a._poutre(clair, g + Vector3(0, 0.25, 0), g + Vector3(0, 5.0, 0), 0.34, 0.34)
	for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		_a._poutre(fonce, g + d * 0.68 + Vector3.UP * 0.3, g + d * 0.12 + Vector3.UP * 1.5, 0.15, 0.17)
	# Flèche au-dessus de l'eau, jambe de force et tirant.
	var tete := g + Vector3(0.5, 5.7, 4.2)
	_a._poutre(clair, g + Vector3(-0.12, 4.45, -1.0), tete, 0.22, 0.28)
	_a._poutre(fonce, g + Vector3(0.05, 2.4, 0.15), g + Vector3(0.26, 5.05, 2.1), 0.17, 0.19)
	_a._cordage(g + Vector3(0, 5.0, 0), tete, 0.03)
	for y in [0.62, 2.3, 4.2, 4.85]:
		_a._boite(fer, Vector3(0.38, 0.09, 0.38), Transform3D(Basis.IDENTITY, g + Vector3(0, y, 0)))
	# Treuil à manivelles.
	var axe := g + Vector3(0, 1.15, -0.55)
	_a._tube(fonce, axe + Vector3(-0.5, 0, 0), axe + Vector3(0.5, 0, 0), 0.13, 0.13, 12)
	for cote in [-1.0, 1.0]:
		_a._poutre(clair, axe + Vector3(cote * 0.42, -0.85, 0.05), axe + Vector3(cote * 0.42, 0.25, 0.05), 0.1, 0.2)
		_a._tube(fer, axe + Vector3(cote * 0.5, 0, 0), axe + Vector3(cote * 0.72, 0, 0), 0.025, 0.025, 6)
		_a._tube(fer, axe + Vector3(cote * 0.72, 0, 0), axe + Vector3(cote * 0.72, 0.3 * cote, 0.1), 0.022, 0.022, 6)
		_a._tube(clair, axe + Vector3(cote * 0.72, 0.3 * cote, 0.1), axe + Vector3(cote * 0.98, 0.3 * cote, 0.1), 0.03, 0.03, 6)
	for k in 8:
		_enrouler_x(axe + Vector3(-0.2 + 0.05 * k, 0, 0), 0.135)
	# Poulies, câble et charge dans son filet.
	var poulie := tete + Vector3(0, -0.2, -0.1)
	_a._tube(fonce, poulie + Vector3(-0.07, 0, 0), poulie + Vector3(0.07, 0, 0), 0.16, 0.16, 12)
	_a._cordage(axe + Vector3(0, 0.13, 0), g + Vector3(-0.1, 4.35, -0.6), 0.022)
	_a._cordage(g + Vector3(-0.1, 4.35, -0.6), poulie + Vector3(0, 0.16, 0), 0.022)
	var croc := Vector3(poulie.x, 3.55, poulie.z + 0.15)
	_a._cordage(poulie + Vector3(0, 0, 0.15), croc, 0.022)
	_a._tube(fonce, croc + Vector3(-0.06, 0, 0), croc + Vector3(0.06, 0, 0), 0.12, 0.12, 10)
	_anneau(fer, croc + Vector3(0, -0.1, 0), 0.09, 0.02)
	var charge := croc + Vector3(0, -1.55, 0)
	_poser("wooden_crate_02", 0, charge + Vector3(0, 0.03, 0), 35.0, 1.15)
	_poser("wooden_crate_01", 0, charge + Vector3(0.02, 0.56, 0), 10.0, 1.1)
	for k in 4:
		var a := deg_to_rad(35.0) + TAU * k / 4.0 + PI / 4.0
		var coin := charge + Vector3(cos(a) * 0.5, 0.0, sin(a) * 0.5)
		_a._cordage(croc + Vector3(0, -0.24, 0), coin + Vector3(0, 0.56, 0), 0.016)
		_a._cordage(coin + Vector3(0, 0.56, 0), charge, 0.016)


## Mailles d'un filet de pêche, dessinées une fois (losanges, transparent entre les fils).
static func _mailles() -> StandardMaterial3D:
	var cote := 64
	var image := Image.create(cote, cote, false, Image.FORMAT_RGBA8)
	for y in cote:
		for x in cote:
			var u := float(posmod(x + y, cote)) / cote
			var v := float(posmod(x - y, cote)) / cote
			var d := minf(absf(u - 0.5), absf(v - 0.5)) * cote
			image.set_pixel(x, y, Color(1, 1, 1, clampf(6.5 - d, 0.0, 1.0)))
	image.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(image)
	m.albedo_color = Color(0.33, 0.27, 0.18)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	return m


## Filets et poissons mis à sécher derrière Anselme.
func _sechoir() -> void:
	var clair := _bois(0.9)
	var fil := _mailles()
	var liege := Atelier._unie(Color(0.62, 0.4, 0.22), 0.95, 0.0)
	var x0 := -12.0
	var x1 := -8.4
	var z := 52.3
	for x in [x0, (x0 + x1) / 2.0, x1]:
		_a._tube(clair, Vector3(x - 0.05, 0.9, z - 0.35), Vector3(x + 0.03, 3.05, z + 0.06), 0.055, 0.045, 7)
		_a._tube(clair, Vector3(x + 0.05, 0.9, z + 0.35), Vector3(x - 0.03, 3.05, z - 0.06), 0.055, 0.045, 7)
		_enrouler(Vector3(x, 2.78, z), 0.05, 3)
	_a._tube(clair, Vector3(x0 - 0.3, 2.86, z), Vector3(x1 + 0.3, 2.9, z), 0.05, 0.045, 7)
	# Le filet passe par-dessus la perche et fait des plis.
	var nx := 26
	var ny := 14
	var forme := func(i: int, j: int) -> Vector3:
		var u := float(i) / nx
		var v := float(j) / ny * 2.0 - 1.0
		var tombe := absf(v) * (1.75 if v > 0.0 else 1.1) * (1.0 + 0.12 * sin(u * 9.0))
		var pli := (sin(u * 31.0 + v) * 0.09 + sin(u * 13.0) * 0.07) * absf(v)
		return Vector3(lerpf(x0 + 0.1, x1 - 0.5, u), 2.93 - tombe, z + signf(v) * (0.06 + absf(v) * 0.17) + pli)
	for i in nx:
		for j in ny:
			var p := [forme.call(i, j), forme.call(i + 1, j), forme.call(i + 1, j + 1), forme.call(i, j + 1)]
			var uv := []
			for c in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				uv.append(Vector2(c.x / nx * 24.0, c.y / ny * 19.0))
			_a._quad(fil, p, Vector3(0, 0.2, 1), uv, [], true)
	for i in range(0, nx + 1, 2):
		var p: Vector3 = forme.call(i, ny)
		_a._tour(liege, [Vector2(0, -0.05), Vector2(0.045, -0.04), Vector2(0.05, 0.0), Vector2(0.045, 0.04), Vector2(0, 0.05)], Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2.0)), p), 8)
	# Filet en tas et flotteurs.
	var tas := Vector3(-7.4, HAUT, 51.6)
	for i in 14:
		for j in 6:
			var q := []
			var uv := []
			for c in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var a: float = TAU * c.x / 14.0
				var r: float = 0.62 * (1.0 - c.y / 6.0) * (1.0 + 0.16 * sin(a * 3.0))
				q.append(tas + Vector3(cos(a) * r, 0.02 + 0.3 * sin(c.y / 6.0 * PI / 2.0) * (1.0 + 0.2 * sin(a * 4.0 + c.y)), sin(a) * r))
				uv.append(Vector2(c.x * 2.0, c.y * 1.4))
			_a._quad(fil, q, q[0] - tas + Vector3.UP * 0.3, uv, [], true)
	for k in 5:
		var a := 1.3 * k
		_a._tour(liege, [Vector2(0, -0.07), Vector2(0.06, -0.05), Vector2(0.075, 0.0), Vector2(0.06, 0.05), Vector2(0, 0.07)], Transform3D(Basis.from_euler(Vector3(a, a, 0)), tas + Vector3(cos(a) * 0.5, 0.12, sin(a) * 0.5)), 8)
	# Poissons pendus à une corde.
	_a._cordage(Vector3(x1, 2.35, z), Vector3(-5.9, 2.3, 51.5), 0.012, 0.12)
	_a._tube(clair, Vector3(-5.9, 0.9, 51.5), Vector3(-5.9, 2.5, 51.5), 0.05, 0.045, 7)
	var ecaille := Atelier._unie(Color(0.34, 0.36, 0.36), 0.4, 0.1)
	for k in 8:
		var u := (k + 0.8) / 8.6
		var p := Vector3(x1, 2.35, z).lerp(Vector3(-5.9, 2.3, 51.5), u) + Vector3.DOWN * 0.12 * sin(PI * u)
		var t := Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.6, 0.6), _hasard.randf_range(-0.1, 0.1))).scaled_local(Vector3(0.35, 1, 1) * _hasard.randf_range(0.8, 1.15)), p)
		_a._tour(ecaille, [Vector2(0, -0.36), Vector2(0.045, -0.3), Vector2(0.065, -0.21), Vector2(0.05, -0.1), Vector2(0.018, -0.04), Vector2(0.07, 0.0), Vector2(0, 0.0)], t, 8)


## Barque sur cale, planches et tréteaux de Maître Calfat.
func _chantier() -> void:
	var clair := _bois(1.15)
	var fonce := _bois(0.7)
	var repere := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(CALE_TOUR), 0)), CALE)
	var coque := Navire.construire("barque")
	coque.transform = _ou * repere * Transform3D(Basis.from_euler(Vector3(0, 0, 0.05)), Vector3(0, 0.78, 0))
	add_child(coque)
	for z in [-1.6, 0.0, 1.6]:
		_a._poutre(fonce, repere * Vector3(-1.1, 0.12, z), repere * Vector3(1.1, 0.12, z), 0.24, 0.26)
		_a._poutre(fonce, repere * Vector3(-0.25, 0.32, z), repere * Vector3(0.25, 0.32, z), 0.2, 0.2)
		for cote in [-1.0, 1.0]:
			_a._poutre(clair, repere * Vector3(cote * 1.35, 0.0, z + 0.2), repere * Vector3(cote * 0.86, 1.02, z), 0.09, 0.09)
	# Planches neuves en pile sur deux tréteaux.
	var pile := Transform3D(Basis.from_euler(Vector3(0, 0.35, 0)), Vector3(17.0, 1.0, 46.6))
	for x in [-1.0, 1.0]:
		_a._poutre(fonce, pile * Vector3(x, 0.62, -0.4), pile * Vector3(x, 0.62, 0.4), 0.1, 0.1)
		for cz in [-1.0, 1.0]:
			_a._poutre(fonce, pile * Vector3(x - 0.2, 0.0, cz * 0.42), pile * Vector3(x, 0.6, cz * 0.3), 0.07, 0.07)
			_a._poutre(fonce, pile * Vector3(x + 0.2, 0.0, cz * 0.42), pile * Vector3(x, 0.6, cz * 0.3), 0.07, 0.07)
	for e in 3:
		for k in 3 - e:
			var c := Vector3(_hasard.randf_range(-0.12, 0.12), 0.69 + 0.055 * e, -0.26 + 0.26 * k + 0.1 * e)
			_a._boite(clair, Vector3(_hasard.randf_range(2.9, 3.5), 0.05, 0.22), pile * Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.03, 0.03), 0)), c))
	# Copeaux et chutes au sol.
	for k in 26:
		var p := Vector3(16.2 + _hasard.randf_range(-1.6, 1.6), 1.012, 47.0 + _hasard.randf_range(-1.0, 1.0))
		_a._boite(clair, Vector3(_hasard.randf_range(0.04, 0.2), 0.012, 0.04), Transform3D(Basis.from_euler(Vector3(0, _hasard.randf() * TAU, 0)), p))
