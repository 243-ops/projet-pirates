extends "res://scripts/decor_code.gd"
## Une porte des anciens : un petit caveau de pierre enfoui dans sa butte. Trois creux attendent trois signes (écran scenes/ui/serrure_signes.gd) ;
## ouverte, la dalle descend dans le sol et montre un coffre et une tablette.

signal demandee(id: String)

const Fouilles := preload("res://scripts/fouilles.gd")
const COFFRE := preload("res://scenes/items/coffre.tscn")
const Site := preload("res://scenes/world/site_fouille.gd")

@export var distance_interaction := 3.4
var id := "marees"
var _dalle_porte := Node3D.new()
var _corps_porte: StaticBody3D
var _lueur := OmniLight3D.new()


func _ready() -> void:
	_hasard.seed = hash("porte " + id)
	_dessiner(_caveau, 170.0)
	_dessiner_dalle()
	# Les murs, sans boucher l'entrée.
	_bloc(Vector3(-1.75, 1.4, -1.2), Vector3(1.5, 2.8, 2.6), "Pierre")
	_bloc(Vector3(1.75, 1.4, -1.2), Vector3(1.5, 2.8, 2.6), "Pierre")
	_bloc(Vector3(0, 2.75, -1.2), Vector3(2.2, 0.7, 2.6), "Pierre")
	_bloc(Vector3(0, 1.4, -2.75), Vector3(4.6, 2.8, 0.7), "Pierre")
	_corps_porte = StaticBody3D.new()
	_corps_porte.name = "Pierre"
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	forme.shape.size = Vector3(2.2, 2.4, 0.3)
	_corps_porte.add_child(forme)
	_corps_porte.position = Vector3(0, 1.2, -0.35)
	add_child(_corps_porte)
	var coffre := COFFRE.instantiate()
	coffre.drapeau = "porte_" + id
	coffre.recompense_or = Fouilles.PORTES[id]["or"]
	coffre.verrou = func() -> String: return "" if est_ouverte() else "La porte est fermée."
	coffre.position = Vector3(0.2, 0.1, -1.7)
	add_child(coffre)
	_lueur.position = Vector3(0, 1.7, -1.3)
	_lueur.light_color = Color(1.0, 0.76, 0.42)
	_lueur.omni_range = 3.4
	_lueur.light_energy = 0.0
	add_child(_lueur)
	add_to_group("interactif")
	if est_ouverte():
		_dalle_porte.position.y = -2.5
		_corps_porte.queue_free()
		_lueur.light_energy = 1.3


func est_ouverte() -> bool:
	return Fouilles.etat()["portes"].has(id)


func texte_invite() -> String:
	return "E : lire la tablette" if est_ouverte() else "E : toucher les signes"


func interagir(_joueur: Node3D) -> void:
	demandee.emit(id)


func ouvrir() -> void:
	Sons.jouer("pierre_brisee", global_position)
	preload("res://scripts/sensations.gd").secouer(0.35)
	var t := create_tween().set_parallel()
	t.tween_property(_dalle_porte, "position:y", -2.5, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_lueur, "light_energy", 1.3, 2.4)
	t.chain().tween_callback(_corps_porte.queue_free)


func _dessiner_dalle() -> void:
	add_child(_dalle_porte)
	var a := Atelier.new()
	var pierre := _pierre("roche", Color(1.30, 1.22, 1.08), 0.5, 0.0, 0.85)
	var creux := Atelier._unie(Color(0.10, 0.09, 0.08), 0.95, 0.0)
	var or_vieux := Atelier._unie(Color(0.62, 0.45, 0.20), 0.5, 0.8)
	a._boite(pierre, Vector3(2.16, 2.5, 0.26), Transform3D(Basis.IDENTITY, Vector3(0, 1.22, -0.35)))
	for i in 3:
		var c := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3((i - 1) * 0.62, 1.45, -0.23))
		a._tour(or_vieux, [Vector2(0.27, 0.0), Vector2(0.27, 0.035), Vector2(0.235, 0.035), Vector2(0.23, 0.012)], c, 28)
		a._tour(creux, [Vector2(0.232, 0.012), Vector2(0.0, 0.010)], c, 28)
	var vue := MeshInstance3D.new()
	vue.mesh = a._fondre()
	_dalle_porte.add_child(vue)


func _caveau() -> void:
	var pierre := _pierre("roche", Color(1.15, 1.10, 0.98), 0.5, 0.0, 0.85)
	var sombre := _pierre("roche", Color(0.62, 0.58, 0.52), 0.5, 0.0, 0.85)
	# Deux jambages de gros blocs, un linteau, un fronton cassé.
	for s: float in [-1.0, 1.0]:
		var y := 0.0
		for k in 5:
			var h := _hasard.randf_range(0.46, 0.58)
			_dalle(pierre, Vector3(_hasard.randf_range(0.66, 0.80), h - 0.02, _hasard.randf_range(0.72, 0.86)),
				Transform3D(Basis(Vector3.UP, _hasard.randf_range(-0.05, 0.05)), Vector3(s * 1.46, y + h / 2.0, -0.35)))
			y += h
	_dalle(pierre, Vector3(3.9, 0.52, 0.95), Transform3D(Basis(Vector3.BACK, 0.012), Vector3(0, 2.70, -0.36)))
	_dalle(pierre, Vector3(2.5, 0.34, 0.80), Transform3D(Basis(Vector3.BACK, -0.02), Vector3(-0.15, 3.12, -0.40)))
	_dalle(pierre, Vector3(3.0, 0.16, 1.1), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.45)))
	# L'intérieur.
	_a._boite(sombre, Vector3(0.12, 2.6, 2.0), Transform3D(Basis.IDENTITY, Vector3(-1.12, 1.3, -1.45)))
	_a._boite(sombre, Vector3(0.12, 2.6, 2.0), Transform3D(Basis.IDENTITY, Vector3(1.12, 1.3, -1.45)))
	_a._boite(sombre, Vector3(2.4, 2.6, 0.12), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, -2.42)))
	_a._boite(sombre, Vector3(2.4, 0.12, 2.1), Transform3D(Basis.IDENTITY, Vector3(0, 2.48, -1.45)))
	_a._boite(sombre, Vector3(2.4, 0.12, 2.1), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -1.45)))
	# La tablette, au fond.
	_a._boite(_pierre("dalles", Color(0.80, 0.72, 0.58), 1.0), Vector3(0.8, 0.95, 0.08), Transform3D(Basis.IDENTITY, Vector3(-0.35, 1.45, -2.33)))
	# La butte de terre qui l'a caché.
	var ou: String = Fouilles.PORTES[id]["ile"]
	var terre: Array = Site.TERRES.get(ou, ["herbe", Color(0.75, 0.78, 0.6)])
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEXTURES + terre[0] + "_couleur.jpg")
	m.albedo_color = terre[1]
	m.roughness = 0.97
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.4
	var bruit := FastNoiseLite.new()
	bruit.seed = hash(id)
	bruit.frequency = 0.4
	# Le sol de la butte à (x, z) ; `r` va de 0 au sommet à 1 au pied.
	var haut := func(x: float, z: float, r: float) -> float:
		return 3.05 * pow(maxf(1.0 - r * r, 0.0), 0.55) - 0.35 * r + 0.35 * bruit.get_noise_2d(x * 2.0, z * 2.0) * (0.3 + r)
	# La coupe de terre, juste derrière la façade.
	for i in 26:
		var x0 := -3.9 + 0.3 * i
		var x1 := x0 + 0.3
		if absf(x0 + 0.15) < 1.1:
			continue
		var y0: float = haut.call(x0, -0.5, minf(absf(x0) / 3.9, 1.0))
		var y1: float = haut.call(x1, -0.5, minf(absf(x1) / 3.9, 1.0))
		_a._quad(m, [Vector3(x0, -0.6, -0.42), Vector3(x1, -0.6, -0.42), Vector3(x1, y1, -0.5), Vector3(x0, y0, -0.5)], Vector3.BACK)
	for j in 13:
		for i in 30:
			var coins := []
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				# Un dôme coupé net par la façade (z = -0,5).
				var tour: float = PI + PI * (i + c.x) / 30.0
				var r: float = 1.0 - (j + c.y) / 13.0
				var x := cos(tour) * 3.9 * r
				var z := -0.5 + sin(tour) * 4.4 * r
				coins.append(Vector3(x, haut.call(x, z, r), z))
			_a._quad(m, coins, Vector3(coins[0].x, 3.0, coins[0].z + 0.5), [], [], true)
	# Le devant de la butte, de chaque côté des jambages.
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var x0 := 1.2 + k * 0.54
			_dalle(pierre, Vector3(0.62, _hasard.randf_range(0.30, 0.46), 0.5), Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.3, 0.3), _hasard.randf_range(-0.1, 0.1))),
				Vector3(s * (x0 + 0.6), 0.16, -0.42 + _hasard.randf_range(-0.1, 0.1))))
			if k < 3:
				_dalle(pierre, Vector3(0.60, 0.42, 0.5), Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.2, 0.2), _hasard.randf_range(-0.08, 0.08))), Vector3(s * (x0 + 0.7), 0.56, -0.5)))
			if k < 2:
				_dalle(pierre, Vector3(0.62, 0.42, 0.5), Transform3D(Basis.from_euler(Vector3(0, _hasard.randf_range(-0.2, 0.2), 0)), Vector3(s * (x0 + 0.75), 0.98, -0.56)))
