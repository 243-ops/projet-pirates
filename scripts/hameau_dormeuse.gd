extends "res://scripts/camp_code.gd"
## Le village des Berceurs, sur la plus haute écaille de la Vieille Dormeuse : huttes de bois flotté sous des toits d'écailles qui luisent le
## soir, grande conque, guirlandes de nacre et brosses à carapace. Aucun feu : on ne brûle pas le dos de quelqu'un.
## Repère de la tortue (carapace.gd) : +X vers sa tête. Posé par ile_thematique.gd.

const Ecailles := preload("res://scripts/ecailles.gd")
## Huttes : x, z, rayon. La porte regarde la conque.
const HUTTES := [[6.3, 1.7, 1.95], [-6.2, -1.6, 1.8], [2.9, 6.4, 1.7], [-3.4, -6.6, 1.75]]
const MUR := 1.75
## Mâts des guirlandes, et les fils tendus entre eux.
const MATS := [Vector3(7.6, 2.9, -2.6), Vector3(-1.4, 2.9, 7.6), Vector3(-7.6, 2.9, 2.4), Vector3(1.0, 2.9, -7.9)]
const FILS := [[0, 1], [1, 2], [2, 3], [3, 0]]
const AFFAIRES := [
	["wicker_basket_01", 0, 4.4, 3.4, 0.0, 15.0, 1.0], ["wicker_basket_02", 0, -4.6, 0.8, 0.0, 70.0, 1.0], ["jug_01", 0, 4.6, -0.3, 0.0, 70.0, 1.2], ["ceramic_pot", 0, -1.6, -5.2, 0.0, 0.0, 0.8],
	["brass_pot_01", 0, 1.2, 4.9, 0.0, 30.0, 0.9], ["wooden_crate_02", 0, -5.4, -4.4, 0.0, -20.0, 0.85], ["wooden_bowl_01", 0, 0.9, -1.3, 0.02, 0.0, 1.2], ["tree_stump_01", 0, -1.9, 1.5, -0.12, 90.0, 0.44],
	["tree_stump_01", 0, 2.0, 1.4, -0.12, 0.0, 0.48],
]

var _lampes: Array[OmniLight3D] = []
var _braise: StandardMaterial3D


func _ready() -> void:
	_hasard.seed = 1101
	_garnir(AFFAIRES, 0.0)
	for h: Array in HUTTES:
		var tr := _seuil(h)
		var r: float = h[2]
		for i in 10:
			var a := TAU * i / 10.0
			if i != 0:
				_bloc(tr * Vector3(sin(a) * r, MUR * 0.5, cos(a) * r), Vector3(r * 0.66, MUR, 0.2), "Bois", rad_to_deg(tr.basis.get_euler().y + a))
	_bloc(Vector3(0, 0.6, 0), Vector3(1.9, 1.2, 1.1), "Bois")
	for m: Vector3 in MATS:
		_bloc(Vector3(m.x, 1.4, m.z), Vector3(0.18, 2.8, 0.18), "Bois")
	for c in get_children():
		if c is StaticBody3D:
			c.add_to_group("modele_solide")
	for i in 2:
		await get_tree().process_frame
	_braise = Atelier._unie(Color(1.0, 0.66, 0.3), 1.0, 0.0, 0.6).duplicate()
	for h: Array in HUTTES:
		_dessiner(_hutte.bind(h), 260.0, _seuil(h))
	_dessiner(_grande_conque, 160.0)
	_dessiner(_guirlandes, 90.0)
	_dessiner(_brosses, 80.0, Transform3D(Basis(Vector3.UP, deg_to_rad(35.0)), Vector3(-4.9, 0, 3.9)))
	var conque: Node3D = load("res://scripts/conque_dormeuse.gd").new()
	conque.name = "Conque"
	add_child(conque)
	for h: Array in HUTTES:
		var lampe := OmniLight3D.new()
		lampe.position = _seuil(h) * Vector3(0, 1.9, h[2] + 0.5)
		lampe.light_color = Color(1.0, 0.66, 0.34)
		lampe.omni_range = 6.5
		lampe.distance_fade_enabled = true
		lampe.distance_fade_begin = 60.0
		add_child(lampe)
		_lampes.append(lampe)
	regler_nuit(0.0)
	add_to_group("cite_nuit")


func regler_nuit(n: float) -> void:
	Ecailles.regler_nuit(n)
	for l in _lampes:
		l.light_energy = 1.7 * n
		l.visible = n > 0.02
	if _braise:
		_braise.emission_energy_multiplier = 0.5 + 3.0 * n


func _seuil(h: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-h[0], -h[1])), Vector3(h[0], 0, h[1]))


## Une écaille fondue dans le morceau en cours.
func _ecaille(t: Transform3D) -> void:
	_a._st(Ecailles.matiere()).append_from(Ecailles.forme(_hasard.randi()), 0, t)


func _hutte(h: Array) -> void:
	var r: float = h[2]
	var bois := _bois(0.86)
	var gris := _bois(0.68)
	var porte := 0.5
	# Bois flotté dressé, rond et tordu, jamais deux pareils.
	var n := int(TAU * r / 0.17)
	for i in n:
		var a := TAU * i / n
		if absf(angle_difference(a, 0.0)) * r < porte:
			continue
		var g := _hasard.randf_range(0.075, 0.115)
		var pied := Vector3(sin(a) * r, -0.15, cos(a) * r)
		var tete := Vector3(sin(a) * r * 0.97, MUR + _hasard.randf_range(-0.05, 0.22), cos(a) * r * 0.97)
		var ventre := pied.lerp(tete, 0.5) + Vector3(_hasard.randfn(0, 0.03), 0, _hasard.randfn(0, 0.03))
		var m := bois if _hasard.randf() < 0.65 else gris
		_a._tube(m, pied, ventre, g, g * 0.95, 8)
		_a._tube(m, ventre, tete, g * 0.95, g * 0.8, 8)
	# Liens de corde, et le noir de l'intérieur.
	for y: float in [0.45, 1.35]:
		for i in 26:
			var a := lerpf(porte / r + 0.03, TAU - porte / r - 0.03, i / 26.0)
			var b := lerpf(porte / r + 0.03, TAU - porte / r - 0.03, (i + 1) / 26.0)
			_a._cordage(Vector3(sin(a) * (r + 0.1), y, cos(a) * (r + 0.1)), Vector3(sin(b) * (r + 0.1), y, cos(b) * (r + 0.1)), 0.022)
	var noir := Atelier._unie(Color(0.012, 0.009, 0.007), 1.0, 0.0)
	_a._tour(noir, [Vector2(r - 0.13, 0.0), Vector2(r - 0.13, MUR + 0.1)], Transform3D.IDENTITY, 20)
	# Montants et linteau, rideau de toile.
	for s: float in [-1.0, 1.0]:
		_a._tube(bois, Vector3(s * porte, -0.1, r + 0.04), Vector3(s * porte * 0.94, MUR + 0.1, r + 0.02), 0.1, 0.085, 9)
	_a._tube(bois, Vector3(-porte - 0.25, MUR + 0.02, r + 0.08), Vector3(porte + 0.25, MUR + 0.05, r + 0.08), 0.08, 0.075, 9)
	var toile := _toile([Color(0.34, 0.4, 0.36), Color(0.52, 0.33, 0.24), Color(0.5, 0.45, 0.33), Color(0.22, 0.33, 0.38)][_hasard.randi() % 4])
	for i in 6:
		var x0 := lerpf(-porte, 0.12, i / 6.0)
		var x1 := lerpf(-porte, 0.12, (i + 1) / 6.0)
		var z0 := r + 0.03 + 0.05 * sin(i * 2.4)
		var z1 := r + 0.03 + 0.05 * sin((i + 1) * 2.4)
		_a._quad(toile, [Vector3(x0, 0.08, z0 * 1.01), Vector3(x1, 0.08, z1 * 1.01), Vector3(x1 * 0.96, MUR, z1), Vector3(x0 * 0.96, MUR, z0)], Vector3.BACK, [], [], true)
	# Le toit : une coupole d'écailles tombées toutes seules, posées comme des tuiles.
	var large := r + 0.42
	var haut := 1.55
	var bas := MUR - 0.12
	var dome := func(t: float) -> Vector2: return Vector2(cos(t * PI * 0.5) * large, bas + sin(t * PI * 0.5) * haut)
	var fond := []
	for i in 9:
		var p: Vector2 = dome.call(i / 8.0)
		fond.append(Vector2(maxf(p.x - 0.06, 0.0), p.y - 0.06))
	_a._tour(Atelier._unie(Color(0.09, 0.05, 0.025), 0.9, 0.0), fond, Transform3D.IDENTITY, 24)
	for rang in 5:
		var t0 := 0.06 + rang * 0.18
		var ici: Vector2 = dome.call(minf(t0 + 0.27, 1.0))
		var bout: Vector2 = dome.call(maxf(t0 - 0.06, -0.04))
		var long := ici.distance_to(bout) * 1.05
		var nombre := maxi(4, int(TAU * bout.x / 0.72))
		for i in nombre:
			var a := TAU * (i + 0.5 * (rang % 2)) / nombre + _hasard.randfn(0, 0.02)
			var d := Vector3(sin(a), 0, cos(a))
			var p := d * ici.x + Vector3.UP * (ici.y + 0.02 + 0.012 * rang)
			var q := d * bout.x + Vector3.UP * (bout.y + 0.07)
			_ecaille(Ecailles.accrochee(p, q - p, d + Vector3.UP * 0.6, long, TAU * bout.x / nombre * 1.22))
	# Le faîte : bouquet de petites écailles et une hampe à coquillages.
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(sin(a), 0, cos(a))
		_ecaille(Ecailles.accrochee(Vector3(0, bas + haut + 0.2, 0) + d * 0.03, d * 0.75 + Vector3.DOWN * 0.42, d + Vector3.UP * 1.5, 0.72, 0.62))
	_a._tube(gris, Vector3(0, bas + haut, 0), Vector3(0.03, bas + haut + 0.75, 0.02), 0.05, 0.025, 7)
	# Lampe de la porte.
	_lanterne(Vector3(porte + 0.3, MUR - 0.12, r + 0.42))
	_a._tube(bois, Vector3(porte + 0.25, MUR + 0.04, r + 0.05), Vector3(porte + 0.3, MUR + 0.1, r + 0.46), 0.03, 0.022, 6)


## Petite lampe : une lumière froide de mer entre trois écailles.
func _lanterne(p: Vector3) -> void:
	_a._cordage(p + Vector3.UP * 0.24, p + Vector3.UP * 0.02, 0.008)
	_a._tour(_braise, [Vector2(0, -0.17), Vector2(0.05, -0.12), Vector2(0.055, -0.04), Vector2(0, 0.0)], _a._ici(p), 8)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var d := Vector3(sin(a), 0, cos(a))
		_ecaille(Ecailles.accrochee(p + d * 0.02 + Vector3.UP * 0.05, Vector3.DOWN + d * 0.22, d, 0.27, 0.17))


## La conque : une spirale qui s'ouvre, longue comme un homme, couchée sur deux fourches.
func _grande_conque() -> void:
	var nacre := ShaderMaterial.new()
	nacre.shader = load("res://scenes/items/glane.gdshader")
	for r: Array in [["teinte", Color(0.55, 0.36, 0.24)], ["bout", Color(0.86, 0.72, 0.58)], ["bruit", Atelier._nuages()], ["taches", 0.55], ["rugueux", 0.42], ["relief", 0.35], ["nacre", 0.0]]:
		nacre.set_shader_parameter(r[0], r[1])
	var rose: ShaderMaterial = nacre.duplicate()
	for r: Array in [["teinte", Color(0.8, 0.42, 0.34)], ["bout", Color(0.95, 0.76, 0.66)], ["taches", 0.1], ["rugueux", 0.2], ["nacre", 0.6]]:
		rose.set_shader_parameter(r[0], r[1])
	var tr := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, deg_to_rad(74.0)), Vector3(-0.95, 0.98, 0.05))
	var tours := 5.0
	var spire := func(u: float, v: float) -> Vector3:
		var a := u * tours * TAU
		var k := exp(-u * 3.1)
		var gros := 0.41 * k * (1.0 + 0.22 * smoothstep(0.06, 0.0, u))
		var b := v * TAU
		var pic := 1.0 + 0.32 * pow(maxf(cos(b - 0.9), 0.0), 8.0) * pow(maxf(cos(a * 4.0), 0.0), 3.0)
		var centre := Vector3(cos(a) * 0.3 * k, -1.95 * k, sin(a) * 0.3 * k)
		var radial := Vector3(cos(a), 0, sin(a))
		return centre + radial * cos(b) * gros * pic + Vector3.UP * sin(b) * gros * (1.55 if sin(b) < 0.0 else 1.05)
	var nu := 150
	var nv := 18
	for i in nu:
		for j in nv:
			var p := []
			var uv2 := []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				p.append(tr * (spire.call(float(i + c.x) / nu, float((j + c.y) % nv) / nv) as Vector3))
				uv2.append(Vector2(0.0, 0.5 + 0.5 * sin(float(i + c.x) * 0.9 + j)))
			var a := (i + 0.5) / nu * tours * TAU
			var b := (j + 0.5) / nv * TAU
			_a._quad(nacre, p, tr.basis * (Vector3(cos(a), 0, sin(a)) * cos(b) + Vector3.UP * sin(b)), [], uv2, true)
	# L'intérieur du pavillon, rose.
	var fond: Vector3 = tr * (Vector3(0.12, -1.5, 0.25))
	for j in nv:
		var p := [tr * (spire.call(0.0, float(j) / nv) as Vector3), tr * (spire.call(0.0, float((j + 1) % nv) / nv) as Vector3)]
		_a._quad(rose, [p[0], p[1], p[1].lerp(fond, 0.8), p[0].lerp(fond, 0.8)], Vector3.ZERO, [], [Vector2(0, 1), Vector2(0, 1), Vector2.ZERO, Vector2.ZERO], true)
	var bois := _bois(0.78)
	for x: float in [-0.62, 0.55]:
		for s: float in [-1.0, 1.0]:
			_a._tube(bois, Vector3(x, -0.1, s * 0.5 - x * 0.5), Vector3(x, 1.0, -s * 0.34 - x * 0.5), 0.06, 0.05, 8)
		_enrouler(Vector3(x, 0.55, -x * 0.5), 0.09, 4)
	for i in 14:
		var a := TAU * i / 14.0
		_poser("rock_moss_set_01", 3, Vector3(cos(a) * 1.75, -0.05, sin(a) * 1.35), i * 47.0, 0.13)


func _guirlandes() -> void:
	var bois := _bois(0.8)
	for m: Vector3 in MATS:
		_a._tube(bois, Vector3(m.x, -0.2, m.z), Vector3(m.x * 0.98, m.y, m.z * 0.98), 0.075, 0.05, 8)
		_enrouler(Vector3(m.x * 0.98, m.y - 0.2, m.z * 0.98), 0.07, 4)
	var nacre := Atelier._unie(Color(0.86, 0.84, 0.8), 0.18, 0.25)
	for f: Array in FILS:
		var a: Vector3 = MATS[f[0]] * Vector3(0.98, 1, 0.98)
		var b: Vector3 = MATS[f[1]] * Vector3(0.98, 1, 0.98)
		a.y -= 0.12
		b.y -= 0.12
		var avant := a
		for i in 15:
			var t := (i + 1) / 15.0
			var p := a.lerp(b, t) - Vector3.UP * sin(t * PI) * 0.62
			_a._cordage(avant, p, 0.011)
			avant = p
			if i % 5 == 2:
				_lanterne(p - Vector3.UP * 0.25)
			elif i < 14:
				var l := _hasard.randf_range(0.12, 0.3)
				_a._tube(Atelier._unie(Color(0.4, 0.33, 0.22), 0.9, 0.0), p, p - Vector3.UP * l, 0.004, 0.004, 4)
				_a._tour(nacre, [Vector2(0, -0.012), Vector2(0.05, 0), Vector2(0, 0.012)], _a._ici(p - Vector3.UP * (l + 0.04), Vector3(1.4, _hasard.randf() * 3.0, 0)), 9)


## Le râtelier des gratteurs : balais géants, seau, ce qu'il faut pour frotter une île.
func _brosses() -> void:
	var bois := _bois(0.74)
	var poil := _toile(Color(0.45, 0.34, 0.18))
	for s: float in [-1.0, 1.0]:
		_a._tube(bois, Vector3(s, -0.1, 0), Vector3(s, 1.35, 0), 0.06, 0.05, 8)
	_a._tube(bois, Vector3(-1.15, 1.2, 0.03), Vector3(1.15, 1.24, 0.03), 0.045, 0.045, 8)
	for i in 4:
		var x := -0.75 + i * 0.5
		var tete := Vector3(x + _hasard.randfn(0, 0.05), 0.12, 0.55)
		_a._tube(bois, tete, Vector3(x, 2.15, -0.12), 0.028, 0.022, 7)
		_a._boite(bois, Vector3(0.36, 0.07, 0.14), Transform3D(Basis(Vector3.RIGHT, -0.32), tete))
		for k in 24:
			var p := tete + Vector3(-0.16 + 0.32 * (k % 8) / 7.0, -0.02, -0.045 + 0.045 * int(k / 8.0))
			_a._tube(poil, p, p + Vector3(_hasard.randfn(0, 0.014), -0.14, 0.03), 0.012, 0.004, 4)
