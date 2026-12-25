@tool
extends MeshInstance3D
## Auvent d'étal : toile rayée qui se creuse entre ses poteaux, avec une bordure en festons.
## Le centre est à l'origine ; la toile descend vers +Z (sauf si on penche le nœud).

const NOEUD := preload("res://scenes/world/toile.gdshader")

@export var taille := Vector2(3.4, 2.2)
@export var couleur_1 := Color(0.62, 0.13, 0.11)
@export var couleur_2 := Color(0.9, 0.83, 0.68)
@export var rayures := 7


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rayures * 8
	var lignes := 10
	for j in lignes + 5:
		var v := minf(float(j) / lignes, 1.0)
		var pend := maxf(float(j - lignes) / 4.0, 0.0)
		for i in n + 1:
			var u := float(i) / n
			var creux := 4.0 * u * (1.0 - u) * (0.35 + 0.65 * sin(v * PI))
			var y := -0.13 * creux + 0.012 * sin(u * 31.0) * v
			var feston := 0.13 + 0.09 * absf(sin(u * rayures * PI))
			st.set_uv(Vector2(u, v + pend * 0.12))
			st.set_color(Color(v, pend, 0))
			st.add_vertex(Vector3((u - 0.5) * taille.x, y - pend * feston, (v - 0.5) * taille.y + pend * 0.02))
	for j in lignes + 4:
		for i in n:
			var k := j * (n + 1) + i
			for d in [0, 1, n + 1, 1, n + 2, n + 1]:
				st.add_index(k + d)
	st.generate_normals()
	mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = NOEUD
	m.set_shader_parameter("couleur_1", couleur_1)
	m.set_shader_parameter("couleur_2", couleur_2)
	m.set_shader_parameter("rayures", float(rayures))
	m.set_shader_parameter("tissu", preload("res://assets/textures/tissu_normale.png"))
	m.set_shader_parameter("bruit", preload("res://assets/textures/ecume.png"))
	material_override = m
