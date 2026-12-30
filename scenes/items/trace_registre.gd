extends Node3D
## Une trace laissée par le Grand Registre (scripts/fouilles.gd TRACES) : un papier au sceau gris ou un burin d'acier, posé sur un caillou plat.

signal trouvee(id: String)

const Fouilles := preload("res://scripts/fouilles.gd")
const Atelier := preload("res://scripts/atelier.gd")
const Modeles := preload("res://scripts/ressources_modeles.gd")

@export var distance_interaction := 2.4
var id := "burin"


func _ready() -> void:
	add_to_group("interactif")
	var a := Atelier.new()
	var pierre: StandardMaterial3D = Atelier._unie(Color(0.36, 0.34, 0.31), 0.95, 0.0).duplicate()
	pierre.albedo_texture = load("res://assets/polyhaven/textures/pierre_couleur.jpg")
	pierre.albedo_color = Color(0.85, 0.82, 0.78)
	pierre.uv1_triplanar = true
	a._tour(pierre, [Vector2(0.34, -0.15), Vector2(0.38, 0.02), Vector2(0.30, 0.10), Vector2(0.0, 0.11)], Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3(1.2, 1, 0.9)), Vector3.ZERO), 15)
	if id == "burin":
		var acier := Atelier._unie(Color(0.62, 0.65, 0.68), 0.28, 0.9)
		var d := Vector3(0.9, 0.0, 0.35).normalized()
		a._tube(acier, Vector3(0, 0.135, 0) - d * 0.17, Vector3(0, 0.135, 0) + d * 0.13, 0.017, 0.017, 6)
		a._tube(acier, Vector3(0, 0.135, 0) + d * 0.13, Vector3(0, 0.128, 0) + d * 0.20, 0.017, 0.004, 6)
		a._tube(acier, Vector3(0, 0.135, 0) - d * 0.20, Vector3(0, 0.135, 0) - d * 0.17, 0.026, 0.022, 8)
	else:
		var papier := Atelier._unie(Color(0.82, 0.77, 0.64), 0.95, 0.0)
		papier.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in 8:
			var x0 := -0.19 + 0.0475 * i
			var x1 := x0 + 0.0475
			var y := func(x: float) -> float: return 0.118 + 1.3 * x * x
			a._quad(papier, [Vector3(x0, y.call(x0), -0.13), Vector3(x1, y.call(x1), -0.13), Vector3(x1, y.call(x1), 0.13), Vector3(x0, y.call(x0), 0.13)], Vector3.UP, [], [], true)
		var encre := Atelier._unie(Color(0.20, 0.17, 0.14), 1.0, 0.0)
		for k in 6:
			a._boite(encre, Vector3(0.12 + 0.03 * (k % 3), 0.001, 0.006), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.127, -0.09 + k * 0.03)))
		var cire := Atelier._unie(Color(0.42, 0.43, 0.45), 0.35, 0.1)
		a._tour(cire, [Vector2(0.028, 0.0), Vector2(0.026, 0.008), Vector2(0.018, 0.006), Vector2(0.0, 0.006)], Transform3D(Basis.IDENTITY, Vector3(0.05, 0.126, 0.095)), 14)
	var vue := MeshInstance3D.new()
	vue.mesh = a._fondre()
	vue.scale = Vector3.ONE * 1.25
	vue.visibility_range_end = 60.0
	add_child(vue)
	add_child(Modeles.eclat(0.7))


func texte_invite() -> String:
	return "E : ramasser %s" % String(Fouilles.TRACES[id]["nom"]).to_lower()


func interagir(_joueur: Node3D) -> void:
	if is_queued_for_deletion():
		return
	trouvee.emit(id)
	queue_free()
