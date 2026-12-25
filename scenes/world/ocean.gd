extends MeshInstance3D
## L'océan : une grande nappe ronde, très fine près de la caméra et large au loin, qui suit
## la caméra (on ne voit jamais le bord). Les vagues sont dans scripts/mer.gd et ocean.gdshader.

const Mer = preload("res://scripts/mer.gd")
const RAYON := 3600.0
const ANNEAUX := 110
const COTES := 144


func _ready() -> void:
	mesh = _nappe()
	extra_cull_margin = 100.0
	var m := material_override as ShaderMaterial
	m.render_priority = -1
	m.set_shader_parameter("vagues", Mer.VAGUES)
	_lire_les_iles.call_deferred()


func _lire_les_iles() -> void:
	Mer.iles = PackedVector3Array()
	for ile in get_tree().get_nodes_in_group("ile"):
		Mer.iles.append(Vector3(ile.global_position.x, ile.global_position.z, ile.rayon))
	var tableau := Mer.iles.duplicate()
	tableau.resize(16)
	var m := material_override as ShaderMaterial
	m.set_shader_parameter("iles", tableau)
	m.set_shader_parameter("nombre_iles", mini(Mer.iles.size(), 16))


func _process(delta: float) -> void:
	Mer.temps += delta
	(material_override as ShaderMaterial).set_shader_parameter("temps", Mer.temps)
	Mer.vieillir_sillage(delta)
	var traces := Mer.sillage.duplicate()
	traces.resize(24)
	(material_override as ShaderMaterial).set_shader_parameter("sillage", traces)
	(material_override as ShaderMaterial).set_shader_parameter("nombre_sillage", mini(Mer.sillage.size(), 24))
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_position = Vector3(camera.global_position.x, 0.0, camera.global_position.z)


## Des anneaux de plus en plus espacés : beaucoup de détails de près, peu de triangles au loin.
func _nappe() -> ArrayMesh:
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for a in ANNEAUX + 1:
		var part := float(a) / ANNEAUX
		var r := RAYON * (exp(part * 7.0) - 1.0) / (exp(7.0) - 1.0)
		for c in COTES:
			var angle := TAU * c / COTES
			points.append(Vector3(cos(angle) * r, 0.0, sin(angle) * r))
	for a in ANNEAUX:
		for c in COTES:
			var i := a * COTES + c
			var j := a * COTES + (c + 1) % COTES
			indices.append_array([i, i + COTES, j, j, i + COTES, j + COTES])
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = points
	tableaux[Mesh.ARRAY_INDEX] = indices
	var resultat := ArrayMesh.new()
	resultat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	return resultat
