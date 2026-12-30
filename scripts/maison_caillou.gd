extends "res://scripts/decor_code.gd"
## La maison de Rosmonde, au pied du phare : quatre murs chaulés, un toit de lauzes, et le mur aux bouteilles
## où elle range les messages que la mer lui apporte. Repère : la façade regarde +Z, y = 0 au sol.

const LONG := 4.6
const PROFOND := 3.2
const MUR := 2.15
const FAITE := 3.55
const RAYON_MUR := Vector3(3.5, 0, 0.55)
## Affaires posées dehors : modèle, variante, x, z, hauteur, tour, taille.
const AFFAIRES := [["painted_wooden_bench", 0, -1.45, 2.05, 0.0, 0.0, 0.95], ["wooden_barrels_01", 0, 2.0, 2.0, 0.0, 30.0, 0.85], ["wooden_bucket_01", 0, 1.35, 2.25, 0.0, 70.0, 1.0],
	["wicker_basket_01", 0, -2.6, 2.1, 0.0, 15.0, 1.0], ["wooden_broom", 0, 0.95, 1.72, 0.0, 0.0, 1.0]]


func _ready() -> void:
	_hasard.seed = 300
	_bloc(Vector3(0, 1.1, 0), Vector3(LONG, 3.4, PROFOND), "Mur")
	_bloc(RAYON_MUR + Vector3(0, 0.8, 0), Vector3(1.7, 1.6, 0.4), "Bois")
	_dessiner(_murs, 260.0)
	_dessiner(_toit, 260.0)
	_dessiner(_details, 130.0)
	_garnir(AFFAIRES, 0.0)
	_accrocher([Vector3(-3.0, 2.5, 1.0)], 0.0)
	_dessiner(func() -> void: _poteau(Vector3(-3.0, 2.5, 1.0), 0.0), 130.0)
	var mur: Node3D = load("res://scripts/bouteilles_caillou.gd").new()
	mur.name = "Bouteilles"
	mur.position = RAYON_MUR + Vector3(0, 0.9, 0.5)
	add_child(mur)


func _murs() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/phare.gdshader")
	m.set_shader_parameter("couleur", load(TEXTURES + "roche_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + "roche_normale.jpg"))
	m.set_shader_parameter("bruit", load("res://assets/textures/ecume.png"))
	m.set_shader_parameter("bas", 0.3)
	m.set_shader_parameter("bande", 900.0)
	var x := LONG / 2.0
	var z := PROFOND / 2.0
	for s: float in [-1.0, 1.0]:
		_a._quad(m, [Vector3(-x, -0.8, s * z), Vector3(x, -0.8, s * z), Vector3(x, MUR, s * z), Vector3(-x, MUR, s * z)], Vector3(0, 0, s),
			[Vector2(-x, -0.8), Vector2(x, -0.8), Vector2(x, MUR), Vector2(-x, MUR)])
		_a._quad(m, [Vector3(s * x, -0.8, -z), Vector3(s * x, -0.8, z), Vector3(s * x, MUR, z), Vector3(s * x, MUR, -z)], Vector3(s, 0, 0),
			[Vector2(10 - z, -0.8), Vector2(10 + z, -0.8), Vector2(10 + z, MUR), Vector2(10 - z, MUR)])
		_a._quad(m, [Vector3(s * x, MUR, -z), Vector3(s * x, MUR, z), Vector3(s * x, FAITE, 0.001), Vector3(s * x, FAITE, -0.001)], Vector3(s, 0, 0),
			[Vector2(10 - z, MUR), Vector2(10 + z, MUR), Vector2(10, FAITE), Vector2(10, FAITE)])
	# La cheminée, contre le pignon.
	for c: Array in [[0.45, 0.0], [0.45, PI / 2.0], [0.45, PI], [0.45, -PI / 2.0]]:
		var t := Transform3D(Basis(Vector3.UP, c[1]), Vector3(-x + 0.3, 0, 0))
		_a._quad(m, [t * Vector3(-0.36, 2.4, 0.36), t * Vector3(0.36, 2.4, 0.36), t * Vector3(0.36, 4.35, 0.36), t * Vector3(-0.36, 4.35, 0.36)], t.basis.z,
			[Vector2(0, 2.4), Vector2(0.72, 2.4), Vector2(0.72, 4.35), Vector2(0, 4.35)])


## Des lauzes de pierre, rang par rang, du bas vers le faîte.
func _toit() -> void:
	var teintes := [_pierre("falaise", Color(0.5, 0.53, 0.55), 0.7), _pierre("falaise", Color(0.4, 0.43, 0.46), 0.6), _pierre("falaise", Color(0.56, 0.56, 0.52), 0.8)]
	var z := PROFOND / 2.0
	var pente := atan2(FAITE - MUR, z)
	var longueur := Vector2(FAITE - MUR, z).length() + 0.34
	var dessous := Atelier._unie(Color(0.05, 0.045, 0.04), 0.95, 0.0)
	for s: float in [-1.0, 1.0]:
		var bas := Vector3(0, FAITE + 0.03 - sin(pente) * (longueur - 0.06), s * cos(pente) * (longueur - 0.06))
		var demi := Vector3(LONG / 2.0 + 0.18, 0, 0)
		_a._quad(dessous, [bas - demi, bas + demi, Vector3(demi.x, FAITE + 0.03, 0), Vector3(-demi.x, FAITE + 0.03, 0)], Vector3(0, 1, s))
		for rang in 7:
			var d := longueur - 0.16 - rang * longueur / 7.0
			var x := -LONG / 2.0 - 0.22
			while x < LONG / 2.0 + 0.1:
				var l := _hasard.randf_range(0.34, 0.62)
				var p := Vector3(x + l / 2.0, FAITE + 0.07 + _hasard.randfn(0, 0.008) - sin(pente) * d, s * cos(pente) * d)
				_dalle(teintes[_hasard.randi() % 3], Vector3(l - 0.015, 0.05, longueur / 7.0 + 0.13), Transform3D(Basis(Vector3.RIGHT, s * (pente - 0.09)) * Basis(Vector3.UP, _hasard.randfn(0, 0.02)), p))
				x += l
	var k := -LONG / 2.0 - 0.1
	while k < LONG / 2.0 + 0.2:
		_dalle(teintes[_hasard.randi() % 3], Vector3(0.4, 0.09, 0.36), _a._ici(Vector3(k, FAITE + 0.13, 0), Vector3(0, _hasard.randfn(0, 0.05), 0)))
		k += 0.37
	_dalle(teintes[0], Vector3(0.92, 0.1, 0.92), _a._ici(Vector3(-LONG / 2.0 + 0.3, 4.4, 0)))
	_a._tour(Atelier._unie(Color(0.33, 0.16, 0.09), 0.85, 0.0), [Vector2(0.17, 0), Vector2(0.13, 0.42), Vector2(0.16, 0.45), Vector2(0.1, 0.46), Vector2(0.08, 0.2)], _a._ici(Vector3(-LONG / 2.0 + 0.3, 4.44, 0)), 14)


func _details() -> void:
	var dalles := _dalles()
	var bleu := Atelier._unie(Color(0.05, 0.13, 0.17), 0.7, 0.0)
	var fer := Atelier._unie(Color(0.09, 0.08, 0.075), 0.6, 0.6)
	var bois := _bois(0.6)
	var z := PROFOND / 2.0
	var porte := _a._ici(Vector3(0.35, 0, z))
	for k in 4:
		_a._boite(bleu, Vector3(0.21, 1.75, 0.05), porte * _a._ici(Vector3(-0.32 + 0.215 * k, 0.95, 0.03)))
	for y: float in [0.5, 1.45]:
		_a._boite(fer, Vector3(0.78, 0.05, 0.02), porte * _a._ici(Vector3(0, y, 0.062)))
	_dalle(dalles[0], Vector3(1.4, 0.16, 0.6), porte * _a._ici(Vector3(0, 0.04, 0.34)))
	_a._poutre(bois, porte * Vector3(-0.66, 1.93, 0.04), porte * Vector3(0.66, 1.93, 0.04), 0.16, 0.2)
	for s: float in [-1.0, 1.0]:
		_a._poutre(bois, porte * Vector3(s * 0.53, 0.05, 0.03), porte * Vector3(s * 0.53, 1.84, 0.03), 0.13, 0.13)
	var verre := Atelier._unie(Color(0.5, 0.32, 0.14), 0.25, 0.0, 0.7)
	for f: Transform3D in [_a._ici(Vector3(-1.35, 1.3, z)), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(LONG / 2.0, 1.35, -0.4)), Transform3D(Basis(Vector3.UP, PI), Vector3(0.4, 1.35, -z))]:
		_a._boite(verre, Vector3(0.62, 0.62, 0.05), f)
		_a._boite(bois, Vector3(0.045, 0.62, 0.05), f * _a._ici(Vector3(0, 0, 0.03)))
		_a._boite(bois, Vector3(0.62, 0.045, 0.05), f * _a._ici(Vector3(0, 0, 0.03)))
		_dalle(dalles[1], Vector3(0.9, 0.1, 0.22), f * _a._ici(Vector3(0, -0.37, 0.05)))
		_a._boite(bois, Vector3(0.86, 0.1, 0.09), f * _a._ici(Vector3(0, 0.36, 0.03)))
		for s: float in [-1.0, 1.0]:
			_a._boite(bleu, Vector3(0.33, 0.68, 0.035), f * _a._ici(Vector3(s * 0.52, 0, 0.04), Vector3(0, s * 0.12, 0)))
	# Le mur aux bouteilles : trois planches entre deux montants, chaque bouteille couchée avec son papier.
	var vieux := _bois(0.75)
	var o := RAYON_MUR
	for s: float in [-1.0, 1.0]:
		_a._boite(vieux, Vector3(0.07, 1.62, 0.34), _a._ici(o + Vector3(s * 0.82, 0.81, 0)))
	_a._boite(vieux, Vector3(1.86, 0.05, 0.46), _a._ici(o + Vector3(0, 1.65, 0.02), Vector3(0.07, 0, 0)))
	var verres := [Atelier._unie(Color(0.05, 0.13, 0.07), 0.12, 0.1), Atelier._unie(Color(0.16, 0.09, 0.03), 0.12, 0.1), Atelier._unie(Color(0.16, 0.26, 0.26), 0.12, 0.1)]
	var liege := Atelier._unie(Color(0.5, 0.36, 0.2), 0.9, 0.0)
	var cire := Atelier._unie(Color(0.36, 0.05, 0.04), 0.5, 0.0)
	for rang in 4:
		var y := 0.16 + 0.36 * rang
		_a._boite(vieux, Vector3(1.6, 0.04, 0.32), _a._ici(o + Vector3(0, y, 0)))
		for k in 11:
			if _hasard.randf() < 0.14:
				continue
			var t := Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.06), o + Vector3(-0.7 + 0.14 * k + _hasard.randfn(0, 0.006), y + 0.075, -0.14))
			_a._tour(verres[_hasard.randi() % 3], [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.054, 0.03), Vector2(0.054, 0.17), Vector2(0.022, 0.23), Vector2(0.02, 0.29), Vector2(0.026, 0.3)], t, 12)
			_a._tour(liege if k % 3 else cire, [Vector2(0.018, 0.29), Vector2(0.02, 0.32), Vector2(0, 0.325)], t, 8)
