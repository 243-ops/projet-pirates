extends Node3D
## Glaces à la dérive autour de Dent-de-Givre : plaques cassées et petits icebergs qui montent et descendent avec la houle.

const Glaces := preload("res://scripts/glaces.gd")
const Mer := preload("res://scripts/mer.gd")
var rayon := 40.0
## Angles gardés libres (débarcadère, épave) : [angle en radians, demi-largeur].
var libres := []
var _glaces: Array[Node3D] = []


func _ready() -> void:
	var h := RandomNumberGenerator.new()
	h.seed = 612
	var m := Glaces.matiere()
	var modeles: Array[Mesh] = []
	for i in 9:
		modeles.append(Glaces.bloc(h, h.randf_range(0.9, 2.3), h.randf_range(0.5, 0.95), 0.05, m))
	for i in 4:
		modeles.append(Glaces.serac(h, h.randf_range(2.6, 4.4), Glaces.matiere(0.0, 1.0, 0.6)))
	for i in 74:
		var a := h.randf() * TAU
		if libres.any(func(l: Array) -> bool: return absf(angle_difference(a, l[0])) < l[1]):
			continue
		var gros := i % 12 == 0
		var r := rayon + (h.randf_range(5.0, 9.0) if gros else absf(h.randfn(0, 4.5)) - 1.0)
		var vue := MeshInstance3D.new()
		vue.mesh = modeles[9 + i / 12 % 4] if gros else modeles[i % 9]
		vue.visibility_range_end = 260.0 if gros else 130.0
		var racine := Node3D.new()
		racine.position = Vector3(cos(a) * r, 0, sin(a) * r)
		vue.position.y = -0.8 if gros else -0.42
		vue.rotation.y = h.randf() * TAU
		vue.scale = Vector3.ONE * h.randf_range(0.55, 1.25)
		racine.add_child(vue)
		add_child(racine)
		_glaces.append(racine)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > 170.0:
		return
	for g in _glaces:
		var p := g.global_position
		var y := Mer.hauteur(p.x, p.z)
		g.position.y = y * 0.85
		g.rotation = Vector3((Mer.hauteur(p.x, p.z + 1.2) - y) * -0.5, 0, (Mer.hauteur(p.x + 1.2, p.z) - y) * 0.5)
