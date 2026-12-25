@tool
extends StaticBody3D
## Le sol d'une île : plateau, plage en pente douce sous l'eau, et une côte découpée
## (petites criques) au lieu d'un cercle parfait. Le nœud s'appelle « Plage » : le décor s'y pose.

@export var rayon := 60.0
## Profondeur des criques (m), toujours vers l'intérieur : les bateaux ne touchent pas.
@export var criques := 5.0
@export var largeur_plage := 6.0
@export var matiere: Material
@export var graine := 1
## Directions où la côte reste droite (port, village) : angle en degrés (0 = +X, 90 = +Z), demi-largeur.
@export var cotes_droites: Array[Vector2] = []

const COTES := 160


func _ready() -> void:
	var maille := _maillage()
	var vue := MeshInstance3D.new()
	vue.mesh = maille
	vue.material_override = matiere
	add_child(vue)
	var forme := CollisionShape3D.new()
	forme.shape = maille.create_trimesh_shape()
	add_child(forme)


func _crique(angle: float) -> float:
	var g := float(graine)
	var v := 0.5 + 0.28 * sin(angle * 3.0 + g) + 0.2 * sin(angle * 5.0 + g * 2.3) + 0.12 * sin(angle * 11.0 + g * 4.1)
	var part := 1.0
	for c in cotes_droites:
		var ecart := absf(angle_difference(angle, deg_to_rad(c.x)))
		part = minf(part, smoothstep(deg_to_rad(c.y), deg_to_rad(c.y + 14.0), ecart))
	return clampf(v, 0.0, 1.0) * criques * part


func _maillage() -> ArrayMesh:
	# Profil du sol, du centre vers le large : distance, hauteur.
	var profil := [
		Vector2(rayon * 0.4, 1.0), Vector2(rayon * 0.72, 1.0), Vector2(rayon - largeur_plage, 1.0),
		Vector2(rayon - largeur_plage * 0.7, 0.88), Vector2(rayon - largeur_plage * 0.35, 0.45), Vector2(rayon, 0.0),
		Vector2(rayon + 3.0, -0.55), Vector2(rayon + 8.0, -1.7), Vector2(rayon + 17.0, -4.5), Vector2(rayon + 34.0, -12.0),
	]
	var outil := SurfaceTool.new()
	outil.begin(Mesh.PRIMITIVE_TRIANGLES)
	outil.set_smooth_group(0)
	outil.add_vertex(Vector3(0, 1, 0))
	var avant := PackedFloat32Array()
	avant.resize(COTES)
	for a in profil.size():
		for c in COTES:
			var angle := TAU * c / COTES
			var p: Vector2 = profil[a]
			var r := p.x - (_crique(angle) if a >= 2 else 0.0)
			# Une crique profonde ne doit pas replier le sol sur lui-même.
			r = maxf(r, avant[c] + 0.4)
			avant[c] = r
			outil.add_vertex(Vector3(cos(angle) * r, p.y, sin(angle) * r))
	for c in COTES:
		var d := (c + 1) % COTES
		for i in [0, 1 + c, 1 + d]:
			outil.add_index(i)
		for a in profil.size() - 1:
			var i := 1 + a * COTES
			for k in [i + c, i + c + COTES, i + d, i + d, i + c + COTES, i + d + COTES]:
				outil.add_index(k)
	outil.generate_normals()
	return outil.commit()
