extends "res://scripts/camp_code.gd"
## Accessoires des lieux (scripts/lieux.gd, scripts/lieux_royaume.gd) dessinés en code ou scannés, un nœud par objet.
## `SORTES` : ancien modèle cité dans les données → fonction ; en ajouter un = une entrée et sa fonction.

const Auvent := preload("res://scripts/auvent.gd")
const SORTES := {
	"feu": "_feu_de_camp", "lampe": "_lampe_poteau", "etal": "_etalage",
	"v:Prop_Wagon": "_charrette", "v:Prop_Crate": "_caisses", "k:crate": "_caisses", "q:Prop_Barrel": "_tonneau", "q:Prop_Anchor": "_ancre",
	"q:Prop_Cannon": "_canon", "q:Prop_Bucket_Fishes": "_seau", "q:Prop_Chest_Gold": "_coffre", "q:Prop_GoldBag": "_or",
	"n:crop_pumpkin": "_citrouille", "n:fence_simple": "_barriere", "n:log_large": "_tronc", "n:log_stack": "_tas", "n:log_stackLarge": "_tas",
	"n:pot_large": "_pot", "n:pot_small": "_pot", "n:sign": "_pancarte", "n:statue_column": "_colonne", "n:statue_columnDamaged": "_colonne_brisee",
	"n:statue_head": "_buste", "n:stump_round": "_souche", "n:tent_detailedClosed": "_tente", "n:tent_detailedOpen": "_tente",
	"n:tent_smallClosed": "_tente", "n:tent_smallOpen": "_tente",
}
const FRUITS := [Color(0.62, 0.1, 0.05), Color(0.7, 0.36, 0.05), Color(0.3, 0.4, 0.08), Color(0.62, 0.5, 0.12), Color(0.35, 0.1, 0.2)]

var sorte := "v:Prop_Crate"
var taille := 1.0


func _ready() -> void:
	_hasard.seed = hash(Vector3i((position * 10.0).round())) + sorte.hash()
	taille = absf(taille)
	set_process(sorte == "feu")
	_dessiner(Callable(self, SORTES[sorte]), 160.0)


## Un objet scanné, mis à la hauteur demandée (0 = grandeur nature).
func _scan(nom: String, v: int, p: Vector3, haut := 0.0, tour := 0.0, solide := false) -> Vector3:
	var b: AABB = Nature.variantes(nom)[v].get_aabb()
	var k := haut / b.size.y if haut > 0.0 else 1.0
	_poser(nom, v, p - Vector3.UP * b.position.y * k, tour, k)
	if solide:
		_bloc(p + Vector3.UP * b.size.y * k * 0.5, b.size * k, "Bois", tour)
	return b.size * k


func _fer() -> Material:
	return Atelier._unie(Color(0.1, 0.092, 0.088), 0.6, 0.55)


# --- Transport et réserves -----------------------------------------------------------

func _charrette() -> void:
	var clair := _bois(0.85)
	var fonce := _bois(0.55)
	var fer := _fer()
	var h := 0.92
	for s in [-0.42, -0.14, 0.14, 0.42]:
		_a._boite(clair, Vector3(0.27, 0.045, 2.3), Transform3D(Basis.IDENTITY, Vector3(s, h + _hasard.randf() * 0.008, 0)))
	for s in [-0.5, 0.5]:
		_a._poutre(fonce, Vector3(s, h - 0.08, -1.2), Vector3(s * 0.86, h - 0.2, 3.0), 0.085, 0.1)
		for z in [-1.05, -0.35, 0.35, 1.05]:
			_a._poutre(fonce, Vector3(s * 1.1, h - 0.05, z), Vector3(s * 1.34, h + 0.62, z), 0.055, 0.055)
		for y in [0.18, 0.37, 0.56]:
			_a._boite(clair, Vector3(0.03, 0.13, 2.35), Transform3D(Basis(Vector3.BACK, -signf(s) * 0.19), Vector3(s * (1.12 + y * 0.34), h + y, 0)))
	for y in [0.12, 0.3]:
		_a._boite(clair, Vector3(1.12, 0.15, 0.035), Transform3D(Basis.IDENTITY, Vector3(0, h + y, -1.14)))
	_a._poutre(fonce, Vector3(-0.82, 0.62, 0), Vector3(0.82, 0.62, 0), 0.11, 0.12)
	_a._poutre(fonce, Vector3(-0.44, 0.76, 0), Vector3(0.44, 0.76, 0), 0.14, 0.2)
	_a._poutre(fonce, Vector3(0, h - 0.2, 1.5), Vector3(0, 0.02, 1.62), 0.07, 0.07)
	for s in [-1.0, 1.0]:
		var c := Vector3(s * 0.76, 0.62, 0)
		_a._tube(fonce, c - Vector3(0.13 * s, 0, 0), c + Vector3(0.15 * s, 0, 0), 0.115, 0.085, 12)
		_a._tube(fer, c + Vector3(0.1 * s, 0, 0), c + Vector3(0.13 * s, 0, 0), 0.1, 0.1, 12)
		for i in 10:
			var a := TAU * i / 10.0
			_a._tube(clair, c + Vector3(0, cos(a), sin(a)) * 0.09, c + Vector3(0, cos(a), sin(a)) * 0.55, 0.032, 0.024, 6)
		for i in 30:
			var a := TAU * i / 30.0
			var t := Transform3D(Basis(Vector3.RIGHT, a), c + Vector3(0, cos(a), sin(a)) * 0.555)
			_a._boite(fonce, Vector3(0.075, 0.09, 0.125), t)
			_a._boite(fer, Vector3(0.082, 0.014, 0.133), Transform3D(t.basis, c + Vector3(0, cos(a), sin(a)) * 0.605))
	var toiles := _toiles()
	for i in 4:
		_sac(toiles[i % 3], _a._ici(Vector3(_hasard.randf_range(-0.12, 0.12), h + 0.16 + (0.24 if i == 3 else 0.0), -0.75 + 0.5 * (i % 3)), Vector3(0, _hasard.randf_range(-0.4, 0.4), 0)))
	if _hasard.randf() < 0.6:
		_scan("wicker_basket_01", 0, Vector3(0, h + 0.03, 0.82), 0.0, 30.0)
	_bloc(Vector3(0, 0.85, 0), Vector3(1.6, 1.5, 2.4))


func _caisses() -> void:
	var n := "wooden_crate_02" if _hasard.randf() < 0.6 else "wooden_crate_01"
	var s := _scan(n, 0, Vector3.ZERO, 0.0, 0.0, true)
	var de_cote := _hasard.randf()
	if de_cote < 0.45:
		_scan("wooden_crate_01", 0, Vector3(0.05, s.y, 0), 0.0, _hasard.randf_range(-25, 25))
	elif de_cote < 0.8:
		_sac(_toiles()[_hasard.randi() % 3], _a._ici(Vector3(0, s.y + 0.12, 0), Vector3(0, _hasard.randf() * 3.0, 0)))
	_sac(_toiles()[_hasard.randi() % 3], _a._ici(Vector3(s.x * 0.5 + 0.3, 0.13, 0.1), Vector3(0, 1.4 + _hasard.randf() * 0.5, 0)))


func _tonneau() -> void:
	var s := _scan("wine_barrel_01", 0, Vector3.ZERO, taille * 0.95, _hasard.randf() * 360.0, true)
	if _hasard.randf() < 0.5:
		_scan("wooden_bucket_01", 0, Vector3(s.x * 0.75, 0, 0.2), 0.0, _hasard.randf() * 360.0)


func _seau() -> void:
	var s := _scan("wooden_bucket_01", 0, Vector3.ZERO, taille * 0.75)
	var ecaille := Atelier._unie(Color(0.42, 0.47, 0.5), 0.28, 0.35)
	for i in 6:
		var a := TAU * i / 6.0
		var p := Vector3(cos(a) * 0.09, s.y * 0.72, sin(a) * 0.09)
		_poisson(ecaille, _a._ici(p, Vector3(_hasard.randf_range(0.1, 0.5) * sin(a), a, _hasard.randf_range(-0.6, -0.2))))


## Poisson dressé, tête en bas.
func _poisson(m: Material, t: Transform3D) -> void:
	_a._tour(m, [Vector2(0.0, -0.05), Vector2(0.03, 0.0), Vector2(0.042, 0.07), Vector2(0.03, 0.17), Vector2(0.009, 0.24)], Transform3D(t.basis.scaled_local(Vector3(0.5, 1, 1)), t.origin), 8)
	_a._quad(m, [t * Vector3(0, 0.23, 0), t * Vector3(0, 0.31, 0.055), t * Vector3(0, 0.285, 0), t * Vector3(0, 0.31, -0.055)], t.basis.x)
	_a._quad(m, [t * Vector3(0, 0.23, 0), t * Vector3(0, 0.31, -0.055), t * Vector3(0, 0.285, 0), t * Vector3(0, 0.31, 0.055)], -t.basis.x)


func _tas() -> void:
	var ecorce := _pierre("roche", Color(0.62, 0.48, 0.36), 1.6, 0.0, 0.3)
	var coupe := Atelier._unie(Color(0.62, 0.45, 0.27), 0.9, 0.0)
	var r := 0.16
	var base := 6 if taille > 1.3 else 5
	for rang in (4 if taille > 1.3 else 3):
		for i in base - rang:
			var x := (i - (base - rang - 1) * 0.5) * r * 2.05
			var g := r * _hasard.randf_range(0.88, 1.03)
			var y := r + rang * r * 1.72
			var d := _hasard.randf_range(-0.08, 0.08)
			_a._tube(ecorce, Vector3(x, y, -0.95 + d), Vector3(x, y, 0.95 + d), g, g * 0.95, 11)
			for s in [-1.0, 1.0]:
				_a._tour(coupe, [Vector2(g * 0.96, 0), Vector2(g * 0.9, 0.012), Vector2(0, 0.014)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(x, y, 0.95 * s + d)), 11)
	for s in [-1.0, 1.0]:
		_a._poutre(_bois(0.6), Vector3(s * (base * r + 0.1), 0, 0.5), Vector3(s * (base * r + 0.16), 0.75, 0.5), 0.07, 0.07)
		_a._poutre(_bois(0.6), Vector3(s * (base * r + 0.1), 0, -0.5), Vector3(s * (base * r + 0.16), 0.75, -0.5), 0.07, 0.07)
	_bloc(Vector3(0, 0.5, 0), Vector3(base * r * 1.8, 1.0, 1.9))


func _tronc() -> void:
	var s := _scan("dead_tree_trunk_02", 0, Vector3.ZERO)
	_bloc(Vector3.UP * s.y * 0.4, s * 0.8)


func _souche() -> void:
	_scan("tree_stump_01", 0, Vector3.DOWN * 0.04, taille, _hasard.randf() * 360.0, true)


# --- Marine et trésor ----------------------------------------------------------------

func _ancre() -> void:
	var fonte := _fer()
	var fut := Vector3(0.3, 1.45, -0.5)
	_a._tube(fonte, Vector3(0, 0.08, 0), fut, 0.06, 0.045, 8)
	_a._poutre(_bois(0.6), fut + Vector3(-0.62, -0.12, -0.32), fut + Vector3(0.62, -0.12, 0.32), 0.12, 0.13)
	_anneau(fonte, fut + Vector3(0.02, 0.24, -0.04), 0.11, 0.02)
	for cote in [-1.0, 1.0]:
		var avant := Vector3(0, 0.08, 0)
		for k in range(1, 7):
			var a := k / 6.0 * 1.15
			var ici := Vector3(sin(a) * 0.72 * cote, 0.08 + (1.0 - cos(a)) * 0.72, sin(a) * -0.1)
			_a._tube(fonte, avant, ici, 0.06 - 0.005 * k, 0.055 - 0.005 * k, 7)
			avant = ici
		_a._boite(fonte, Vector3(0.05, 0.26, 0.24), Transform3D(Basis.from_euler(Vector3(0, 0, -0.5 * cote)), avant + Vector3(-0.04 * cote, -0.05, 0)))
	_bloc(Vector3(0.1, 0.6, -0.2), Vector3(1.2, 1.2, 0.7))


func _canon() -> void:
	var fonte := Atelier._unie(Color(0.075, 0.075, 0.078), 0.42, 0.75)
	var bois := _bois(0.6)
	var fer := _fer()
	var t := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.06), Vector3(0, 0.78, -0.75))
	_a._tour(fonte, [Vector2(0, -0.2), Vector2(0.05, -0.19), Vector2(0.065, -0.14), Vector2(0.035, -0.08), Vector2(0.12, -0.05), Vector2(0.2, 0.0), Vector2(0.21, 0.06),
		Vector2(0.185, 0.09), Vector2(0.18, 0.5), Vector2(0.2, 0.52), Vector2(0.2, 0.57), Vector2(0.165, 0.6), Vector2(0.13, 1.6), Vector2(0.15, 1.63), Vector2(0.17, 1.72),
		Vector2(0.15, 1.8), Vector2(0.085, 1.8), Vector2(0.08, 1.5), Vector2(0, 1.5)], t, 20)
	_a._tube(fonte, Vector3(-0.36, 0.76, 0), Vector3(0.36, 0.76, 0), 0.06, 0.06, 10)
	for s in [-1.0, 1.0]:
		for marche in 3:
			_a._boite(bois, Vector3(0.1, 0.18, 1.25 - marche * 0.36), Transform3D(Basis.IDENTITY, Vector3(s * 0.27, 0.32 + marche * 0.17, -0.18 + marche * 0.17)))
		for z in [-0.6, 0.32]:
			_a._tube(bois, Vector3(s * 0.31, 0.17, z), Vector3(s * 0.43, 0.17, z), 0.17, 0.17, 16)
			_a._tour(bois, [Vector2(0.17, 0), Vector2(0, 0.005)], Transform3D(Basis(Vector3.BACK, -PI * 0.5 * s), Vector3(s * 0.43, 0.17, z)), 16)
			_a._tube(fer, Vector3(s * 0.42, 0.17, z), Vector3(s * 0.47, 0.17, z), 0.045, 0.035, 8)
	for z in [-0.6, 0.32]:
		_a._poutre(bois, Vector3(-0.34, 0.2, z), Vector3(0.34, 0.2, z), 0.1, 0.1)
	for i in 6:
		var p := Vector3(0.75 + [0.0, 0.19, 0.095, 0.0, 0.19, 0.095][i], [0.09, 0.09, 0.24, 0.09, 0.09, 0.24][i], -0.1 + [0.0, 0.0, 0.09, 0.19, 0.19, 0.1][i])
		_boule(fonte, p, 0.092)
	_bloc(Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 1.8))


func _boule(m: Material, p: Vector3, r: float, plat := 1.0) -> void:
	var profil := []
	for i in 9:
		var a := PI * i / 8.0
		profil.append(Vector2(sin(a) * r, -cos(a) * r * plat))
	_a._tour(m, profil, Transform3D(Basis.IDENTITY, p), 12)


func _coffre() -> void:
	_scan("treasure_chest", 0, Vector3.ZERO, taille * 0.7, 0.0, true)
	_or()


func _or() -> void:
	var piece := Atelier._unie(Color(0.86, 0.6, 0.2), 0.32, 0.9)
	var ici := Vector3(0, 0, 0.55) if sorte == "q:Prop_Chest_Gold" else Vector3.ZERO
	_sac(_toiles()[0], _a._ici(ici + Vector3(0, 0.13, 0), Vector3(0, 0.6, 0)))
	for i in 34:
		var a := _hasard.randf() * TAU
		var r := sqrt(_hasard.randf()) * 0.42
		_a._tour(piece, [Vector2(0.026, 0), Vector2(0.026, 0.005), Vector2(0, 0.006)], _a._ici(ici + Vector3(0.35 + cos(a) * r, 0.006 + _hasard.randf() * 0.03 * (1.0 - r), sin(a) * r), Vector3(_hasard.randf_range(-0.25, 0.25), 0, _hasard.randf_range(-0.25, 0.25))), 9)


# --- Jardins et pierres ---------------------------------------------------------------

func _citrouille() -> void:
	var peau := Atelier._unie(Color(0.66, 0.25, 0.035), 0.55, 0.0)
	var r := taille * 0.42
	var nu := 60
	var nv := 14
	var point := func(i: int, j: int) -> Vector3:
		var a := TAU * i / nu
		var b := PI * j / nv
		var cote := 0.86 + 0.14 * absf(cos(a * 5.0))
		var creux := 0.24 * exp(-pow(sin(b) * 3.2, 2.0))
		return Vector3(cos(a) * sin(b) * cote * r, (0.76 - 0.76 * cos(b) * (1.0 - creux)) * r, sin(a) * sin(b) * cote * r)
	for i in nu:
		for j in nv:
			var p := [point.call(i, j), point.call(i + 1, j), point.call(i + 1, j + 1), point.call(i, j + 1)]
			_a._quad(peau, p, (p[0] + p[2]) * 0.5 - Vector3.UP * r * 0.76, [], [], true)
	var tige := Atelier._unie(Color(0.2, 0.22, 0.09), 0.9, 0.0)
	_a._tube(tige, Vector3(0, r * 1.18, 0), Vector3(0.03, r * 1.5, 0.02), r * 0.13, r * 0.07, 6)
	_a._tube(tige, Vector3(0.03, r * 1.5, 0.02), Vector3(r * 0.3, r * 1.62, 0.05), r * 0.07, r * 0.08, 6)
	for i in 3:
		_scan("weed_plant_02", 1, Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * r, 0.25, i * 90.0)


func _barriere() -> void:
	var bois := _bois(0.75)
	for x in [-1.2, 0.0, 1.2]:
		_a._poutre(bois, Vector3(x, -0.4, 0), Vector3(x + _hasard.randf_range(-0.04, 0.04), 1.05 + _hasard.randf() * 0.08, 0.02), 0.11, 0.11)
	for y in [0.42, 0.82]:
		_a._tube(bois, Vector3(-1.35, y + _hasard.randf_range(-0.04, 0.04), 0.08), Vector3(1.35, y + _hasard.randf_range(-0.04, 0.04), 0.08), 0.045, 0.038, 7)
		for x in [-1.2, 0.0, 1.2]:
			_enrouler(Vector3(x, y - 0.03, 0.03), 0.09, 3)
	_bloc(Vector3(0, 0.55, 0.04), Vector3(2.7, 1.1, 0.2))


func _pot() -> void:
	var s := _scan("ceramic_pot", 0, Vector3.ZERO, taille * 0.72, _hasard.randf() * 360.0, true)
	_scan("shrub_02", _hasard.randi() % 4, Vector3.UP * s.y * 0.82, taille * 0.95, _hasard.randf() * 360.0)


func _pancarte() -> void:
	var bois := _bois(0.7)
	var peint := _bois(0.95)
	_a._poutre(bois, Vector3(0, -0.4, 0), Vector3(0.03, taille, 0), 0.12, 0.12)
	for i in 2:
		var y := taille - 0.28 - i * 0.36
		var c := -1.0 if i == 1 else 1.0
		_a._boite(peint, Vector3(0.95, 0.23, 0.04), _a._ici(Vector3(0.18 * c, y, 0.08), Vector3(0, 0, _hasard.randf_range(-0.06, 0.06))))
		_a._boite(peint, Vector3(0.165, 0.165, 0.038), _a._ici(Vector3(0.65 * c, y, 0.08), Vector3(0, 0, PI * 0.25)))
	Nature.poser(self, "rock_moss_set_02", Vector3(0.14, -0.04, 0.05), 40.0, 0.25, 1)
	_bloc(Vector3(0, taille * 0.5, 0), Vector3(0.2, taille, 0.2))


## `casse` : hauteur des éclats du bord supérieur (colonne brisée).
func _cannelures(m: Material, bas: float, haut: float, r: float, casse := 0.0) -> void:
	var nu := 64
	var nv := 10
	var point := func(i: int, j: int) -> Vector3:
		var a := TAU * i / nu
		var v := float(j) / nv
		var rr := r * (1.0 - 0.13 * v * v) - 0.022 * pow(absf(sin(a * 8.0)), 0.7)
		var h := haut + casse * (sin(a) * 0.6 + sin(a * 5.0 + 1.0) * 0.16 + sin(a * 11.0) * 0.1)
		return Vector3(cos(a) * rr, lerpf(bas, h, v), sin(a) * rr)
	for i in nu:
		for j in nv:
			var a := TAU * (i + 0.5) / nu
			_a._quad(m, [point.call(i, j), point.call(i + 1, j), point.call(i + 1, j + 1), point.call(i, j + 1)], Vector3(cos(a), 0, sin(a)), [], [], true)


func _socle(m: Material) -> void:
	_dalle(m, Vector3(1.05, 0.26, 1.05), Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)))
	_a._tour(m, [Vector2(0.46, 0.25), Vector2(0.48, 0.31), Vector2(0.44, 0.37), Vector2(0.38, 0.4), Vector2(0.42, 0.46), Vector2(0.36, 0.52)], Transform3D.IDENTITY, 28)
	for i in 4:
		Nature.poser(self, "rock_moss_set_02", Vector3(cos(i * 1.7) * 0.62, -0.05, sin(i * 1.7) * 0.62), i * 77.0, 0.25, i)


func _marbre() -> Material:
	return _pierre("roche", Color(1.55, 1.5, 1.38), 0.7, 0.0, 0.8)


func _colonne() -> void:
	var m := _marbre()
	_socle(m)
	_cannelures(m, 0.5, taille - 0.5, 0.33)
	_a._tour(m, [Vector2(0.29, taille - 0.52), Vector2(0.33, taille - 0.47), Vector2(0.3, taille - 0.42), Vector2(0.45, taille - 0.26), Vector2(0.46, taille - 0.2)], Transform3D.IDENTITY, 28)
	_dalle(m, Vector3(0.98, 0.2, 0.98), Transform3D(Basis.IDENTITY, Vector3(0, taille - 0.1, 0)))
	_bloc(Vector3(0, taille * 0.5, 0), Vector3(0.8, taille, 0.8), "Pierre")


func _colonne_brisee() -> void:
	var m := _marbre()
	_socle(m)
	_cannelures(m, 0.5, 1.75, 0.33, 0.42)
	# Pierre nue de la cassure, en pente comme le bord.
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		var pa := Vector3(cos(a) * 0.3, 1.72 + sin(a) * 0.24, sin(a) * 0.3)
		var pb := Vector3(cos(b) * 0.3, 1.72 + sin(b) * 0.24, sin(b) * 0.3)
		var c := Vector3(0.03, 1.78, 0.02)
		_a._quad(m, [pa, pb, c.lerp(pb, 0.3), c.lerp(pa, 0.3)], Vector3.UP)
		_a._quad(m, [c.lerp(pa, 0.3), c.lerp(pb, 0.3), c, c], Vector3.UP)
	# Tambour tombé à côté.
	var ailleurs := MeshInstance3D.new()
	var a_garder := _a
	_a = Atelier.new()
	_cannelures(m, 0.0, 1.1, 0.31)
	_a._tour(m, [Vector2(0.3, 0), Vector2(0, 0.03)], Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), 20)
	_a._tour(m, [Vector2(0.27, 1.1), Vector2(0, 1.13)], Transform3D.IDENTITY, 20)
	ailleurs.mesh = _a._fondre()
	_a = a_garder
	ailleurs.transform = _a._ici(Vector3(1.0, 0.27, 0.4), Vector3(PI * 0.5, 0.7, 0))
	add_child(ailleurs)
	_bloc(Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 0.8), "Pierre")


func _buste() -> void:
	var m := _marbre()
	_dalle(m, Vector3(0.95, 0.22, 0.95), Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)))
	_dalle(m, Vector3(0.68, 0.95, 0.68), Transform3D(Basis.IDENTITY, Vector3(0, 0.68, 0)))
	_dalle(m, Vector3(0.84, 0.13, 0.84), Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0)))
	_scan("marble_bust_01", 0, Vector3(0, 1.26, 0), taille * 0.5)
	_bloc(Vector3(0, 0.9, 0), Vector3(0.9, 1.8, 0.9), "Pierre")


# --- Camps et marchés ------------------------------------------------------------------

func _tente() -> void:
	var ouverte := sorte.ends_with("Open")
	var h := taille
	var l := h * 0.82
	var p := h * 1.02
	var couleur: Color = [Color(0.42, 0.34, 0.22), Color(0.36, 0.3, 0.22), Color(0.33, 0.13, 0.09), Color(0.24, 0.27, 0.2)][_hasard.randi() % 4]
	var forme := func(u: float, v: float) -> Vector3:
		var c := u * 2.0 - 1.0
		var k := absf(c)
		var creux := sin(k * PI) * (0.1 + 0.04 * cos(v * 21.0))
		return Vector3(c * l - signf(c) * creux * 0.5, lerpf(h, 0.06, k) - creux - sin(v * PI) * 0.08 * (1.0 - k), lerpf(-p, p, v))
	var bord := func(u: float, v: float) -> Vector2:
		return Vector2(minf(minf(u, 1.0 - u) * 6.0, minf(v, 1.0 - v) * p * 2.0), 0.08 * pow(sin(u * TAU), 2.0) * sin(v * PI))
	_tendre(h * 2.5, p * 2.0, 34, 18, forme, bord, _voile(couleur * 0.75))
	for s in ([-1.0] if ouverte else [-1.0, 1.0]):
		var fond := func(u: float, v: float) -> Vector3:
			return Vector3(lerpf(-l, l, u) * v * 0.98, lerpf(h - 0.04, 0.05, v), s * (p - 0.1 + 0.06 * sin(u * 16.0) * v))
		_tendre(l * 2.0, h, 18, 12, fond, func(_u: float, v: float) -> Vector2: return Vector2((1.0 - v) * h + 0.03, 0.1 * v), _voile(couleur * 0.62))
	var bois := _bois(0.65)
	_a._tube(bois, Vector3(0, h - 0.02, -p - 0.2), Vector3(0, h - 0.02, p + 0.2), 0.045, 0.045, 7)
	for s in [-1.0, 1.0]:
		for c in [-1.0, 1.0]:
			_a._tube(bois, Vector3(c * l * 0.98, 0, s * (p + 0.04)), Vector3(-c * 0.12, h + 0.24, s * (p + 0.04)), 0.045, 0.03, 7)
		_enrouler(Vector3(0, h - 0.05, s * (p + 0.04)), 0.07, 4)
		_a._cordage(Vector3(0, h, s * (p + 0.2)), Vector3(0, 0.05, s * (p + 1.5)), 0.012, 0.05)
		_a._tube(bois, Vector3(0, -0.2, s * (p + 1.45)), Vector3(0, 0.2, s * (p + 1.6)), 0.03, 0.025, 6)
	if ouverte:
		var toiles := _toiles()
		_sac(toiles[0], _a._ici(Vector3(-l * 0.45, 0.13, -p * 0.5), Vector3(0, 0.4, 0)))
		_a._boite(toiles[2], Vector3(0.75, 0.07, p * 1.4), Transform3D(Basis.IDENTITY, Vector3(l * 0.35, 0.05, 0)))
		_a._tube(toiles[1], Vector3(l * 0.35 - 0.35, 0.16, -p * 0.62), Vector3(l * 0.35 + 0.35, 0.16, -p * 0.62), 0.12, 0.12, 12)
	_bloc(Vector3(0, h * 0.4, 0 if not ouverte else -p * 0.95), Vector3(l * 1.3, h * 0.8, p * 1.9 if not ouverte else 0.15), "Tente")


func _feu_de_camp() -> void:
	_ardeur = 2.4
	_braises(Vector3.ZERO, taille)
	_flammes(Vector3(0, 0.05, 0), taille)
	_lampe.shadow_enabled = false


func _lampe_poteau() -> void:
	var cote := 1.0
	_poteau(Vector3(0, 0, cote), 0.0)
	_bloc(Vector3(0, 1.2, 0), Vector3(0.2, 2.4, 0.2))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.35)
	l.light_energy = 1.2
	l.omni_range = 8.0
	l.position = Vector3(0.62, 2.3, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	add_child(l)


func _etalage() -> void:
	var clair := _bois(0.85)
	var fonce := _bois(0.62)
	# Comptoir de planches sur tréteaux, plan incliné devant.
	for x in [-1.05, 1.05]:
		for z in [0.2, 0.85]:
			_a._poutre(fonce, Vector3(x, 0, z), Vector3(x * 0.98, 0.78, 0.52), 0.07, 0.07)
	for i in 4:
		_a._boite(clair, Vector3(2.6, 0.045, 0.21), _a._ici(Vector3(0, 0.82 + 0.03 * i, 0.86 - 0.215 * i), Vector3(0.14, 0, 0)))
	_a._boite(fonce, Vector3(2.6, 0.09, 0.03), Transform3D(Basis.IDENTITY, Vector3(0, 0.83, 0.98)))
	for i in 5:
		var x := -1.04 + i * 0.52
		var fruit := Atelier._unie(FRUITS[(i + _hasard.randi()) % FRUITS.size()], 0.45, 0.0)
		_a._boite(fonce, Vector3(0.46, 0.1, 0.03), Transform3D(Basis.IDENTITY, Vector3(x, 0.93, 0.83)))
		_a._boite(fonce, Vector3(0.46, 0.13, 0.03), Transform3D(Basis.IDENTITY, Vector3(x, 0.98, 0.42)))
		for s in [-0.225, 0.225]:
			_a._boite(fonce, Vector3(0.02, 0.1, 0.42), Transform3D(Basis.IDENTITY, Vector3(x + s, 0.95, 0.62)))
		for k in 16:
			_boule(fruit, Vector3(x - 0.15 + 0.1 * (k % 4) + _hasard.randf() * 0.02, 0.96 + _hasard.randf() * 0.03, 0.49 + 0.09 * (k / 4)), _hasard.randf_range(0.042, 0.052), 0.88)
	for x in [-1.35, 1.35]:
		_a._tube(fonce, Vector3(x, 0, 0.98), Vector3(x, taille - 0.18, 0.98), 0.05, 0.045, 8)
		_a._tube(fonce, Vector3(x, 0, -0.9), Vector3(x, taille + 0.2, -0.9), 0.05, 0.045, 8)
		_a._tube(clair, Vector3(x, taille + 0.22, -0.98), Vector3(x, taille - 0.2, 1.08), 0.035, 0.035, 6)
	for z in [[taille - 0.18, 0.98], [taille + 0.18, -0.9]]:
		_a._tube(clair, Vector3(-1.45, z[0], z[1]), Vector3(1.45, z[0], z[1]), 0.03, 0.03, 6)
	var toile := MeshInstance3D.new()
	toile.set_script(Auvent)
	toile.set("taille", Vector2(3.0, 2.3))
	toile.set("couleur_1", [Color(0.42, 0.1, 0.08), Color(0.12, 0.2, 0.32), Color(0.16, 0.27, 0.13), Color(0.5, 0.32, 0.08)][_hasard.randi() % 4])
	toile.set("couleur_2", Color(0.74, 0.67, 0.53))
	toile.transform = _a._ici(Vector3(0, taille + 0.07, 0.05), Vector3(0.19, 0, 0))
	add_child(toile)
	_scan("wicker_basket_01", 0, Vector3(-0.9, 0, 1.3), 0.0, 20.0)
	_scan("wooden_crate_01", 0, Vector3(0.9, 0, -0.55), 0.0, 12.0)
	_bloc(Vector3(0, 0.5, 0.52), Vector3(2.7, 1.0, 0.95))


## Bois plus clair que sur les îles : au soleil des places, sinon il paraît noir.
func _bois(clair: float) -> Material:
	return super(clair * 1.75)
