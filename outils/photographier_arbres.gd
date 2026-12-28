extends SceneTree
## Photographie de profil chaque arbre du royaume, pour l'afficher de loin sur de simples plans croisés
## (scripts/foret_royaume.gd). Relancer si la liste ESPECES change :
##   xvfb-run -a godot --rendering-driver opengl3 --path . -s res://outils/photographier_arbres.gd

const Foret = preload("res://scripts/foret_royaume.gd")
const CASE := Vector2i(256, 384)
const SHADER := "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D motif : source_color;
uniform vec4 teinte : source_color = vec4(1.0);
uniform bool decoupe = false;
varying float jour;
void vertex() { jour = 0.72 + 0.28 * NORMAL.y + 0.12 * NORMAL.x; }
void fragment() {
	vec4 t = texture(motif, UV) * teinte;
	if (decoupe && t.a < 0.45) { discard; }
	ALBEDO = t.rgb * jour;
}"


func _initialize() -> void:
	_photographier()


func _photographier() -> void:
	var colonnes: int = Foret.COLONNES
	var lignes := ceili(Foret.ESPECES.size() / float(colonnes))
	var planche := Image.create(CASE.x * colonnes, CASE.y * lignes, false, Image.FORMAT_RGBA8)
	var vue := SubViewport.new()
	vue.size = CASE * 2
	vue.transparent_bg = true
	vue.own_world_3d = true
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vue)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	vue.add_child(camera)
	var shader := Shader.new()
	shader.code = SHADER
	for k in Foret.ESPECES.size():
		var modele: Node3D = load(Foret.NATURE % Foret.ESPECES[k]).instantiate()
		vue.add_child(modele)
		var m: MeshInstance3D = modele.find_children("*", "MeshInstance3D", true, false)[0]
		for i in m.mesh.get_surface_count():
			var origine := m.mesh.surface_get_material(i) as StandardMaterial3D
			var plat := ShaderMaterial.new()
			plat.shader = shader
			plat.set_shader_parameter("motif", origine.albedo_texture)
			plat.set_shader_parameter("teinte", origine.albedo_color)
			plat.set_shader_parameter("decoupe", origine.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
			m.set_surface_override_material(i, plat)
		var cadre: Vector2 = Foret.cadre(m.mesh)
		camera.size = cadre.y
		camera.position = Vector3(0, cadre.y / 2.0, 40)
		# La case garde ses proportions 2:3 : on étire l'image pour que l'arbre la remplisse.
		vue.size = Vector2i(int(CASE.y * 2 * cadre.x / cadre.y), CASE.y * 2)
		for i in 4:
			await process_frame
		var image := vue.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.fix_alpha_edges()
		image.resize(CASE.x, CASE.y, Image.INTERPOLATE_LANCZOS)
		planche.blit_rect(image, Rect2i(Vector2i.ZERO, CASE), Vector2i(k % colonnes, k / colonnes) * CASE)
		modele.free()
	print("planche : ", error_string(planche.save_png("res://assets/royaume/arbres_loin.png")))
	quit()
